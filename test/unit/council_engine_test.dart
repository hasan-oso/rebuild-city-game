import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/council.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R4: the council tree and the region really change the numbers of the game (docs/r4-r6-logic.md section 7).
void main() {
  final cfg = loadCfg();

  GameEngine engine({int stage = 0, double? coins}) => makeEngine(cfg, stage: stage, coins: coins ?? 1e6);

  test('income_pct and the region bonus multiply the income of every building and the rent', () {
    final e = engine();
    e.s.levels[0] = 10;
    final base = e.incomeRate(0);
    e.s.council.granted['eco_income_1'] = 3; // +9 %
    expect(e.metaEffect('income_pct'), 9);
    expect(e.incomeRate(0), near(base * 1.09));
    // two stars in the region: +0.5 % each
    e.s.region.records['village'] = (e.s.region.recordOf('village'))
      ..finished = true
      ..goals = true;
    e.s.region.records['town'] = e.s.region.recordOf('town')..finished = true;
    expect(e.regionIncomePct, closeTo(1.5, 1e-9));
    expect(e.incomeRate(0), near(base * 1.09 * 1.015));
  });

  test('the council key caps hold: levels beyond the cap add nothing', () {
    final e = engine();
    e.s.council.granted['eco_income_1'] = 3;
    e.s.council.granted['eco_income_2'] = 3;
    e.s.council.granted['eco_income_3'] = 3;
    expect(e.metaEffect('income_pct'), lessThanOrEqualTo(cfg.councilCfg.effectCaps['income_pct']!));
  });

  test('build and upgrade discounts lower what a building costs', () {
    final plain = engine();
    final cheap = engine();
    cheap.s.council.granted['bld_discount_1'] = 3; // -9 %
    cheap.s.council.granted['bld_upgrade'] = 3; // -9 %
    int free(GameEngine e) => e.suggestParcel('house')!;
    final p1 = free(plain), p2 = free(cheap);
    final a = plain.s.coins, b = cheap.s.coins;
    expect(plain.startBuild(p1, 'house'), isTrue);
    expect(cheap.startBuild(p2, 'house'), isTrue);
    final paidPlain = a - plain.s.coins, paidCheap = b - cheap.s.coins;
    expect(paidCheap, closeTo(paidPlain * 0.91, paidPlain * 1e-9));
    final a2 = plain.s.coins, b2 = cheap.s.coins;
    expect(plain.startUpgrade(p1), isTrue);
    expect(cheap.startUpgrade(p2), isTrue);
    expect(b2 - cheap.s.coins, closeTo((a2 - plain.s.coins) * 0.91, (a2 - plain.s.coins) * 1e-9));
  });

  test('service range raises coverage, upkeep discount lowers upkeep, satisfaction bonus raises the target', () {
    final e = engine();
    makeContent(e);
    final cov = {for (final n in e.needs) n.id: n.coverage};
    final upkeep = e.upkeepPerSecond;
    final sat = e.satisfactionTarget;
    e.s.council.granted['svc_range_1'] = 3; // +12 %
    e.s.council.granted['svc_upkeep'] = 3; // -15 %
    e.s.council.granted['ppl_requests'] = 1;
    e.s.council.granted['ppl_satisfaction'] = 3; // +9 %
    e.refreshCity();
    for (final n in e.needs) {
      if (cov[n.id]! > 0 && n.id != 'housing') expect(n.coverage, greaterThanOrEqualTo(cov[n.id]!), reason: n.id);
    }
    if (upkeep > 0) expect(e.upkeepPerSecond, lessThan(upkeep));
    expect(e.satisfactionTarget, greaterThanOrEqualTo(sat));
  });

  test('offline cap grows with the council', () {
    final plain = engine(), plus = engine();
    for (final e in [plain, plus]) {
      e.s.levels[0] = 10;
      e.s.autoUnlocked[0] = true;
    }
    plus.s.council.granted['eco_offline'] = 3; // +6 hours
    final a = plain.applyOffline(30 * 3600);
    final b = plus.applyOffline(30 * 3600);
    expect(b, greaterThan(a));
    expect(b / a, closeTo((cfg.offlineCapHours + 6) / cfg.offlineCapHours, 0.01));
  });

  test('collect bonus pays more per bubble; start coins raise the purse of a new stage', () {
    final plain = engine(), plus = engine();
    for (final e in [plain, plus]) {
      e.s.levels[0] = 10;
      e.s.pending[0] = 1000;
    }
    plus.s.council.granted['eco_collect'] = 3; // +12 %
    expect(plus.collectBuilding(0), closeTo(plain.collectBuilding(0) * 1.12, 1e-6));
    final p = makeEngine(cfg), q = makeEngine(cfg);
    q.s.council.granted['eco_offline'] = 1;
    q.s.council.granted['eco_start'] = 2; // +50 %
    p.startStage(1);
    q.startStage(1);
    expect(q.s.coins, near(p.s.coins * 1.5));
  });

  test('buying: stars pay, prerequisites and the cap hold, spent stars are tracked, respec refunds', () {
    final e = engine();
    expect(e.earnedStars, 0);
    expect(e.buyCouncil('eco_income_1'), CouncilBuyResult.notEnoughStars);
    e.s.region.records['village'] = e.s.region.recordOf('village')
      ..finished = true
      ..goals = true
      ..mastery = true;
    e.s.region.records['town'] = e.s.region.recordOf('town')..finished = true;
    expect(e.earnedStars, 4);
    expect(e.hasCouncilPurchase, isTrue);
    expect(e.buyCouncil('eco_income_2'), CouncilBuyResult.needsPrerequisite);
    final events = record(e);
    expect(e.buyCouncil('eco_income_1'), CouncilBuyResult.ok); // 1 star
    expect(e.buyCouncil('eco_income_1'), CouncilBuyResult.ok); // 2 stars
    expect(e.availableStars, 1);
    expect(e.buyCouncil('eco_income_1'), CouncilBuyResult.notEnoughStars); // costs 3
    expect(events.whereType<CouncilBought>().length, 2);
    expect(e.metaEffect('income_pct'), 6);
    expect(e.respecCouncil(), 3);
    expect(e.availableStars, 4);
    expect(e.metaEffect('income_pct'), 0);
  });

  // R6 changed this on purpose: the seven nodes that waited for later systems (district managers, decor, challenges,
  // term stars, charter, landmarks) are wired now, so none is held back; they follow the normal rules (requirements, stars).
  test('R6: no node is held back as "later"; svc_districts follows its requirement like every other node', () {
    final e = engine();
    e.s.region.records['village'] = e.s.region.recordOf('village')
      ..finished = true
      ..goals = true
      ..mastery = true;
    for (final id in ['svc_districts', 'svc_managers', 'ppl_decor', 'ppl_challenge', 'leg_stars', 'leg_charter', 'leg_landmark']) {
      expect(e.councilNodeActive(id), isTrue, reason: id);
    }
    expect(e.buyCouncil('svc_districts'), isNot(CouncilBuyResult.ok), reason: 'its requirement (svc_range_1) is missing');
    expect(e.s.council.spentStars, 0);
    e.s.council.granted['svc_range_1'] = 1;
    expect(e.buyCouncil('svc_districts'), CouncilBuyResult.ok);
    expect(e.metaEffect('district_manager_slots'), 1);
  });

  test('finishing a city pays its stars into the region: finish + goals at once, mastery from a 3-star finale', () {
    final e = engine(coins: 1e60);
    for (var b = 0; b < e.lanes; b++) {
      e.buy(b, BuyMode.one);
    }
    final events = record(e);
    claimAllNormal(e);
    satisfy(e, e.questView(visibleSlots(e).single)!);
    e.pinSatisfaction(90); // the held-satisfaction goal is met by a happy city
    e.tick(0.5);
    expect(e.stageReady, isTrue);
    expect(e.s.region.starsOf('village'), 2, reason: 'finished and every goal met');
    expect(events.whereType<CityStarsEarned>().single.gained, 2);
    e.s.finaleStars[0] = 3;
    e.advanceStage();
    expect(e.s.region.starsOf('village'), 3, reason: 'a 3-star finale is the mastery star of the village');
    expect(e.s.region.activeCity, 'town');
    expect(e.s.region.isUnlocked(cfg.regionCfg, 'town'), isTrue);
    e.advanceStage(); // not ready: nothing changes
    expect(e.s.region.starsOf('town'), 0);
  });

  test('daily perks: free relocations and free incident fixes follow the council and reset on a new day', () {
    final e = engine();
    e.noteDay(DateTime(2026, 12, 10));
    expect(e.freeMovesLeft, 0);
    expect(e.freeFixesLeft, 0);
    e.s.council.granted['bld_adjacency_1'] = 2;
    e.s.council.granted['bld_relocate'] = 2; // 2 free moves a day
    e.s.council.granted['cr_crews'] = 2;
    e.s.council.granted['cr_free_fix'] = 1;
    expect(e.freeMovesLeft, 2);
    expect(e.freeFixesLeft, 1);
    final a = e.suggestParcel('house')!;
    expect(e.startBuild(a, 'house'), isTrue);
    tickFor(e, 30); // the building site ends
    final coins = e.s.coins;
    final to = e.placementPreviews('house').keys.firstWhere((i) => i != a, orElse: () => -1);
    expect(to, greaterThanOrEqualTo(0));
    expect(e.moveBuilding(a, to), isTrue);
    expect(e.s.coins, coins, reason: 'a free relocation costs nothing');
    expect(e.freeMovesLeft, 1);
    final inc = e.spawnIncident(kind: 'fire', parcel: to);
    expect(inc, isNotNull);
    expect(e.dispatchCrew(inc!.id), isTrue);
    expect(e.crews!.incidents, isEmpty, reason: 'the free fix puts it out at once');
    expect(e.freeFixesLeft, 0);
    e.noteDay(DateTime(2026, 12, 11));
    expect(e.freeFixesLeft, 1, reason: 'a new day gives them back');
  });

  test('disaster damage reduction, warning time and crew speed come from the council', () {
    final e = engine();
    expect(e.disaster.totalCompositeReduction(), 0);
    e.s.council.granted['cr_damage_1'] = 3;
    e.s.council.granted['cr_damage_2'] = 3; // 24 %
    expect(e.disaster.totalCompositeReduction(), closeTo(0.24, 1e-9));
    e.s.council.granted['cr_crews'] = 3;
    e.tick(1);
    expect(e.crews!.speedMult, closeTo(1.18, 1e-9));
  });

  test('a save keeps the council and the region', () {
    final e = engine();
    e.s.council.bought['eco_income_1'] = 1;
    e.s.council.spentStars = 1;
    e.s.region.records['village'] = e.s.region.recordOf('village')..finished = true;
    final back = GameState.fromJson(cfg, e.s.toJson());
    expect(back.council.levelOf('eco_income_1'), 1);
    expect(back.council.spentStars, 1);
    expect(back.region.starsOf('village'), 1);
  });
}
