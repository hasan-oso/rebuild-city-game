import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Rework R1: the upgrade sheet of a lane held back by the level gate (needs more finished buildings), en + ar,
/// 360x640 and 320x568. Writes docs/screenshots/r1_gate_LANG_WxH.png. Run: flutter test test/tool/gen_r1_gate_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      testWidgets('r1 level gate $lang ${w.toInt()}x${h.toInt()}', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7, cfg: loadCfg(gates: true));
        final app = newApp(engine: engine);
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 1);
        engine.s.coins = 1e12;
        engine.s.levels[0] = 2;
        await pumpSeconds(t, 1);
        final home = t.state<HomeScreenState>(find.byType(HomeScreen));
        home.sheetLane.value = 0;
        await pumpSeconds(t, 2);
        expect(find.byKey(const ValueKey('level-gate')), findsOneWidget);
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: 2);
          return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        });
        File('docs/screenshots/r1_gate_${lang}_${w.toInt()}x${h.toInt()}.png').writeAsBytesSync(bytes!);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
