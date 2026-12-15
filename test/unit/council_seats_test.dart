import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R6 item 5: the council nodes of the last later-update group work (district managers, decor spots, challenge reward,
/// term stars, charter slots, landmark discount).
void main() {
  final cfg = loadCfg();

  test('all seven nodes can be bought: none is held back as "later"', () {
    for (final id in ['svc_districts', 'svc_managers', 'ppl_decor', 'ppl_challenge', 'leg_stars', 'leg_charter', 'leg_landmark']) {
      final e = makeEngine(cfg);
      expect(e.councilNodeActive(id), isTrue, reason: id);
    }
  });

  group('district managers', () {
    test('no seat without the council, seats are limited, a manager sits in one district only', () {
      final e = makeEngine(cfg, stage: 1, coins: 1e12);
      e.s.questsClaimed = 99;
      e.s.city.districts.addAll([for (final d in e.districts) d.id]);
      e.refreshCity();
      final m = cfg.managers.managers.map((x) => x.id).toList();
      expect(e.districtManagerSlots, 0);
      expect(e.seatDistrictManager('core', m[0]), isFalse);
      e.s.council.bought['svc_districts'] = 1;
      expect(e.districtManagerSlots, 1);
      expect(e.seatDistrictManager('core', m[0]), isTrue);
      expect(e.seatDistrictManager('east', m[1]), isFalse, reason: 'one seat only');
      expect(e.seatDistrictManager('core', m[1]), isTrue, reason: 'the seat can change hands');
      e.s.council.bought['svc_districts'] = 2;
      expect(e.seatDistrictManager('east', m[1]), isTrue, reason: 'moves him');
      expect(e.districtManagerOf('core'), isNull);
      expect(e.districtManagerOf('east'), m[1]);
      expect(e.seatDistrictManager('core', null), isFalse);
      expect(e.seatDistrictManager('nowhere', m[0]), isFalse);
      expect(e.seatDistrictManager('east', 'nobody'), isFalse);
    });

    test('a seated manager lifts the shops of his district and the seat is saved', () {
      final e = makeEngine(cfg, stage: 0, coins: 1e12);
      e.s.council.bought['svc_districts'] = 1;
      e.s.questsClaimed = 99;
      e.s.city.districts.addAll([for (final d in e.districts) d.id]);
      e.refreshCity();
      final p = e.suggestParcel('shop')!;
      expect(e.startBuild(p, 'shop'), isTrue);
      for (var i = 0; i < 200; i++) {
        e.tick(0.5);
      }
      e.refreshCity();
      final before = e.budgetPerSecond;
      final district = e.cityCfg!.parcels[p].district;
      expect(e.seatDistrictManager(district, cfg.managers.managers.first.id), isTrue);
      expect(e.budgetPerSecond, greaterThan(before));
      final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
      expect(back.districtMgr[district], cfg.managers.managers.first.id);
    });
  });

  group('decor spots', () {
    test('base spot plus the council; a shown piece adds satisfaction; saved', () {
      final e = makeEngine(cfg);
      e.s.decor.addAll(['pond', 'bench_set']);
      final base = e.metaEffect('satisfaction_pct');
      expect(e.decorSpots, cfg.challengesCfg!.decorBaseSlots);
      expect(e.toggleDecor('pond'), isTrue);
      expect(e.toggleDecor('bench_set'), isFalse, reason: 'spot used');
      expect(e.toggleDecor('not_owned'), isFalse);
      expect(e.metaEffect('satisfaction_pct'), closeTo(base + cfg.challengesCfg!.decorSatisfactionPctEach, 1e-9));
      e.s.council.bought['ppl_decor'] = 1;
      expect(e.decorSpots, cfg.challengesCfg!.decorBaseSlots + 2);
      expect(e.toggleDecor('bench_set'), isTrue);
      final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
      expect(back.decorShown, ['pond', 'bench_set']);
      expect(e.toggleDecor('pond'), isTrue);
      expect(e.s.decorShown, ['bench_set']);
    });
  });

  test('challenge reward, term stars, charter slots and landmark discount follow the council', () {
    final e = makeEngine(cfg);
    final slots0 = e.charterSlots;
    e.s.council.bought['leg_charter'] = 1;
    expect(e.charterSlots, slots0 + 1);
    expect(e.metaEffect('term_star_bonus_pct'), 0);
    e.s.council.bought['leg_stars'] = 2;
    expect(e.metaEffect('term_star_bonus_pct'), 10);
    e.s.council.bought['ppl_challenge'] = 1;
    expect(e.metaEffect('challenge_reward_pct'), 10);
    e.s.council.bought['leg_landmark'] = 3;
    expect(e.metaEffect('landmark_discount_pct'), 15);
  });
}
