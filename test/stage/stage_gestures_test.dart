import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/fx.dart';

import '../helpers.dart';

/// StageView alone on a 360 x 800 screen (no HUD): camera gestures and hit testing through the camera.
class _Rig {
  _Rig(this.engine, this.camera, this.assets, this.fx, this.geo, this.taps, this.collects, this.parcelTaps, this.districtTaps, this.problemTaps);
  final GameEngine engine;
  final StageCameraController camera;
  final StageAssets assets;
  final FxState fx;
  final ValueNotifier<StageGeometry?> geo;
  final List<int> taps;
  final List<(Offset, int)> collects;
  final List<int> parcelTaps;
  final List<String> districtTaps;
  final List<String> problemTaps;

  /// The repaint clock of the stage (the game bumps it every frame; a test that wants frames painted bumps it too).
  late ValueNotifier<int> frame;
  void _useFrame(ValueNotifier<int> f) => frame = f;

  StageGeometry get g => geo.value!;
  StageLayout get layout => g.layout;
  Offset get origin => g.origin;
  int get collected => engine.s.stats.collected;

  /// Screen centre of the money bubble of [lane] under the current camera.
  Offset bubble(int lane) => g.bubbleRect(lane, 40).center;

  /// A point on empty ground (no building layer, bubble, badge or price pill near it), nearest to [near].
  Offset emptySpot({Offset near = const Offset(180, 400)}) {
    Offset? best;
    var bestD = double.infinity;
    for (var y = 40.0; y < 760; y += 12) {
      for (var x = 24.0; x < 340; x += 12) {
        final p = Offset(x, y);
        var ok = true;
        // parcels, their markers and the district boards take taps too
        for (final pc in assets.city.parcels) {
          if (g.parcelTapRect(pc).inflate(40).contains(p)) ok = false;
        }
        for (final d in assets.city.districts) {
          if (!d.isCore && g.landSignTapRect(d).inflate(40).contains(p)) ok = false;
        }
        for (var lane = 0; lane < engine.lanes && ok; lane++) {
          final layers = [assets.rubble(lane), for (var f = 1; f <= 3; f++) assets.building(lane, f)];
          for (final l in layers) {
            if (l != null && g.rect(l.rect).inflate(40).contains(p)) ok = false;
          }
          if (g.bubbleRect(lane, 60).inflate(60).contains(p) || g.arrowRect(lane).inflate(40).contains(p) || g.priceRect(lane).inflate(40).contains(p)) {
            ok = false;
          }
        }
        if (ok && (p - near).distance < bestD) {
          best = p;
          bestD = (p - near).distance;
        }
      }
    }
    expect(best, isNotNull, reason: 'a free spot on the map');
    return best!;
  }

  /// A drag delta of the given size whose signs move the map towards the middle of its allowed range
  /// (never into an edge clamp, so the map moves by exactly the finger delta).
  Offset inward(double dx, double dy) {
    final o = origin;
    final lim = layout.originLimits(g.zoom);
    return Offset(o.dx < lim.center.dx ? dx.abs() : -dx.abs(), o.dy < lim.center.dy ? dy.abs() : -dy.abs());
  }

  /// Puts the camera at [zoom] with the frame point under screen point [at] kept (no animation).
  void zoomTo(double zoom, [Offset at = const Offset(180, 400)]) => camera.jumpTo(layout.zoomAround(camera.camera, at, zoom));
}

Future<_Rig> _pump(WidgetTester t, {List<int> levels = const [2, 1, 1], double pending = 5, void Function(GameEngine e)? setup}) async {
  await setScreen(t, 360, 800, dpr: 2);
  final (assetMap, atlas) = await loadStageAssets(t, scale: 0.25);
  final assets = assetMap[0]!;
  final engine = newEngine(seed: 3);
  for (var i = 0; i < levels.length; i++) {
    engine.s.levels[i] = levels[i];
    engine.s.pending[i] = pending;
  }
  engine.s.coins = 0; // no upgrade badges
  setup?.call(engine);
  final camera = StageCameraController(vsync: t);
  final fx = FxState(5, 5);
  final frameClock = ValueNotifier(0);
  final geo = ValueNotifier<StageGeometry?>(null);
  final taps = <int>[];
  final collects = <(Offset, int)>[];
  final parcelTaps = <int>[];
  final districtTaps = <String>[];
  final problemTaps = <String>[];
  addTearDown(camera.dispose);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: StageView(
        engine: engine,
        assets: assets,
        atlas: atlas,
        frame: frameClock,
        fx: fx,
        selectedLane: ValueNotifier<int?>(null),
        camera: camera,
        insets: const EdgeInsets.only(top: 190, bottom: 90),
        onLaneTap: taps.add,
        geometryOut: geo,
        onCollectFx: (from, coins) => collects.add((from, coins)),
        onParcelTap: parcelTaps.add,
        onDistrictTap: districtTaps.add,
        onProblemTap: problemTaps.add,
      ),
    ),
  ));
  await t.pump();
  return _Rig(engine, camera, assets, fx, geo, taps, collects, parcelTaps, districtTaps, problemTaps).._useFrame(frameClock);
}

/// Runs a camera animation to its end (the first frame of a ticker only starts its clock).
Future<void> _settle(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 16));
  await t.pump(const Duration(milliseconds: 800));
}

Future<void> _tapAt(WidgetTester t, Offset p, int ms) async {
  final g = await t.createGesture();
  await g.down(p, timeStamp: Duration(milliseconds: ms));
  await g.up(timeStamp: Duration(milliseconds: ms + 40));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  testWidgets('tap on a bubble collects it at zoom 1.0 (same as before the camera)', (t) async {
    final r = await _pump(t);
    expect(r.g.zoom, 1.0);
    expect(r.engine.pending(1), greaterThan(0));
    final before = r.collected;
    final at = r.bubble(1);
    await t.tapAt(at);
    await t.pump();
    expect(r.engine.pending(1), 0);
    expect(r.engine.pending(0), greaterThan(0), reason: 'only the tapped building was collected');
    expect(r.collected, before + 1);
    expect(r.collects.single.$1, at, reason: 'coins fly from the bubble');
    expect(r.fx.floaters.length, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('tap on a bubble still collects at zoom 1.6 after panning; floaters/coins follow the camera', (t) async {
    final r = await _pump(t);
    // put the market's bubble near the middle of the screen at zoom 1.6, then pan by a real drag
    final f = r.g.toFrame(r.bubble(1));
    r.camera.jumpTo(r.layout.focus(f, const Offset(200, 330), 1.6));
    await t.pump();
    expect(r.g.zoom, closeTo(1.6, 1e-9));
    final spot = r.emptySpot(near: const Offset(60, 700));
    final o0 = r.origin;
    final d = r.inward(22, 37);
    await t.dragFrom(spot, d);
    await t.pump();
    expect((r.origin - o0 - d).distance, lessThan(1e-6), reason: 'the map followed the finger exactly');
    expect(r.engine.pending(1), greaterThan(0), reason: 'a drag never collects');
    expect(r.camera.userEpoch, greaterThan(0));
    final at = r.bubble(1);
    expect(at.dx, inInclusiveRange(10, 350));
    expect(at.dy, inInclusiveRange(10, 790));
    // bubbles are drawn at 1.3x, so the hit target grew with them
    expect(r.g.bubbleRect(1, 40).height, closeTo(48 * 1.3, 1e-9));
    final before = r.collected;
    await t.tapAt(at);
    await t.pump();
    expect(r.engine.pending(1), 0);
    expect(r.collected, before + 1);
    expect(r.collects.single.$1, at, reason: 'the coin fly starts at the bubble on screen');
    // the floater lives in frame space: it is exactly where the bubble was in the world
    expect(r.fx.floaters.single.pos, predicate<Offset>((p) => (p - r.g.toFrame(at)).distance < 1e-6));
    // moving the camera moves the floater with the world
    final screenBefore = r.g.pt(r.fx.floaters.single.pos);
    final shift = r.inward(12, 0).dx;
    r.camera.panBy(Offset(shift, 0));
    await t.pump();
    expect((r.g.pt(r.fx.floaters.single.pos) - screenBefore).dx, closeTo(shift, 1e-6));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a drag that starts on a bubble pans the map and does not collect', (t) async {
    final r = await _pump(t);
    final f = r.g.toFrame(r.bubble(1));
    r.camera.jumpTo(r.layout.focus(f, const Offset(180, 380), 1.5));
    await t.pump();
    final at = r.bubble(1);
    final o0 = r.origin;
    final d = r.inward(30, 24);
    await t.dragFrom(at, d);
    await t.pump();
    expect(r.engine.pending(1), greaterThan(0));
    expect(r.collected, 0);
    expect((r.origin - o0 - d).distance, lessThan(1e-6));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a press that stays inside the slop is still a tap', (t) async {
    final r = await _pump(t);
    final at = r.bubble(0);
    final g = await t.startGesture(at);
    await g.moveBy(const Offset(4, -3));
    await g.up();
    await t.pump();
    expect(r.engine.pending(0), 0);
    expect(r.camera.userEpoch, 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('drag pans and is clamped so the frame always covers the screen', (t) async {
    final r = await _pump(t);
    r.zoomTo(1.8);
    await t.pump();
    final spot = r.emptySpot();
    final o0 = r.origin;
    final d = r.inward(35, 50);
    await t.dragFrom(spot, d);
    await t.pump();
    expect((r.origin - o0 - d).distance, lessThan(1e-6));
    // shove it far beyond every edge
    for (final d in const [Offset(900, 900), Offset(-900, -900), Offset(900, -900), Offset(-900, 900)]) {
      await t.dragFrom(const Offset(180, 400), d, touchSlopX: 0, touchSlopY: 0);
      await t.pump();
      final o = r.origin, lim = r.layout.originLimits(r.g.zoom);
      expect(o.dx, inInclusiveRange(lim.left - 1e-9, lim.right + 1e-9));
      expect(o.dy, inInclusiveRange(lim.top - 1e-9, lim.bottom + 1e-9));
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pinch zooms around the focal point (and clamps at 2.0)', (t) async {
    final r = await _pump(t);
    const c = Offset(170, 420);
    final framePt = r.g.toFrame(c);
    final a = await t.startGesture(c + const Offset(-30, 0), pointer: 1);
    final b = await t.startGesture(c + const Offset(30, 0), pointer: 2);
    await a.moveTo(c + const Offset(-45, 0));
    await b.moveTo(c + const Offset(45, 0));
    await t.pump();
    expect(r.g.zoom, closeTo(1.5, 1e-9), reason: 'span 60 -> 90');
    expect((r.g.pt(framePt) - c).distance, lessThan(1e-6), reason: 'the focal point stays put');
    // keep spreading: stops at 2.0
    await a.moveTo(c + const Offset(-140, 0));
    await b.moveTo(c + const Offset(140, 0));
    await t.pump();
    expect(r.g.zoom, 2.0);
    // pinch in again
    await a.moveTo(c + const Offset(-35, 0));
    await b.moveTo(c + const Offset(35, 0));
    await t.pump();
    expect(r.g.zoom, r.layout.minZoom, reason: 'pinching in (span x0.25) is clamped at the lowest zoom');
    await a.up();
    await b.up();
    await t.pump();
    expect(r.engine.pending(0), greaterThan(0), reason: 'a pinch never collects');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pinch moving both fingers together also pans; lifting one finger carries on as a drag', (t) async {
    final r = await _pump(t);
    r.zoomTo(1.6);
    await t.pump();
    const c = Offset(180, 400);
    final o0 = r.origin;
    final a = await t.startGesture(c + const Offset(-40, 0), pointer: 1);
    final b = await t.startGesture(c + const Offset(40, 0), pointer: 2);
    await a.moveBy(const Offset(10, 15));
    await b.moveBy(const Offset(10, 15));
    await t.pump();
    expect(r.g.zoom, closeTo(1.6, 1e-9), reason: 'the span did not change');
    expect((r.origin - o0 - const Offset(10, 15)).distance, lessThan(1e-6));
    await a.up();
    await b.moveBy(const Offset(6, 0));
    await t.pump();
    expect((r.origin - o0 - const Offset(16, 15)).distance, lessThan(1e-6));
    await b.up();
    await t.pump();
    expect(r.collected, 0, reason: 'lifting the second finger is not a tap');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('double tap on empty ground toggles 1.0 <-> 1.8 at the tap; taps on things never zoom', (t) async {
    final r = await _pump(t);
    final spot = r.emptySpot();
    final framePt = r.g.toFrame(spot);
    await _tapAt(t, spot, 0);
    await t.pump(const Duration(milliseconds: 50));
    expect(r.camera.animating, isFalse, reason: 'one tap alone does nothing');
    await _tapAt(t, spot, 150);
    expect(r.camera.animating, isTrue);
    await _settle(t);
    expect(r.g.zoom, closeTo(1.8, 1e-9));
    expect((r.g.pt(framePt) - spot).distance, lessThan(2.0), reason: 'zoomed in at the tap point');
    // and back
    final spot2 = r.emptySpot();
    await _tapAt(t, spot2, 1000);
    await t.pump(const Duration(milliseconds: 30));
    await _tapAt(t, spot2, 1120);
    await _settle(t);
    expect(r.g.zoom, closeTo(1.0, 1e-9));
    expect(r.camera.camera, StageCamera.fit);
    // two slow taps (>= 320 ms apart) are not a double tap
    await _tapAt(t, spot, 3000);
    await _tapAt(t, spot, 3600);
    await _settle(t);
    expect(r.g.zoom, 1.0);
    // two quick taps on a bubble: the first collects, the second must not zoom either
    final at = r.bubble(1);
    await _tapAt(t, at, 5000);
    await _tapAt(t, at, 5100);
    await _settle(t);
    expect(r.g.zoom, 1.0);
    expect(r.engine.pending(1), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('mouse wheel zooms around the cursor', (t) async {
    final r = await _pump(t);
    const c = Offset(150, 380);
    final framePt = r.g.toFrame(c);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(mouse.hover(c));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, -200)));
    await t.pump();
    expect(r.g.zoom, closeTo(math.exp(0.3), 1e-9));
    expect((r.g.pt(framePt) - c).distance, lessThan(1e-6));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 600)));
    await t.pump();
    expect(r.g.zoom, r.layout.minZoom, reason: 'wheel back clamps at the lowest zoom');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a quick swipe keeps gliding after the finger lifts and stops inside the frame', (t) async {
    final r = await _pump(t);
    r.zoomTo(2.0);
    await t.pump();
    final spot = r.emptySpot();
    final g = await t.createGesture();
    await g.down(spot, timeStamp: Duration.zero);
    var ms = 0;
    for (var i = 0; i < 8; i++) {
      ms += 16;
      await g.moveBy(const Offset(-14, 0), timeStamp: Duration(milliseconds: ms));
    }
    final atRelease = r.origin;
    await g.up(timeStamp: Duration(milliseconds: ms + 4));
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(r.origin.dx, lessThan(atRelease.dx - 20), reason: 'inertia carried the map further left');
    expect(r.camera.animating, isFalse);
    expect(r.origin.dx, greaterThanOrEqualTo(r.layout.originLimits(r.g.zoom).left - 1e-9));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a new touch stops the glide', (t) async {
    final r = await _pump(t);
    r.zoomTo(2.0);
    await t.pump();
    r.camera.fling(const Offset(-1500, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final g = await t.startGesture(const Offset(180, 400));
    final o = r.origin;
    expect(r.camera.animating, isFalse);
    await t.pump(const Duration(milliseconds: 300));
    expect(r.origin, o);
    await g.up();
    await t.pump();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('taps pick plots through the camera (select + onLaneTap), empty ground reports -1', (t) async {
    final r = await _pump(t, pending: 0);
    r.zoomTo(1.6, const Offset(180, 450));
    await t.pump();
    // bring plot 1 into the middle of the screen, then tap its building through the camera
    r.camera.jumpTo(r.layout.focus(r.assets.scene.plotFocus(1), const Offset(180, 400), 1.6));
    await t.pump();
    final p = r.g.pt(r.assets.scene.plots[1].anchor).translate(0, -40 * r.g.zoom);
    expect(Rect.fromLTWH(0, 0, 360, 800).contains(p), isTrue);
    await t.tapAt(p);
    await t.pump();
    expect(r.taps, [1]);
    expect(r.engine.selected, 1);
    await t.tapAt(r.emptySpot());
    await t.pump();
    expect(r.taps, [1, -1]);
    await t.pumpWidget(const SizedBox());
  });

  // ---- Mayor Campaign: parcels, boards, markers, sites ---------------------------------------------

  /// Moves the camera so that parcel [p] sits in the middle of the screen at [zoom], lets the view paint with it
  /// (the geometry follows the camera when it paints) and returns the parcel's tap point.
  Future<Offset> focusParcel(WidgetTester t, _Rig r, ParcelInfo p, {double zoom = 1.2}) async {
    r.camera.jumpTo(r.layout.focus(p.anchor.translate(0, -120), const Offset(180, 400), zoom));
    await t.pump();
    r.g.applyCamera(r.camera.camera);
    return r.g.parcelTapRect(p).center;
  }

  void unlockAll(GameEngine e) {
    e.s.questsClaimed = 99;
    e.s.coins = 1e15;
    e.refreshCity();
  }

  testWidgets('tap on an empty parcel reports its index (every core parcel), never a lane tap or a collect', (t) async {
    final r = await _pump(t);
    final core = r.assets.city.parcelsOf('core');
    expect(core.length, 6);
    for (final p in core) {
      final at = await focusParcel(t, r, p);
      expect(Rect.fromLTWH(0, 0, 360, 800).contains(at), isTrue);
      await t.tapAt(at);
      await t.pump();
      expect(r.parcelTaps.last, p.index);
    }
    expect(r.parcelTaps, [for (final p in core) p.index]);
    expect(r.taps, isEmpty, reason: 'no lane tap');
    expect(r.collected, 0);
    expect(r.engine.pending(0), greaterThan(0));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a site and a finished building take the same parcel tap (onParcelTap decides what opens)', (t) async {
    final r = await _pump(t, setup: unlockAll);
    final p0 = r.assets.city.parcel(0)!, p1 = r.assets.city.parcel(1)!;
    r.engine.s.city.parcels[0]
      ..type = 'house'
      ..level = 2
      ..state = ParcelState.built;
    r.engine.s.city.parcels[1]
      ..type = 'school'
      ..level = 1
      ..state = ParcelState.building
      ..progress = 0.5;
    for (final p in [p0, p1]) {
      final at = await focusParcel(t, r, p, zoom: 1.0);
      await t.tapAt(at);
      await t.pump();
    }
    expect(r.parcelTaps, [0, 1]);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a district that is not bought: its parcels are not targets, its board is; buying it grows the bounds and swaps them', (t) async {
    final r = await _pump(t, setup: unlockAll);
    final city = r.assets.city;
    final north = city.district('north')!;
    final nParcel = city.parcelsOf('north').first;
    expect(r.layout.bounds.top, greaterThan(0), reason: 'a fresh stage cannot pan to the top of the world');
    final boundsBefore = r.layout.bounds;
    // the board
    r.camera.jumpTo(r.layout.focus(north.signAnchor.translate(0, -60), const Offset(180, 420), 1.0));
    await t.pump();
    await t.tapAt(r.g.landSignTapRect(north).center);
    await t.pump();
    expect(r.districtTaps, ['north']);
    expect(r.parcelTaps, isEmpty);
    // a parcel of the wild district
    r.camera.jumpTo(r.layout.focus(nParcel.anchor, const Offset(180, 420), 1.0));
    await t.pump();
    final wild = r.g.parcelTapRect(nParcel).center;
    await t.tapAt(wild);
    await t.pump();
    expect(r.parcelTaps, isEmpty, reason: 'wild land is not a parcel yet');
    expect(r.taps, [-1], reason: 'empty ground');
    // buy it
    expect(r.engine.buyDistrict('north'), isTrue);
    await t.pump();
    expect(r.layout.bounds.top, 0, reason: 'north owned: the camera may reach the top of the world');
    expect(r.layout.bounds.top, lessThan(boundsBefore.top));
    expect(r.camera.layout!.bounds, r.layout.bounds, reason: 'the camera controller got the new layout');
    r.camera.jumpTo(r.layout.focus(nParcel.anchor, const Offset(180, 420), 1.0));
    await t.pump();
    await t.tapAt(r.g.parcelTapRect(nParcel).center);
    await t.pump();
    expect(r.parcelTaps, [nParcel.index]);
    // its board is gone: tapping where it stood reports no district
    r.camera.jumpTo(r.layout.focus(north.signAnchor.translate(0, -60), const Offset(180, 420), 1.0));
    await t.pump();
    await t.tapAt(r.g.pt(north.signAnchor).translate(0, -40));
    await t.pump();
    expect(r.districtTaps, ['north']);
    // the developed layer is decoded on demand (real async), fades in once the map is on screen, then stays at alpha 1
    final state = t.state(find.byType(StageView)) as dynamic;
    expect(r.assets.districtLoaded('west'), isFalse, reason: 'only owned districts load');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await t.pump();
    expect(r.assets.districtLoaded('north'), isTrue);
    expect(r.assets.districtLoaded('west'), isFalse);
    expect(r.assets.districtLoaded('east'), isFalse);
    await t.pump(const Duration(milliseconds: 16));
    expect(state.districtAlpha('north') as double, lessThan(0.2), reason: 'the fade has just started');
    await t.pump(const Duration(milliseconds: 450));
    expect(state.districtAlpha('north') as double, allOf(greaterThan(0.2), lessThan(1.0)));
    await t.pump(const Duration(milliseconds: 700));
    expect(state.districtAlpha('north') as double, 1.0);
    expect(state.districtAlpha('west') as double, 1.0, reason: 'unknown to the fade: plain alpha');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a drag that starts on a parcel pans the map and is not a tap', (t) async {
    final r = await _pump(t);
    final p = r.assets.city.parcel(1)!;
    final at = await focusParcel(t, r, p, zoom: 1.5);
    final o0 = r.origin;
    final d = r.inward(26, 22);
    await t.dragFrom(at, d);
    await t.pump();
    expect(r.parcelTaps, isEmpty);
    expect(r.taps, isEmpty);
    expect((r.origin - o0 - d).distance, lessThan(1e-6), reason: 'the map followed the finger');
    // a drag that starts on a district board pans too
    final north = r.assets.city.district('north')!;
    r.camera.jumpTo(r.layout.focus(north.signAnchor.translate(0, -60), const Offset(180, 420), 1.0));
    await t.pump();
    final o1 = r.origin;
    final d2 = r.inward(18, 14);
    await t.dragFrom(r.g.landSignTapRect(north).center, d2);
    await t.pump();
    expect(r.districtTaps, isEmpty);
    expect((r.origin - o1 - d2).distance, lessThan(1e-6));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a problem marker beats the parcel under it (and replaces its sign); the rest of the parcel still opens it', (t) async {
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      e.s.city.problems.add(ProblemState('housing_t', 'housing', 'parcel', 2));
    });
    final p = r.assets.city.parcel(2)!;
    await focusParcel(t, r, p, zoom: 1.0);
    final marker = r.g.problemMarkerParcel(p);
    expect(r.g.parcelTapRect(p).contains(marker.center), isTrue);
    await t.tapAt(marker.center);
    await t.pump();
    expect(r.problemTaps, ['housing_t']);
    expect(r.parcelTaps, isEmpty);
    // the lower part of the pad is still the parcel
    final tapRect = r.g.parcelTapRect(p);
    await t.tapAt(Offset(tapRect.center.dx, tapRect.bottom - 8));
    await t.pump();
    expect(r.parcelTaps, [2]);
    expect(r.problemTaps, ['housing_t']);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a lane marker and a money bubble win over what is under them; parcels win over plots', (t) async {
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      e.s.city.problems.add(ProblemState('garbage_t', 'garbage', 'lane', 1));
    });
    // a lane marker sits on the front of its pad: it wins over the plot under it
    final m = r.g.problemMarkerLane(1);
    await t.tapAt(m.center);
    await t.pump();
    expect(r.problemTaps, ['garbage_t']);
    expect(r.taps, isEmpty, reason: 'the plot under the marker did not open');
    // a bubble collects; the parcel next to it still opens
    final p = r.assets.city.parcel(0)!;
    final at = await focusParcel(t, r, p, zoom: 1.0);
    final bubble = r.bubble(0);
    final before = r.collected;
    await t.tapAt(bubble);
    await t.pump();
    expect(r.collected, before + 1, reason: 'the bubble collected');
    expect(r.parcelTaps, isEmpty);
    await t.tapAt(at);
    await t.pump();
    expect(r.parcelTaps, [0]);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('every parcel state paints (signs, sites with a swinging hammer, buildings of mixed types and levels, markers) without errors', (t) async {
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      e.s.city.problems.add(ProblemState('outbreak_t', 'outbreak', 'parcel', 3));
    });
    expect(r.engine.buyDistrict('east'), isTrue);
    expect(r.engine.buyDistrict('west'), isTrue);
    await t.pump();
    final slots = r.engine.s.city.parcels;
    const kinds = ['house', 'school', 'clinic', 'waste', 'park'];
    for (var i = 0; i < slots.length && i < 12; i++) {
      if (i % 3 == 2) continue; // leave some empty (sign)
      slots[i]
        ..type = kinds[i % kinds.length]
        ..level = 1 + i % 3
        ..state = i == 4 ? ParcelState.building : (i == 7 ? ParcelState.upgrading : ParcelState.built)
        ..progress = 0.4;
    }
    r.engine.refreshCity();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    for (final z in [1.0, 1.6, r.layout.minZoom]) {
      r.camera.jumpTo(r.layout.zoomAround(r.camera.camera, const Offset(180, 400), z));
      for (var i = 0; i < 12; i++) {
        r.engine.tick(0.1);
        await t.pump(const Duration(milliseconds: 100));
      }
    }
    expect(t.takeException(), isNull);
    expect(r.assets.districtLoaded('east') && r.assets.districtLoaded('west'), isTrue);
    expect(r.assets.districtLoaded('north'), isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('BuildFinished pops the building; the cosmetic site ends by itself', (t) async {
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      e.s.city.districts.addAll(['east', 'west', 'north', 'south']); // every type is open: the lots it needs must be too
    });
    final state = t.state(find.byType(StageView)) as dynamic;
    expect(r.engine.startBuild(0, 'house'), isTrue);
    await t.pump();
    expect(r.engine.s.city.parcels[0].state, ParcelState.building);
    expect((state.cityFx as CityFx).parcelPop.containsKey(0), isFalse);
    for (var i = 0; i < 30; i++) {
      r.engine.tick(0.1);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(r.engine.s.city.parcels[0].state, ParcelState.built);
    expect((state.cityFx as CityFx).parcelPop.containsKey(0), isTrue, reason: 'the finished building popped');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a new building drops in, lands with dust, and only the neighbours that gain pulse once with their +% number', (t) async {
    late int near, far;
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      e.s.city.districts.addAll(['east', 'west', 'north', 'south']);
      final g = e.cityCfg!.neighbors!;
      near = g[0].first;
      far = List.generate(g.length, (i) => i).firstWhere((i) => i != 0 && !g[0].contains(i) && e.cityCfg!.parcels[i].district == 'core');
      for (final i in [near, far]) {
        e.s.city.parcels[i]
          ..type = 'house'
          ..level = 1
          ..state = ParcelState.built;
      }
      e.refreshCity();
    });
    final state = t.state(find.byType(StageView)) as dynamic;
    final fx = state.cityFx as CityFx;
    expect(r.engine.startBuild(0, 'park'), isTrue);
    for (var i = 0; i < 40 && r.engine.s.city.parcels[0].state != ParcelState.built; i++) {
      r.engine.tick(0.1);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(r.engine.s.city.parcels[0].state, ParcelState.built);
    expect(fx.parcelDrop.containsKey(0), isTrue, reason: 'it falls onto its pad');
    expect(fx.parcelPop[0]! > fx.parcelDrop[0]!, isTrue, reason: 'the squash starts where it lands');
    expect(fx.later, isNotEmpty, reason: 'the dust and the numbers wait for the landing');
    expect(fx.adjPulse, isEmpty);
    final landed = r.engine.time;
    while (r.engine.time < landed + CityFx.dropSeconds + 0.2) {
      r.engine.tick(0.1);
      r.frame.value++;
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(fx.later, isEmpty);
    expect(fx.adjPulse.keys, [near], reason: 'the far house gains nothing and does not pulse');
    expect(r.fx.floaters.where((f) => f.text.endsWith('%')).length, 1);
    expect(r.fx.floaters.where((f) => f.text.endsWith('%')).single.text, startsWith('+'));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('reduce motion: no drop, no pulse, no dust; the +% numbers still show', (t) async {
    late int near;
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      near = e.cityCfg!.neighbors![0].first;
      e.s.city.parcels[near]
        ..type = 'house'
        ..level = 1
        ..state = ParcelState.built;
      e.refreshCity();
    });
    r.fx.budget.reduceMotion = true;
    final fx = (t.state(find.byType(StageView)) as dynamic).cityFx as CityFx;
    expect(r.engine.startBuild(0, 'park'), isTrue);
    for (var i = 0; i < 40 && r.engine.s.city.parcels[0].state != ParcelState.built; i++) {
      r.engine.tick(0.1);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(fx.parcelDrop, isEmpty);
    expect(fx.adjPulse, isEmpty);
    expect(fx.later, isEmpty);
    expect(fx.parcelPop.containsKey(0), isTrue);
    expect(r.fx.floaters.where((f) => f.text.endsWith('%')).length, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('rent pulses make no repeating money effect (class rule: no looping coin numbers)', (t) async {
    final r = await _pump(t, setup: (e) {
      unlockAll(e);
      for (final (i, lv) in [(0, 1), (1, 3)]) {
        e.s.city.parcels[i]
          ..type = 'house'
          ..level = lv
          ..state = ParcelState.built;
      }
      e.s.city.population = 400;
      e.refreshCity();
    });
    for (var i = 0; i < 120; i++) {
      r.engine.tick(0.25);
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(r.fx.floaters.where((f) => f.text.startsWith('+') && f.size == 12), isEmpty);
    await t.pumpWidget(const SizedBox());
  });
}
