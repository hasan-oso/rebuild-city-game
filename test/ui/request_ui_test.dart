import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// The neighbour chip sits in the toast slot, the card shows both effects before choosing, an answer clears it.
/// Also writes docs/screenshots/r2_request_LANG_WxH.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      testWidgets('request chip and card $lang ${w.toInt()}x${h.toInt()}', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        final app = newApp(engine: engine);
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        engine.s.coins = 5e6;
        engine.s.levels[0] = 12;
        await pumpSeconds(t, 2);
        expect(find.byKey(const ValueKey('request-chip')), findsNothing);
        engine.s.reqPending = 'bakery_queue';
        engine.pinSatisfaction(null);
        await pumpSeconds(t, 1);
        expect(find.byKey(const ValueKey('request-chip')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('request-chip')));
        await pumpSeconds(t, 1);
        expect(find.byKey(const ValueKey('request-choice-0')), findsOneWidget);
        expect(find.byKey(const ValueKey('request-choice-1')), findsOneWidget);
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: 2);
          return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        });
        File('docs/screenshots/r2_request_${lang}_${w.toInt()}x${h.toInt()}.png').writeAsBytesSync(bytes!);
        await t.tap(find.byKey(const ValueKey('request-choice-1')));
        await pumpSeconds(t, 1);
        expect(engine.pendingRequest, isNull);
        expect(find.byKey(const ValueKey('request-chip')), findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
