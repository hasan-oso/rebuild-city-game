import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/shop_dialog.dart';
import 'package:omranha/ui/wheel_painter.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Widget makeTestApp(Widget child, {Locale locale = const Locale('en')}) {
    return MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
  }

  group('Phase B2: ShopDialog & Wheel & Managers', () {
    testWidgets('ShopDialog has the daily gift, lucky wheel, ad offers and gem market (no manager tab any more)', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      final e = village();
      final ads = FakeAdService();
      e.s.gems = 100;

      await t.pumpWidget(makeTestApp(
        ShopDialog(engine: e, ads: ads),
      ));
      await t.pumpAndSettle();

      // Verify Header
      expect(find.byKey(const ValueKey('shop-close-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('shop-gems-balance')), findsOneWidget);
      expect(find.text('100'), findsOneWidget);

      // The managers tab moved to the council: no tabs left
      expect(find.byKey(const ValueKey('shop-tab-managers')), findsNothing);

      // Verify Daily Gift Card and claim button
      expect(find.byKey(const ValueKey('shop-daily-claim-button')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('shop-daily-claim-button')));
      await t.pumpAndSettle();
      expect(e.s.gems, greaterThan(100)); // claimed gems

      // Verify Lucky Wheel Card
      expect(find.byKey(const ValueKey('shop-wheel-open-button')), findsOneWidget);

      // Verify Ad Offers
      expect(find.byKey(const ValueKey('shop-ad-gems-tile')), findsOneWidget);
      expect(find.byKey(const ValueKey('shop-ad-cards-tile')), findsNothing);

      // Drag to reveal lower section
      await t.drag(find.byType(ListView), const Offset(0, -200));
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('shop-ad-coins-tile')), findsOneWidget);
      expect(find.byKey(const ValueKey('shop-gem-coins-t1-tile')), findsOneWidget);

      // Strict separation rule: Distance between bottom of ad coins and top of the first gem purchase >= 16dp
      final adCoinsBox = t.getRect(find.byKey(const ValueKey('shop-ad-coins-tile')));
      final gemPackBox = t.getRect(find.byKey(const ValueKey('shop-gem-coins-t1-tile')));
      final distance = gemPackBox.top - adCoinsBox.bottom;
      expect(distance, greaterThanOrEqualTo(16.0));

      await t.drag(find.byType(ListView), const Offset(0, -200));
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('shop-gem-coins-t1-tile')), findsOneWidget);
      expect(find.byKey(const ValueKey('shop-gem-coins-t2-tile')), findsOneWidget);
    });

    testWidgets('Lucky Wheel dialog opens, displays vector wheel and spins', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      final e = village();
      final ads = FakeAdService();

      await t.pumpWidget(makeTestApp(
        ShopDialog(engine: e, ads: ads),
      ));
      await t.pumpAndSettle();

      // Open wheel dialog
      await t.tap(find.byKey(const ValueKey('shop-wheel-open-button')));
      await t.pumpAndSettle();

      // Verify Wheel elements
      expect(find.byKey(const ValueKey('wheel-disc')), findsOneWidget);
      expect(find.byType(WheelPointer), findsOneWidget);
      expect(find.byKey(const ValueKey('wheel-spin-button')), findsOneWidget);

      // Tap spin
      await t.tap(find.byKey(const ValueKey('wheel-spin-button')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 900));
      await t.pumpAndSettle();

      // Verify spin counted and prize banner appeared
      expect(e.s.gems + e.s.totalEarned, greaterThan(0), reason: 'a prize was paid');
      expect(find.byKey(const ValueKey('wheel-prize-banner')), findsOneWidget);
    });

    testWidgets('RTL layout in Arabic and viewports responsiveness', (t) async {
      for (final (w, h) in [(360.0, 640.0), (360.0, 800.0), (411.0, 891.0)]) {
        await setScreen(t, w, h, dpr: 2);
        final e = village();
        final ads = FakeAdService();

        await t.pumpWidget(makeTestApp(
          ShopDialog(engine: e, ads: ads),
          locale: const Locale('ar'),
        ));
        await t.pumpAndSettle();

        expect(find.byKey(const ValueKey('shop-daily-claim-button')), findsOneWidget);
      }
    });
  });
}
