// Mayor Campaign (v3) city logic: config, coverage, construction, budget, population, satisfaction, districts,
// scenario (quest types, unlocks, scripted events, final quest), advisor, previews, save v3, stage reset.
// Balance numbers are read from the config, never hard-coded.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart' hide makeEngine;
import 'unit_support.dart' as support show makeEngine;

/// City tests want the real inertia (the satisfaction starts at 60 and moves), so nothing is pinned.
GameEngine makeEngine(EconomyConfig cfg,
        {int seed = 1, int stage = 0, double? coins, GameState? state, void Function(GameState s)? setup}) =>
    support.makeEngine(cfg, seed: seed, stage: stage, coins: coins, state: state, setup: setup, flatCity: false);

void main() {
  final cfg = loadCfg(graph: false);
  CityConfig city(int stage) => cfg.city(stage)!;

  /// An engine of [stage] with every scenario step unlocked (claimed quests faked) and lots of coins.
  GameEngine open({int stage = 0, double coins = 1e30, int claimed = 99}) =>
      makeEngine(cfg, stage: stage, coins: coins, setup: (s) => s.questsClaimed = claimed);

  NeedView need(GameEngine e, String id) => e.needs.firstWhere((n) => n.id == id);
  double perMinute(GameEngine e) => e.eco.nominalRate(e.s) * 60;

  group('city{N}.json', () {
    test('three cities with parcels, districts, five service needs and the building types', () {
      const counts = [(16, 20, 0), (22, 26, 1), (28, 34, 3)];
      for (var st = 0; st < cfg.stageCount; st++) {
        final c = city(st);
        final (lo, hi, large) = counts[st];
        expect(c.parcels.length, inInclusiveRange(lo, hi), reason: 'stage ${st + 1} parcels');
        expect(c.parcels.where((p) => p.size == 'L').length, large, reason: 'stage ${st + 1} large parcels');
        final core = c.parcels.where((p) => p.district == kCoreDistrict).length;
        expect(core / c.parcels.length, inInclusiveRange(0.25, 0.42), reason: 'about a third in the core');
        expect({for (final d in c.districts) d.id}, kDistricts.toSet());
        for (final d in kDistricts) {
          expect(c.parcels.where((p) => p.district == d).length, inInclusiveRange(3, 5), reason: 'stage ${st + 1} $d');
        }
        expect({for (final b in c.buildings) b.id}, containsAll(['house', 'school', 'clinic', 'waste', 'park']));
        expect(c.type('university') != null, st == 2, reason: 'the university is a city building');
        if (st == 2) expect(c.type('university')!.size, 'L');
        for (final b in c.buildings) {
          expect(b.maxLevel, inInclusiveRange(2, 3), reason: b.id);
          for (var l = 2; l <= b.maxLevel; l++) {
            if (b.isTrade) {
              expect(b.at(l).yieldFrac, greaterThan(b.at(l - 1).yieldFrac), reason: '${b.id} grows');
            } else {
              expect(b.at(l).capacity, greaterThan(b.at(l - 1).capacity), reason: '${b.id} grows');
            }
            expect(b.at(l).costMinutes, greaterThanOrEqualTo(b.at(l - 1).costMinutes), reason: '${b.id} costs more');
          }
          expect(b.isHouse ? b.at(1).upkeep == 0 : b.at(1).upkeep > 0, isTrue, reason: 'services cost upkeep, houses pay rent');
        }
        expect(c.multFor(0), c.multMin);
        expect(c.multFor(c.neutral), closeTo(1, 1e-12));
        expect(c.multFor(100), c.multMax);
        // The neighbourhood cities pay more for a happy city: 0.3 / 65 / 5.5 (R8: city 1 neutral lowered from 75, a casual player at satisfaction 85 earns a third more), 0.3 / 75 / 3.5 and (R8 robustness) 0.3 / 68 / 3.0 with the plateau `full` 94 (a mild layout mistake costs nothing, a poor city still earns far less).
        final (mn, ne, mx) = st == 0 ? (0.3, 65, 5.5) : st == 1 ? (0.3, 75, 3.5) : (0.3, 68, 3.0);
        expect(c.multMin, mn);
        expect(c.neutral, ne);
        expect(c.multMax, mx);
        expect(c.multFull, st == 2 ? 94 : 100, reason: 'only city 3 has an income plateau below 100');
        expect(c.multFor(c.multFull), c.multMax);
        expect(c.multFor((c.neutral + c.multFull) / 2), closeTo((1 + c.multMax) / 2, 1e-12));
      }
    });

    test('the scenario: every building type and district has an unlock step, quests never ask for a locked thing', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final c = city(st);
        final quests = generateStageQuests(cfg, st);
        for (final b in c.buildings) {
          expect(c.scenario.typeUnlocks.containsKey(b.id), isTrue, reason: 'stage ${st + 1} ${b.id}');
        }
        for (final d in c.districts) {
          expect(c.scenario.districtUnlocks.containsKey(d.id), isTrue, reason: 'stage ${st + 1} ${d.id}');
        }
        expect(c.scenario.typeUnlock('house'), 0, reason: 'homes come first');
        for (var i = 0; i < quests.length - 1; i++) {
          final g = quests[i].goal;
          if (g == null) continue;
          // Quest i is handed out after max(0, i - 2) claims (three slots).
          final shown = math.max(0, i - 2);
          if (g.building.isNotEmpty) {
            expect(c.scenario.typeUnlock(g.building), lessThanOrEqualTo(shown), reason: 'stage ${st + 1} quest $i ${g.building}');
          }
          if (g.district.isNotEmpty) {
            expect(c.scenario.districtUnlock(g.district), lessThanOrEqualTo(shown), reason: 'stage ${st + 1} quest $i ${g.district}');
          }
          if (g.type == GoalType.coverage) {
            final t = c.servingTypes(g.need).first;
            expect(c.scenario.typeUnlock(t.id), lessThanOrEqualTo(shown), reason: 'stage ${st + 1} quest $i ${g.need}');
          }
        }
        expect(c.scenario.finalGoals.where((g) => g.type == GoalType.satisfaction), hasLength(1), reason: 'held satisfaction');
        expect(c.scenario.finalGoals.where((g) => g.type == GoalType.population), hasLength(1));
        expect(c.scenario.events, isNotEmpty, reason: 'scripted problems');
        for (final e in c.scenario.events) {
          final fix = c.kind(e.spawnProblem)!.fixedBy;
          if (fix != null) {
            expect(c.scenario.typeUnlock(fix), lessThanOrEqualTo(e.after), reason: 'the fix is open when it strikes');
          }
        }
      }
    });

    test('all six city quest types are used, each stage mixes idle and city steps', () {
      final types = <QuestType>{};
      for (var st = 0; st < cfg.stageCount; st++) {
        final qs = generateStageQuests(cfg, st);
        types.addAll(qs.map((q) => q.type));
        expect(qs.where((q) => q.isCity).length, greaterThanOrEqualTo(8), reason: 'stage ${st + 1}');
        expect(qs.where((q) => !q.isCity && !q.isFinal).length, greaterThanOrEqualTo(8), reason: 'stage ${st + 1}');
      }
      expect(types, containsAll([
        QuestType.build,
        QuestType.population,
        QuestType.satisfaction,
        QuestType.coverage,
        QuestType.district,
        QuestType.level,
      ]));
    });

    test('the parser rejects bad data', () {
      Map<String, dynamic> base() => json.decode(File('assets/config/city1.json').readAsStringSync()) as Map<String, dynamic>;
      expect(CityConfig(base()).parcels, isNotEmpty);
      expect(() => CityConfig(base()..['version'] = 1), throwsFormatException);
      expect(() => CityConfig(base()..['parcels'] = [{'size': 'X', 'district': 'core'}]), throwsFormatException);
      expect(() => CityConfig(base()..['parcels'] = [{'size': 'S', 'district': 'moon'}]), throwsFormatException);
      final badSize = base();
      ((badSize['buildings'] as List).first as Map)['parcels'] = ['M'];
      expect(() => CityConfig(badSize), throwsFormatException);
      final badGoal = base();
      ((badGoal['scenario'] as Map)['final'] as List).add({'type': 'build', 'building': 'castle', 'count': 1});
      expect(() => CityConfig(badGoal), throwsFormatException);
      expect(() => CityGoal.fromJson({'type': 'coverage', 'need': 'housing', 'min': 50}), throwsFormatException);
      expect(() => CityGoal.fromJson({'type': 'teleport'}), throwsFormatException);
      final badUnlock = base();
      (((badUnlock['scenario'] as Map)['unlocks'] as Map)['types'] as Map)['castle'] = 1;
      expect(() => CityConfig(badUnlock), throwsFormatException);
    });

    test('parcels match the art json (assets/stages/stageN/city.json v2) when it exists', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final f = File('assets/stages/stage${st + 1}/city.json');
        if (!f.existsSync()) continue;
        final art = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
        if (art['version'] != 2) continue; // the v1 lots art is being replaced
        final parcels = [for (final p in art['parcels'] as List) p as Map<String, dynamic>];
        final c = city(st);
        expect(parcels.length, c.parcels.length, reason: 'stage ${st + 1} parcel count');
        for (var i = 0; i < parcels.length; i++) {
          expect(parcels[i]['i'], i, reason: 'stage ${st + 1} parcel order');
          expect(parcels[i]['size'], c.parcels[i].size, reason: 'stage ${st + 1} parcel $i size');
          expect(parcels[i]['district'], c.parcels[i].district, reason: 'stage ${st + 1} parcel $i district');
        }
      }
    });
  });

  group('a new city', () {
    test('forgiving start: core owned, start population, indicators settled at the base coverage, no problems', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final e = makeEngine(cfg, stage: st);
        final c = city(st);
        expect(e.hasCity, isTrue);
        expect(e.s.city.districts, {kCoreDistrict});
        expect(e.population, c.startPopulation.floor());
        expect(e.parcels.length, c.parcels.length);
        expect(e.parcels.every((p) => p.state == ParcelState.empty), isTrue);
        // Only the needs a buildable type serves exist: housing and the services unlocked from the start.
        expect({for (final n in e.needs) n.id}, {CityNeed.housing, for (final t in c.buildings) if (c.scenario.typeUnlock(t.id) == 0) t.need},
            reason: 'stage ${st + 1} needs at the start');
        final all = open(stage: st);
        for (final id in CityNeed.services) {
          if (c.servingTypes(id).isEmpty) continue;
          final n = need(all, id);
          final base = id == CityNeed.education || id == CityNeed.health || id == CityNeed.clean || id == CityNeed.parks;
          expect(n.coverage, base ? inInclusiveRange(0.45, 0.7) : greaterThanOrEqualTo(0.7), reason: 'stage ${st + 1} $id starts around 55 %');
          expect(n.value, closeTo(100 * math.min(1, n.coverage), 1e-9), reason: 'settled at the start');
        }
        expect(e.satisfaction, closeTo(c.startSatisfaction, 1e-9), reason: 'stage ${st + 1} starts at the config start (about 60)');
        expect(c.startSatisfaction, inInclusiveRange(55, 65));
        expect(e.cityIncomeMult, inInclusiveRange(0.85, 1.05));
        expect(e.cityEfficiency, 1, reason: 'power / water cover the start');
        expect(e.problems, isEmpty);
        expect(e.mood, c.moodFor(e.satisfaction));
        expect(e.budgetPerSecond, 0);
        expect(e.underfunded, isFalse);
      }
    });

    test('no problem appears by itself during the grace period, even in a neglected city', () {
      final e = makeEngine(cfg, coins: 1e12);
      for (var b = 0; b < e.lanes; b++) {
        e.buy(b, BuyMode.max);
      }
      final events = record(e);
      tickFor(e, city(0).grace - 2, dt: 0.5);
      expect(events.whereType<ProblemSpawned>(), isEmpty);
      expect(e.population, greaterThanOrEqualTo(city(0).startPopulation.floor() - 1), reason: 'nobody leaves during the grace');
    });
  });

  group('needs and coverage', () {
    test('need = population x share (+ lane pollution); capacity = base + finished buildings (+ lane help)', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final e = open(stage: st);
        final c = city(st);
        for (final id in CityNeed.services) {
          if (c.servingTypes(id).isEmpty) continue; // no building serves it in this stage: the need does not exist
          final before = need(e, id);
          final t = c.servingTypes(id).first;
          final p = place(e, t.id, 2);
          final after = need(e, id);
          expect(after.demand, closeTo(before.demand, 1e-9));
          var boost = 1.0;
          for (final le in c.laneEffects) {
            if (le.boost == t.id) boost += math.min(le.boostMax, le.boostPerLevel * e.s.levels[le.lane]);
          }
          expect(after.capacity - before.capacity, closeTo(t.at(2).capacity * boost, 1e-6), reason: 'stage ${st + 1} $id');
          expect(after.coverage, closeTo(after.capacity / after.demand, 1e-9));
          e.s.city.parcels[p]
            ..type = null
            ..level = 0
            ..state = ParcelState.empty;
          e.refreshCity();
        }
        // Population scales the need.
        final edu0 = need(e, CityNeed.education).demand;
        e.s.city.population *= 2;
        e.refreshCity();
        expect(need(e, CityNeed.education).demand, greaterThan(edu0 * 1.5));
      }
    });

    test('a purchase works at once: capacity on buy, an upgrade adds its level at once too', () {
      final e = open();
      final c = city(0);
      final t = c.type('clinic')!;
      final cap0 = need(e, CityNeed.health).capacity;
      final p = e.suggestParcel('clinic')!;
      expect(e.startBuild(p, 'clinic'), isTrue);
      expect(need(e, CityNeed.health).capacity, closeTo(cap0 + t.at(1).capacity, 1e-6), reason: 'no waiting');
      expect(e.parcels[p].state, ParcelState.building, reason: 'only the site on the map is still shown');
      expect(e.startUpgrade(p), isTrue, reason: 'no waiting for the site either');
      expect(e.parcels[p].state, ParcelState.upgrading);
      expect(need(e, CityNeed.health).capacity, closeTo(cap0 + t.at(2).capacity, 1e-6));
    });

    test('indicators follow the coverage target with inertia, never jump', () {
      final e = open(stage: 2, claimed: 0); // the school is open from the start; no scripted problem drains it meanwhile
      final c = city(2);
      final v0 = need(e, CityNeed.education).value;
      place(e, 'school', c.type('school')!.maxLevel);
      expect(need(e, CityNeed.education).value, closeTo(v0, 1e-9), reason: 'no jump');
      tickFor(e, c.indicatorTau, dt: 0.5);
      final v1 = need(e, CityNeed.education).value;
      expect(v1, greaterThan(v0 + 0.5 * (100 - v0)), reason: 'about 63 % of the way after one time constant');
      expect(v1, lessThan(100));
      tickFor(e, c.indicatorTau * 6, dt: 0.5);
      expect(need(e, CityNeed.education).value, closeTo(100, 0.5));
    });

    test('housing = 100 - shortage %, shortage = jobs - housing capacity', () {
      final e = open(coins: 1e12);
      e.buy(1, BuyMode.ten);
      e.buy(2, BuyMode.ten);
      final h = need(e, CityNeed.housing);
      expect(e.populationDemand, greaterThan(e.housingCapacity));
      expect(h.value, closeTo(100 - 100 * (h.demand - h.capacity) / h.demand, 1e-6));
      fillHouses(e, h.demand);
      expect(need(e, CityNeed.housing).value, 100);
      expect(e.housingShortage, 0);
    });
  });

  group('construction', () {
    test('startBuild pays, works at once, shows a cosmetic site for cosmeticBuildSeconds, then BuildFinished', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final e = open(stage: st, coins: 1e30);
        final c = city(st);
        final events = record(e);
        final t = c.type('school')!;
        final p = e.suggestParcel('school')!;
        final price = e.buildingTypes.firstWhere((v) => v.id == 'school').cost;
        expect(price, closeTo(math.max(t.at(1).minCost, perMinute(e) * t.at(1).costMinutes), price * 1e-9));
        expect(e.buildingTypes.firstWhere((v) => v.id == 'school').levels.first.seconds, c.cosmeticBuildSeconds);
        final coins = e.s.coins;
        final upkeep0 = e.upkeepPerSecond;
        expect(e.startBuild(p, 'school'), isTrue);
        expect(e.s.coins, closeTo(coins - price, price * 1e-6));
        expect(events.whereType<BuildStarted>().single.level, 1);
        var v = e.parcels[p];
        expect((v.state, v.type, v.level), (ParcelState.building, 'school', 1));
        expect(e.s.city.countOf('school'), 1, reason: 'counts for quests at once');
        expect(e.upkeepPerSecond, greaterThan(upkeep0), reason: 'costs upkeep at once');
        expect(e.s.life.cityBuilt, 1);
        expect(v.remainingSeconds, closeTo(c.cosmeticBuildSeconds, 1e-9));
        expect(c.cosmeticBuildSeconds, inInclusiveRange(1, 4), reason: 'a short animation, nobody waits');
        tickFor(e, c.cosmeticBuildSeconds / 2);
        v = e.parcels[p];
        expect(v.progress, closeTo(0.5, 0.06));
        expect(events.whereType<BuildFinished>(), isEmpty);
        tickFor(e, c.cosmeticBuildSeconds / 2 + 0.2);
        v = e.parcels[p];
        expect((v.state, v.level, v.progress, v.remainingSeconds), (ParcelState.built, 1, 0.0, 0.0));
        final fin = events.whereType<BuildFinished>().single;
        expect((fin.parcel, fin.type, fin.level), (p, 'school', 1));
        expect(e.s.life.cityBuilt, 1, reason: 'the site ending is not a second building');
      }
    });

    test('upgrades work at once; speedUp is gone (false, free); the max level cannot be raised', () {
      final e = open();
      final t = city(0).type('house')!;
      final p = place(e, 'house');
      final events = record(e);
      expect(e.parcels[p].canUpgrade, isTrue);
      final cost = e.parcels[p].upgradeCost;
      expect(cost, closeTo(math.max(t.at(2).minCost, perMinute(e) * t.at(2).costMinutes), cost * 1e-9));
      final cap = e.housingCapacity;
      expect(e.startUpgrade(p), isTrue);
      expect(e.parcels[p].level, 2);
      expect(e.housingCapacity, cap + (t.at(2).capacity - t.at(1).capacity).round());
      expect(events.whereType<BuildStarted>().single.level, 2);
      // ignore: deprecated_member_use_from_same_package
      expect(e.speedUp(p), isFalse);
      expect(e.parcels[p].speedUpCost, 0);
      expect(e.parcels[p].canAffordSpeedUp, isFalse);
      expect(e.startUpgrade(p), isTrue, reason: 'again, while the site of the last one still shows');
      expect(e.parcels[p].level, 3);
      expect(e.parcels[p].canUpgrade, isFalse);
      expect(e.startUpgrade(p), isFalse, reason: 'max level');
      expect(e.life.housesBuilt, 2);
      tickFor(e, city(0).cosmeticBuildSeconds + 0.5);
      expect([for (final f in events.whereType<BuildFinished>()) f.level], [3], reason: 'one pop for the last site');
    });

    test('offline time and a reload simply end a construction site (no event)', () async {
      final e = open();
      final p = e.suggestParcel('school')!;
      e.startBuild(p, 'school');
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(e.s);
      final back = await GameSave(cfg, store).load();
      expect(back.city.parcels[p].state, ParcelState.built);
      expect(back.city.parcels[p].level, 1);
      final events = record(e);
      e.applyOffline(3600);
      expect(e.parcels[p].state, ParcelState.built);
      expect(events.whereType<BuildFinished>(), isEmpty);
    });

    test('refused: locked type, unowned district, taken parcel, wrong size, no money (CannotAfford)', () {
      final e = makeEngine(cfg, coins: 1e30);
      final c = city(0);
      final locked = c.buildings.firstWhere((b) => c.scenario.typeUnlock(b.id) > 0);
      final core = e.suggestParcel('house')!;
      expect(e.startBuild(core, locked.id), isFalse, reason: 'locked by the scenario');
      expect(e.buildingTypes.firstWhere((v) => v.id == locked.id).lockKey, 'lock_quests');
      expect(e.buildingTypes.firstWhere((v) => v.id == locked.id).lockQuests, c.scenario.typeUnlock(locked.id));
      final outside = c.parcels.indexWhere((p) => p.district != kCoreDistrict);
      expect(e.startBuild(outside, 'house'), isFalse, reason: 'district not bought');
      expect(e.startBuild(core, 'house'), isTrue);
      expect(e.startBuild(core, 'house'), isFalse, reason: 'taken');
      final cityE = open(stage: 2);
      final small = city(2).parcels.indexWhere((p) => p.size == 'S' && p.district == kCoreDistrict);
      expect(cityE.startBuild(small, 'university'), isFalse, reason: 'needs a large parcel');
      final large = city(2).parcels.indexWhere((p) => p.size == 'L');
      expect(cityE.startBuild(large, 'university'), isFalse, reason: 'its district is not bought');
      expect(cityE.buyDistrict(city(2).parcels[large].district), isTrue);
      expect(city(2).parcels[cityE.suggestParcel('university')!].size, 'L');
      expect(cityE.startBuild(cityE.suggestParcel('university')!, 'university'), isTrue);
      final poor = makeEngine(cfg, coins: 0);
      final events = record(poor);
      expect(poor.startBuild(poor.suggestParcel('house')!, 'house'), isFalse);
      expect(events.whereType<CannotAfford>(), hasLength(1));
    });

    test('suggestParcel: owned, fitting zone and size, exact size first, the core first; null when nothing is free', () {
      // The city keeps its large parcels for the university (care zone).
      final e = open(stage: 2);
      final c = city(2);
      final s = e.suggestParcel('house')!;
      expect(c.parcels[s].district, kCoreDistrict);
      expect(c.parcels[s].size, 'S');
      expect(c.parcels[s].zone, CityZone.housing);
      for (var i = 0; i < c.parcels.length; i++) {
        final p = c.parcels[i];
        if (p.district == kCoreDistrict && p.size == 'S' && p.zone == CityZone.housing) place(e, 'house');
      }
      expect(e.suggestParcel('house'), isNull, reason: 'the core housing is full, no district bought');
      expect(e.suggestParcel('university'), isNull, reason: 'no large parcel owned yet');
      expect(c.parcels[e.suggestParcel('waste')!].zone, CityZone.utility, reason: 'a utility goes to a utility parcel');
      final withLarge = c.parcels.firstWhere((p) => p.size == 'L').district;
      expect(e.buyDistrict(withLarge), isTrue);
      expect(e.suggestParcel('house'), isNull, reason: 'that district has no housing parcel: its zones are care and utility');
      final u = e.suggestParcel('university')!;
      expect((c.parcels[u].size, c.parcels[u].zone), ('L', CityZone.care));
      final sc = e.suggestParcel('school')!;
      expect((c.parcels[sc].size, c.parcels[sc].zone), ('S', CityZone.care), reason: 'small buildings never take a large parcel here');
      // The town has no large-only building: its large parcel takes anything of its zone, small parcels first.
      final t = open(stage: 1);
      final tc = city(1);
      expect(tc.buildings.every((b) => b.fits('L') && b.fits('S')), isTrue);
      t.s.city.districts.addAll([for (final d in tc.districts) d.id]);
      for (var i = 0; i < tc.parcels.length; i++) {
        if (tc.parcels[i].size == 'S' && tc.parcels[i].zone == CityZone.housing) {
          // soft zones: other homes-district buildings fill the small housing lots (houses are capped per city)
          t.s.city.parcels[i]
            ..type = 'school'
            ..level = 1
            ..state = ParcelState.built;
        }
      }
      t.refreshCity();
      expect(tc.parcels[t.suggestParcel('house')!].size, 'L');
    });
  });

  group('budget', () {
    test('upkeep of finished services is a share of the nominal income; rent from residents in houses', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final e = open(stage: st);
        final c = city(st);
        final nominal = e.eco.nominalRate(e.s);
        place(e, 'school', 2);
        place(e, 'clinic', 1);
        expect(e.upkeepPerSecond, closeTo((c.type('school')!.at(2).upkeep + c.type('clinic')!.at(1).upkeep) * nominal, 1e-9));
        expect(e.rentPerSecond, 0, reason: 'nobody lives in a house yet');
        place(e, 'house', 3);
        e.s.city.population = c.baseHousing + 10;
        e.refreshCity();
        final sat = e.satisfaction;
        final factor = c.satMin + (c.satMax - c.satMin) * sat / 100;
        expect(e.rentPerSecond, closeTo(10 * c.rentPerResident * c.policies[e.rentPolicy]!.mult * factor * nominal, 1e-9));
        expect(e.budgetPerSecond, closeTo(e.rentPerSecond - e.upkeepPerSecond, 1e-12));
      }
    });

    test('a negative budget is paid from the wallet, at most maxIncomeShare of the income per second', () {
      final e = open(coins: 1e6);
      final c = city(0);
      e.s.levels[0] = 30;
      e.s.levels[1] = 20;
      for (final t in ['school', 'clinic', 'waste', 'park']) {
        place(e, t, 3);
        place(e, t, 3);
      }
      expect(e.budgetPerSecond, lessThan(0));
      final coins = e.s.coins;
      e.tick(0.1);
      final paid = coins - e.s.coins;
      expect(paid, greaterThan(0));
      expect(paid, lessThanOrEqualTo(c.maxIncomeShare * e.incomePerSecond * 0.1 * 1.01));
      expect(paid, closeTo(math.min(-e.budgetPerSecond, c.maxIncomeShare * e.incomePerSecond) * 0.1, paid * 0.01));
    });

    test('broke with a negative budget for underfundedAfter s: capacity drops (event), back once the budget is positive', () {
      final e = open(coins: 0);
      final c = city(0);
      e.s.levels[0] = 30;
      place(e, 'school', 3);
      place(e, 'clinic', 3);
      final cap = need(e, CityNeed.education).capacity;
      final events = record(e);
      e.s.coins = 0;
      tickFor(e, c.underfundedAfter - 2, dt: 0.5, each: () {
        e.s.coins = 0;
        e.s.pending[0] = 0;
      });
      expect(e.underfunded, isFalse);
      tickFor(e, 3, dt: 0.5, each: () {
        e.s.coins = 0;
        e.s.pending[0] = 0;
      });
      expect(e.underfunded, isTrue);
      expect(events.whereType<UnderfundedChanged>().single.underfunded, isTrue);
      final base = c.needs[CityNeed.education]!.base;
      expect(need(e, CityNeed.education).capacity, closeTo(base + (cap - base) * c.underfundedFactor, 1e-6));
      expect(e.cityAlerts, greaterThanOrEqualTo(1));
      expect(e.advice.first.textKey, anyOf('advice_policy_3', startsWith('advice_problem_')));
      // Houses full of rent-paying people make the budget positive again.
      fillHouses(e, 400);
      e.s.city.population = e.housingCapacity.toDouble();
      e.refreshCity();
      expect(e.budgetPerSecond, greaterThan(0));
      e.tick(0.5);
      expect(e.underfunded, isFalse);
      expect(events.whereType<UnderfundedChanged>().last.underfunded, isFalse);
    });

    test('rent policy: cheap / high trade rent for satisfaction (previewCity agrees)', () {
      final e = open();
      final c = city(0);
      place(e, 'house', 3);
      e.s.city.population = c.baseHousing + 20;
      e.refreshCity();
      settleSatisfaction(e);
      final fair = e.satisfaction;
      final rentFair = e.rentPerSecond;
      final pv = e.previewCity(policy: RentPolicy.high);
      e.setRentPolicy(RentPolicy.high);
      settleSatisfaction(e);
      expect(e.satisfaction, closeTo(math.max(0, fair + c.policies[RentPolicy.high]!.satisfaction), 1e-9));
      expect(pv.happiness, closeTo(e.satisfaction, 1e-9));
      expect(e.rentPerSecond, greaterThan(rentFair));
      e.setRentPolicy(RentPolicy.cheap);
      settleSatisfaction(e);
      expect(e.satisfaction, closeTo(fair + c.policies[RentPolicy.cheap]!.satisfaction, 1e-9));
      expect(e.rentPerSecond, lessThan(rentFair));
    });
  });

  group('population', () {
    test('grows toward min(demand, housing) only while satisfaction >= growThreshold', () {
      final e = open(coins: 1e12);
      final c = city(0);
      e.buy(1, BuyMode.ten);
      e.buy(2, BuyMode.ten);
      fillHouses(e, 120);
      makeContent(e);
      expect(e.satisfaction, greaterThanOrEqualTo(c.growThreshold));
      final p0 = e.s.city.population;
      tickFor(e, 10, dt: 0.5);
      expect(e.s.city.population, closeTo(math.min(p0 + 10 * c.growthPerSec, math.min(e.populationDemand, e.housingCapacity).toDouble()), 0.5));
      // An unhappy city does not grow.
      e.setRentPolicy(RentPolicy.high);
      e.s.city.problems.clear();
      for (var i = 0; i < e.s.city.ind.length; i++) {
        e.s.city.ind[i] = 0;
      }
      e.refreshCity();
      settleSatisfaction(e);
      expect(e.satisfaction, lessThan(c.growThreshold));
      final p1 = e.s.city.population;
      e.s.city.age = 0; // inside the grace period: nobody leaves either
      tickFor(e, 5, dt: 0.5, each: () {
        for (var i = 0; i < e.s.city.ind.length; i++) {
          e.s.city.ind[i] = 0;
        }
      });
      expect(e.s.city.population, closeTo(p1, 1e-9));
    });

    test('below leaveThreshold for leaveSeconds (after the grace) people move away, down to minPopulation', () {
      final e = open(coins: 1e12);
      final c = city(0);
      fillHouses(e, 100);
      e.s.city.population = 80;
      e.s.city.age = c.grace + 1;
      void gloom() {
        for (var i = 0; i < e.s.city.ind.length; i++) {
          e.s.city.ind[i] = 0;
        }
      }

      gloom();
      e.setRentPolicy(RentPolicy.high);
      settleSatisfaction(e);
      expect(e.satisfaction, lessThan(c.leaveThreshold));
      tickFor(e, c.leaveSeconds - 1, dt: 0.5, each: gloom);
      expect(e.s.city.population, closeTo(80, 1e-9), reason: 'patience first');
      tickFor(e, 11, dt: 0.5, each: gloom);
      expect(e.s.city.population, lessThan(80));
      expect(e.s.city.population, greaterThan(80 - 11 * c.leavePerSec - 1e-6));
      tickFor(e, 2000, dt: 1, each: gloom);
      expect(e.s.city.population, closeTo(c.minPopulation, 1e-9));
    });

    test('population milestones fire once each', () {
      final e = open();
      final c = city(0);
      final events = record(e);
      fillHouses(e, c.popMilestones.last + 10.0);
      makeContent(e);
      e.s.city.population = c.popMilestones[1] + 0.5;
      e.tick(0.1);
      expect([for (final m in events.whereType<PopulationMilestone>()) m.population], c.popMilestones.take(2));
      e.tick(0.1);
      expect(events.whereType<PopulationMilestone>(), hasLength(2));
    });
  });

  group('satisfaction, mood, stars, income', () {
    test('satisfaction = avgWeight x weighted average + worstWeight x worst - problems + policy', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final e = open(stage: st);
        final c = city(st);
        place(e, 'school', 2);
        e.spawnProblem(ProblemKind.outbreak);
        tickFor(e, 3, dt: 0.5);
        settleSatisfaction(e); // the shown value follows this target with inertia (tested below)
        double expected() {
          var sum = 0.0, w = 0.0, worst = 100.0;
          for (final n in e.needs) {
            final wi = c.needs[n.id]!.weight;
            sum += wi * n.value;
            w += wi;
            worst = math.min(worst, n.value);
          }
          return (c.needsScale * (c.avgWeight * sum / w + c.worstWeight * worst) - c.problemPenalty * e.problems.length +
                  c.policies[e.rentPolicy]!.satisfaction + e.s.city.bump)
              .clamp(0.0, 100.0);
        }

        expect(e.satisfaction, closeTo(expected(), 1e-6), reason: 'stage ${st + 1}');
        expect(e.cityIndicator('happiness'), e.satisfaction);
        expect(e.cityIncomeMult, closeTo(c.multFor(e.satisfaction), 1e-12));
        expect(e.cityStars, c.starsFor(e.satisfaction));
      }
    });

    test('the worst need weighs extra: one neglected need costs more than its share of the average', () {
      final e = open();
      final c = city(0);
      makeContent(e);
      final full = e.satisfaction;
      e.s.city.ind[CityNeed.services.indexOf(CityNeed.clean)] = 0;
      e.refreshCity();
      settleSatisfaction(e);
      final w = c.needs[CityNeed.clean]!.weight;
      // only the needs that exist (a building type serves them) count
      final wSum = e.needs.fold(0.0, (a, n) => a + c.needs[n.id]!.weight);
      expect(full - e.satisfaction, closeTo(c.needsScale * (c.avgWeight * 100 * w / wSum + c.worstWeight * 100), 1e-6));
    });

    test('income multiplier: min at 0, 1.0 at neutral, max at 100 on every bubble (stage 2 here: no needs scale)', () {
      final e = open(stage: 1, coins: 1e9);
      e.s.levels[0] = 10;
      makeContent(e);
      expect(e.satisfaction, 100);
      expect(e.cityIncomeMult, closeTo(3.5, 1e-12));
      expect(e.incomePerIcon(0), closeTo(e.eco.incomePerIcon(e.stageCfg, 0, 10) * 3.5, 1e-9));
      for (var i = 0; i < e.s.city.ind.length; i++) {
        e.s.city.ind[i] = 0;
      }
      e.setRentPolicy(RentPolicy.high);
      for (final k in [ProblemKind.outbreak, ProblemKind.garbage, ProblemKind.dropout]) {
        e.spawnProblem(k);
      }
      e.refreshCity();
      settleSatisfaction(e);
      expect(e.satisfaction, 0);
      expect(e.cityIncomeMult, closeTo(0.3, 1e-12));
      expect(e.incomePerIcon(0), closeTo(e.eco.incomePerIcon(e.stageCfg, 0, 10) * 0.3, 1e-9));
    });

    test('mood 0..4 follows the thresholds with hysteresis and emits MoodChanged', () {
      final e = open(stage: 1); // stage 1 scales the needs part to 70 (the rest comes from the neighbourhood)
      final c = city(1);
      final events = record(e);
      makeContent(e);
      expect(e.mood, 4);
      expect(events.whereType<MoodChanged>().last.mood, 4);
      // Just under the top threshold, inside the hysteresis: the face stays.
      void setAll(double v) {
        for (var i = 0; i < e.s.city.ind.length; i++) {
          e.s.city.ind[i] = v;
        }
        e.refreshCity();
        settleSatisfaction(e);
      }

      final top = c.moods.last;
      for (var v = 100.0; v > 0 && e.satisfaction >= top - c.moodHysteresis / 2; v -= 0.25) {
        setAll(v);
      }
      expect(e.satisfaction, lessThan(top));
      expect(e.satisfaction, greaterThanOrEqualTo(top - c.moodHysteresis));
      expect(e.mood, 4, reason: 'hysteresis');
      setAll(0);
      expect(e.mood, c.moodFor(e.satisfaction));
      expect(events.whereType<MoodChanged>().last.mood, e.mood);
    });
  });

  group('problems', () {
    test('a coverage gap spawns its problem after the grace, only once its fixing building is unlocked', () {
      final c = city(0);
      final outbreak = c.kind(ProblemKind.outbreak)!;
      GameEngine neglected(int claimed) {
        final e = makeEngine(cfg, coins: 1e9, setup: (s) => s.questsClaimed = claimed);
        e.s.city.population = 200;
        e.s.city.age = c.grace + outbreak.minAge;
        e.s.city.sinceSpawn = 1e9;
        e.refreshCity();
        return e;
      }

      final locked = neglected(c.scenario.typeUnlock(outbreak.fixedBy!) - 1);
      tickFor(locked, 5, dt: 0.5);
      expect(locked.problems.where((p) => p.kind == ProblemKind.outbreak), isEmpty, reason: 'no clinic yet: no random outbreak');
      final e = neglected(c.scenario.typeUnlock(outbreak.fixedBy!));
      expect(need(e, CityNeed.health).coverage, lessThan(outbreak.threshold));
      tickFor(e, c.checkEvery * 3, dt: 0.5);
      expect(e.problems, isNotEmpty);
      expect(e.problems.length, lessThanOrEqualTo(c.maxActive));
    });

    test('paying solves it (counted, bump); building enough at once clears it as fixed by a building', () {
      final e = open();
      final c = city(0);
      final events = record(e);
      e.s.city.population = 150;
      e.refreshCity();
      expect(e.spawnProblem(ProblemKind.outbreak), isTrue);
      final p = e.problems.single;
      expect(p.fixedByType, 'clinic');
      expect(p.cost, closeTo(math.max(c.kind(p.kind)!.minCost, perMinute(e) * c.kind(p.kind)!.costMinutes), p.cost * 1e-9));
      expect(e.solveProblem(p.id), isTrue);
      expect(events.whereType<ProblemSolved>().single.how, ProblemEnd.paid);
      expect(e.s.life.problemsSolved, 1);
      expect(e.s.city.bump, c.solveBump);
      // One school is just enough to lift the coverage past clearAt: the dropout goes at the purchase.
      final t = c.type('school')!;
      final k = c.kind(ProblemKind.dropout)!;
      final pop = (c.needs[CityNeed.education]!.base + t.at(1).capacity) / (k.clearAt + 0.05);
      fillHouses(e, pop + 10);
      e.s.city.population = pop;
      e.refreshCity();
      expect(e.spawnProblem(ProblemKind.dropout), isTrue);
      expect(e.startBuild(e.suggestParcel('school')!, 'school'), isTrue);
      expect(e.problems.where((p) => p.kind == ProblemKind.dropout), isEmpty, reason: 'no waiting');
      final solved = events.whereType<ProblemSolved>().last;
      expect(solved.kind, ProblemKind.dropout);
      expect(solved.how, ProblemEnd.building);
      expect(solved.byMayor, isTrue);
    });

    test('a scripted problem ignores the coverage: only paying or buying / raising its fixing building ends it', () {
      final e = open();
      makeContent(e);
      final events = record(e);
      expect(e.spawnProblem(ProblemKind.outbreak, scripted: true), isTrue);
      tickFor(e, 10, dt: 0.5);
      expect(e.problems.firstWhere((x) => x.kind == ProblemKind.outbreak).scripted, isTrue, reason: 'the coverage is fine, it stays anyway');
      final clinic = e.s.city.parcels.indexWhere((p) => p.type == 'clinic');
      expect(clinic, greaterThanOrEqualTo(0));
      e.s.city.parcels[clinic].level = 1;
      e.refreshCity();
      expect(e.startUpgrade(clinic), isTrue, reason: 'raising the clinic it already has works too');
      expect(e.problems.where((x) => x.kind == ProblemKind.outbreak), isEmpty);
      expect(events.whereType<ProblemSolved>().firstWhere((x) => x.kind == ProblemKind.outbreak).how, ProblemEnd.building);
    });

    test('blackouts (town, city) cost a lane half its income and end by themselves', () {
      final e = open(stage: 1);
      final k = city(1).kind(ProblemKind.blackout)!;
      e.s.levels[1] = 5;
      expect(e.spawnProblem(ProblemKind.blackout), isTrue);
      final p = e.problems.single;
      expect(p.anchorType, 'lane');
      final lane = p.anchor;
      expect(e.incomePerIcon(lane), closeTo(e.eco.incomePerIcon(e.stageCfg, lane, e.s.levels[lane]) * e.cityIncomeMult * (1 - k.incomePenalty), 1e-6));
      tickFor(e, k.maxAge + 1, dt: 0.5);
      expect(e.problems.where((x) => x.kind == ProblemKind.blackout), isEmpty);
      expect(city(0).kind(ProblemKind.blackout), isNull, reason: 'the village has no power grid');
    });
  });

  group('districts', () {
    test('locked until the scenario step, then bought once: parcels usable, event, life counter', () {
      final c = city(0);
      final d = c.districts.first;
      final at = c.scenario.districtUnlock(d.id);
      final e = makeEngine(cfg, coins: 1e30, setup: (s) => s.questsClaimed = at - 1);
      expect(e.districtUnlocked(d.id), isFalse);
      expect(e.districts.firstWhere((v) => v.id == d.id).lockQuests, 1);
      expect(e.buyDistrict(d.id), isFalse);
      e.s.questsClaimed = at;
      final events = record(e);
      final v = e.districts.firstWhere((x) => x.id == d.id);
      expect(v.unlocked, isTrue);
      expect(v.parcelCount, c.parcels.where((p) => p.district == d.id).length);
      expect(v.cost, closeTo(math.max(d.minCost, perMinute(e) * d.costMinutes), v.cost * 1e-9));
      final coins = e.s.coins;
      expect(e.buyDistrict(d.id), isTrue);
      expect(e.s.coins, closeTo(coins - v.cost, v.cost * 1e-6));
      expect(events.whereType<DistrictBought>().single.id, d.id);
      expect(e.s.life.districtsBought, 1);
      expect(e.buyDistrict(d.id), isFalse, reason: 'once');
      final parcel = c.parcels.indexWhere((p) => p.district == d.id);
      expect(e.parcels[parcel].districtOwned, isTrue);
      e.s.questsClaimed = 99;
      final zone = e.parcels[parcel].zone;
      final other = c.buildings.firstWhere((b) => b.zone != zone).id;
      expect(e.startBuild(parcel, other), isFalse, reason: 'a building of another zone is refused');
      expect(e.startBuild(parcel, e.typesForParcel(parcel).first.id), isTrue);
    });
  });

  group('scenario', () {
    test('unlocks follow the claimed quests; BuildingTypeView reports locks', () {
      final c = city(0);
      final e = makeEngine(cfg, coins: 1e12);
      for (final b in c.buildings) {
        final at = c.scenario.typeUnlock(b.id);
        if (at > 0) {
          e.s.questsClaimed = at - 1;
          expect(e.typeUnlocked(b.id), isFalse, reason: b.id);
          expect(e.buildingTypes.firstWhere((v) => v.id == b.id).unlocked, isFalse);
        }
        e.s.questsClaimed = at;
        expect(e.typeUnlocked(b.id), isTrue, reason: b.id);
        expect(e.buildingTypes.firstWhere((v) => v.id == b.id).unlocked, isTrue);
      }
    });

    test('city quests measure the city: build, level, population, satisfaction held, coverage, district', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final quests = generateStageQuests(cfg, st);
        for (var i = 0; i < quests.length; i++) {
          final g = quests[i].goal;
          if (g == null) continue;
          final e = open(stage: st);
          QuestView view() {
            e.s.slots[0] = QuestSlotState(i, 0);
            return e.questView(0)!;
          }

          expect(view().done, isFalse, reason: 'stage ${st + 1} ${g.type} not done in a new city');
          expect(view().target, g.target);
          forceGoal(e, g);
          expect(view().done, isTrue, reason: 'stage ${st + 1} ${g.type} done once forced');
          expect(view().progress, g.target);
        }
      }
    });

    test('satisfaction quests need the satisfaction HELD for the seconds, a drop resets the clock', () {
      final e = open();
      final g = e.stageQuests.firstWhere((q) => q.type == QuestType.satisfaction).goal!;
      makeContent(e);
      tickFor(e, g.seconds / 2, dt: 0.5);
      expect(e.s.city.held[g.min], closeTo(g.seconds / 2, 0.6));
      e.s.city.ind.fillRange(0, e.s.city.ind.length, 0);
      e.setRentPolicy(RentPolicy.high);
      settleSatisfaction(e); // the drop itself (the inertia is tested apart)
      e.tick(0.5);
      expect(e.s.city.held[g.min], 0);
      makeContent(e);
      tickFor(e, g.seconds + 1.0, dt: 0.5);
      expect(e.s.city.held[g.min], greaterThanOrEqualTo(g.seconds));
    });

    test('scripted events: a delay-0 event strikes at the claim itself, before its fix can be bought; others after their delay', () {
      for (var st = 0; st < cfg.stageCount; st++) {
        final c = city(st);
        for (var i = 0; i < c.scenario.events.length; i++) {
          final ev = c.scenario.events[i];
          final e = makeEngine(cfg, stage: st, coins: 1e12, setup: (s) => s.questsClaimed = ev.after - 1);
          final events = record(e);
          List<ProblemSpawned> mine() => [for (final p in events.whereType<ProblemSpawned>()) if (p.kind == ev.spawnProblem) p];
          tickFor(e, ev.delay + 5, dt: 0.5);
          expect(mine(), isEmpty, reason: 'stage ${st + 1} event $i: not yet');
          // Claim one more quest (any visible one, forced done).
          final slot = visibleSlots(e).first;
          satisfy(e, e.questView(slot)!);
          e.s.city.problems.removeWhere((p) => p.kind == ev.spawnProblem);
          e.claimQuest(slot);
          expect(e.s.questsClaimed, ev.after);
          if (ev.delay <= 0) {
            expect(mine(), hasLength(1), reason: 'stage ${st + 1} event $i strikes at the claim');
          } else {
            tickFor(e, ev.delay - 2, dt: 0.5);
            expect(mine(), isEmpty, reason: 'the delay');
            tickFor(e, 4, dt: 0.5);
            expect(mine(), hasLength(1), reason: 'stage ${st + 1} event $i');
          }
          expect(e.problems.firstWhere((p) => p.kind == ev.spawnProblem).scripted, isTrue);
          expect(e.s.city.eventsDone, contains(i));
          tickFor(e, 5, dt: 0.5);
          expect(mine(), hasLength(1), reason: 'once');
        }
      }
    });

    test('final quest: every building at the cap is not enough, the city objectives gate "Next stage"', () {
      final e = makeEngine(cfg, coins: 1e12);
      claimAllNormal(e);
      final slot = visibleSlots(e).single;
      for (var b = 0; b < e.lanes; b++) {
        e.s.levels[b] = e.cap;
      }
      e.tick(0.5);
      expect(e.stageReady, isFalse, reason: 'the city objectives are open');
      final v = e.questView(slot)!;
      expect(v.target, e.lanes + e.rules.finalGoals.length);
      expect(v.progress, lessThan(v.target));
      expect(e.finalGoals.first.done, isTrue);
      expect(e.finalGoals.skip(1).any((g) => !g.done), isTrue);
      satisfy(e, v);
      e.tick(0.5);
      expect(e.stageReady, isTrue);
      expect(e.finalGoals.every((g) => g.done), isTrue);
    });

    test('scenarioSteps lists every step: claimed, visible, coming', () {
      final e = makeEngine(cfg);
      final steps = e.scenarioSteps;
      expect(steps.length, e.stageQuests.length - 1);
      expect(steps.where((x) => x.active).length, kQuestSlots);
      expect(steps.where((x) => x.claimed), isEmpty);
      final slot = visibleSlots(e).first;
      satisfy(e, e.questView(slot)!);
      e.claimQuest(slot);
      expect(e.scenarioSteps.where((x) => x.claimed), hasLength(1));
    });
  });

  group('advisor and previews', () {
    test('at most three advices, most urgent first, problems on top; build advice names a fitting free parcel', () {
      final e = open();
      e.s.city.population = 120;
      e.refreshCity();
      e.spawnProblem(ProblemKind.outbreak);
      final a = e.advice;
      expect(a.length, inInclusiveRange(1, 3));
      for (var i = 1; i < a.length; i++) {
        expect(a[i - 1].urgency, greaterThanOrEqualTo(a[i].urgency));
      }
      expect(a.first.kind, 'problem');
      expect(a.first.problemId, e.problems.single.id);
      for (final x in a.where((x) => x.kind == 'build')) {
        expect(x.parcel, isNotNull);
        expect(e.parcels[x.parcel!].state, ParcelState.empty);
        expect(e.parcels[x.parcel!].districtOwned, isTrue);
        expect(x.textKey, startsWith('advice_build_'));
      }
    });

    test('no free parcel: upgrade advice, then district advice', () {
      final e = open();
      final c = city(0);
      e.s.city.population = 150;
      e.refreshCity();
      // Fill the core with houses at the top level.
      for (var i = 0; i < c.parcels.length; i++) {
        if (c.parcels[i].district == kCoreDistrict) {
          e.s.city.parcels[i]
            ..type = 'house'
            ..level = c.type('house')!.maxLevel
            ..state = ParcelState.built;
        }
      }
      e.refreshCity();
      final kinds = {for (final x in e.advice) x.kind};
      expect(kinds, contains('district'));
      final d = e.advice.firstWhere((x) => x.kind == 'district');
      expect(d.district, isNotNull);
      expect(e.districts.firstWhere((v) => v.id == d.district).unlocked, isTrue);
    });

    test('scenario goals come first among the build advices', () {
      final e = makeEngine(cfg, coins: 1e12);
      final g = e.stageQuests.firstWhere((q) => q.type == QuestType.build).goal!;
      expect(e.advice.any((x) => x.type == g.building && x.textKey == 'advice_build_6'), isTrue);
    });

    test('previewBuild: the effect once finished (coverage, satisfaction, mult, upkeep, budget); null when impossible', () {
      final e = open();
      final c = city(0);
      e.s.city.population = 120;
      e.refreshCity();
      final p = e.suggestParcel('clinic')!;
      final pv = e.previewBuild('clinic', p)!;
      expect(pv.level, 1);
      expect(pv.capacityAdded, closeTo(c.type('clinic')!.at(1).capacity, 1e-9));
      expect(pv.coverageAfter, greaterThan(pv.coverageBefore));
      expect(pv.satisfactionAfter, greaterThan(pv.satisfactionBefore));
      expect(pv.multAfter, greaterThan(pv.multBefore));
      expect(pv.upkeepAfter - pv.upkeepBefore, closeTo(c.type('clinic')!.at(1).upkeep * e.eco.nominalRate(e.s), 1e-9));
      expect(pv.seconds, c.cosmeticBuildSeconds);
      // The real thing matches (indicators settled).
      e.s.city.parcels[p]
        ..type = 'clinic'
        ..level = 1
        ..state = ParcelState.built;
      e.s.city.ind.clear();
      final settled = makeEngine(cfg, state: e.s);
      settleSatisfaction(settled);
      expect(need(settled, CityNeed.health).coverage, closeTo(pv.coverageAfter, 1e-9));
      expect(settled.satisfaction, closeTo(pv.satisfactionAfter, 1e-6));
      // Houses: the population the new homes allow.
      final e2 = open();
      e2.s.levels[1] = 30;
      final hp = e2.suggestParcel('house')!;
      final hv = e2.previewBuild('house', hp)!;
      expect(hv.populationAfter, greaterThan(e2.s.city.population));
      expect(e2.previewBuild('house', 999), isNull);
      expect(e2.previewBuild('castle', hp), isNull);
      // An upgrade preview on a standing building.
      final up = place(e2, 'school');
      expect(e2.previewBuild('school', up)!.level, 2);
    });
  });

  group('save v3 and stage reset', () {
    test('the city round trips: parcels, constructions, districts, problems, indicators, held time, events', () async {
      final e = open();
      final c = city(0);
      place(e, 'house', 2);
      e.buyDistrict(c.districts.first.id);
      makeContent(e);
      final free = e.parcels.firstWhere((p) => p.state == ParcelState.empty && p.districtOwned);
      expect(e.startBuild(free.index, e.typesForParcel(free.index).firstWhere((t) => t.unlocked).id), isTrue);
      tickFor(e, 3);
      e.spawnProblem(ProblemKind.outbreak, scripted: true);
      e.spawnProblem(ProblemKind.garbage);
      tickFor(e, 2);
      e.setRentPolicy(RentPolicy.cheap);
      e.s.city.eventsDone.add(0);
      final store = MemorySaveStore();
      await GameSave(cfg, store).save(e.s);
      expect(json.decode(store.data!)['v'], 3);
      final back = await GameSave(cfg, store).load();
      for (final p in e.s.city.parcels) {
        if (p.busy) {
          p
            ..state = ParcelState.built
            ..progress = 0;
        }
      }
      expect(json.encode(back.city.toJson()), json.encode(e.s.city.toJson()));
      final b = makeEngine(cfg, state: back);
      expect(b.satisfaction, closeTo(e.satisfaction, 1e-9));
      expect(b.parcels.map((p) => '${p.type}${p.level}${p.state}'), e.parcels.map((p) => '${p.type}${p.level}${p.state}'));
      expect(b.problems.map((p) => p.id), e.problems.map((p) => p.id));
      // A cosmetic construction site is simply over after the reload.
      expect(b.parcels.where((p) => p.state != ParcelState.built && p.state != ParcelState.empty), isEmpty);
    });

    test('the save key is v3 and any v2 save gives a fresh game', () async {
      expect(kSaveKey, 'omranha.save.v3');
      expect(kSaveVersion, 3);
      final old = GameState(cfg).toJson()..['v'] = 2;
      old['coins'] = 12345.0;
      final store = MemorySaveStore()..data = json.encode(old);
      final s = await GameSave(cfg, store).load();
      expect(s.coins, cfg.stage(0).startCoins, reason: 'fresh start');
      expect(s.city.parcels.length, city(0).parcels.length);
    });

    test('damaged city blocks are repaired, not fatal', () {
      final s = GameState(cfg);
      final j = s.toJson();
      j['city'] = {
        'pc': [
          ['castle', 2, 2, 0],
          ['house', 9, 2, 0],
          ['school', 0, 2, 5],
          'junk',
        ],
        'ds': ['east', 'moon'],
        'pop': 'many',
        'pb': [
          {'id': 'x', 'k': 'meteor', 't': 'lane', 'a': 0},
        ],
        'ind': [1, 2],
        'hd': {'65': 30, 'x': 2},
      };
      final back = GameState.fromJson(cfg, j);
      final c = back.city;
      expect(c.parcels[0].type, isNull);
      expect(c.parcels[1].level, city(0).type('house')!.maxLevel);
      expect(c.parcels[2].type, isNull, reason: 'nothing stands at level 0');
      expect(c.districts, {kCoreDistrict, 'east'});
      expect(c.population, city(0).startPopulation);
      expect(c.problems, isEmpty);
      expect(c.ind, [1.0, 2.0], reason: 'an older save with fewer needs keeps its indicators; the engine settles the new ones');
      expect(c.held, {65: 30.0});
      expect(c.sat, -1, reason: 'no saved satisfaction: it starts at its target');
      final e = makeEngine(cfg, state: back);
      expect(e.s.city.ind, hasLength(CityNeed.services.length));
      expect(e.s.city.ind.take(2), [1.0, 2.0]);
      expect(e.s.city.sat, greaterThanOrEqualTo(0));
    });

    test('advanceStage starts the next city from zero (its own parcels, core only, start population)', () {
      final e = makeEngine(cfg, coins: 1e12);
      place(e, 'house', 3);
      e.s.city.districts.add('east');
      completeStage(e);
      e.advanceStage();
      final c = city(1);
      expect(e.s.city.parcels.length, c.parcels.length);
      expect(e.s.city.standing, 0);
      expect(e.s.city.districts, {kCoreDistrict});
      expect(e.population, c.startPopulation.floor());
      expect(e.problems, isEmpty);
      expect(e.s.life.cityBuilt, greaterThanOrEqualTo(0));
      expect(e.rules.finalGoals, c.scenario.finalGoals);
    });

    test('offline earnings do not run the city (paused while away)', () {
      final e = open(coins: 0);
      place(e, 'school', 3);
      final city0 = json.encode(e.s.city.toJson());
      final got = e.applyOffline(3600);
      expect(got, closeTo(e.eco.offlineEarnings(e.s, 3600), 1e-9));
      expect(json.encode(e.s.city.toJson()), city0);
    });
  });
}

extension on GameEngine {
  LifeStats get life => s.life;
}
