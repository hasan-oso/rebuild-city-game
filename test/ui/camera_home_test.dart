import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';

/// The map camera inside the real HomeScreen: sheet focus, hint, HUD vs map gestures, stage change.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);
  setUp(resetCameraHintForTest);

  final en = lookupAppLocalizations(const Locale('en'));

  Future<(HomeScreenState, dynamic)> pumpHome(WidgetTester t,
      {Locale locale = const Locale('en'), List<int> levels = const [1, 1, 1], List<int> stages = const [1]}) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: stages, scale: 0.25);
    final engine = newEngine(seed: 5);
    for (var i = 0; i < levels.length; i++) {
      engine.s.levels[i] = levels[i];
    }
    engine.s.stats.collected = 5; // the first-minute "tap to collect" hint is over
    engine.pinSatisfaction(60.0); // no mood banner: the test sets lane levels with no houses behind them
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app, locale: locale, assets: assets, atlas: atlas));
    await t.pump();
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine);
  }

  Future<void> settle(WidgetTester t) async {
    await t.pump(const Duration(milliseconds: 16));
    await pumpSeconds(t, 1.0);
  }

  testWidgets('opening the upgrade sheet focuses the plot above it; closing brings the old camera back', (t) async {
    final (home, engine) = await pumpHome(t);
    final cam = home.camera;
    expect(cam.camera, StageCamera.fit);
    final g = home.stageGeometry!;
    final scene = g.scene;
    // tap the market building through the map
    await t.tapAt(g.pt(scene.plots[1].anchor).translate(0, -40));
    await t.pump();
    expect(find.byType(UpgradeSheet), findsOneWidget);
    expect(home.sheetLane.value, 1);
    await settle(t);
    expect(cam.zoom, greaterThanOrEqualTo(1.3 - 1e-9));
    final inset = home.mapInsets(sheet: true);
    final at = home.stageGeometry!.pt(scene.plotFocus(1));
    expect(at.dy, inInclusiveRange(inset.top - 1, 800 - inset.bottom + 1), reason: 'the plot sits in the free area above the sheet');
    expect(at.dx, inInclusiveRange(0, 360));
    expect(engine.selected, 1);
    // the whole plot (pad front + bubble above the roof) is above the sheet and below the HUD
    final geo = home.stageGeometry!;
    expect(geo.plotBottom(1), lessThan(800 - inset.bottom + 40));
    expect(geo.bubbleRect(1, 40).top, greaterThan(inset.top - 40));
    // a different plot while the sheet is open re-focuses (the world is big: bring the whole map back to reach plot 2)
    cam.jumpTo(StageCamera.fit);
    await t.pump();
    final fitGeo = home.stageGeometry!;
    await t.tapAt(fitGeo.pt(scene.plots[2].anchor).translate(0, -40));
    await settle(t);
    expect(home.sheetLane.value, 2);
    expect(home.stageGeometry!.pt(scene.plotFocus(2)).dy, inInclusiveRange(inset.top - 1, 800 - inset.bottom + 1));
    // close: back to the camera from before the sheet
    home.sheetLane.value = null;
    await settle(t);
    expect(cam.camera.zoom, closeTo(1.0, 1e-6));
    expect(cam.camera.pan.distance, lessThan(1e-6));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('closing the sheet restores a zoomed camera, but keeps the map where the player moved it', (t) async {
    final (home, _) = await pumpHome(t);
    final cam = home.camera;
    final l = cam.layout!;
    cam.jumpTo(l.zoomAround(StageCamera.fit, const Offset(150, 420), 1.5));
    await t.pump();
    final before = cam.camera;
    home.sheetLane.value = 1;
    await settle(t);
    expect(cam.zoom, closeTo(1.5, 1e-9), reason: 'already zoomed in: keep that zoom');
    expect(cam.camera, isNot(before));
    home.sheetLane.value = null;
    await settle(t);
    expect(cam.camera.zoom, closeTo(before.zoom, 1e-6));
    expect((cam.camera.pan - before.pan).distance, lessThan(1e-6));

    // player drags the map while the sheet is open: closing must not undo that
    home.sheetLane.value = 0;
    await settle(t);
    await t.dragFrom(const Offset(180, 320), const Offset(25, 30));
    await t.pump();
    final moved = cam.camera;
    home.sheetLane.value = null;
    await settle(t);
    expect(cam.camera, moved);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('there is no fit-map / zoom / locate button, pinch still zooms', (t) async {
    final (home, _) = await pumpHome(t);
    final cam = home.camera;
    expect(cam.zoom, closeTo(1.0, 1e-9));
    Set<String> tips() => {for (final w in t.widgetList<Tooltip>(find.byType(Tooltip))) w.message ?? ''};
    final before = tips();
    // two fingers on the map spread apart
    final a = await t.startGesture(const Offset(150, 420), pointer: 1);
    final b = await t.startGesture(const Offset(210, 420), pointer: 2);
    for (var i = 1; i <= 8; i++) {
      await a.moveTo(Offset(150 - i * 6.0, 420));
      await b.moveTo(Offset(210 + i * 6.0, 420));
      await t.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await t.pump(const Duration(milliseconds: 100));
    expect(cam.zoom, greaterThan(1.3), reason: 'pinch zooms in');
    // zoomed in: still no teal fit button, no zoom +/- and no locate control
    expect(tips(), before, reason: 'zooming in adds no control (the teal "fit map" button is gone)');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('HUD buttons, the goal chip and the sheet keep their touches; map gestures never fire under them', (t) async {
    final (home, _) = await pumpHome(t);
    final cam = home.camera;
    await t.dragFrom(const Offset(180, 30), const Offset(0, 120)); // the coin pill
    await t.dragFrom(const Offset(150, 88), const Offset(-90, 0)); // the goal chip (a swipe there shows the next goal)
    await t.pump();
    expect(cam.userEpoch, 0);
    expect(cam.camera, StageCamera.fit);
    await t.tap(find.byTooltip(en.settingsTooltip));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byTooltip(en.settingsTooltip), findsWidgets);
    expect(cam.userEpoch, 0);
    expect(find.byType(Dialog), findsOneWidget, reason: 'the settings dialog opened, not a map tap');
    await t.pumpWidget(const SizedBox());

    // with the sheet open the sheet itself swallows drags
    final (home2, _) = await pumpHome(t);
    home2.sheetLane.value = 1;
    await settle(t);
    final before = home2.camera.camera;
    await t.dragFrom(t.getCenter(find.byType(UpgradeSheet)), const Offset(-70, -50));
    await t.pump();
    expect(home2.camera.userEpoch, 0);
    expect(home2.camera.camera, before);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a new stage starts at the fit view', (t) async {
    final (home, engine) = await pumpHome(t, stages: [1, 2]);
    final cam = home.camera;
    cam.jumpTo(cam.layout!.zoomAround(StageCamera.fit, const Offset(150, 420), 1.9));
    await t.pump();
    expect(cam.zoom, greaterThan(1.05));
    engine.startStage(1);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(cam.camera, StageCamera.fit);
    expect(home.stageGeometry!.scene.stage, 2);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  group('first-time camera hint', () {
    testWidgets('shows once when three buildings stand, hides again, and never comes back', (t) async {
      final (home, _) = await pumpHome(t);
      expect(find.text(en.cameraHint), findsNothing);
      await pumpSeconds(t, 6);
      expect(find.text(en.cameraHint), findsOneWidget);
      expect(home.tipIndex.value, kCameraTip);
      // the 9 s window ends by itself
      await pumpSeconds(t, 12);
      expect(find.text(en.cameraHint), findsNothing);
      await pumpSeconds(t, 15);
      expect(find.text(en.cameraHint), findsNothing, reason: 'once per app run');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a tap on the bubble dismisses it', (t) async {
      final (home, _) = await pumpHome(t);
      await pumpSeconds(t, 6);
      expect(find.text(en.cameraHint), findsOneWidget);
      await t.tap(find.text(en.cameraHint));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(en.cameraHint), findsNothing);
      expect(home.tipIndex.value, isNull);
      await pumpSeconds(t, 15);
      expect(find.text(en.cameraHint), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('not in stage 1 with fewer than three buildings; yes from stage 2 on', (t) async {
      final (home, engine) = await pumpHome(t, levels: const [1, 1, 0], stages: [1, 2]);
      await pumpSeconds(t, 8);
      expect(find.text(en.cameraHint), findsNothing);
      engine.startStage(1);
      engine.s.stats.collected = 5; // a new stage restarts the per-stage stats (and its first-minute hints)
      await t.pump();
      await pumpSeconds(t, 7);
      expect(find.text(en.cameraHint), findsOneWidget);
      expect(home.tipIndex.value, kCameraTip);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('fits at the narrowest layouts in every language (no overflow)', (t) async {
      for (final loc in const ['en', 'ar', 'tr']) {
        resetCameraHintForTest();
        await setScreen(t, 320, 568, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, scale: 0.25);
        final engine = newEngine(seed: 5);
        for (var i = 0; i < 3; i++) {
          engine.s.levels[i] = 1;
        }
        engine.s.stats.collected = 5;
        engine.pinSatisfaction(60.0);
        await t.pumpWidget(wrapHome(newApp(engine: engine), locale: Locale(loc), assets: assets, atlas: atlas));
        await t.pump();
        await pumpSeconds(t, 6);
        expect(find.text(lookupAppLocalizations(Locale(loc)).cameraHint), findsOneWidget, reason: loc);
        expect(t.takeException(), isNull, reason: loc);
        await t.pumpWidget(const SizedBox());
      }
    });
  });
}
