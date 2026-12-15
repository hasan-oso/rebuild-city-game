import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/council.dart';

CouncilConfig load() => CouncilConfig.fromString(File('assets/config/council.json').readAsStringSync());

void main() {
  final cfg = load();

  test('tree has >= 30 nodes, valid prerequisites, no cycles, sane total cost', () {
    expect(cfg.nodes.length, greaterThanOrEqualTo(30));
    for (final n in cfg.nodes.values) {
      expect(n.costs, isNotEmpty);
      expect(n.effects, isNotEmpty);
      for (final r in n.requires.entries) {
        final p = cfg.nodes[r.key];
        expect(p, isNotNull, reason: '${n.id} requires unknown ${r.key}');
        expect(r.value, inInclusiveRange(1, p!.maxLevel));
        expect(p.tier, lessThanOrEqualTo(n.tier), reason: '${n.id} prerequisite tier');
        expect(r.key, isNot(n.id));
      }
    }
    expect(cfg.totalStarCost, inInclusiveRange(200, 400));
  });

  test('buy: needs stars, prerequisite and term; spends exactly the price', () {
    final s = CouncilState();
    expect(s.buy(cfg, 'nope', earnedStars: 99, termsCompleted: 9), CouncilBuyResult.unknownNode);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 0, termsCompleted: 0), CouncilBuyResult.notEnoughStars);
    expect(s.buy(cfg, 'eco_income_2', earnedStars: 50, termsCompleted: 0), CouncilBuyResult.needsPrerequisite);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 10, termsCompleted: 0), CouncilBuyResult.ok);
    expect(s.spentStars, 1);
    expect(s.availableStars(10), 9);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 10, termsCompleted: 0), CouncilBuyResult.ok);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 10, termsCompleted: 0), CouncilBuyResult.ok);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 10, termsCompleted: 0), CouncilBuyResult.maxLevel);
    expect(s.spentStars, 6);
    expect(s.buy(cfg, 'eco_income_2', earnedStars: 40, termsCompleted: 0), CouncilBuyResult.ok);
    // tier-3 node: needs a completed term
    final t = CouncilState();
    for (final id in ['eco_income_1', 'eco_income_2']) {
      for (var i = 0; i < 3; i++) {
        t.buy(cfg, id, earnedStars: 999, termsCompleted: 0);
      }
    }
    expect(t.buy(cfg, 'eco_income_3', earnedStars: 999, termsCompleted: 0), CouncilBuyResult.needsTerm);
    expect(t.buy(cfg, 'eco_income_3', earnedStars: 999, termsCompleted: 1), CouncilBuyResult.ok);
  });

  test('failed buy never mutates', () {
    final s = CouncilState();
    s.buy(cfg, 'eco_income_2', earnedStars: 99, termsCompleted: 0);
    expect(s.spentStars, 0);
    expect(s.bought, isEmpty);
  });

  test('effects add per level and respect caps', () {
    final s = CouncilState();
    expect(s.effect(cfg, 'income_pct'), 0);
    s.granted['eco_income_1'] = 3;
    expect(s.effect(cfg, 'income_pct'), 9);
    expect(s.multiplier(cfg, 'income_pct'), closeTo(1.09, 1e-9));
    // everything maxed: every capped key stays under its cap and the income cap holds
    final all = CouncilState();
    for (final n in cfg.nodes.values) {
      all.granted[n.id] = n.maxLevel;
    }
    for (final e in cfg.effectCaps.entries) {
      expect(all.effect(cfg, e.key), lessThanOrEqualTo(e.value));
    }
    expect(all.effect(cfg, 'income_pct'), lessThanOrEqualTo(40));
  });

  test('buying the whole tree costs exactly totalStarCost', () {
    final s = CouncilState();
    var guard = 0;
    var bought = true;
    while (bought && guard++ < 500) {
      bought = false;
      for (final n in cfg.nodes.values) {
        if (s.buy(cfg, n.id, earnedStars: 100000, termsCompleted: 5) == CouncilBuyResult.ok) bought = true;
      }
    }
    expect(s.spentStars, cfg.totalStarCost);
    for (final n in cfg.nodes.values) {
      expect(s.levelOf(n.id), n.maxLevel);
    }
  });

  test('granted levels make later levels cost the higher price and cap at max', () {
    final s = CouncilState()..granted['eco_income_1'] = 2;
    expect(s.nextCost(cfg, 'eco_income_1'), 3);
    expect(s.buy(cfg, 'eco_income_1', earnedStars: 5, termsCompleted: 0), CouncilBuyResult.ok);
    expect(s.levelOf('eco_income_1'), 3);
    expect(s.nextCost(cfg, 'eco_income_1'), isNull);
  });

  test('legacy migration: honours levels, overflow and managers pay gems, capped, idempotent', () {
    final m = cfg.migrateLegacy(
      generalUpgrades: {'water_pipes': 5, 'rain_drains': 2, 'unknown_old': 3},
      managerLevels: {'baker': 4, 'chef': 1},
      managerCards: {'baker': 10, 'chef': 3},
    );
    expect(m.grantedLevels['svc_range_1'], 3);
    expect(m.grantedLevels['cr_damage_1'], 2);
    expect(m.grantedLevels.containsKey('unknown_old'), isFalse);
    // overflow 2 levels * 8 + baker 3 levels * 6 + cards 13 * 2 = 16 + 18 + 26
    expect(m.gems, 60);
    final s = CouncilState()..applyMigration(m);
    s.applyMigration(m);
    expect(s.levelOf('svc_range_1'), 3);
    expect(s.spentStars, 0);
    final huge = cfg.migrateLegacy(managerCards: {'a': 100000});
    expect(huge.gems, cfg.maxCompensationGems);
  });

  test('every legacy upgrade id maps to an existing node', () {
    final ids = cfg.legacyUpgradeMap;
    expect(ids.length, 15);
    for (final v in ids.values) {
      expect(cfg.nodes.containsKey(v), isTrue);
    }
  });

  test('save round trip, respec, sanitize', () {
    final s = CouncilState();
    s.buy(cfg, 'cr_warning', earnedStars: 9, termsCompleted: 0);
    s.granted['svc_range_1'] = 1;
    final j = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
    final r = CouncilState.fromJson(j);
    expect(r.levelOf('cr_warning'), 1);
    expect(r.levelOf('svc_range_1'), 1);
    expect(r.spentStars, 1);
    expect(CouncilState.fromJson(null).bought, isEmpty);
    r.bought['ghost'] = 4;
    r.bought['cr_warning'] = 99;
    r.sanitize(cfg);
    expect(r.bought.containsKey('ghost'), isFalse);
    expect(r.bought['cr_warning'], 3);
    expect(r.respec(), 1);
    expect(r.levelOf('cr_warning'), 0);
    expect(r.levelOf('svc_range_1'), 1);
  });
}
