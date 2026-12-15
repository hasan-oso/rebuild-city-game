import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Rework R4: the council tree (two branches) and the region map on the real main screen. en + ar, 360x640 and 320x568.
/// Writes docs/screenshots/r4_STATE_LANG_WxH.png. Run: flutter test test/tool/gen_r4_screens_test.dart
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
      testWidgets('r4 council and region $lang ${w.toInt()}x${h.toInt()}', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        final app = newApp(engine: engine);
        final name = '${lang}_${w.toInt()}x${h.toInt()}';
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        engine.startStage(0);
        engine.skipGuide();
        // a player who finished the village (two stars), took one level of Market Days, and has a gift from the old save
        final r = engine.s.region;
        r.records['village'] = r.recordOf('village')
          ..finished = true
          ..goals = true;
        r.records['town'] = r.recordOf('town')..finished = true;
        engine.s.council.granted['cr_damage_1'] = 2;
        engine.buyCouncil('eco_income_1');
        await pumpSeconds(t, 2);

        await t.tap(find.byKey(const ValueKey('council-button')));
        await pumpSeconds(t, 0.6);
        await save(t, key, 'r4_council_economy_$name');
        await t.tap(find.byKey(const ValueKey('council-tab-crisis')));
        await pumpSeconds(t, 0.4);
        await save(t, key, 'r4_council_crisis_$name');
        await t.tap(find.byKey(const ValueKey('council-tab-services')));
        await pumpSeconds(t, 0.4);
        await t.drag(find.byKey(const ValueKey('council-list-services')), const Offset(0, -400));
        await pumpSeconds(t, 0.4);
        await save(t, key, 'r4_council_services_later_$name');
        t.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
        await pumpSeconds(t, 0.4);

        await t.tap(find.byKey(const ValueKey('city-button')));
        await pumpSeconds(t, 0.6);
        await t.tap(find.byKey(const ValueKey('hub-tab-region')));
        await pumpSeconds(t, 0.4);
        await save(t, key, 'r4_region_top_$name');
        await t.drag(find.byKey(const ValueKey('hub-body-region')), const Offset(0, -700));
        await pumpSeconds(t, 0.4);
        await save(t, key, 'r4_region_bottom_$name');
        expect(t.takeException(), isNull);
        expect(find.byType(HomeScreen), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
