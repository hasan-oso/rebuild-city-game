import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Rework R1: screenshots of the placement mode (numbers on lots, arrows to neighbours, confirm bar) and the type palette.
/// Writes docs/screenshots/rework_r1_*.png. Run: flutter test test/tool/gen_r1_screens_test.dart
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
    testWidgets('r1 placement screens $lang', (t) async {
      await setScreen(t, 360, 740, dpr: 2);
      final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
      final points = await loadParcelPoints(t, stages: [1]);
      final key = GlobalKey();
      final engine = newEngine(seed: 7);
      final app = newApp(engine: engine);
      await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
      await t.pump();
      engine.startStage(0);
      engine.s.coins = 1e9;
      engine.s.questsClaimed = 30;
      engine.s.city.districts.addAll(['east']);
      for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'shop'), (3, 'house')]) {
        engine.s.city.parcels[i]
          ..type = ty
          ..level = 1
          ..state = ParcelState.built;
      }
      engine.refreshCity();
      await pumpSeconds(t, 14);
      final home = t.state<HomeScreenState>(find.byType(HomeScreen));
      await t.tap(find.byKey(const ValueKey('build-button')));
      await pumpSeconds(t, 1.0);
      await save(t, key, 'rework_r1_palette_$lang');
      await t.tap(find.byKey(const ValueKey('palette-park')));
      await pumpSeconds(t, 0.8);
      final pv = engine.placementPreviews('park');
      home.placement.select(pv.entries.reduce((a, b) => a.value.score >= b.value.score ? a : b).key);
      await pumpSeconds(t, 0.5);
      await save(t, key, 'rework_r1_place_$lang');
      await t.pumpWidget(const SizedBox());
    });
  }
}
