// Lifetime counters (`GameState.life`), played days, income milestones and their save format.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg(graph: false);

  List<int> lifeValues(Stats l) => [l.collected, l.vipServed, l.goldCollected, l.upgrades, l.bestCombo];

  group('life counters', () {
    test('a fresh game has an empty life except the free first building', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final s = GameState(cfg, stage: stage);
        expect(lifeValues(s.life), everyElement(0));
        expect(s.life.stagesCompleted, 0);
        expect(s.life.daysPlayed, 0);
        expect(s.life.buildingsBuilt, 1, reason: 'the free building counts');
        expect(s.storySeen, isEmpty);
        expect(s.claimedAchievements, isEmpty);
        expect(s.lastPlayDate, 0);
      }
    });

    test('every action that moves a stage counter moves the lifetime counter too', () {
      final e = makeEngine(cfg, coins: 1e12);
      final s = e.s;
      expect(e.buy(0, BuyMode.ten), isTrue); // up to the cap: cap - 1 levels
      expect(e.buy(1, BuyMode.one), isTrue);
      expect(s.life.upgrades, e.cap);
      expect(s.life.upgrades, s.stats.upgrades);
      s.pending[0] = e.incomePerIcon(0) * 4;
      e.collectBuilding(0);
      s.pending[0] = e.incomePerIcon(0) * 4;
      e.collectBuilding(0);
      expect(s.life.collected, 2);
      expect(s.life.bestCombo, 2);
      e.spawnGold(0);
      e.collectGold();
      expect(s.life.goldCollected, 1);
      expect(s.life.bestCombo, 3, reason: 'gold joins the chain');
      e.customers.add(parkedCustomer(900, 0, vip: true));
      e.serveVip(900);
      expect(s.life.vipServed, 1);

      expect(lifeValues(s.life), lifeValues(s.stats));
    });

    test('a failed purchase or an empty bubble counts nothing', () {
      final e = makeEngine(cfg, coins: 1);
      expect(e.buy(1, BuyMode.one), isFalse);
      expect(e.collectBuilding(0), 0);
      expect(e.serveVip(1), 0);
      expect(e.collectGold(), 0);
      expect(lifeValues(e.s.life), everyElement(0));
      expect(e.s.life.buildingsBuilt, 1);
    });

    test('a stage start resets the stage stats but never the life', () {
      final e = makeEngine(cfg, coins: 1e12);
      e.buy(1, BuyMode.ten);
      e.s.pending[0] = e.incomePerIcon(0) * 3;
      e.collectBuilding(0);
      e.startStage(1);
      expect(lifeValues(e.s.stats), everyElement(0));
      expect(e.s.life.collected, 1);
      expect(e.s.life.upgrades, 10);
      expect(e.s.life.bestCombo, 1);
      // ...and keeps adding up in the new stage.
      e.s.pending[0] = e.incomePerIcon(0) * 3;
      e.collectBuilding(0);
      expect(e.s.stats.collected, 1);
      expect(e.s.life.collected, 2);
    });

    test('buildingsBuilt counts each lane once (the free ones included): 3 + 4 + 5 = 12 over the game', () {
      final e = makeEngine(cfg, coins: 1e60);
      var expected = 1;
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        expect(e.s.life.buildingsBuilt, expected);
        e.s.coins = 1e60; // every stage starts with its own small wallet
        for (var b = 0; b < e.lanes; b++) {
          if (e.isBuilt(b)) continue;
          expect(e.buy(b, BuyMode.one), isTrue);
          expected++;
          expect(e.s.life.buildingsBuilt, expected);
          expect(e.buy(b, BuyMode.one), isTrue, reason: 'upgrading is not building');
          expect(e.s.life.buildingsBuilt, expected);
        }
        expect(e.builtCount, e.lanes);
        completeStage(e);
        e.advanceStage();
        if (stage < cfg.stageCount - 1) expected++; // the free building of the next stage
      }
      expect(e.s.life.buildingsBuilt, 12);
    });

    test('stagesCompleted grows with every "Next stage", the last one completes the game', () {
      final e = makeEngine(cfg);
      expect(e.s.life.stagesCompleted, 0);
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        completeStage(e);
        expect(e.s.life.stagesCompleted, stage, reason: 'ready is not completed yet');
        e.advanceStage();
        expect(e.s.life.stagesCompleted, stage + 1);
      }
      expect(e.s.gameCompleted, isTrue);
      e.advanceStage();
      expect(e.s.life.stagesCompleted, cfg.stageCount, reason: 'nothing more to advance');
    });
  });

  group('days played (injected dates)', () {
    test('noteDay counts one per calendar day and only moves forward', () {
      final e = makeEngine(cfg);
      expect(e.s.life.daysPlayed, 0);
      e.noteDay(DateTime(2026, 3, 1, 9));
      expect(e.s.life.daysPlayed, 1);
      expect(e.s.lastPlayDate, 20260301);
      e.noteDay(DateTime(2026, 3, 1, 23, 59));
      expect(e.s.life.daysPlayed, 1, reason: 'same day');
      e.noteDay(DateTime(2026, 3, 2, 0, 1));
      expect(e.s.life.daysPlayed, 2);
      e.noteDay(DateTime(2026, 2, 20));
      expect(e.s.life.daysPlayed, 2, reason: 'a clock turned back adds nothing');
      e.noteDay(DateTime(2026, 3, 2, 12));
      expect(e.s.life.daysPlayed, 2, reason: 'and the same day is still the same day afterwards');
      e.noteDay(DateTime(2026, 3, 5));
      expect(e.s.life.daysPlayed, 3, reason: 'gaps do not count the missing days');
      expect(e.s.lastPlayDate, 20260305);
    });

    test('claiming the daily reward notes the day too', () {
      final e = makeEngine(cfg, setup: (s) => s.lastDailyDate = 20260101);
      final day = DateTime(2026, 4, 10, 8);
      expect(e.claimDaily(day), greaterThan(0));
      expect(e.s.life.daysPlayed, 1);
      expect(e.claimDaily(day), 0, reason: 'already claimed');
      expect(e.s.life.daysPlayed, 1);
      e.claimDaily(DateTime(2026, 4, 11));
      expect(e.s.life.daysPlayed, 2);
    });
  });

  group('MilestoneReached', () {
    List<MilestoneReached> run(GameEngine e, int lane, BuyMode mode) {
      final events = record(e);
      expect(e.buy(lane, mode), isTrue);
      return events.whereType<MilestoneReached>().toList();
    }

    test('one event per crossed milestone with that milestone level and multiplier', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        final e = makeEngine(cfg, stage: stage, coins: 1e60);
        final got = run(e, 1, BuyMode.max); // lane 1 is not built: 0 -> cap crosses every milestone
        expect(got.map((m) => m.level), st.milestones.map((m) => m.key), reason: 'stage ${stage + 1}');
        expect(got.map((m) => m.mult), st.milestones.map((m) => m.value));
        expect(got.every((m) => m.lane == 1), isTrue);
      }
    });

    test('nothing below a milestone, an event exactly when the level is reached, none when already past it', () {
      final e = makeEngine(cfg, coins: 1e60);
      final first = cfg.stage(0).milestones.first; // level 10
      final events = record(e);
      // Level 1 -> 9: below the first milestone.
      for (var l = 1; l < first.key - 1; l++) {
        e.buy(0, BuyMode.one);
      }
      expect(e.s.levels[0], first.key - 1);
      expect(events.whereType<MilestoneReached>(), isEmpty);
      // The purchase of level 10 crosses it, and the event follows BuildingUpgraded.
      e.buy(0, BuyMode.one);
      expect(e.s.levels[0], first.key);
      final m = events.whereType<MilestoneReached>().single;
      expect((m.lane, m.level, m.mult), (0, first.key, first.value));
      expect(events.indexOf(m), events.lastIndexWhere((x) => x is BuildingUpgraded) + 1);
      // Past the milestone: more levels cross nothing new until the next one.
      e.buy(0, BuyMode.one);
      expect(events.whereType<MilestoneReached>(), hasLength(1));
    });

    test('x10 jumping over milestones reports each one once; building from 0 straight past them too', () {
      final ms = cfg.stage(0).milestones.map((m) => m.key).toList(); // stage 1: every 2nd level of 10
      final e = makeEngine(cfg, coins: 1e60, setup: (s) => s.levels[0] = 5);
      final got = run(e, 0, BuyMode.ten); // 5 -> the cap
      expect(got.map((x) => x.level), [for (final m in ms) if (m > 5 && m <= e.cap) m]);
      final e2 = makeEngine(cfg, coins: 1e60);
      final got2 = run(e2, 2, BuyMode.ten); // 0 -> the cap
      expect(got2.map((x) => x.level), [for (final m in ms) if (m <= e2.cap) m]);
      final e3 = makeEngine(cfg, coins: 1e60);
      expect(run(e3, 2, BuyMode.one), isEmpty, reason: 'level 1 crosses nothing');
    });

    test('the city multipliers are reported as configured (x2 at every big level of stage 3)', () {
      final e = makeEngine(cfg, stage: 2, coins: 1e60, setup: (s) => s.levels[0] = 3);
      final got = run(e, 0, BuyMode.max);
      final byLevel = {for (final m in got) m.level: m.mult};
      expect(byLevel[4], 2);
      expect(byLevel[6], 2);
      expect(byLevel[10], 2);
      expect(byLevel.containsKey(2), isFalse, reason: 'already past it');
    });

    test('stage files list their milestones in ascending level order (events follow that order)', () {
      for (final st in cfg.stages) {
        final levels = st.milestones.map((m) => m.key).toList();
        expect(levels, [...levels]..sort());
        expect(levels.toSet().length, levels.length);
        expect(levels.last, lessThanOrEqualTo(st.cap));
      }
    });
  });

  group('save format (optional fields of v3)', () {
    Future<GameState> roundTrip(GameState s) async {
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(s, now: DateTime.utc(2026, 5, 17));
      return GameSave(cfg, store).load();
    }

    test('life, story, claimed achievements and the played day survive a save and a load', () async {
      final s = GameState(cfg, stage: 1);
      s.life
        ..collected = 4321
        ..vipServed = 12
        ..goldCollected = 9
        ..upgrades = 777
        ..bestCombo = 7
        ..stagesCompleted = 1
        ..buildingsBuilt = 6
        ..daysPlayed = 4;
      s.storySeen.addAll(['intro', 's1_start', 'first_gold']);
      s.claimedAchievements.addAll(['collect50', 'vip3']);
      s.lastPlayDate = 20260516;
      final j = s.toJson();
      expect(j.keys, containsAll(['life', 'seen', 'ach', 'lpd']));
      expect(j['v'], 3);
      final back = await roundTrip(s);
      expect(back.life.toJson(), s.life.toJson());
      expect(back.life.stagesCompleted, 1);
      expect(back.life.buildingsBuilt, 6);
      expect(back.life.daysPlayed, 4);
      expect(back.storySeen, s.storySeen);
      expect(back.claimedAchievements, s.claimedAchievements);
      expect(back.lastPlayDate, 20260516);
      expect(back.legacyStoryBackfill, isFalse);
      expect(json.encode(back.toJson()), json.encode(s.toJson()));
    });

    test('a save without the optional fields loads: the lifetime counters start from that save', () async {
      final s = GameState(cfg, stage: 1);
      s.stats
        ..collected = 40
        ..vipServed = 2
        ..goldCollected = 1
        ..upgrades = 77
        ..bestCombo = 5;
      s.levels[0] = 10;
      s.levels[1] = 5;
      s.levels[2] = 3;
      final old = s.toJson()
        ..remove('life')
        ..remove('seen')
        ..remove('ach')
        ..remove('lpd');
      final store = MemorySaveStore()..data = json.encode(old);
      final loaded = await GameSave(cfg, store).load();
      expect(loaded.stage, 1);
      expect(loaded.levels, [10, 5, 3, 0]);
      expect(lifeValues(loaded.life), [40, 2, 1, 77, 5]);
      expect(loaded.life.stagesCompleted, 1, reason: 'stage 1 is behind');
      expect(loaded.life.buildingsBuilt, cfg.stage(0).lanes + 3, reason: 'all of stage 1 + three buildings of stage 2');
      expect(loaded.life.daysPlayed, 0);
      expect(loaded.storySeen, isEmpty);
      expect(loaded.claimedAchievements, isEmpty);
      expect(loaded.lastPlayDate, 0);
      expect(loaded.legacyStoryBackfill, isTrue);
      expect(makeEngine(cfg, state: loaded).stage, 1);
      // A completed old game counts its last stage as completed too.
      final done = GameState(cfg, stage: 2)..gameCompleted = true;
      final oldDone = done.toJson()..remove('life');
      expect(GameState.fromJson(cfg, oldDone).life.stagesCompleted, 3);
    });

    test('damaged optional fields are ignored instead of losing the save', () {
      final base = GameState(cfg).toJson();
      final j = Map<String, dynamic>.of(base)
        ..['life'] = {'c': 'many', 'sc': null, 'dp': 3.9}
        ..['seen'] = ['a', 7, null, 'b']
        ..['ach'] = 'nope'
        ..['lpd'] = 'yesterday';
      final s = GameState.fromJson(cfg, j);
      expect(s.life.collected, 0);
      expect(s.life.stagesCompleted, 0);
      expect(s.life.daysPlayed, 3);
      expect(s.storySeen, {'a', 'b'});
      expect(s.claimedAchievements, isEmpty);
      expect(s.lastPlayDate, 0);
      final j2 = Map<String, dynamic>.of(base)..['life'] = 5;
      final s2 = GameState.fromJson(cfg, j2);
      expect(s2.legacyStoryBackfill, isTrue, reason: 'no usable life block: treated like an old save');
    });
  });
}
