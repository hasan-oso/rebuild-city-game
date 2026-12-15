// Free-coins rewarded ad (engine side): amount, no cooldown (owner order 2026-12-12), lifetime counter + achievement, save.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();

  /// A later session.
  void later(GameState s) => s.sessions = 2;

  test('economy.json: under a minute of income per view (no cooldown, so the size is what keeps it fair) and a minimum', () {
    expect(cfg.adCoinsMinutes, inInclusiveRange(0.2, 20));
    expect(cfg.adCoinsMinReward, greaterThan(0));
  });

  test('amount = max(minReward, minutes x nominal income per minute): it grows with the economy', () {
    final e = makeEngine(cfg, setup: later);
    e.s.levels[0] = 0;
    expect(e.adCoinsAmount, cfg.adCoinsMinReward, reason: 'no income at all still pays the minimum');
    e.s.levels[0] = 40;
    e.s.levels[1] = 30;
    final nominal = e.eco.nominalRate(e.s);
    expect(e.adCoinsAmount, closeTo(math.max(cfg.adCoinsMinReward, nominal * 60 * cfg.adCoinsMinutes), 1e-6));
    expect(e.adCoinsAmount, greaterThan(cfg.adCoinsMinReward));
  });

  test('claim: pays (counted as earned), event, and again at once: no cooldown', () {
    final e = makeEngine(cfg, setup: later);
    final events = record(e);
    final coins = e.s.coins;
    final earned = e.s.totalEarned;
    final amount = e.adCoinsAmount;
    expect(e.claimAdCoins(), amount);
    expect(e.s.coins, closeTo(coins + amount, 1e-9));
    expect(e.s.totalEarned, closeTo(earned + amount, 1e-9));
    expect(events.whereType<AdCoinsClaimed>().single.amount, amount);
    expect(e.s.life.adCoins, 1);
    expect(e.claimAdCoins(), greaterThan(0), reason: 'no cooldown: the next view pays at once');
    expect(e.s.life.adCoins, 2);
  });

  test('10 claims in a row pay 10 times', () {
    final e = makeEngine(cfg, setup: later);
    var paid = 0;
    for (var i = 0; i < 10; i++) {
      if (e.claimAdCoins() > 0) paid++;
    }
    expect(paid, 10);
  });

  test('ten free-coin ads finish the ads10 achievement', () {
    final e = makeEngine(cfg, setup: later);
    final events = record(e);
    for (var i = 0; i < 10; i++) {
      expect(e.claimAdCoins(), greaterThan(0));
    }
    expect(e.s.life.adCoins, 10);
    expect(events.whereType<AchievementReady>().map((a) => a.id), contains('ads10'));
    expect(e.achievements.firstWhere((a) => a.id == 'ads10').done, isTrue);
  });

  test('the counter survives a save and no cooldown key is written', () async {
    final e = makeEngine(cfg, setup: later);
    e.claimAdCoins();
    final store = MemorySaveStore();
    await GameSave(cfg, store).save(e.s);
    expect((json.decode(store.data!) as Map).containsKey('adcd'), isFalse);
    final back = await GameSave(cfg, store).load();
    expect(back.life.adCoins, 1);
  });
}
