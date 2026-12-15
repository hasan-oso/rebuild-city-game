// Story beats: data sanity, exactly-when triggers, once-per-session, order, chronicle and save.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';
import 'package:omranha/game/story.dart';

import 'unit_support.dart';

List<String> storyIds(List<GameEvent> events) => [for (final e in events.whereType<StoryTriggered>()) e.id];

void main() {
  final cfg = loadCfg(graph: false);
  final arb = json.decode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
  final beats = cfg.story;
  StoryBeat beat(String id) => beats.firstWhere((b) => b.id == id);

  /// An engine on the shipped config; the beats of the state it starts in are NOT marked read.
  GameEngine make({int stage = 0, double? coins, GameState? state, void Function(GameState s)? setup}) =>
      makeEngine(cfg, stage: stage, coins: coins, state: state, setup: setup);

  /// The Mayor does everything once: every problem kind appears, every district is bought, three of every
  /// building type stand at the top level, everybody is served, then people move in.
  void playCity(GameEngine e) {
    final c = e.cityCfg!;
    final claimed = e.s.questsClaimed;
    e.s.questsClaimed = 99; // every building type is open, so every problem kind may appear
    for (final k in c.problems) {
      e.spawnProblem(k.kind);
    }
    e.s.questsClaimed = claimed;
    e.s.city.districts.addAll([for (final d in c.districts) d.id]);
    for (final t in c.buildings) {
      for (var i = 0; i < (t.maxCount > 0 ? t.maxCount : 3); i++) {
        place(e, t.id, t.maxLevel);
      }
    }
    makeContent(e);
    tickFor(e, 400, dt: 0.5);
  }

  /// Reads (marks seen) every beat that is waiting, returns their ids in the order the UI would show them.
  List<String> drain(GameEngine e) {
    final out = <String>[];
    for (var guard = 0; guard < 100; guard++) {
      final b = e.nextStory();
      if (b == null) break;
      out.add(b.id);
      e.markStorySeen(b.id);
    }
    return out;
  }

  group('story.json', () {
    test('about three dozen beats, unique ids, known speakers and triggers, 1-3 pages each', () {
      expect(beats.length, inInclusiveRange(40, 50));
      expect({for (final b in beats) b.id}.length, beats.length);
      for (final b in beats) {
        expect(StoryBeat.speakers, contains(b.speaker), reason: b.id);
        expect(StoryTrigger.all, contains(b.when.type), reason: b.id);
        expect(b.pageKeys.length, inInclusiveRange(1, 3), reason: b.id);
        expect(b.titleKey, 'storyT_${b.id}');
        for (var i = 0; i < b.pageKeys.length; i++) {
          expect(b.pageKeys[i], 'story_${b.id}_${i + 1}');
        }
      }
    });

    test('every title and page exists in app_en.arb, pages are at most 130 characters, nothing is empty', () {
      for (final b in beats) {
        for (final k in [b.titleKey, ...b.pageKeys]) {
          expect(arb[k], isA<String>(), reason: 'missing ARB key $k');
          expect((arb[k] as String).trim(), isNotEmpty, reason: k);
        }
        for (final k in b.pageKeys) {
          expect((arb[k] as String).length, lessThanOrEqualTo(130), reason: '$k is too long');
        }
        expect((arb[b.titleKey] as String).length, lessThanOrEqualTo(32), reason: b.titleKey);
      }
    });

    test('the intro, a stage start and a stage end for every stage, one finale; guides speak in their own stage', () {
      expect(beats.first.when.type, StoryTrigger.firstLaunch);
      expect(beats.last.when.type, StoryTrigger.gameComplete);
      const guide = {1: 'elder', 2: 'teacher', 3: 'engineer'};
      for (var stage = 1; stage <= cfg.stageCount; stage++) {
        final mine = beats.where((b) => b.when.isStageBound && b.when.stage == stage).toList();
        expect(mine.length, inInclusiveRange(10, 16), reason: 'stage $stage');
        expect(mine.where((b) => b.when.type == StoryTrigger.stageStart), hasLength(1));
        expect(mine.where((b) => b.when.type == StoryTrigger.stageReady), hasLength(1));
        expect(mine.every((b) => b.speaker == guide[stage]), isTrue, reason: 'stage $stage guide');
      }
      expect(beats.where((b) => b.when.type == StoryTrigger.gameComplete), hasLength(1));
      // Global beats are told by the narrator.
      for (final b in beats.where((b) => !b.when.isStageBound)) {
        expect(b.speaker, 'narrator', reason: b.id);
      }
      expect(beat('intro').pageKeys, hasLength(2), reason: 'round 8: at most 3 pages before the first tap');
    });

    test('stage beats stay inside their stage: lanes, levels and claim counts exist; the free lane has no built beat', () {
      for (final b in beats.where((b) => b.when.isStageBound)) {
        final w = b.when;
        expect(w.stage, inInclusiveRange(1, cfg.stageCount), reason: b.id);
        final st = cfg.stage(w.stage - 1);
        if (w.type == StoryTrigger.built || w.type == StoryTrigger.level) {
          expect(w.lane, inInclusiveRange(0, st.lanes - 1), reason: b.id);
        }
        if (w.type == StoryTrigger.built) expect(w.lane, isNot(st.freeBuilding), reason: '${b.id}: the free building is covered by stageStart');
        if (w.type == StoryTrigger.level) expect(w.level, inInclusiveRange(2, st.cap), reason: b.id);
        if (w.type == StoryTrigger.questsClaimed) {
          expect(w.count, inInclusiveRange(1, st.quests.length), reason: b.id);
        }
      }
      // Every non-free lane of every stage has its own "built" beat.
      for (var stage = 1; stage <= cfg.stageCount; stage++) {
        final st = cfg.stage(stage - 1);
        final lanes = {
          for (final b in beats)
            if (b.when.type == StoryTrigger.built && b.when.stage == stage) b.when.lane,
        };
        expect(lanes, {for (var l = 0; l < st.lanes; l++) if (l != st.freeBuilding) l}, reason: 'stage $stage');
      }
    });

    test('city beats: stage-bound, name kinds / buildings / districts of their own stage, reachable counts', () {
      final city = beats.where((b) => StoryTrigger.city.contains(b.when.type)).toList();
      expect(city.length, inInclusiveRange(14, 22));
      for (final b in city) {
        final w = b.when;
        expect(w.isStageBound, isTrue, reason: b.id);
        final c = cfg.city(w.stage - 1)!;
        final st = cfg.stage(w.stage - 1);
        var jobs = c.demandBase;
        for (final x in c.laneWeights) {
          jobs += x * st.cap;
        }
        switch (w.type) {
          case StoryTrigger.problemFirst:
            if (w.key.isNotEmpty) expect(c.kind(w.key), isNotNull, reason: '${b.id}: ${w.key}');
          case StoryTrigger.buildingDone:
            if (w.key.isNotEmpty) expect(c.type(w.key), isNotNull, reason: '${b.id}: ${w.key}');
            expect(w.count, lessThanOrEqualTo(c.parcels.length), reason: b.id);
          case StoryTrigger.districtBought:
            if (w.key.isNotEmpty) expect(c.district(w.key), isNotNull, reason: '${b.id}: ${w.key}');
            expect(w.count, lessThanOrEqualTo(c.districts.length), reason: b.id);
          case StoryTrigger.satisfactionReached:
            expect(w.count, inInclusiveRange(50, 95), reason: b.id);
          case StoryTrigger.cityStars:
            expect(w.count, inInclusiveRange(2, 5), reason: b.id);
          case StoryTrigger.populationReached:
            expect(w.count, inInclusiveRange(c.startPopulation.ceil() + 1, jobs.floor()), reason: b.id);
          case StoryTrigger.housesBuilt:
            expect(w.count, greaterThanOrEqualTo(1), reason: b.id);
        }
      }
      // Every stage has some.
      expect({for (final b in city) b.when.stage}, {1, 2, 3});
    });

    test('the file runs in story order: stage by stage, the finale last', () {
      var stage = 0;
      for (final b in beats) {
        if (!b.when.isStageBound) continue;
        expect(b.when.stage, greaterThanOrEqualTo(stage), reason: b.id);
        stage = b.when.stage;
      }
      for (final id in ['first_gold', 'first_vip', 'first_auto', 'combo_4']) {
        expect(beats.indexOf(beat(id)), lessThan(beats.indexOf(beat('s2_start'))), reason: '$id comes with the first stage');
      }
    });

    test('the parser rejects bad data', () {
      Map<String, dynamic> one(Map<String, dynamic> over) => {
            'beats': [
              {
                'id': 'x',
                'when': {'type': 'firstLaunch'},
                'speaker': 'narrator',
                'titleKey': 't',
                'pageKeys': ['p'],
                ...over,
              }
            ]
          };
      expect(parseStory(one({})).single.id, 'x');
      expect(() => parseStory(one({'speaker': 'dragon'})), throwsFormatException);
      expect(() => parseStory(one({'pageKeys': <String>[]})), throwsFormatException);
      expect(() => parseStory(one({'when': {'type': 'whenever'}})), throwsFormatException);
      expect(() => parseStory(one({'when': {'type': 'built', 'lane': 1}})), throwsFormatException, reason: 'needs a stage');
      expect(() => parseStory(one({'when': {'type': 'cityStars', 'stars': 4}})), throwsFormatException, reason: 'needs a stage');
      final w = parseStory(one({'when': {'type': 'problemFirst', 'stage': 2, 'kind': 'blackout'}})).single.when;
      expect(w.key, 'blackout');
      expect(parseStory(one({'when': {'type': 'cityStars', 'stage': 3, 'stars': 5}})).single.when.count, 5);
      expect(parseStory(one({'when': {'type': 'buildingDone', 'stage': 1}})).single.when.key, '', reason: 'any building');
      expect(parseStory(one({'when': {'type': 'buildingDone', 'stage': 1, 'building': 'school', 'count': 2}})).single.when.key, 'school');
      expect(parseStory(one({'when': {'type': 'satisfactionReached', 'stage': 1, 'min': 70}})).single.when.count, 70);
      expect(parseStory(one({'when': {'type': 'districtBought', 'stage': 2, 'district': 'east'}})).single.when.key, 'east');
      expect(() => parseStory(one({'when': {'type': 'projectBuilt', 'stage': 1}})), throwsFormatException, reason: 'v2 trigger is gone');
      final dup = one({});
      (dup['beats'] as List).add((dup['beats'] as List).first);
      expect(() => parseStory(dup), throwsFormatException);
    });
  });

  group('startup', () {
    test('a brand new game: the intro first, then the greeting of the stage; nothing else', () {
      final e = make();
      expect(e.storyTotal, beats.length);
      expect(e.chronicle, isEmpty);
      expect(e.nextStory()?.id, 'intro');
      expect(e.nextStory()?.id, 'intro', reason: 'asking does not consume');
      expect(drain(e), ['intro', 's1_start']);
      expect(e.nextStory(), isNull);
      expect([for (final b in e.chronicle) b.id], ['intro', 's1_start']);
    });

    test('later stages greet their own stage only (no intro again once it was read)', () {
      final e = make(stage: 1, setup: (s) => s.storySeen.add('intro'));
      expect(drain(e), ['s2_start']);
      final e3 = make(stage: 2, setup: (s) => s.storySeen.add('intro'));
      expect(drain(e3), ['s3_start']);
    });

    test('a beat that was read never comes back', () {
      final e = make(setup: (s) => s.storySeen.addAll(['intro', 's1_start']));
      expect(e.nextStory(), isNull);
      tickFor(e, 10);
      expect(e.nextStory(), isNull);
    });

    test('a save taken before the beat was read re-offers the stage greeting; a built beat that was never read too', () async {
      final a = make(coins: 1e9);
      a.markStorySeen('intro');
      a.buy(1, BuyMode.one);
      expect(a.nextStory()?.id, 's1_start');
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(a.s);
      final b = make(state: await GameSave(cfg, store).load());
      expect(drain(b), ['s1_start', 's1_market']);
    });
  });

  group('triggers fire exactly when expected', () {
    test('built: the purchase that builds the lane, once; the free lane never; upgrades never', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      e.buy(0, BuyMode.ten); // the free bakery: upgrades only (its level beat s1_oven fires, no "built" beat)
      expect(storyIds(events), ['s1_oven']);
      expect(e.buy(1, BuyMode.one), isTrue);
      expect(storyIds(events), ['s1_oven', 's1_market']);
      expect(e.nextStory()?.id, 's1_market', reason: 'the queue is in file order');
      e.buy(1, BuyMode.one);
      e.buy(1, BuyMode.ten);
      expect(storyIds(events), ['s1_oven', 's1_market'], reason: 'only the first purchase builds');
      e.buy(2, BuyMode.ten); // 0 -> the cap also builds
      expect(storyIds(events), ['s1_oven', 's1_market', 's1_well']);
    });

    test('built: the event comes right after BuildingBuilt', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      e.buy(1, BuyMode.one);
      final built = events.indexWhere((x) => x is BuildingBuilt);
      final story = events.indexWhere((x) => x is StoryTriggered);
      expect(built, greaterThanOrEqualTo(0));
      expect(story, greaterThan(built));
    });

    test('level: at the purchase that reaches the level, also when a x10 jumps over it', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      final lvl = beat('s1_oven').when.level;
      while (e.s.levels[0] < lvl - 1) {
        e.buy(0, BuyMode.one);
      }
      expect(e.s.levels[0], lvl - 1);
      expect(storyIds(events), isEmpty);
      e.buy(0, BuyMode.one);
      expect(storyIds(events), ['s1_oven']);
      final jumper = make(coins: 1e12, setup: (s) => s.storySeen.addAll(['intro', 's1_start']));
      final ev2 = record(jumper);
      jumper.buy(0, BuyMode.max);
      expect(storyIds(ev2), contains('s1_oven'));
    });

    test('questsClaimed: on the claim that reaches the count, not before, once', () {
      final e = make();
      drain(e);
      final events = record(e);
      final n = beat('s1_q3').when.count;
      for (var i = 0; i < n; i++) {
        expect(storyIds(events).contains('s1_q3'), isFalse, reason: 'after $i claims');
        final slot = visibleSlots(e).first;
        satisfy(e, e.questView(slot)!);
        e.claimQuest(slot);
      }
      expect(e.s.questsClaimed, n);
      expect(storyIds(events).where((id) => id == 's1_q3'), hasLength(1));
      final claimedAt = events.lastIndexWhere((x) => x is QuestClaimed);
      final storyAt = events.indexWhere((x) => x is StoryTriggered && x.id == 's1_q3');
      expect(storyAt, greaterThan(claimedAt), reason: 'announced right after QuestClaimed');
      final slot = visibleSlots(e).first;
      satisfy(e, e.questView(slot)!);
      e.claimQuest(slot);
      expect(storyIds(events).where((id) => id == 's1_q3'), hasLength(1), reason: 'the next claim does not repeat it');
    });

    test('stageReady: when the stage is ready (with StageReady), never while it is not', () {
      final e = make();
      drain(e);
      final events = record(e);
      claimAllNormal(e);
      expect(storyIds(events), isNot(contains('s1_ready')));
      completeStage(e);
      expect(storyIds(events), contains('s1_ready'));
      expect(events.indexWhere((x) => x is StageReady), lessThan(events.indexWhere((x) => x is StoryTriggered && x.id == 's1_ready')));
    });

    test('stageStart: when the next stage starts (after StageStarted)', () {
      final e = make();
      completeStage(e);
      drain(e);
      final events = record(e);
      e.advanceStage();
      expect(storyIds(events), ['s2_start']);
      expect(events.indexWhere((x) => x is StageStarted), lessThan(events.indexWhere((x) => x is StoryTriggered)));
    });

    test('gameComplete: advancing past the last stage', () {
      final e = make(stage: 2);
      completeStage(e);
      drain(e);
      final events = record(e);
      expect(storyIds(events), isEmpty);
      e.advanceStage();
      expect(storyIds(events), ['finale']);
      expect(events.indexWhere((x) => x is GameCompleted), lessThan(events.indexWhere((x) => x is StoryTriggered)));
      expect(e.nextStory()?.id, 'finale');
    });

    test('firstGold: the first gold coin collected, not when it only appears, not the second', () {
      final e = make();
      drain(e);
      final events = record(e);
      e.spawnGold(1);
      expect(storyIds(events), isEmpty);
      e.collectGold();
      expect(storyIds(events), ['first_gold']);
      e.spawnGold(2);
      e.collectGold();
      expect(storyIds(events), ['first_gold']);
    });

    test('firstVip: the first VIP served', () {
      final e = make();
      drain(e);
      final events = record(e);
      e.customers.add(parkedCustomer(77, 0, vip: true));
      expect(storyIds(events), isEmpty, reason: 'a VIP walking by is not enough');
      e.serveVip(77);
      expect(storyIds(events), ['first_vip']);
      e.customers.add(parkedCustomer(78, 0, vip: true));
      e.serveVip(78);
      expect(storyIds(events), ['first_vip']);
    });

    test('firstAutomation: triggers when auto-collect runs for the first time (not before 3 minutes of play)', () {
      final e = make(setup: (s) {
        s.playSeconds = 200;
        s.levels[0] = 5;
        s.pending[0] = 1000;
      });
      drain(e);
      final events = record(e);
      tickFor(e, 26);
      expect(storyIds(events), ['first_auto']);
    });

    test('firstAutomation: stays closed during the first 3 minutes of play (the first taps come first)', () {
      final e = make(setup: (s) {
        s.playSeconds = 20;
        s.levels[0] = 5;
        s.pending[0] = 1000;
      });
      drain(e);
      final events = record(e);
      tickFor(e, 26);
      expect(storyIds(events), isEmpty);
    });

    test('combo: when the chain reaches the count (a fresh chain restarts, the beat stays once)', () {
      final e = make(setup: (s) => s.levels[0] = 5);
      drain(e);
      final events = record(e);
      final need = beat('combo_4').when.count;
      for (var i = 1; i <= need; i++) {
        e.s.pending[0] = e.incomePerIcon(0) * 2;
        e.collectBuilding(0);
        expect(e.combo, i);
        expect(storyIds(events).contains('combo_4'), i >= need, reason: 'combo $i');
      }
      tickFor(e, cfg.comboWindow + 1);
      for (var i = 0; i < need + 2; i++) {
        e.s.pending[0] = e.incomePerIcon(0) * 2;
        e.collectBuilding(0);
      }
      expect(storyIds(events).where((id) => id == 'combo_4'), hasLength(1));
    });

    test('lifetimeCollected and firstLaunch work on a custom story', () {
      final custom = EconomyConfig(cfg.raw, cfg.stages, story: parseStory({
        'beats': [
          {'id': 'late', 'when': {'type': 'lifetimeCollected', 'count': 3}, 'speaker': 'narrator', 'titleKey': 'a', 'pageKeys': ['b']},
          {'id': 'start', 'when': {'type': 'firstLaunch'}, 'speaker': 'narrator', 'titleKey': 'a', 'pageKeys': ['b']},
        ]
      }));
      final e = makeEngine(custom, setup: (s) => s.levels[0] = 5);
      expect(e.nextStory()?.id, 'start');
      e.markStorySeen('start');
      final events = record(e);
      for (var i = 0; i < 2; i++) {
        e.s.pending[0] = e.incomePerIcon(0);
        e.collectBuilding(0);
      }
      expect(storyIds(events), isEmpty);
      e.s.pending[0] = e.incomePerIcon(0);
      e.collectBuilding(0);
      expect(storyIds(events), ['late']);
      // The count is lifetime: it survives a stage start.
      final other = makeEngine(custom, setup: (s) {
        s.storySeen.add('start');
        s.life.collected = 2;
      });
      other.startStage(1);
      final ev2 = record(other);
      other.s.pending[0] = other.incomePerIcon(0);
      other.collectBuilding(0);
      expect(storyIds(ev2), ['late']);
    });

    test('a story-less config (no story.json) runs fine and offers nothing', () {
      final bare = EconomyConfig(cfg.raw, cfg.stages);
      final e = makeEngine(bare, coins: 1e9);
      expect(e.storyTotal, 0);
      expect(e.nextStory(), isNull);
      expect(e.chronicle, isEmpty);
      e.buy(1, BuyMode.one);
      completeStage(e);
      e.advanceStage();
      e.markStorySeen('intro');
      expect(e.nextStory(), isNull);
      expect(e.achievements, isEmpty);
    });
  });

  group('stages never leak into each other', () {
    test('a whole stage 1 triggers only stage-1 beats and the global ones', () {
      final e = make(coins: 1e12);
      final events = record(e);
      claimAllNormal(e);
      completeStage(e);
      e.buy(1, BuyMode.one);
      e.buy(2, BuyMode.one);
      final ids = storyIds(events);
      expect(ids, isNotEmpty);
      for (final id in ids) {
        final b = beat(id);
        if (b.when.isStageBound) expect(b.when.stage, 1, reason: id);
        expect(b.when.type, isNot(StoryTrigger.gameComplete));
      }
      expect(ids, containsAll(['s1_market', 's1_well', 's1_q3', 's1_ready']));
      expect(ids.any((id) => id.startsWith('s2_') || id.startsWith('s3_') || id == 'finale'), isFalse);
    });

    test('maxing the buildings of stage 1 with money to spare never starts stage 2 or 3 stories', () {
      final e = make(coins: 1e60);
      final events = record(e);
      for (var b = 0; b < e.lanes; b++) {
        e.buy(b, BuyMode.max);
      }
      tickFor(e, 5);
      expect(storyIds(events).where((id) => id.startsWith('s2_') || id.startsWith('s3_')), isEmpty);
    });

    test('forcing the state of a later stage in stage 1 does not trigger its beats', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      e.s.questsClaimed = 9;
      e.s.levels[1] = 30;
      e.evaluateStory();
      expect(storyIds(events).where((id) => id.startsWith('s2_') || id.startsWith('s3_')), isEmpty);
    });

    test('leaving a stage with unread beats keeps them (in order), and the old stage never re-triggers', () {
      final e = make(coins: 1e12);
      claimAllNormal(e);
      completeStage(e);
      // Nothing was read. Advance: stage 1's leftovers come first, then the new stage's greeting.
      e.advanceStage();
      final order = drain(e);
      expect(order.first, 'intro');
      expect(order.indexOf('s1_ready'), lessThan(order.indexOf('s2_start')));
      expect(order.last, 's2_start');
      // Going back to evaluate does not re-trigger a stage left behind.
      final events = record(e);
      e.evaluateStory();
      expect(storyIds(events), isEmpty);
    });

    test('the whole game, played in order, shows every beat of the file exactly once and in file order', () {
      final e = make(coins: 1e60);
      final seen = <String>[];
      final events = record(e);
      seen.addAll(drain(e));
      expect(seen, ['intro', 's1_start']);
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        e.s.coins = 1e60;
        e.spawnGold(0);
        e.collectGold();
        e.customers.add(parkedCustomer(5000 + stage, 0, vip: true));
        e.serveVip(5000 + stage);
        if (stage == 0) {
          e.s.pending[0] = 100;
          tickFor(e, 26);
        }
        for (var i = 0; i < 4; i++) {
          e.s.pending[0] = e.incomePerIcon(0) * 2;
          e.collectBuilding(0);
        }
        for (var b = 0; b < e.lanes; b++) {
          e.buy(b, BuyMode.max);
        }
        playCity(e);
        completeStage(e);
        seen.addAll(drain(e));
        e.advanceStage();
        seen.addAll(drain(e));
      }
      expect(seen, [for (final b in beats) b.id], reason: 'every beat once, in file order');
      final announced = storyIds(events);
      expect(announced.toSet().length, announced.length, reason: 'each beat is announced once per session');
      expect(announced.toSet(), {for (final b in beats.skip(2)) b.id}, reason: 'all but the two announced at startup');
      expect([for (final b in e.chronicle) b.id], [for (final b in beats) b.id]);
      expect(e.chronicle.length, e.storyTotal);
      expect(e.nextStory(), isNull);
    });
  });

  group('once per session, order, chronicle', () {
    test('StoryTriggered is emitted once per beat, even when the same state is evaluated again and again', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      e.buy(1, BuyMode.one);
      for (var i = 0; i < 5; i++) {
        e.evaluateStory();
        e.buy(1, BuyMode.one);
        tickFor(e, 1);
      }
      expect(storyIds(events), ['s1_market']);
    });

    test('an unread beat stays offered, is not announced twice and goes away when marked seen', () {
      final e = make(coins: 1e12);
      drain(e);
      final events = record(e);
      e.buy(1, BuyMode.one);
      e.buy(1, BuyMode.one);
      e.buy(2, BuyMode.one);
      expect(storyIds(events), ['s1_market', 's1_well']);
      expect(e.nextStory()?.id, 's1_market');
      e.markStorySeen('s1_market');
      expect(e.nextStory()?.id, 's1_well');
      e.markStorySeen('s1_well');
      expect(e.nextStory(), isNull);
      e.markStorySeen('s1_well');
      expect(e.nextStory(), isNull);
      expect(storyIds(events), ['s1_market', 's1_well']);
    });

    test('nextStory follows the file order, whatever order the beats triggered in', () {
      final e = make(coins: 1e12);
      drain(e);
      e.buy(2, BuyMode.one); // s1_well first...
      e.buy(1, BuyMode.one); // ...then s1_market
      expect(beats.indexOf(beat('s1_market')), lessThan(beats.indexOf(beat('s1_well'))));
      expect(drain(e), ['s1_market', 's1_well']);
    });

    test('several beats triggered by one action are all announced and shown in file order', () {
      final e = make();
      drain(e);
      final events = record(e);
      e.s.levels[1] = 3;
      e.s.levels[2] = 3;
      e.s.questsClaimed = 3;
      e.evaluateStory();
      expect(storyIds(events), ['s1_market', 's1_hub', 's1_q3', 's1_well']);
      expect(drain(e), ['s1_market', 's1_hub', 's1_q3', 's1_well']);
    });

    test('chronicle lists the read beats in file order, whatever order they were read in; unknown ids are ignored', () {
      final e = make(coins: 1e12);
      expect(e.chronicle, isEmpty);
      e.buy(2, BuyMode.one);
      e.buy(1, BuyMode.one);
      e.markStorySeen('s1_well');
      e.markStorySeen('s1_market');
      e.markStorySeen('no_such_beat');
      e.markStorySeen('intro');
      expect([for (final b in e.chronicle) b.id], ['intro', 's1_market', 's1_well']);
      expect(e.s.storySeen, containsAll(['intro', 's1_market', 's1_well']));
      expect(e.s.storySeen.contains('no_such_beat'), isFalse);
      expect(e.storyTotal, beats.length);
    });

    test('markStorySeen tells the listeners (the chronicle changed)', () {
      final e = make();
      var n = 0;
      e.addListener(() => n++);
      e.markStorySeen('intro');
      expect(n, 1);
      e.markStorySeen('intro');
      expect(n, 1, reason: 'nothing changed');
    });
  });

  group('story in the save', () {
    Future<GameState> roundTrip(GameState s) async {
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(s);
      return GameSave(cfg, store).load();
    }

    test('read beats round trip; the new session does not offer them again', () async {
      final a = make(coins: 1e12);
      a.buy(1, BuyMode.one);
      drain(a);
      expect(a.s.storySeen, containsAll(['intro', 's1_start', 's1_market']));
      final loaded = await roundTrip(a.s);
      expect(loaded.storySeen, a.s.storySeen);
      final b = make(state: loaded);
      expect(b.nextStory(), isNull);
      expect([for (final x in b.chronicle) x.id], [for (final x in a.chronicle) x.id]);
      // And it is still silent after more play.
      final events = record(b);
      b.buy(1, BuyMode.one);
      expect(storyIds(events), isEmpty);
      b.buy(2, BuyMode.one);
      expect(storyIds(events), ['s1_well']);
    });

    test('an old save (no story data) keeps the player out of the earlier chapters: they are already in the chronicle', () async {
      final s = GameState(cfg, stage: 1);
      s.stats
        ..collected = 40
        ..vipServed = 2
        ..goldCollected = 1
        ..bestCombo = 5;
      s.levels[0] = 20;
      s.levels[1] = 5;
      s.levels[2] = 3;
      s.questsClaimed = 4;
      final old = s.toJson()
        ..remove('life')
        ..remove('seen')
        ..remove('ach')
        ..remove('lpd');
      final store = MemorySaveStore()..data = json.encode(old);
      final e = make(state: await GameSave(cfg, store).load());
      final chronicle = {for (final b in e.chronicle) b.id};
      // Everything of stage 1 and what stage 2 already shows is "read"...
      for (final b in beats.where((b) => b.when.isStageBound && b.when.stage == 1)) {
        expect(chronicle, contains(b.id));
      }
      expect(chronicle, containsAll(['s2_hospital', 's2_school', 's2_library', 'first_gold', 'first_vip', 'first_auto', 'combo_4']));
      expect(chronicle, isNot(contains('s2_bank')), reason: 'not built yet');
      expect(chronicle, isNot(contains('s2_q6')), reason: 'only 4 quests claimed');
      expect(chronicle, isNot(contains('s2_start')), reason: 'they still meet the guide of their stage');
      expect(chronicle, isNot(contains('intro')));
      // ...and the player is offered the introduction and the guide, once.
      expect(drain(e), ['intro', 's2_start']);
      expect(e.s.legacyStoryBackfill, isFalse);
      // The backfill is saved: the next session is silent.
      final again = make(state: await roundTrip(e.s));
      expect(again.nextStory(), isNull);
      // New progress still triggers normally.
      final events = record(again);
      again.s.coins = 1e12;
      again.buy(3, BuyMode.one);
      expect(storyIds(events), ['s2_bank']);
    });
  });
}
