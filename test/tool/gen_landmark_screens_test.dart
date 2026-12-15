import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// R8 screenshots: the Landmarks tab and the region strip with the rendered sprites, and the city map with the landmark on its
/// reserved spot (under construction, then finished). Writes docs/screenshots/r8_landmark_*.png.
/// Run: flutter test test/tool/gen_landmark_screens_test.dart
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

  GameEngine landmarksEngine() {
    final e = village();
    e.s.newTerm.bankedStars = 6;
    e.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3;
    e.s.landmarks.projects['grand_fountain'] = LandmarkProject()..stagesDone = 1;
    final long = e.cfg.landmarksCfg!.landmarks['old_library']!;
    final k = long.stages.indexWhere((x) => x.workSeconds >= e.cfg.landmarksCfg!.adMinStageSeconds);
    e.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
    e.s.gems = 500;
    e.startLandmark('old_library');
    return e;
  }

  Future<void> preload(WidgetTester t, GameEngine e) => t.runAsync(() async {
        await LandmarkArt.instance.ensureManifest();
        for (final d in e.landmarkDefs) {
          for (var k = 0; k <= d.stageCount; k++) {
            await LandmarkArt.instance.load(d.id, k);
          }
        }
      });

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r8 landmark tab $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final key = GlobalKey();
        for (final tab in [HubTab.landmarks, HubTab.region]) {
          final e = landmarksEngine();
          await preload(t, e);
          await t.pumpWidget(RepaintBoundary(
            key: key,
            child: hostApp(
              locale: Locale(lang),
              opener: (context) => TextButton(
                onPressed: () => showDialog<HubExit>(context: context, builder: (_) => CityHub(engine: e, tab: tab, ads: FakeAdService(), runAd: (_) async => true)),
                child: const Text('open'),
              ),
            ),
          ));
          await t.tap(find.text('open'));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
          await save(t, key, 'r8_landmark_${tab.name}_$tag');
          await t.pumpWidget(const SizedBox());
        }
      });

      testWidgets('r8 landmark map $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 1.0);
        final points = await loadParcelPoints(t, stages: [1, 2, 3]);
        final e = landmarksEngine();
        await preload(t, e);
        final key = GlobalKey();
        final app = newApp(engine: e);
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, assets: assets, atlas: atlas, points: points, locale: Locale(lang))));
        await t.pump();
        e.s.stats.collected = 20;
        await pumpSeconds(t, 3);
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
        await pumpSeconds(t, 2);
        await save(t, key, 'r8_landmark_map_building_$tag');
        // finish the stage that is being built: the celebration shows a moment later
        e.s.landmarks.projects['old_library']!.remainingSec = 0.1;
        await pumpSeconds(t, 0.6);
        await save(t, key, 'r8_landmark_map_celebrate_$tag');
        await pumpSeconds(t, 4);
        await save(t, key, 'r8_landmark_map_after_$tag');
        expect(find.byType(HomeScreen), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
