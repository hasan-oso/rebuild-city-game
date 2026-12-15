
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/app_controller.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'unit_support.dart';

/// The engine side of the low-money strip and the half-price upgrade ad, plus the ad counters' own prefs keys.
void main() {
  final cfg = loadCfg();

  group('lowMoneyAmount', () {
    test('max(shortfall x overshoot, minMinutes of income), capped at capMinutes of income (economy.json)', () {
      final e = makeEngine(cfg);
      e.s.levels[0] = 40; // enough income that the minimum reward does not bite
      e.s.levels[1] = 30;
      final perSec = e.eco.nominalRate(e.s);
      expect(perSec, greaterThan(0));
      final floor = perSec * 60 * cfg.lowMoneyMinMinutes;
      final cap = perSec * 60 * cfg.lowMoneyCapMinutes;
      // a small gap: the 3 minute floor
      expect(e.lowMoneyAmount(1), near(floor));
      expect(e.lowMoneyAmount(0), near(floor));
      // a gap above the floor: the gap plus the 10 % margin
      final mid = (floor + cap) / 2;
      expect(e.lowMoneyAmount(mid / cfg.lowMoneyOvershoot), near(mid));
      // a huge gap: the 20 minute cap (the ad then cannot cover it alone)
      expect(e.lowMoneyAmount(cap * 10), near(cap));
      expect(e.lowMoneyAmount(cap * 10), lessThan(cap * 10));
    });

    test('follows the income of the stage (every stage, grown buildings)', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage);
        e.s.levels[0] = 25;
        final perSec = e.eco.nominalRate(e.s);
        expect(e.lowMoneyAmount(0), near(perSec * 60 * cfg.lowMoneyMinMinutes), reason: 'stage ${stage + 1}');
        expect(e.lowMoneyAmount(1e300), near(perSec * 60 * cfg.lowMoneyCapMinutes), reason: 'stage ${stage + 1}');
      }
    });
  });

  group('CannotAfford carries the cost and a retry', () {
    test('income building: cost of the level, retry buys it once the coins are there', () {
      final e = makeEngine(cfg);
      final events = record(e);
      final cost = e.eco.upgradeCost(e.stageCfg, 1, 0);
      e.s.coins = cost * 0.5;
      expect(e.buy(1, BuyMode.one), isFalse);
      final denied = events.whereType<CannotAfford>().single;
      expect(denied.cost, near(cost));
      e.s.coins = cost * 1.2;
      expect(denied.retry!(), isTrue);
      expect(e.s.levels[1], 1);
      expect(e.s.coins, near(cost * 0.2));
    });

    test('build and upgrade report their price when cannot afford', () {
      final e = makeEngine(cfg, coins: 0);
      final events = record(e);
      e.buy(1, BuyMode.one);
      final denials = events.whereType<CannotAfford>().toList();
      expect(denials, hasLength(1));
      expect(denials.first.cost, greaterThan(0));
      expect(denials.first.retry, isNotNull);
    });
  });

  group('payLowMoney', () {
    test('credits the coins and runs the refused purchase exactly once when they now suffice', () {
      final e = makeEngine(cfg);
      e.s.levels[0] = 150; // enough income that the cap (economy.json lowMoney.capMinutes) does not bite
      final cost = e.eco.upgradeCost(e.stageCfg, 1, 0);
      e.s.coins = cost * 0.1;
      var runs = 0;
      final amount = e.lowMoneyAmount(cost - e.s.coins);
      final ran = e.payLowMoney(amount, cost: cost, retry: () {
        runs++;
        return e.buy(1, BuyMode.one);
      });
      expect(amount, greaterThanOrEqualTo(cost * 0.9 * cfg.lowMoneyOvershoot - 1e-9));
      expect(ran, isTrue);
      expect(runs, 1);
      expect(e.s.levels[1], 1);
      expect(e.s.coins, near(cost * 0.1 + amount - cost));
    });

    test('coins that still do not suffice are credited but the purchase does not run', () {
      final e = makeEngine(cfg);
      final cost = e.eco.upgradeCost(e.stageCfg, 1, 0);
      e.s.coins = 0;
      var runs = 0;
      final ran = e.payLowMoney(cost * 0.25, cost: cost, retry: () {
        runs++;
        return true;
      });
      expect(ran, isFalse);
      expect(runs, 0);
      expect(e.s.coins, near(cost * 0.25));
    });
  });

  group('half-price upgrade', () {
    test('costMult 0.5 charges exactly half, once; the next level is a new full price', () {
      final e = makeEngine(cfg);
      e.s.levels[0] = 5;
      final full = e.quote(0, BuyMode.one);
      e.s.coins = full.cost; // enough for the full price, never for a second half price
      final events = record(e);
      final half = e.quote(0, BuyMode.one, costMult: e.halfPriceFactor);
      expect(e.halfPriceFactor, 0.5);
      expect(half.cost, near(full.cost * 0.5));
      expect(half.canAfford, isTrue);
      final coins = e.s.coins;
      expect(e.buy(0, BuyMode.one, costMult: e.halfPriceFactor), isTrue);
      expect(e.s.levels[0], 6);
      expect(e.s.coins, near(coins - full.cost * 0.5));
      expect(events.whereType<BuildingUpgraded>(), hasLength(1));
      // the next upgrade is priced from level 6 and is not half price any more
      final next = e.quote(0, BuyMode.one);
      expect(next.cost, greaterThan(full.cost));
      expect(e.buy(0, BuyMode.one), isFalse);
    });

    test('without the reward nothing is charged; half price still needs the half price in the wallet', () {
      final e = makeEngine(cfg);
      e.s.levels[0] = 5;
      final full = e.quote(0, BuyMode.one).cost;
      e.s.coins = full * 0.4;
      final events = record(e);
      expect(e.buy(0, BuyMode.one, costMult: 0.5), isFalse);
      expect(e.s.coins, near(full * 0.4));
      expect(e.s.levels[0], 5);
      expect(events.whereType<CannotAfford>().single.cost, near(full * 0.5));
    });

    test('halfPriceWorth: only upgrades costing at least 5 minutes of income', () {
      final e = makeEngine(cfg);
      e.s.levels[0] = 20;
      final perMin = e.eco.nominalRate(e.s) * 60;
      expect(e.halfPriceWorth(perMin * 5 - 1), isFalse);
      expect(e.halfPriceWorth(perMin * 5), isTrue);
      expect(e.halfPriceWorth(perMin * 50), isTrue);
    });
  });

  group('AdCountersStore (own SharedPreferences keys, the save format is untouched)', () {
    test('half-price counters survive a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final c = await AdCountersStore.load();
      expect(c.halfPriceDay, '');
      expect(c.halfPriceCount, 0);
      c.halfPriceDay = '2026-10-30';
      c.halfPriceCount = 3;
      c.halfPriceLastMs = 12345;
      c.onChanged!();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final again = await AdCountersStore.load();
      expect(again.halfPriceDay, '2026-10-30');
      expect(again.halfPriceCount, 3);
      expect(again.halfPriceLastMs, 12345);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {AdCountersStore.dayKey, AdCountersStore.countKey, AdCountersStore.lastKey, AdCountersStore.forcedSinceResetKey, AdCountersStore.forcedPlayKey, AdCountersStore.lastActiveEpochMsKey});
    });

    test('a service built with the loaded counters writes them back when a half-price ad is earned', () async {
      SharedPreferences.setMockInitialValues({});
      final counters = await AdCountersStore.load();
      final ads = FakeAdService(counters: counters);
      addTearDown(ads.dispose);
      expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isTrue);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final back = await AdCountersStore.load();
      // no cooldown or daily cap any more: nothing is counted, the stored keys stay the same
      expect(back.halfPriceCount, 0);
    });
  });
}
