import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/stage/landmark_spot.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';
import 'overlap_support.dart';

/// R8: the landmark on the city map - drawn on its reserved spot, never over the HUD, a tap opens the Landmarks tab, a
/// finished stage celebrates (and stays within the particle limit).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<(GameEngine, HomeScreenState)> pump(WidgetTester t, double w, double h, String lang, {bool landmark = true}) async {
    await setScreen(t, w, h, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    await t.runAsync(() async {
      await LandmarkArt.instance.ensureManifest();
      await LandmarkArt.instance.load('old_library', 2);
      await LandmarkArt.instance.load('town_clock_tower', 3);
    });
    final engine = newEngine(seed: 7);
    engine.s.newTerm.bankedStars = 6;
    if (landmark) {
      engine.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = 2;
      engine.s.gems = 500;
      engine.s.coins = 1e12;
      engine.startLandmark('old_library');
    }
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas, points: points, locale: Locale(lang)));
    await t.pump();
    await pumpSeconds(t, 2);
    return (engine, t.state<HomeScreenState>(find.byType(HomeScreen)));
  }

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in const [(360.0, 640.0), (320.0, 568.0)]) {
      testWidgets('landmark on the map $lang ${w.toInt()}x${h.toInt()}: clear of every HUD control, a tap opens the Landmarks tab', (t) async {
        final (engine, home) = await pump(t, w, h, lang);
        final g = home.stageGeometry!;
        final spot = LandmarkArt.instance.spot(1)!;
        final box = LandmarkFootprint.bounds(g, spot);
        final hud = collectTappables(t, Size(w, h));
        for (final hit in hud) {
          expect(hit.rect.overlaps(box), isFalse, reason: '$lang ${w.toInt()}x${h.toInt()}: ${hit.label} ${hit.rect} meets the landmark $box');
        }
        expect(FeaturedLandmark.pick(engine)!.id, 'old_library');
        expect(find.byType(CityHub), findsNothing);
        await t.tapAt(LandmarkFootprint.tapRect(g, spot).center);
        await t.pump(const Duration(milliseconds: 600));
        expect(find.byType(CityHub), findsOneWidget, reason: 'the tap opened the hub');
        expect(find.byKey(const ValueKey('landmark-ad-old_library')).evaluate().length + find.byKey(const ValueKey('landmark-start-grand_fountain')).evaluate().length, greaterThan(0),
            reason: 'on the Landmarks tab');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('without any landmark the spot is empty and a tap there does nothing', (t) async {
    final (_, home) = await pump(t, 360, 640, 'en', landmark: false);
    final g = home.stageGeometry!;
    final spot = LandmarkArt.instance.spot(1)!;
    await t.tapAt(LandmarkFootprint.tapRect(g, spot).center);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(CityHub), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a finished landmark stage pops the monument on the map within the 12-particle limit', (t) async {
    final (engine, home) = await pump(t, 360, 640, 'en');
    final state = t.state<State<StageView>>(find.byType(StageView));
    final fx = (state as dynamic).cityFx as CityFx;
    expect(fx.landmarkPop, isEmpty);
    engine.s.landmarks.projects['old_library']!.remainingSec = 0.2;
    var seen = 0;
    for (var i = 0; i < 60; i++) {
      await t.pump(const Duration(milliseconds: 50));
      seen = seen > home.fxBudget.live(engine.time) ? seen : home.fxBudget.live(engine.time);
      expect(home.fxBudget.live(engine.time), lessThanOrEqualTo(12), reason: 'frame $i');
    }
    expect(engine.landmarkStagesDone('old_library'), 3, reason: 'the stage finished');
    expect(fx.landmarkPop.containsKey('old_library'), isTrue, reason: 'and the map monument popped');
    expect(seen, greaterThan(0), reason: 'with a few sparks');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
