import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/economy.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();

  /// Combo multiplier expected after [n] consecutive collects.
  double comboFor(int n) => n <= 1 ? 1.0 : math.min(cfg.comboMax, 1 + cfg.comboStep * (n - 1));

  group('stage start state', () {
    test('every stage starts from zero: start coins, only the free building, nothing else', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        final e = makeEngine(cfg, stage: stage);
        final events = record(e);
        expect(e.stage, stage);
        expect(e.lanes, st.lanes);
        expect(e.cap, st.cap);
        expect(e.stageCfg, same(st));
        expect(e.s.coins, st.startCoins);
        expect(e.s.totalEarned, 0);
        expect(e.s.levels.length, st.lanes);
        for (var b = 0; b < st.lanes; b++) {
          expect(e.s.levels[b], b == st.freeBuilding ? 1 : 0, reason: 'stage ${stage + 1} lane $b');
          expect(e.isBuilt(b), b == st.freeBuilding);
          expect(e.pending(b), 0);
          expect(e.s.autoUnlocked[b], e.isFreeAuto(b));
          expect(e.bld(b).id, st.buildings[b].id);
        }
        expect(e.builtCount, 1);
        expect(e.selected, st.freeBuilding);
        expect(e.customers, isEmpty);
        expect(e.goldSpot, isNull);
        expect(e.combo, 0);
        expect(e.stageReady, isFalse);
        expect(e.s.gameCompleted, isFalse);
        final stats = e.s.stats;
        expect([stats.collected, stats.vipServed, stats.goldCollected, stats.upgrades, stats.bestCombo],
            everyElement(0));
        expect(visibleSlots(e), [0, 1, 2], reason: 'three quests are out from the start');
        expect(events, isEmpty);
      }
    });

    test('nothing from later stages is reachable', () {
      final e = makeEngine(cfg, coins: 1e60);
      expect(e.lanes, 3);
      expect(e.s.levels.length, 3);
      expect(e.s.pending.length, 3);
      expect(e.s.autoUnlocked.length, 3);
      expect(e.stageBuildings, [0, 1, 2]);
      for (final lane in [3, 4, -1]) {
        expect(e.isUnlocked(lane), isFalse);
        expect(e.quote(lane, BuyMode.one).locked, isTrue);
        expect(e.buy(lane, BuyMode.max), isFalse);
        expect(e.collectBuilding(lane), 0);
      }
      expect(e.s.coins, 1e60);
      for (final q in e.stageQuests) {
        if (q.building >= 0) expect(q.building, lessThan(3));
      }
      tickFor(e, 120);
      expect(e.customers.every((c) => c.lane < 3), isTrue);
      final later = {for (final s in cfg.stages.skip(1)) ...s.buildings.map((b) => b.id.name)};
      final saved = json.encode(e.s.toJson());
      for (final name in later) {
        // Whole JSON strings only: the village project "schoolhouse" is not the town's "school".
        expect(saved.contains('"$name"'), isFalse, reason: name);
      }
    });

    test('startStage resets a played stage exactly like a new one (and keeps settings, daily, boost)', () {
      final e = makeEngine(cfg, coins: 1e9, setup: (s) {
        s.localeCode = 'ar';
        s.soundOn = false;
        s.lastDailyDate = 20260101;
        s.dailyDay = 3;
      });
      final events = record(e);
      e.buy(0, BuyMode.ten);
      e.buy(1, BuyMode.one);
      e.assignManager("baker", 0);
      e.startBoost();
      tickFor(e, 30);
      e.collectBuilding(0);
      e.goldSpot ?? e.spawnGold();
      e.startStage(1);
      final fresh = makeEngine(cfg, stage: 1);
      expect(e.stage, 1);
      expect(e.lanes, 4);
      expect(e.s.coins, cfg.stage(1).startCoins);
      expect(e.s.totalEarned, 0);
      expect(e.s.levels, fresh.s.levels);
      expect(e.s.pending, everyElement(0));
      expect(e.s.assignedManagers.any((m) => m != null), isFalse);
      expect(e.s.stats.collected, 0);
      expect(e.customers, isEmpty);
      expect(e.goldSpot, isNull);
      expect(e.combo, 0);
      expect(e.s.finalHandedOut, isFalse);
      expect(visibleSlots(e), [0, 1, 2]);
      expectSameQuests(e.stageQuests, fresh.stageQuests);
      expect(events.whereType<StageStarted>().single.stage, 1);
      expect(e.s.localeCode, 'ar');
      expect(e.s.soundOn, isFalse);
      expect(e.s.lastDailyDate, 20260101);
      expect(e.s.boostLeft, greaterThan(0), reason: 'the ad boost timer survives a stage change');
    });
  });

  group('buying', () {
    test('build and upgrade are instant and deduct exactly quote().cost (every stage, every lane)', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        for (var b = 0; b < st.lanes; b++) {
          final e = makeEngine(cfg, stage: stage, coins: e0Cost(cfg, stage, b) * 1.5);
          final events = record(e);
          final base = e.s.levels[b];
          final n = math.min(12, st.cap - base); // 10 big levels in stage 1: the lane ends at the cap
          for (var lvl = base; lvl < base + n; lvl++) {
            final q = e.quote(b, BuyMode.one);
            expect(q.canAfford, isTrue);
            expect(q.count, 1);
            expect(q.cost, near(e.eco.upgradeCost(st, b, lvl)));
            final before = e.s.coins;
            final upgradesBefore = e.s.stats.upgrades;
            expect(e.buy(b, BuyMode.one), isTrue);
            // No tick() was called: the change is immediate.
            expect(e.s.levels[b], lvl + 1);
            expect(e.s.coins, before - q.cost);
            expect(e.s.stats.upgrades, upgradesBefore + 1);
          }
          if (base == 0) {
            expect(events.first, isA<BuildingBuilt>());
            expect((events.first as BuildingBuilt).b, b);
          }
          expect(events.whereType<BuildingUpgraded>().length, base == 0 ? n - 1 : n);
          expect(events.whereType<BuildingUpgraded>().last.level, base + n);
        }
      }
    });

    test('BuildingUpgraded flags a new form exactly at the stage thresholds', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        final e = makeEngine(cfg, stage: stage, coins: 1e60);
        final events = record(e);
        for (var l = 1; l < st.cap; l++) {
          e.buy(st.freeBuilding, BuyMode.one);
        }
        final forms = [for (final u in events.whereType<BuildingUpgraded>()) if (u.newForm) u.level];
        expect(forms, st.levelForms.where((t) => t > 1).toList(), reason: 'stage ${stage + 1}');
        expect(e.formOf(st.freeBuilding), 3);
        expect(e.s.levels[st.freeBuilding], st.cap);
      }
    });

    test('x10 and max quotes charge bulkCost and buy exactly that many levels', () {
      const b = 0;
      final e = makeEngine(cfg, coins: 1e30, setup: (s) => s.levels[b] = 1);
      final st = e.stageCfg;
      final q10 = e.quote(b, BuyMode.ten);
      expect(q10.count, math.min(10, e.cap - 1));
      expect(q10.cost, e.eco.bulkCost(st, b, 1, q10.count));
      final before = e.s.coins;
      expect(e.buy(b, BuyMode.ten), isTrue);
      expect(e.s.levels[b], 1 + q10.count);
      expect(e.s.coins, before - q10.cost);

      // Max with limited coins: exactly the number of levels the coins pay for (a lane is only 10 levels long now).
      e.s.levels[b] = 2;
      final level = e.s.levels[b];
      const k = 7;
      e.s.coins = e.eco.bulkCost(st, b, level, k) * (1 + 1e-6);
      final qm = e.quote(b, BuyMode.max);
      expect(qm.count, k);
      expect(qm.cost, e.eco.bulkCost(st, b, level, k));
      final coinsBefore = e.s.coins;
      expect(e.buy(b, BuyMode.max), isTrue);
      expect(e.s.levels[b], level + k);
      expect(e.s.coins, coinsBefore - qm.cost);
      expect(e.s.coins, greaterThanOrEqualTo(0));
    });

    test('cannot buy without enough coins: nothing changes, CannotAfford emitted', () {
      final e = makeEngine(cfg);
      final st = e.stageCfg;
      e.s.coins = e.eco.upgradeCost(st, 1, 0) * 0.999;
      final events = record(e);
      final q = e.quote(1, BuyMode.one);
      expect(q.canAfford, isFalse);
      expect(q.cost, e.eco.upgradeCost(st, 1, 0));
      final coins = e.s.coins;
      expect(e.buy(1, BuyMode.one), isFalse);
      expect(e.s.levels[1], 0);
      expect(e.s.coins, coins);
      expect(events.whereType<CannotAfford>(), hasLength(1));
    });

    test('levels can never exceed the stage cap (every stage, every mode)', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage, coins: 1e60);
        expect(e.cap, cfg.stage(stage).cap);
        for (var b = 0; b < e.lanes; b++) {
          // x10 near the cap only buys the remaining levels.
          e.s.levels[b] = e.cap - 3;
          final q = e.quote(b, BuyMode.ten);
          expect(q.count, 3, reason: 'stage $stage lane $b');
          expect(q.cost, e.eco.bulkCost(e.stageCfg, b, e.cap - 3, 3));
          expect(e.buy(b, BuyMode.ten), isTrue);
          expect(e.s.levels[b], e.cap);
        }
        for (var b = 0; b < e.lanes; b++) {
          final coins = e.s.coins;
          for (final mode in BuyMode.values) {
            final q = e.quote(b, mode);
            expect(q.atCap, isTrue);
            expect(q.canAfford, isFalse);
            expect(e.buy(b, mode), isFalse);
          }
          expect(e.s.levels[b], e.cap);
          expect(e.s.coins, coins);
        }
        expect(e.allAtCap, isTrue);
      }
    });

    test('max from level 0 stops exactly at the cap', () {
      final e = makeEngine(cfg, coins: 1e60);
      expect(e.buy(1, BuyMode.max), isTrue);
      expect(e.s.levels[1], e.cap);
      expect(e.buy(1, BuyMode.one), isFalse);
    });

    test('buying never drives coins negative (rounding edge cases)', () {
      final rng = math.Random(7);
      for (var i = 0; i < 300; i++) {
        final stage = rng.nextInt(cfg.stageCount);
        final st = cfg.stage(stage);
        final b = rng.nextInt(st.lanes);
        final level = rng.nextInt(st.cap - 1);
        final coins = st.buildings[b].baseCost * math.pow(10, rng.nextDouble() * 6);
        final e = makeEngine(cfg, stage: stage, coins: coins, setup: (s) => s.levels[b] = level);
        for (final mode in BuyMode.values) {
          e.buy(b, mode);
          expect(e.s.coins, greaterThanOrEqualTo(0), reason: 'stage $stage b=$b level=$level coins=$coins mode=$mode');
        }
      }
    });
  });

  group('accrual: customers fill the building pile', () {
    test('every customer that passes the anchor adds exactly one visit income; piles only fill built buildings', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 0;
        s.levels[1] = 5;
      });
      final per = e.incomePerIcon(1);
      var seen = 0;
      for (var i = 0; i < 1000; i++) {
        e.tick(0.1);
        // The pile only ever grows by whole visits while nothing is collected.
        final visits = e.pending(1) / per;
        expect((visits - visits.roundToDouble()).abs(), lessThan(1e-9));
        expect(visits.round(), greaterThanOrEqualTo(seen));
        seen = visits.round();
      }
      final expected = 100 / cfg.avgVisitInterval;
      expect(seen, inInclusiveRange(expected * 0.75, expected * 1.15), reason: '~one visit per average visit interval');
      expect(e.pending(0), 0, reason: 'nothing is built on lane 0');
      expect(e.pending(2), 0);
    });

    test('customers walk lanes of built buildings only and never exceed maxPerLane', () {
      final e = makeEngine(cfg, setup: (s) => buildAll(s, 3));
      var maxSeen = 0;
      tickFor(e, 200, each: () {
        for (var b = 0; b < e.lanes; b++) {
          maxSeen = math.max(maxSeen, e.customers.where((c) => c.lane == b).length);
        }
      });
      expect(maxSeen, lessThanOrEqualTo(cfg.maxPerLane));
      expect(maxSeen, greaterThan(0));
      final e2 = makeEngine(cfg);
      tickFor(e2, 100);
      expect(e2.customers.every((c) => c.lane == e2.stageCfg.freeBuilding), isTrue);
    });

    test('the pile stops at the cap = capSeconds of the building income, then stays full (pulse flag)', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 0;
        s.levels[1] = 8;
      });
      final per = e.incomePerIcon(1);
      final cap = e.pendingCap(1);
      expect(cap, near(cfg.pendingCapSeconds * per / cfg.avgVisitInterval));
      expect(e.isFull(1), isFalse);
      var wasFull = false;
      tickFor(e, cfg.pendingCapSeconds * 2.5, each: () {
        expect(e.pending(1), lessThanOrEqualTo(cap + 1e-9), reason: 'never above the cap');
        wasFull = wasFull || e.isFull(1);
        if (wasFull) expect(e.isFull(1), isTrue, reason: 'stays full until collected');
      });
      expect(wasFull, isTrue);
      expect(e.pending(1), near(cap));
      expect(e.isFull(1), isTrue);
      // Still full after more customers walked by.
      tickFor(e, 60);
      expect(e.pending(1), near(cap));
      // One tap takes the whole pile and the bubble is no longer full.
      final got = e.collectBuilding(1);
      expect(got, near(cap));
      expect(e.pending(1), 0);
      expect(e.isFull(1), isFalse);
      // Unbuilt buildings are never "full".
      expect(e.isFull(0), isFalse);
    });

    test('the cap is recomputed from the current level: an upgrade raises it and un-fills the bubble', () {
      final e = makeEngine(cfg, coins: 1e12, setup: (s) => s.levels[0] = 8);
      final capBefore = e.pendingCap(0);
      e.s.pending[0] = capBefore;
      expect(e.isFull(0), isTrue);
      e.buy(0, BuyMode.one);
      expect(e.pendingCap(0), greaterThan(capBefore));
      expect(e.isFull(0), isFalse);
      expect(e.pendingCap(0), near(cfg.pendingCapSeconds * e.incomeRate(0)));
      // Last visit is clamped to the cap, not skipped.
      e.s.pending[0] = e.pendingCap(0) - e.incomePerIcon(0) * 0.25;
      tickFor(e, 20);
      expect(e.pending(0), near(e.pendingCap(0)));
    });

    test('a 60 s player loses nothing to the cap', () {
      final e = makeEngine(cfg, setup: (s) => s.levels[0] = 20);
      tickFor(e, 60, each: () => expect(e.isFull(0), isFalse));
      expect(e.pending(0), lessThan(e.pendingCap(0) * 0.5));
    });

    test('income boost multiplies each visit and the cap; it expires after boostSeconds', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 0;
        s.levels[1] = 10;
      });
      final plain = e.incomePerIcon(1);
      final plainCap = e.pendingCap(1);
      e.startBoost();
      expect(e.boostMult, cfg.boostMult);
      expect(e.incomePerIcon(1), near(plain * cfg.boostMult));
      expect(e.incomeRate(1), near(plain * cfg.boostMult / cfg.avgVisitInterval));
      expect(e.pendingCap(1), near(plainCap * cfg.boostMult));
      e.s.pending[1] = 0;
      tickFor(e, 40);
      final visits = e.pending(1) / (plain * cfg.boostMult);
      expect(visits, greaterThan(3));
      expect((visits - visits.roundToDouble()).abs(), lessThan(1e-9), reason: 'every visit is boosted');
      tickFor(e, cfg.boostSeconds);
      expect(e.s.boostLeft, 0);
      expect(e.boostMult, 1.0);
      expect(e.incomePerIcon(1), near(plain));
    });
  });

  group('collecting a building', () {
    test('one tap collects ALL pending, pays it, counts one collection and emits BubbleCollected', () {
      final e = makeEngine(cfg, setup: (s) => s.levels[0] = 6);
      final events = record(e);
      final per = e.incomePerIcon(0);
      e.s.pending[0] = per * 7;
      final coins = e.s.coins;
      final total = e.s.totalEarned;
      final got = e.collectBuilding(0);
      expect(got, near(per * 7));
      expect(e.pending(0), 0);
      expect(e.s.coins, near(coins + got));
      expect(e.s.totalEarned, near(total + got));
      expect(e.s.stats.collected, 1);
      expect(e.combo, 1);
      final ev = events.whereType<BubbleCollected>().single;
      expect(ev.lane, 0);
      expect(ev.amount, near(got));
      expect(ev.combo, 1);
      expect(e.sinceLastTap, 0);
    });

    test('collecting an empty or unbuilt bubble does nothing', () {
      final e = makeEngine(cfg);
      final events = record(e);
      final coins = e.s.coins;
      expect(e.collectBuilding(0), 0, reason: 'nothing pending yet');
      expect(e.collectBuilding(1), 0, reason: 'not built');
      expect(e.collectBuilding(2), 0);
      expect(e.s.coins, coins);
      expect(e.combo, 0);
      expect(e.s.stats.collected, 0);
      expect(events.whereType<BubbleCollected>(), isEmpty);
    });

    test('combo: consecutive collects inside the window raise the multiplier up to maxMult', () {
      final e = makeEngine(cfg, stage: 2, setup: (s) => buildAll(s, 3));
      final events = record(e);
      final amounts = <double>[];
      for (var i = 0; i < e.lanes; i++) {
        e.s.pending[i] = e.incomePerIcon(i) * 5;
      }
      for (var i = 0; i < e.lanes; i++) {
        final base = e.pending(i);
        final got = e.collectBuilding(i);
        expect(e.combo, i + 1);
        expect(got, near(base * comboFor(i + 1)), reason: 'collect #${i + 1}');
        amounts.add(got);
      }
      expect(e.s.stats.bestCombo, e.lanes);
      expect(e.comboMult, comboFor(e.lanes));
      // More bubbles (gold, VIP) keep the chain but the multiplier is capped.
      e.spawnGold(0);
      final goldCombo = e.combo + 1;
      e.collectGold();
      expect(e.combo, goldCombo);
      expect(e.comboMult, math.min(cfg.comboMax, comboFor(goldCombo)));
      expect(events.whereType<BubbleCollected>().map((b) => b.combo), [1, 2, 3, 4, 5]);
      expect(events.whereType<ComboChanged>().last.mult, e.comboMult);
    });

    test('the combo window: continues inside comboWindow, resets after it', () {
      final e = makeEngine(cfg, setup: (s) => buildAll(s, 3));
      final events = record(e);
      e.s.pending[0] = e.incomePerIcon(0) * 4;
      e.s.pending[1] = e.incomePerIcon(1) * 4;
      e.s.pending[2] = e.incomePerIcon(2) * 4;
      e.collectBuilding(0);
      expect(e.combo, 1);
      e.tick(cfg.comboWindow - 0.2);
      expect(e.combo, 1, reason: 'still inside the window');
      e.s.pending[1] = e.incomePerIcon(1) * 4;
      e.collectBuilding(1);
      expect(e.combo, 2, reason: 'continues');
      expect(e.comboLeft, cfg.comboWindow, reason: 'every collect restarts the window');
      tickFor(e, cfg.comboWindow + 0.2);
      expect(e.combo, 0, reason: 'window passed');
      expect(events.whereType<ComboChanged>().last.combo, 0);
      e.s.pending[2] = e.incomePerIcon(2) * 4;
      final base = e.pending(2);
      expect(e.collectBuilding(2), near(base), reason: 'a new chain starts at x1');
      expect(e.combo, 1);
      expect(e.s.stats.bestCombo, 2);
    });
  });

  group('gold coin', () {
    test('spawns only when something is built, one at a time, on a fixed spot, after the cooldown', () {
      final none = makeEngine(cfg, setup: (s) => s.levels[0] = 0);
      var spawned = 0;
      final sub0 = none.events.listen((ev) => spawned += ev is GoldSpawned ? 1 : 0);
      addTearDown(sub0.cancel);
      tickFor(none, 3000, dt: 0.5);
      expect(spawned, 0, reason: 'nothing built, no gold coin');

      final e = makeEngine(cfg, seed: 4, setup: (s) => s.levels[0] = 5);
      final spawnTimes = <double>[];
      final spots = <int>{};
      var spawnCount = 0, expired = 0, collected = 0;
      final sub = e.events.listen((ev) {
        switch (ev) {
          case GoldSpawned(:final spot):
            spawnCount++;
            spawnTimes.add(e.time);
            spots.add(spot);
            expect(spot, inInclusiveRange(0, cfg.goldSpots - 1));
          case GoldExpired():
            expired++;
          case GoldCollected():
            collected++;
          default:
        }
      });
      addTearDown(sub.cancel);
      tickFor(e, 12000, dt: 0.5, each: () {
        final live = spawnCount - expired - collected;
        expect(live, inInclusiveRange(0, 1), reason: 'at most one gold coin at a time');
        expect(e.goldSpot != null, live == 1);
        if (e.goldSpot != null) expect(e.goldSpot!.ttl, lessThanOrEqualTo(cfg.goldTtl));
      });
      expect(spawnCount, greaterThan(10));
      expect(spots, hasLength(cfg.goldSpots), reason: 'all fixed spots get used');
      for (var i = 1; i < spawnTimes.length; i++) {
        expect(spawnTimes[i] - spawnTimes[i - 1], greaterThanOrEqualTo(cfg.goldCooldown - 1e-9));
      }
      // Rare: the average wait is well above the cooldown.
      expect(12000 / spawnCount, greaterThan(cfg.goldCooldown + 20));
    });

    test('it stays goldTtl seconds, then expires with GoldExpired', () {
      final e = makeEngine(cfg);
      final events = record(e);
      e.spawnGold(2);
      expect(e.goldSpot!.spot, 2);
      expect(e.goldSpot!.ttl, cfg.goldTtl);
      expect(events.whereType<GoldSpawned>().single.spot, 2);
      e.tick(cfg.goldTtl - 1);
      expect(e.goldSpot, isNotNull);
      expect(e.goldSpot!.ttl, near(1, 1e-6));
      e.tick(1.5);
      expect(e.goldSpot, isNull);
      expect(events.whereType<GoldExpired>(), hasLength(1));
      expect(e.collectGold(), 0, reason: 'nothing to collect any more');
      expect(e.s.stats.goldCollected, 0);
    });

    test('collecting pays the best building visit income * goldMult * combo and joins the combo chain', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 30;
        s.levels[1] = 4;
        s.levels[2] = 9;
      });
      final events = record(e);
      final best = [for (var b = 0; b < 3; b++) e.incomePerIcon(b)].reduce(math.max);
      expect(e.bestIncomePerIcon, near(best));
      e.spawnGold(3);
      final coins = e.s.coins;
      final got = e.collectGold();
      expect(got, near(best * cfg.goldMult));
      expect(e.s.coins, near(coins + got));
      expect(e.goldSpot, isNull);
      expect(e.s.stats.goldCollected, 1);
      expect(e.s.stats.collected, 0, reason: 'a gold coin is not a building collection');
      final ev = events.whereType<GoldCollected>().single;
      expect(ev.spot, 3);
      expect(ev.amount, near(got));
      expect(ev.combo, 1);
      expect(e.collectGold(), 0, reason: 'only once');

      // Gold after two building bubbles (a fresh chain) is worth combo x3 -> x1.5.
      tickFor(e, cfg.comboWindow + 0.5);
      expect(e.combo, 0);
      e.s.pending[0] = e.incomePerIcon(0);
      e.s.pending[1] = e.incomePerIcon(1);
      e.collectBuilding(1);
      e.collectBuilding(0);
      e.spawnGold(1);
      expect(e.collectGold(), near(best * cfg.goldMult * comboFor(3)));
    });

    test('automation never takes the gold coin', () {
      final e = makeEngine(cfg, setup: (s) {
        buildAll(s, 6);
        s.autoUnlocked[0] = true;
        s.assignedManagers[0] = 'baker';
      });
      e.spawnGold(0);
      tickFor(e, cfg.goldTtl - 1);
      expect(e.goldSpot, isNotNull, reason: 'still waiting for a manual tap');
      expect(e.s.stats.goldCollected, 0);
    });
  });

  group('VIP', () {
    test('is never served by automation; a manual tap pays visit income * vipMult * combo', () {
      final e = makeEngine(cfg, setup: (s) {
        buildAll(s, 8);
        s.autoUnlocked[0] = true;
        s.assignedManagers[0] = 'baker';
      });
      e.customers.add(parkedCustomer(9000, 0, vip: true));
      tickFor(e, 120);
      expect(e.customers.any((c) => c.id == 9000), isTrue, reason: 'automation must not serve VIPs');
      expect(e.s.stats.vipServed, 0);

      // Build a combo of 2 first: the VIP tap is bubble number 3.
      e.s.pending[0] = e.incomePerIcon(0) * 3;
      e.s.pending[1] = e.incomePerIcon(1) * 3;
      e.collectBuilding(0);
      e.collectBuilding(1);
      expect(e.combo, 2);
      final events = record(e);
      final before = e.s.coins;
      final amount = e.serveVip(9000);
      expect(amount, near(e.incomePerIcon(0) * cfg.vipMult * comboFor(3)));
      expect(e.s.coins, near(before + amount));
      expect(e.s.stats.vipServed, 1);
      expect(e.s.stats.collected, 2, reason: 'a VIP is not a building collection');
      expect(e.combo, 3);
      expect(e.customers.any((c) => c.id == 9000), isFalse);
      expect(e.serveVip(9000), 0, reason: 'a VIP can only be served once');
      expect(events.whereType<VipServed>().single.amount, near(amount));
    });

    test('serveVip ignores ordinary customers and unknown ids', () {
      final e = makeEngine(cfg, setup: (s) => s.levels[0] = 5);
      e.customers.add(parkedCustomer(9001, 0));
      final coins = e.s.coins;
      expect(e.serveVip(9001), 0);
      expect(e.serveVip(424242), 0);
      expect(e.s.coins, coins);
      expect(e.s.stats.vipServed, 0);
    });

    test('VIPs do spawn naturally: at most one at a time, they do not fill piles', () {
      final e = makeEngine(cfg, seed: 3, setup: (s) => buildAll(s, 5));
      var seen = 0;
      var maxAtOnce = 0;
      final ids = <int>{};
      tickFor(e, 1500, dt: 0.25, each: () {
        final vips = e.customers.where((c) => c.vip).toList();
        maxAtOnce = math.max(maxAtOnce, vips.length);
        ids.addAll(vips.map((c) => c.id));
        seen = ids.length;
        for (final c in vips) {
          expect(c.visited, isFalse, reason: 'VIPs add nothing to a pile');
        }
        for (var b = 0; b < e.lanes; b++) {
          e.collectBuilding(b);
        }
      });
      expect(seen, greaterThan(3));
      expect(maxAtOnce, 1);
    });
  });

  group('auto-collect and managers (Amendment 2 rules)', () {
    test('1. last two buildings in every stage are strictly manual forever', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        final e = makeEngine(cfg, stage: stage);
        for (var b = 0; b < st.lanes; b++) {
          if (b >= st.lanes - 2) {
            expect(e.isAlwaysManual(b), isTrue, reason: 'stage $stage building $b must be manual');
            expect(e.isAutoEligible(b), isFalse);
            expect(e.unlockAutoCollect(b), isFalse);
          } else {
            expect(e.isAlwaysManual(b), isFalse);
          }
        }
      }
    });

    test('2. stage 1 building 0 is free auto-collect from the start', () {
      final e = makeEngine(cfg, stage: 0);
      expect(e.isFreeAuto(0), isTrue);
      expect(e.isAutoUnlocked(0), isTrue);
      expect(e.isAutoActive(0), isTrue, reason: 'free auto is active when built even without manager or ad');
    });

    test('3. eligible buildings require ad unlock and assigned manager to be active', () {
      final e = makeEngine(cfg, stage: 1, setup: (s) => s.levels[0] = 5); // Stage 2 building 0
      expect(e.isAutoEligible(0), isTrue);
      expect(e.isAutoUnlocked(0), isFalse);
      expect(e.isAutoActive(0), isFalse);

      // Assign manager first: still inactive until unlocked with ad
      expect(e.assignManager('merchant', 0), isTrue);
      expect(e.isAutoActive(0), isFalse);

      // Unlock with ad: now active!
      expect(e.unlockAutoCollect(0), isTrue);
      expect(e.isAutoActive(0), isTrue);

      // Unassign manager: auto-collect pauses
      expect(e.unassignManager(0), isTrue);
      expect(e.isAutoActive(0), isFalse);

      // Reassign: auto-collect resumes
      expect(e.assignManager('baker', 0), isTrue);
      expect(e.isAutoActive(0), isTrue);
    });

    test('4. auto-collect collects 60% of pending every 25 seconds without combo', () {
      final e = makeEngine(cfg, stage: 0, setup: (s) {
        s.levels[0] = 10;
        s.pending[0] = 1000.0;
      });
      final autoEvents = <AutoCollected>[];
      final sub = e.events.listen((ev) {
        if (ev is AutoCollected) autoEvents.add(ev);
      });
      addTearDown(sub.cancel);

      for (var i = 0; i < 245; i++) {
        e.customers.clear();
        e.tick(0.1);
      }
      expect(autoEvents, isEmpty);
      expect(e.pending(0), 1000.0);

      for (var i = 0; i < 10; i++) {
        e.customers.clear();
        e.tick(0.1);
      }
      expect(autoEvents, hasLength(1));
      expect(autoEvents.single.amount, near(600.0)); // 60% of 1000
      expect(e.pending(0), near(400.0));
      expect(e.combo, 0, reason: 'auto-collect does not advance combo');
      expect(e.s.coins, near(cfg.stage(0).startCoins + 600.0));
    });

    test('5. manual bubble tap collects 100% of pending with combo bonus', () {
      final e = makeEngine(cfg, stage: 0, setup: (s) {
        s.levels[0] = 10;
        s.pending[0] = 400.0;
      });
      final collected = e.collectBuilding(0);
      expect(collected, near(400.0));
      expect(e.pending(0), 0.0);
      expect(e.combo, 1);
    });

    test('6. offline earnings: 50% on active auto-collect buildings, manual builds up to pending cap', () {
      final e = makeEngine(cfg, stage: 1, setup: (s) {
        s.levels[0] = 10; // eligible + unlocked
        s.levels[2] = 10; // manual forever
        s.autoUnlocked[0] = true;
        s.assignedManagers[0] = 'baker';
      });
      expect(e.isAutoActive(0), isTrue);
      expect(e.isAutoActive(2), isFalse);

      final earn = e.applyOffline(100.0);
      expect(earn, near(e.eco.incomeRate(e.stageCfg, 0, e.s.levels[0], managerBoost: e.managerBoostOf(0)) * 0.5 * 100.0));
      // Non-auto building 2 accumulated pending up to its pendingCap
      expect(e.pending(2), greaterThan(0));
      expect(e.pending(2), lessThanOrEqualTo(e.pendingCap(2)));
    });

    test('7. a manager gives +10% and the council raises it (managers have no levels any more)', () {
      final e = makeEngine(cfg, stage: 0, setup: (s) => s.levels[0] = 10);
      final baseIncome = e.incomeRate(0);

      e.assignManager('baker', 0);
      expect(e.incomeRate(0), near(baseIncome * 1.10));

      // council: svc_managers is +8% of the manager's boost per level (3 levels: +24%)
      e.s.council.granted['svc_districts'] = 2;
      e.s.council.granted['svc_managers'] = 3;
      expect(e.incomeRate(0), near(baseIncome * (1 + 0.10 * 1.24)));
    });
  });

  group('determinism', () {
    test('same seed + same actions give identical state', () {
      String run(int seed) {
        final e = makeEngine(cfg, seed: seed, coins: 1e12);
        e.buy(0, BuyMode.ten);
        e.buy(1, BuyMode.one);
        tickFor(e, 30);
        e.collectBuilding(0);
        return json.encode(e.s.toJson());
      }

      expect(run(11), run(11));
      expect(run(11), isNot(run(12)));
    });
  });
}

/// Cost of the first purchase on [lane] of [stage]: the whole 12-level run is paid with a bit extra.
double e0Cost(EconomyConfig cfg, int stage, int lane) {
  final st = cfg.stage(stage);
  final start = lane == st.freeBuilding ? 1 : 0;
  return Economy(cfg).bulkCost(st, lane, start, 12);
}
