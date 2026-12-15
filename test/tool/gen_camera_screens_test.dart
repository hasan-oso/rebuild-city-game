import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/fx.dart';
import 'package:omranha/ui/hud.dart';

import '../helpers.dart';

/// Classic P1-a: contact sheets of the map at the limits of the (doubled) camera range, written to
/// docs/screenshots/classic_p1_*.png (never compares pixels). StageView alone with the HUD / bottom bar strips drawn as
/// dark ghost bars, so the extension is visible under them too. Run: flutter test test/tool/gen_camera_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const far = 1e5;
  const ghost = Color(0x66000000);

  /// One screen: stage [stage], [size], districts owned or not, the camera ([zoom] null = lowest zoom, [pan] clamped).
  Future<(Uint8List, int, int)> snap(
    WidgetTester t,
    StageAssets assets,
    SpriteAtlas atlas, {
    required int stage,
    required Size size,
    required bool all,
    required List<(double?, Offset)> cameras,
  }) async {
    await setScreen(t, size.width, size.height);
    final engine = newEngine(seed: 3);
    engine.startStage(stage - 1);
    for (var lane = 0; lane < engine.lanes; lane++) {
      engine.s.levels[lane] = lane == 0 ? 14 : (lane % 2 == 1 ? 9 : 4);
      engine.s.pending[lane] = 3 + lane * 2.0;
    }
    if (all) engine.s.city.districts.addAll(['north', 'west', 'east', 'south']);
    final camera = StageCameraController(vsync: t);
    final geo = ValueNotifier<StageGeometry?>(null);
    final key = GlobalKey();
    final hm = HudMetrics.forHeight(size.height);
    final insets = EdgeInsets.only(top: 24 + hm.topHeight + 2, bottom: 24 + hm.bottomBar + 4);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: key,
        child: Scaffold(
          backgroundColor: const Color(0xFFFF00FF),
          body: Stack(children: [
            StageView(
              engine: engine,
              assets: assets,
              atlas: atlas,
              frame: ValueNotifier(0),
              fx: FxState(5, 5),
              selectedLane: ValueNotifier<int?>(null),
              camera: camera,
              insets: insets,
              onLaneTap: (_) {},
              geometryOut: geo,
            ),
            IgnorePointer(
              child: Column(children: [
                Container(height: insets.top, color: ghost),
                const Spacer(),
                Container(height: insets.bottom, color: ghost),
              ]),
            ),
          ]),
        ),
      ),
    ));
    await t.pump();
    if (all) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
      await pumpSeconds(t, 1.5);
    }
    final l = geo.value!.layout;
    final out = <int>[];
    var w = 0, h = 0;
    for (final (z, pan) in cameras) {
      camera.jumpTo(StageCamera(zoom: z ?? l.minZoom, pan: pan));
      await t.pump();
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = (await t.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 1);
        w = img.width;
        h = img.height;
        return (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      }))!;
      out.addAll(bytes);
    }
    await t.pumpWidget(const SizedBox());
    camera.dispose();
    return (Uint8List.fromList(out), w, h);
  }

  /// Shrinks an RGBA picture by an integer [k] (box average).
  Uint8List shrink(Uint8List px, int w, int h, int k) {
    final ow = w ~/ k, oh = h ~/ k;
    final o = Uint8List(ow * oh * 4);
    for (var y = 0; y < oh; y++) {
      for (var x = 0; x < ow; x++) {
        for (var c = 0; c < 4; c++) {
          var sum = 0;
          for (var dy = 0; dy < k; dy++) {
            for (var dx = 0; dx < k; dx++) {
              sum += px[((y * k + dy) * w + x * k + dx) * 4 + c];
            }
          }
          o[(y * ow + x) * 4 + c] = sum ~/ (k * k);
        }
      }
    }
    return o;
  }

  Future<void> writeSheet(WidgetTester t, String name, List<Uint8List> shots, int w, int h, {int cols = 4}) async {
    const gap = 8;
    final rows = (shots.length + cols - 1) ~/ cols;
    final sw = cols * w + (cols - 1) * gap, sh = rows * h + (rows - 1) * gap;
    final sheet = Uint8List(sw * sh * 4);
    for (var i = 0; i < sw * sh; i++) {
      sheet[i * 4] = 255;
      sheet[i * 4 + 1] = 255;
      sheet[i * 4 + 2] = 255;
      sheet[i * 4 + 3] = 255;
    }
    for (var i = 0; i < shots.length; i++) {
      final ox = (i % cols) * (w + gap), oy = (i ~/ cols) * (h + gap);
      for (var y = 0; y < h; y++) {
        sheet.setRange(((oy + y) * sw + ox) * 4, ((oy + y) * sw + ox + w) * 4, shots[i], y * w * 4);
      }
    }
    final png = await t.runAsync(() async {
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(sheet, sw, sh, ui.PixelFormat.rgba8888, done.complete);
      final img = await done.future;
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!);
    debugPrint('SHEET $name ($sw x $sh)');
  }

  for (final stage in [1, 2, 3]) {
    testWidgets('camera limits: stage $stage (phone 360x800)', (t) async {
      final (assetMap, atlas) = await loadStageAssets(t, stages: [stage], scale: 0.5);
      final assets = assetMap[stage - 1]!;
      const size = Size(360, 800);
      // all districts owned: top, bottom, left, right of the zoom-1 range; core only: the same four
      const sides = <(double?, Offset)>[(1.0, Offset(0, -far)), (1.0, Offset(0, far)), (1.0, Offset(-far, 0)), (1.0, Offset(far, 0))];
      final a = await snap(t, assets, atlas, stage: stage, size: size, all: true, cameras: sides);
      final c = await snap(t, assets, atlas, stage: stage, size: size, all: false, cameras: sides);
      final shots = <Uint8List>[];
      for (final r in [a, c]) {
        for (var i = 0; i < 4; i++) {
          shots.add(Uint8List.sublistView(r.$1, i * r.$2 * r.$3 * 4, (i + 1) * r.$2 * r.$3 * 4));
        }
      }
      await writeSheet(t, 'classic_p1_stage${stage}_sides', shots, 360, 800);
      // corners at zoom 1, zoom 2 and the lowest zoom (all districts owned)
      const corners = <(double?, Offset)>[
        (1.0, Offset(far, -far)),
        (1.0, Offset(-far, far)),
        (2.0, Offset(far, -far)),
        (2.0, Offset(-far, far)),
        (null, Offset(0, -far)),
        (null, Offset(0, far)),
        (null, Offset(far, 0)),
        (null, Offset(-far, -far)),
      ];
      final d = await snap(t, assets, atlas, stage: stage, size: size, all: true, cameras: corners);
      await writeSheet(t, 'classic_p1_stage${stage}_corners', [
        for (var i = 0; i < 8; i++) Uint8List.sublistView(d.$1, i * d.$2 * d.$3 * 4, (i + 1) * d.$2 * d.$3 * 4),
      ], 360, 800);
      assets.dispose();
    });
  }

  testWidgets('camera limits: small phone 320x568 and tablet 800x1280 (stage 3, all districts)', (t) async {
    final (assetMap, atlas) = await loadStageAssets(t, stages: [3], scale: 0.5);
    final assets = assetMap[2]!;
    const sides = <(double?, Offset)>[(1.0, Offset(0, -far)), (1.0, Offset(0, far)), (1.0, Offset(-far, -far)), (1.0, Offset(far, far))];
    final small = await snap(t, assets, atlas, stage: 3, size: const Size(320, 568), all: true, cameras: sides);
    await writeSheet(t, 'classic_p1_small_phone', [
      for (var i = 0; i < 4; i++) Uint8List.sublistView(small.$1, i * small.$2 * small.$3 * 4, (i + 1) * small.$2 * small.$3 * 4),
    ], 320, 568);
    final tab = await snap(t, assets, atlas, stage: 3, size: const Size(800, 1280), all: true, cameras: sides);
    await writeSheet(t, 'classic_p1_tablet', [
      for (var i = 0; i < 4; i++) shrink(Uint8List.sublistView(tab.$1, i * tab.$2 * tab.$3 * 4, (i + 1) * tab.$2 * tab.$3 * 4), tab.$2, tab.$3, 2),
    ], 400, 640);
    assets.dispose();
  });
}
