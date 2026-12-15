import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/ui/disaster_banner.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Rework R1: the main screen on the slot HUD in five states, en + ar, 360x640 and 320x568.
/// Writes docs/screenshots/r1_main_STATE_LANG_WxH.png. Run: flutter test test/tool/gen_r1_main_test.dart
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
      testWidgets('r1 main screens $lang ${w.toInt()}x${h.toInt()}', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        final app = newApp(engine: engine);
        final name = '${lang}_${w.toInt()}x${h.toInt()}';
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 2);
        await save(t, key, 'r1_main_start_$name');

        engine.s.coins = 5e5;
        engine.s.levels[0] = 12;
        engine.s.levels[1] = 3;
        engine.s.city.districts.addAll(['east']);
        for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'school'), (3, 'house')]) {
          engine.s.city.parcels[i]
            ..type = ty
            ..level = 1
            ..state = ParcelState.built;
        }
        engine.refreshCity();
        await pumpSeconds(t, 20);
        await save(t, key, 'r1_main_mid_$name');

        // a finished goal: the chip turns into "claim", a tap opens the popup with the optional double
        engine.s.levels[0] = 30;
        await pumpSeconds(t, 4);
        final chip = find.byKey(const ValueKey('goal-chip'));
        if (chip.evaluate().isNotEmpty) {
          await t.tap(chip);
          await pumpSeconds(t, 1);
          await save(t, key, 'r1_main_claim_$name');
          final close = find.byKey(const ValueKey('goal-claim'));
          if (close.evaluate().isNotEmpty) {
            await t.tap(close);
            await pumpSeconds(t, 1);
          }
        }

        final home = t.state<HomeScreenState>(find.byType(HomeScreen));
        home.disasterBanner.value = const DisasterInfo(id: 'flood', kind: 'flood', phase: 'warning', secondsRemaining: 95, canOfferHelp: true);
        await pumpSeconds(t, 3);
        await save(t, key, 'r1_main_emergency_$name');
        home.disasterBanner.value = null;

        engine.s.levels[0] = 50;
        engine.s.levels[1] = 40;
        engine.s.questsClaimed = 26;
        await pumpSeconds(t, 6);
        await save(t, key, 'r1_main_end_$name');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
