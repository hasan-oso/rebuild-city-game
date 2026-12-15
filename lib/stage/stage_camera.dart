import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Camera of the map: a zoom plus a screen-space pan.
///
/// Meaning: the fit view (zoom 1, pan 0) is the CORE of the world fitted to the screen width; it is scaled by [zoom]
/// around the viewport centre and then moved by [pan] dp. `StageCamera.fit` therefore is the view of a stage that
/// has just started. The pair is clamped by [StageLayout.clamp] so the camera bounds (twice the travel of the old
/// owned-districts-plus-margin range) always cover the free map area.
@immutable
class StageCamera {
  const StageCamera({this.zoom = 1.0, this.pan = Offset.zero});

  /// Zoom 1, pan 0: the core fitted to the width, the play area centred (the view at the start of a stage).
  static const StageCamera fit = StageCamera();

  final double zoom;
  final Offset pan;

  StageCamera lerp(StageCamera o, double t) => StageCamera(zoom: zoom + (o.zoom - zoom) * t, pan: Offset.lerp(pan, o.pan, t)!);

  @override
  bool operator ==(Object other) => other is StageCamera && other.zoom == zoom && other.pan == pan;

  @override
  int get hashCode => Object.hash(zoom, pan);

  @override
  String toString() => 'StageCamera(zoom: ${zoom.toStringAsFixed(3)}, pan: $pan)';
}

/// `v.clamp(lo, hi)` that survives `lo` landing a hair above `hi` through float rounding (e.g. view.width - frame.width * (view.width / frame.width) = 5.7e-14 on a real phone).
double _clampRange(double v, double lo, double hi) => lo >= hi ? hi : v.clamp(lo, hi).toDouble();

/// Pure layout + camera math for one viewport (no widgets).
///
/// Frame = the baked world (2400 x 4500 since the Mayor Campaign). [core] = its developed middle (the old frame):
/// zoom 1 fits the core to the viewport width ([s] frame px -> dp). [bounds] = the part of the frame the owned
/// districts take up plus a margin (see [StageLayout.boundsFor]).
///
/// Camera range (Classic P1-a): the travel the camera had from the fit view (zoom 1, pan 0) to each of the four
/// limits of the old rule (the viewport stays inside the frame, the free area - the viewport minus the [insets] the
/// HUD and the bottom bar cover - stays inside [bounds]) is DOUBLED in every direction. That range is kept as
/// [cameraBounds] (frame px, may reach past the frame): at every zoom the free area stays inside it and the viewport
/// stays inside [world]. What lies outside the baked frame is drawn by `world_extend.dart` (mirrored edge strips that
/// fade into the edge colours of `scene.json`), so the viewport never shows a void or the edge of the world.
/// [minZoom] is still the one at which the OLD rules just hold. Without [core] / [bounds] both are the whole frame
/// (the layout before districts existed).
class StageLayout {
  StageLayout({required this.view, required this.frame, required this.playCenter, required this.insets, Rect? core, Rect? bounds})
      : core = core ?? Offset.zero & frame,
        bounds = _inFrame(bounds ?? core ?? Offset.zero & frame, frame),
        s = math.max(view.width / (core ?? Offset.zero & frame).width, view.height / (core ?? Offset.zero & frame).height) {
    final c = this.core;
    final b = this.bounds;
    // the lowest zoom: the frame covers the viewport and the bounds cover the free area (a hair above 1 is rounding
    // of the cover fit itself)
    final freeH = math.max(1.0, view.height - insets.vertical);
    final cover = math.max(
      math.max(view.width / (frame.width * s), view.height / (frame.height * s)),
      math.max(view.width / (b.width * s), freeH / (b.height * s)),
    );
    minZoom = math.min(maxZoom, cover > 1 && cover < 1 + 1e-9 ? 1.0 : cover);
    // the fit camera is the one of the old rules: it does not move
    final r = _legacyLimits(1.0);
    final areaTop = insets.top, areaBottom = view.height - insets.bottom;
    final want = (areaTop + areaBottom) / 2 - playCenter.dy * s;
    final fo = Offset(
      _clampRange(view.width / 2 - c.center.dx * s, r.left, r.right),
      _clampRange(want, r.top, r.bottom),
    );
    fitOrigin = fo;
    // twice the travel from the fit origin to each old limit, as a camera-bounds rect in frame px
    final loX = fo.dx - 2 * (fo.dx - r.left), hiX = fo.dx + 2 * (r.right - fo.dx);
    final loY = fo.dy - 2 * (fo.dy - r.top), hiY = fo.dy + 2 * (r.bottom - fo.dy);
    cameraBounds = Rect.fromLTRB(-hiX / s, (insets.top - hiY) / s, (view.width - loX) / s, (view.height - insets.bottom - loY) / s);
  }

  static Rect _inFrame(Rect r, Size frame) {
    final c = r.intersect(Offset.zero & frame);
    return c.isEmpty ? Offset.zero & frame : c;
  }

  /// Frame px around the owned districts the camera may still show (so the "for sale" boards at the edge of the core
  /// are reachable and the HUD can cover the border).
  static const double boundsMargin = 320;

  /// Camera bounds for the owned districts: [core] plus the rect of every owned district, grown by [boundsMargin],
  /// inside [frame].
  static Rect boundsFor(Size frame, Rect core, Iterable<Rect> ownedRects) {
    var r = core;
    for (final o in ownedRects) {
      r = r.expandToInclude(o);
    }
    return _inFrame(r.inflate(boundsMargin), frame);
  }

  static const double maxZoom = 2.0;

  /// Lowest zoom anything may ask for before a layout exists.
  static const double minZoomFloor = 0.2;

  final Size view;
  final Size frame;
  final Offset playCenter;
  final EdgeInsets insets;

  /// The developed middle of the frame; zoom 1 fits its width.
  final Rect core;

  /// The owned districts plus a margin, inside the frame (frame px). The old camera range was made of it; the camera
  /// range now is [cameraBounds].
  final Rect bounds;

  /// What the camera may show (frame px): the free map area never leaves it. It is [bounds] grown so that the travel
  /// from the fit view to each limit at zoom 1 is exactly twice the old one, so it reaches past the frame.
  late final Rect cameraBounds;

  /// Every part of the world any allowed camera can show (frame px): [cameraBounds] plus what the HUD / bottom bar
  /// strips of the viewport add at the lowest zoom, and the frame itself. Beyond the frame it is drawn by
  /// `world_extend.dart`.
  Rect get world => Rect.fromLTRB(
        math.min(0.0, cameraBounds.left),
        math.min(0.0, cameraBounds.top - insets.top / (s * minZoom)),
        math.max(frame.width, cameraBounds.right),
        math.max(frame.height, cameraBounds.bottom + insets.bottom / (s * minZoom)),
      );

  /// Frame px -> dp at zoom 1 (the core fits the viewport: cover fit of the core).
  final double s;

  /// Lowest zoom: the bounds just cover the viewport (<= 1 whenever the bounds hold the core and a margin).
  late final double minZoom;

  /// Screen position of frame (0, 0) at zoom 1, pan 0.
  late final Offset fitOrigin;

  Offset get _centre => Offset(view.width / 2, view.height / 2);

  /// The same viewport with other camera bounds (an owned district was added).
  StageLayout withBounds(Rect b) => StageLayout(view: view, frame: frame, playCenter: playCenter, insets: insets, core: core, bounds: b);

  double clampZoom(double z) => z.isNaN ? 1.0 : z.clamp(minZoom, maxZoom).toDouble();

  /// The zoom of a fresh stage (1, or the lowest zoom when the view is so tall that even zoom 1 shows less than the bounds).
  double get defaultZoom => clampZoom(1.0);

  /// Zoom at which [frameRect] (frame px) just fits the viewport minus [inset] (not clamped: pass it to [clampZoom]).
  double zoomFitting(Rect frameRect, {EdgeInsets inset = EdgeInsets.zero}) {
    final w = math.max(1.0, view.width - inset.horizontal), h = math.max(1.0, view.height - inset.vertical);
    return math.min(w / (math.max(1.0, frameRect.width) * s), h / (math.max(1.0, frameRect.height) * s));
  }

  Offset _rawOrigin(double zoom, Offset pan) => zoom == 1.0 ? fitOrigin + pan : _centre + (fitOrigin - _centre) * zoom + pan;

  /// The camera range before P1-a (kept as the reference of the doubling): the viewport stays in the frame, the free
  /// area in [bounds].
  Rect _legacyLimits(double zoom) {
    final sc = s * zoom;
    final loX = math.max(view.width - bounds.right * sc, view.width - frame.width * sc);
    final hiX = math.min(-bounds.left * sc, 0.0);
    final loY = math.max(view.height - insets.bottom - bounds.bottom * sc, view.height - frame.height * sc);
    final hiY = math.min(-bounds.top * sc + insets.top, 0.0);
    return Rect.fromLTRB(loX, loY, math.max(loX, hiX), math.max(loY, hiY));
  }

  /// Where the screen position of frame (0, 0) may be at [zoom]: `left..right` for x, `top..bottom` for y (so `top` is
  /// the lowest allowed y, `bottom` the highest). The free area (viewport minus the HUD / bottom bar) stays inside
  /// [cameraBounds]; the viewport may show the world beyond the frame (see [world]).
  Rect originLimits(double zoom) {
    final sc = s * zoom;
    final loX = view.width - cameraBounds.right * sc;
    final hiX = -cameraBounds.left * sc;
    final loY = view.height - insets.bottom - cameraBounds.bottom * sc;
    final hiY = -cameraBounds.top * sc + insets.top;
    return Rect.fromLTRB(loX, loY, math.max(loX, hiX), math.max(loY, hiY));
  }

  Offset _clampOrigin(Offset o, double zoom) {
    final r = originLimits(zoom);
    return Offset(_clampRange(o.dx, r.left, r.right), _clampRange(o.dy, r.top, r.bottom));
  }

  /// The camera clamped: zoom into range, pan so the free area stays in the camera bounds.
  StageCamera clamp(StageCamera cam) {
    final z = clampZoom(cam.zoom);
    final o = _clampOrigin(_rawOrigin(z, cam.pan), z);
    final base = z == 1.0 ? fitOrigin : _centre + (fitOrigin - _centre) * z;
    return StageCamera(zoom: z, pan: o - base);
  }

  /// Screen position of frame (0, 0) under [cam] (clamped first).
  Offset origin(StageCamera cam) {
    final z = clampZoom(cam.zoom);
    return _clampOrigin(_rawOrigin(z, cam.pan), z);
  }

  /// Frame px -> dp under [cam].
  double scale(StageCamera cam) => s * clampZoom(cam.zoom);

  Offset toScreen(StageCamera cam, Offset framePt) => origin(cam) + framePt * scale(cam);
  Offset toFrame(StageCamera cam, Offset screenPt) => (screenPt - origin(cam)) / scale(cam);

  /// Part of the frame (frame px) that is visible under [cam].
  Rect visibleFrame(StageCamera cam) {
    final o = origin(cam), sc = scale(cam);
    return Rect.fromLTWH(-o.dx / sc, -o.dy / sc, view.width / sc, view.height / sc);
  }

  /// Camera whose frame point [framePt] sits at screen point [target] at [zoom] (clamped, so it may stop short).
  StageCamera focus(Offset framePt, Offset target, double zoom) {
    final z = clampZoom(zoom);
    return fromOrigin(z, target - framePt * (s * z));
  }

  /// Camera with [zoom] and frame (0, 0) at [origin] (clamped).
  StageCamera fromOrigin(double zoom, Offset origin) {
    final z = clampZoom(zoom);
    final base = z == 1.0 ? fitOrigin : _centre + (fitOrigin - _centre) * z;
    return clamp(StageCamera(zoom: z, pan: origin - base));
  }

  /// Camera at [zoom] that keeps the frame point under screen point [focal] where it is (pinch / wheel / double tap).
  StageCamera zoomAround(StageCamera cam, Offset focal, double zoom) {
    final z0 = clampZoom(cam.zoom);
    final z1 = clampZoom(zoom);
    final o = origin(cam);
    final k = z1 / z0;
    return fromOrigin(z1, focal - (focal - o) * k);
  }

  /// Camera moved by [delta] dp on screen (content follows the finger).
  StageCamera panned(StageCamera cam, Offset delta) => fromOrigin(clampZoom(cam.zoom), origin(cam) + delta);
}

enum _Anim { idle, tween, inertia }

/// Owns the camera state of one map. Gestures, HomeScreen (sheet focus), and the next UI wave (Mayor board,
/// problem markers) drive it; painters listen to it. `vsync == null` makes every move instant (pure tests).
class StageCameraController extends ChangeNotifier {
  StageCameraController({TickerProvider? vsync}) : _vsync = vsync;

  final TickerProvider? _vsync;
  Ticker? _ticker;
  StageLayout? _layout;
  StageCamera _cam = StageCamera.fit;
  bool _disposed = false;
  int _epoch = 0;

  _Anim _anim = _Anim.idle;
  Duration _lastElapsed = Duration.zero;
  StageCamera _from = StageCamera.fit;
  StageCamera _to = StageCamera.fit;
  double _t = 0;
  double _dur = 1;
  Curve _curve = Curves.easeOutCubic;
  Offset _vel = Offset.zero;

  /// Current (clamped) camera.
  StageCamera get camera => _cam;
  double get zoom => _cam.zoom;

  /// True once the player (or a focus) zoomed in beyond the default view; the "fit map" button shows then.
  bool get isZoomed => _cam.zoom > (_layout?.defaultZoom ?? 1.0) * 1.05;

  /// The layout of the attached viewport (null until the stage view was built once).
  StageLayout? get layout => _layout;

  bool get animating => _anim != _Anim.idle;

  /// Counts player gestures (pan / pinch / wheel); callers compare it to know if the player moved the map.
  int get userEpoch => _epoch;

  /// Called by the stage view whenever its layout (viewport, insets, stage) changes.
  void attach(StageLayout layout) {
    _layout = layout;
    final c = layout.clamp(_cam);
    if (c != _cam) {
      _cam = c;
      _notifyLater();
    }
    if (_anim == _Anim.tween) _to = layout.clamp(_to);
  }

  void _notifyLater() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) notifyListeners();
    });
  }

  void _set(StageCamera c) {
    final l = _layout;
    final cc = l != null ? l.clamp(c) : StageCamera(zoom: c.zoom.isNaN ? 1.0 : c.zoom.clamp(StageLayout.minZoomFloor, StageLayout.maxZoom).toDouble(), pan: c.pan);
    if (cc == _cam) return;
    _cam = cc;
    notifyListeners();
  }

  /// Instant move (also stops a running animation).
  void jumpTo(StageCamera c) {
    stop();
    _set(c);
  }

  /// Instant fit (new stage).
  void reset() {
    stop();
    _set(StageCamera.fit);
  }

  /// Stops an animation / inertia in progress (a finger touched the map).
  void stop() {
    _anim = _Anim.idle;
    _vel = Offset.zero;
    final t = _ticker;
    if (t != null && t.isActive) t.stop();
  }

  /// Smooth move to [target] (clamped).
  void animateTo(StageCamera target, {Duration duration = const Duration(milliseconds: 420), Curve curve = Curves.easeOutCubic}) {
    final l = _layout;
    final to = l != null ? l.clamp(target) : target;
    if (_vsync == null || l == null || duration <= Duration.zero || (to.zoom - _cam.zoom).abs() < 1e-4 && (to.pan - _cam.pan).distanceSquared < 0.25) {
      jumpTo(to);
      return;
    }
    stop();
    _anim = _Anim.tween;
    _from = _cam;
    _to = to;
    _t = 0;
    _dur = duration.inMicroseconds / 1e6;
    _curve = curve;
    _start();
  }

  /// Smoothly shows the whole map again.
  void fit({Duration duration = const Duration(milliseconds: 350)}) => animateTo(StageCamera.fit, duration: duration);

  /// Moves the camera so frame point [frameFocus] (frame px) sits in the middle of the free map area:
  /// the viewport minus [inset] (HUD / sheet), placed by [align]. [zoom] keeps the current zoom when null.
  /// Ignored until the stage view was laid out once.
  void focusOn(
    Offset frameFocus, {
    double? zoom,
    Duration duration = const Duration(milliseconds: 450),
    EdgeInsets inset = EdgeInsets.zero,
    Alignment align = Alignment.center,
  }) {
    final l = _layout;
    if (l == null) return;
    final area = Rect.fromLTRB(inset.left, inset.top, math.max(inset.left, l.view.width - inset.right), math.max(inset.top, l.view.height - inset.bottom));
    animateTo(l.focus(frameFocus, align.withinRect(area), zoom ?? _cam.zoom), duration: duration);
  }

  /// Frames [frameRect] (frame px, e.g. the parcels of a district): the zoom at which it fits the free map area
  /// (viewport minus [inset]), at most [maxZoom] and never below the lowest zoom of the layout, centred in that area.
  void focusRect(
    Rect frameRect, {
    double maxZoom = 1.0,
    Duration duration = const Duration(milliseconds: 450),
    EdgeInsets inset = EdgeInsets.zero,
  }) {
    final l = _layout;
    if (l == null) return;
    focusOn(frameRect.center, zoom: math.min(maxZoom, l.zoomFitting(frameRect, inset: inset)), duration: duration, inset: inset);
  }

  // ---- player gestures (all in viewport dp) ---------------------------------------------

  void panBy(Offset delta) {
    final l = _layout;
    if (l == null) return;
    stop();
    _epoch++;
    _set(l.panned(_cam, delta));
  }

  /// One pinch / wheel step: zoom by [factor] around [focal], then move by [pan].
  void zoomBy(Offset focal, double factor, {Offset pan = Offset.zero}) {
    final l = _layout;
    if (l == null) return;
    stop();
    _epoch++;
    var c = l.zoomAround(_cam, focal, _cam.zoom * factor);
    if (pan != Offset.zero) c = l.panned(c, pan);
    _set(c);
  }

  /// Double tap: zoomed out -> [zoomIn] around [focal]; zoomed in -> the fit view.
  void toggleZoomAt(Offset focal, {double zoomIn = 1.8, Duration duration = const Duration(milliseconds: 280)}) {
    final l = _layout;
    if (l == null) return;
    _epoch++;
    if (_cam.zoom > 1.4) {
      fit(duration: duration);
    } else {
      animateTo(l.zoomAround(_cam, focal, zoomIn), duration: duration);
    }
  }

  /// Light inertia after a drag ([velocity] in dp/s).
  void fling(Offset velocity) {
    if (_vsync == null || _layout == null || velocity.distance < 80) return;
    stop();
    _anim = _Anim.inertia;
    _vel = velocity;
    _start();
  }

  // ---- animation ------------------------------------------------------------------------

  void _start() {
    final t = _ticker ??= _vsync!.createTicker(_onTick);
    if (!t.isActive) {
      _lastElapsed = Duration.zero;
      t.start();
    }
  }

  void _onTick(Duration elapsed) {
    // wall-clock accurate (a hitch or a pause only makes the move finish sooner; inertia uses the exact integral)
    final dt = math.max(0.0, (elapsed - _lastElapsed).inMicroseconds / 1e6);
    _lastElapsed = elapsed;
    switch (_anim) {
      case _Anim.idle:
        stop();
      case _Anim.tween:
        _t += dt;
        final k = (_t / _dur).clamp(0.0, 1.0).toDouble();
        _set(k >= 1 ? _to : _from.lerp(_to, _curve.transform(k)));
        if (k >= 1) stop();
      case _Anim.inertia:
        final l = _layout;
        if (l == null) {
          stop();
          return;
        }
        const friction = 4.2;
        final decay = math.exp(-friction * dt);
        final want = _vel * ((1 - decay) / friction); // exact travel of v(t) = v0 * e^(-friction t) over dt
        _vel *= decay;
        final before = l.origin(_cam);
        _set(l.panned(_cam, want));
        final moved = l.origin(_cam) - before;
        var v = _vel;
        if ((moved.dx - want.dx).abs() > 0.5) v = Offset(0, v.dy);
        if ((moved.dy - want.dy).abs() > 0.5) v = Offset(v.dx, 0);
        _vel = v;
        if (_vel.distance < 24) stop();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.dispose();
    _ticker = null;
    super.dispose();
  }
}

/// Pointer handling of the map: one finger drags (with light inertia), two fingers pinch, a double tap on empty
/// ground toggles zoom, the wheel zooms. A press that never leaves the tap slop is a tap and goes to [onTap]
/// (true = it hit something that reacts); a press that starts on a bubble but moves pans instead.
class StageGestureHandler {
  StageGestureHandler({
    required this.camera,
    required this.onTap,
    this.tapSlop = 10,
    this.doubleTapWindow = const Duration(milliseconds: 320),
    this.flingScale = 0.6,
  });

  final StageCameraController camera;
  final bool Function(Offset local) onTap;
  final double tapSlop;
  final Duration doubleTapWindow;
  final double flingScale;

  final Map<int, Offset> _pos = {};
  int? _primary;
  Offset _downPos = Offset.zero;
  Offset _lastPos = Offset.zero;
  bool _dragging = false;
  bool _multi = false;
  VelocityTracker? _tracker;
  double _span = 0;
  Offset _focal = Offset.zero;

  bool _lastEmpty = false;
  Duration _lastTapTime = Duration.zero;
  Offset _lastTapPos = Offset.zero;

  void down(PointerDownEvent e) {
    _pos[e.pointer] = e.localPosition;
    camera.stop();
    if (_pos.length == 1) {
      _primary = e.pointer;
      _downPos = e.localPosition;
      _lastPos = e.localPosition;
      _dragging = false;
      _multi = false;
      _tracker = VelocityTracker.withKind(e.kind)..addPosition(e.timeStamp, e.localPosition);
    } else {
      _multi = true;
      _dragging = true;
      _rebasePinch();
    }
  }

  void move(PointerMoveEvent e) {
    if (!_pos.containsKey(e.pointer)) return;
    _pos[e.pointer] = e.localPosition;
    if (_pos.length >= 2) {
      _updatePinch();
      return;
    }
    if (e.pointer != _primary) return;
    _tracker?.addPosition(e.timeStamp, e.localPosition);
    if (!_dragging) {
      if ((e.localPosition - _downPos).distance <= tapSlop) return;
      _dragging = true;
      _lastPos = _downPos; // no catch-up lag: the map follows the finger from where it touched down
    }
    camera.panBy(e.localPosition - _lastPos);
    _lastPos = e.localPosition;
  }

  void up(PointerUpEvent e) {
    final p = _pos.remove(e.pointer);
    if (p == null) return;
    if (_pos.isNotEmpty) {
      if (_pos.length == 1) {
        // pinch -> one finger left: it carries on as a plain drag
        _primary = _pos.keys.first;
        _lastPos = _pos.values.first;
        _tracker = VelocityTracker.withKind(e.kind);
      } else {
        _rebasePinch();
      }
      return;
    }
    if (e.pointer == _primary) {
      if (!_dragging && !_multi) {
        _tap(e.localPosition, e.timeStamp);
      } else if (_dragging && !_multi) {
        _tracker?.addPosition(e.timeStamp, e.localPosition);
        final v = _tracker?.getVelocity().pixelsPerSecond ?? Offset.zero;
        if (!v.dx.isNaN && !v.dy.isNaN) camera.fling(v * flingScale);
      }
    }
    _reset();
  }

  void cancel(PointerCancelEvent e) {
    _pos.remove(e.pointer);
    if (_pos.isEmpty) _reset();
  }

  void signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final s = event as PointerScrollEvent;
      camera.zoomBy(s.localPosition, math.exp(-s.scrollDelta.dy * 0.0015));
    });
  }

  void _reset() {
    _pos.clear();
    _primary = null;
    _dragging = false;
    _multi = false;
    _tracker = null;
  }

  void _rebasePinch() {
    final it = _pos.values.iterator..moveNext();
    final a = it.current;
    it.moveNext();
    final b = it.current;
    _span = (a - b).distance;
    _focal = (a + b) / 2;
  }

  void _updatePinch() {
    final it = _pos.values.iterator..moveNext();
    final a = it.current;
    it.moveNext();
    final b = it.current;
    final span = (a - b).distance;
    final focal = (a + b) / 2;
    if (_span > 8 && span > 8) camera.zoomBy(_focal, span / _span, pan: focal - _focal);
    _span = span;
    _focal = focal;
  }

  void _tap(Offset p, Duration t) {
    final hit = onTap(p);
    if (!hit && _lastEmpty && t >= _lastTapTime && t - _lastTapTime <= doubleTapWindow && (p - _lastTapPos).distance <= 44) {
      camera.toggleZoomAt(p);
      _lastEmpty = false;
      return;
    }
    _lastEmpty = !hit;
    _lastTapTime = t;
    _lastTapPos = p;
  }
}
