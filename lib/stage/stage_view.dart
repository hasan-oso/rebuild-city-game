import 'dart:async';
import 'dart:convert' show jsonDecode;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../art/emergency_art.dart';
import '../game/city.dart';
import '../game/crews.dart';
import '../game/engine.dart';
import '../game/events.dart';
import '../game/format.dart';
import '../game/ids.dart';
import '../game/live.dart';
import '../l10n/gen/app_localizations.dart';
import '../ui/fx.dart';
import 'adjacency_gains.dart';
import 'landmark_art.dart';
import 'landmark_spot.dart';
import 'stage_assets.dart';
import 'stage_camera.dart';
import 'world_extend.dart';

part 'city_layer.dart';
part 'play_layer.dart';
part 'live_layer.dart';
part 'map_look.dart';

/// Frame (the baked 2400x4500 world) -> screen mapping for one viewport and one camera.
///
/// At the default camera (zoom 1, pan 0) the core of the world (the old 1440 px wide frame) fits the screen width,
/// exactly as before the districts existed. Under zoom the baked world scales with the full zoom ([ws]);
/// world-anchored UI (bubbles, pills, badges, gold, VIP) keeps a readable size, scaled by [u] = `min(zoom, 1.3)`,
/// while its anchor positions follow the zoom. The camera bounds grow with the owned districts ([updateBounds]).
class StageGeometry {
  StageGeometry({required this.view, required this.scene, required this.insets, StageCamera camera = StageCamera.fit, Rect? bounds})
      : layout = StageLayout(
          view: view,
          frame: scene.frame,
          playCenter: scene.playCenter,
          insets: insets,
          core: scene.coreRect,
          bounds: bounds ?? coreBounds(scene),
        ) {
    s = layout.s;
    applyCamera(camera);
  }

  /// World-anchored UI never grows beyond this zoom factor.
  static const double uiZoomMax = 1.3;

  /// Camera bounds of a stage whose only owned district is the core.
  static Rect coreBounds(SceneInfo scene) => StageLayout.boundsFor(scene.frame, scene.coreRect, const []);

  /// Camera bounds once the districts in [owned] are bought (the core always is).
  static Rect boundsFor(SceneInfo scene, CityArt city, Iterable<String> owned) => StageLayout.boundsFor(scene.frame, scene.coreRect, [
        for (final d in city.districts)
          if (!d.isCore && owned.contains(d.id)) d.rect,
      ]);

  final Size view;
  final SceneInfo scene;
  final EdgeInsets insets;

  /// Layout under the current camera bounds (replaced by [updateBounds]).
  StageLayout layout;

  /// Gives the camera other bounds (a district was bought). The caller attaches the new [layout] to the camera
  /// controller and re-applies its camera.
  void updateBounds(Rect b) {
    if (b == layout.bounds) return;
    layout = layout.withBounds(b);
    _applied = null;
    applyCamera(camera);
  }

  /// Frame px -> dp at zoom 1 (the fit scale).
  late final double s;

  late StageCamera camera;

  /// Zoom of the current camera, 1..2.
  late double zoom;

  /// Frame px -> dp under the current camera (`s * zoom`).
  late double ws;

  /// Scale of world-anchored UI under the current camera.
  late double u;

  /// Screen position of frame (0, 0) under the current camera.
  late Offset origin;

  StageCamera? _applied;

  /// Moves the geometry to [c] (clamped so the frame covers the viewport). Cheap when nothing changed, so painters
  /// and hit tests call it before they use the geometry.
  void applyCamera(StageCamera c) {
    if (_applied == c) return;
    _applied = c;
    camera = layout.clamp(c);
    zoom = camera.zoom;
    ws = s * zoom;
    u = math.min(zoom, uiZoomMax);
    origin = layout.origin(camera);
  }

  Offset pt(Offset framePt) => origin + framePt * ws;
  Rect rect(Rect frameRect) => Rect.fromLTWH(origin.dx + frameRect.left * ws, origin.dy + frameRect.top * ws, frameRect.width * ws, frameRect.height * ws);

  /// Inverse of [pt]: the frame point under screen point [screen].
  Offset toFrame(Offset screen) => (screen - origin) / ws;

  /// Part of the frame (frame px) the viewport shows.
  Rect get visibleFrame => Rect.fromLTWH(-origin.dx / ws, -origin.dy / ws, view.width / ws, view.height / ws);

  /// Max distance (dp) the bubble may float above the plot's ground centre (tall towers get the
  /// bubble over their upper body instead of far above, so neighbours' bubbles/badges never collide).
  double get bubbleCap => 368 * ws;

  /// Money bubble: always the same height above the plot's ground centre ([bubbleCap] + its own radius), so
  /// the bubbles of plots in one column keep a fixed gap and never meet a price pill / badge.
  /// The tail reaches down to the roof (see [roofY]).
  Rect bubbleRect(int lane, double amountWidth) {
    final a = pt(scene.plots[lane].anchor);
    final w = (amountWidth + 56).clamp(78.0, 116.0) * u;
    final h = 48 * u;
    final y = a.dy - bubbleCap - 32 * u;
    return Rect.fromCenter(center: Offset(a.dx, y), width: w, height: h);
  }

  /// Screen y of the top of the building layer (or a default) - where the bubble's tail points.
  double roofY(Rect? layerRect, int lane) {
    final a = pt(scene.plots[lane].anchor);
    return layerRect != null ? rect(layerRect).top : a.dy - 220 * ws;
  }

  static Rect _arrowAt(Offset anchorPt, double ws, double u) =>
      Rect.fromCenter(center: anchorPt + Offset(320 * ws, 24 * ws), width: 12 * u, height: 12 * u);

  /// "Upgrade available" dot (12 dp, not tappable: a tap on the building opens its sheet), at the pad's lower-right front corner (never above the building), clear of
  /// every money bubble (bubbles are at most ~92 dp wide and centred over the plots).
  Rect arrowRect(int lane) => _arrowAt(pt(scene.plots[lane].anchor), ws, u);

  /// One-tap build price over a rubble plot.
  /// Sits on the front of the pad (not above it) so it never meets the bubble of the plot behind.
  Rect priceRect(int lane) => Rect.fromCenter(center: pt(scene.plots[lane].anchor).translate(0, 80 * ws), width: 112 * u, height: 38 * u);

  /// Chosen gold spots as FRAME points (null until [pickGoldSpots]).
  List<Offset>? _goldFrame;

  /// The 4 gold-coin spots: road points (taken from the customers' walks) chosen to be as far as possible
  /// from every building bubble, upgrade badge and from each other. [avoid] = hit rects of the bubbles
  /// (worst case: tallest form), computed once per layout **at the fit camera** (the choice is made in fit-view
  /// space and stored as frame points, so the spots stay on their roads under any camera).
  void pickGoldSpots(List<Rect> avoid) {
    final fo = layout.fitOrigin;
    Offset fitPt(Offset f) => fo + f * s;
    final cands = <Offset>[];
    for (final p in scene.paths) {
      for (var x = 0.0; x <= 1.04; x += 0.04) {
        final c = fitPt(p.at(x)).translate(0, -34);
        if (c.dx < 44 || c.dx > view.width - 44) continue;
        if (c.dy < insets.top + 40 || c.dy > view.height - insets.bottom - 30) continue;
        cands.add(c);
      }
    }
    double gap(Offset c, List<Rect> rs) {
      var d = double.infinity;
      final r = Rect.fromCenter(center: c, width: 72, height: 72);
      for (final a in rs) {
        final dx = math.max(0.0, math.max(a.left - r.right, r.left - a.right));
        final dy = math.max(0.0, math.max(a.top - r.bottom, r.top - a.bottom));
        d = math.min(d, math.sqrt(dx * dx + dy * dy));
      }
      return d;
    }

    final arrows = [for (var l = 0; l < scene.plots.length; l++) _arrowAt(fitPt(scene.plots[l].anchor), s, 1.0)];
    // hard rule: a gold bubble never touches a building bubble or an upgrade badge
    final clear = cands.where((c) => gap(c, avoid) >= 8 && gap(c, arrows) >= 8).toList();
    if (clear.length >= 4) {
      cands
        ..clear()
        ..addAll(clear);
    }
    final chosen = <Offset>[];
    while (chosen.length < 4 && cands.isNotEmpty) {
      Offset? best;
      var bestScore = -1.0;
      for (final c in cands) {
        final apart = chosen.isEmpty ? 1e9 : chosen.map((o) => (o - c).distance).reduce(math.min);
        final score = math.min(gap(c, avoid), math.min(gap(c, arrows), apart));
        if (score > bestScore) {
          best = c;
          bestScore = score;
        }
      }
      chosen.add(best!);
      cands.remove(best);
    }
    while (chosen.length < 4) {
      chosen.add(chosen.isEmpty ? Offset(view.width / 2, view.height / 2) : chosen.last);
    }
    // fit-space bubble centre -> the frame point of the road under it
    _goldFrame = [for (final c in chosen) (c.translate(0, 34) - fo) / s];
  }

  /// Rare gold-coin bubble centre for [spot] (0..3), under the current camera.
  Offset goldCenter(int spot) {
    final spots = _goldFrame ?? scene.goldSpots;
    return pt(spots[spot % spots.length]).translate(0, -34 * u);
  }

  /// VIP bubble above the walking VIP's head.
  Offset vipCenter(int lane, double x) => pt(scene.paths[lane].at(x)).translate(0, -58 * ws - 22 * u);

  /// Tap target for a bubble: never smaller than 56 x 56 dp.
  static Rect hit(Rect r) => Rect.fromCenter(center: r.center, width: math.max(56.0, r.width), height: math.max(56.0, r.height));

  /// Screen y of the lowest thing of plot [lane] (pad corner + arrow badge).
  double plotBottom(int lane) => pt(scene.plots[lane].front).dy + 30;

  /// Screen y of the top of the tallest layer of plot [lane] (+ room for the bubble).
  double plotTop(StageAssets a, int lane) {
    var top = pt(scene.plots[lane].anchor).dy - 300 * ws;
    for (var f = 1; f <= 3; f++) {
      final l = a.building(lane, f);
      if (l != null) top = math.min(top, rect(l.rect).top);
    }
    return top - 56;
  }
}

/// The playfield: wild background + the developed layers of the owned districts + income plots, parcels (signs,
/// construction sites, buildings) and customers drawn with drawImage; painters only compose and animate. Bubbles,
/// badges, markers and prices are UI overlays on top.
/// The [camera] pans (one finger) and zooms (pinch, double tap, wheel) the whole map; a tap that stays within
/// the slop hits through the inverse camera transform exactly like before.
class StageView extends StatefulWidget {
  const StageView({
    super.key,
    required this.engine,
    required this.assets,
    required this.atlas,
    required this.frame,
    required this.fx,
    required this.selectedLane,
    required this.camera,
    required this.insets,
    required this.onLaneTap,
    this.geometryOut,
    this.onCollectFx,
    this.onParcelTap,
    this.onDistrictTap,
    this.onProblemTap,
    this.onLandmarkTap,
    this.onIncidentTap,
    this.onResidentTap,
    this.playUi,
    this.blockBelowY,
  });

  final GameEngine engine;
  final StageAssets assets;
  final SpriteAtlas atlas;
  final Listenable frame;
  final FxState fx;
  final ValueListenable<int?> selectedLane;
  final StageCameraController camera;
  final EdgeInsets insets;

  /// Tap on a building (open the sheet) or -1 on empty ground.
  final void Function(int lane) onLaneTap;
  final ValueNotifier<StageGeometry?>? geometryOut;

  /// Called when money is collected: screen point of the bubble + how many coins to fly to the counter.
  final void Function(Offset from, int coins)? onCollectFx;

  /// Mayor Campaign taps: a parcel (its index: an empty one opens the build menu, a building / site its sheet), the
  /// "for sale" board of a district that is not bought yet (its id), a problem marker (its id).
  final void Function(int parcel)? onParcelTap;
  final void Function(String district)? onDistrictTap;
  final void Function(String problemId)? onProblemTap;

  /// Tap on the landmark standing on the city's reserved spot (opens the Landmarks tab).
  final VoidCallback? onLandmarkTap;

  /// Play layer: an incident marker (its id), the neighbour with a request, and the pick mode of the finale preparation.
  final void Function(int incidentId)? onIncidentTap;
  final VoidCallback? onResidentTap;
  final PlayUi? playUi;

  /// Screen y of the top of a speech bubble over the map (the guide): money bubbles that would sit below it wait.
  final ValueListenable<double?>? blockBelowY;

  @override
  State<StageView> createState() => _StageViewState();
}

class _StageViewState extends State<StageView> with SingleTickerProviderStateMixin {
  StageGeometry? _geo;
  StreamSubscription<GameEvent>? _sub;
  late StageGestureHandler _gestures;

  /// Pop / fade clocks and marker positions of the city layer (see city_layer.dart).
  final CityFx _cityFx = CityFx();

  /// The residents, vehicles and night of the living city (live_layer.dart); created on the first paint.
  LiveCity? _live;
  _EngineLiveFacts? _liveFacts;

  GameEngine get engine => widget.engine;
  StageAssets get assets => widget.assets;

  /// Reduced motion (the system's "remove animations"): the cloud shadows stand still.
  bool _reduceMotion = false;
  double _frozenAt = 0;

  /// Time for the drifting look effects: engine time, or a frozen instant under reduced motion.
  double _lookClock(double t) => _reduceMotion ? _frozenAt : t;

  /// The animation clocks of the city layer (tests look at them).
  @visibleForTesting
  CityFx get cityFx => _cityFx;

  @override
  void initState() {
    super.initState();
    _sub = engine.events.listen(_onEvent);
    engine.addListener(_syncOwned);
    _gestures = StageGestureHandler(camera: widget.camera, onTap: _onTap);
    _initDistricts();
    LandmarkArt.instance.ensureManifest();
    MapLook.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (r && !_reduceMotion) _frozenAt = engine.time;
    _reduceMotion = r;
  }

  @override
  void didUpdateWidget(covariant StageView old) {
    super.didUpdateWidget(old);
    if (old.camera != widget.camera) {
      _gestures = StageGestureHandler(camera: widget.camera, onTap: _onTap);
      final g = _geo;
      if (g != null) widget.camera.attach(g.layout);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    engine.removeListener(_syncOwned);
    _fadeTicker?.dispose();
    _fadeClock.dispose();
    super.dispose();
  }

  /// The geometry under the camera's current state (painters, events and taps all go through here).
  StageGeometry? get _synced {
    final g = _geo;
    g?.applyCamera(widget.camera.camera);
    return g;
  }

  Offset _project(Offset framePt) => _synced!.pt(framePt);

  // ---- districts: bounds follow the owned set, developed layers load lazily and fade in ------------------

  bool _disposed = false;
  ModalRoute<dynamic>? _route;

  /// Districts the geometry's camera bounds were computed for.
  final Set<String> _owned = {};
  final Set<String> _requested = {};

  /// Developed layers that are decoded but wait for the map to be on screen (a dialog covers it) before they fade in.
  final Set<String> _fadeWait = {};

  /// Fade-in start (on [_fadeClock]) of the layers that are fading.
  final Map<String, double> _fadeStart = {};
  final ValueNotifier<double> _fadeClock = ValueNotifier<double>(0);
  Ticker? _fadeTicker;

  /// Seconds the developed layer of a bought district takes to fade in over the wild ground.
  static const double fadeSeconds = 0.9;

  /// Alpha of the developed layer of district [id] right now (1 once it has faded in, 0 while it waits).
  double districtAlpha(String id) {
    if (_fadeWait.contains(id)) return 0;
    final s = _fadeStart[id];
    if (s == null) return 1;
    return Curves.easeOut.transform(((_fadeClock.value - s) / fadeSeconds).clamp(0.0, 1.0));
  }

  void _initDistricts() {
    _owned.addAll(engine.s.city.districts);
    _loadOwnedDistricts();
  }

  /// Keeps the camera bounds and the loaded layers in step with the districts the engine says are owned.
  /// The +x % labels keep this far from the screen edges: clear of the offer button / income bubbles at the right.
  static const double _adjInset = 72;

  void _syncOwned() {
    if (_disposed) return;
    final now = engine.s.city.districts;
    if (now.length == _owned.length && _owned.containsAll(now)) return;
    _owned
      ..clear()
      ..addAll(now);
    final g = _geo;
    if (g != null) {
      g.updateBounds(StageGeometry.boundsFor(assets.scene, assets.city, _owned));
      widget.camera.attach(g.layout);
      g.applyCamera(widget.camera.camera);
    }
    _loadOwnedDistricts();
    assets.notifyDistrictsChanged(); // the background repaints with the new set of districts
  }

  /// Decodes the layers of the owned districts that are not decoded yet (once each) and fades them in.
  void _loadOwnedDistricts() {
    for (final d in assets.city.districts) {
      if (d.isCore || !_owned.contains(d.id) || !_requested.add(d.id)) continue;
      final had = assets.districtLoaded(d.id);
      assets.ensureDistrict(d.id).then((layer) {
        if (_disposed || layer == null || had) return;
        _fadeWait.add(d.id);
        _startFadeTicker();
      });
    }
  }

  bool get _mapVisible => _route?.isCurrent ?? true;

  void _startFadeTicker() {
    final t = _fadeTicker ??= createTicker(_onFadeTick);
    if (!t.isActive) t.start();
  }

  void _onFadeTick(Duration elapsed) {
    if (_disposed) return;
    final now = elapsed.inMicroseconds / 1e6;
    if (_fadeWait.isNotEmpty && _mapVisible) {
      for (final id in _fadeWait) {
        _fadeStart[id] = now;
      }
      _fadeWait.clear();
    }
    _fadeStart.removeWhere((_, s) => now - s >= fadeSeconds);
    _fadeClock.value = now;
    if (_fadeStart.isEmpty && _fadeWait.isEmpty) _fadeTicker?.stop();
  }

  // ---- overlay geometry lives in StageGeometry (testable) ----------------------------

  Rect bubbleRect(StageGeometry g, int lane, double amountWidth) => g.bubbleRect(lane, amountWidth);
  Rect arrowRect(StageGeometry g, int lane) => g.arrowRect(lane);
  Rect priceRect(StageGeometry g, int lane) => g.priceRect(lane);
  Offset goldCenter(StageGeometry g, int spot) => g.goldCenter(spot);
  Offset vipCenter(StageGeometry g, Customer c) => g.vipCenter(c.lane, c.x);

  /// Number of lanes the loaded pictures cover (engine and pictures can briefly disagree while a new stage loads).
  int get _lanes => math.min(engine.lanes, assets.scene.plots.length);

  void _onEvent(GameEvent e) {
    if (e is IncidentHandled || (e is DisasterEnded && e.stars > 0)) _live?.cheer();
    final g = _synced;
    if (g == null) return;
    if (e is BubbleCollected && e.lane >= _lanes) return;
    if (e is VipServed && e.b >= _lanes) return;
    if (e is AutoCollected && e.b >= _lanes) return;
    if (e is BuildingBuilt && e.b >= _lanes) return;
    if (e is BuildingUpgraded && e.b >= _lanes) return;
    final fx = widget.fx;
    final now = engine.time;
    // Effects live in FRAME space (FxPainter projects them with the camera of every frame), so they stay on the
    // world while the camera moves; sizes / speeds stay in dp.
    switch (e) {
      case BubbleCollected(:final lane, :final amount, :final combo):
        final c = bubbleRect(g, lane, 40).center;
        fx.floaters.add(Floater(g.toFrame(c), '+${fmtNum(amount)}', Colors.white, now, size: math.min(26, 17 + combo * 1.5), life: 1.0));
        widget.onCollectFx?.call(c, math.min(10, 4 + combo * 2));
      case GoldCollected(:final spot, :final amount):
        final c = goldCenter(g, spot);
        fx.floaters.add(Floater(g.toFrame(c), '+${fmtNum(amount)}', Pal.gold, now, size: 24, life: 1.3));
        fx.burst(g.toFrame(c), now, count: 18, power: 1.4);
        widget.onCollectFx?.call(c, 12);
      case VipServed(:final b, :final amount):
        final c = g.pt(assets.scene.plots[b].anchor).translate(0, -70 * g.zoom);
        fx.floaters.add(Floater(g.toFrame(c), '+${fmtNum(amount)}', Pal.gold, now, size: 24, life: 1.3));
        fx.burst(g.toFrame(c), now, count: 18, power: 1.4);
        widget.onCollectFx?.call(c, 12);
      case AutoCollected(:final b, :final amount):
        final c = bubbleRect(g, b, 40).center;
        fx.floaters.add(Floater(g.toFrame(c), '+${fmtNum(amount)}', Pal.cream, now, size: 13, life: 0.8));
      case BuildingBuilt(:final b):
        final a = assets.scene.plots[b].anchor;
        fx.popStart[b] = now;
        fx.dust(a.translate(0, 12 / g.ws), now, spread: 150 * g.ws);
        fx.burst(a.translate(0, -60 / g.ws), now, count: 14, power: 1.1);
      case BuildingUpgraded(:final b, :final newForm):
        final a = assets.scene.plots[b].anchor;
        fx.popStart[b] = now;
        fx.dust(a.translate(0, 12 / g.ws), now, spread: (newForm ? 190 : 120) * g.ws);
        if (newForm) fx.burst(a.translate(0, -70 / g.ws), now, count: 26, power: 1.5);
      // ---- Mayor Campaign: a site goes up (dust), the building pops, a district is bought, rent coins, thanks ----
      case BuildStarted(:final parcel):
        final p = assets.city.parcel(parcel);
        if (p == null) return;
        fx.dust(p.anchor.translate(0, 10), now, spread: 120 * g.ws);
      case BuildFinished(:final parcel, :final level, :final type):
        final p = assets.city.parcel(parcel);
        if (p == null) return;
        final calm = fx.budget.reduceMotion;
        final cfg = engine.cityCfg;
        final big = cfg != null && level >= (cfg.type(type)?.maxLevel ?? 99) && level > 1;
        if (level <= 1) {
          // a new building falls onto its pad; the squash and the dust start where it lands
          // neighbours that gain: one pulse and the number floating over each (worked out now, shown on landing)
          final gains = cfg == null ? const <int, double>{} : adjacencyGains(cfg, engine.s.city.parcels, parcel);
          final scale = g.ws;
          if (calm) {
            // reduce motion: no falling, no dust; the neighbours' numbers still say what the building gives
            _cityFx.parcelPop[parcel] = now;
            for (final e in gains.entries) {
              final q = assets.city.parcel(e.key);
              if (q != null) fx.floaters.add(Floater(q.anchor.translate(0, -90), '+${e.value.round()}%', const Color(0xFF3DDC84), now, size: 18, life: 1.4, sideInset: _adjInset));
            }
            return;
          }
          _cityFx.parcelDrop[parcel] = now;
          _cityFx.parcelPop[parcel] = now + CityFx.dropSeconds;
          _cityFx.later.add((
            at: now + CityFx.dropSeconds,
            run: (t) {
              fx.dust(p.anchor.translate(0, 12), t, spread: 150 * scale);
              fx.burst(p.anchor.translate(0, -80), t, count: 14, power: 1.2);
              for (final e in gains.entries) {
                final q = assets.city.parcel(e.key);
                if (q == null) continue;
                _cityFx.adjPulse[e.key] = t;
                fx.floaters.add(Floater(q.anchor.translate(0, -90), '+${e.value.round()}%', const Color(0xFF3DDC84), t, size: 18, life: 1.4, sideInset: _adjInset));
              }
            },
          ));
        } else if (level > 1) {
          _cityFx.parcelPop[parcel] = now;
          if (!calm) _cityFx.parcelShine[parcel] = now;
          _cityFx.levelBadge[parcel] = (born: now, level: level, milestone: big);
          fx.dust(p.anchor.translate(0, 12), now, spread: (big ? 230 : 190) * g.ws);
          fx.burst(p.anchor.translate(0, -80), now, count: big ? 30 : 22, power: big ? 1.6 : 1.2);
        } else {
          _cityFx.parcelPop[parcel] = now;
        }
      case DistrictBought():
        // bounds + the developed layer now; the camera move to the district belongs to the screen that knows whether a
        // dialog covers the map (HomeScreen, `StageCameraController.focusRect`)
        _syncOwned();
      case LandmarkStageDone(:final id):
        // a finished landmark stage: the monument on the map pops with a flash and a few sparks (budgeted like every burst)
        _cityFx.landmarkPop[id] = now;
        _cityFx.lastLandmark = id;
        final spot = LandmarkArt.instance.spot(assets.scene.stage);
        if (spot != null) {
          fx.burst(spot.anchor.translate(0, -300 * spot.scale), now, count: 6, power: 1.2);
        }
      case ProblemSpawned(:final id):
        _cityFx.problemBorn[id] = now;
      case ProblemSolved(:final id, :final byMayor):
        final at = _cityFx.problemFrame.remove(id);
        _cityFx.problemBorn.remove(id);
        if (byMayor && at != null && mounted) {
          fx.floaters.add(Floater(at, AppLocalizations.of(context).cityThanks, Pal.cash, now, size: 17, life: 1.5));
          fx.burst(at, now, count: 16, power: 1.0, colors: const [Pal.cash, Pal.white, Pal.gold]);
        }
      default:
    }
  }

  TextPainter _amount(double v) => _text(fmtNum(v), 16, Pal.ink);

  /// A tap (press that never left the slop) at screen point [local]. Returns true when it hit something that
  /// reacts (VIP, gold, badge, bubble, price, building) - an empty-ground tap may become half of a double tap.
  bool _onTap(Offset local) {
    final g = _synced;
    if (g == null) return false;
    final p = local;
    final u = g.u;
    // 1) VIP bubble / customer
    for (final c in engine.customers) {
      if (!c.vip || c.served) continue;
      final r = Rect.fromCenter(center: vipCenter(g, c), width: 64 * u, height: 64 * u).expandToInclude(
          Rect.fromCenter(center: g.pt(assets.scene.paths[c.lane].at(c.x)).translate(0, -30 * g.zoom), width: 56 * g.zoom, height: 72 * g.zoom));
      if (r.contains(p)) {
        engine.serveVip(c.id);
        return true;
      }
    }
    // 2) gold coin
    final gold = engine.goldSpot;
    if (gold != null && Rect.fromCenter(center: goldCenter(g, gold.spot), width: 72 * u, height: 72 * u).contains(p)) {
      engine.collectGold();
      return true;
    }
    // 3) money bubbles (>= 56dp targets); the upgrade dot is only a sign, the building tap opens its sheet
    for (var lane = 0; lane < _lanes; lane++) {
      if (!bubbleLanes().contains(lane)) continue;
      final r = bubbleRect(g, lane, _amount(engine.pending(lane)).width);
      if (StageGeometry.hit(r).inflate(2).contains(p)) {
        engine.collectBuilding(lane);
        return true;
      }
    }
    engine.registerTap();
    // 4) price button of an unbuilt plot: build at once
    for (var lane = 0; lane < _lanes; lane++) {
      if (!engine.isBuilt(lane) && pillReachable(lane) && priceRect(g, lane).contains(p)) {
        engine.select(lane);
        engine.buy(lane, BuyMode.one);
        return true;
      }
    }
    // 4a) incident marker and the resident with a request (the play layer sits above everything else)
    if (_tapIncident(g, p)) return true;
    if (_tapResident(g, p)) return true;
    // 4b) problem marker (above the buildings)
    if (_tapProblemMarker(g, p)) return true;
    // 4c) the landmark on the reserved spot of the city, then parcels (empty pad, site, building) and the "for sale" boards
    if (_tapLandmark(g, p)) return true;
    if (_tapParcelOrSign(g, p)) return true;
    // 5) income building / rubble: the nearest whose area contains the tap
    var best = -1;
    var bestD = double.infinity;
    for (var lane = 0; lane < _lanes; lane++) {
      final form = engine.formOf(lane).clamp(1, 3);
      final layer = engine.isBuilt(lane) ? assets.building(lane, form) : assets.rubble(lane);
      if (layer == null) continue;
      final r = g.rect(layer.rect).inflate(6);
      if (!r.contains(p)) continue;
      final d = (g.pt(assets.scene.plots[lane].anchor).translate(0, -40 * g.zoom) - p).distance;
      if (d < bestD) {
        best = lane;
        bestD = d;
      }
    }
    if (best >= 0) {
      engine.select(best);
      widget.onLaneTap(best);
      return true;
    }
    widget.onLaneTap(-1);
    return false;
  }

  /// The lanes whose money bubble is shown: at most [maxBubbles], the fullest first (the rest keeps filling and is
  /// collected by the free auto-collect or when it climbs into the top).
  static const int maxBubbles = 3;
  Set<int> bubbleLanes() {
    final g = _geo;
    // a bubble never sits under the top row or the bottom bar (plan 3.4): it waits until the camera shows it clear of them
    bool clear(int l) {
      if (g == null) return true;
      final r = g.bubbleRect(l, 40);
      final block = widget.blockBelowY?.value;
      if (block != null && r.bottom > block) return false;
      return r.top >= g.insets.top && r.bottom <= g.view.height - g.insets.bottom;
    }

    final c = <(int, double)>[
      for (var l = 0; l < _lanes; l++)
        if (engine.isBuilt(l) && engine.pending(l) > 0.0001 && clear(l)) (l, engine.pending(l) / math.max(1e-9, engine.pendingCap(l)))
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return {for (final x in c.take(maxBubbles)) x.$1};
  }

  /// First-minute rule: an unbuilt lot offers its price pill only when the price is within reach
  /// (`first_minute.json`); farther lots show a quiet "later" mark instead. Records the moment a lot became reachable
  /// (for the small pop) and the cheapest reachable lot (the one that gets the glow).
  final Map<int, double> _pillReachedAt = {};
  final Set<int> _pillSeen = {};

  bool pillReachable(int lane) {
    final cost = engine.eco.upgradeCost(engine.stageCfg, lane, 0);
    final ok = engine.cfg.firstMinute.reachable(cost, engine.s.coins, engine.incomePerSecond);
    if (ok) {
      if (_pillSeen.add(lane)) {
        // First seen already reachable (fresh load): no pop; a lot that was locked before pops now.
        _pillReachedAt[lane] = _pillLockedBefore.contains(lane) ? engine.time : -1e9;
      }
    } else {
      _pillSeen.remove(lane);
      _pillLockedBefore.add(lane);
    }
    return ok;
  }

  final Set<int> _pillLockedBefore = {};

  /// The cheapest reachable unbuilt lot (-1 when none).
  int get _cheapestPillLane {
    var best = -1;
    var bestCost = double.infinity;
    for (var l = 0; l < _lanes; l++) {
      if (engine.isBuilt(l)) continue;
      final c = engine.eco.upgradeCost(engine.stageCfg, l, 0);
      if (c < bestCost && engine.cfg.firstMinute.reachable(c, engine.s.coins, engine.incomePerSecond)) {
        best = l;
        bestCost = c;
      }
    }
    return best;
  }

  bool _arrowVisible(int lane) {
    final q = engine.quote(lane, BuyMode.one);
    if (!(q.canAfford && !q.atCap && !q.locked)) return false;
    final block = widget.blockBelowY?.value;
    final g = _geo;
    return block == null || g == null || g.arrowRect(lane).bottom <= block;
  }

  @override
  Widget build(BuildContext context) {
    _route = ModalRoute.of(context);
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      if (_geo == null || _geo!.view != size || _geo!.insets != widget.insets || _geo!.scene != assets.scene) {
        _owned
          ..clear()
          ..addAll(engine.s.city.districts);
        final g = StageGeometry(view: size, scene: assets.scene, insets: widget.insets, bounds: StageGeometry.boundsFor(assets.scene, assets.city, _owned));
        // gold spots are chosen once per layout in fit-view space (the geometry starts at the fit camera)
        g.pickGoldSpots([
          for (var l = 0; l < assets.scene.plots.length; l++) StageGeometry.hit(g.bubbleRect(l, 64)),
          ...g.markerRects(assets.city),
        ]);
        _geo = g;
        widget.camera.attach(g.layout);
        g.applyCamera(widget.camera.camera);
        widget.geometryOut?.value = g;
      }
      final geo = _synced!;
      return ClipRect(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _gestures.down,
          onPointerMove: _gestures.move,
          onPointerUp: _gestures.up,
          onPointerCancel: _gestures.cancel,
          onPointerSignal: _gestures.signal,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _BackgroundPainter(geo, assets, widget.camera, engine, this)),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _WorldPainter(
                    engine: engine,
                    geo: geo,
                    assets: assets,
                    atlas: widget.atlas,
                    fx: widget.fx,
                    selected: widget.selectedLane,
                    camera: widget.camera,
                    state: this,
                    repaint: widget.frame,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: FxPainter(widget.fx, () => engine.time, widget.frame, project: _project)),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// ---------------------------------------------------------------------------------------

final Paint _imagePaint = Paint()
  ..filterQuality = FilterQuality.high
  ..isAntiAlias = true;

/// The wild frame, then the developed layer of every owned district (back to front, fading in when just bought).
class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.geo, this.assets, this.camera, this.engine, this.state)
      : super(repaint: Listenable.merge([camera, assets.districtRevision, state._fadeClock]));
  final StageGeometry geo;
  final StageAssets assets;
  final StageCameraController camera;
  final GameEngine engine;
  final _StageViewState state;

  @override
  void paint(Canvas canvas, Size size) {
    geo.applyCamera(camera.camera);
    final img = assets.bg;
    final frame = assets.scene.frame;
    final visible = geo.visibleFrame;
    // Beyond the baked frame (the camera may go past it): mirrored copies of the frame fading into the edge colours.
    // They are painted first and grow a little under the frame's edge; the frame is then clipped to whole device
    // pixels (no anti-aliased edge pixel where ground and developed layer are stacked, see WorldExtension.snapInward).
    // [reach] = a few px more than the viewport, so the border of the screen never shows a sliver.
    final reach = visible.inflate(3 / geo.ws);
    final extend = WorldExtension.needed(frame, reach);
    final dst = Rect.fromLTWH(geo.origin.dx, geo.origin.dy, frame.width * geo.ws, frame.height * geo.ws);
    if (extend) {
      paintWorldExtension(canvas, frame: frame, visible: reach, origin: geo.origin, ws: geo.ws, edges: assets.scene.extend, sources: mirrorSources());
      canvas.save();
      canvas.clipRect(WorldExtension.snapInward(dst, WorldExtension.deviceScale(canvas)), doAntiAlias: false);
    }
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, _imagePaint);
    for (final d in assets.city.districts) {
      if (d.isCore || !engine.s.city.owns(d.id)) continue;
      final l = assets.districtLayer(d.id);
      if (l == null || !l.rect.overlaps(visible)) continue;
      final alpha = state.districtAlpha(d.id);
      if (alpha <= 0) continue;
      final paint = alpha >= 1
          ? _imagePaint
          : (Paint()
            ..filterQuality = FilterQuality.high
            ..isAntiAlias = true
            ..color = Color.fromRGBO(255, 255, 255, alpha));
      canvas.drawImageRect(l.image, Rect.fromLTWH(0, 0, l.image.width.toDouble(), l.image.height.toDouble()), geo.rect(l.rect), paint);
    }
    if (extend) canvas.restore();
  }

  /// The pictures of the frame as they look now (wild ground, then the developed layer of every owned district that
  /// is decoded, with its fade-in alpha): what the mirrored copies outside the frame show too.
  List<MirrorSource> mirrorSources() => [
        MirrorSource(assets.bg, Offset.zero & assets.scene.frame),
        for (final d in assets.city.districts)
          if (!d.isCore && engine.s.city.owns(d.id) && assets.districtLayer(d.id) != null)
            MirrorSource(assets.districtLayer(d.id)!.image, assets.districtLayer(d.id)!.rect, state.districtAlpha(d.id)),
      ];

  @override
  bool shouldRepaint(covariant _BackgroundPainter old) => old.geo != geo || old.assets != assets || old.engine != engine;
}

final Map<String, TextPainter> _tpCache = {};

TextPainter _text(String s, double size, Color color, {FontWeight weight = FontWeight.w900}) {
  final key = '$s|$size|${color.toARGB32()}|${weight.value}';
  return _tpCache.putIfAbsent(key, () {
    if (_tpCache.length > 400) _tpCache.clear();
    return TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: weight, color: color, height: 1.1)),
      textDirection: TextDirection.ltr,
    )..layout();
  });
}

class _Item {
  _Item(this.depth, this.draw, this.order);
  final double depth;
  final void Function() draw;

  /// Tie-break of equal depths (Dart's sort is not stable): plots, then customers, then parcels and boards.
  final int order;
}

class _WorldPainter extends CustomPainter {
  _WorldPainter({
    required this.engine,
    required this.geo,
    required this.assets,
    required this.atlas,
    required this.fx,
    required this.selected,
    required this.camera,
    required this.state,
    required Listenable repaint,
  }) : super(repaint: Listenable.merge([repaint, camera, selected]));

  final GameEngine engine;
  final StageGeometry geo;
  final StageAssets assets;
  final SpriteAtlas atlas;
  final FxState fx;
  final ValueListenable<int?> selected;
  final StageCameraController camera;
  final _StageViewState state;

  late Canvas _c;
  double _growth = 0;

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    geo.applyCamera(camera.camera);
    final t = engine.time;

    // Everything that stands on the ground is sorted by its ground anchor (the plots' depth values, extended to any
    // frame y by SceneInfo.depthAtY), so a taller sprite hides what is behind it: plots, walking customers, parcels
    // (signs, sites, buildings) and the "for sale" boards of the districts not bought yet.
    _lookGround(size, state._lookClock(t));
    _growth = _lookGrowth();
    final items = <_Item>[];
    for (var lane = 0; lane < state._lanes; lane++) {
      items.add(_Item(assets.scene.plots[lane].depth.toDouble(), () => _plot(lane, t), 0));
    }
    final vips = <Customer>[];
    for (final c in engine.customers) {
      if (c.vip) vips.add(c);
      items.add(_Item(assets.scene.paths[c.lane].depthAt(c.x) + 0.01, () => _customer(c, t), 1));
    }
    _cityItems(items);
    items.sort((a, b) {
      final d = a.depth.compareTo(b.depth);
      return d != 0 ? d : a.order.compareTo(b.order);
    });
    for (final it in items) {
      it.draw();
    }
    _lookWash(size);
    _clouds(size, t);
    _birds(size, t);
    _live(t, size);

    // UI overlays above the world (each one is drawn at unit scale around its own anchor, then scaled by geo.u).
    final shown = state.bubbleLanes();
    for (var lane = 0; lane < state._lanes; lane++) {
      if (engine.isBuilt(lane)) {
        if (shown.contains(lane)) _bubble(lane, t);
        if (state._arrowVisible(lane)) _arrow(lane, t);
      } else {
        _pricePill(lane, t);
      }
    }
    _problemMarkers(t);
    _playMarkers(t);
    final gold = engine.goldSpot;
    if (gold != null) _gold(gold, t);
    for (final v in vips) {
      _vipBubble(v, t);
    }
  }

  /// Unit-scale drawing space around [center]: 1 local unit = `geo.u` dp.
  void _beginUi(Offset center) {
    _c.save();
    _c.translate(center.dx, center.dy);
    if (geo.u != 1) _c.scale(geo.u);
  }

  // ---- world ------------------------------------------------------------------------

  void _drawLayer(LayerImage l, {double sx = 1, double sy = 1, Offset? pivot}) {
    final dst = geo.rect(l.rect);
    final src = Rect.fromLTWH(0, 0, l.image.width.toDouble(), l.image.height.toDouble());
    if (sx == 1 && sy == 1) {
      _c.drawImageRect(l.image, src, dst, _imagePaint);
      return;
    }
    final p = pivot ?? dst.bottomCenter;
    _c.save();
    _c.translate(p.dx, p.dy);
    _c.scale(sx, sy);
    _c.translate(-p.dx, -p.dy);
    _c.drawImageRect(l.image, src, dst, _imagePaint);
    _c.restore();
  }

  void _plot(int lane, double t) {
    final built = engine.isBuilt(lane);
    final anchor = geo.pt(assets.scene.plots[lane].anchor);
    if (selected.value == lane) _selectionRing(anchor, t);
    final pop = fx.popProgress(lane, t);
    final sq = pop > 0 ? math.sin(pop * math.pi) : 0.0;
    final sx = 1 + 0.06 * sq * (pop < 0.5 ? 1 : -0.6);
    final sy = 1 - 0.09 * sq * (pop < 0.5 ? 1 : -0.7);
    if (!built) {
      final r = assets.rubble(lane);
      if (r != null) _drawLayer(r);
      return;
    }
    final l = assets.building(lane, engine.formOf(lane).clamp(1, 3));
    if (l != null) {
      _drawLayer(l, sx: sx, sy: sy, pivot: anchor);
      _smoke(lane, l, t);
    }
  }

  // ---- ambient life: images only, every position is a function of engine time ------------------

  void _drawAmb(SpriteEntry e, Offset center, double w, {double alpha = 1, double rot = 0, bool flip = false}) {
    final h = w * e.height / e.width;
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true
      ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
    _c.save();
    _c.translate(center.dx, center.dy);
    if (rot != 0) _c.rotate(rot);
    if (flip) _c.scale(-1, 1);
    _c.drawImageRect(e.image, Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()), Rect.fromCenter(center: Offset.zero, width: w, height: h), p);
    _c.restore();
  }

  /// Band of the visible world just under the HUD cards where clouds and birds travel.
  (double, double) _skyBand(Size size) {
    final top = geo.insets.top + 6;
    final usable = size.height - geo.insets.top - geo.insets.bottom;
    return (top, math.max(60.0, usable * 0.30));
  }

  /// Half-speed parallax of the sky with the camera (clouds and birds belong to the screen, not the frame).
  Offset get _parallax => (geo.origin - geo.layout.fitOrigin) * 0.5;

  double _skyY(Size size, double y) {
    final top = geo.insets.top + 6;
    return y.clamp(top, math.max(top, size.height - geo.insets.bottom - 30)).toDouble();
  }

  // (sprite, width dp, height within the band 0..1, speed dp/s, start phase 0..1, alpha <= 0.6)
  static const List<(int, double, double, double, double, double)> _cloudSpec = [
    (0, 190, 0.08, 7, 0.10, 0.55),
    (1, 150, 0.50, 11, 0.55, 0.50),
    (2, 220, 0.88, 5, 0.85, 0.45),
  ];

  /// Three slow clouds, parallax with the panning camera (half speed).
  void _clouds(Size size, double t) {
    final (top, band) = _skyBand(size);
    final par = _parallax;
    final u = geo.u;
    for (final c in _cloudSpec) {
      final e = atlas['amb_cloud_${c.$1}'];
      if (e == null) continue;
      final w = c.$2 * u;
      final span = size.width + w;
      final x = ((t * c.$4 + c.$5 * span + par.dx) % span) - w / 2;
      final y = _skyY(size, top + band * c.$3 + par.dy);
      _drawAmb(e, Offset(x, y), w, alpha: c.$6);
    }
  }

  static double _hash(int k) {
    final x = math.sin(k * 12.9898 + 4.1) * 43758.5453;
    return x - x.floorToDouble();
  }

  static const double _flight = 15;

  /// A small flock crosses the map every 25..45 s (the first one after 6 s); wing frames alternate.
  /// The sprites look down-right: rightward flights are drawn as is, leftward ones mirrored.
  void _birds(Size size, double t) {
    final e0 = atlas['amb_bird_0'], e1 = atlas['amb_bird_1'];
    if (e0 == null || e1 == null) return;
    var start = 6.0;
    var k = 0;
    while (true) {
      final next = start + 25 + 20 * _hash(k);
      if (t < next) break;
      start = next;
      k++;
    }
    final age = t - start;
    if (age < 0 || age > _flight) return;
    final dir = k.isEven ? 1.0 : -1.0;
    final u = age / _flight;
    final z = geo.u;
    final (top, band) = _skyBand(size);
    final x0 = dir > 0 ? -50 + (size.width + 100) * u : size.width + 50 - (size.width + 100) * u;
    final y0 = _skyY(size, top + band * (0.15 + 0.7 * _hash(k + 7)) + _parallax.dy);
    const offsets = [Offset(0, 0), Offset(-26, -13), Offset(-26, 15)];
    for (var i = 0; i < offsets.length; i++) {
      final o = offsets[i];
      final frame = ((t * 8 + i * 0.37).floor()) % 2;
      final pos = Offset(x0 + o.dx * dir * z, y0 + o.dy * z + math.sin(t * 2.2 + i) * 4);
      _drawAmb(frame == 0 ? e0 : e1, pos, 40 * z, flip: dir < 0);
    }
  }

  // Chimney tips as fractions of the building layer (per form 1..3).
  static const Map<BuildingId, List<List<Offset>>> _chimneys = {
    BuildingId.bakery: [
      [Offset(0.456, 0.05)],
      [Offset(0.44, 0.045), Offset(0.58, 0.05)],
      [Offset(0.52, 0.04), Offset(0.68, 0.03)],
    ],
    BuildingId.factory: [
      [Offset(0.585, 0.05)],
      [Offset(0.49, 0.04), Offset(0.56, 0.06)],
      [Offset(0.52, 0.03), Offset(0.58, 0.05)],
    ],
  };

  /// Smoke puffs: one every 0.6 s per chimney, rising and drifting right while they grow and fade.
  void _smoke(int lane, LayerImage l, double t) {
    final tips = _chimneys[engine.bld(lane).id]?[engine.formOf(lane).clamp(1, 3) - 1];
    if (tips == null) return;
    final r = geo.rect(l.rect);
    final f = geo.ws / 0.25;
    const life = 2.4, every = 0.6;
    for (var ci = 0; ci < tips.length; ci++) {
      final base = Offset(r.left + tips[ci].dx * r.width, r.top + tips[ci].dy * r.height);
      final shifted = t - ci * 0.3;
      final n0 = (shifted / every).floor();
      for (var j = 0; j < 4; j++) {
        final n = n0 - j;
        final age = shifted - n * every;
        if (age < 0 || age > life) continue;
        final e = atlas['amb_smoke_${n % 3}'];
        if (e == null) continue;
        final k = age / life;
        final pos = base + Offset((age * 9 + math.sin(age * 2 + n) * 2) * f, -age * 13 * f);
        _drawAmb(e, pos, (16 + 26 * k) * f, alpha: 0.65 * (1 - k) * math.min(1.0, age / 0.3));
      }
    }
  }

  /// Sparkle in the current (unit-scale UI) drawing space.
  void _spark(Offset c, double size, double t, double phase) {
    final e = atlas['amb_spark'];
    if (e == null) return;
    final k = 0.5 + 0.5 * math.sin(t * 5 + phase);
    _drawAmb(e, c, size * (0.6 + 0.6 * k), alpha: 0.35 + 0.65 * k, rot: t * 0.8 + phase);
  }

  void _selectionRing(Offset a, double t) {
    final k = geo.ws;
    final hw = 256 * k, hh = 128 * k;
    final pulse = 0.5 + 0.5 * math.sin(t * 5);
    final path = Path()
      ..moveTo(a.dx, a.dy - hh)
      ..lineTo(a.dx + hw, a.dy)
      ..lineTo(a.dx, a.dy + hh)
      ..lineTo(a.dx - hw, a.dy)
      ..close();
    _c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = Pal.gold.withValues(alpha: 0.7 + 0.3 * pulse),
    );
  }

  void _customer(Customer cu, double t) {
    final path = assets.scene.paths[cu.lane];
    final heading = path.heading(cu.dir);
    final edge = math.min(cu.x + 0.06, 1.06 - cu.x);
    final alpha = (edge / 0.12).clamp(0.0, 1.0);
    final base = cu.vip ? 'cust_vip' : 'cust_v${cu.variant % 4}';
    final w1 = math.sin(cu.phase) > 0 && atlas.has('${base}_d${heading}_w1');
    final e = atlas['${base}_d$heading${w1 ? '_w1' : ''}'];
    if (e == null) return;
    final bob = (math.sin(cu.phase) * 0.5 + 0.5) * 3 * geo.ws * 4;
    final feet = geo.pt(path.at(cu.x)).translate(0, -bob);
    final k = geo.ws * (cu.vip ? 1.15 : 1.0);
    final dst = Rect.fromLTWH(feet.dx - e.anchorX * k, feet.dy - e.anchorY * k, e.width * k, e.height * k);
    final p = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true
      ..color = Color.fromRGBO(255, 255, 255, alpha);
    _c.drawImageRect(e.image, Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()), dst, p);
  }

  // ---- overlays ---------------------------------------------------------------------

  void _drawCoinIcon(Offset center, double size) {
    final e = atlas['ui_coin'];
    if (e != null) {
      _c.drawImageRect(
        e.image,
        Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()),
        Rect.fromCenter(center: center, width: size, height: size),
        _imagePaint,
      );
    } else {
      _c.save();
      _c.translate(center.dx - size / 2, center.dy - size / 2);
      paintGameIcon(_c, Size(size, size), GameIcon.coin);
      _c.restore();
    }
  }

  void _bubble(int lane, double t) {
    final pending = engine.pending(lane);
    if (pending <= 0.0001) return;
    final full = engine.isFull(lane);
    final frac = (pending / math.max(1e-9, engine.pendingCap(lane))).clamp(0.0, 1.0);
    final tp = _text(fmtNum(pending), 16, Pal.ink);
    final r0 = state.bubbleRect(geo, lane, tp.width);
    final u = geo.u;
    final pulse = full ? 1 + 0.07 * math.sin(t * 9) : 1.0;
    // everything below is in unit space around the bubble centre
    final hw = r0.width / u * pulse / 2, hh = r0.height / u * pulse / 2;
    final fill = full ? const Color(0xFFFFD36B) : (frac > 0.6 ? const Color(0xFFFFF0C2) : Colors.white);
    final rr = RRect.fromLTRBR(-hw, -hh, hw, hh, const Radius.circular(24));
    // tail: a wedge from the bubble down to the roof of its building
    final roof = geo.roofY(assets.building(lane, engine.formOf(lane).clamp(1, 3))?.rect, lane);
    final tipY = math.max(hh + 10, (roof - 2 - r0.center.dy) / u);
    final tail = Path()
      ..moveTo(-9, hh - 2)
      ..lineTo(0, tipY)
      ..lineTo(9, hh - 2)
      ..close();
    // a bubble that is ready bobs gently (visual only: the tap rectangle stays put); still under reduced motion
    final bob = math.sin(state._lookClock(t) * 2.3 + lane * 1.7) * (full ? 3.2 : 1.8) * u;
    _beginUi(r0.center.translate(0, bob));
    _c.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = Colors.black26);
    _c.drawPath(tail, Paint()..color = fill);
    _c.drawPath(
      tail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = full ? const Color(0xFFE65100) : Pal.ink,
    );
    _c.drawRRect(rr, Paint()..color = fill);
    _c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = full ? const Color(0xFFE65100) : Pal.ink,
    );
    _drawCoinIcon(Offset(-hw + 26, 0), 34);
    tp.paint(_c, Offset(-hw + 46, -tp.height / 2));
    if (full) {
      _spark(Offset(hw - 6, -hh + 2), 26, t, lane * 1.3);
      _spark(Offset(-hw + 10, hh - 4), 17, t, lane * 1.3 + 2.1);
    }
    _c.restore();
  }

  /// Small red dot: an upgrade is affordable (a sign only, <= 12 dp).
  void _arrow(int lane, double t) {
    final r = state.arrowRect(geo, lane);
    _beginUi(r.center);
    const rad = 5.0;
    _c.drawCircle(const Offset(0, 1), rad, Paint()..color = Colors.black26);
    _c.drawCircle(Offset.zero, rad, Paint()..color = const Color(0xFFE53935));
    _c.drawCircle(
        Offset.zero,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white);
    _c.restore();
  }

  void _pricePill(int lane, double t) {
    final r = state.priceRect(geo, lane);
    final u = geo.u;
    if (!state.pillReachable(lane)) {
      // Far beyond the wallet: a small dim lock on the pad itself (not on its front edge, where the bubble of the plot behind
      // points), no price, no offer.
      _beginUi(geo.pt(assets.scene.plots[lane].anchor).translate(0, 28 * geo.ws));
      _c.drawCircle(const Offset(0, 2), 17, Paint()..color = Colors.black26);
      _c.drawCircle(Offset.zero, 17, Paint()..color = Pal.locked.withValues(alpha: 0.78));
      _c.drawCircle(
        Offset.zero,
        17,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Pal.ink.withValues(alpha: 0.5),
      );
      _c.save();
      _c.translate(-10, -10);
      paintGameIcon(_c, const Size(20, 20), GameIcon.lock, tint: Colors.white.withValues(alpha: 0.85));
      _c.restore();
      _c.restore();
      return;
    }
    final cost = engine.eco.upgradeCost(engine.stageCfg, lane, 0);
    final can = engine.s.coins >= cost;
    final best = state._cheapestPillLane == lane;
    final bob = math.sin(t * 4 + lane) * 2;
    final tp = _text(fmtNum(cost), 16, Colors.white);
    final w = tp.width + 78;
    final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, bob * 0.5), width: math.max(r.width / u, w), height: r.height / u), const Radius.circular(18));
    final since = engine.time - (state._pillReachedAt[lane] ?? -1e9);
    final pop = since >= 0 && since < 0.45 ? Curves.elasticOut.transform((since / 0.45).clamp(0.0, 1.0)) : 1.0;
    _beginUi(r.center);
    if (pop != 1.0) _c.scale(0.5 + 0.5 * pop);
    if (best) {
      final pulse = 0.5 + 0.5 * math.sin(t * 5);
      _c.drawRRect(pill.inflate(5 + 3 * pulse), Paint()..color = Pal.gold.withValues(alpha: 0.35 + 0.25 * pulse));
    }
    _c.drawRRect(pill.shift(const Offset(0, 3)), Paint()..color = Colors.black38);
    _c.drawRRect(pill, Paint()..color = can ? Pal.orange : Pal.locked);
    _c.drawRRect(
      pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Pal.ink,
    );
    _c.save();
    _c.translate(pill.left + 9, pill.top + (pill.height - 28) / 2);
    paintGameIcon(_c, const Size(28, 28), GameIcon.build, tint: Colors.white);
    _c.restore();
    _drawCoinIcon(Offset(pill.left + 52, pill.center.dy), 24);
    tp.paint(_c, Offset(pill.left + 68, pill.center.dy - tp.height / 2));
    _c.restore();
  }

  void _gold(GoldSpot gold, double t) {
    final center = state.goldCenter(geo, gold.spot);
    const c = Offset.zero;
    final pulse = 0.5 + 0.5 * math.sin(t * 8);
    final ttl = engine.cfg.goldTtl;
    final frac = (gold.ttl / ttl).clamp(0.0, 1.0);
    _beginUi(center);
    _c.drawCircle(c, 40 + 4 * pulse, Paint()..color = Pal.gold.withValues(alpha: 0.28 + 0.2 * pulse));
    _c.drawCircle(c, 31, Paint()..color = const Color(0xFFFFF3C4));
    _c.drawCircle(
      c,
      31,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Pal.ink,
    );
    _c.drawArc(
      Rect.fromCircle(center: c, radius: 36),
      -math.pi / 2,
      math.pi * 2 * frac,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFF9800),
    );
    _drawCoinIcon(c, 46);
    _spark(c.translate(24, -28), 28, t, 0.4);
    _spark(c.translate(-28, 20), 18, t, 2.6);
    _c.restore();
  }

  void _vipBubble(Customer cu, double t) {
    final center = state.vipCenter(geo, cu);
    const c = Offset.zero;
    final pulse = 0.5 + 0.5 * math.sin(t * 7);
    _beginUi(center);
    _c.drawCircle(c, 30 + 3 * pulse, Paint()..color = Pal.gold.withValues(alpha: 0.3 + 0.25 * pulse));
    _c.drawCircle(c, 24, Paint()..color = const Color(0xFFFFE082));
    _c.drawCircle(
      c,
      24,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Pal.ink,
    );
    _c.save();
    _c.translate(c.dx - 15, c.dy - 15);
    paintGameIcon(_c, const Size(30, 30), GameIcon.crown);
    _c.restore();
    _c.restore();
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) => true;
}
