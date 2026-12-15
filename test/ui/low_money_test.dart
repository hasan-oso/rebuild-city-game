import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_scheduler.dart' show AdSchedulerTiming;
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/ad_coins_button.dart';
import 'package:omranha/ui/ad_coins_host.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/low_money.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';
import '../unit/unit_support.dart' show satisfy;
import 'city_ui_support.dart' show unlockEverything;

/// The "You need X more" strip, the half-price button of the building window, the forced pre-screen and the ad wiring
/// of the home screen (taps, dialogs, natural moments), with the fake ad service.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadCairo();
    SfxPlayer.instance.enabled = false;
  });
  setUp(resetCameraHintForTest);

  const locales = [Locale('en'), Locale('ar')];
  const sizes = <(String, double, double)>[('360x640', 360, 640), ('320x568', 320, 568)];

  // ---- the strip on its own ---------------------------------------------------------------------------------------

  Widget host(Locale locale, Widget child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
        home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.all(10), child: child))),
      );

  /// A controller on a fresh engine that is short of [coins] for a purchase of [cost].
  ({GameEngine e, FakeAdService ads, LowMoneyController c, List<int> runs}) rig({
    FakeAdService? service,
    double coins = 0,
    int level0 = 150,
  }) {
    final e = newEngine(seed: 3);
    e.s.levels[0] = level0; // income high enough that the low-money cap (economy.json lowMoney.capMinutes) does not bite
    e.s.coins = coins;
    final ads = service ?? FakeAdService();
    final runs = <int>[];
    late final LowMoneyController c;
    c = LowMoneyController(engine: e, ads: ads, runAd: () => ads.showRewarded(RewardedKind.lowMoney));
    addTearDown(() {
      c.dispose();
      ads.dispose();
    });
    return (e: e, ads: ads, c: c, runs: runs);
  }

  group('strip layout', () {
    for (final locale in locales) {
      for (final (name, w, h) in sizes) {
        testWidgets('${locale.languageCode} $name: text, gold button and close fit, at least 48 dp, at most 96 dp tall', (t) async {
          await setScreen(t, w, h, dpr: 2);
          final r = rig();
          r.c.show(2500, () => true);
          await t.pumpWidget(host(locale, LowMoneySlot(controller: r.c)));
          await t.pump();
          expect(t.takeException(), isNull);
          final l = lookupAppLocalizations(locale);
          expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
          expect(find.text(l.lowMoneyNeed(fmtNum(2500))), findsOneWidget);
          expect(find.text(l.lowMoneyWatch(fmtNum(r.e.lowMoneyAmount(2500)))), findsOneWidget);
          final strip = t.getSize(find.byKey(const ValueKey('low-money-strip')));
          expect(strip.height, inInclusiveRange(48, 96));
          expect(strip.width, lessThanOrEqualTo(w));
          for (final k in const ['low-money-watch', 'low-money-close']) {
            final s = t.getSize(find.byKey(ValueKey(k)));
            expect(s.height, greaterThanOrEqualTo(48), reason: k);
            expect(s.width, greaterThanOrEqualTo(48), reason: k);
          }
          // RTL: the close button sits at the end of the row, the text at the start
          final textX = t.getCenter(find.byKey(const ValueKey('low-money-need'))).dx;
          final closeX = t.getCenter(find.byKey(const ValueKey('low-money-close'))).dx;
          expect(closeX > textX, locale.languageCode == 'en');
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('strip flow', () {
    testWidgets('watching pays the amount and carries the refused purchase out once, then the strip is gone', (t) async {
      final r = rig();
      final cost = r.e.eco.upgradeCost(r.e.stageCfg, 1, 0);
      var runs = 0;
      r.c.show(cost, () {
        runs++;
        return r.e.buy(1, BuyMode.one);
      });
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      await t.pump();
      final amount = r.e.lowMoneyAmount(cost);
      expect(amount, greaterThanOrEqualTo(cost));
      Offset? from;
      r.c.onClaimed = (o, a) => from = o;
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(runs, 1);
      expect(r.e.s.levels[1], 1, reason: 'the refused build went through');
      expect(r.e.s.coins, closeTo(amount - cost, 1e-6));
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      expect(from, isNotNull);
      expect(r.ads.rewardedKinds, [RewardedKind.lowMoney]);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('repeated reward callbacks pay and run the purchase exactly once', (t) async {
      final r = rig();
      r.ads.queue(AdScript.repeated());
      final cost = r.e.eco.upgradeCost(r.e.stageCfg, 1, 0);
      var runs = 0;
      r.c.show(cost, () {
        runs++;
        return r.e.buy(1, BuyMode.one);
      });
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.tap(find.byKey(const ValueKey('low-money-watch')), warnIfMissed: false); // a second tap while it runs
      await t.pump();
      await t.pump(const Duration(seconds: 10));
      expect(runs, 1);
      expect(r.e.s.levels[1], 1);
      expect(r.ads.rewardedShown, 1);
      await t.pump(const Duration(minutes: 1));
      expect(runs, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('coins that still do not suffice (20 minute cap) are paid, the purchase does not run', (t) async {
      final r = rig(level0: 1); // tiny income: the cap is far below a big price
      final cost = r.e.eco.upgradeCost(r.e.stageCfg, 2, 0); // the 125000 coin well
      var runs = 0;
      r.c.show(cost, () {
        runs++;
        return true;
      });
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      final amount = r.e.lowMoneyAmount(cost);
      expect(amount, lessThan(cost));
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump(const Duration(milliseconds: 50));
      expect(runs, 0);
      expect(r.e.s.coins, closeTo(amount, 1e-6));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('gate: the button shows "Ad loading..." and does nothing while the ad runs; the result lands when it ends', (t) async {
      final gate = Completer<void>();
      final r = rig(service: FakeAdService()..gate = gate.future);
      var runs = 0;
      r.c.show(10, () {
        runs++;
        return true;
      });
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump();
      expect(find.text('Ad loading...'), findsOneWidget);
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('low-money-watch'))).enabled, isFalse);
      expect(r.e.s.coins, 0);
      gate.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(runs, 1);
      expect(r.e.s.coins, greaterThan(0));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('an ad closed early (grantsReward false) pays nothing, runs nothing; the offer is there again at once', (t) async {
      final r = rig(service: FakeAdService(grantsReward: false));
      var runs = 0;
      r.c.show(10, () {
        runs++;
        return true;
      });
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump(const Duration(milliseconds: 50));
      expect(runs, 0);
      expect(r.e.s.coins, 0);
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      // no gap any more (owner order 2026-12-12): the offer is ready again at once
      expect(r.ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(r.c.show(10, () => true), isTrue);
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('ads off / first-session grace: nothing is offered; the close button dismisses; coins arriving dismiss it', (t) async {
      final off = rig(service: FakeAdService(off: true));
      expect(off.c.show(10, () => true), isFalse);
      final grace = rig(service: FakeAdService(inGrace: true));
      expect(grace.c.show(10, () => true), isFalse);

      final r = rig();
      r.c.show(100, () => true);
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('low-money-close')));
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);

      r.c.show(100, () => true);
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      r.e.s.coins = 100;
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing, reason: 'the player can buy it now');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a disaster hides it (service says unavailable); an unanswered strip leaves by itself', (t) async {
      final r = rig();
      r.ads.setDisasterActive(true);
      expect(r.c.show(10, () => true), isFalse);
      r.ads.setDisasterActive(false);
      expect(r.c.show(10, () => true), isTrue);
      await t.pumpWidget(host(const Locale('en'), LowMoneySlot(controller: r.c)));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      r.ads.setDisasterActive(true);
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      r.ads.setDisasterActive(false);
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      await t.pump(Duration(seconds: r.c.lifeSeconds.ceil() + 1));
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('only the newest slot shows the strip; when its surface goes away the offer goes with it', (t) async {
      final r = rig();
      r.c.show(100, () => true);
      Widget app(bool second) => host(
            const Locale('en'),
            Column(mainAxisSize: MainAxisSize.min, children: [
              LowMoneySlot(controller: r.c, key: const ValueKey('a')),
              if (second) LowMoneySlot(controller: r.c, key: const ValueKey('b')),
            ]),
          );
      await t.pumpWidget(app(false));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      await t.pumpWidget(app(true));
      await t.pump();
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget, reason: 'one strip, on the newest slot');
      await t.pumpWidget(app(false));
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      expect(r.c.offer, isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  // ---- inside the home screen -------------------------------------------------------------------------------------

  Future<(HomeScreenState, GameEngine, FakeAdService)> pumpHome(
    WidgetTester t, {
    FakeAdService? service,
    Locale locale = const Locale('en'),
    double w = 360,
    double h = 800,
    void Function(GameEngine e)? setup,
  }) async {
    await setScreen(t, w, h, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.25);
    final engine = newEngine(seed: 5);
    engine.s.sessions = 5;
    engine.s.stats.collected = 5;
    setup?.call(engine);
    final ads = service ?? FakeAdService();
    final app = newApp(engine: engine, ads: ads);
    await t.pumpWidget(wrapHome(app, locale: locale, assets: assets, atlas: atlas));
    await t.pump();
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine, ads);
  }

  Future<void> openSheet(WidgetTester t, HomeScreenState home, int lane) async {
    home.sheetLane.value = lane;
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
  }

  /// Bakery and market just built: the market's next upgrade is about 4 minutes of income, which the low-money ad
  /// (3 minutes of income at least, 1.1 x the gap) covers.
  void grown(GameEngine e) { e.s.levels[0] = 9;
    e.s.levels[1] = 1;
  }

  /// Bakery and well just built: the well's next upgrade costs about 27 minutes of income, worth a half-price ad.
  void halfSetup(GameEngine e) {
    e.s.levels[0] = 1;
    e.s.levels[2] = 1;
    expect(e.halfPriceWorth(e.quote(2, BuyMode.one).cost), isTrue);
  }

  group('half-price upgrade in the building window', () {
    testWidgets('visible under the upgrade button; the ad first, then ONE level at half price', (t) async {
      final (home, e, ads) = await pumpHome(t, setup: halfSetup);
      final full = e.quote(2, BuyMode.one).cost;
      expect(e.halfPriceWorth(full), isTrue);
      final f = e.halfPriceFactorFor(full); // half, the discount capped at halfPrice.capMinutes of income
      e.s.coins = full * (f + 0.1);
      await openSheet(t, home, 2);
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.halfPriceUpgrade), findsOneWidget);
      final b = t.widget<ChunkyButton>(find.byKey(const ValueKey('half-price')));
      expect(b.enabled, isTrue, reason: 'the half price plus 10 % covers it');
      expect(t.getSize(find.byKey(const ValueKey('half-price'))).height, greaterThanOrEqualTo(48));
      final coins = e.s.coins;
      await t.tap(find.byKey(const ValueKey('half-price')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(ads.rewardedKinds, [RewardedKind.halfPriceUpgrade]);
      expect(e.s.levels[2], 2);
      expect(e.s.coins, closeTo(coins - full * f, 1e-6), reason: 'charged the half price, once');
      // no cooldown follows (owner order 2026-12-12): never a "Next in" text on the button
      await t.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Next in'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('an ad closed early charges nothing; too little money for half the price keeps it disabled', (t) async {
      final (home, e, ads) = await pumpHome(t, service: FakeAdService(grantsReward: false), setup: halfSetup);
      final full = e.quote(2, BuyMode.one).cost;
      e.s.coins = full * 0.2;
      await openSheet(t, home, 2);
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('half-price'))).enabled, isFalse);
      e.s.coins = full * 0.9;
      await t.pump(const Duration(milliseconds: 200));
      await openSheet(t, home, 0);
      await openSheet(t, home, 2);
      await t.tap(find.byKey(const ValueKey('half-price')));
      await t.pump(const Duration(milliseconds: 100));
      expect(e.s.levels[2], 1);
      expect(e.s.coins, closeTo(full * 0.9, 1e-6));
      expect(ads.counters.halfPriceCount, 0, reason: 'not earned, not counted');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('hidden when ads are off, in the first-session grace, for a cheap upgrade and after the daily maximum', (t) async {
      for (final svc in [FakeAdService(off: true), FakeAdService(inGrace: true)]) {
        final (home, e, _) = await pumpHome(t, service: svc, setup: halfSetup);
        e.s.coins = 1e12;
        await openSheet(t, home, 2);
        expect(find.byKey(const ValueKey('half-price')), findsNothing);
        await t.pumpWidget(const SizedBox());
      }
      // a cheap upgrade (level 1 -> 2 of the bakery) is not worth an ad
      final (home, e, _) = await pumpHome(t);
      e.s.coins = 1e12;
      await openSheet(t, home, 0);
      e.s.levels[0] = 1;
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('half-price')), findsNothing);
      await t.pumpWidget(const SizedBox());
      // no daily maximum (owner order 2026-12-12): after 8 views in a row the offer is still there
      final svc = FakeAdService();
      for (var i = 0; i < 8; i++) {
        await svc.showRewarded(RewardedKind.halfPriceUpgrade);
      }
      final (home2, e2, _) = await pumpHome(t, service: svc, setup: halfSetup);
      e2.s.coins = 1e12;
      await openSheet(t, home2, 2);
      expect(find.byKey(const ValueKey('half-price')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      svc.dispose();
    });

    for (final locale in locales) {
      for (final (name, w, h) in sizes) {
        testWidgets('${locale.languageCode} $name: the window with its ad row fits (no overflow), buttons at least 48 dp', (t) async {
          final (home, e, _) = await pumpHome(t, locale: locale, w: w, h: h, setup: halfSetup);
          e.s.coins = e.quote(2, BuyMode.one).cost * 0.6;
          await openSheet(t, home, 2);
          expect(t.takeException(), isNull);
          expect(find.byKey(const ValueKey('half-price')), findsOneWidget);
          final sheet = t.getRect(find.byType(UpgradeSheet));
          expect(sheet.height, kSheetHeight);
          expect(sheet.left, greaterThanOrEqualTo(0));
          expect(sheet.right, lessThanOrEqualTo(w));
          for (final f in [find.byKey(const ValueKey('half-price')), find.byType(AdCoinsButton)]) {
            if (f.evaluate().isEmpty) continue;
            expect(t.getSize(f).height, greaterThanOrEqualTo(48));
          }
          // the strip replaces the row without growing the window
          await t.tap(find.text(lookupAppLocalizations(locale).upgradeButton).first);
          await t.pump();
          await t.pump(const Duration(milliseconds: 200));
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('free-coins ad button in the building window', () {
    testWidgets('visible directly in the window (not in a details panel), and it pays the free coins', (t) async {
      final (home, e, ads) = await pumpHome(t);
      e.s.coins = 3;
      await openSheet(t, home, 0);
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.adCoinsLabel), findsWidgets);
      final b = find.ancestor(of: find.text(l.adCoinsLabel).first, matching: find.byType(ChunkyButton)).first;
      expect(t.getSize(b).height, greaterThanOrEqualTo(48));
      expect(t.getRect(b).bottom, lessThanOrEqualTo(t.getRect(find.byType(UpgradeSheet)).bottom));
      final amount = e.adCoinsAmount;
      await t.tap(b);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(e.s.coins, closeTo(3 + amount, 1e-6));
      expect(ads.rewardedKinds, [RewardedKind.freeCoins]);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('hidden in the first-session grace and when ads are off; the window then is the compact one', (t) async {
      for (final svc in [FakeAdService(inGrace: true), FakeAdService(off: true)]) {
        final (home, _, _) = await pumpHome(t, service: svc);
        await openSheet(t, home, 0);
        expect(find.text(lookupAppLocalizations(const Locale('en')).adCoinsLabel), findsNothing);
        expect(t.getRect(find.byType(UpgradeSheet)).height, kSheetBaseHeight);
        await t.pumpWidget(const SizedBox());
      }
    });
  });

  group('low money in the building window', () {
    testWidgets('a tap on an unaffordable upgrade opens the strip in the window; the ad pays and the upgrade runs once', (t) async {
      final (home, e, ads) = await pumpHome(t, setup: (e) => e.s.levels[0] = 5);
      e.s.coins = 0;
      await openSheet(t, home, 0); // the bakery: its next level costs less than the one-minute cap of the ad
      final cost = e.quote(0, BuyMode.one).cost;
      final upgraded = <BuildingUpgraded>[];
      final sub = e.events.listen((ev) {
        if (ev is BuildingUpgraded) upgraded.add(ev);
      });
      final l = lookupAppLocalizations(const Locale('en'));
      await t.tap(find.text(l.upgradeButton).first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      expect(find.text(l.lowMoneyNeed(fmtNum(cost))), findsOneWidget);
      expect(t.getRect(find.byType(UpgradeSheet)).height, kSheetHeight, reason: 'the strip takes the ad row, the window does not grow');
      expect(find.byKey(const ValueKey('half-price')), findsNothing, reason: 'the strip replaces the buttons while it is up');
      expect(t.getSize(find.byKey(const ValueKey('low-money-strip'))).height, lessThanOrEqualTo(96));
      final amount = e.lowMoneyAmount(cost); 
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(ads.rewardedKinds, [RewardedKind.lowMoney]);
      expect(upgraded, hasLength(1));
      expect(e.s.levels[0], 6);
      expect(e.s.coins, closeTo(amount - cost, 1e-6));
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      // the window shows its buttons again (the gap only holds the NEXT strip back)
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      unawaited(sub.cancel());
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('automation chips use the same strip; no old toast; error cue only', (t) async {
      final (home, e, _) = await pumpHome(t, setup: grown);
      e.s.coins = 0;
      await openSheet(t, home, 0);
      final l = lookupAppLocalizations(const Locale('en'));
      await t.tap(find.text(l.upgradeButton).first); // warm up the sheet
      await t.pump();
      home.lowMoney.dismiss();
      await t.pump();
      final cost = e.eco.upgradeCost(e.stageCfg, 0, e.s.levels[0]);
      expect(e.buy(0, BuyMode.one), isFalse);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text(l.lowMoneyNeed(fmtNum(cost))), findsOneWidget);
      expect(home.lowMoney.offer!.cost, cost);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('ad status loading (not loaded yet): the strip shows with a disabled button; unavailable: no strip', (t) async {
      final svc = FakeAdService()..available = false;
      final (home, e, _) = await pumpHome(t, service: svc, setup: grown);
      e.s.coins = 0;
      await openSheet(t, home, 1);
      e.buy(1, BuyMode.one);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget);
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('low-money-watch'))).enabled, isFalse);
      svc.available = true;
      svc.refresh();
      await t.pump();
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('low-money-watch'))).enabled, isTrue);
      svc.off = true;
      svc.refresh();
      await t.pump();
      expect(find.byKey(const ValueKey('low-money-strip')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('forced pre-screen and the ad wiring of the home screen', () {
    FakeAdService forced() => FakeAdService(
          forcedAds: true,
          schedulerTiming: const AdSchedulerTiming(interval: Duration(seconds: 5), fullScreenGap: Duration.zero, tapGap: Duration(seconds: 1)),
        );

    testWidgets('home sets the hooks and clears them on dispose; the pre-screen has Watch ad + No thanks and cannot be tapped away', (t) async {
      final svc = forced();
      final (home, e, _) = await pumpHome(t, service: svc);
      expect(svc.forcedHooks, isNotNull);
      final prompt = svc.forcedHooks!.prompt();
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.byType(AdPromptDialog), findsOneWidget);
      expect(find.text(l.promptBody), findsOneWidget);
      expect(find.text(l.promptWatch), findsOneWidget);
      expect(find.text(l.promptNo), findsOneWidget);
      final watch = t.getSize(find.ancestor(of: find.text(l.promptWatch), matching: find.byType(ChunkyButton)));
      final no = t.getSize(find.ancestor(of: find.text(l.promptNo), matching: find.byType(ChunkyButton)));
      expect(no, watch, reason: 'equally visible');
      await t.tapAt(const Offset(4, 4)); // outside the dialog
      await t.pump(const Duration(seconds: 30)); // no timer closes it either
      expect(find.byType(AdPromptDialog), findsOneWidget);
      var answered = false;
      unawaited(prompt.then((v) => answered = v));
      await t.tap(find.text(l.promptNo));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(AdPromptDialog), findsNothing);
      expect(answered, isFalse);
      expect(e.s.boostLeft, 0);
      // the reward hook starts the boost
      svc.forcedHooks!.onRewarded();
      expect(e.s.boostLeft, greaterThan(0));
      await t.pumpWidget(const SizedBox());
      expect(svc.forcedHooks, isNull);
    });

    testWidgets('an interstitial starts only at a dialog-close moment, never while a finger is down; '
        'the rewarded interstitial asks first and pays the boost once', (t) async {
      final svc = forced();
      final (home, e, _) = await pumpHome(t, service: svc, setup: grown);
      e.s.coins = 1e12;
      await pumpSeconds(t, 6); // the first forced ad is due, no moment yet: it waits
      expect(svc.interstitialsShown, 0);
      // a finger on the screen: even a fresh moment starts nothing
      final g = await t.startGesture(const Offset(180, 400));
      await openSheet(t, home, 1);
      home.sheetLane.value = null; // a dialog-close moment
      await pumpSeconds(t, 2);
      expect(svc.interstitialsShown, 0);
      await g.up();
      await pumpSeconds(t, 2); // the tap gap passes
      expect(svc.interstitialsShown, 1);
      // next slot: the rewarded interstitial, with its pre-screen
      await pumpSeconds(t, 6);
      await openSheet(t, home, 1);
      home.sheetLane.value = null;
      await pumpSeconds(t, 2);
      expect(find.byType(AdPromptDialog), findsOneWidget);
      expect(svc.rewardedInterstitialsShown, 0, reason: 'nothing runs behind the pre-screen');
      final l = lookupAppLocalizations(const Locale('en'));
      await t.tap(find.text(l.promptWatch));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 400));
      expect(svc.rewardedInterstitialsShown, 1);
      expect(e.s.boostLeft, closeTo(e.cfg.boostSeconds, 5));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a dialog or the building window open blocks it; closing them lets the next moment start it', (t) async {
      final svc = forced();
      final (home, e, _) = await pumpHome(t, service: svc, setup: grown);
      e.s.coins = 1e12;
      await openSheet(t, home, 1);
      await pumpSeconds(t, 6);
      e.buy(1, BuyMode.one);
      await pumpSeconds(t, 3);
      expect(svc.interstitialsShown, 0, reason: 'the building window is open');
      home.sheetLane.value = null;
      await pumpSeconds(t, 2);
      expect(svc.interstitialsShown, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('an upgrade tap is an action, never a moment: no forced ad lands on it (audit 2026-12-12)', (t) async {
      final svc = forced();
      final (home, e, _) = await pumpHome(t, service: svc, setup: grown);
      e.s.coins = 1e12;
      await pumpSeconds(t, 6);
      expect(svc.scheduler.due, isTrue);
      e.buy(1, BuyMode.one);
      await pumpSeconds(t, 6);
      expect(svc.interstitialsShown, 0, reason: 'bought with no dialog involved: no moment');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a quest claim is an action tap, not a moment: the ad waits for the next dialog-close point', (t) async {
      final svc = forced();
      final (home, e, _) = await pumpHome(t, service: svc, setup: grown);
      await pumpSeconds(t, 6);
      expect(svc.scheduler.due, isTrue);
      expect(svc.interstitialsShown, 0, reason: 'due, but no natural moment yet');
      satisfy(e, e.questView(1)!);
      e.claimQuest(1);
      await pumpSeconds(t, 3);
      expect(svc.interstitialsShown, 0, reason: 'never right on the claim tap');
      await openSheet(t, home, 1);
      await pumpSeconds(t, 1);
      home.sheetLane.value = null; // the player closes the sheet: the dialog-close point
      await pumpSeconds(t, 1);
      for (var i = 0; i < 3 && find.byType(Dialog).evaluate().isNotEmpty; i++) {
        Navigator.of(t.element(find.byType(Dialog).first)).pop(); // and whatever card is still up
        await pumpSeconds(t, 1);
      }
      await pumpSeconds(t, 5);
      expect(svc.interstitialsShown + svc.rewardedInterstitialsShown + svc.scheduler.breaksShown, greaterThan(0), reason: 'a dialog just closed: the scheduled ad or the deferred bonus break starts');
      await t.pumpWidget(const SizedBox());
    });
  });

  group('city surfaces carry the strip', () {
    testWidgets('build menu: a tap on the grey build button opens the strip in the sheet; the ad builds it once and the sheet closes', (t) async {
      final (home, e, ads) = await pumpHome(t, setup: (e) {
        e.s.levels[0] = 40;
        e.s.levels[1] = 30;
      });
      e.s.coins = 0;
      e.tick(0.1);
      final parcel = e.parcels.firstWhere((p) => p.state == ParcelState.empty && p.districtOwned).index;
      final started = <BuildStarted>[];
      final sub = e.events.listen((ev) {
        if (ev is BuildStarted) started.add(ev);
      });
      unawaited(home.openBuildMenu(parcel));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('build-confirm')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('build-confirm')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget, reason: 'inside the sheet, not behind it');
      expect(started, isEmpty);
      await t.tap(find.byKey(const ValueKey('low-money-watch')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(ads.rewardedKinds, [RewardedKind.lowMoney]);
      expect(started, hasLength(1));
      expect(e.parcels[parcel].state, isNot(ParcelState.empty));
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('build-confirm')), findsNothing, reason: 'the menu closed after the build');
      unawaited(sub.cancel());
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('land dialog: a refused purchase shows the strip there (one strip only)', (t) async {
      final (home, e, _) = await pumpHome(t, setup: (e) {
        e.s.levels[0] = 40;
        e.s.levels[1] = 30;
      });
      unlockEverything(e);
      e.s.coins = 0;
      e.tick(0.1);
      unawaited(home.openLand());
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final id = e.districts.firstWhere((d) => d.unlocked && !d.owned).id;
      expect(e.buyDistrict(id), isFalse);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(home.lowMoney.offer, isNotNull);
      expect(find.byKey(const ValueKey('low-money-strip')), findsOneWidget, reason: 'in the land dialog, once');
      expect(t.getSize(find.byKey(const ValueKey('low-money-strip'))).height, lessThanOrEqualTo(96));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('AdCoinsHost exposes the strip while the home screen lives and forgets it afterwards', (t) async {
    final (home, _, _) = await pumpHome(t);
    expect(AdCoinsHost.lowMoney, same(home.lowMoney));
    await t.pumpWidget(const SizedBox());
    expect(AdCoinsHost.lowMoney, isNull);
  });
}
