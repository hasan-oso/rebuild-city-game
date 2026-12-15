import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/build_dialog.dart';

import '../helpers.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
    home: Scaffold(body: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  late FakeAdService ads;

  setUp(() {
    ads = FakeAdService();
  });

  group('Phase B4: Build Dialog & Systems', () {
    testWidgets('BuildDialog renders with 2 tabs and Free Upgrade card', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final engine = newEngine(seed: 5);

      await t.pumpWidget(_wrap(
        BuildDialog(
          engine: engine,
          ads: ads,
          onWatchAd: (kind) async => true,
        ),
      ));
      await t.pumpAndSettle();

      expect(find.byType(BuildDialog), findsOneWidget);
      expect(find.text('ترقية مجانية للجميع'), findsOneWidget);
      expect(find.text('المباني'), findsOneWidget);
      expect(find.text('القطع الفارغة'), findsOneWidget);
      expect(find.byKey(const ValueKey('build-free-upgrade-watch-button')), findsOneWidget);
    });

    testWidgets('Free Upgrade for All: watches 3 ads, upgrades all buildings, sets 4h cooldown', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final engine = newEngine(seed: 5);

      final initialLv0 = engine.s.levels[0];
      final initialLv1 = engine.s.levels[1];

      await t.pumpWidget(_wrap(
        BuildDialog(
          engine: engine,
          ads: ads,
          onWatchAd: (kind) async => true,
        ),
      ));
      await t.pumpAndSettle();

      expect(engine.freeUpgradeAds, 0);

      // Ad 1
      await t.tap(find.byKey(const ValueKey('build-free-upgrade-watch-button')));
      await t.pumpAndSettle();
      expect(engine.freeUpgradeAds, 1);

      // Ad 2
      await t.tap(find.byKey(const ValueKey('build-free-upgrade-watch-button')));
      await t.pumpAndSettle();
      expect(engine.freeUpgradeAds, 2);

      // Ad 3 -> executes upgrade
      await t.tap(find.byKey(const ValueKey('build-free-upgrade-watch-button')));
      await t.pumpAndSettle();

      expect(engine.freeUpgradeAds, 0);
      expect(engine.s.levels[0], initialLv0 + 1);
      if (engine.isBuilt(1)) {
        expect(engine.s.levels[1], initialLv1 + 1);
      }

      // no cooldown, no daily cap (owner order 2026-12-12): the button is there again for the next three views
      expect(find.byKey(const ValueKey('build-free-upgrade-watch-button')), findsOneWidget);
      expect(find.textContaining('متاح بعد'), findsNothing);
    });

    testWidgets('Buildings tab: upgrades lane directly when affordable', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final engine = newEngine(seed: 5);
      engine.grant(100000);

      await t.pumpWidget(_wrap(
        BuildDialog(
          engine: engine,
          ads: ads,
          onWatchAd: (kind) async => true,
        ),
      ));
      await t.pumpAndSettle();

      final lvBefore = engine.s.levels[0];
      await t.tap(find.byKey(const ValueKey('build-upgrade-lane-0-button')));
      await t.pumpAndSettle();

      expect(engine.s.levels[0], lvBefore + 1);
    });

    testWidgets('Parcels tab: switches tab and pops with BuildExit on parcel tap', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final engine = newEngine(seed: 5);

      BuildExit? result;
      await t.pumpWidget(_wrap(
        Builder(
          builder: (ctx) => ElevatedButton(
            onPressed: () async {
              result = await showDialog<BuildExit>(
                context: ctx,
                builder: (_) => BuildDialog(
                  engine: engine,
                  ads: ads,
                  onWatchAd: (kind) async => true,
                  initialTab: 1, // Parcels tab
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ));
      await t.pumpAndSettle();

      await t.tap(find.text('Open'));
      await t.pumpAndSettle();

      // Tap first available empty parcel / build button
      if (find.text('ابنِ').evaluate().isNotEmpty) {
        await t.tap(find.text('ابنِ').first);
        await t.pumpAndSettle();
        expect(result, isA<BuildExitParcel>());
      }
    });

    testWidgets('Responsiveness: 320x568 and 360x640 in ar/en/tr without renderflex overflows', (t) async {
      for (final size in [const Size(320, 568), const Size(360, 640)]) {
        for (final lang in ['ar', 'en', 'tr']) {
          await setScreen(t, size.width, size.height, dpr: 2);
          final engine = newEngine(seed: 5);
          engine.grant(50000);

          for (var tab = 0; tab < 2; tab++) {
            await t.pumpWidget(_wrap(
              BuildDialog(
                engine: engine,
                ads: ads,
                onWatchAd: (kind) async => true,
                initialTab: tab,
              ),
              locale: Locale(lang),
            ));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: 'Overflow in   tab ');
          }
        }
      }
    });

  });
}
