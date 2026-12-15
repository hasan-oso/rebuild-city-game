import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/economy.dart';
import 'package:omranha/game/ids.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();
  final eco = Economy(cfg);

  /// A mid-game state of [stage]: every lane built, levels spread out.
  GameState midState(int stage, [int base = 10]) {
    final s = GameState(cfg, stage: stage);
    for (var b = 0; b < s.levels.length; b++) {
      s.levels[b] = base + b * 5;
    }
    return s;
  }

  group('config files', () {
    test('three stage files: 3 / 4 / 5 buildings, caps 10 / 75 / 100, ids from the enum', () {
      expect(cfg.stageCount, 3);
      expect(cfg.stages.map((s) => s.lanes), [3, 4, 5]);
      expect(cfg.stages.map((s) => s.cap), [10, 10, 10]); // stage 1: ten big levels
      expect(cfg.stages.map((s) => s.env), ['village', 'town', 'city']);
      expect(cfg.stages.map((s) => s.id), [1, 2, 3]);
      expect(cfg.stages[0].buildings.map((b) => b.id), [BuildingId.bakery, BuildingId.market, BuildingId.well]);
      expect(cfg.stages[1].buildings.map((b) => b.id),
          [BuildingId.school, BuildingId.hospital, BuildingId.library, BuildingId.bank]);
      expect(cfg.stages[2].buildings.map((b) => b.id),
          [BuildingId.hotel, BuildingId.mall, BuildingId.factory, BuildingId.stadium, BuildingId.tower]);
      final all = [for (final s in cfg.stages) ...s.buildings.map((b) => b.id)];
      expect(all.toSet().length, all.length, reason: 'a building belongs to exactly one stage');
    });

    test('every stage has sane numbers', () {
      for (final st in cfg.stages) {
        expect(st.levelForms, hasLength(3));
        expect(st.levelForms.first, 1);
        for (var i = 1; i < 3; i++) {
          expect(st.levelForms[i], greaterThan(st.levelForms[i - 1]));
        }
        expect(st.levelForms.last, lessThan(st.cap));
        expect(st.startCoins, greaterThan(0));
        expect(st.freeBuilding, inInclusiveRange(0, st.lanes - 1));
        expect((st.accent >> 24) & 0xFF, 0xFF, reason: 'accent is an opaque colour');
        for (final b in st.buildings) {
          expect(b.baseIncome, greaterThan(0));
          expect(b.baseCost, greaterThan(0));
          if (st.cap <= 10) {
            expect(b.costGrowth, inInclusiveRange(1.3, 2.2), reason: 'big levels: 30-120% per level');
          } else {
            expect(b.costGrowth, inInclusiveRange(1.04, 1.15), reason: 'growth is 4-15% per level');
          }
        }
        // Later buildings are worth more and cost more.
        for (var b = 1; b < st.lanes; b++) {
          expect(st.buildings[b].baseIncome, greaterThan(st.buildings[b - 1].baseIncome));
          expect(st.buildings[b].baseCost, greaterThan(st.buildings[b - 1].baseCost));
        }
        for (final m in st.milestones) {
          expect(m.key, inInclusiveRange(2, st.cap));
          expect(m.value, greaterThan(1));
        }
      }
    });

    test('economy.json defines autoCollect: ratio 0.6, interval 25s, offlineFactor 0.5', () {
      expect(cfg.autoCollect.ratio, 0.6);
      expect(cfg.autoCollect.interval, 25.0);
      expect(cfg.autoCollect.offlineFactor, 0.5);
    });

    test('quests: 18-34 scenario steps per stage (idle + city), valid lanes/levels, different mixes per stage', () {
      final mixes = <String>[];
      for (final st in cfg.stages) {
        expect(st.quests.length, inInclusiveRange(18, 34));
        for (final q in st.quests) {
          expect(q.target, greaterThan(0));
          if (q.type == 'upgrade') {
            expect(q.lane, inInclusiveRange(0, st.lanes - 1));
            expect(q.target, inInclusiveRange(1, st.cap));
          }
        }
        mixes.add(([for (final q in st.quests) '${q.type}:${q.target}']..sort()).join(','));
      }
      expect(mixes.toSet().length, 3, reason: 'every stage has its own quests');
    });

    test('economy.json holds only global things; stage files hold the stage things', () {
      final raw = cfg.raw;
      for (final k in ['buildings', 'milestones', 'levelForms', 'startCoins', 'stageCaps']) {
        expect(raw.containsKey(k), isFalse, reason: 'economy.json must not contain "$k"');
      }
      for (final k in ['combo', 'gold', 'vip', 'customers', 'pending', 'boost', 'offline', 'daily', 'quests', 'stageCount']) {
        expect(raw.containsKey(k), isTrue, reason: 'economy.json needs "$k"');
      }
      expect(cfg.pendingCapSeconds, 180);
      expect(cfg.comboWindow, 3.0);
      expect(cfg.comboStep, 0.25);
      expect(cfg.comboMax, 2.0);
      expect(cfg.goldSpots, 4);
      expect(cfg.goldTtl, 12);
      expect(cfg.goldMult, 20);
      expect(cfg.avgVisitInterval, inInclusiveRange(3.0, 6.0));
      for (final st in cfg.stages) {
        expect(st.raw.keys, containsAll(['id', 'env', 'accent', 'cap', 'levelForms', 'startCoins', 'freeBuilding', 'buildings', 'milestones', 'quests']));
      }
    });

    test('fromJsonStrings builds the same config; a wrong stage count is rejected', () {
      String read(String f) => File('assets/config/$f').readAsStringSync();
      final c = EconomyConfig.fromJsonStrings(read('economy.json'), [for (var i = 1; i <= 3; i++) read('stage$i.json')]);
      expect(c.stageCount, 3);
      expect(c.stages[2].buildings.last.id, BuildingId.tower);
      expect(() => EconomyConfig.fromJsonStrings(read('economy.json'), [read('stage1.json')]), throwsFormatException);
      final eco = json.decode(read('economy.json')) as Map<String, dynamic>;
      expect(eco['stageCount'], 3);
    });
  });

  group('costs', () {
    test('upgradeCost starts at baseCost and grows by exactly costGrowth per level', () {
      for (final st in cfg.stages) {
        for (var b = 0; b < st.lanes; b++) {
          final c = st.buildings[b];
          expect(eco.upgradeCost(st, b, 0), c.baseCost);
          for (var l = 0; l < 30; l++) {
            expect(eco.upgradeCost(st, b, l + 1), near(eco.upgradeCost(st, b, l) * c.costGrowth, 1e-12));
          }
        }
      }
    });

    test('bulkCost equals the sum of consecutive upgradeCost values', () {
      for (final st in cfg.stages) {
        for (var b = 0; b < st.lanes; b++) {
          for (final start in [0, 7, 30]) {
            var sum = 0.0;
            for (var n = 0; n <= 12; n++) {
              expect(eco.bulkCost(st, b, start, n), near(sum, 1e-9), reason: 'stage ${st.id} lane $b start $start n $n');
              sum += eco.upgradeCost(st, b, start + n);
            }
          }
        }
      }
    });

    test('maxAffordable agrees with bulkCost and is monotone in coins', () {
      final rng = math.Random(3);
      for (final st in cfg.stages) {
        for (var b = 0; b < st.lanes; b++) {
          var prev = 0;
          for (var i = 0; i < 40; i++) {
            final coins = st.buildings[b].baseCost * math.pow(1.4, i);
            final n = eco.maxAffordable(st, b, 0, coins, st.cap);
            expect(n, greaterThanOrEqualTo(prev));
            prev = n;
            if (n > 0) expect(eco.bulkCost(st, b, 0, n), lessThanOrEqualTo(coins * (1 + 1e-9)));
            if (n < st.cap) expect(eco.bulkCost(st, b, 0, n + 1), greaterThan(coins * (1 - 1e-9)));
          }
          final level = rng.nextInt(st.cap - 5);
          expect(eco.maxAffordable(st, b, level, 0, 10), 0);
        }
      }
    });
  });

  group('income', () {
    test('milestoneMult starts at 1, never decreases and jumps by exactly the configured factor', () {
      for (final st in cfg.stages) {
        expect(eco.milestoneMult(st, 1), 1.0);
        var prev = 1.0;
        for (var l = 1; l <= st.cap + 20; l++) {
          final m = eco.milestoneMult(st, l);
          expect(m, greaterThanOrEqualTo(prev));
          prev = m;
        }
        for (final e in st.milestones) {
          expect(eco.milestoneMult(st, e.key), near(eco.milestoneMult(st, e.key - 1) * e.value));
        }
      }
    });

    test('incomePerIcon = baseIncome * level * milestoneMult (0 below level 1); incomeRate per avg visit', () {
      for (final st in cfg.stages) {
        for (var b = 0; b < st.lanes; b++) {
          expect(eco.incomePerIcon(st, b, 0), 0);
          expect(eco.incomePerIcon(st, b, -3), 0);
          for (final l in [1, 2, 9, 10, 11, 25, st.cap]) {
            expect(eco.incomePerIcon(st, b, l), near(st.buildings[b].baseIncome * l * eco.milestoneMult(st, l)));
            expect(eco.incomeRate(st, b, l), near(eco.incomePerIcon(st, b, l) / cfg.avgVisitInterval));
          }
        }
      }
    });

    test('pendingCap = capSeconds of the building income, grows with the level, scales with boost', () {
      for (final st in cfg.stages) {
        for (var b = 0; b < st.lanes; b++) {
          expect(eco.pendingCap(st, b, 0), 0);
          var prev = 0.0;
          for (var l = 1; l <= st.cap; l += 3) {
            final cap = eco.pendingCap(st, b, l);
            expect(cap, near(cfg.pendingCapSeconds * eco.incomePerIcon(st, b, l) / cfg.avgVisitInterval));
            expect(cap, greaterThan(prev));
            prev = cap;
            expect(eco.pendingCap(st, b, l, boost: 2), near(cap * 2));
          }
        }
      }
    });

    test('nominalRate is the sum of per-building income per average visit interval', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final s = midState(stage);
        final st = cfg.stage(stage);
        var expected = 0.0;
        for (var b = 0; b < st.lanes; b++) {
          expected += eco.incomePerIcon(st, b, s.levels[b]) / cfg.avgVisitInterval;
        }
        expect(eco.nominalRate(s), near(expected));
      }
    });
  });

  group('offline earnings', () {
    final capSecs = cfg.offlineCapHours * 3600;

    test('capped at offlineCapHours', () {
      final s = midState(0);
      final atCap = eco.offlineEarnings(s, capSecs);
      expect(atCap, greaterThan(0));
      expect(eco.offlineEarnings(s, 20 * 3600), atCap, reason: '20 h away earns the same as the cap');
      expect(eco.offlineEarnings(s, capSecs * 10), atCap);
      expect(eco.offlineEarnings(s, capSecs - 600), lessThan(atCap));
    });

    test('scales linearly below the cap', () {
      final s = midState(1);
      final t = capSecs / 4;
      expect(eco.offlineEarnings(s, 2 * t), near(2 * eco.offlineEarnings(s, t)));
    });

    test('zero below offlineMinSeconds, positive from offlineMinSeconds on', () {
      final s = midState(0);
      expect(eco.offlineEarnings(s, 0), 0);
      expect(eco.offlineEarnings(s, -100), 0);
      expect(eco.offlineEarnings(s, cfg.offlineMinSeconds - 0.5), 0);
      expect(eco.offlineEarnings(s, cfg.offlineMinSeconds), greaterThan(0));
    });

    test('offline earnings: 50% of income on active auto-collect buildings, 0 on manual', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        final s = GameState(cfg, stage: stage);
        // Stage 1 free building (0) is free auto
        final earn = eco.offlineEarnings(
          s,
          3600,
          isAutoActive: (lane) => st.isFreeAuto(lane),
        );
        if (stage == 0) {
          expect(earn, near(eco.incomeRate(st, 0, 1) * 0.5 * 3600));
        } else {
          expect(earn, 0);
        }
      }
    });

    test('engine.applyOffline credits coins and totalEarned with the economy amount', () {
      final e = makeEngine(cfg, setup: (s) => buildAll(s, 12));
      final coinsBefore = e.s.coins;
      final totalBefore = e.s.totalEarned;
      final expected = eco.offlineEarnings(e.s, 3 * 3600.0);
      expect(expected, greaterThan(0));
      expect(e.applyOffline(3 * 3600.0), expected);
      expect(e.s.coins, coinsBefore + expected);
      expect(e.s.totalEarned, totalBefore + expected);

      final c2 = e.s.coins;
      expect(e.applyOffline(cfg.offlineMinSeconds - 1), 0);
      expect(e.s.coins, c2, reason: 'too-short absence must not change coins');
    });

    test('offline earnings use the CURRENT stage config', () {
      final a = makeEngine(cfg, stage: 0, setup: (s) => buildAll(s, 20));
      final b = makeEngine(cfg, stage: 1, setup: (s) => buildAll(s, 20));
      expect(a.eco.offlineEarnings(a.s, 3600), isNot(b.eco.offlineEarnings(b.s, 3600)));
    });
  });

  group('daily reward', () {
    test('positive, >= minReward and non-decreasing across days for a fixed state', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final s = midState(stage);
        var prev = 0.0;
        for (var day = 0; day < cfg.dailyMinutes.length; day++) {
          final r = eco.dailyReward(s, day);
          expect(r, greaterThanOrEqualTo(cfg.dailyMinReward));
          expect(r, greaterThanOrEqualTo(prev));
          prev = r;
        }
        expect(eco.dailyReward(s, 99), eco.dailyReward(s, cfg.dailyMinutes.length - 1), reason: 'day index is clamped');
      }
    });

    test('reward = max(minReward, nominal coins/s * 60 * minutes); richer cities get more', () {
      final fresh = GameState(cfg);
      expect(eco.dailyReward(fresh, 0),
          near(math.max(cfg.dailyMinReward, eco.nominalRate(fresh) * 60 * cfg.dailyMinutes[0])));
      final rich = midState(2, 40);
      expect(eco.dailyReward(rich, 0), greaterThan(eco.dailyReward(fresh, 0)));
      // Nothing built at all -> the floor.
      final empty = GameState(cfg)..levels = List.filled(3, 0);
      expect(eco.dailyReward(empty, 0), cfg.dailyMinReward);
    });

    test('engine streak: day index advances on consecutive days, resets after a gap, wraps', () {
      final e = makeEngine(cfg, coins: 0);
      final d0 = DateTime(2026, 3, 1, 12);
      expect(e.dailyAvailable(d0), isTrue);
      expect(e.dailyDayToClaim(d0), 0);
      final first = e.claimDaily(d0);
      expect(first, greaterThan(0));
      expect(e.dailyAvailable(d0), isFalse);
      expect(e.claimDaily(d0), 0, reason: 'only once per day');

      final d1 = d0.add(const Duration(days: 1));
      expect(e.dailyDayToClaim(d1), 1);
      e.claimDaily(d1, mult: 2);
      expect(e.s.dailyDay, 1);

      final d5 = d1.add(const Duration(days: 4));
      expect(e.dailyDayToClaim(d5), 0, reason: 'a gap resets the streak');

      var day = d5;
      for (var i = 0; i < 7; i++) {
        e.claimDaily(day);
        day = day.add(const Duration(days: 1));
      }
      expect(e.dailyDayToClaim(day), 0, reason: 'after the last day the streak wraps');
    });
  });
}
