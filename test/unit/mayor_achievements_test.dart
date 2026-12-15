import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/mayor_achievements.dart';

void main() {
  final cfg = MayorConfig.fromString(File('assets/config/mayor_achievements.json').readAsStringSync());
  // the strings live in the ARB files since the wiring (R8): key -> {en, ar, tr}
  final arbs = {
    for (final lang in ['en', 'ar', 'tr']) lang: jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>,
  };
  final l10n = <String, Map<String, dynamic>>{
    for (final k in arbs['en']!.keys)
      if (!k.startsWith('@') && !k.startsWith('_') && arbs.values.every((m) => m.containsKey(k))) k: {for (final e in arbs.entries) e.key: e.value[k]},
  };

  test('config: >= 30 achievements, rising targets, known counters, >= 12 ranks, rising points', () {
    expect(cfg.achievements.length, greaterThanOrEqualTo(30));
    expect(cfg.ranks.length, greaterThanOrEqualTo(12));
    final ids = <String>{};
    for (final a in cfg.achievements) {
      expect(ids.add(a.id), isTrue);
      expect(kMayorCounterKeys, contains(a.counter), reason: a.id);
      expect(a.targets[1], greaterThan(a.targets[0]));
      expect(a.targets[2], greaterThan(a.targets[1]));
    }
    expect(cfg.counterKeys, kMayorCounterKeys, reason: 'the documented key list is exactly what the config reads');
    for (var i = 1; i < cfg.ranks.length; i++) {
      expect(cfg.ranks[i].points, greaterThan(cfg.ranks[i - 1].points));
    }
    expect(cfg.ranks.first.points, 0);
    expect(cfg.tiers[2].reward.coinMinutes, greaterThan(cfg.tiers[0].reward.coinMinutes));
    final total = cfg.achievements.length * cfg.tiers.fold<int>(0, (a, t) => a + t.points);
    expect(cfg.ranks.last.points, lessThan(total), reason: 'the top rank is reachable');
    expect(cfg.ranks.last.points, greaterThan(total * 0.5), reason: 'but it takes most of the achievements');
  });

  test('every string exists in en, ar and tr, with placeholders, without percent signs', () {
    final keys = <String>[
      for (final a in cfg.achievements) ...[a.nameKey, a.descKey],
      for (final r in cfg.ranks) r.nameKey,
    ];
    for (final k in keys) {
      final e = l10n[k];
      expect(e, isNotNull, reason: k);
      for (final lang in ['en', 'ar', 'tr']) {
        expect((e![lang] as String).trim(), isNotEmpty, reason: '$k $lang');
      }
    }
    for (final a in cfg.achievements) {
      for (final lang in ['en', 'ar', 'tr']) {
        expect((l10n[a.descKey] as Map)[lang] as String, contains('{target}'), reason: '${a.id} $lang');
      }
    }
    final vcfg = VisitorConfig.fromString(File('assets/config/city_visitors.json').readAsStringSync());
    for (final k in vcfg.kinds) {
      expect(l10n[k.nameKey], isNotNull, reason: k.id);
      expect(l10n[k.textKey], isNotNull, reason: k.id);
    }
    final checked = <String>[
      for (final a in cfg.achievements) ...[a.nameKey, a.descKey],
      for (final r in cfg.ranks) r.nameKey,
      for (final k in vcfg.kinds) ...[k.nameKey, k.textKey],
    ];
    for (final key in checked) {
      for (final lang in ['en', 'ar', 'tr']) {
        final v = l10n[key]![lang] as String;
        expect(v.trim(), isNotEmpty, reason: '$key $lang');
        expect(v.contains('%'), isFalse, reason: '$key $lang has a percent sign');
      }
    }
  });

  test('update: tiers unlock at the targets, several tiers at once, nothing before', () {
    final s = MayorState();
    expect(s.update(cfg, {}), isEmpty);
    final a = cfg.byId('builder')!;
    var u = s.update(cfg, {'buildingsBuilt': a.targets[0] - 1});
    expect(u.where((x) => x.id == 'builder'), isEmpty);
    u = s.update(cfg, {'buildingsBuilt': a.targets[0]});
    expect(u.where((x) => x.id == 'builder').map((x) => x.tier), [0]);
    u = s.update(cfg, {'buildingsBuilt': a.targets[2] + 5});
    expect(u.where((x) => x.id == 'builder').map((x) => x.tier), [1, 2]);
    expect(s.update(cfg, {'buildingsBuilt': a.targets[2] + 99}), isEmpty);
    expect(s.progress(cfg, 'builder').target, isNull);
  });

  test('counters that drop, are NaN, negative or unknown never take a tier away or crash', () {
    final s = MayorState();
    s.update(cfg, {'buildingsBuilt': 500});
    expect(s.reached['builder'], 3);
    s.update(cfg, {
      'buildingsBuilt': 0,
      'upgrades': double.nan,
      'bubblesCollected': -50,
      'nonsense': 4,
      'bestCombo': double.infinity,
    });
    expect(s.reached['builder'], 3);
    expect(s.reached['upgrader'], isNull);
    expect(s.reached['bubbles'], isNull);
    expect(s.reached['combo'], isNull);
    expect(s.progress(cfg, 'bubbles').value, 0);
    expect(s.progress(cfg, 'nope').target, isNull);
  });

  test('claim: one tier at a time, rank points on claim, no double claim, unknown id', () {
    final s = MayorState();
    s.update(cfg, {'buildingsBuilt': 120});
    expect(s.claimable(cfg), ['builder']);
    expect(s.points, 0);
    final c1 = s.claim(cfg, 'builder')!;
    expect(c1.tier, 0);
    expect(c1.reward, cfg.tiers[0].reward);
    expect(s.points, cfg.tiers[0].points);
    final c2 = s.claim(cfg, 'builder')!;
    expect(c2.tier, 1);
    expect(s.claim(cfg, 'builder'), isNull, reason: 'gold not reached');
    expect(s.claim(cfg, 'nope'), isNull);
    expect(s.claimable(cfg), isEmpty);
    expect(s.points, cfg.tiers[0].points + cfg.tiers[1].points);
  });

  test('ad doubling only from the configured tier, coins and gems double, stars do not', () {
    final s = MayorState();
    s.update(cfg, {'buildingsBuilt': 600});
    final b = s.claim(cfg, 'builder', adDoubled: true)!;
    expect(b.doubled, isFalse);
    final sv = s.claim(cfg, 'builder', adDoubled: true)!;
    expect(sv.doubled, isTrue);
    expect(sv.reward.gems, cfg.tiers[1].reward.gems * 2);
    final g = s.claim(cfg, 'builder', adDoubled: true)!;
    expect(g.reward.stars, cfg.tiers[2].reward.stars);
    expect(g.reward.coinMinutes, cfg.tiers[2].reward.coinMinutes * 2);
  });

  test('claimAll pays every reached tier once and reports rank ups', () {
    final s = MayorState();
    final c = <String, num>{};
    for (final a in cfg.achievements) {
      c[a.counter] = a.targets[2];
    }
    s.update(cfg, c);
    final all = s.claimAll(cfg);
    expect(all.length, cfg.achievements.length * 3);
    final total = cfg.achievements.length * cfg.tiers.fold<int>(0, (a, t) => a + t.points);
    expect(s.points, total);
    expect(s.rankIndex(cfg), cfg.ranks.length - 1);
    expect(all.any((x) => x.rankUp), isTrue);
    expect(s.claimAll(cfg), isEmpty);
    var last = 0;
    for (final x in all) {
      expect(x.rankAfter, greaterThanOrEqualTo(last));
      last = x.rankAfter;
    }
  });

  test('ranks and perks: income +1 per rank up to the cap, slots and offline hours at the listed ranks', () {
    expect(cfg.rankIndexFor(0), 0);
    expect(cfg.rankIndexFor(cfg.ranks[3].points - 1), 2);
    expect(cfg.rankIndexFor(cfg.ranks[3].points), 3);
    expect(cfg.rankIndexFor(99999999), cfg.ranks.length - 1);
    expect(cfg.pointsToNextRank(0), cfg.ranks[1].points);
    expect(cfg.pointsToNextRank(99999999), 0);
    expect(cfg.perksFor(0).incomePct, 0);
    expect(cfg.perksFor(5).incomePct, 5);
    expect(cfg.perksFor(cfg.ranks.length - 1).incomePct, lessThanOrEqualTo(12));
    expect(cfg.perksFor(6).extraDailySlots, 0);
    expect(cfg.perksFor(7).extraDailySlots, 1);
    expect(cfg.perksFor(9).offlineHours, 0);
    expect(cfg.perksFor(10).offlineHours, 1);
    expect(cfg.perksFor(-4).incomePct, 0);
    expect(cfg.perksFor(1000).incomePct, 12, reason: 'cap holds');
    final s = MayorState()..points = cfg.ranks[7].points;
    expect(s.perks(cfg).extraDailySlots, 1);
  });

  test('save round trip and tolerant loading', () {
    final s = MayorState();
    s.update(cfg, {'buildingsBuilt': 120, 'bestCombo': 7});
    s.claim(cfg, 'builder');
    final back = MayorState.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(back.toJson(), s.toJson());
    expect(back.claimable(cfg), s.claimable(cfg));
    for (final bad in [
      null,
      3,
      'x',
      <String, dynamic>{},
      {
        'r': 5,
        'c': {'builder': 'z', 'upgrader': 99},
        'p': -4,
        'b': {'a': double.nan},
      },
    ]) {
      final x = MayorState.fromJson(bad);
      expect(x.points, greaterThanOrEqualTo(0));
      x.update(cfg, {'buildingsBuilt': 10});
      x.claimAll(cfg);
    }
    final odd = MayorState.fromJson({
      'c': {'builder': 2},
    });
    expect(odd.reached['builder'], 2, reason: 'a claimed tier is a reached tier');
    expect(odd.claim(cfg, 'builder'), isNull);
  });

  test('config rejects broken tiers and ranks, skips broken achievements', () {
    expect(() => MayorConfig.fromJson({'tiers': [], 'ranks': [{'id': 'a', 'points': 0}]}), throwsFormatException);
    final t = [
      for (final p in [1, 2, 3]) {'id': 't$p', 'points': p},
    ];
    expect(() => MayorConfig.fromJson({'tiers': t, 'ranks': []}), throwsFormatException);
    final c = MayorConfig.fromJson({
      'tiers': t,
      'ranks': [
        {'id': 'b', 'points': 5},
        {'id': 'a', 'points': 0},
      ],
      'achievements': [
        {'id': 'x', 'counter': 'k', 'targets': [1, 2, 3]},
        {'id': 'x', 'counter': 'k', 'targets': [1, 2, 3]},
        {'id': 'y', 'counter': 'k', 'targets': [1]},
        7,
      ],
    });
    expect(c.achievements.length, 1);
    expect(c.ranks.first.id, 'a');
    expect(c.perksFor(1).incomePct, 0);
  });
}
