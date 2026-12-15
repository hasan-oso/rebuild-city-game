
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg(graph: false);

  group('generateStageQuests', () {
    test('18-34 normal quests per stage (the scenario), only the last entry is the final quest', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final qs = generateStageQuests(cfg, stage);
        expect(qs.length - 1, inInclusiveRange(18, 34), reason: 'stage ${stage + 1}');
        expect(qs.last.isFinal, isTrue);
        expect(qs.take(qs.length - 1).any((q) => q.isFinal), isFalse);
        expect(qs.length - 1, cfg.stage(stage).quests.length);
      }
    });

    test('normal quests have positive targets, upgrade quests stay inside the stage', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final st = cfg.stage(stage);
        for (final q in generateStageQuests(cfg, stage)) {
          if (q.isFinal) continue;
          expect(q.target, greaterThan(0));
          if (q.type == QuestType.upgrade) {
            expect(q.building, inInclusiveRange(0, st.lanes - 1));
            expect(q.target, inInclusiveRange(1, st.cap));
          } else {
            expect(q.building, -1);
          }
        }
      }
    });

    test('every stage uses its own mix of quest types and numbers; all quest types are used somewhere', () {
      final types = <QuestType>{};
      final signatures = <String>{};
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final qs = generateStageQuests(cfg, stage);
        types.addAll(qs.map((q) => q.type));
        signatures.add(qs.map((q) => '${q.type.name}${q.building}:${q.target}').join('|'));
      }
      expect(signatures.length, cfg.stageCount);
      expect(types, containsAll(QuestType.values));
    });

    test('generation is deterministic', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        expectSameQuests(generateStageQuests(cfg, stage), generateStageQuests(cfg, stage));
      }
    });

    test('the final quest asks for every building of the stage at the stage cap AND the city objectives', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage);
        final rules = e.rules;
        final fin = e.stageQuests.last;
        final slot = QuestSlotState(e.stageQuests.length - 1, 0);
        final goals = rules.finalGoals.length;
        expect(goals, greaterThanOrEqualTo(3), reason: 'satisfaction, population, buildings');
        expect(rules.target(fin, e.s), e.lanes + goals);
        expect(rules.progress(fin, slot, e.s), 0);
        for (var b = 0; b < e.lanes; b++) {
          e.s.levels[b] = e.cap - 1;
        }
        expect(rules.progress(fin, slot, e.s), 0, reason: 'cap-1 is not the cap');
        for (var b = 0; b < e.lanes; b++) {
          expect(rules.isDone(fin, slot, e.s), isFalse);
          e.s.levels[b] = e.cap;
          expect(rules.progress(fin, slot, e.s), b + 1);
        }
        expect(rules.isDone(fin, slot, e.s), isFalse, reason: 'the city objectives are open');
        for (final g in rules.finalGoals) {
          forceGoal(e, g);
        }
        makeContent(e);
        for (final g in rules.finalGoals.where((g) => g.type == GoalType.satisfaction)) {
          e.s.city.held[g.min] = g.seconds.toDouble();
        }
        expect(rules.progress(fin, slot, e.s), e.lanes + goals);
        expect(rules.isDone(fin, slot, e.s), isTrue);
      }
    });
  });

  group('slots', () {
    test('three slots at the start, filled with the first normal quests in order', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage);
        expect(visibleSlots(e), [0, 1, 2]);
        expect([for (final i in visibleSlots(e)) e.s.slots[i]!.index], [0, 1, 2]);
        expect(e.s.questsHandedOut, 3);
        expect(e.s.questsClaimed, 0);
        expect(e.finalQuestLocked, isTrue);
        for (final i in visibleSlots(e)) {
          final v = e.questView(i)!;
          expect(v.def, same(e.stageQuests[v.slot]));
          expect(v.progress, lessThanOrEqualTo(v.target));
        }
      }
    });

    test('claiming an unfinished quest gives nothing and changes nothing', () {
      final e = makeEngine(cfg);
      final events = record(e);
      final coins = e.s.coins;
      final v = e.questView(0)!;
      expect(v.done, isFalse);
      expect(e.claimQuest(0), 0);
      expect(e.s.coins, coins);
      expect(e.s.questsClaimed, 0);
      expect(e.s.slots[0], isNotNull);
      expect(e.claimQuest(0, rewardMult: 2), 0);
      expect(events.whereType<QuestClaimed>(), isEmpty);
    });

    test('claiming a done quest pays the reward and hands out the next quest in that slot', () {
      final e = makeEngine(cfg);
      final events = record(e);
      satisfy(e, e.questView(1)!);
      final v = e.questView(1)!;
      expect(v.done, isTrue);
      final coins = e.s.coins;
      final total = e.s.totalEarned;
      expect(e.claimQuest(1), v.reward);
      expect(e.s.coins, near(coins + v.reward));
      expect(e.s.totalEarned, near(total + v.reward), reason: 'rewards count as earned');
      expect(e.s.questsClaimed, 1);
      expect(e.s.questsHandedOut, 4);
      expect(e.s.slots[1]!.index, 3, reason: 'the next quest takes the freed slot');
      expect(e.s.slots[0]!.index, 0);
      expect(e.s.slots[2]!.index, 2);
      expect(events.whereType<QuestClaimed>().single.slot, 1);
      expect(e.claimQuest(1), 0, reason: 'the new quest is not done');
    });

    test('quest rewards are fixed in config; invariant to 10 building upgrades; doubled by ad', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage, setup: (s) => buildAll(s, 1));
        final v = e.questView(0)!;
        final fixedReward = v.def.reward;
        expect(fixedReward, greaterThan(0), reason: 'stage $stage quest 0 has fixed reward');
        expect(v.reward, fixedReward, reason: 'card displays config reward');
        satisfy(e, v);
        expect(e.questView(0)!.done, isTrue);

        // Upgrade buildings 10 times: reward must not change!
        for (var i = 0; i < 10; i++) {
          e.s.levels[0] += 5;
          expect(e.questView(0)!.reward, fixedReward, reason: 'reward unchanged after upgrade $i');
        }

        final coins = e.s.coins;
        final claimed = e.claimQuest(0, rewardMult: 2);
        expect(claimed, 2 * fixedReward);
        expect(e.s.coins, near(coins + 2 * fixedReward));
      }

      // Data validator: every quest in stage1..3 config has reward > 0
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final sc = cfg.stage(stage);
        for (var i = 0; i < sc.quests.length; i++) {
          expect(sc.quests[i].reward, greaterThan(0), reason: 'stage $stage quest $i reward > 0');
        }
      }
    });

    test('relative quests (collect, vip, gold) count from the moment they were handed out', () {
      final e = makeEngine(cfg, coins: 1e12, setup: (s) {
        buildAll(s, 5);
        s.stats.collected = 7;
        s.stats.goldCollected = 3;
        s.stats.vipServed = 2;
      });
      e.stageQuests.clear();
      e.stageQuests.addAll([
        const QuestDef(QuestType.collect, 3),
        const QuestDef(QuestType.gold, 1),
        const QuestDef(QuestType.vip, 1),
        const QuestDef(QuestType.finalStage, 0),
      ]);
      for (var i = 0; i < kQuestSlots; i++) {
        e.s.slots[i] = null;
      }
      e.s.questsHandedOut = 0;
      e.s.questsClaimed = 0;
      e.s.finalHandedOut = false;
      e.tick(0.1);
      e.s.slots[0] = QuestSlotState(0, e.rules.statFor(QuestType.collect, e.s));
      e.s.slots[1] = QuestSlotState(1, e.rules.statFor(QuestType.gold, e.s));
      e.s.slots[2] = QuestSlotState(2, e.rules.statFor(QuestType.vip, e.s));
      for (var i = 0; i < 3; i++) {
        expect(e.questView(i)!.progress, 0, reason: 'old stats before the quest appeared do not count');
        expect(e.questView(i)!.done, isFalse);
      }
      // Real actions advance them.
      for (var k = 0; k < 3; k++) {
        e.s.pending[0] = e.incomePerIcon(0);
        e.collectBuilding(0);
      }
      expect(e.questView(0)!.progress, 3);
      expect(e.questView(0)!.done, isTrue);
      e.spawnGold(0);
      e.collectGold();
      expect(e.questView(1)!.done, isTrue);
      e.customers.add(parkedCustomer(77, 0, vip: true));
      e.serveVip(77);
      expect(e.questView(2)!.done, isTrue);
      expect(e.s.stats.goldCollected, 4);
    });

    test('combo quests track the best combo since they appeared', () {
      final e = makeEngine(cfg, stage: 2, setup: (s) {
        buildAll(s, 5);
        s.stats.bestCombo = 4;
      });
      final idx = e.stageQuests.indexWhere((q) => q.type == QuestType.combo);
      expect(idx, greaterThanOrEqualTo(0));
      final target = e.stageQuests[idx].target.round();
      expect(target, lessThanOrEqualTo(e.lanes), reason: 'reachable with one tap per building');
      // Put the quest into slot 0 (a better combo from before must not count).
      e.s.slots[0] = QuestSlotState(idx, 0);
      expect(e.questView(0)!.progress, 0);
      expect(e.questView(0)!.done, isFalse);
      for (var i = 0; i < target; i++) {
        expect(e.questView(0)!.done, isFalse);
        e.s.pending[i] = e.incomePerIcon(i);
        e.collectBuilding(i);
        expect(e.questView(0)!.progress, i + 1);
      }
      expect(e.questView(0)!.done, isTrue);
      expect(e.s.slots[0]!.best, target);
      // A later, shorter chain does not lower it.
      tickFor(e, cfg.comboWindow + 0.5);
      e.s.pending[0] = e.incomePerIcon(0);
      e.collectBuilding(0);
      expect(e.combo, 1);
      expect(e.questView(0)!.progress, target);
    });

    test('QuestReady is announced once when a quest becomes done', () {
      final e = makeEngine(cfg);
      final events = record(e);
      tickFor(e, 1);
      expect(events.whereType<QuestReady>(), isEmpty);
      satisfy(e, e.questView(0)!);
      tickFor(e, 1);
      tickFor(e, 1);
      expect(events.whereType<QuestReady>().map((q) => q.slot), [0]);
    });
  });

  group('final quest, stageReady and advanceStage', () {
    test('appears only after every normal quest is claimed; each normal quest is handed out exactly once', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg, stage: stage);
        final order = claimAllNormal(e);
        expect(order.toSet().length, order.length, reason: 'no quest handed out twice');
        expect(order.toSet(), {for (var i = 0; i < e.stageQuests.length - 1; i++) i});
        // Now the final quest is out, alone.
        expect(e.s.finalHandedOut, isTrue);
        expect(e.finalQuestLocked, isFalse);
        final vis = visibleSlots(e);
        expect(vis, hasLength(1));
        expect(e.questView(vis.single)!.def.isFinal, isTrue);
        expect(e.questView(vis.single)!.done, isFalse);
      }
    });

    test('maxing every building does nothing while normal quests are unclaimed; then the final quest completes the stage', () {
      final e = makeEngine(cfg, coins: 1e60);
      final events = record(e);
      for (var b = 0; b < e.lanes; b++) {
        e.buy(b, BuyMode.max);
      }
      expect(e.allAtCap, isTrue);
      tickFor(e, 2);
      expect(e.stageReady, isFalse, reason: 'the final quest is not out yet');
      expect(events.whereType<StageReady>(), isEmpty);
      claimAllNormal(e);
      expect(e.stageReady, isFalse, reason: 'not detected until the next check');
      tickFor(e, 1);
      expect(e.stageReady, isFalse, reason: 'the city objectives of the final quest are still open');
      satisfy(e, e.questView(visibleSlots(e).single)!);
      expect(e.stageReady, isFalse, reason: 'not detected until the next check');
      tickFor(e, 1);
      expect(e.stageReady, isTrue);
      tickFor(e, 5);
      expect(events.whereType<StageReady>(), hasLength(1), reason: 'announced once');
    });

    test('the final quest is not done until the LAST building reaches the cap', () {
      final e = makeEngine(cfg, stage: 1, coins: 1e60);
      claimAllNormal(e);
      e.disaster.stageClimacticResolved = true;
      final slot = visibleSlots(e).single;
      final goals = e.rules.finalGoals;
      for (final g in goals) {
        forceGoal(e, g);
      }
      for (var b = 0; b < e.lanes - 1; b++) {
        e.buy(b, BuyMode.max);
        makeContent(e);
        tickFor(e, 1);
        expect(e.stageReady, isFalse);
        expect(e.questView(slot)!.done, isFalse);
        expect(e.questView(slot)!.progress, goals.length + b + 1, reason: 'every city objective is met');
      }
      e.buy(e.lanes - 1, BuyMode.max);
      expect(e.stageReady, isTrue, reason: 'buying the last level notices it immediately');
      expect(e.questView(slot)!.done, isTrue);
    });

    test('StageReady fires, but NOTHING advances by itself (not even after claiming the final reward)', () {
      final e = makeEngine(cfg);
      final events = record(e);
      completeStage(e);
      expect(events.whereType<StageReady>(), hasLength(1));
      final slot = visibleSlots(e).single;
      final reward = e.questView(slot)!.reward;
      final coins = e.s.coins;
      expect(e.claimQuest(slot), reward);
      expect(e.s.coins, near(coins + reward));
      expect(visibleSlots(e), isEmpty);
      tickFor(e, 60);
      expect(e.stage, 0);
      expect(e.stageReady, isTrue);
      expect(e.cap, cfg.stage(0).cap);
      expect(e.s.levels.length, 3);
      expect(events.whereType<StageStarted>(), isEmpty);
      expect(events.whereType<GameCompleted>(), isEmpty);
      expect(e.s.gameCompleted, isFalse);
    });

    test('advanceStage does nothing before the stage is ready', () {
      final e = makeEngine(cfg, coins: 1e9);
      final events = record(e);
      e.advanceStage();
      expect(e.stage, 0);
      claimAllNormal(e);
      e.advanceStage();
      expect(e.stage, 0);
      expect(events.whereType<StageStarted>(), isEmpty);
    });

    test('advanceStage starts the next stage from zero: coins, levels, quests, stats, automation, customers', () {
      for (var stage = 0; stage < cfg.stageCount - 1; stage++) {
        final e = makeEngine(cfg, stage: stage, seed: 5);
        final events = record(e);
        e.s.coins = 1e60;
        e.assignManager('baker', e.stageCfg.freeBuilding);
        e.s.coins = 1e60;
        tickFor(e, 30);
        e.collectBuilding(e.stageCfg.freeBuilding);
        completeStage(e);
        final oldCap = e.cap;
        expect(e.allAtCap, isTrue);
        e.advanceStage();

        final next = cfg.stage(stage + 1);
        expect(e.stage, stage + 1);
        expect(e.cap, next.cap);
        expect(e.cap, greaterThanOrEqualTo(oldCap), reason: 'stages 1 and 2 both use ten big levels');
        expect(e.lanes, next.lanes);
        expect(e.stageCfg, same(next));
        expect(e.stageReady, isFalse);
        expect(e.s.coins, next.startCoins);
        expect(e.s.totalEarned, 0);
        expect(e.s.levels, [for (var b = 0; b < next.lanes; b++) b == next.freeBuilding ? 1 : 0]);
        expect(e.s.pending, everyElement(0));
        expect(e.s.assignedManagers.length, next.lanes);
        expect(e.s.assignedManagers.any((a) => a != null), isFalse);
        expect(e.s.stats.collected, 0);
        expect(e.s.stats.bestCombo, 0);
        expect(e.customers, isEmpty);
        expect(e.combo, 0);
        expect(e.s.questsClaimed, 0);
        expect(e.s.questsHandedOut, 3);
        expect(e.s.finalHandedOut, isFalse);
        expect(visibleSlots(e), [0, 1, 2]);
        expectSameQuests(e.stageQuests, generateStageQuests(cfg, stage + 1));
        expect(e.finalQuestLocked, isTrue);
        expect(events.whereType<StageStarted>().single.stage, stage + 1);
        expect(e.s.gameCompleted, isFalse);
        // And the new stage is playable.
        tickFor(e, 20);
        expect(e.customers.every((c) => c.lane < next.lanes), isTrue);
      }
    });

    test('on the last stage advanceStage completes the game; play continues on the last map without quests', () {
      final e = makeEngine(cfg, stage: 2, coins: 1e9);
      expect(e.isLastStage, isTrue);
      final events = record(e);
      completeStage(e);
      expect(e.stageReady, isTrue);
      e.advanceStage();
      expect(e.s.gameCompleted, isTrue);
      expect(e.gameCompleted, isTrue);
      expect(events.whereType<GameCompleted>(), hasLength(1));
      expect(events.whereType<StageStarted>(), isEmpty);
      expect(e.stage, 2);
      expect(e.stageReady, isFalse);
      expect(visibleSlots(e), isEmpty);
      expect(e.finalQuestLocked, isFalse);
      // Still a game: customers walk, piles fill, bubbles pay, upgrades are capped.
      tickFor(e, 40);
      expect(e.pending(0), greaterThan(0));
      final coins = e.s.coins;
      expect(e.collectBuilding(0), greaterThan(0));
      expect(e.s.coins, greaterThan(coins));
      expect(visibleSlots(e), isEmpty);
      expect(e.buy(0, BuyMode.one), isFalse);
      e.advanceStage();
      expect(events.whereType<GameCompleted>(), hasLength(1), reason: 'completing twice does nothing');
    });

    test('the whole game: every stage can be completed in order, each from zero', () {
      final e = makeEngine(cfg, seed: 9);
      final events = record(e);
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        expect(e.stage, stage);
        expect(e.s.coins, cfg.stage(stage).startCoins);
        expect(e.s.levels.where((l) => l > 0), hasLength(1));
        e.s.coins += 1e60;
        completeStage(e);
        e.advanceStage();
      }
      expect(e.s.gameCompleted, isTrue);
      expect(events.whereType<StageReady>(), hasLength(cfg.stageCount));
      expect(events.whereType<StageStarted>().map((s) => s.stage), [1, 2]);
      expect(events.whereType<GameCompleted>(), hasLength(1));
    });

    test('startStage(n) gives the same start state as advancing there (used by tests and screenshots)', () {
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        final e = makeEngine(cfg);
        final events = record(e);
        e.startStage(stage);
        final fresh = makeEngine(cfg, stage: stage);
        expect(e.stage, stage);
        expect(e.s.levels, fresh.s.levels);
        expect(e.s.coins, fresh.s.coins);
        expectSameQuests(e.stageQuests, fresh.stageQuests);
        expect(events.whereType<StageStarted>().single.stage, stage);
      }
    });
  });
}
