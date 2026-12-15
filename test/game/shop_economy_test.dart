import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

void main() {
  late EconomyConfig cfg;

  setUp(() {
    cfg = EconomyConfig.loadFile('assets/config/economy.json');
  });

  group('Gems & Shop Economy', () {
    test('gems balance, add, spend and state persistence', () {
      final s = GameState(cfg);
      expect(s.gems, 0);

      s.gems += 50;
      expect(s.gems, 50);

      // JSON serialization
      final json = s.toJson();
      expect(json['gems'], 50);
      expect(json['sld'], 0);
      expect(json.containsKey('wst'), isFalse, reason: 'no daily wheel counter any more');
      expect(json.containsKey('agt'), isFalse, reason: 'no daily ad-gems counter any more');

      final loaded = GameState.fromJson(cfg, json);
      expect(loaded.gems, 50);
    });

    test('daily shop limits (gem exchanges only) reset on a new day', () {
      final s = GameState(cfg);
      s.shopLimitsDate = 20261030;
      s.gemExchangesToday = 2;

      // Same day does not reset
      s.checkShopDailyReset(20261030);
      expect(s.gemExchangesToday, 2);

      // New day resets
      s.checkShopDailyReset(20261031);
      expect(s.shopLimitsDate, 20261031);
      expect(s.gemExchangesToday, 0);
    });

    test('daily gift gives escalating 7-day rewards (coins and gems; the manager-card bonus is gone with the cards)', () {
      final engine = GameEngine(cfg, GameState(cfg));
      final day1 = DateTime(2026, 10, 1);
      final day2 = DateTime(2026, 10, 2);
      final day3 = DateTime(2026, 10, 3);
      final day4 = DateTime(2026, 10, 4);
      final day5 = DateTime(2026, 10, 5);
      final day6 = DateTime(2026, 10, 6);
      final day7 = DateTime(2026, 10, 7);

      expect(engine.dailyAvailable(day1), isTrue);
      expect(engine.dailyDayToClaim(day1), 0);

      // Day 1
      final r1 = engine.claimDailyGift(day1);
      expect(r1.day, 1);
      expect(r1.gems, 1);
      expect(engine.s.gems, 1);
      expect(engine.dailyAvailable(day1), isFalse);

      // Day 2
      expect(engine.dailyAvailable(day2), isTrue);
      expect(engine.dailyDayToClaim(day2), 1);
      final r2 = engine.claimDailyGift(day2);
      expect(r2.day, 2);
      expect(r2.gems, 1);
      expect(engine.s.gems, 2);

      // Day 3
      final r3 = engine.claimDailyGift(day3);
      expect(r3.day, 3);
      expect(r3.gems, 1);

      final r4 = engine.claimDailyGift(day4);
      expect(r4.day, 4);
      expect(r4.gems, 2);

      // Day 5
      final r5 = engine.claimDailyGift(day5);
      expect(r5.day, 5);
      expect(r5.gems, 2);

      // Day 6
      final r6 = engine.claimDailyGift(day6);
      expect(r6.day, 6);
      expect(r6.gems, 2);

      // Day 7 (grand prize: 3 gems)
      final r7 = engine.claimDailyGift(day7);
      expect(r7.day, 7);
      expect(r7.gems, 3);
    });

    test('lucky wheel (an optional ad) has no daily cap: 10 spins in a row all grant prizes', () {
      final engine = GameEngine(cfg, GameState(cfg));
      final today = DateTime(2026, 10, 31);
      for (var i = 0; i < 10; i++) {
        expect(engine.wheelSpinAvailable(today), isTrue);
        expect(engine.spinLuckyWheel(today, rng: math.Random(42 + i)), isNotNull, reason: 'spin $i');
      }
    });

    test('ad offers have no daily limit and no cooldown (gems and coins, 10 views in a row)', () {
      final engine = GameEngine(cfg, GameState(cfg));
      final today = DateTime(2026, 10, 31);
      for (var i = 0; i < 10; i++) {
        expect(engine.claimShopAdGems(today), isTrue);
      }
      expect(engine.s.gems, 20); // 10 * 2
      for (var i = 0; i < 10; i++) {
        expect(engine.claimAdCoins(), greaterThan(0));
      }
    });

    test('gem purchases deduct gems and grant rewards', () {
      final engine = GameEngine(cfg, GameState(cfg));
      engine.s.gems = 40;

      // Coins Tier 1 (40 gems -> 8m income)
      final coinsBeforeT1 = engine.s.coins;
      expect(engine.buyShopCoinsWithGems(1), isTrue);
      expect(engine.s.gems, 0);
      expect(engine.s.coins, greaterThan(coinsBeforeT1));

      // Cannot afford further purchases
      expect(engine.buyShopCoinsWithGems(1), isFalse);
      expect(engine.buyShopCoinsWithGems(2), isFalse);
    });

    test('the wheel has no manager-card slots any more: coin slots took their weight, the total stays 100', () {
      expect(kWheelSlots.any((x) => x.id.startsWith('cards')), isFalse);
      expect(kWheelSlots.fold<int>(0, (a, x) => a + x.weight), 100);
    });

    test('every manager is available at once; the council raises what a manager gives', () {
      final engine = GameEngine(cfg, GameState(cfg));
      final base = engine.managerBoostFor('baker');
      expect(base, greaterThan(0));
      engine.s.council.granted['eco_income_1'] = 1;
      expect(engine.managerBoostFor('baker'), base, reason: 'income nodes do not touch managers');
      engine.s.council.granted['svc_districts'] = 2;
      engine.s.council.granted['svc_managers'] = 3;
      expect(engine.managerBoostFor('baker'), closeTo(base * (1 + 3 * 8 / 100), 1e-9));
    });
  });
}
