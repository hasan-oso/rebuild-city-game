import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// R8 "game feel": mid-effect screenshots (a building falling onto its pad, the landing with the neighbour's +% number
/// and green ring, the upgrade shine with the level badge, the coin counter counting up while a coin flies).
/// Writes docs/screenshots/r8_feel_STATE_LANG_WxH.png. Run: flutter test test/tool/gen_r8_feel_screens_test.dart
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

  for (final (lang, w, h) in [('ar', 320.0, 568.0), ('en', 360.0, 640.0)]) {
    testWidgets('r8 feel $lang ${w.toInt()}x${h.toInt()}', (t) async {
      await setScreen(t, w, h, dpr: 2);
      final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
      final points = await loadParcelPoints(t, stages: [1]);
      final key = GlobalKey();
      final engine = newEngine(seed: 7);
      engine.s.stats.collected = 5;
      engine.s.coins = 5e6;
      engine.s.levels[0] = 12;
      engine.s.levels[1] = 3;
      engine.pinSatisfaction(60.0);
      engine.s.city.districts.add('east');
      engine.s.questsClaimed = 20;
      final g = engine.cityCfg!.neighbors!;
      final near = g[0].first;
      for (final (i, ty) in [(near, 'house'), (g[0].last, 'house')]) {
        engine.s.city.parcels[i]
          ..type = ty
          ..level = 1
          ..state = ParcelState.built;
      }
      engine.refreshCity();
      final app = newApp(engine: engine);
      final name = '${lang}_${w.toInt()}x${h.toInt()}';
      await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
      await t.pump();
      await pumpSeconds(t, 2);
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.focusTarget(const FocusParcel(0));
      await pumpSeconds(t, 2);

      // a new park on parcel 0: wait for it to finish, then catch the fall and the landing
      expect(engine.startBuild(0, 'park'), isTrue);
      for (var i = 0; i < 400 && engine.s.city.parcels[0].state != ParcelState.built; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await pumpSeconds(t, 0.2);
      await save(t, key, 'r8_feel_drop_$name');
      await pumpSeconds(t, 0.35);
      await save(t, key, 'r8_feel_land_$name');

      // coins: a big gain (the counter counts up and bounces)
      await pumpSeconds(t, 2);
      engine.s.coins += 4e6;
      engine.tick(0.05);
      await t.pump(const Duration(milliseconds: 60));
      await t.pump(const Duration(milliseconds: 120));
      await save(t, key, 'r8_feel_count_$name');

      // an upgrade: shine + level badge
      await pumpSeconds(t, 1);
      if (engine.startUpgrade(near)) {
        for (var i = 0; i < 400 && engine.s.city.parcels[near].state != ParcelState.built; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        home.focusTarget(FocusParcel(near));
        await pumpSeconds(t, 0.25);
        await save(t, key, 'r8_feel_upgrade_$name');
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
