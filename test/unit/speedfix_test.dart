import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_limits.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg();

  group('Speedfix Unit Tests - Ads, Cooldowns & Anti-Tamper', () {
    test('Optional rewarded ads have no cooldown and no cap: any number in a row stays free (owner order 2026-12-12)', () {
      final fakeNow = DateTime(2026, 11, 1, 12, 0, 0);
      final limits = RewardedLimits(now: () => fakeNow, counters: AdCounters());
      for (var i = 0; i < 100; i++) {
        for (final k in RewardedKind.values) {
          expect(limits.statusFor(k), isNull, reason: '${k.name} #$i');
          limits.recordEnded(k, shown: true, earned: true);
        }
      }
    });

    test('Anti-tamper: a clock moved back does not reset the shop daily counter that is left (gem exchanges)', () {
      final state = GameState(cfg, stage: 0);
      state.checkShopDailyReset(20261102);
      state.gemExchangesToday = 2;
      // Rewind the clock to yesterday: 20261101
      state.checkShopDailyReset(20261101);
      expect(state.gemExchangesToday, 2);
      // the next real day resets it
      state.checkShopDailyReset(20261103);
      expect(state.gemExchangesToday, 0);
    });

    test('Static quest and trophy rewards invariance under income shifts', () {
      final engine = makeEngine(cfg, stage: 0);
      final initialIncome = engine.incomePerSecond;

      final quest0Reward = engine.questView(0)!.reward;
      expect(quest0Reward, greaterThan(0));

      // Artificially increase building income 100x
      engine.s.levels[0] = 45;
      expect(engine.incomePerSecond, greaterThan(initialIncome * 10));

      // Quest reward is fixed in config, strictly unchanged
      expect(engine.questView(0)!.reward, quest0Reward);

      // Claim quest: reward given matches exact view value
      final coinsBefore = engine.coins;
      final paid = engine.claimQuest(0);
      expect(paid, quest0Reward);
      expect(engine.coins - coinsBefore, quest0Reward);
    });

    test('500-cycle stress test on FakeAdService with global cooldown', () async {
      final service = FakeAdService();
      for (var i = 0; i < 500; i++) {
        final kind = RewardedKind.values[i % RewardedKind.values.length];
        await service.showRewarded(kind);
      }
      expect(service.rewardedShown, greaterThan(0));
    });
  });

  group('Speedfix Unit Tests - Climactic Disaster Enforcements', () {
    test('Stage completion strictly blocked until climactic disaster is resolved', () {
      final engine = makeEngine(cfg, stage: 0);

      // Add built parcels to the city
      engine.s.city.parcels[0] = ParcelSlot(type: 'house', level: 1, state: ParcelState.built);
      engine.s.city.parcels[1] = ParcelSlot(type: 'well', level: 1, state: ParcelState.built);

      // Max out all buildings and fulfill objectives
      for (var b = 0; b < engine.lanes; b++) {
        engine.s.levels[b] = engine.cap;
      }
      engine.s.finalHandedOut = true;
      for (final g in engine.rules.finalGoals) {
        forceGoal(engine, g);
      }
      makeContent(engine);
      for (final g in engine.rules.finalGoals) {
        if (g.type == GoalType.satisfaction) engine.s.city.held[g.min] = g.seconds + 1.0;
      }

      // Disaster not resolved yet: stageReady MUST be false
      expect(engine.disaster.stageClimacticResolved, isFalse);
      expect(engine.stageReady, isFalse);

      // Trigger climactic disaster and verify warning duration >= 180s
      engine.triggerDisaster(DisasterType.flood, isClimactic: true);
      expect(engine.disaster.hasActiveDisaster, isTrue);
      expect(engine.disaster.active!.warningDuration, greaterThanOrEqualTo(180.0));
      expect(engine.stageReady, isFalse);

      // Fast forward through warning, prep, impact
      // played finale (R2): 180 s warning + 45 s preparation + 3 waves, then recovery
      for (var i = 0; i < 600 && engine.disaster.active?.phase != DisasterPhase.recovery; i++) {
        tickFor(engine, 1.0);
      }
      expect(engine.disaster.active!.phase, DisasterPhase.recovery);
      expect(engine.stageReady, isFalse);

      // Repair all damaged parcels
      engine.s.coins = 1e18; // the repair bill is minutes of the (max-level) income: far above 1e9
      final repaired = engine.repairAllDisasters();
      expect(repaired, greaterThanOrEqualTo(0));

      // Once all damage is repaired, disaster resolves; the village then has to be happy again (inertia + the held
      // satisfaction goal of stage 1) before stageReady activates.
      expect(engine.disaster.stageClimacticResolved, isTrue);
      tickFor(engine, 400.0);
      // nobody sent a crew: the damage goal of the city (R2) is missed, so the stage is not ready until a replay does better
      expect(engine.stageReady, isFalse);
      engine.disaster.lastDisasterDamage = 0; // what a well played replay leaves (the replay itself is covered in crews_test)
      tickFor(engine, 5.0);
      expect(engine.stageReady, isTrue);
    });

    test('Progress-based scheduling: the city 1 finale starts when the claimed quests reach economy.json climacticDisaster.stage1Claimed', () {
      final engine = makeEngine(cfg, stage: 0);
      expect(engine.disaster.firstDisasterTriggered, isFalse);

      // Advance stagePlayTime to 60s (well below 900s time trigger)
      tickFor(engine, 60.0);
      expect(engine.disaster.firstDisasterTriggered, isFalse);

      // 12 claimed quests (shelter unlocked) no longer start it: the finale is the end of the village
      engine.s.questsClaimed = 12;
      tickFor(engine, 1.0);
      expect(engine.disaster.firstDisasterTriggered, isFalse);
      engine.s.questsClaimed = engine.cfg.climacticStage1Claimed;
      tickFor(engine, 1.0);

      // Disaster automatically triggers by progress
      expect(engine.disaster.firstDisasterTriggered, isTrue);
      expect(engine.disaster.hasActiveDisaster, isTrue);
      expect(engine.disaster.active!.type, DisasterType.flood);
      expect(engine.disaster.active!.warningDuration, greaterThanOrEqualTo(180.0));
    });
  });
}
