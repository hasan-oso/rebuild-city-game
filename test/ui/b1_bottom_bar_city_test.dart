import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/bottom_bar.dart' show RedDot;
import 'package:omranha/ui/main_hud.dart';
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  group('Phase B1: Bottom Bar & City Hub', () {
    testWidgets('MainBottomBar has exactly 4 chunky buttons (build, city, council, shop) and no giant x2', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final taps = <String>[];
      final e = village();
      final tick = ValueNotifier<int>(0);
      await t.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: SizedBox(
            height: 60,
            child: MainBottomBar(
              engine: e,
              secondTick: tick,
              dailyAvailable: () => true,
              onBuild: () => taps.add('build'),
              onCity: () => taps.add('city'),
              onCouncil: () => taps.add('council'),
              onShop: () => taps.add('shop'),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      for (final k in ['build-button', 'city-button', 'council-button', 'shop-button']) {
        expect(find.byKey(ValueKey(k)), findsOneWidget);
        await t.tap(find.byKey(ValueKey(k)));
      }
      expect(find.byKey(const ValueKey('income-x2')), findsNothing);
      expect(taps, ['build', 'city', 'council', 'shop']);
      expect(find.byType(RedDot).evaluate().length, lessThanOrEqualTo(1), reason: 'at most one red dot');
    });

    testWidgets('CityHub contains 3 clear tabs: Overview, Indicators, Needs', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);

      final e = village();
      e.s.questsClaimed = 4;
      e.refreshCity();

      await pumpOpen<HubExit>(
        t,
        locale: const Locale('en'),
        show: (ctx) => showDialog<HubExit>(
          context: ctx,
          builder: (_) => CityHub(engine: e),
        ),
      );

      // Check the 3 tabs
      expect(find.byKey(const ValueKey('hub-tab-overview')), findsOneWidget);
      expect(find.byKey(const ValueKey('hub-tab-indicators')), findsOneWidget);
      expect(find.byKey(const ValueKey('hub-tab-needs')), findsOneWidget);

      final en = lookupAppLocalizations(const Locale('en'));
      // Check Overview tab contents
      expect(find.text(en.mayorTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('hub-sat')), findsOneWidget);

      // Switch to Indicators tab
      await t.tap(find.byKey(const ValueKey('hub-tab-indicators')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('indicator-happiness')), findsOneWidget);
      expect(find.byKey(const ValueKey('indicator-housing')), findsOneWidget);

      // Switch to Needs tab
      await t.tap(find.byKey(const ValueKey('hub-tab-needs')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('need-housing')), findsOneWidget);
      expect(find.byKey(const ValueKey('need-action-housing')), findsOneWidget);

      await t.pumpWidget(const SizedBox());
    });

    testWidgets('RTL alignment: build mirrors to the right side in Arabic', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final tick = ValueNotifier<int>(0);
      await t.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: SizedBox(
            height: 60,
            child: MainBottomBar(
              engine: e,
              secondTick: tick,
              dailyAvailable: () => false,
              onBuild: () {},
              onCity: () {},
              onCouncil: () {},
              onShop: () {},
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      final build = t.getRect(find.byKey(const ValueKey('build-button')));
      final shop = t.getRect(find.byKey(const ValueKey('shop-button')));
      expect(build.center.dx, greaterThan(shop.center.dx));
    });
  });
}
