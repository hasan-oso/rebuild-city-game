import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/mayor_achievements.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R8 wiring: the save blocks of the three retention systems and how old saves meet them, the engine counters, the
/// calendar on a real date (missed day, freeze, repair, clock tampering), the medals with their perks and the visitors.
/// Time is injected: every date is a DateTime argument, never the device clock.
void main() {
  final cfg = EconomyConfig.loadFile();
  final cal = cfg.calendarCfg!;
  final mayor = cfg.mayorCfg!;
  final vis = cfg.visitorsCfg!;
  final published = json.decode(File('test/fixtures/save_v3_published.json').readAsStringSync()) as Map<String, dynamic>;

  DateTime day(int n) => DateTime(2026, 12, 1).add(Duration(days: n));

  group('save: version 5, old saves load with an empty retention state', () {
    test('the config of the three systems is loaded from the asset folder', () {
      expect(cfg.calendarCfg, isNotNull);
      expect(cfg.mayorCfg, isNotNull);
      expect(cfg.visitorsCfg, isNotNull);
      expect(kSaveRework, 5);
    });

    test('the PUBLISHED save (no retention blocks) loads: nothing lost, retention empty, then written with the blocks', () {
      final s = GameState.fromJson(cfg, published);
      expect(s.coins, closeTo((published['coins'] as num).toDouble(), 1e-9));
      expect(s.ret.calendar.totalClaims, 0);
      expect(s.ret.calendar.lastClaimDay, -1);
      expect(s.ret.mayor.points, 0);
      expect(s.ret.mayor.reached, isEmpty);
      expect(s.ret.visitors.helped, 0);
      expect(s.ret.visitors.waiting, isNull);
      expect(s.ret.maxDay, 0);
      final saved = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
      expect(saved['rw'], 5);
      for (final k in ['mc', 'ma', 'cv', 'rc']) {
        expect(saved.containsKey(k), isTrue, reason: k);
      }
      // the second load is the same state: no compensation, nothing doubled
      final again = GameState.fromJson(cfg, saved);
      expect(json.encode(again.toJson()), json.encode(saved));
      expect(again.gems, s.gems);
    });

    test('a rework-4 save (before R8) keeps its gems, council, region and challenges', () {
      final first = GameState.fromJson(cfg, published);
      final r4 = json.decode(json.encode(first.toJson())) as Map<String, dynamic>
        ..['rw'] = 4
        ..remove('mc')
        ..remove('ma')
        ..remove('cv')
        ..remove('rc');
      final s = GameState.fromJson(cfg, r4);
      expect(s.gems, first.gems);
      expect(json.encode(s.council.toJson()), json.encode(first.council.toJson()));
      expect(json.encode(s.region.toJson()), json.encode(first.region.toJson()));
      expect(s.ret.calendar.streak, 0);
    });

    test('broken retention blocks (wrong types, NaN, negatives) load as empty and never cost the save', () {
      final base = json.decode(json.encode(GameState.fromJson(cfg, published).toJson())) as Map<String, dynamic>;
      final bad = <Map<String, dynamic>>[
        {'mc': 'x', 'ma': 5, 'cv': [1, 2], 'rc': true},
        {'mc': {'st': 'a', 'lc': null, 'fz': -4}, 'ma': {'r': 7, 'c': {'builder': 'z'}, 'p': -3}, 'cv': {'n': 'q', 'w': 3}, 'rc': {'ad': -1, 'sh': 'x'}},
        {'mc': null, 'ma': null, 'cv': null, 'rc': null},
      ];
      for (final b in bad) {
        final s = GameState.fromJson(cfg, {...base, ...b});
        expect(s.coins, closeTo((published['coins'] as num).toDouble(), 1e-9));
        expect(s.ret.calendar.streak, 0);
        expect(s.ret.calendar.freezes, 0);
        expect(s.ret.mayor.points, 0);
        expect(s.ret.visitors.waiting, isNull);
        expect(s.ret.adjacencyBonuses, 0);
        expect(s.ret.satHeldSec, 0);
      }
    });

    test('progress in all three systems survives a save and a load', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      e.claimCalendar(day(1));
      e.s.life.buildingsBuilt = 40;
      e.tick(1.1);
      e.claimMayor('builder');
      e.s.ret.adjacencyBonuses = 3;
      e.s.ret.emergencyHelps = 2;
      e.s.ret.satHeldSec = 130;
      e.s.ret.weeklyWins = 1;
      e.s.ret.visitors.helped = 4;
      final saved = json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>;
      final s = GameState.fromJson(cfg, saved);
      expect(s.ret.calendar.streak, 2);
      expect(s.ret.calendar.lastClaimDay, e.retDay(day(1)));
      expect(s.ret.mayor.points, e.s.ret.mayor.points);
      expect(s.ret.mayor.claimed['builder'], 1);
      expect(s.ret.adjacencyBonuses, 3);
      expect(s.ret.emergencyHelps, 2);
      expect(s.ret.satHeldSec, 130);
      expect(s.ret.weeklyWins, 1);
      expect(s.ret.visitors.helped, 4);
      expect(s.ret.maxDay, e.retDay(day(1)));
    });

    test('the save store round trip (GameSave) keeps the retention blocks', () async {
      final store = MemorySaveStore();
      final save = GameSave(cfg, store);
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      await save.save(e.s);
      final back = await save.load();
      expect(back.ret.calendar.totalClaims, 1);
    });
  });

  group('counters the engine records', () {
    test('mayorCounters gives exactly the keys the achievements read', () {
      final e = makeEngine(cfg);
      expect(e.mayorCounters().keys.toSet(), kMayorCounterKeys);
      expect(mayor.counterKeys, kMayorCounterKeys);
    });

    test('the life and meta counters are fed from the real fields', () {
      final e = makeEngine(cfg);
      e.s.life.buildingsBuilt = 12;
      e.s.life.upgrades = 7;
      e.s.life.collected = 30;
      e.s.life.maxPopulation = 55;
      e.s.life.vipServed = 3;
      e.s.life.daysPlayed = 4;
      e.s.playSeconds = 600;
      e.s.newTerm.termsCompleted = 2;
      e.s.challenges.bestStreak = 5;
      e.s.challenges.totalDailyDone = 9;
      e.s.decorShown.addAll(['a', 'b']);
      final c = e.mayorCounters();
      expect(c['buildingsBuilt'], 12);
      expect(c['upgrades'], 7);
      expect(c['bubblesCollected'], 30);
      expect(c['maxPopulation'], 55);
      expect(c['vipServed'], 3);
      expect(c['daysPlayed'], 4);
      expect(c['playMinutes'], 10);
      expect(c['termsServed'], 2);
      expect(c['challengeStreakBest'], 5);
      expect(c['dailyChallengesDone'], 9);
      expect(c['decorPlaced'], 2);
      expect(c['incomeDigits'], greaterThanOrEqualTo(1));
    });

    test('satisfaction held: +1 minute per 60 active seconds at 80 or more, nothing below', () {
      final e = makeEngine(cfg);
      e.pinSatisfaction(85);
      tickFor(e, 125, dt: 0.5);
      expect(e.mayorCounters()['satisfactionHeldMin'], 2);
      e.pinSatisfaction(50);
      tickFor(e, 125, dt: 0.5);
      expect(e.mayorCounters()['satisfactionHeldMin'], 2, reason: 'a low satisfaction adds nothing');
    });

    test('a finished disaster counts as survived', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);
      place(e, 'clinic', 1);
      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 3.5);
      e.s.coins = 1e9;
      e.repairAllDisasters();
      expect(e.disaster.hasActiveDisaster, isFalse);
      expect(e.s.ret.disastersSurvived, 1);
      expect(e.s.ret.disasters3Stars, 0);
      expect(e.mayorCounters()['disastersSurvived'], 1);
    });

    test('a building placed with a good neighbourhood counts as an adjacency bonus', () {
      final e = makeEngine(cfg, flatCity: false, coins: 1e12);
      e.s.questsClaimed = 99;
      e.refreshCity();
      var builds = 0;
      for (final type in ['house', 'park', 'house', 'park', 'clinic', 'house', 'park', 'school']) {
        for (var p = 0; p < e.s.city.parcels.length; p++) {
          if (e.startBuild(p, type)) {
            builds++;
            break;
          }
        }
      }
      expect(builds, greaterThan(2));
      expect(e.s.ret.adjacencyBonuses, greaterThan(0));
      expect(e.s.ret.adjacencyBonuses, lessThanOrEqualTo(builds));
    });

    test('emergency help used (the ad reward applied) is counted', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);
      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      e.applyEmergencyHelp();
      expect(e.s.ret.emergencyHelps, 1);
    });
  });

  group('calendar on a real date', () {
    test('the first claim pays minutes of the current income, once a day', () {
      final e = makeEngine(cfg);
      expect(e.calendarClaimable(day(0)), isTrue);
      final before = e.s.coins;
      final r = e.claimCalendar(day(0))!;
      final expected = (cal.week[0].reward.coinMinutes * 60 * e.eco.nominalRate(e.s)).clamp(cal.minCoins, double.infinity);
      expect(r.paid.coins, closeTo(expected.roundToDouble(), 1.0));
      expect(e.s.coins, closeTo(before + r.paid.coins, 1e-6));
      expect(r.claim.weekDay, 1);
      expect(e.claimCalendar(day(0)), isNull, reason: 'one claim per day');
      expect(e.calendarClaimable(day(0)), isFalse);
      expect(e.calendarClaimable(day(1)), isTrue);
      expect(e.ledger.retention, closeTo(r.paid.coins, 1e-6));
    });

    test('seven days in a row: gems, the star of day 7 into the council pool, one freeze earned', () {
      final e = makeEngine(cfg);
      final gems0 = e.s.gems, stars0 = e.s.newTerm.bankedStars;
      var gems = 0, stars = 0;
      for (var d = 0; d < 7; d++) {
        final r = e.claimCalendar(day(d))!;
        gems += r.paid.gems;
        stars += r.paid.stars;
        expect(r.claim.weekDay, d + 1);
      }
      expect(e.s.gems, gems0 + gems);
      expect(gems, greaterThan(0));
      expect(e.s.newTerm.bankedStars, stars0 + stars);
      expect(stars, 1);
      expect(e.calendar.freezes, 1);
      expect(e.calendar.streak, 7);
    });

    test('a missed day without a freeze costs one streak step, never the whole streak', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      e.claimCalendar(day(1));
      e.claimCalendar(day(2));
      expect(e.calendarMissed(day(4)), 1);
      expect(e.calendarUncovered(day(4)), 1);
      final r = e.claimCalendar(day(4))!;
      expect(r.claim.droppedSteps, 1);
      expect(e.calendar.streak, 3);
      expect(e.calendar.bestStreak, 3);
    });

    test('a freeze covers a missed day and is used up', () {
      final e = makeEngine(cfg);
      for (var d = 0; d < 7; d++) {
        e.claimCalendar(day(d));
      }
      expect(e.calendar.freezes, 1);
      expect(e.calendarMissed(day(8)), 1);
      expect(e.calendarUncovered(day(8)), 0);
      final r = e.claimCalendar(day(8))!;
      expect(r.claim.usedFreezes, 1);
      expect(r.claim.droppedSteps, 0);
      expect(e.calendar.streak, 8);
      expect(e.calendar.freezes, 0);
    });

    test('a long absence is capped (at most 3 steps) and the track keeps its days', () {
      final e = makeEngine(cfg);
      for (var d = 0; d < 5; d++) {
        e.claimCalendar(day(d));
      }
      final r = e.claimCalendar(day(60))!;
      expect(r.claim.droppedSteps, cal.maxDropPerLapse);
      expect(e.calendar.streak, 5 - cal.maxDropPerLapse + 1);
      expect(e.calendar.trackDays, 6);
    });

    test('the ad repair forgives 1-2 missed days once per 7 days, only after the reward', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      e.claimCalendar(day(1));
      expect(e.calendarCanRepair(day(1)), isFalse, reason: 'nothing missed');
      expect(e.calendarCanRepair(day(3)), isTrue);
      expect(e.repairCalendar(day(3)), isTrue);
      expect(e.calendarMissed(day(3)), 0);
      final r = e.claimCalendar(day(3))!;
      expect(r.claim.droppedSteps, 0);
      expect(e.calendar.streak, 3);
      // a second lapse inside the cooldown cannot be repaired
      expect(e.calendarCanRepair(day(6)), isFalse);
      expect(e.calendarRepairWaitDays(day(6)), greaterThan(0));
      expect(e.repairCalendar(day(6)), isFalse);
      // after the cooldown it can again (a new lapse of two days, the freeze earned meanwhile covers one)
      for (final d in [3, 4, 5, 7, 8, 9]) {
        e.claimCalendar(day(d));
      }
      expect(e.calendarCanRepair(day(12)), isTrue);
      expect(e.repairCalendar(day(12)), isTrue);
    });

    test('a gap of more than the repair limit cannot be repaired', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      expect(e.calendarCanRepair(day(1 + cal.repairMaxMissed + 2)), isFalse);
    });

    test('clock tampering: a date behind the highest date seen claims and repairs nothing until the real date is back', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(10));
      e.noteDay(day(10));
      expect(e.retClockTampered(day(10)), isFalse);
      // the phone date is moved back 5 days
      expect(e.retClockTampered(day(5)), isTrue);
      expect(e.calendarClaimable(day(5)), isFalse);
      expect(e.claimCalendar(day(5)), isNull);
      expect(e.calendarCanRepair(day(5)), isFalse);
      expect(e.repairCalendar(day(5)), isFalse);
      expect(e.calendar.streak, 1);
      expect(e.calendar.totalClaims, 1);
      // a claim made on a moved-forward date raises the guard: moving back afterwards is blocked too
      e.claimCalendar(day(20));
      expect(e.retClockTampered(day(11)), isTrue);
      expect(e.claimCalendar(day(11)), isNull);
      // the real date eventually catches up
      expect(e.calendarClaimable(day(21)), isTrue);
    });

    test('day 28 opens the track chest and the cycle starts over', () {
      final e = makeEngine(cfg);
      var chests = 0;
      for (var d = 0; d < 28; d++) {
        final r = e.claimCalendar(day(d))!;
        chests += r.claim.chests.length;
        if (d == 27) {
          expect(r.claim.cycleCompleted, isTrue);
          expect(r.paid.stars, greaterThanOrEqualTo(3));
        }
      }
      expect(chests, 4);
      expect(e.calendar.cycles, 1);
      expect(e.calendar.trackDays, 0);
    });

    test('doubling needs the flagged day and pays double coins and gems, never stars', () {
      final e = makeEngine(cfg);
      e.claimCalendar(day(0));
      final c2 = makeEngine(cfg);
      c2.claimCalendar(day(0));
      final plain = e.claimCalendar(day(1))!;
      final dbl = c2.claimCalendar(day(1), adDoubled: true)!;
      expect(cal.week[1].adDouble, isTrue);
      expect(dbl.claim.doubled, isTrue);
      expect(dbl.paid.gems, plain.paid.gems * 2);
      expect(dbl.paid.coins, closeTo(plain.paid.coins * 2, 2.0));
    });
  });

  group('mayor medals and ranks', () {
    test('a reached tier shows up after the one-second step, is claimed once and pays minutes of income and points', () {
      final e = makeEngine(cfg);
      final a = mayor.byId('builder')!;
      e.s.life.buildingsBuilt = a.targets[0].toInt();
      expect(e.mayorClaimableCount, 0, reason: 'the step has not run yet');
      tickFor(e, 1.2, dt: 0.1);
      expect(e.mayorClaimableCount, greaterThan(0));
      final r = e.claimMayor('builder')!;
      expect(r.claim.tier, 0);
      expect(r.claim.points, mayor.tiers[0].points);
      expect(e.s.ret.mayor.points, mayor.tiers[0].points);
      expect(r.paid.gems, mayor.tiers[0].reward.gems);
      expect(e.claimMayor('builder'), isNull, reason: 'the next tier is not reached');
    });

    test('claim all pays every reached tier and nothing twice', () {
      final e = makeEngine(cfg);
      e.s.life.buildingsBuilt = 100000;
      e.s.life.collected = 100000;
      tickFor(e, 1.2, dt: 0.1);
      final n = e.mayorClaimableCount;
      expect(n, greaterThanOrEqualTo(2));
      final tiers = e.s.ret.mayor.reached.values.fold(0, (a, b) => a + b);
      final paid = e.claimAllMayor();
      expect(paid.length, tiers);
      expect(paid.length, greaterThanOrEqualTo(6));
      expect(e.mayorClaimableCount, 0);
      expect(e.claimAllMayor(), isEmpty);
    });

    test('the rank perks reach the income, the offline cap and the daily slots', () {
      final e = makeEngine(cfg);
      final base = e.metaEffect('income_pct');
      final baseOffline = e.metaEffect('offline_cap_hours');
      expect(e.mayorPerks.incomePct, 0);
      e.s.ret.mayor.points = mayor.ranks.last.points;
      expect(e.mayorRankIndex, mayor.ranks.length - 1);
      final perks = e.mayorPerks;
      expect(perks.incomePct, greaterThan(0));
      expect(e.metaEffect('income_pct'), closeTo(base + perks.incomePct, 1e-9));
      expect(e.metaEffect('offline_cap_hours'), closeTo(baseOffline + perks.offlineHours, 1e-9));
      expect(perks.extraDailySlots, greaterThan(0));
    });

    test('a doubled silver claim pays double coins and gems, a bronze one is not doubled', () {
      final e = makeEngine(cfg);
      final a = mayor.byId('builder')!;
      e.s.life.buildingsBuilt = a.targets[2].toInt();
      tickFor(e, 1.2, dt: 0.1);
      final bronze = e.claimMayor('builder', adDoubled: true)!;
      expect(bronze.claim.doubled, mayor.adDoubleFromTier == 0);
      final silver = e.claimMayor('builder', adDoubled: true)!;
      expect(silver.claim.doubled, isTrue);
      expect(silver.paid.gems, mayor.tiers[1].reward.gems * 2);
    });
  });

  group('city visitors', () {
    GameEngine visitorEngine() {
      final e = makeEngine(cfg, flatCity: false);
      e.s.challengeSeed = 4242;
      return e;
    }

    test('the first visitor arrives after the configured active play seconds, never before', () {
      final e = visitorEngine();
      tickFor(e, vis.firstAfterSec - 5.0, dt: 1.0);
      expect(e.visitorWaiting, isNull);
      tickFor(e, 12, dt: 1.0);
      expect(e.visitorWaiting, isNotNull);
      expect(e.visitorSecondsLeft, lessThanOrEqualTo(vis.expireSec));
      expect(e.visitorSecondsLeft, greaterThan(0));
    });

    test('a visitor who is not answered leaves after the stay time, nothing is lost', () {
      final e = visitorEngine();
      tickFor(e, vis.firstAfterSec + 2.0, dt: 1.0);
      final coins = e.s.coins, gems = e.s.gems;
      expect(e.visitorWaiting, isNotNull);
      tickFor(e, vis.expireSec + 3.0, dt: 1.0);
      expect(e.visitorWaiting, isNull);
      expect(e.s.ret.visitors.missed, 1);
      expect(e.s.gems, gems);
      expect(e.s.coins, greaterThanOrEqualTo(coins));
    });

    test('no visitor arrives while a screen holds the player (dialog, ad) or in an emergency', () {
      final e = visitorEngine();
      e.s.ret.hold = true;
      tickFor(e, vis.firstAfterSec + 120, dt: 1.0);
      expect(e.visitorWaiting, isNull);
      e.s.ret.hold = false;
      tickFor(e, vis.afterEmergencyDelaySec + 5.0, dt: 1.0);
      expect(e.visitorWaiting, isNotNull);
    });

    test('choosing option 0 pays what the card promised; the visitor is gone and counted as helped', () {
      final e = visitorEngine();
      e.s.ret.visitors.waiting = VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
      final coins = e.s.coins;
      final r = e.chooseVisitor(0)!;
      expect(r.outcome.reward.coinMinutes, vis.kind('tourists')!.options[0].coinMinutes);
      expect(e.s.coins, closeTo(coins + r.paid.coins, 1e-6));
      expect(e.visitorWaiting, isNull);
      expect(e.s.ret.visitors.helped, 1);
      expect(e.chooseVisitor(0), isNull, reason: 'one answer only');
    });

    test('an income boost runs for its seconds, is never stacked, and then ends', () {
      final e = visitorEngine();
      e.s.ret.visitors.waiting = VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
      final o = vis.kind('tourists')!.options[1];
      final m0 = e.boostMult;
      expect(e.chooseVisitor(1), isNotNull);
      expect(e.boostMult, closeTo(m0 * o.boostMult, 1e-9));
      // a second, equal boost does not multiply and does not shorten
      e.s.ret.visitors.waiting = VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
      e.chooseVisitor(1);
      expect(e.boostMult, closeTo(m0 * o.boostMult, 1e-9));
      tickFor(e, o.boostSeconds + 2.0, dt: 1.0);
      expect(e.boostMult, closeTo(m0, 1e-9));
      expect(e.s.ret.boostActive, isFalse);
    });

    test('a satisfaction visitor raises the city happiness with the normal clamp', () {
      final e = visitorEngine();
      final before = e.satisfactionTarget;
      e.s.ret.visitors.waiting = VisitorOffer(kindId: 'inspector', startedSec: 0, expiresSec: 100000);
      final pts = vis.kind('inspector')!.options[1].satisfaction;
      expect(pts, greaterThan(0));
      e.chooseVisitor(1);
      expect(e.satisfactionTarget, greaterThanOrEqualTo(before));
      expect(e.s.city.bump, lessThanOrEqualTo(e.cityCfg!.maxBump + 1e-9));
    });

    test('"Not now" sends the visitor away without a reward', () {
      final e = visitorEngine();
      e.s.ret.visitors.waiting = VisitorOffer(kindId: 'inspector', startedSec: 0, expiresSec: 100000);
      final coins = e.s.coins;
      e.dismissVisitor();
      expect(e.visitorWaiting, isNull);
      expect(e.s.coins, coins);
      expect(e.s.ret.visitors.helped, 0);
    });
  });

  group('the old daily gift is folded into the calendar', () {
    test('with the calendar loaded the shop gift is gone (flag) and its badge is off; without it everything is as before', () {
      final e = makeEngine(cfg);
      expect(e.dailyGiftFolded, isTrue);
      expect(e.hasShopBadge, isFalse);
      final plain = makeEngine(loadCfg());
      expect(plain.dailyGiftFolded, isFalse);
      expect(plain.calendarEnabled, isFalse);
      expect(plain.retentionAlert(day(0)), isFalse);
    });

    test('the retention alert (dot) is on for a claimable day, a medal and a visitor, and off otherwise', () {
      final e = makeEngine(cfg);
      expect(e.retentionAlert(day(0)), isTrue);
      e.claimCalendar(day(0));
      expect(e.retentionAlert(day(0)), isFalse);
      e.s.life.buildingsBuilt = 1000;
      tickFor(e, 1.2, dt: 0.1);
      expect(e.retentionAlert(day(0)), isTrue, reason: 'a medal waits');
      e.claimAllMayor();
      expect(e.retentionAlert(day(0)), isFalse);
      e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
      expect(e.retentionAlert(day(0)), isTrue, reason: 'a visitor waits');
    });
  });
}
