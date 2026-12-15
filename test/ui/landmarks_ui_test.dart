import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/ui/landmark_emblem.dart';
import 'package:omranha/ui/landmark_sprite.dart';
import 'package:omranha/ui/challenges_tab.dart' show RunAd;
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R6 item 3: the landmarks tab and the region strip.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);
  // real async once, before any widget asks: a manifest request made inside a fake-async test never completes
  setUpAll(() async {
    await LandmarkArt.instance.ensureManifest();
    for (final (id, n) in const [('town_clock_tower', 3), ('old_library', 4), ('grand_fountain', 3)]) {
      for (var k = 0; k <= n; k++) {
        await LandmarkArt.instance.load(id, k);
      }
    }
  });

  GameEngine withLandmarks() {
    final e = village();
    e.s.newTerm.bankedStars = 6;
    e.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3; // complete
    final long = e.cfg.landmarksCfg!.landmarks['old_library']!;
    final k = long.stages.indexWhere((x) => x.workSeconds >= e.cfg.landmarksCfg!.adMinStageSeconds);
    e.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
    e.s.gems = 500;
    e.startLandmark('old_library');
    return e;
  }

  Future<void> open(WidgetTester t, GameEngine e, HubTab tab, String lang, {AdService? ads, RunAd? runAd}) => pumpOpen<HubExit>(
        t,
        locale: Locale(lang),
        show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: tab, ads: ads, runAd: runAd)),
      );

  testWidgets('landmarks tab and region strip obey the layout rules (3 languages x 3 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)]) {
      for (final lang in kLocales) {
        for (final tab in [HubTab.landmarks, HubTab.region]) {
          await setScreen(t, w, h, dpr: 2);
          final e = withLandmarks();
          await open(t, e, tab, lang, ads: FakeAdService(), runAd: (_) async => true);
          await t.pump(const Duration(milliseconds: 300));
          final why = '$lang ${w.toInt()}x${h.toInt()} ${tab.name}';
          final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
          expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
          expect(tooSmall(hits), isEmpty, reason: '$why small targets');
          expect(textProblems(t), isEmpty, reason: '$why text');
          expect(t.takeException(), isNull, reason: why);
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('the tab and the region strip show the rendered sprites (scaffold + progress while building, finished one done)', (t) async {
    await loadAtlas(t);
    await t.runAsync(() async {
      await LandmarkArt.instance.ensureManifest();
      await LandmarkArt.instance.load('town_clock_tower', 3);
    });
    final e = withLandmarks();
    final k = e.landmarkStagesDone('old_library');
    await t.runAsync(() => LandmarkArt.instance.load('old_library', k));
    for (final lang in ['en', 'ar']) {
      for (final (w, h) in const [(360.0, 640.0), (320.0, 568.0)]) {
        await setScreen(t, w, h, dpr: 2);
        await open(t, e, HubTab.landmarks, lang, ads: FakeAdService(), runAd: (_) async => true);
        await t.pump(const Duration(milliseconds: 400));
        final why = '$lang ${w.toInt()}x${h.toInt()}';
        expect(find.byKey(const ValueKey('landmark-sprite-town_clock_tower')), findsOneWidget, reason: why);
        expect(find.byKey(const ValueKey('landmark-sprite-old_library')), findsOneWidget, reason: why);
        // the picture is the sprite, not the painted emblem, once it is decoded
        expect(
          find.descendant(of: find.byKey(const ValueKey('landmark-sprite-town_clock_tower')), matching: find.byType(LandmarkEmblem)),
          findsNothing,
          reason: '$why emblem fallback',
        );
        expect(
          find.descendant(of: find.byKey(const ValueKey('landmark-sprite-old_library')), matching: find.byType(LandmarkEmblem)),
          findsNothing,
          reason: '$why emblem fallback (building)',
        );
        expect(find.byKey(const ValueKey('landmark-progress-old_library')), findsOneWidget, reason: '$why progress under the scaffold');
        expect(find.byKey(const ValueKey('landmark-progress-town_clock_tower')), findsNothing, reason: why);
        expect(find.byType(LandmarkSpriteView), findsWidgets);
        expect(t.takeException(), isNull, reason: why);
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('start shows the price on the button and takes it; the rewarded speed-up is written before the ad', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withLandmarks();
    var ads = 0;
    await open(t, e, HubTab.landmarks, 'en', ads: FakeAdService(), runAd: (_) async {
      ads++;
      return true;
    });
    expect(find.byKey(const ValueKey('landmark-ad-old_library')), findsOneWidget);
    expect(find.textContaining('Skip 5 min'), findsOneWidget);
    final r0 = e.landmarkRemaining('old_library');
    await t.tap(find.byKey(const ValueKey('landmark-ad-old_library')));
    await t.pump(const Duration(milliseconds: 600));
    expect(ads, 1);
    expect(e.landmarkRemaining('old_library'), lessThan(r0));
    // a start button for an open landmark
    final before = e.s.coins;
    await t.ensureVisible(find.byKey(const ValueKey('landmark-start-grand_fountain')));
    await t.tap(find.byKey(const ValueKey('landmark-start-grand_fountain')));
    await t.pump(const Duration(milliseconds: 600));
    expect(e.s.coins, lessThan(before));
    expect(e.landmarkStatus('grand_fountain'), LandmarkStatus.building);
  });

  testWidgets('the region strip shows built landmarks; empty text when none', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final none = village();
    await open(t, none, HubTab.region, 'en');
    expect(find.byKey(const ValueKey('region-landmarks-none')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final e = withLandmarks();
    await open(t, e, HubTab.region, 'en');
    expect(find.byKey(const ValueKey('region-landmarks')), findsOneWidget);
  });
}
