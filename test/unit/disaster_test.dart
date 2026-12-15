import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/events.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();

  group('4 phases state machine', () {
    test('transitions: warning -> preparation -> impact -> recovery -> resolved', () {
      final e = makeEngine(cfg, flatCity: false);
      final events = record(e);

      // Build several parcels so impact has targets
      place(e, 'house', 1);
      place(e, 'house', 1);
      place(e, 'clinic', 1);

      // 1. Start disaster
      final started = e.triggerDisaster(
        DisasterType.flood,
        isClimactic: true,
        warningDuration: 4.0,
        prepDuration: 6.0,
        impactDuration: 3.0,
      );
      expect(started, isTrue);
      expect(e.disaster.hasActiveDisaster, isTrue);
      expect(e.disaster.active!.phase, DisasterPhase.warning);
      expect(events.whereType<DisasterWarningStarted>().length, 1);
      expect(events.whereType<DisasterPhaseChanged>().last.phase, DisasterPhase.warning);

      // 2. Advance to preparation
      tickFor(e, 4.1);
      expect(e.disaster.active!.phase, DisasterPhase.preparation);
      expect(events.whereType<DisasterPhaseChanged>().last.phase, DisasterPhase.preparation);

      // 3. Advance to impact
      tickFor(e, 6.1);
      expect(e.disaster.active!.phase, DisasterPhase.impact);
      expect(events.whereType<DisasterPhaseChanged>().last.phase, DisasterPhase.impact);
      expect(e.disaster.active!.damages.isNotEmpty, isTrue);
      expect(events.whereType<ParcelDamaged>().isNotEmpty, isTrue);

      // 4. Advance to recovery
      tickFor(e, 3.1);
      expect(e.disaster.active!.phase, DisasterPhase.recovery);
      expect(events.whereType<DisasterPhaseChanged>().last.phase, DisasterPhase.recovery);

      // 5. Recover all parcels immediately via coins
      e.s.coins = 100000.0;
      final repairedCount = e.repairAllDisasters();
      expect(repairedCount, greaterThan(0));
      expect(e.disaster.hasActiveDisaster, isFalse);
      expect(e.disaster.disastersSurvived, 1);
      expect(events.whereType<DisasterEnded>().length, 1);
    });

    test('manual preparation and shelter cut impact damage count and satisfaction penalty', () {
      // Unprepared disaster
      final e1 = makeEngine(cfg, seed: 42, flatCity: false);
      for (var i = 0; i < 4; i++) {
        place(e1, 'house', 1);
      }
      e1.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
      tickFor(e1, 2.5);
      final unpreparedDamages = e1.disaster.active!.damages.length;
      final unpreparedPenalty = e1.disaster.active!.satisfactionPenalty;

      // Prepared disaster (manual preparation)
      final e2 = makeEngine(cfg, seed: 42, flatCity: false);
      for (var i = 0; i < 4; i++) {
        place(e2, 'house', 1);
      }
      e2.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
      expect(e2.prepareDisaster(), isTrue);
      expect(e2.disaster.active!.isPrepared, isTrue);
      tickFor(e2, 2.5);
      final preparedDamages = e2.disaster.active!.damages.length;
      final preparedPenalty = e2.disaster.active!.satisfactionPenalty;

      expect(preparedDamages, lessThanOrEqualTo(unpreparedDamages));
      expect(preparedPenalty, lessThan(unpreparedPenalty));
    });

    test('shelter building automatically marks city as prepared', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'shelter', 1);
      place(e, 'house', 1);

      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 2.0, prepDuration: 2.0);
      expect(e.disaster.active!.isPrepared, isFalse);
      // Advance past warning into preparation
      tickFor(e, 2.1);
      expect(e.disaster.active!.phase, DisasterPhase.preparation);
      expect(e.disaster.active!.isPrepared, isTrue);
    });
  });

  group('Damage and efficiency penalties', () {
    test('light damage = -50% efficiency, heavy damage = -100% efficiency', () {
      expect(DisasterDamage.none.efficiencyPenalty, 0.0);
      expect(DisasterDamage.light.efficiencyPenalty, 0.5);
      expect(DisasterDamage.heavy.efficiencyPenalty, 1.0);

      expect(DisasterDamage.none.efficiencyFactor, 1.0);
      expect(DisasterDamage.light.efficiencyFactor, 0.5);
      expect(DisasterDamage.heavy.efficiencyFactor, 0.0);
    });

    test('housing damage displaces residents and reduces satisfaction target', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 2);
      place(e, 'clinic', 1);
      e.refreshCity();
      final preSat = e.satisfactionTarget;

      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 2.5); // inside impact

      expect(e.disaster.active!.totalDamageScore, greaterThan(0));
      expect(e.satisfactionTarget, lessThan(preSat));
    });
  });

  group('Recovery mechanisms', () {
    test('repairDisasterParcel deducts coins, repairs parcel, and ends disaster when last repaired', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);
      place(e, 'clinic', 1);
      final events = record(e);

      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 3.5); // reached recovery

      expect(e.disaster.active!.phase, DisasterPhase.recovery);
      final d = e.disaster.active!;
      expect(d.damages.isNotEmpty, isTrue);

      final firstDamagedIndex = d.damages.keys.first;
      final cost = d.damages[firstDamagedIndex]!.repairCost;
      e.s.coins = cost;

      final ok = e.repairDisasterParcel(firstDamagedIndex);
      expect(ok, isTrue);
      expect(e.s.coins, near(0.0));
      expect(d.damages[firstDamagedIndex]!.isRepaired, isTrue);
      expect(events.whereType<ParcelRepaired>().any((ev) => ev.parcel == firstDamagedIndex), isTrue);

      // Repair the rest
      e.s.coins = 100000.0;
      e.repairAllDisasters();
      expect(e.disaster.hasActiveDisaster, isFalse);
      expect(e.disastersSurvived, 1);
      expect(events.whereType<DisasterEnded>().length, 1);
    });

    test('auto-recovery repairs damaged parcels over time, accelerated by emergency buildings', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);
      place(e, 'shelter', 1);

      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 3.5); // in recovery

      expect(e.disaster.active!.phase, DisasterPhase.recovery);
      final d = e.disaster.active!;
      expect(d.damages.isNotEmpty, isTrue);

      // Shelter provides rate = dt + 2*dt = 3*dt per second. 30 / 3 = 10 seconds to auto-recover!
      tickFor(e, 11.0);
      expect(d.damages.values.every((p) => p.isRepaired), isTrue);
      expect(e.disaster.hasActiveDisaster, isFalse);
    });

    test('emergency help cuts damage costs and displaced residents by 30%', () {
      final e = makeEngine(cfg, stage: 2, flatCity: false);
      place(e, 'house', 2);
      place(e, 'firestation', 1);

      e.triggerDisaster(DisasterType.fire, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 3.5);

      final d = e.disaster.active!;
      expect(d.damages.isNotEmpty, isTrue);
      final beforeCost = d.totalRepairCost;
      final beforePenalty = d.satisfactionPenalty;

      e.applyEmergencyHelp();

      expect(d.emergencyHelpClaimed, isTrue);
      expect(d.totalRepairCost, near(beforeCost * 0.7));
      expect(d.satisfactionPenalty, near(beforePenalty * 0.7));
    });
  });

  group('Disaster types and scheduling', () {
    test('3 climactic types: flood (stage 1), storm (stage 2), fire (stage 3)', () {
      expect(DisasterType.isClimactic(DisasterType.flood), isTrue);
      expect(DisasterType.isClimactic(DisasterType.storm), isTrue);
      expect(DisasterType.isClimactic(DisasterType.fire), isTrue);
      expect(DisasterType.isClimactic(DisasterType.minorLeak), isFalse);
      expect(DisasterType.isClimactic(DisasterType.smallFire), isFalse);
      expect(DisasterType.isClimactic(DisasterType.shortBlackout), isFalse);
    });

    test('at most 1 active disaster at any time', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);

      final first = e.triggerDisaster(DisasterType.flood);
      expect(first, isTrue);

      final second = e.triggerDisaster(DisasterType.storm);
      expect(second, isFalse);
    });

    test('the city 1 finale (tutorial flood) does not start by time: it starts when the claimed quests reach the configured number', () {
      final e = makeEngine(cfg, stage: 0, flatCity: false);
      place(e, 'house', 1);

      tickFor(e, 1200.0, dt: 1.0); // 20 minutes of play: still nothing
      expect(e.disaster.hasActiveDisaster, isFalse);

      e.s.questsClaimed = cfg.climacticStage1Claimed;
      tickFor(e, 2.0, dt: 1.0);
      expect(e.disaster.hasActiveDisaster, isTrue);
      expect(e.disaster.active!.type, DisasterType.flood);
      expect(e.disaster.active!.isTutorial, isTrue);
      expect(e.disaster.firstDisasterTriggered, isTrue);
    });

    test('stage scenario scripted disaster event triggers disaster', () {
      final ev = ScenarioEvent({'spawnDisaster': DisasterType.flood, 'after': 0, 'delay': 0});
      expect(ev.spawnDisaster, DisasterType.flood);

      final e = makeEngine(cfg, stage: 0, flatCity: false);
      place(e, 'house', 1);

      e.triggerDisaster(ev.spawnDisaster, isClimactic: true);
      expect(e.disaster.hasActiveDisaster, isTrue);
      expect(e.disaster.active!.type, DisasterType.flood);
    });

    test('deterministic seed reproducibility', () {
      final damages1 = <int, DisasterDamage>{};
      final damages2 = <int, DisasterDamage>{};

      // Run 1 with seed 12345
      {
        final e1 = makeEngine(cfg, seed: 12345, flatCity: false);
        for (var i = 0; i < 6; i++) {
          place(e1, 'house', 1);
        }
        e1.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
        tickFor(e1, 2.5);
        for (final entry in e1.disaster.active!.damages.entries) {
          damages1[entry.key] = entry.value.damage;
        }
      }

      // Run 2 with seed 12345
      {
        final e2 = makeEngine(cfg, seed: 12345, flatCity: false);
        for (var i = 0; i < 6; i++) {
          place(e2, 'house', 1);
        }
        e2.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
        tickFor(e2, 2.5);
        for (final entry in e2.disaster.active!.damages.entries) {
          damages2[entry.key] = entry.value.damage;
        }
      }

      expect(damages1.isNotEmpty, isTrue);
      expect(damages1, equals(damages2));
    });

    test('no freeze under rapid tick loop', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 2);
      place(e, 'power', 1);
      place(e, 'shelter', 1);

      e.triggerDisaster(DisasterType.storm, isClimactic: true, warningDuration: 2.0, prepDuration: 2.0, impactDuration: 2.0);

      // Rapidly tick 1000 steps without freeze
      for (var i = 0; i < 1000; i++) {
        e.tick(0.1);
      }
      expect(e.disaster.hasActiveDisaster, isFalse);
      expect(e.disastersSurvived, 1);
    });

    test('severity scales with city size (count of built parcels)', () {
      // Small city (1 built parcel)
      final eSmall = makeEngine(cfg, seed: 99, flatCity: false);
      place(eSmall, 'house', 1);
      eSmall.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
      tickFor(eSmall, 2.5);
      final smallDamagedCount = eSmall.disaster.active!.damages.length;

      // Large city (8 built parcels)
      final eLarge = makeEngine(cfg, seed: 99, flatCity: false);
      for (var i = 0; i < 8; i++) {
        place(eLarge, 'house', 1);
      }
      eLarge.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
      tickFor(eLarge, 2.5);
      final largeDamagedCount = eLarge.disaster.active!.damages.length;

      expect(largeDamagedCount, greaterThan(smallDamagedCount));
    });
  });

  group('Stage gates & Quests', () {
    test('surviveDisaster and disasterDamage goal checks', () {
      final e = makeEngine(cfg, flatCity: false);
      place(e, 'house', 1);

      const surviveGoal = CityGoal(GoalType.surviveDisaster, count: 1);
      const damageGoal = CityGoal(GoalType.disasterDamage, min: 10);

      expect(e.rules.goalValue!(surviveGoal), 0.0);
      expect(e.rules.goalValue!(damageGoal), 0.0);

      // Trigger and survive disaster
      e.triggerDisaster(DisasterType.minorLeak, isClimactic: false, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      tickFor(e, 3.5);
      e.s.coins = 10000.0;
      e.repairAllDisasters();

      expect(e.disastersSurvived, 1);
      expect(e.rules.goalValue!(surviveGoal), 1.0);
      expect(e.rules.goalValue!(damageGoal), 10.0);
    });
  });

  group('Ads integration', () {
    test('disasterActive flag, AdMoment.disasterEnd and lowMoney availability', () {
      final ads = FakeAdService();
      addTearDown(ads.dispose);
      final e = makeEngine(cfg, flatCity: false, ads: ads);
      place(e, 'house', 1);

      expect(ads.disasterActive, isFalse);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);

      // Start disaster
      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0, impactDuration: 1.0);
      expect(ads.disasterActive, isTrue);
      // lowMoney ad is unavailable during disaster
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.unavailable);
      // emergencyHelp remains available
      expect(ads.rewardedStatusFor(RewardedKind.emergencyHelp), RewardedStatus.ready);

      // Resolve disaster
      tickFor(e, 3.5);
      e.s.coins = 1e12; // repairs are priced in minutes of income: stage 1 income is now much larger
      e.repairAllDisasters();

      expect(ads.disasterActive, isFalse);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
    });
  });

  group('Shelter building config', () {
    test('shelter exists in stage 1, 2, 3 utility zone with 3 levels', () {
      for (var s = 0; s < 3; s++) {
        final c = cfg.city(s)!;
        final shelter = c.type('shelter');
        expect(shelter, isNotNull, reason: 'shelter in stage ${s + 1}');
        expect(shelter!.zone, 'utility');
        expect(shelter.maxLevel, 3);
        expect(shelter.levels.length, 3);
      }
    });

    test('shelter can be built on a utility parcel', () {
      final e = makeEngine(cfg, flatCity: false);
      final parcelIdx = place(e, 'shelter', 1);
      expect(parcelIdx, greaterThanOrEqualTo(0));
      expect(e.s.city.parcels[parcelIdx].type, 'shelter');
      expect(e.s.city.countOf('shelter'), 1);
    });
  });
}
