import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> shot(
    WidgetTester t, {
    required String name,
    required int stage,
    required Locale locale,
    int? openLane,
    double w = 360,
    double h = 800,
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
    engine.s.coins = 50000;
    setup?.call(engine);
    await pumpSeconds(t, 2);
    if (openLane != null) {
      final state = t.state<HomeScreenState>(find.byType(HomeScreen));
      state.sheetLane.value = openLane;
      await pumpSeconds(t, 1.0);
    }
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('docs/screenshots/auto-collect/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  testWidgets('generate auto-collect screenshots', (t) async {
    const ar = Locale('ar');
    const en = Locale('en');
    const tr = Locale('tr');

    // 1. Stage 1 Building 0 (Bakery): Free auto-collect active (AR, 360x800)
    await shot(t, name: 'stage1_bakery_active_ar', stage: 0, locale: ar, openLane: 0, setup: (e) {
      e.s.levels[0] = 5;
    });

    // 2. Stage 1 Building 0 (Bakery): Free auto-collect active (EN, 360x640)
    await shot(t, name: 'stage1_bakery_active_en_360x640', stage: 0, locale: en, openLane: 0, w: 360, h: 640, setup: (e) {
      e.s.levels[0] = 5;
    });

    // 3. Stage 1 Building 1 (Market): Always manual (AR, 360x800)
    await shot(t, name: 'stage1_market_always_manual_ar', stage: 0, locale: ar, openLane: 1, setup: (e) {
      e.s.levels[1] = 5;
    });

    // 4. Stage 2 Building 0: Eligible, needs manager (AR, 360x800)
    await shot(t, name: 'stage2_eligible_needs_manager_ar', stage: 1, locale: ar, openLane: 0, setup: (e) {
      e.s.levels[0] = 5;
    });

    // 5. Stage 2 Building 0: Eligible with manager, ad button active (AR, 360x800)
    await shot(t, name: 'stage2_eligible_with_manager_ar', stage: 1, locale: ar, openLane: 0, setup: (e) {
      e.s.levels[0] = 5;
      e.s.assignedManagers[0] = 'baker';
    });

    // 6. Stage 2 Building 0: Unlocked & Active with manager (TR, 360x640)
    await shot(t, name: 'stage2_unlocked_active_tr_360x640', stage: 1, locale: tr, openLane: 0, w: 360, h: 640, setup: (e) {
      e.s.levels[0] = 5;
      e.s.autoUnlocked[0] = true;
      e.s.assignedManagers[0] = 'baker';
    });
  });
}
