import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();

  group('Gem Economy - Sources & Tuning', () {
    test('Daily gift schedule follows calibrated 1..3 schedule [1, 1, 1, 2, 2, 2, 3]', () {
      final gems = [for (final s in kDailyGiftSchedule) s.gems];
      expect(gems, [1, 1, 1, 2, 2, 2, 3]);
    });

    test('Lucky wheel gem slots are rare and small (1 and 2 gems), total weight 100', () {
      final small = kWheelSlots.firstWhere((s) => s.id == 'gems_small');
      final medium = kWheelSlots.firstWhere((s) => s.id == 'gems_medium');
      expect(small.gems, 1);
      expect(small.weight, 12);
      expect(medium.gems, 2);
      expect(medium.weight, 5);
      final totalWeight = kWheelSlots.fold<int>(0, (sum, s) => sum + s.weight);
      expect(totalWeight, 100);
    });

    test('Ad gems reward 2 gems each, with no daily cap (owner order 2026-12-12)', () {
      final e = makeEngine(cfg);
      final now = DateTime(2026, 10, 31, 12, 0);
      expect(e.s.gems, 0);
      for (var i = 1; i <= 25; i++) {
        expect(e.claimShopAdGems(now), isTrue);
        expect(e.s.gems, i * 2);
      }
    });
  });

  group('Gem Economy - Sinks & Limits', () {
    test('Coin exchange enforces 3 tiers (40, 100, 250 gems) and atomic deductions', () {
      final e = makeEngine(cfg);
      expect(cfg.gemExchangeTier1Cost, 40);
      expect(cfg.gemExchangeTier1Minutes, 3.0);
      expect(cfg.gemExchangeTier2Cost, 100);
      expect(cfg.gemExchangeTier2Minutes, 9.0);
      expect(cfg.gemExchangeTier3Cost, 250);
      expect(cfg.gemExchangeTier3Minutes, 24.0);

      // Insufficient gems: returns false, zero gems deducted, zero coins added
      e.s.gems = 39;
      final coinsBefore = e.s.coins;
      expect(e.canBuyShopCoinsWithGems(1), isFalse);
      expect(e.buyShopCoinsWithGems(1), isFalse);
      expect(e.s.gems, 39);
      expect(e.s.coins, coinsBefore);

      // Affordable Tier 1: deducts 40 gems, grants coins, updates exchange count and timestamp
      e.s.gems = 45;
      expect(e.canBuyShopCoinsWithGems(1), isTrue);
      expect(e.buyShopCoinsWithGems(1), isTrue);
      expect(e.s.gems, 5);
      expect(e.s.coins, greaterThan(coinsBefore));
      expect(e.s.gemExchangesToday, 1);
      expect(e.isGemExchangeOnCooldown, isTrue);
      expect(e.gemExchangeCooldownLeft, closeTo(600.0, 1.0));
    });

    test('Coin exchange enforces 10-minute (600s) cooldown between transactions', () {
      final e = makeEngine(cfg);
      e.s.gems = 500;
      expect(e.buyShopCoinsWithGems(1), isTrue);
      expect(e.s.gemExchangesToday, 1);

      // Immediately attempting another transaction fails due to cooldown
      expect(e.isGemExchangeOnCooldown, isTrue);
      expect(e.canBuyShopCoinsWithGems(1), isFalse);
      expect(e.buyShopCoinsWithGems(1), isFalse);

      // Tick 300s: still on cooldown
      tickFor(e, 300);
      expect(e.gemExchangeCooldownLeft, closeTo(300.0, 1.0));
      expect(e.canBuyShopCoinsWithGems(1), isFalse);

      // Tick another 301s: cooldown expires
      tickFor(e, 301);
      expect(e.isGemExchangeOnCooldown, isFalse);
      expect(e.canBuyShopCoinsWithGems(2), isTrue);
      expect(e.buyShopCoinsWithGems(2), isTrue);
      expect(e.s.gemExchangesToday, 2);
    });

    test('Coin exchange enforces daily limit of max 2 exchanges across all tiers', () {
      final e = makeEngine(cfg);
      e.s.gems = 1000;
      final now = DateTime(2026, 10, 31, 10, 0);

      // Exchange 1
      expect(e.buyShopCoinsWithGems(1, now), isTrue);
      tickFor(e, 601);

      // Exchange 2
      expect(e.buyShopCoinsWithGems(2, now), isTrue);
      tickFor(e, 601);

      // Exchange 3 fails because daily limit of 2 is reached
      expect(e.isGemExchangeOnCooldown, isFalse);
      expect(e.canBuyShopCoinsWithGems(1, now), isFalse);
      expect(e.buyShopCoinsWithGems(1, now), isFalse);
      expect(e.s.gemExchangesToday, 2);

      // Resets on next calendar day
      final tomorrow = DateTime(2026, 11, 1, 10, 0);
      expect(e.canBuyShopCoinsWithGems(1, tomorrow), isTrue);
      expect(e.buyShopCoinsWithGems(1, tomorrow), isTrue);
      expect(e.s.gemExchangesToday, 1);
    });

    test('Offline 4x costs 40 gems atomically and awards 3x extra', () {
      final e = makeEngine(cfg);
      expect(cfg.offline4xGemsCost, 40);

      e.s.gems = 39;
      final coinsBefore = e.s.coins;
      expect(e.claimOfflineGems4x(1000), isFalse);
      expect(e.s.gems, 39);
      expect(e.s.coins, coinsBefore);

      e.s.gems = 50;
      expect(e.claimOfflineGems4x(1000), isTrue);
      expect(e.s.gems, 10);
      expect(e.s.coins, coinsBefore + 3000); // 1000 * 3
    });
  });

  group('Gem Economy - Save Migration', () {
    test('Save migration preserves tester gems and initializes defaults cleanly', () {
      final saveJson = <String, dynamic>{
        'v': kSaveVersion,
        'stage': 0,
        'gems': 777,
        'coins': 12345.0,
      };

      final loadedState = GameState.fromJson(cfg, saveJson);
      expect(loadedState.gems, 777);
      expect(loadedState.gemExchangesToday, 0);
      expect(loadedState.lastGemExchangeTime, -1e9);

      // Serialize and re-deserialize
      loadedState.gemExchangesToday = 2;
      loadedState.lastGemExchangeTime = 1200.0;
      final exported = loadedState.toJson();
      final roundTrip = GameState.fromJson(cfg, exported);
      expect(roundTrip.gems, 777);
      expect(roundTrip.gemExchangesToday, 2);
      expect(roundTrip.lastGemExchangeTime, 1200.0);
    });
  });
}
