// Lifetime achievements: data sanity, progress, AchievementReady once, claim once, reward scaling, save.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/achievements.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

List<String> readyIds(List<GameEvent> events) => [for (final e in events.whereType<AchievementReady>()) e.id];

void main() {
  final cfg = loadCfg(graph: false);
  final arb = json.decode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
  final defs = cfg.achievements;

  AchievementView view(GameEngine e, String id) => e.achievements.firstWhere((a) => a.id == id);
  AchievementDef def(String id) => defs.firstWhere((a) => a.id == id);

  /// One more building bubble, collected with a fresh combo.
  void collectOne(GameEngine e) {
    e.s.pending[0] = e.incomePerIcon(0);
    e.collectBuilding(0);
  }

  group('achievements.json', () {
    test('a dozen and a half achievements with unique ids, valid stats and icons, ARB texts', () {
      expect(defs.length, inInclusiveRange(26, 34));
      expect({for (final a in defs) a.id}.length, defs.length);
      for (final a in defs) {
        expect(kAchievementStats, contains(a.stat), reason: a.id);
        expect(kAchievementIcons, contains(a.icon), reason: a.id);
        expect(a.target, greaterThan(0), reason: a.id);
        expect(a.rewardMinutes, greaterThan(0), reason: a.id);
        expect(a.nameKey, 'achName_${a.id}');
        expect(a.descKey, 'achDesc_${a.id}');
        for (final k in [a.nameKey, a.descKey]) {
          expect(arb[k], isA<String>(), reason: 'missing ARB key $k');
          expect((arb[k] as String).trim(), isNotEmpty);
        }
      }
    });

    test('it covers what the story promises: bubbles, VIPs, gold, combos, stages, buildings, upgrades, days', () {
      List<int> targets(String stat) => [for (final a in defs) if (a.stat == stat) a.target];
      expect(targets('collected'), [50, 500, 5000]);
      expect(targets('vipServed'), [3, 25]);
      expect(targets('goldCollected'), [5, 30]);
      expect(targets('bestCombo'), [4, 8]);
      expect(targets('stagesCompleted'), [1, 2, 3]);
      expect(targets('buildingsBuilt'), [12]);
      expect(targets('upgrades'), [100, 1000]);
      expect(targets('daysPlayed'), [3, 7]);
      // The city.
      expect(targets('housesBuilt'), [5, 30]);
      expect(targets('problemsSolved'), [5, 40]);
      expect(targets('maxPopulation'), [300]);
      expect(targets('maxStars'), [5]);
      expect(targets('cityBuilt'), [10, 60]);
      expect(targets('districtsBought'), [1, 8]);
      expect(targets('maxSatisfaction'), [80, 95]);
      final icons = {for (final a in defs) a.icon};
      expect(icons.length, greaterThanOrEqualTo(4), reason: 'a bit of variety in the trophy room');
    });

    test('tougher goals of the same kind pay more', () {
      for (final stat in kAchievementStats) {
        final same = defs.where((a) => a.stat == stat).toList();
        for (var i = 1; i < same.length; i++) {
          expect(same[i].target, greaterThan(same[i - 1].target), reason: stat);
          expect(same[i].rewardMinutes, greaterThan(same[i - 1].rewardMinutes), reason: stat);
        }
      }
    });

    test('the parser rejects bad data', () {
      Map<String, dynamic> one(Map<String, dynamic> over) => {
            'achievements': [
              {
                'id': 'x',
                'nameKey': 'n',
                'descKey': 'd',
                'icon': 'star',
                'stat': 'collected',
                'target': 5,
                'rewardMinutes': 1,
                ...over,
              }
            ]
          };
      expect(parseAchievements(one({})).single.id, 'x');
      expect(() => parseAchievements(one({'stat': 'cookies'})), throwsFormatException);
      expect(() => parseAchievements(one({'icon': 'crown'})), throwsFormatException);
      expect(() => parseAchievements(one({'target': 0})), throwsFormatException);
      final dup = one({});
      (dup['achievements'] as List).add((dup['achievements'] as List).first);
      expect(() => parseAchievements(dup), throwsFormatException);
    });
  });

  group('progress', () {
    test('views follow the file order and the lifetime counters, progress is capped at the target', () {
      final e = makeEngine(cfg);
      expect(e.achievements.map((a) => a.id), defs.map((a) => a.id));
      expect(e.achievementsClaimable, 0);
      for (final a in e.achievements) {
        expect(a.done, isFalse, reason: a.id);
        expect(a.claimed, isFalse);
        expect(a.progress, lessThan(a.target));
        expect(a.fraction, lessThan(1));
      }
      expect(view(e, 'build12').progress, 1, reason: 'the free bakery');
      expect(view(e, 'collect50').nameKey, 'achName_collect50');
      expect(view(e, 'collect50').descKey, 'achDesc_collect50');
      expect(view(e, 'collect50').icon, def('collect50').icon);
      e.s.life
        ..collected = 20
        ..vipServed = 1
        ..goldCollected = 2
        ..bestCombo = 3
        ..upgrades = 60
        ..daysPlayed = 2
        ..stagesCompleted = 1;
      expect(view(e, 'collect50').progress, 20);
      expect(view(e, 'collect500').progress, 20);
      expect(view(e, 'vip3').progress, 1);
      expect(view(e, 'gold5').progress, 2);
      expect(view(e, 'combo4').progress, 3);
      expect(view(e, 'upgrade100').progress, 60);
      expect(view(e, 'days3').progress, 2);
      expect(view(e, 'stage1').done, isTrue);
      expect(view(e, 'stage2').progress, 1);
      expect(view(e, 'stage1').fraction, 1);
      expect(view(e, 'collect50').fraction, closeTo(0.4, 1e-12));
      e.s.life.collected = 9999;
      expect(view(e, 'collect50').progress, 50, reason: 'capped');
      expect(view(e, 'collect5000').progress, 5000);
      expect(view(e, 'collect5000').done, isTrue);
    });

    test('every stat is fed by play: bubbles, VIPs, gold, combo, upgrades, stages, buildings, days', () {
      final e = makeEngine(cfg, coins: 1e60);
      for (var i = 0; i < 5; i++) {
        collectOne(e);
      }
      e.customers.add(parkedCustomer(1, 0, vip: true));
      e.serveVip(1);
      e.spawnGold(0);
      e.collectGold();
      e.buy(0, BuyMode.ten);
      e.buy(1, BuyMode.one);
      e.noteDay(DateTime(2026, 1, 1));
      expect(view(e, 'collect50').progress, 5);
      expect(view(e, 'vip3').progress, 1);
      expect(view(e, 'gold5').progress, 1);
      expect(view(e, 'combo4').done, isTrue, reason: 'the chain of 7 bubbles');
      expect(view(e, 'upgrade100').progress, e.cap); // cap - 1 levels of the free lane + the other lane's build
      expect(view(e, 'build12').progress, 2);
      expect(view(e, 'days3').progress, 1);
      completeStage(e);
      e.advanceStage();
      expect(view(e, 'stage1').done, isTrue);
      expect(view(e, 'stage2').done, isFalse);
    });

    test('a whole game finishes the building, stage and combo achievements', () {
      final e = makeEngine(cfg, coins: 1e60);
      for (var stage = 0; stage < cfg.stageCount; stage++) {
        e.s.coins = 1e60;
        for (var b = 0; b < e.lanes; b++) {
          e.buy(b, BuyMode.one);
        }
        completeStage(e);
        e.advanceStage();
      }
      for (final id in ['stage1', 'stage2', 'stage3', 'build12']) {
        expect(view(e, id).done, isTrue, reason: id);
      }
    });
  });

  group('AchievementReady', () {
    test('emitted once, by the action that reaches the target', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 5;
        s.life.collected = 48;
      });
      final events = record(e);
      collectOne(e);
      expect(readyIds(events), isEmpty, reason: '49 of 50');
      expect(view(e, 'collect50').done, isFalse);
      tickFor(e, cfg.comboWindow + 1);
      collectOne(e);
      expect(readyIds(events), ['collect50']);
      expect(view(e, 'collect50').done, isTrue);
      for (var i = 0; i < 5; i++) {
        collectOne(e);
      }
      expect(readyIds(events).where((id) => id == 'collect50'), hasLength(1), reason: 'never again');
      expect(readyIds(events), ['collect50', 'combo4'], reason: 'the chain of 5 reached combo 4 on its own');
    });

    test('several at once are each announced; a big jump does not skip the small ones', () {
      final e = makeEngine(cfg, coins: 1e60);
      final events = record(e);
      e.s.life.upgrades = 998;
      e.buy(0, BuyMode.ten); // 998 + 10 -> crosses 100 and 1000
      expect(readyIds(events), containsAll(['upgrade100', 'upgrade1000']));
      expect(readyIds(events).toSet().length, readyIds(events).length);
    });

    test('days, stages and automation-free counters announce too', () {
      final e = makeEngine(cfg);
      final events = record(e);
      e.noteDay(DateTime(2026, 6, 1));
      e.noteDay(DateTime(2026, 6, 2));
      expect(readyIds(events), isEmpty);
      e.noteDay(DateTime(2026, 6, 3));
      expect(readyIds(events), ['days3']);
      e.noteDay(DateTime(2026, 6, 3));
      expect(readyIds(events), ['days3']);
      completeStage(e);
      final city = readyIds(events).toSet().difference({'days3'});
      for (final id in city) {
        final stat = defs.firstWhere((a) => a.id == id).stat;
        expect(['maxStars', 'maxSatisfaction', 'districtsBought', 'cityBuilt', 'housesBuilt', 'maxPopulation'], contains(stat),
            reason: 'finishing the stage made the city great ($id)');
      }
      e.advanceStage();
      expect(readyIds(events).where((id) => !city.contains(id)), ['days3', 'stage1']);
      expect(events.indexWhere((x) => x is StageStarted), lessThan(events.indexWhere((x) => x is AchievementReady && x.id == 'stage1')));
    });

    test('done before the game loads: no event (nobody listens yet), but it is claimable', () {
      final e = makeEngine(cfg, setup: (s) => s.life.collected = 60);
      expect(view(e, 'collect50').done, isTrue);
      expect(e.achievementsClaimable, 1);
      final events = record(e);
      collectOne(e);
      expect(readyIds(events), isEmpty, reason: 'it was already done');
    });

    test('claiming and keeping on playing never repeats the announcement', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 5;
        s.life.collected = 49;
      });
      final events = record(e);
      collectOne(e);
      expect(readyIds(events), ['collect50']);
      expect(e.claimAchievement('collect50'), greaterThan(0));
      tickFor(e, cfg.comboWindow + 1);
      collectOne(e);
      expect(readyIds(events), ['collect50']);
    });
  });

  group('claiming', () {
    test('pays the configured rewardCoins (capped at rewardMinutes of income) once, counted as earned', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 20;
        s.life.vipServed = 3;
      });
      final a = def('vip3');
      final byIncome = math.max(cfg.questMinReward, e.eco.nominalRate(e.s) * 60 * a.rewardMinutes);
      final expected = math.min(a.rewardCoins, byIncome);
      expect(view(e, 'vip3').reward, near(expected));
      final coins = e.s.coins;
      final total = e.s.totalEarned;
      final got = e.claimAchievement('vip3');
      expect(got, near(expected));
      expect(e.s.coins, near(coins + got));
      expect(e.s.totalEarned, near(total + got));
      expect(view(e, 'vip3').claimed, isTrue);
      expect(view(e, 'vip3').done, isTrue);
      expect(e.s.claimedAchievements, {'vip3'});
      expect(e.achievementsClaimable, 0);
      expect(e.claimAchievement('vip3'), 0, reason: 'only once');
      expect(e.s.coins, near(coins + got));
    });

    test('not done, unknown or already claimed: nothing is paid', () {
      final e = makeEngine(cfg, setup: (s) => s.life.vipServed = 2);
      final coins = e.s.coins;
      expect(e.claimAchievement('vip3'), 0);
      expect(e.claimAchievement('nope'), 0);
      expect(e.claimAchievement(''), 0);
      expect(e.s.coins, coins);
      expect(e.s.claimedAchievements, isEmpty);
      expect(view(e, 'vip3').claimed, isFalse);
    });

    test('achievementsClaimable counts done and unclaimed ones', () {
      final e = makeEngine(cfg, setup: (s) {
        s.life
          ..collected = 600
          ..vipServed = 3
          ..goldCollected = 5;
      });
      expect(e.achievementsClaimable, 4, reason: 'collect50, collect500, vip3, gold5');
      e.claimAchievement('collect50');
      expect(e.achievementsClaimable, 3);
      e.claimAchievement('gold5');
      e.claimAchievement('vip3');
      e.claimAchievement('collect500');
      expect(e.achievementsClaimable, 0);
      e.s.life.vipServed = 25;
      expect(e.achievementsClaimable, 1, reason: 'vip25 became claimable, vip3 stays claimed');
    });

    test('reward never exceeds the fixed rewardCoins and only grows with income below that cap', () {
      final e = makeEngine(cfg, setup: (s) => s.levels[0] = 10);
      final initial = view(e, 'collect50').reward;
      expect(initial, lessThanOrEqualTo(def('collect50').rewardCoins));
      var last = initial;
      for (var lvl = 11; lvl <= 50; lvl += 4) {
        e.s.levels[0] = lvl;
        final r = view(e, 'collect50').reward;
        expect(r, greaterThanOrEqualTo(last), reason: 'more income never pays less (level $lvl)');
        expect(r, lessThanOrEqualTo(def('collect50').rewardCoins), reason: 'the fixed reward is the ceiling (level $lvl)');
        last = r;
      }
      // Config data validator: every achievement has rewardCoins > 0, rewardGems >= 0, and valid tier
      final all = defs;
      for (final ach in all) {
        expect(ach.rewardCoins, greaterThan(0), reason: '${ach.id} must have fixed coins');
        expect(ach.rewardGems, greaterThanOrEqualTo(0), reason: '${ach.id} gems');
        expect(['bronze', 'silver', 'gold'].contains(ach.tier), isTrue, reason: '${ach.id} valid tier');
      }
    });

    test('the paid reward is the one the view showed at that moment', () {
      final e = makeEngine(cfg, setup: (s) {
        s.levels[0] = 15;
        s.life.goldCollected = 30;
      });
      final shown = view(e, 'gold30').reward;
      expect(e.claimAchievement('gold30'), shown);
    });
  });

  group('achievements in the save', () {
    Future<GameState> roundTrip(GameState s) async {
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(s);
      return GameSave(cfg, store).load();
    }

    test('claimed ones stay claimed, progress stays, nothing is announced or claimable twice', () async {
      final a = makeEngine(cfg, setup: (s) {
        s.levels[0] = 12;
        s.life
          ..collected = 520
          ..vipServed = 3;
      });
      a.claimAchievement('collect50');
      a.claimAchievement('vip3');
      expect(a.achievementsClaimable, 1, reason: 'collect500 is waiting');
      final loaded = await roundTrip(a.s);
      expect(loaded.claimedAchievements, {'collect50', 'vip3'});
      final b = makeEngine(cfg, state: loaded);
      expect(b.s.life.collected, 520);
      expect(view(b, 'collect50').claimed, isTrue);
      expect(view(b, 'vip3').claimed, isTrue);
      expect(view(b, 'collect500').claimed, isFalse);
      expect(view(b, 'collect500').done, isTrue);
      expect(b.achievementsClaimable, 1);
      expect(b.claimAchievement('collect50'), 0);
      expect(b.claimAchievement('vip3'), 0);
      expect(b.claimAchievement('collect500'), greaterThan(0));
      expect(b.achievementsClaimable, 0);
      final events = record(b);
      collectOne(b);
      expect(readyIds(events), isEmpty);
    });

    test('lifetime progress carries across the stage change and the save', () async {
      final a = makeEngine(cfg, coins: 1e12);
      for (var i = 0; i < 3; i++) {
        tickFor(a, cfg.comboWindow + 1);
        collectOne(a);
      }
      a.startStage(1);
      for (var i = 0; i < 2; i++) {
        tickFor(a, cfg.comboWindow + 1);
        collectOne(a);
      }
      expect(a.s.stats.collected, 2);
      final b = makeEngine(cfg, state: await roundTrip(a.s));
      expect(view(b, 'collect50').progress, 5);
      expect(b.s.stats.collected, 2);
    });

    test('an old save counts what it knows: its achievements are claimable at once', () async {
      final s = GameState(cfg, stage: 1);
      s.stats
        ..collected = 80
        ..vipServed = 4
        ..goldCollected = 5
        ..upgrades = 150
        ..bestCombo = 6;
      final old = s.toJson()
        ..remove('life')
        ..remove('ach');
      final store = MemorySaveStore()..data = json.encode(old);
      final e = makeEngine(cfg, state: await GameSave(cfg, store).load());
      expect(e.achievementsClaimable, greaterThanOrEqualTo(6));
      for (final id in ['collect50', 'vip3', 'gold5', 'upgrade100', 'combo4', 'stage1']) {
        expect(view(e, id).done, isTrue, reason: id);
      }
      expect(view(e, 'stage2').done, isFalse);
      expect(view(e, 'collect500').done, isFalse);
    });
  });
}
