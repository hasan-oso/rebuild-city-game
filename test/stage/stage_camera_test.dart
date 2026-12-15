import 'dart:convert';
import 'dart:io';
import 'dart:math' show max, min;
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/widgets.dart' show Alignment;
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

SceneInfo _scene(int s) => SceneInfo.fromJson(json.decode(File('assets/stages/stage$s/scene.json').readAsStringSync()) as Map<String, dynamic>);
CityArt _city(int s) => CityArt.fromJson(json.decode(File('assets/stages/stage$s/city.json').readAsStringSync()) as Map<String, dynamic>);

EdgeInsets _insets(Size s, double inset) {
  final m = HudMetrics.forHeight(s.height);
  return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
}

/// The layout StageView builds: the core fitted to the width, camera bounds = core (+ owned districts) + margin.
StageLayout _layout(SceneInfo scene, Size size, EdgeInsets ins, {Iterable<Rect> owned = const []}) => StageLayout(
      view: size,
      frame: scene.frame,
      playCenter: scene.playCenter,
      insets: ins,
      core: scene.coreRect,
      bounds: StageLayout.boundsFor(scene.frame, scene.coreRect, owned),
    );

Matcher _near(Offset o, [double tol = 1e-6]) => predicate<Offset>((v) => (v - o).distance <= tol, 'within $tol of $o');

/// The two rules of the camera (Classic P1-a): the free map area (viewport minus the HUD and the bottom bar) stays
/// inside the camera bounds, and the viewport stays inside the extended world (the baked frame plus what is drawn
/// beyond it).
void _expectCovers(StageLayout l, StageCamera c, {String? why}) {
  const eps = 1e-6;
  final v = l.visibleFrame(c);
  final w = l.world;
  expect(v.left, greaterThanOrEqualTo(w.left - eps), reason: 'viewport left of the world ${why ?? ''}');
  expect(v.top, greaterThanOrEqualTo(w.top - eps), reason: 'viewport above the world ${why ?? ''}');
  expect(v.right, lessThanOrEqualTo(w.right + eps), reason: 'viewport right of the world ${why ?? ''}');
  expect(v.bottom, lessThanOrEqualTo(w.bottom + eps), reason: 'viewport below the world ${why ?? ''}');
  final sc = l.scale(c);
  final free = Rect.fromLTRB(v.left, v.top + l.insets.top / sc, v.right, v.bottom - l.insets.bottom / sc);
  final b = l.cameraBounds;
  expect(free.left, greaterThanOrEqualTo(b.left - eps), reason: 'free area left of the camera bounds ${why ?? ''}');
  expect(free.top, greaterThanOrEqualTo(b.top - eps), reason: 'free area above the camera bounds ${why ?? ''}');
  expect(free.right, lessThanOrEqualTo(b.right + eps), reason: 'free area right of the camera bounds ${why ?? ''}');
  expect(free.bottom, lessThanOrEqualTo(b.bottom + eps), reason: 'free area below the camera bounds ${why ?? ''}');
}

/// REFERENCE: the camera range as it was before P1-a (the viewport stays inside the frame, the free area inside the
/// owned-districts bounds): the old `originLimits`, copied here on purpose so the doubling is checked against it.
Rect _oldLimits(StageLayout l, double zoom) {
  final sc = l.s * zoom;
  final loX = max(l.view.width - l.bounds.right * sc, l.view.width - l.frame.width * sc);
  final hiX = min(-l.bounds.left * sc, 0.0);
  final loY = max(l.view.height - l.insets.bottom - l.bounds.bottom * sc, l.view.height - l.frame.height * sc);
  final hiY = min(-l.bounds.top * sc + l.insets.top, 0.0);
  return Rect.fromLTRB(loX, loY, max(loX, hiX), max(loY, hiY));
}

/// REFERENCE: the fit origin as it was before P1-a (clamped into the old limits).
Offset _oldFit(StageLayout l) {
  final r = _oldLimits(l, 1.0);
  double c(double v, double lo, double hi) => lo >= hi ? hi : v.clamp(lo, hi).toDouble();
  final want = (l.insets.top + l.view.height - l.insets.bottom) / 2 - l.playCenter.dy * l.s;
  return Offset(c(l.view.width / 2 - l.core.center.dx * l.s, r.left, r.right), c(want, r.top, r.bottom));
}

void main() {
  final sizes = <(String, Size)>[
    ('360x640', const Size(360, 640)),
    ('411x891', const Size(411, 891)),
    ('600x960', const Size(600, 960)),
    ('360x800', const Size(360, 800)),
  ];

  for (final stage in [1, 2, 3]) {
    for (final (name, size) in sizes) {
      group('stage $stage @ $name', () {
        final scene = _scene(stage);
        final ins = _insets(size, 24);
        StageLayout layout() => _layout(scene, size, ins);

        test('fit camera: the core fits the width, the play area sits in the free map area', () {
          final l = layout();
          final g = StageGeometry(view: size, scene: scene, insets: ins);
          expect(l.origin(StageCamera.fit), l.fitOrigin);
          expect(g.origin, l.fitOrigin);
          expect(g.zoom, 1.0);
          expect(g.ws, g.s);
          expect(g.u, 1.0);
          final core = scene.coreRect;
          expect(core.size, const Size(1440, 3600), reason: 'the core is the old frame');
          expect(g.s, closeTo(size.width / core.width > size.height / core.height ? size.width / core.width : size.height / core.height, 1e-12));
          // width-limited at every phone / tablet shape here: the core spans the screen exactly
          expect(g.pt(core.topLeft).dx, closeTo(0, 1e-9));
          expect(g.pt(core.bottomRight).dx, closeTo(size.width, 1e-9));
          for (final p in scene.plots) {
            expect(g.pt(p.anchor), l.fitOrigin + p.anchor * g.s);
          }
          // the play centre is in the middle of the free area (between the HUD and the bottom bar)
          expect(g.pt(scene.playCenter).dy, closeTo((ins.top + size.height - ins.bottom) / 2, 1e-6));
          expect(l.defaultZoom, 1.0);
          expect(l.minZoom, lessThanOrEqualTo(1.0));
          // a fresh stage can bring the "for sale" boards of the other districts into the free map area by panning
          final free = Rect.fromLTRB(0, ins.top, size.width, size.height - ins.bottom);
          for (final d in _city(stage).districts.where((d) => !d.isCore)) {
            expect(l.bounds.contains(d.signAnchor), isTrue, reason: 'board of ${d.id} reachable');
            final c = l.focus(d.signAnchor.translate(0, -70), free.center, 1.0);
            final foot = l.toScreen(c, d.signAnchor);
            expect(free.inflate(0.5).contains(foot), isTrue, reason: 'board of ${d.id}: foot $foot in the free area $free');
            expect(foot.dx, inInclusiveRange(30, size.width - 30), reason: 'board of ${d.id} fully on the screen');
          }
        });

        test('clamp: the bounds always cover the viewport, zoom stays in minZoom..2', () {
          final l = layout();
          for (final z in [0.2, l.minZoom, 1.0, 1.3, 1.8, 2.0, 5.0]) {
            for (final pan in const [Offset.zero, Offset(900, 900), Offset(-900, -900), Offset(900, -900), Offset(-3000, 20)]) {
              final c = l.clamp(StageCamera(zoom: z, pan: pan));
              expect(c.zoom, inInclusiveRange(l.minZoom, 2.0));
              _expectCovers(l, c, why: 'at zoom $z pan $pan');
              // clamping twice changes nothing
              final c2 = l.clamp(c);
              expect(c2.zoom, c.zoom);
              expect(c2.pan, _near(c.pan, 1e-9));
            }
          }
        });

        test('zoom keeps the point under the focal point; round trip frame <-> screen', () {
          final l = layout();
          final focal = Offset(size.width * 0.5, size.height * 0.55);
          var cam = StageCamera.fit;
          final framePt = l.toFrame(cam, focal);
          for (final z in [1.2, 1.5, 1.8, 2.0]) {
            final c = l.zoomAround(cam, focal, z);
            expect(c.zoom, closeTo(z, 1e-12));
            expect(l.toScreen(c, framePt), _near(focal, 1e-6), reason: 'zoom $z');
            final p = scene.plots[0].anchor;
            expect(l.toFrame(c, l.toScreen(c, p)), _near(p, 1e-6));
          }
          // zooming further from an already zoomed camera keeps it too
          cam = l.zoomAround(cam, focal, 1.4);
          final fp2 = l.toFrame(cam, focal);
          cam = l.zoomAround(cam, focal, 1.9);
          expect(l.toScreen(cam, fp2), _near(focal, 1e-6));
          // beyond the limits it stops at 2.0 / the lowest zoom
          expect(l.zoomAround(cam, focal, 9).zoom, 2.0);
          expect(l.zoomAround(cam, focal, 0.01).zoom, l.minZoom);
        });

        test('focus puts a frame point at the target (or as close as the bounds allow)', () {
          final l = layout();
          final target = Offset(size.width / 2, (ins.top + size.height - ins.bottom) / 2);
          for (final lane in [0, scene.plots.length - 1]) {
            final f = scene.plotFocus(lane);
            final c = l.focus(f, target, 2.0);
            final at = l.toScreen(c, f);
            final o = l.origin(c);
            final lim = l.originLimits(2.0);
            _expectCovers(l, c);
            // either the plot is exactly at the target or a limit stopped the move (never off the clamp)
            if ((at.dx - target.dx).abs() > 1e-6) {
              expect((o.dx - lim.left).abs() < 1e-6 || (o.dx - lim.right).abs() < 1e-6, isTrue, reason: 'only a limit may stop the focus (x)');
            }
            if ((at.dy - target.dy).abs() > 1e-6) {
              expect((o.dy - lim.top).abs() < 1e-6 || (o.dy - lim.bottom).abs() < 1e-6, isTrue, reason: 'only a limit may stop the focus (y)');
            }
          }
        });

        test('pan by a delta moves the content by exactly that delta unless a bound stops it', () {
          final l = layout();
          final cam = l.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), 1.8);
          final o = l.origin(cam);
          final moved = l.panned(cam, const Offset(-12, 17));
          expect(l.origin(moved), _near(o + const Offset(-12, 17), 1e-6));
          final far = l.panned(cam, const Offset(5000, 5000));
          expect(l.origin(far).dx, closeTo(l.originLimits(1.8).right, 1e-9));
          expect(l.origin(far).dy, closeTo(l.originLimits(1.8).bottom, 1e-9));
        });

        test('geometry under zoom: world scales with the zoom, UI size is capped at 1.3, anchors follow', () {
          final l = layout();
          final g0 = StageGeometry(view: size, scene: scene, insets: ins);
          final cam = l.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), 1.8);
          final g = StageGeometry(view: size, scene: scene, insets: ins, camera: cam);
          expect(g.zoom, closeTo(1.8, 1e-12));
          expect(g.ws, closeTo(g.s * 1.8, 1e-12));
          expect(g.u, 1.3);
          expect(g0.u, 1.0);
          final lane = scene.plots.length - 1;
          final a = scene.plots[lane].anchor;
          // frame <-> screen
          expect(g.toFrame(g.pt(a)), _near(a, 1e-6));
          expect(g.pt(a), _near(l.toScreen(cam, a), 1e-9));
          // UI rectangles keep the readable size (x1.3) but follow the anchor
          final b0 = g0.bubbleRect(lane, 40), b = g.bubbleRect(lane, 40);
          expect(b.width, closeTo(b0.width * 1.3, 1e-9));
          expect(b.height, closeTo(b0.height * 1.3, 1e-9));
          expect(b.center.dx, closeTo(g.pt(a).dx, 1e-9), reason: 'bubble stays centred over the plot');
          expect(b.center.dy, closeTo(g.pt(a).dy - g.bubbleCap - 32 * 1.3, 1e-9));
          expect(g.arrowRect(lane).width, closeTo(12 * 1.3, 1e-9));
          expect(g.priceRect(lane).width, closeTo(112 * 1.3, 1e-9));
          // the target stays >= 56 dp
          expect(StageGeometry.hit(g.bubbleRect(lane, 40)).width, greaterThanOrEqualTo(56));
          // plot centres of two neighbours are 1.8x apart, UI only 1.3x bigger: the UI never gets more crowded
          if (scene.plots.length > 1) {
            final d0 = (g0.pt(scene.plots[0].anchor) - g0.pt(scene.plots[1].anchor)).distance;
            final d1 = (g.pt(scene.plots[0].anchor) - g.pt(scene.plots[1].anchor)).distance;
            expect(d1, closeTo(d0 * 1.8, 1e-6));
          }
          // below 1.3 the UI scales with the zoom
          final g12 = StageGeometry(view: size, scene: scene, insets: ins, camera: const StageCamera(zoom: 1.2));
          expect(g12.u, closeTo(1.2, 1e-12));
          // zoomed out (all districts owned) the UI shrinks with the zoom, never below it
          final all = StageGeometry(view: size, scene: scene, insets: ins, bounds: Offset.zero & scene.frame, camera: const StageCamera(zoom: 0.5));
          expect(all.zoom, greaterThanOrEqualTo(all.layout.minZoom));
          expect(all.u, closeTo(all.zoom, 1e-12));
        });

        test('applyCamera moves an existing geometry (painters share one object)', () {
          final g = StageGeometry(view: size, scene: scene, insets: ins);
          final l = g.layout;
          final cam = l.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), 1.6);
          g.applyCamera(cam);
          expect(g.zoom, closeTo(1.6, 1e-12));
          expect(g.origin, l.origin(cam));
          g.applyCamera(StageCamera.fit);
          expect(g.origin, l.fitOrigin);
          expect(g.zoom, 1.0);
          // out-of-range cameras are clamped, never leave the bounds
          g.applyCamera(const StageCamera(zoom: 3, pan: Offset(-9999, 9999)));
          expect(g.zoom, 2.0);
          expect(g.origin.dy, lessThanOrEqualTo(l.originLimits(2.0).bottom + 1e-9));
          expect(g.origin.dx, greaterThanOrEqualTo(l.originLimits(2.0).left - 1e-9));
          _expectCovers(l, g.camera);
        });

        test('gold spots stay on their roads (frame points) under any camera', () {
          final g = StageGeometry(view: size, scene: scene, insets: ins);
          g.pickGoldSpots([for (var lane = 0; lane < scene.plots.length; lane++) StageGeometry.hit(g.bubbleRect(lane, 64))]);
          final fit = [for (var i = 0; i < 4; i++) g.goldCenter(i)];
          final frameFit = [for (var i = 0; i < 4; i++) g.toFrame(fit[i].translate(0, 34))];
          g.applyCamera(g.layout.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), 1.7));
          for (var i = 0; i < 4; i++) {
            final c = g.goldCenter(i);
            expect(g.toFrame(c.translate(0, 34 * g.u)), _near(frameFit[i], 1e-6), reason: 'spot $i');
          }
          g.applyCamera(StageCamera.fit);
          for (var i = 0; i < 4; i++) {
            expect(g.goldCenter(i), _near(fit[i], 1e-6));
          }
        });

        test('visibleFrame covers the viewport in frame px and obeys both camera rules', () {
          final g = StageGeometry(view: size, scene: scene, insets: ins, camera: const StageCamera(zoom: 2));
          final v = g.visibleFrame;
          expect(v.width, closeTo(size.width / g.ws, 1e-9));
          _expectCovers(g.layout, g.camera);
          expect(v.left, greaterThanOrEqualTo(g.layout.cameraBounds.left - 1e-9));
          expect(v.right, lessThanOrEqualTo(g.layout.cameraBounds.right + 1e-9));
        });

        test('camera bounds follow the owned districts: 0..4 districts, the zoom range grows, all owned = the whole world', () {
          final city = _city(stage);
          final order = ['north', 'west', 'east', 'south'];
          var lastMin = double.infinity;
          for (var n = 0; n <= 4; n++) {
            final owned = order.take(n).toSet();
            final b = StageGeometry.boundsFor(scene, city, owned);
            final l = _layout(scene, size, ins, owned: [for (final d in city.districts) if (owned.contains(d.id)) d.rect]);
            expect(l.bounds, b);
            expect(b.contains(scene.coreRect.topLeft) && b.contains(scene.coreRect.bottomRight), isTrue, reason: 'the core is always in');
            for (final id in owned) {
              final r = city.district(id)!.rect;
              expect(b.contains(r.topLeft) && b.contains(r.bottomRight.translate(-0.01, -0.01)), isTrue, reason: '$id inside the bounds ($n owned)');
            }
            expect(l.minZoom, lessThanOrEqualTo(lastMin + 1e-12), reason: 'more land never raises the lowest zoom');
            lastMin = l.minZoom;
            // the lowest zoom is a valid camera in every pan: both rules hold
            for (final pan in const [Offset.zero, Offset(900, 900), Offset(-900, -900)]) {
              final c = l.clamp(StageCamera(zoom: 0.01, pan: pan));
              expect(c.zoom, closeTo(l.minZoom, 1e-12));
              _expectCovers(l, c, why: '$n districts owned, lowest zoom, pan $pan');
            }
            expect(l.defaultZoom, 1.0);
          }
          // every district owned: the camera can show the whole 2400 x 4500 world (width or height of it)
          final all = _layout(scene, size, ins, owned: [for (final d in city.districts) d.rect]);
          expect(all.bounds, Offset.zero & scene.frame);
          final expectMin = (size.width / (2400 * all.s) > size.height / (4500 * all.s)) ? size.width / (2400 * all.s) : size.height / (4500 * all.s);
          expect(all.minZoom, closeTo(expectMin, 1e-9));
          expect(all.minZoom, lessThanOrEqualTo(0.8), reason: 'zoomed out far enough to overview the whole world');
          final v = all.visibleFrame(all.clamp(const StageCamera(zoom: 0.01)));
          expect(v.width >= 2400 - 1e-6 || v.height >= 4500 - 1e-6, isTrue);
        });
      });
    }
  }

  group('StageCameraController (no vsync: instant moves)', () {
    final scene = _scene(1);
    const size = Size(360, 800);
    final ins = _insets(size, 24);
    late StageLayout l;
    late StageCameraController c;
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      l = _layout(scene, size, ins);
      c = StageCameraController()..attach(l);
    });
    tearDown(() => c.dispose());

    test('starts fit, focusOn centres the plot in the free area, fit() returns', () {
      expect(c.camera, StageCamera.fit);
      expect(c.isZoomed, isFalse);
      const inset = EdgeInsets.only(top: 190, bottom: 330);
      // the middle of the core can always be centred (a plot near the bounds may be stopped by the clamp)
      final f = Offset(scene.frame.width / 2, scene.playCenter.dy);
      c.focusOn(f, zoom: 1.6, inset: inset, duration: Duration.zero);
      expect(c.zoom, closeTo(1.6, 1e-12));
      expect(c.isZoomed, isTrue);
      final at = l.toScreen(c.camera, f);
      expect(at.dx, closeTo(180, 1e-6));
      expect(at.dy, closeTo((190 + 800 - 330) / 2, 1e-6));
      c.focusOn(f, zoom: 1.6, inset: inset, align: Alignment.topCenter, duration: Duration.zero);
      expect(l.toScreen(c.camera, f).dy, closeTo(190, 1e-6));
      c.fit(duration: Duration.zero);
      expect(c.camera, StageCamera.fit);
    });

    test('isZoomed is relative to the default view, zooming out is not "zoomed"', () {
      c.jumpTo(const StageCamera(zoom: 1.04));
      expect(c.isZoomed, isFalse);
      c.jumpTo(const StageCamera(zoom: 1.06));
      expect(c.isZoomed, isTrue);
      final wide = _layout(scene, size, ins, owned: [for (final d in _city(1).districts) d.rect]);
      c.attach(wide);
      c.jumpTo(StageCamera(zoom: wide.minZoom));
      expect(c.zoom, lessThan(1.0));
      expect(c.isZoomed, isFalse, reason: 'zoomed out with every district owned: no fit button');
    });

    test('focusOn keeps the zoom when none is given and clamps to minZoom..2', () {
      c.jumpTo(l.zoomAround(StageCamera.fit, const Offset(180, 400), 1.5));
      c.focusOn(scene.plotFocus(0), duration: Duration.zero);
      expect(c.zoom, closeTo(1.5, 1e-12));
      c.focusOn(scene.plotFocus(0), zoom: 7, duration: Duration.zero);
      expect(c.zoom, 2.0);
      c.focusOn(scene.plotFocus(0), zoom: 0.01, duration: Duration.zero);
      expect(c.zoom, l.minZoom);
    });

    test('focusRect frames a district: the zoom fits its parcels into the free area, never above maxZoom', () {
      final wide = _layout(scene, size, ins, owned: [for (final d in _city(1).districts) d.rect]);
      c.attach(wide);
      final city = _city(1);
      const inset = EdgeInsets.only(top: 190, bottom: 90);
      for (final id in ['north', 'west', 'east', 'south']) {
        final box = city.parcelBox(id)!.inflate(120);
        c.focusRect(box, inset: inset, duration: Duration.zero);
        expect(c.zoom, lessThanOrEqualTo(1.0 + 1e-12));
        expect(c.zoom, greaterThanOrEqualTo(wide.minZoom - 1e-12));
        final vis = wide.visibleFrame(c.camera);
        // the free area (viewport minus insets) shows the district's parcels (width or height: the other may be stopped by a bound)
        final free = Rect.fromLTRB(0, inset.top, size.width, size.height - inset.bottom);
        final tl = wide.toScreen(c.camera, city.parcelBox(id)!.topLeft);
        final br = wide.toScreen(c.camera, city.parcelBox(id)!.bottomRight);
        expect(free.inflate(2).contains(tl) || vis.top <= wide.cameraBounds.top + 1e-6 || vis.bottom >= wide.cameraBounds.bottom - 1e-6, isTrue, reason: '$id top-left in sight');
        expect(free.inflate(2).contains(br) || vis.top <= wide.cameraBounds.top + 1e-6 || vis.bottom >= wide.cameraBounds.bottom - 1e-6, isTrue, reason: '$id bottom-right in sight');
      }
    });

    test('panBy / zoomBy are clamped and count as player gestures; reset goes back to fit', () {
      expect(c.userEpoch, 0);
      c.zoomBy(const Offset(180, 400), 1.5);
      expect(c.zoom, closeTo(1.5, 1e-12));
      c.zoomBy(const Offset(180, 400), 9);
      expect(c.zoom, 2.0);
      c.panBy(const Offset(99999, 99999));
      final o = l.origin(c.camera);
      expect(o.dx, closeTo(l.originLimits(2.0).right, 1e-9));
      expect(o.dy, closeTo(l.originLimits(2.0).bottom, 1e-9));
      c.panBy(const Offset(-99999, -99999));
      final o2 = l.origin(c.camera);
      expect(o2.dx, closeTo(l.originLimits(2.0).left, 1e-6));
      expect(o2.dy, closeTo(l.originLimits(2.0).top, 1e-6));
      expect(c.userEpoch, 4);
      c.reset();
      expect(c.camera, StageCamera.fit);
    });

    test('toggleZoomAt: 1.0 -> 1.8 around the tap -> fit', () {
      const tap = Offset(150, 420);
      final f = l.toFrame(c.camera, tap);
      c.toggleZoomAt(tap, duration: Duration.zero);
      expect(c.zoom, closeTo(1.8, 1e-12));
      expect(l.toScreen(c.camera, f), _near(tap, 1e-6));
      c.toggleZoomAt(tap, duration: Duration.zero);
      expect(c.camera, StageCamera.fit);
    });

    test('attach with a smaller viewport re-clamps the state; attach with grown bounds keeps the camera', () {
      c.jumpTo(l.zoomAround(StageCamera.fit, const Offset(0, 0), 2.0));
      c.panBy(const Offset(-99999, -99999));
      final small = _layout(scene, const Size(300, 500), _insets(const Size(300, 500), 24));
      c.attach(small);
      _expectCovers(small, c.camera);
      // buying a district only grows the bounds: the camera stays where it is
      c.jumpTo(l.zoomAround(StageCamera.fit, const Offset(100, 300), 1.3));
      final before = c.camera;
      c.attach(l.withBounds(StageLayout.boundsFor(scene.frame, scene.coreRect, [_city(1).district('east')!.rect])));
      expect(c.camera.zoom, before.zoom);
      expect(l.origin(before), _near(c.layout!.origin(c.camera), 1e-6));
    });
  });

  group('StageCameraController animation', () {
    final scene = _scene(1);
    const size = Size(360, 800);
    final ins = _insets(size, 24);

    testWidgets('focusOn eases to the target (monotone), a touch (stop) freezes it, fling glides and stops at the bound', (t) async {
      final l = _layout(scene, size, ins);
      final c = StageCameraController(vsync: t)..attach(l);
      addTearDown(c.dispose);
      final f = scene.plotFocus(2);
      final target = l.focus(f, const Offset(180, 330), 1.7);
      c.focusOn(f, zoom: 1.7, inset: const EdgeInsets.only(top: 190, bottom: 330), duration: const Duration(milliseconds: 400));
      expect(c.animating, isTrue);
      expect(c.zoom, 1.0, reason: 'nothing moves before the first frame');
      var last = 1.0;
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 50));
        expect(c.zoom, greaterThanOrEqualTo(last - 1e-12));
        last = c.zoom;
      }
      expect(c.zoom, greaterThan(1.1));
      expect(c.zoom, lessThan(1.7));
      await t.pump(const Duration(milliseconds: 400));
      expect(c.animating, isFalse);
      expect(c.zoom, closeTo(1.7, 1e-9));
      expect(c.camera.pan, _near(target.pan, 1e-6));

      // a finger touching the map stops an animation where it is
      c.fit(duration: const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      final mid = c.camera;
      c.stop();
      await t.pump(const Duration(milliseconds: 300));
      expect(c.camera, mid);
      expect(mid.zoom, greaterThan(1.0));

      // inertia: continues after release, decays, never leaves the bounds
      c.jumpTo(l.zoomAround(StageCamera.fit, const Offset(180, 400), 2.0));
      final o0 = l.origin(c.camera);
      c.fling(const Offset(-900, 0));
      await t.pump(const Duration(milliseconds: 16));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      final o1 = l.origin(c.camera);
      expect(o1.dx, lessThan(o0.dx - 40), reason: 'glided left');
      expect(o1.dy, closeTo(o0.dy, 1e-6), reason: 'no vertical drift');
      expect(c.animating, isFalse, reason: 'inertia died out');
      expect(o1.dx, greaterThanOrEqualTo(l.originLimits(2.0).left - 1e-6));

      // a hard fling hits the bound and stays there
      c.fling(const Offset(-6000, 0));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(l.origin(c.camera).dx, closeTo(l.originLimits(2.0).left, 1e-6));
      expect(c.animating, isFalse);
    });
  });

  group('Classic P1-a: the pan range is exactly doubled in all four directions', () {
    final sizes = <(String, Size)>[
      ('320x568', const Size(320, 568)),
      ('360x640', const Size(360, 640)),
      ('360x800', const Size(360, 800)),
      ('412x915', const Size(412, 915)),
      ('600x960', const Size(600, 960)),
      ('800x1280 tablet', const Size(800, 1280)),
    ];
    final owned = <(String, List<String>)>[
      ('core only', const []),
      ('north', const ['north']),
      ('east+south', const ['east', 'south']),
      ('all districts', const ['north', 'west', 'east', 'south']),
    ];

    /// The old lowest zoom (reference): the old frame / bounds rules only.
    double oldMinZoom(StageLayout l) {
      final freeH = max(1.0, l.view.height - l.insets.vertical);
      final cover = max(
        max(l.view.width / (l.frame.width * l.s), l.view.height / (l.frame.height * l.s)),
        max(l.view.width / (l.bounds.width * l.s), freeH / (l.bounds.height * l.s)),
      );
      return min(2.0, cover > 1 && cover < 1 + 1e-9 ? 1.0 : cover);
    }

    for (final stage in [1, 2, 3]) {
      for (final (sizeName, size) in sizes) {
        for (final (ownedName, ids) in owned) {
          test('stage $stage @ $sizeName, $ownedName', () {
            final scene = _scene(stage);
            final city = _city(stage);
            final ins = _insets(size, 24);
            final l = _layout(scene, size, ins, owned: [for (final d in city.districts) if (ids.contains(d.id)) d.rect]);
            final fit = _oldFit(l);
            final old = _oldLimits(l, 1.0);
            final nw = l.originLimits(1.0);

            // the fit camera and the lowest zoom are exactly what they were
            expect(l.fitOrigin, fit, reason: 'the fit view did not move');
            expect(l.origin(StageCamera.fit), fit);
            expect(l.minZoom, oldMinZoom(l), reason: 'minZoom is still computed from the old bounds + frame');
            expect(StageLayout.maxZoom, 2.0);

            // travel from the fit origin to each limit (dp): left / right / up / down, each exactly twice the old one
            final oldTravel = (left: fit.dx - old.left, right: old.right - fit.dx, up: fit.dy - old.top, down: old.bottom - fit.dy);
            final newTravel = (left: fit.dx - nw.left, right: nw.right - fit.dx, up: fit.dy - nw.top, down: nw.bottom - fit.dy);
            expect(newTravel.left, closeTo(2 * oldTravel.left, 1e-6), reason: 'left');
            expect(newTravel.right, closeTo(2 * oldTravel.right, 1e-6), reason: 'right');
            expect(newTravel.up, closeTo(2 * oldTravel.up, 1e-6), reason: 'up');
            expect(newTravel.down, closeTo(2 * oldTravel.down, 1e-6), reason: 'down');
            if (stage == 1 && (ownedName == 'core only' || ownedName == 'all districts')) {
              String f(double v) => v.toStringAsFixed(0);
              debugPrint('TRAVEL @ $sizeName, $ownedName (dp, old -> new): left ${f(oldTravel.left)} -> ${f(newTravel.left)}, right ${f(oldTravel.right)} -> ${f(newTravel.right)}, '
                  'up ${f(oldTravel.up)} -> ${f(newTravel.up)}, down ${f(oldTravel.down)} -> ${f(newTravel.down)}');
            }
            for (final t in [oldTravel.left, oldTravel.right, oldTravel.up, oldTravel.down]) {
              expect(t, greaterThan(1.0), reason: 'the old range had travel in every direction (the test is not vacuous)');
            }

            // as the player feels it: drag as far as possible from the fit view in each direction
            const far = 1e6;
            StageCamera pan(double dx, double dy) => l.clamp(StageCamera(pan: Offset(dx, dy)));
            expect(-pan(-far, 0).pan.dx, closeTo(newTravel.left, 1e-6));
            expect(pan(far, 0).pan.dx, closeTo(newTravel.right, 1e-6));
            expect(-pan(0, -far).pan.dy, closeTo(newTravel.up, 1e-6));
            expect(pan(0, far).pan.dy, closeTo(newTravel.down, 1e-6));
            expect(pan(-far, 0).zoom, 1.0);

            // everything the old camera could reach is still reachable (at every zoom), exactly where it was
            for (final z in [l.minZoom, 0.9, 1.0, 1.4, 2.0].where((z) => z >= l.minZoom)) {
              final o = _oldLimits(l, z);
              for (final corner in [o.topLeft, o.topRight, o.bottomLeft, o.bottomRight, o.center]) {
                final cam = l.fromOrigin(z, corner);
                expect(l.origin(cam), _near(corner, 1e-6), reason: 'zoom $z: the old limit $corner is allowed');
              }
            }
          });
        }
      }
    }

    for (final stage in [1, 2, 3]) {
      for (final (sizeName, size) in sizes) {
        test('stage $stage @ $sizeName: no camera the clamp allows leaves the extended world (all owned or core only)', () {
          final scene = _scene(stage);
          final city = _city(stage);
          final ins = _insets(size, 24);
          for (final ids in [const <String>[], const ['north', 'west', 'east', 'south']]) {
            final l = _layout(scene, size, ins, owned: [for (final d in city.districts) if (ids.contains(d.id)) d.rect]);
            final world = l.world;
            expect(world.contains(Offset.zero) && world.contains(Offset(scene.frame.width, scene.frame.height)), isTrue, reason: 'the frame is inside the world');
            var seenOutside = false;
            for (final z in [0.2, l.minZoom, 0.9, 1.0, 1.3, 1.7, 2.0, 5.0]) {
              for (final px in const [-1e5, -600.0, -100.0, 0.0, 100.0, 600.0, 1e5]) {
                for (final py in const [-1e5, -600.0, -100.0, 0.0, 100.0, 600.0, 1e5]) {
                  final c = l.clamp(StageCamera(zoom: z, pan: Offset(px, py)));
                  _expectCovers(l, c, why: 'stage $stage $sizeName ${ids.length} districts zoom $z pan ($px, $py)');
                  final v = l.visibleFrame(c);
                  seenOutside |= v.left < 0 || v.top < 0 || v.right > scene.frame.width || v.bottom > scene.frame.height;
                }
              }
            }
            expect(seenOutside, isTrue, reason: 'the doubled range really leaves the baked frame (the extension is needed)');
            debugPrint('EXTENT stage $stage $sizeName ${ids.isEmpty ? 'core' : 'all'}: past the frame by left ${(-world.left).round()} / right ${(world.right - scene.frame.width).round()} / top ${(-world.top).round()} / bottom ${(world.bottom - scene.frame.height).round()} frame px');
          }
        });
      }
    }
  });

  test('real device sizes never trip the clamp (float rounding in cover fit)', () {
    final scene = _scene(1);
    for (final dpr in [2.0, 2.25, 2.625, 2.75, 3.0, 3.5]) {
      for (final pw in [720, 1080, 1220, 1440]) {
        for (var ph = 1400; ph <= 3400; ph += 37) {
          final size = Size(pw / dpr, ph / dpr);
          final l = _layout(scene, size, _insets(size, 24));
          for (final z in [1.0, 1.0000001, 1.3, 1.8, 2.0, l.minZoom]) {
            final cam = l.clamp(StageCamera(zoom: z, pan: const Offset(3, -7)));
            _expectCovers(l, cam, why: '$size zoom $z');
            expect(cam.zoom, greaterThanOrEqualTo(l.minZoom));
          }
          // the default view of a fresh stage is exactly StageCamera.fit (no rounding drift of the lowest zoom)
          expect(l.clamp(StageCamera.fit), StageCamera.fit, reason: '$size');
        }
      }
    }
    // the exact S10 5G viewport that crashed the first 2.0.0 build
    final s10 = Size(1080 / 2.625, 781);
    final l = _layout(scene, s10, _insets(s10, 24));
    expect(() => l.clamp(const StageCamera()), returnsNormally);
  });
}
