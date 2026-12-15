import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/region.dart';

void main() {
  final cfg = RegionConfig.fromString(File('assets/config/region.json').readAsStringSync());

  const finish = CityResult(finished: true);
  const full = CityResult(finished: true, goalsAll: true, masteryMet: true, finaleStars: 3);

  test('config: five cities in order, 15 stars, unlocks reachable, milestones within range', () {
    expect(cfg.cities.map((c) => c.id), ['village', 'town', 'city', 'harbor', 'green_city']);
    expect(cfg.maxStars, 15);
    var prev = -1;
    for (final c in cfg.cities) {
      expect(c.unlockStars, greaterThanOrEqualTo(prev));
      prev = c.unlockStars;
    }
    // unlocking city N never needs more stars than the earlier cities can give
    for (var i = 1; i < cfg.cities.length; i++) {
      expect(cfg.cities[i].unlockStars, lessThanOrEqualTo(i * cfg.maxStarsPerCity));
    }
    for (final m in cfg.milestones) {
      expect(m.stars, lessThanOrEqualTo(cfg.maxStars));
    }
  });

  test('fresh region: only the first city is open', () {
    final r = RegionState();
    expect(r.isUnlocked(cfg, 'village'), isTrue);
    expect(r.isUnlocked(cfg, 'town'), isFalse);
    expect(r.setActive(cfg, 'town'), isFalse);
    expect(r.activeCity, 'village');
    expect(r.isUnlocked(cfg, 'nope'), false);
  });

  test('finishing opens the next city; star gates need the stars too', () {
    final r = RegionState();
    expect(r.report(cfg, 'village', finish), 1);
    expect(r.isUnlocked(cfg, 'town'), isTrue);
    expect(r.setActive(cfg, 'town'), isTrue);
    expect(r.report(cfg, 'town', finish), 1);
    // city 3 needs 3 stars: only 2 so far
    expect(r.isUnlocked(cfg, 'city'), isFalse);
    expect(r.starsMissing(cfg, 'city'), 1);
    expect(r.report(cfg, 'village', const CityResult(goalsAll: true)), 1);
    expect(r.isUnlocked(cfg, 'city'), isTrue);
  });

  test('goals and mastery only count once finished; stars never go down; no double counting', () {
    final r = RegionState();
    expect(r.report(cfg, 'village', const CityResult(goalsAll: true, masteryMet: true)), 0);
    expect(r.starsOf('village'), 0);
    expect(r.report(cfg, 'village', full), 3);
    expect(r.report(cfg, 'village', full), 0);
    expect(r.report(cfg, 'village', const CityResult()), 0);
    expect(r.starsOf('village'), 3);
    expect(r.report(cfg, 'ghost', full), 0);
  });

  test('bests only improve', () {
    final r = RegionState();
    r.report(cfg, 'village', const CityResult(finished: true, finaleStars: 2, refIncomePerSec: 10, playSeconds: 5000));
    r.report(cfg, 'village', const CityResult(finished: true, finaleStars: 1, refIncomePerSec: 5, playSeconds: 7000));
    final rec = r.recordOf('village');
    expect(rec.bestFinaleStars, 2);
    expect(rec.bestRefIncomePerSec, 10);
    expect(rec.bestPlaySeconds, 5000);
  });

  test('income bonus: per star, boosted by council, capped', () {
    final r = RegionState();
    expect(r.incomePct(cfg), 0);
    for (final c in cfg.cities) {
      r.report(cfg, c.id, full);
    }
    expect(r.totalStars, 15);
    expect(r.incomePct(cfg), closeTo(7.5, 1e-9));
    expect(r.incomePct(cfg, councilRegionPct: 15), closeTo(8.625, 1e-9));
    expect(r.incomePct(cfg, councilRegionPct: 10000), cfg.incomeCapPct);
  });

  test('milestones claim once', () {
    final r = RegionState();
    expect(r.readyMilestones(cfg), isEmpty);
    r.report(cfg, 'village', full);
    final ready = r.readyMilestones(cfg);
    expect(ready.map((m) => m.id), ['m3']);
    expect(r.claimMilestone(cfg, 'm6'), isNull);
    final reward = r.claimMilestone(cfg, 'm3');
    expect(reward, isNotNull);
    expect(reward!.gems, greaterThan(0));
    expect(r.claimMilestone(cfg, 'm3'), isNull);
    expect(r.readyMilestones(cfg), isEmpty);
  });

  test('campaignDone and resetForNewTerm', () {
    final r = RegionState();
    for (final c in cfg.cities) {
      r.report(cfg, c.id, finish);
    }
    expect(r.campaignDone(cfg), isTrue);
    r.claimedMilestones.add('m3');
    r.activeCity = 'harbor';
    expect(r.resetForNewTerm(), 5);
    expect(r.totalStars, 0);
    expect(r.activeCity, 'village');
    expect(r.claimedMilestones, isEmpty);
    expect(r.campaignDone(cfg), isFalse);
  });

  test('legacy migration: completed stages become finished cities with goals', () {
    final r = RegionState();
    final g = r.migrateLegacy(cfg, stagesCompleted: 2, finaleStars: [3, 1, 0, 0, 0]);
    expect(g, 5); // village 3 (finale 3 = mastery), town 2
    expect(r.starsOf('village'), 3);
    expect(r.starsOf('town'), 2);
    expect(r.starsOf('city'), 0);
    expect(r.activeCity, 'city');
    expect(r.isUnlocked(cfg, 'city'), isTrue);
    // idempotent
    expect(r.migrateLegacy(cfg, stagesCompleted: 2, finaleStars: [3, 1]), 0);
    // fresh legacy save at stage 0 grants nothing
    final f = RegionState();
    expect(f.migrateLegacy(cfg, stagesCompleted: 0), 0);
    expect(f.activeCity, 'village');
    // all three stages done: harbor is open (6 stars >= 5)
    final all = RegionState()..migrateLegacy(cfg, stagesCompleted: 3);
    expect(all.activeCity, 'harbor');
    expect(all.isUnlocked(cfg, 'harbor'), isTrue); // 6 stars >= 5 and city 3 finished
  });

  test('save round trip', () {
    final r = RegionState();
    r.report(cfg, 'village', full);
    r.report(cfg, 'town', finish);
    r.claimMilestone(cfg, 'm3');
    r.activeCity = 'town';
    final back = RegionState.fromJson(json.decode(json.encode(r.toJson())) as Map<String, dynamic>);
    expect(back.totalStars, 4);
    expect(back.claimedMilestones, {'m3'});
    expect(back.activeCity, 'town');
    expect(back.recordOf('village').bestFinaleStars, 3);
    expect(RegionState.fromJson(null).totalStars, 0);
  });
}
