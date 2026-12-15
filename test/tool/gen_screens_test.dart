import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';

/// Renders the whole screen at pixelRatio 3 (1080 x 2400 physical px) with the real Cairo font and the
/// real baked stage assets into docs/screenshots (never compares pixels).
/// Run: flutter test test/tool/gen_screens_test.dart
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
    bool sheet = false,
    bool story = false,
    double assetScale = 0.75,
    Future<void> Function(WidgetTester t, GameEngine e)? after,
    void Function(GameEngine e)? setup,
  }) async {
    debugPrint('SHOT $name');
    await setScreen(t, w, h, dpr: 3);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: assetScale);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    final key = GlobalKey();
    final engine = newEngine(seed: 7);
    final app = newApp(engine: engine);
    await t.pumpWidget(RepaintBoundary(
        key: key, child: wrapHome(app, locale: locale, assets: assets, atlas: atlas, points: points, enableStory: story)));
    await t.pump();
    engine.startStage(stage);
    engine.s.coins = 1e30;
    for (var lane = 0; lane < engine.lanes; lane++) {
      if (lane == 0 || lane % 2 == 1 || lane == engine.lanes - 1) {
        engine.buy(lane, BuyMode.max);
      }
    }
    setup?.call(engine);
    engine.s.coins = engine.stage == 0 ? 400 : 1e6;
    await pumpSeconds(t, 14);
    if (sheet) {
      await t.tap(find.byKey(const ValueKey('build-button')));
      await pumpSeconds(t, 1.2);
    }
    if (after != null) await after(t, engine);
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  testWidgets('screens', (t) async {
    await shot(t, name: 'stage1_en', stage: 0, locale: const Locale('en'));
    await shot(t, name: 'stage2_en_sheet', stage: 1, locale: const Locale('en'), sheet: true);
    await shot(t, name: 'stage3_ar', stage: 2, locale: const Locale('ar'));
    await shot(t, name: 'stage1_tr_small', stage: 0, locale: const Locale('tr'), w: 360, h: 640);
  });

  testWidgets('zoomed map', (t) async {
    // the camera at zoom 1.8 on one plot of the town (full-resolution frame layers, like a phone that decodes at 1.0)
    await shot(t, name: 'zoomed', stage: 1, locale: const Locale('en'), assetScale: 1.0, after: (t, e) async {
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.camera.focusOn(home.stageGeometry!.scene.plotFocus(1), zoom: 1.8, inset: home.mapInsets(), duration: Duration.zero);
      await pumpSeconds(t, 0.6);
    });
  });

  testWidgets('story screens', (t) async {
    const en = Locale('en');
    // the Elder's welcome card, mid-typing finished
    await shot(t, name: 'story_dialog', stage: 0, locale: en, story: true, setup: (e) {
      e.markStorySeen('intro');
    }, after: (t, e) async {
      await pumpSeconds(t, 4);
    });
    await shot(t, name: 'trophies', stage: 1, locale: en, setup: (e) {
      e.s.life.collected = 600;
      e.s.life.vipServed = 4;
      e.s.life.goldCollected = 2;
    }, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('city-button')));
      await pumpSeconds(t, 0.5);
      await t.tap(find.byKey(const ValueKey('hub-trophies')));
      await pumpSeconds(t, 0.8);
    });
    await shot(t, name: 'chronicle', stage: 1, locale: en, setup: (e) {
      for (final id in ['intro', 's1_start', 's1_market', 'first_gold', 's1_oven', 's1_ready', 's2_start']) {
        e.markStorySeen(id);
      }
    }, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('city-button')));
      await pumpSeconds(t, 0.5);
      await t.tap(find.byKey(const ValueKey('hub-chronicle')));
      await pumpSeconds(t, 0.8);
    });
  });

  /// A lived-in village for the Mayor Campaign screenshots: income buildings at several levels, a few city
  /// buildings standing, most of the scenario's types and the east / west districts open, a garbage problem.
  void livedIn(GameEngine e) {
    for (var i = 0; i < e.lanes; i++) {
      e.s.levels[i] = 14 - 3 * i;
    }
    e.s.questsClaimed = 11;
    // (each building on a parcel of its zone: the core has housing 0-3, care 4-5; the east district is utility)
    e.s.city.districts.add('east');
    for (final (i, type, level) in [(0, 'house', 2), (1, 'house', 1), (2, 'house', 1), (4, 'clinic', 2)]) {
      e.s.city.parcels[i]
        ..type = type
        ..level = level
        ..state = ParcelState.built;
    }
    e.s.city.population = 36;
    e.refreshCity();
    e.s.city.eventsDone.addAll([0, 1]);
    e.spawnProblem('garbage');
  }

  testWidgets('Mayor Campaign: city button, hub, build menu, land', (t) async {
    const en = Locale('en');
    final l = lookupAppLocalizations(en);
    await shot(t, name: 'hud_city_button', stage: 0, locale: en, setup: livedIn);
    await shot(t, name: 'hub_status', stage: 0, locale: en, setup: livedIn, after: (t, e) async {
      e.s.coins = 4000;
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openHub();
      await pumpSeconds(t, 1.0);
    });
    await shot(t, name: 'hub_buildings', stage: 0, locale: en, setup: livedIn, after: (t, e) async {
      e.s.coins = 4000;
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openHub(tab: HubTab.buildings);
      await pumpSeconds(t, 1.0);
    });
    await shot(t, name: 'hub_status_ar', stage: 0, locale: const Locale('ar'), setup: livedIn, after: (t, e) async {
      e.s.coins = 4000;
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openHub();
      await pumpSeconds(t, 1.0);
    });
    await shot(t, name: 'build_menu', stage: 0, locale: en, setup: livedIn, after: (t, e) async {
      e.s.coins = 4000;
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openBuildMenu(e.suggestParcel('school')!, preselectType: 'school');
      await pumpSeconds(t, 1.2);
    });
    await shot(t, name: 'parcel_progress', stage: 0, locale: en, setup: livedIn, after: (t, e) async {
      e.s.coins = 1e9;
      final p = e.suggestParcel('park')!;
      e.startBuild(p, 'park');
      e.s.coins = 4000;
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openParcelSheet(p);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
    });
    await shot(t, name: 'land', stage: 0, locale: en, setup: livedIn, after: (t, e) async {
      e.s.coins = 80000; // East is affordable, West is not
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      home.openLand(districtId: 'east');
      await pumpSeconds(t, 1.2);
    });
    expect(l.mayorTitle, isNotEmpty);
  });
}
