import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/new_term.dart';
import 'package:omranha/game/region.dart';

void main() {
  final cfg = NewTermConfig.fromString(File('assets/config/new_term.json').readAsStringSync());
  final rcfg = RegionConfig.fromString(File('assets/config/region.json').readAsStringSync());

  RegionState doneRegion({bool full = true}) {
    final r = RegionState();
    for (final c in rcfg.cities) {
      r.report(rcfg, c.id, CityResult(finished: true, goalsAll: full, masteryMet: full));
    }
    return r;
  }

  test('config: >= 12 charter conditions, conflicts reference real ids and are symmetric', () {
    expect(cfg.conditions.length, greaterThanOrEqualTo(12));
    for (final c in cfg.conditions.values) {
      expect(c.effects, isNotEmpty);
      expect(c.rewardPct, greaterThan(0));
      for (final x in c.conflicts) {
        expect(cfg.conditions[x], isNotNull);
        expect(cfg.conditions[x]!.conflicts, contains(c.id));
      }
    }
    expect(cfg.resets, isNotEmpty);
    expect(cfg.keeps, contains('council_levels'));
    expect(cfg.keeps, contains('banked_stars'));
  });

  test('permanent income bonus: 0 at start, rising, always below the cap', () {
    expect(cfg.permanentIncomePct(0), 0);
    var prev = 0.0;
    for (var n = 1; n <= 500; n++) {
      final v = cfg.permanentIncomePct(n);
      expect(v, greaterThan(prev));
      expect(v, lessThan(cfg.incomeCapPct));
      prev = v;
    }
    expect(cfg.permanentIncomePct(5), closeTo(30, 1e-9));
    // the first terms matter most (replay is worth it), later ones add little
    expect(cfg.permanentIncomePct(1), greaterThan((cfg.permanentIncomePct(21) - cfg.permanentIncomePct(20)) * 5));
  });

  test('charter slots and validation', () {
    expect(cfg.slots(0), 1);
    expect(cfg.slots(1), 2);
    expect(cfg.slots(2), 3);
    expect(cfg.slots(9), cfg.maxSlots);
    expect(cfg.checkCharter(['scarce_water'], 1), CharterCheck.ok);
    expect(cfg.checkCharter([], 1), CharterCheck.ok);
    expect(cfg.checkCharter(['scarce_water', 'fewer_plots'], 1), CharterCheck.tooMany);
    expect(cfg.checkCharter(['nope'], 2), CharterCheck.unknown);
    expect(cfg.checkCharter(['scarce_water', 'scarce_water'], 2), CharterCheck.duplicate);
    expect(cfg.checkCharter(['more_incidents', 'stormy_season'], 2), CharterCheck.conflict);
  });

  test('charter reward and effects; reward is capped', () {
    expect(cfg.charterRewardPct(['scarce_water', 'fewer_plots']), 45);
    expect(cfg.charterEffect(['scarce_water'], 'water_supply_pct'), -25);
    expect(cfg.charterEffect([], 'water_supply_pct'), 0);
    final all = cfg.conditions.keys.toList();
    expect(cfg.charterRewardPct(all), cfg.rewardCapPct);
  });

  test('completion stars: harder charter pays more, later terms pay a bit less, never below the floor', () {
    final plain = cfg.completionStars(regionStars: 15, termsCompleted: 1, charter: []);
    final hard = cfg.completionStars(regionStars: 15, termsCompleted: 1, charter: ['fewer_plots', 'slow_economy', 'no_helpers']);
    expect(hard, greaterThan(plain));
    final late = cfg.completionStars(regionStars: 15, termsCompleted: 30, charter: []);
    expect(late, lessThan(plain));
    expect(late, greaterThan(0));
    final first = cfg.completionStars(regionStars: 15, termsCompleted: 0, charter: []);
    expect(first, plain + cfg.firstCompletionBonus + 1); // 12 -> first has factor 1.0 vs 0.96 (floor 11)
    expect(cfg.completionStars(regionStars: 15, termsCompleted: 0, charter: [], councilStarBonusPct: 15), greaterThan(first));
  });

  test('cannot start before the campaign is done; invalid charter changes nothing', () {
    final s = NewTermState();
    final partial = RegionState()..report(rcfg, 'village', const CityResult(finished: true));
    expect(s.canStart(rcfg, partial), isFalse);
    expect(s.completeAndStartNext(cfg: cfg, rcfg: rcfg, region: partial, nextCharter: [], slots: 1), isNull);
    final done = doneRegion();
    expect(s.completeAndStartNext(cfg: cfg, rcfg: rcfg, region: done, nextCharter: ['a', 'b'], slots: 1), isNull);
    expect(s.termsCompleted, 0);
    expect(done.totalStars, 15);
  });

  test('a term transition banks stars, resets the region, keeps history, locks the new charter', () {
    final s = NewTermState()..addPlay(3600 * 16);
    final region = doneRegion();
    expect(s.earnedStars(region), 15);
    final t = s.completeAndStartNext(
        cfg: cfg, rcfg: rcfg, region: region, nextCharter: ['scarce_water'], slots: 1)!;
    expect(t.bankedRegionStars, 15);
    expect(t.completionStars, cfg.completionStars(regionStars: 15, termsCompleted: 0, charter: []));
    expect(s.bankedStars, t.totalBanked);
    expect(s.termsCompleted, 1);
    expect(s.charter, ['scarce_water']);
    expect(s.termSeconds, 0);
    expect(s.bestTermSeconds, 3600 * 16);
    expect(region.totalStars, 0);
    expect(s.earnedStars(region), s.bankedStars); // nothing lost, nothing double counted
    expect(s.history.length, 1);
    // the second term is rewarded for the charter played
    s.addPlay(7200);
    final region2 = doneRegion();
    final t2 = s.completeAndStartNext(cfg: cfg, rcfg: rcfg, region: region2, nextCharter: [], slots: 1)!;
    expect(t2.completionStars, cfg.completionStars(regionStars: 15, termsCompleted: 1, charter: ['scarce_water']));
    expect(s.bestTermSeconds, 7200);
    expect(s.charter, isEmpty);
  });

  test('replay stays worthwhile and bounded over 100 terms', () {
    final s = NewTermState();
    var perTerm = <int>[];
    for (var i = 0; i < 100; i++) {
      final region = doneRegion();
      final t = s.completeAndStartNext(cfg: cfg, rcfg: rcfg, region: region, nextCharter: [], slots: 1)!;
      perTerm.add(t.totalBanked);
    }
    expect(perTerm.every((x) => x >= 15 + 6), isTrue); // region stars alone always pay 15
    expect(s.permanentIncomeMultiplier(cfg), lessThan(1 + cfg.incomeCapPct / 100));
    expect(s.history.length, cfg.historyMax);
  });

  test('save round trip and defaults for a published save', () {
    final s = NewTermState()..addPlay(10);
    s.completeAndStartNext(cfg: cfg, rcfg: rcfg, region: doneRegion(), nextCharter: ['fewer_plots'], slots: 1);
    final back = NewTermState.fromJson(json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
    expect(back.termsCompleted, 1);
    expect(back.bankedStars, s.bankedStars);
    expect(back.charter, ['fewer_plots']);
    expect(back.history.length, 1);
    final fresh = NewTermState.fromJson(null);
    expect(fresh.termsCompleted, 0);
    expect(fresh.bankedStars, 0);
    expect(fresh.permanentIncomeMultiplier(cfg), 1.0);
  });
}
