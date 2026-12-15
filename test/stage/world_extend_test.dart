import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/stage/world_extend.dart';
import 'package:omranha/ui/fx.dart';
import 'package:omranha/ui/hud.dart';

import '../helpers.dart';

/// Classic P1-a: the world beyond the baked frame (mirrored edge strips fading into the sampled edge colours).
void main() {
  group('WorldEdges / scene.json', () {
    test('the baked scene.json files carry the four edge colours of their bg.webp (tools/edge_colors.py)', () {
      for (final stage in [1, 2, 3]) {
        final j = json.decode(File('assets/stages/stage$stage/scene.json').readAsStringSync()) as Map<String, dynamic>;
        final ex = j['extend'] as Map<String, dynamic>;
        expect(ex.keys.toSet(), {'top', 'bottom', 'left', 'right'}, reason: 'stage $stage');
        for (final side in ex.values) {
          expect((side as List).length, 3);
          for (final c in side) {
            expect(c, inInclusiveRange(0, 255));
          }
        }
        final scene = SceneInfo.fromJson(j);
        expect(scene.extend, isNot(WorldEdges.fallback));
        expect(scene.extend.top, Color.fromARGB(255, (ex['top'] as List)[0] as int, (ex['top'] as List)[1] as int, (ex['top'] as List)[2] as int));
      }
      // stage 3 has the sea along its top edge: a blue
      final s3 = SceneInfo.fromJson(json.decode(File('assets/stages/stage3/scene.json').readAsStringSync()) as Map<String, dynamic>);
      expect(s3.extend.top.b, greaterThan(s3.extend.top.r), reason: 'water at the top of stage 3');
    });

    test('a scene.json without (or with a broken) extend key falls back, never throws', () {
      expect(WorldEdges.fromJson(null), WorldEdges.fallback);
      expect(WorldEdges.fromJson(5), WorldEdges.fallback);
      final e = WorldEdges.fromJson({'top': [1, 2, 3], 'bottom': 'x', 'left': [1, 2], 'right': [300, -4, 7.6]});
      expect(e.top, const Color(0xFF010203));
      expect(e.bottom, WorldEdges.fallback.bottom);
      expect(e.left, WorldEdges.fallback.left);
      expect(e.right, const Color.fromARGB(255, 255, 0, 8));
    });
  });

  group('mirror tiling geometry', () {
    test('mirror() is a triangle wave: continuous over every edge, any distance', () {
      for (final size in [240.0, 2400.0, 4500.0]) {
        expect(WorldExtension.mirror(0, size), 0);
        expect(WorldExtension.mirror(size, size), size);
        for (var i = 0; i < 400; i++) {
          final x = -7.3 * size + i * size * 0.037;
          final m = WorldExtension.mirror(x, size);
          expect(m, inInclusiveRange(0, size));
          // the picture at distance d outside an edge is the picture at distance d inside it
          expect(WorldExtension.mirror(-x, size), closeTo(WorldExtension.mirror(x, size), 1e-9));
          expect(WorldExtension.mirror(size + x, size), closeTo(WorldExtension.mirror(size - x, size), 1e-9));
          // period 2 * size
          expect(WorldExtension.mirror(x + 2 * size, size), closeTo(m, 1e-9));
        }
      }
    });

    test('fadeAlpha: 0 at the frame edge (no seam), 1 from the fade distance on, monotone', () {
      expect(WorldExtension.fadeAlpha(0), 0);
      expect(WorldExtension.fadeAlpha(-5), 0);
      expect(WorldExtension.fadeAlpha(WorldExtension.fadePx), 1);
      expect(WorldExtension.fadeAlpha(WorldExtension.fadePx * 9), 1);
      var last = 0.0;
      for (var d = 0.0; d <= WorldExtension.fadePx; d += 7) {
        final a = WorldExtension.fadeAlpha(d);
        expect(a, greaterThanOrEqualTo(last));
        last = a;
      }
    });

    for (final frame in [const Size(2400, 4500), const Size(240, 450)]) {
      test('tiles + bands cover every point of any visible rect outside the frame (frame $frame)', () {
        final rnd = math.Random(5);
        for (var n = 0; n < 60; n++) {
          final left = -rnd.nextDouble() * 1500 + (n.isEven ? 0 : 400), top = -rnd.nextDouble() * 1600 + (n % 3 == 0 ? 500 : 0);
          final vis = Rect.fromLTWH(left, top, 300 + rnd.nextDouble() * 1400, 500 + rnd.nextDouble() * 3000);
          final fr = Offset.zero & frame;
          final tiles = WorldExtension.tiles(frame, vis);
          final bands = WorldExtension.bands(frame, vis);
          final near = fr.inflate(WorldExtension.fadePx);
          for (var i = 0; i < 400; i++) {
            final p = Offset(vis.left + rnd.nextDouble() * vis.width, vis.top + rnd.nextDouble() * vis.height);
            final inside = fr.contains(p);
            // every point outside the frame lies in a band (flat colour / gradient) ...
            final inBands = bands.where((b) => b.$2.inflate(1e-9).contains(p)).length;
            if (inside) {
              expect(inBands, 0, reason: 'bands never cover the frame');
              expect(tiles.where((t) => t.dst.contains(p)).length, 0, reason: 'tiles never cover the frame');
            } else {
              expect(inBands, greaterThanOrEqualTo(1), reason: 'void at $p of $vis');
              // ... and where the fade has not reached the flat colour, in exactly one mirrored tile
              final hit = tiles.where((t) => t.dst.contains(p)).toList();
              if (near.contains(p)) {
                expect(hit.length, greaterThanOrEqualTo(1), reason: 'no mirrored picture at $p of $vis');
                // the tile shows the frame point the triangle wave says
                final t = hit.first;
                final q = Offset(WorldExtension.mirror(p.dx, frame.width), WorldExtension.mirror(p.dy, frame.height));
                expect(t.src.inflate(1e-9).contains(q), isTrue, reason: '$p -> $q not in ${t.src}');
                expect(fr.inflate(1e-9).intersect(t.src), t.src, reason: 'a tile only shows the frame');
                // the round trip of the region mapping
                final back = t.fromSource(t.src);
                expect((back.center - t.dst.center).distance, lessThan(1e-6));
                expect(back.width, closeTo(t.dst.width, 1e-6));
              }
            }
          }
        }
      });
    }

    test('nothing to paint while the viewport stays inside the frame', () {
      const frame = Size(2400, 4500);
      expect(WorldExtension.needed(frame, const Rect.fromLTWH(0, 0, 1440, 2000)), isFalse);
      expect(WorldExtension.needed(frame, const Rect.fromLTWH(-1, 0, 1440, 2000)), isTrue);
      expect(WorldExtension.tiles(frame, const Rect.fromLTWH(100, 100, 1440, 2000)), isEmpty);
      expect(WorldExtension.bands(frame, const Rect.fromLTWH(100, 100, 1440, 2000)), isEmpty);
    });
  });

  group('painting (synthetic frame: red grows with x, green with y)', () {
    Future<ui.Image> makeFrameImage(WidgetTester t, int w, int h) async {
      return (await t.runAsync(() {
        final px = Uint8List(w * h * 4);
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final o = (y * w + x) * 4;
            px[o] = (x * 255 / (w - 1)).round();
            px[o + 1] = (y * 255 / (h - 1)).round();
            px[o + 2] = 40;
            px[o + 3] = 255;
          }
        }
        final done = Completer<ui.Image>();
        ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, done.complete);
        return done.future;
      }))!;
    }

    /// Paints like `_BackgroundPainter`: the extension first (over a base colour = what is behind the map), then the frame
    /// clipped to whole device pixels. Returns RGBA, the width and the number of draw calls of the extension.
    Future<(Uint8List, int, int)> render(WidgetTester t, ui.Image frameImg, Size frame, Size view, Offset origin, double ws, WorldEdges edges,
        {Color base = const Color(0xFFFF00FF), List<ui.Image> above = const [], bool snap = true}) async {
      return (await t.runAsync(() async {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        c.drawRect(Offset.zero & view, Paint()..color = base);
        final visible = Rect.fromLTWH(-origin.dx / ws, -origin.dy / ws, view.width / ws, view.height / ws).inflate(3 / ws);
        final dst = Rect.fromLTWH(origin.dx, origin.dy, frame.width * ws, frame.height * ws);
        var calls = 0;
        if (WorldExtension.needed(frame, visible)) {
          calls = paintWorldExtension(c,
              frame: frame,
              visible: visible,
              origin: origin,
              ws: ws,
              edges: edges,
              sources: [MirrorSource(frameImg, Offset.zero & frame), for (final a in above) MirrorSource(a, Offset.zero & frame)]);
          c.save();
          c.clipRect(snap ? WorldExtension.snapInward(dst, WorldExtension.deviceScale(c)) : dst, doAntiAlias: !snap);
        }
        for (final img in [frameImg, ...above]) {
          c.drawImageRect(
            img,
            Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            dst,
            Paint()
              ..filterQuality = FilterQuality.high
              ..isAntiAlias = true,
          );
        }
        final img = await rec.endRecording().toImage(view.width.round(), view.height.round());
        final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        return (data.buffer.asUint8List(), view.width.round(), calls);
      }))!;
    }

    testWidgets('nothing of what is behind the map shows through: no void, no hairline seam at the frame edge or between mirrored tiles (fractional origin / scale, several tiles deep)',
        (t) async {
      const frame = Size(240, 450); // smaller than the fade distance: the triangle wave runs through several tiles
      final img = await makeFrameImage(t, 120, 225);
      const edges = WorldEdges(top: Color(0xFF4FCCFF), bottom: Color(0xFF9BAF8B), left: Color(0xFFA3B7A5), right: Color(0xFF65B753));
      for (final (origin, ws, view) in [
        (const Offset(13.37, 41.93), 0.4137, const Size(360, 800)),
        (const Offset(-20.5, 5.25), 0.9, const Size(200, 300)),
        (const Offset(120.0, 260.0), 0.25, const Size(500, 900)),
        (const Offset(0.4, -0.6), 0.5, const Size(100, 200)),
        (const Offset(-0.0000001, 0.0), 0.5, const Size(100, 200)), // the viewport edge sits on the frame edge (float noise)
        (const Offset(31.7, 17.3), 1.0, const Size(100, 200)),
      ]) {
        // the same picture over two different backgrounds: any pixel that differs lets the background through
        final (a, w, calls) = await render(t, img, frame, view, origin, ws, edges, base: const Color(0xFFFF00FF));
        final (b, _, _) = await render(t, img, frame, view, origin, ws, edges, base: const Color(0xFF00FF00));
        var bleed = 0;
        for (var i = 0; i < a.length; i++) {
          if ((a[i] - b[i]).abs() > 1) {
            bleed++;
            i = (i ~/ 4 + 1) * 4 - 1; // next pixel
          }
        }
        expect(bleed, 0, reason: '$bleed pixels show the background at origin $origin scale $ws view $view');
        debugPrint('SYNTH origin $origin ws $ws view $view: $calls draw calls, 0 bleed of ${a.length ~/ 4} px');
      }
      // the viewport well inside the frame needs nothing
      final (_, _, none) = await render(t, img, frame, const Size(100, 100), const Offset(-50, -50), 1.0, edges);
      expect(none, 0);
    });

    Future<ui.Image> solid(WidgetTester t, Color c) async => (await t.runAsync(() {
          final px = Uint8List(2 * 2 * 4);
          for (var i = 0; i < 4; i++) {
            px[i * 4] = (c.r * 255).round();
            px[i * 4 + 1] = (c.g * 255).round();
            px[i * 4 + 2] = (c.b * 255).round();
            px[i * 4 + 3] = 255;
          }
          final done = Completer<ui.Image>();
          ui.decodeImageFromPixels(px, 2, 2, ui.PixelFormat.rgba8888, done.complete);
          return done.future;
        }))!;

    testWidgets('a developed layer stacked on the ground at the frame edge does not tint the edge pixels (ground red, layer blue: every pixel at the edge is blue)', (t) async {
      const frame = Size(240, 450);
      final ground = await solid(t, const Color(0xFFFF0000));
      final layer = await solid(t, const Color(0xFF0000FF));
      const blue = Color(0xFF0000FF);
      const edges = WorldEdges(top: blue, bottom: blue, left: blue, right: blue);
      for (final (origin, ws, view) in [
        (const Offset(13.37, 41.93), 0.4137, const Size(360, 800)),
        (const Offset(120.0, 260.0), 0.25, const Size(500, 900)),
        (const Offset(31.7, 17.3), 1.0, const Size(100, 200)),
        (const Offset(60.3, 90.1), 0.77, const Size(300, 500)),
      ]) {
        final (px, w, _) = await render(t, ground, frame, view, origin, ws, edges, above: [layer]);
        var tinted = 0;
        for (var i = 0; i < px.length; i += 4) {
          if (px[i] > 6 || px[i + 1] > 6 || px[i + 2] < 249) tinted++; // anything but blue
        }
        expect(tinted, 0, reason: '$tinted pixels are not the layer colour at origin $origin scale $ws (the ground shows at the frame edge)');
        expect(w, view.width.round());
      }
    });

    testWidgets('just outside an edge the mirrored picture is the frame mirrored (no jump over the edge), further out it carries the edge colour', (t) async {
      const frame = Size(240, 450);
      final img = await makeFrameImage(t, 240, 450); // 1 px per frame px
      const edges = WorldEdges(top: Color(0xFF0000FF), bottom: Color(0xFF00FF00), left: Color(0xFFFF00FF), right: Color(0xFFFFFF00));
      const origin = Offset(650, 750);
      const ws = 1.0;
      final (px, w, _) = await render(t, img, frame, const Size(1600, 2000), origin, ws, edges);
      Color at(double fx, double fy) {
        final x = (origin.dx + fx * ws).floor(), y = (origin.dy + fy * ws).floor();
        final o = (y * w + x) * 4;
        return Color.fromARGB(px[o + 3], px[o], px[o + 1], px[o + 2]);
      }

      Color frameColor(double fx, double fy) => Color.fromARGB(255, (fx.floor().clamp(0, 239) * 255 / 239).round(), (fy.floor().clamp(0, 449) * 255 / 449).round(), 40);
      int dist(Color a, Color b) => math.max((a.r - b.r).abs() * 255, math.max((a.g - b.g).abs() * 255, (a.b - b.b).abs() * 255)).round();
      // 3 px left of / above the frame: the frame's own pixel 2 px inside (mirror), the overlay is under 1 %
      expect(dist(at(-3, 200), frameColor(2, 200)), lessThan(12));
      expect(dist(at(100, -3), frameColor(100, 2)), lessThan(12));
      expect(dist(at(243, 200), frameColor(237, 200)), lessThan(12));
      expect(dist(at(100, 453), frameColor(100, 446)), lessThan(12));
      // the same on the other side of the frame edge is the frame itself
      expect(dist(at(1, 200), frameColor(1, 200)), lessThan(3));
      // far out (beyond the fade) it is the flat edge colour: top blue, bottom green
      expect(dist(at(100, -690), const Color(0xFF0000FF)), lessThan(3));
      expect(dist(at(100, 450 + 690), const Color(0xFF00FF00)), lessThan(3));
      // left edge colour far out beside the frame, right colour on the right
      expect(dist(at(-590, 225), const Color(0xFFFF00FF)), lessThan(3));
      expect(dist(at(240 + 590, 225), const Color(0xFFFFFF00)), lessThan(3));
      // a corner blends its two sides: far left and far above = the left colour over the top colour (left is painted last)
      final corner = at(-590, -690);
      expect(dist(corner, const Color(0xFFFF00FF)), lessThan(3));
      // at the corner right at the edges both overlays are ~0 and the picture is the double mirror of the frame corner
      expect(dist(at(-3, -3), frameColor(2, 2)), lessThan(12));
      // fade is monotone along a straight line out of the top edge: the blue part grows
      var last = -1.0;
      for (var d = 4.0; d <= 600; d += 20) {
        final c = at(100, -d);
        // distance of the red/green mirror colour to blue shrinks as the overlay grows
        final blueness = c.b * 255 - c.g * 255 * 0.3;
        expect(blueness, greaterThanOrEqualTo(last - 12), reason: 'fade along the top edge at $d');
        last = blueness;
      }
    });
  });

  group('draw calls of the extension (the cost of the world beyond the frame)', () {
    testWidgets('at most one frame of mirrored pieces + 4 gradient bands, none while the viewport stays inside the frame', (t) async {
      final dummy = (await t.runAsync(() {
        final done = Completer<ui.Image>();
        ui.decodeImageFromPixels(Uint8List.fromList(List.filled(16, 255)), 2, 2, ui.PixelFormat.rgba8888, done.complete);
        return done.future;
      }))!;
      var worst = 0;
      for (final stage in [1, 2, 3]) {
        final scene = SceneInfo.fromJson(json.decode(File('assets/stages/stage$stage/scene.json').readAsStringSync()) as Map<String, dynamic>);
        final city = CityArt.fromJson(json.decode(File('assets/stages/stage$stage/city.json').readAsStringSync()) as Map<String, dynamic>);
        for (final size in [const Size(320, 568), const Size(360, 800), const Size(412, 915), const Size(800, 1280)]) {
          for (final all in [false, true]) {
            final hm = HudMetrics.forHeight(size.height);
            final ins = EdgeInsets.only(top: 24 + hm.topHeight + 2, bottom: 24 + hm.bottomBar + 4);
            final rects = [for (final d in city.districts) if (!d.isCore && all) d.rect];
            final l = StageLayout(
                view: size, frame: scene.frame, playCenter: scene.playCenter, insets: ins, core: scene.coreRect, bounds: StageLayout.boundsFor(scene.frame, scene.coreRect, rects));
            final sources = [
              MirrorSource(dummy, Offset.zero & scene.frame),
              for (final r in rects) MirrorSource(dummy, r),
            ];
            int calls(StageCamera cam) {
              final visible = l.visibleFrame(l.clamp(cam)).inflate(3 / l.scale(cam));
              final rec = ui.PictureRecorder();
              final n = paintWorldExtension(Canvas(rec), frame: scene.frame, visible: visible, origin: l.origin(cam), ws: l.scale(cam), edges: scene.extend, sources: sources);
              rec.endRecording().dispose();
              return n;
            }

            // the fit view needs nothing (the start of every stage looks exactly as before)
            expect(calls(StageCamera.fit), 0, reason: 'stage $stage $size: the fit view stays inside the frame');
            var most = 0;
            for (final z in [l.minZoom, 1.0, 2.0]) {
              for (final p in const [Offset(1e5, 0), Offset(-1e5, 0), Offset(0, 1e5), Offset(0, -1e5), Offset(1e5, 1e5), Offset(-1e5, 1e5), Offset(1e5, -1e5), Offset(-1e5, -1e5)]) {
                most = math.max(most, calls(StageCamera(zoom: z, pan: p)));
              }
            }
            worst = math.max(worst, most);
            debugPrint('DRAWS stage $stage $size ${all ? 'all' : 'core'}: fit view +0, worst extreme camera +$most calls (frame itself: 1 + ${rects.length} layers)');
          }
        }
      }
      expect(worst, lessThanOrEqualTo(36), reason: 'the extension stays cheap');
    });
  });

  group('the real StageView at the camera limits (two different backgrounds behind the map: any pixel that differs is not covered)', () {
    const colorA = Color(0xFFFF00FF), colorB = Color(0xFF00FF00);

    for (final stage in [1, 2, 3]) {
      testWidgets('stage $stage: the whole viewport is covered (no void, no seam, no half-transparent edge pixel) at zoom min / 1 / 2 and the eight extreme pans, 4 screen sizes, core only and all districts owned',
          (t) async {
        final (assetMap, atlas) = await loadStageAssets(t, stages: [stage], scale: 0.25);
        final assets = assetMap[stage - 1]!;
        var shots = 0;
        final sw = Stopwatch()..start();
        final sizes = [const Size(320, 568), const Size(360, 800), const Size(412, 915), const Size(800, 1280)];
        for (final size in sizes) {
          for (final all in [false, true]) {
            // 1 and 3 logical px per device px: the device pixel grid the frame edge is snapped to differs
            await setScreen(t, size.width, size.height, dpr: all ? 1.0 : 2.0);
            final engine = newEngine(seed: 3);
            engine.startStage(stage - 1);
            for (var lane = 0; lane < engine.lanes; lane++) {
              engine.s.levels[lane] = 2;
              engine.s.pending[lane] = 3;
            }
            if (all) engine.s.city.districts.addAll(['north', 'west', 'east', 'south']);
            final camera = StageCameraController(vsync: t);
            final fx = FxState(5, 5);
            final geo = ValueNotifier<StageGeometry?>(null);
            final key = GlobalKey();
            final behind = ValueNotifier<Color>(colorA);
            final hm = HudMetrics.forHeight(size.height);
            final m = EdgeInsets.only(top: 24 + hm.topHeight + 2, bottom: 24 + hm.bottomBar + 4);
            await t.pumpWidget(MaterialApp(
              debugShowCheckedModeBanner: false,
              home: RepaintBoundary(
                key: key,
                child: ValueListenableBuilder<Color>(
                  valueListenable: behind,
                  builder: (context, color, child) => ColoredBox(color: color, child: child),
                  child: StageView(
                    engine: engine,
                    assets: assets,
                    atlas: atlas,
                    frame: ValueNotifier(0),
                    fx: fx,
                    selectedLane: ValueNotifier<int?>(null),
                    camera: camera,
                    insets: m,
                    onLaneTap: (_) {},
                    geometryOut: geo,
                  ),
                ),
              ),
            ));
            await t.pump();
            if (all) {
              await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
              await pumpSeconds(t, 1.5); // the developed layers fade in
              for (final id in ['north', 'west', 'east', 'south']) {
                expect(assets.districtLoaded(id), isTrue, reason: id);
              }
            }
            final l = geo.value!.layout;
            final decoded0 = assets.decodedBytes; // wild frame + plot layers (+ the owned districts)
            const far = 1e5;
            const pans = [
              Offset(far, 0), Offset(-far, 0), Offset(0, far), Offset(0, -far),
              Offset(far, far), Offset(-far, far), Offset(far, -far), Offset(-far, -far),
            ];
            Future<Uint8List> capture() async {
              final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
              return (await t.runAsync(() async {
                final img = await boundary.toImage(pixelRatio: 1);
                final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
                return data!.buffer.asUint8List();
              }))!;
            }

            for (final z in [l.minZoom, 1.0, 2.0]) {
              for (final p in pans) {
                camera.jumpTo(StageCamera(zoom: z, pan: p));
                behind.value = colorA;
                await t.pump();
                final a = await capture();
                behind.value = colorB;
                await t.pump();
                final b = await capture();
                var bad = 0;
                for (var i = 0; i < a.length; i += 4) {
                  if ((a[i] - b[i]).abs() > 1 || (a[i + 1] - b[i + 1]).abs() > 1 || (a[i + 2] - b[i + 2]).abs() > 1 || a[i + 3] != 255) bad++;
                }
                expect(bad, 0,
                    reason: 'stage $stage $size ${all ? 'all districts' : 'core only'} zoom ${z.toStringAsFixed(2)} pan $p: $bad pixels show what is behind the map; visible ${geo.value!.visibleFrame}');
                shots++;
              }
            }
            // the mirrored pieces reuse the decoded pictures of the frame: painting the extension decodes nothing
            expect(assets.decodedBytes, decoded0, reason: 'no extra decoded memory');
            await t.pumpWidget(const SizedBox());
            camera.dispose();
          }
        }
        expect(StageMemory.budgetBytes, 80 * 1024 * 1024, reason: 'the memory limit did not grow');
        expect(assets.decodedBytes, lessThanOrEqualTo(StageMemory.budgetBytes));
        debugPrint('COVERAGE stage $stage: $shots cameras checked in ${sw.elapsedMilliseconds} ms, nothing of the background shows');
        assets.dispose();
      });
    }
  });
}
