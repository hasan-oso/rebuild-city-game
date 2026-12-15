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
    engine.startStage(0);
    engine.s.gems = 150;
    setup?.call(engine);
    await pumpSeconds(t, 2);
    if (after != null) await after(t, engine);
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('docs/screenshots/gems/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  testWidgets('generate gem economy golden screenshots', (t) async {
    const ar = Locale('ar');
    const en = Locale('en');
    const tr = Locale('tr');

    // 1. Shop Dialog Gems Market - Arabic 360x640
    await shot(t, name: 'shop_gems_ar_360', locale: ar, w: 360, h: 640, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('shop-button')));
      await pumpSeconds(t, 1.0);
    });

    // 2. Shop Dialog Gems Market - English 390x844
    await shot(t, name: 'shop_gems_en_390', locale: en, w: 390, h: 844, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('shop-button')));
      await pumpSeconds(t, 1.0);
    });

    // 3. Shop Dialog Gems Market - Turkish 360x800
    await shot(t, name: 'shop_gems_tr_360', locale: tr, w: 360, h: 800, after: (t, e) async {
      await t.tap(find.byKey(const ValueKey('shop-button')));
      await pumpSeconds(t, 1.0);
    });
  });
}
