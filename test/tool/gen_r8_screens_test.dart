import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// Plan 8.2 screenshots: the bonus-break intro card (en + ar, 360x640 and 320x568) and the main screen during the grace
/// (no ad widget) versus after it. Writes docs/screenshots/r8_*.png. Run: flutter test test/tool/gen_r8_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> save(WidgetTester t, GlobalKey key, String name) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r8 adbreak intro $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final key = GlobalKey();
        await t.pumpWidget(RepaintBoundary(
          key: key,
          child: hostApp(
            locale: Locale(lang),
            opener: (context) => TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => AdBreakIntroDialog(amount: fmtNum(124800), countdownSec: 5),
              ),
              child: const Text('open'),
            ),
          ),
        ));
        await t.tap(find.text('open'));
        await t.pump(const Duration(milliseconds: 500));
        await t.pump(const Duration(milliseconds: 1500));
        await save(t, key, 'r8_adbreak_intro_$tag');
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  for (final (name, played) in [('grace', 60.0), ('after', 400.0)]) {
    testWidgets('r8 main screen $name', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.25);
      final engine = newEngine(seed: 5);
      engine.s.sessions = 5;
      engine.s.stats.collected = 5;
      engine.s.levels[0] = 1;
      engine.s.levels[2] = 1;
      engine.s.coins = 0;
      final ads = FakeAdService()..playedSeconds = () => played;
      final app = newApp(engine: engine, ads: ads);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, assets: assets, atlas: atlas)));
      await t.pump();
      await pumpSeconds(t, 1);
      expect(find.byType(HomeScreen), findsOneWidget);
      await save(t, key, 'r8_main_$name');
      await t.pumpWidget(const SizedBox());
    });
  }
}
