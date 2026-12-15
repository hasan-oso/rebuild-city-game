import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Rework R2: the play layer on the main screen: a small incident, the finale preparation, a finale wave, the finale
/// result, the neighbour with a request, the guided start. en + ar, 360x640 and 320x568.
/// Writes docs/screenshots/r2_STATE_LANG_WxH.png. Run: flutter test test/tool/gen_r2_screens_test.dart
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
      testWidgets('r2 play screens $lang ${w.toInt()}x${h.toInt()}', (t) async {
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
        for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'school'), (3, 'house'), (4, 'clinic'), (5, 'house'), (6, 'shop'), (7, 'shelter')]) {
          engine.s.city.parcels[i]
            ..type = ty
            ..level = 2
            ..state = ParcelState.built;
        }
        engine.refreshCity();
        final app = newApp(engine: engine);
        final name = '${lang}_${w.toInt()}x${h.toInt()}';
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 2);
        final home = t.state<HomeScreenState>(find.byType(HomeScreen));

        // 1) a small incident with a crew on its way to another one
        engine.spawnIncident(kind: 'fire', parcel: 0);
        final second = engine.spawnIncident(kind: 'sickness', parcel: 3)!;
        home.focusTarget(const FocusParcel(0));
        await pumpSeconds(t, 3);
        engine.dispatchCrew(second.id);
        await pumpSeconds(t, 2);
        await save(t, key, 'r2_incident_$name');
        // resolve both
        await pumpSeconds(t, 60);

        // 2) the finale: preparation with two picks
        expect(engine.startFinale(), isTrue);
        await pumpSeconds(t, 1.5);
        engine.choosePrep('crew');
        engine.choosePrep('generator', parcel: 4);
        engine.disaster.active!.picks['generator'] = 4;
        await pumpSeconds(t, 1.5);
        await save(t, key, 'r2_finale_prep_$name');

        // 3) wave 1 under way
        engine.finaleReady();
        await pumpSeconds(t, 3);
        for (var i = 0; i < 25; i++) {
          await pumpSeconds(t, 1);
          if (engine.crews!.incidents.length >= 2) break;
        }
        final open = engine.crews!.incidents.where((x) => !x.taken).toList();
        if (open.isNotEmpty) engine.dispatchCrew(open.first.id);
        await pumpSeconds(t, 2);
        await save(t, key, 'r2_finale_wave_$name');
        // 4) the finale runs out (the bot crews handle what they can): the result dialog
        for (var i = 0; i < 200 && engine.disaster.active != null; i++) {
          for (final x in engine.crews!.incidents.where((x) => !x.taken).take(1)) {
            engine.dispatchCrew(x.id);
          }
          await pumpSeconds(t, 1);
        }
        await pumpSeconds(t, 3);
        await save(t, key, 'r2_finale_result_$name');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });

      testWidgets('r2 guided start $lang ${w.toInt()}x${h.toInt()}', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        engine.s.guide = 0; // a new game: the six guided steps
        final app = newApp(engine: engine);
        final name = '${lang}_${w.toInt()}x${h.toInt()}';
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 3);
        await save(t, key, 'r2_guide_start_$name');
        expect(engine.guideActive, isTrue);
        // R4: the guide bubble reports its top so that map money bubbles below it wait
        final home = t.state<HomeScreenState>(find.byType(HomeScreen));
        expect(home.guideTop.value, isNotNull);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
