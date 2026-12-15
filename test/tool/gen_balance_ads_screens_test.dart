import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> shot(
    WidgetTester t, {
    required String name,
    required int stage,
    required Locale locale,
    double w = 360,
    double h = 800,
    Future<void> Function(WidgetTester t, GameEngine e)? after,
    void Function(GameEngine e)? setup,
  }) async {
    await setScreen(t, w, h, dpr: 3);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.75);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    final key = GlobalKey();
    final engine = newEngine(seed: 7);
    final app = newApp(engine: engine);
    await t.pumpWidget(RepaintBoundary(
        key: key, child: wrapHome(app, locale: locale, assets: assets, atlas: atlas, points: points)));
    await t.pump();
    engine.startStage(stage);
    engine.s.coins = 5000;
    setup?.call(engine);
    await pumpSeconds(t, 2);
    if (after != null) await after(t, engine);
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('docs/screenshots/balance-ads/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  testWidgets('generate balance-ads screenshots', (t) async {
    const ar = Locale('ar');

    // 1. HUD with static quest card visible
    await shot(t, name: 'quests_static', stage: 0, locale: ar, setup: (e) {
      e.s.levels[0] = 5;
    });

    // 2. Trophies dialog with nerfed rewards
    await shot(t, name: 'trophies_nerfed', stage: 0, locale: ar, setup: (e) {
      e.s.life.collected = 50;
    }, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('city-button')));
      await pumpSeconds(t, 0.5);
      await t.tap(find.byKey(const ValueKey('hub-trophies')));
      await pumpSeconds(t, 1.0);
    });

    // 3. Compliant ad buttons & timing
    await shot(t, name: 'hud_ad_timing', stage: 1, locale: ar, setup: (e) {
      e.s.coins = 10;
    });
  });
}
