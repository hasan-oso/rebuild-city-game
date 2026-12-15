import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/region.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg(graph: false);
  final savedAt = DateTime.utc(2026, 5, 17, 9, 30);

  Future<GameState> roundTrip(GameState s, {MemorySaveStore? store}) async {
    final st = store ?? MemorySaveStore();
    final save = GameSave(cfg, st);
    await save.save(s, now: savedAt);
    return GameSave(cfg, st).load();
  }

  void expectSameState(GameState a, GameState b) {
    expect(b.coins, a.coins);
    expect(b.totalEarned, a.totalEarned);
    expect(b.stage, a.stage);
    expect(b.gameCompleted, a.gameCompleted);
    expect(b.stageReady, a.stageReady);
    expect(b.levels, a.levels);
    expect(b.pending, a.pending);
    expect(b.autoUnlocked, a.autoUnlocked);
    expect(b.assignedManagers, a.assignedManagers);
    expect(b.council.toJson(), a.council.toJson());
    expect(b.region.toJson(), a.region.toJson());
    expect(b.slots.length, a.slots.length);
    for (var i = 0; i < a.slots.length; i++) {
      expect(b.slots[i]?.index, a.slots[i]?.index, reason: 'slot $i index');
      expect(b.slots[i]?.baseline, a.slots[i]?.baseline, reason: 'slot $i baseline');
      expect(b.slots[i]?.best, a.slots[i]?.best, reason: 'slot $i best combo');
    }
    expect(b.questsHandedOut, a.questsHandedOut);
    expect(b.questsClaimed, a.questsClaimed);
    expect(b.finalHandedOut, a.finalHandedOut);
    expect(b.lastDailyDate, a.lastDailyDate);
    expect(b.dailyDay, a.dailyDay);
    expect(b.boostLeft, a.boostLeft);
    expect(b.lastSavedMs, a.lastSavedMs);
    expect(b.firstLaunchMs, a.firstLaunchMs);
    expect(b.sessions, a.sessions);
    expect(b.localeCode, a.localeCode);
    expect(b.soundOn, a.soundOn);
    expect(b.stats.toJson(), a.stats.toJson());
    expect(b.life.toJson(), a.life.toJson());
    expect(b.storySeen, a.storySeen);
    expect(b.claimedAchievements, a.claimedAchievements);
    expect(b.lastPlayDate, a.lastPlayDate);
    expect(json.encode(b.toJson()), json.encode(a.toJson()));
  }

  /// A stage-2 state with something non-default in every persisted field.
  GameEngine richEngine() {
    final e = makeEngine(cfg, seed: 3, stage: 1, coins: 123456789.125, setup: (s) {
      s.totalEarned = 9.87654321e12;
      for (var b = 0; b < s.levels.length; b++) {
        s.levels[b] = 1 + b * 3; // stays inside the ten big levels of stage 2
        s.pending[b] = 12.5 * (b + 1);
      }
      s.autoUnlocked[0] = true;
      s.assignedManagers[0] = 'baker';
      s.council.bought['eco_income_1'] = 2;
      s.council.granted['svc_range_1'] = 1;
      s.council.spentStars = 3;
      s.region.records['village'] = CityRecord()..finished = true..goals = true;
      s.stats
        ..collected = 321
        ..vipServed = 4
        ..goldCollected = 5
        ..upgrades = 66
        ..bestCombo = 12;
      s.life
        ..collected = 4321
        ..vipServed = 14
        ..goldCollected = 15
        ..upgrades = 666
        ..bestCombo = 18
        ..stagesCompleted = 1
        ..buildingsBuilt = 6
        ..daysPlayed = 5;
      s.storySeen.addAll(['intro', 's1_start', 's2_start']);
      s.claimedAchievements.addAll(['collect50', 'stage1']);
      s.lastPlayDate = 20260116;
      s.lastDailyDate = 20260115;
      s.dailyDay = 3;
      s.boostLeft = 123.5;
      s.firstLaunchMs = 1700000000000;
      s.sessions = 7;
      s.localeCode = 'ar';
      s.soundOn = false;
    });
    // Move the quest sequence along so handed-out/claimed counters are non-trivial.
    satisfy(e, e.questView(0)!);
    e.claimQuest(0);
    expect(e.s.questsHandedOut, 4);
    expect(e.s.questsClaimed, 1);
    final combo = e.s.slots.indexWhere((x) => x != null && e.stageQuests[x.index].type == QuestType.combo);
    if (combo >= 0) e.s.slots[combo]!.best = 2;
    return e;
  }

  group('GameState json (save v3)', () {
    test('round trip through GameSave keeps every field', () async {
      final e = richEngine();
      final loaded = await roundTrip(e.s);
      expect(loaded.lastSavedMs, savedAt.millisecondsSinceEpoch);
      expectSameState(e.s, loaded);
      expect(loaded.stage, 1);
      expect(loaded.levels.length, 4);
      expect(loaded.pending, [12.5, 25, 37.5, 50]);
    });

    test('the JSON carries v:3, the stage index, completion and stage-local progress', () {
      final e = richEngine();
      final j = e.s.toJson();
      expect(j['v'], 3);
      expect(kSaveVersion, 3);
      expect(j['stage'], 1);
      expect(j['done'], false);
      expect(j.keys, containsAll(['coins', 'total', 'levels', 'pending', 'auto', 'mgrAssigned', 'cn', 'rg', 'stats', 'slots', 'qh', 'qc', 'qf', 'dd', 'dday', 'boost', 'saved', 'first', 'sess', 'loc', 'snd', 'ready', 'life', 'seen', 'ach', 'lpd']));
      expect(j.containsKey('trays'), isFalse, reason: 'no icon trays any more');
      // Only plain JSON types: it must survive an encode/decode.
      expect(json.decode(json.encode(j)), isA<Map<String, dynamic>>());
    });

    test('toJson -> fromJson (no store) is lossless and idempotent', () {
      final e = richEngine();
      final once = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
      expectSameState(e.s, once);
      final twice = GameState.fromJson(cfg, json.decode(json.encode(once.toJson())) as Map<String, dynamic>);
      expectSameState(once, twice);
    });

    test('every stage round trips, with its own lane count', () async {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final s = GameState(cfg, stage: stage);
        s.pending[s.pending.length - 1] = 99.25;
        final loaded = await roundTrip(s);
        expect(loaded.stage, stage);
        expect(loaded.levels.length, cfg.stage(stage).lanes);
        expect(loaded.pending.length, cfg.stage(stage).lanes);
        expect(loaded.autoUnlocked.length, cfg.stage(stage).lanes);
        expectSameState(s, loaded);
      }
    });

    test('empty slots, stageReady and the completed-game flag survive', () async {
      final e = makeEngine(cfg, stage: 2);
      completeStage(e);
      final claimedFinal = visibleSlots(e).single;
      e.claimQuest(claimedFinal);
      expect(visibleSlots(e), isEmpty);
      final ready = await roundTrip(e.s);
      expect(ready.stageReady, isTrue);
      expect(ready.slots, everyElement(isNull));
      e.advanceStage();
      expect(e.s.gameCompleted, isTrue);
      final done = await roundTrip(e.s);
      expect(done.gameCompleted, isTrue);
      expect(done.stageReady, isFalse);
      expect(done.slots, everyElement(isNull));
    });

    test('gold coins, customers and combos are not saved (a reload starts calm)', () async {
      final e = makeEngine(cfg, setup: (s) => buildAll(s, 4));
      tickFor(e, 20);
      e.spawnGold(1);
      e.s.pending[0] = e.incomePerIcon(0);
      e.collectBuilding(0);
      final b = makeEngine(cfg, state: await roundTrip(e.s));
      expect(b.goldSpot, isNull);
      expect(b.customers, isEmpty);
      expect(b.combo, 0);
    });

    test('lifetime stats, read story beats and claimed achievements are saved in the same v3 save', () async {
      final e = richEngine();
      final j = json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>;
      expect(j['v'], 3);
      expect((j['life'] as Map)['c'], 4321);
      expect((j['life'] as Map)['sc'], 1);
      expect((j['life'] as Map)['bb'], 6);
      expect((j['life'] as Map)['dp'], 5);
      expect(j['seen'], ['intro', 's1_start', 's2_start']);
      expect(j['ach'], ['collect50', 'stage1']);
      expect(j['lpd'], 20260116);
      // Stage-local stats are separate from the lifetime ones.
      expect((j['stats'] as Map)['c'], 321);
    });

    test('an old v2 save without the optional fields still loads and plays', () async {
      final e = richEngine();
      final j = e.s.toJson()
        ..remove('life')
        ..remove('seen')
        ..remove('ach')
        ..remove('lpd');
      final store = MemorySaveStore()..data = json.encode(j);
      final s = await GameSave(cfg, store).load();
      expect(s.stage, 1);
      expect(s.levels, e.s.levels);
      expect(s.coins, e.s.coins);
      expect(s.stats.collected, 321);
      expect(s.life.collected, 321, reason: 'lifetime starts from what the old save knew');
      expect(s.storySeen, isEmpty);
      expect(s.claimedAchievements, isEmpty);
      final eng = makeEngine(cfg, state: s);
      tickFor(eng, 5);
      expect(eng.chronicle, isNotEmpty, reason: 'the chapters already lived through are in the chronicle');
    });

    test('save stores a single JSON string and stamps lastSavedMs', () async {
      final store = MemorySaveStore();
      final s = GameState(cfg);
      await GameSave(cfg, store).save(s, now: savedAt);
      expect(store.data, isNotNull);
      expect(json.decode(store.data!), isA<Map<String, dynamic>>());
      expect(s.lastSavedMs, savedAt.millisecondsSinceEpoch);
    });
  });

  group('old and unknown saves are ignored (fresh game)', () {
    void expectFresh(GameState s) {
      final fresh = GameState(cfg);
      expect(s.coins, cfg.stage(0).startCoins);
      expect(s.stage, 0);
      expect(s.gameCompleted, isFalse);
      expect(s.stageReady, isFalse);
      expect(s.levels, fresh.levels);
      expect(s.pending, everyElement(0));
      expect(s.slots, everyElement(isNull));
      expect(s.assignedManagers, everyElement(isNull));
      expect(s.stats.collected, 0);
      expect(s.totalEarned, 0);
    }

    /// A v1 save as the old game wrote it (5 lanes, trays).
    final v1 = {
      'v': 1,
      'coins': 987654.0,
      'total': 5.5e9,
      'stage': 2,
      'done': false,
      'levels': [50, 50, 50, 80, 12],
      'trays': List.generate(5, (_) => [1, 1, 2, 0, 0]),
      'acc': [
        {'o': true, 'r': 2, 's': 1}
      ],
      'mgr': true,
      'stats': {'c': 400, 'v': 3, 'g': 2, 'u': 300, 'a': 4, 'b': 9},
      'slots': [
        {'i': 1, 'b': 4.0},
        null,
        null
      ],
      'qh': 5,
      'qc': 4,
      'qf': false,
      'dd': 20260101,
      'dday': 2,
      'boost': 10.0,
      'saved': 1700000000000,
      'first': 1690000000000,
      'sess': 12,
      'loc': 'tr',
      'snd': false,
    };

    test('a v1 save gives a fresh game, not a half-converted one', () async {
      final store = MemorySaveStore()..data = json.encode(v1);
      expectFresh(await GameSave(cfg, store).load());
      // The engine runs on it.
      final e = makeEngine(cfg, state: await GameSave(cfg, store).load());
      tickFor(e, 5);
      expect(() => GameState.fromJson(cfg, v1), throwsFormatException);
    });

    test('other versions (0, v2 of City Life, 4, 99, missing, wrong type) are ignored too', () async {
      final good = richEngine().s.toJson();
      for (final v in [0, 2, 4, 99, null, '3', 2.5, true]) {
        final j = Map<String, dynamic>.of(good);
        if (v == null) {
          j.remove('v');
        } else {
          j['v'] = v;
        }
        final store = MemorySaveStore()..data = json.encode(j);
        expectFresh(await GameSave(cfg, store).load());
      }
    });

    test('the next save after a v1 load overwrites the old data with a v3 save', () async {
      final store = MemorySaveStore()..data = json.encode(v1);
      final gs = GameSave(cfg, store);
      final s = await gs.load();
      await gs.save(s, now: savedAt);
      expect((json.decode(store.data!) as Map)['v'], 3);
      expectSameState(s, await gs.load());
    });
  });

  group('bad data -> fresh state, never throws', () {
    void expectFresh(GameState s) {
      expect(s.coins, cfg.stage(0).startCoins);
      expect(s.stage, 0);
      expect(s.levels, GameState(cfg).levels);
      expect(s.slots, everyElement(isNull));
      expect(s.stats.collected, 0);
    }

    for (final bad in [
      'this is not json {{{',
      '{"coins": ',
      '',
      '[1,2,3]',
      '"just a string"',
      '42',
      'null',
      '{}',
      '{"v":2,"levels":"abc"}',
      '{"v":2,"stage":"two"}',
      '{"v":2,"pending":[{}]}',
      '{"v":2,"acc":[1,2]}',
      '{"v":2,"slots":[{"i":"x"}]}',
      '{"v":2,"stats":{"c":"many"}}',
    ]) {
      test('corrupt save ${json.encode(bad)}', () async {
        final store = MemorySaveStore()..data = bad;
        final s = await GameSave(cfg, store).load();
        expectFresh(s);
        // And the engine still runs on it.
        final e = makeEngine(cfg, state: s);
        tickFor(e, 5);
      });
    }

    test('missing save (null) -> fresh state', () async {
      expectFresh(await GameSave(cfg, MemorySaveStore()).load());
    });

    test('a store that throws on read -> fresh state', () async {
      expectFresh(await GameSave(cfg, _ThrowingStore()).load());
    });

    test('a v3 object with nothing but the version restores to defaults', () async {
      final store = MemorySaveStore()..data = '{"v":3}';
      expectFresh(await GameSave(cfg, store).load());
    });

    test('out-of-range values are clamped, wrong-sized arrays fitted, extra keys ignored', () async {
      final store = MemorySaveStore()
        ..data = json.encode({
          'v': 3,
          'stage': 99,
          'levels': [9999, -4, 1, 7, 7, 7],
          'pending': [-5, 3.5],
          'acc': [
            {'o': true, 'r': 99, 's': -3}
          ],
          'future_key': {'x': 1},
        });
      final s = await GameSave(cfg, store).load();
      expect(s.stage, cfg.stageCount - 1);
      final st = cfg.stage(s.stage);
      expect(s.levels.length, st.lanes);
      expect(s.levels[0], st.cap);
      expect(s.levels[1], 0);
      expect(s.levels[2], 1);
      expect(s.pending.length, st.lanes);
      expect(s.pending[0], 0);
      expect(s.pending[1], 3.5);
      expect(s.autoUnlocked.length, st.lanes);
      // Engine on a clamped stage builds the matching quest list without crashing.
      final e = makeEngine(cfg, state: s);
      expect(e.stageQuests.last.isFinal, isTrue);
      tickFor(e, 5);
    });

    test('a quest slot pointing past the quest list is dropped instead of crashing', () async {
      final j = GameState(cfg).toJson();
      j['slots'] = [
        {'i': 999, 'b': 0.0, 'm': 0},
        null,
        {'i': 1, 'b': 0.0, 'm': 0},
      ];
      final store = MemorySaveStore()..data = json.encode(j);
      final e = makeEngine(cfg, state: await GameSave(cfg, store).load());
      expect(e.s.slots[2]?.index, 1);
      expect(e.s.slots[0], isNotNull, reason: 'the dropped slot is refilled');
      expect(e.s.slots[0]!.index, lessThan(e.stageQuests.length));
    });
  });

  group('engine restored from a save', () {
    test('resumes with identical state, quote, quests and income', () async {
      final a = makeEngine(cfg, seed: 5, coins: 1e9);
      a.buy(0, BuyMode.ten);
      a.buy(1, BuyMode.one);
      a.buy(2, BuyMode.one);
      expect(a.unlockAutoCollect(0), isFalse); // stage 1 building 0 is free auto
      tickFor(a, 60);
      a.startBoost();
      final loaded = await roundTrip(a.s);

      final b = makeEngine(cfg, seed: 99, state: loaded);
      expectSameState(a.s, b.s);
      expect(b.stage, a.stage);
      expect(b.cap, a.cap);
      expectSameQuests(b.stageQuests, a.stageQuests);
      for (var i = 0; i < kQuestSlots; i++) {
        final qa = a.questView(i);
        final qb = b.questView(i);
        expect(qb?.progress, qa?.progress, reason: 'slot $i progress');
        expect(qb?.target, qa?.target, reason: 'slot $i target');
        expect(qb?.reward, qa?.reward, reason: 'slot $i reward');
        expect(qb?.done, qa?.done);
      }
      for (var x = 0; x < a.lanes; x++) {
        for (final mode in BuyMode.values) {
          final qa = a.quote(x, mode);
          final qb = b.quote(x, mode);
          expect(qb.count, qa.count);
          expect(qb.cost, qa.cost);
          expect(qb.canAfford, qa.canAfford);
          expect(qb.atCap, qa.atCap);
          expect(qb.locked, qa.locked);
        }
        expect(b.incomePerIcon(x), a.incomePerIcon(x));
        expect(b.pending(x), a.pending(x));
        expect(b.pendingCap(x), a.pendingCap(x));
      }
      expect(b.boostMult, cfg.boostMult, reason: 'boost survives the save');
    });

    test('continues correctly: collecting the saved pile, buying, automation, quests', () async {
      final a = makeEngine(cfg, seed: 5, coins: 1e9);
      a.buy(0, BuyMode.ten);
      for (var i = 0; i < 3; i++) {
        a.buy(1, BuyMode.one); // a lane is only 10 levels long: leave room for the buy after the reload
      }
      expect(a.unlockAutoCollect(0), isFalse); // stage 1 building 0 is free auto
      tickFor(a, 90);
      expect(a.pending(1), greaterThan(0), reason: 'the market holds money before saving');
      final loaded = await roundTrip(a.s);
      final b = makeEngine(cfg, seed: 123, state: loaded);
      final events = record(b);

      // The saved pile is still there and pays in full (combo starts at 1).
      final pile = b.pending(1);
      final coins = b.s.coins;
      final got = b.collectBuilding(1);
      expect(got, pile);
      expect(b.s.coins, coins + got);
      expect(b.pending(1), 0);
      expect(b.combo, 1);

      // Buying keeps charging exactly the quote.
      final q = b.quote(1, BuyMode.one);
      final before = b.s.coins;
      final levelBefore = b.s.levels[1];
      expect(b.buy(1, BuyMode.one), isTrue);
      expect(b.s.coins, before - q.cost);
      expect(b.s.levels[1], levelBefore + 1);

      // The restored collector keeps automating.
      tickFor(b, 30);
      expect(events.whereType<AutoCollected>(), isNotEmpty);

      // Quests continue from the saved counters.
      final handed = b.s.questsHandedOut;
      final vis = visibleSlots(b);
      satisfy(b, b.questView(vis.first)!);
      expect(b.claimQuest(vis.first), greaterThan(0));
      expect(b.s.questsHandedOut, handed + 1);
      expect(b.s.slots[vis.first]!.index, handed);
    });

    test('a save taken while "Next stage" is waiting resumes ready; advancing works after the reload', () async {
      final a = makeEngine(cfg, seed: 8);
      completeStage(a);
      expect(a.stage, 0);
      final loaded = await roundTrip(a.s);
      final b = makeEngine(cfg, seed: 9, state: loaded);
      expect(b.stage, 0);
      expect(b.stageReady, isTrue);
      tickFor(b, 5);
      expect(b.stage, 0, reason: 'nothing advances by itself');
      final events = record(b);
      b.advanceStage();
      expect(b.stage, 1);
      expect(events.whereType<StageStarted>().single.stage, 1);
      expect(b.s.coins, cfg.stage(1).startCoins);
    });

    test('a save taken after a stage change resumes in the new stage and can finish the game', () async {
      final a = makeEngine(cfg, seed: 8);
      completeStage(a);
      a.advanceStage();
      expect(a.stage, 1);
      final levels = List<int>.of(a.s.levels);
      final loaded = await roundTrip(a.s);

      final b = makeEngine(cfg, seed: 9, state: loaded);
      expect(b.stage, 1);
      expect(b.cap, cfg.stage(1).cap);
      expect(b.s.levels, levels);
      expectSameQuests(b.stageQuests, generateStageQuests(cfg, 1));
      for (final i in visibleSlots(b)) {
        expect(b.s.slots[i]!.index, lessThan(b.stageQuests.length));
        expect(b.questView(i), isNotNull);
      }
      for (var stage = 1; stage < cfg.stageCount; stage++) {
        expect(b.stage, stage);
        completeStage(b);
        b.advanceStage();
      }
      expect(b.s.gameCompleted, isTrue);
    });

    test('a save taken after the game is completed resumes completed and idle', () async {
      final a = makeEngine(cfg, seed: 4);
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        completeStage(a);
        a.advanceStage();
      }
      final loaded = await roundTrip(a.s);
      final b = makeEngine(cfg, seed: 4, state: loaded);
      expect(b.s.gameCompleted, isTrue);
      expect(visibleSlots(b), isEmpty);
      tickFor(b, 20);
      expect(visibleSlots(b), isEmpty);
      expect(b.claimQuest(0), 0);
      expect(b.stageReady, isFalse);
      // The economy itself keeps working after the final stage.
      b.s.pending[0] = b.incomePerIcon(0);
      expect(b.collectBuilding(0), greaterThan(0));
    });

    test('offline earnings after a reload equal the economy amount for the saved state', () async {
      final a = makeEngine(cfg, seed: 6, coins: 1e9);
      a.buy(0, BuyMode.ten);
      a.buy(1, BuyMode.ten);
      final loaded = await roundTrip(a.s);
      final b = makeEngine(cfg, state: loaded);
      final expected = b.eco.offlineEarnings(loaded, 5 * 3600);
      expect(expected, greaterThan(0));
      final coins = b.s.coins;
      expect(b.applyOffline(5 * 3600), expected);
      expect(b.s.coins, coins + expected);
    });
  });
}

class _ThrowingStore implements SaveStore {
  @override
  Future<String?> read() async => throw StateError('disk on fire');
  @override
  Future<void> write(String data) async {}
}
