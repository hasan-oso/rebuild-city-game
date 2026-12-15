import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/art/palette.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/requests.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/request_dialog.dart';
import 'package:omranha/ui/request_texts.dart';

import '../helpers.dart';

/// R8: every card of cities 2 and 3 fits the 320 dp wide decision card in ar, en and tr (no overflow), and one card per
/// city is saved as docs/screenshots/r8_requests_cN_ar_320x568.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Widget host(Locale locale, GameEngine engine, RequestCard card, GlobalKey key) => RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
          home: Scaffold(backgroundColor: Pal.ink.withValues(alpha: 0.6), body: Center(child: RequestDialog(engine: engine, card: card))),
        ),
      );

  testWidgets('every city card renders without overflow at 320x568 in ar, en and tr', (t) async {
    await setScreen(t, 320, 568, dpr: 2);
    final engine = newEngine(seed: 3);
    engine.s.coins = 1e9;
    final cards = [for (final c in engine.cfg.requests!.cards) if (c.city == 2 || c.city == 3) c];
    expect(cards.length, greaterThanOrEqualTo(36));
    for (final lang in ['ar', 'en', 'tr']) {
      for (final c in cards) {
        final key = GlobalKey();
        await t.pumpWidget(host(Locale(lang), engine, c, key));
        await t.pump();
        expect(t.takeException(), isNull, reason: '$lang ${c.id}');
        final l = await AppLocalizations.delegate.load(Locale(lang));
        final tx = requestTexts(l, c.id);
        expect(find.text(tx.text), findsOneWidget, reason: '$lang ${c.id}');
        expect(find.text(tx.a), findsOneWidget);
        expect(find.text(tx.b), findsOneWidget);
        final card = t.getRect(find.byType(RequestDialog));
        expect(card.width, lessThanOrEqualTo(320));
        expect(card.height, lessThanOrEqualTo(568));
      }
    }
  });

  for (final city in [2, 3]) {
    testWidgets('screenshot of a city $city card in Arabic at 320x568', (t) async {
      await setScreen(t, 320, 568, dpr: 2);
      final engine = newEngine(seed: 3);
      engine.s.coins = 1e9;
      engine.s.levels[0] = 12;
      final id = city == 2 ? 'c2_quiet_ward' : 'c3_extra_truck';
      final card = engine.cfg.requests!.byId(id)!;
      final key = GlobalKey();
      await t.pumpWidget(host(const Locale('ar'), engine, card, key));
      await t.pump();
      expect(t.takeException(), isNull);
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File('docs/screenshots/r8_requests_c${city}_ar_320x568.png').writeAsBytesSync(bytes!);
    });
  }
}
