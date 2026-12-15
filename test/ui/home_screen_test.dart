import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadCairo);

  const sizes = <(String, double, double)>[
    ('small 360x640', 360, 640),
    ('normal 411x891', 411, 891),
    ('tablet 600x960', 600, 960),
    ('tall 360x800', 360, 800),
  ];

  for (final (name, w, h) in sizes) {
    testWidgets('all three stages render without overflow ($name)', (t) async {
      await setScreen(t, w, h, dpr: 2);
      final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.5);
      final engine = newEngine(seed: 5);
      final app = newApp(engine: engine);
      await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas));
      await t.pump();
      expect(t.takeException(), isNull);
      for (var stage = 0; stage < 3; stage++) {
        engine.startStage(stage);
        await t.pump();
        await pumpSeconds(t, 6);
        expect(t.takeException(), isNull, reason: 'stage ${stage + 1} idle');
        // money, builds, automation, then the upgrade sheet
        engine.s.coins = 1e30;
        for (var lane = 0; lane < engine.lanes; lane++) {
          engine.buy(lane, BuyMode.max);
        }
        engine.unlockAutoCollect(0);
        await pumpSeconds(t, 8);
        for (var lane = 0; lane < engine.lanes; lane++) {
          engine.collectBuilding(lane);
        }
        await t.tap(find.byKey(const ValueKey('build-button')));
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), isNull, reason: 'stage ${stage + 1} sheet');
        await pumpSeconds(t, 2);
        if (find.byKey(const ValueKey('build-dialog-close-button')).evaluate().isNotEmpty) {
          await t.tap(find.byKey(const ValueKey('build-dialog-close-button')));
        } else {
          await t.tapAt(const Offset(8, 8)); // the type palette (city 1): dismiss by its barrier
        }
        await t.pump(const Duration(milliseconds: 300));
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Next stage button appears only when the stage is ready and never advances by itself', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2], scale: 0.5);
    final engine = newEngine(seed: 5);
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas));
    await t.pump();
    expect(find.text('Next stage'), findsNothing);
    expect(engine.stage, 0);
    await pumpSeconds(t, 30);
    expect(engine.stage, 0, reason: 'stage never advances automatically');
    await t.pumpWidget(const SizedBox());
  });
}
