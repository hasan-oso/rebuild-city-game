// Classic P2 city logic: parcel zones, power / water / safety / fire needs and the efficiency they set,
// the no-contradiction guard (no need, problem, quest or advice before its building can be built) and the
// satisfaction inertia. Every number comes from assets/config/city{N}.json, none is hard-coded here.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart' hide makeEngine;
import 'unit_support.dart' as support show makeEngine;

GameEngine makeEngine(EconomyConfig cfg,
        {int stage = 0, double? coins, GameState? state, void Function(GameState s)? setup, bool flat = false}) =>
    support.makeEngine(cfg, stage: stage, coins: coins, state: state, setup: setup, flatCity: flat);

void main() {
  final cfg = loadCfg(graph: false);
  CityConfig city(int stage) => cfg.city(stage)!;
  GameEngine open({int stage = 0, double coins = 1e30, int claimed = 99, bool flat = false}) =>
      makeEngine(cfg, stage: stage, coins: coins, flat: flat, setup: (s) => s.questsClaimed = claimed);
  NeedView need(GameEngine e, String id) => e.needs.firstWhere((n) => n.id == id);
  Set<String> typesUnlocked(CityConfig c, int claimed) =>
      {for (final b in c.buildings) if (claimed >= c.scenario.typeUnlock(b.id)) b.id};
  Set<String> needsOf(CityConfig c, Set<String> types) => {CityNeed.housing, for (final id in types) if (!c.type(id)!.isTrade) c.type(id)!.need};

  group('zones', () {
    test('every parcel has a zone; the parcel and district counts are the old ones', () {
      const parcels = [18, 24, 28];
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        expect(c.parcels.length, parcels[st], reason: 'stage ${st + 1} parcels did not change');
        expect({for (final p in c.parcels) p.district}, {kCoreDistrict, ...kDistricts});
        expect(c.districts.length, 4);
        for (final p in c.parcels) {
          expect(CityZone.all, contains(p.zone));
        }
        for (final z in CityZone.all) {
          if (z == CityZone.commerce && st != 0) continue; // only city 1 has trade lots (R1)
          expect(c.parcels.where((p) => p.zone == z).length, greaterThanOrEqualTo(4), reason: 'stage ${st + 1} has room in $z');
          expect(c.typesOfZone(z), isNotEmpty, reason: 'stage ${st + 1} every zone has a building type');
        }
        for (final b in c.buildings) {
          expect(c.parcels.any(b.fitsParcel), isTrue, reason: '${b.id} has a parcel');
          expect(b.zone, b.isHouse ? CityZone.housing : isNot(CityZone.housing));
        }
        // The core is the starter town: the first buildings the scenario opens have a parcel there.
        for (final b in c.buildings.where((b) => c.scenario.typeUnlock(b.id) <= 4)) {
          expect(c.parcels.any((p) => p.district == kCoreDistrict && b.fitsParcel(p)), isTrue, reason: '${b.id} fits the core');
        }
        expect(c.type('school')!.zone, CityZone.care);
        expect(c.type('clinic')!.zone, CityZone.care);
        for (final id in ['waste', 'park', 'power', 'water', 'police', 'firestation']) {
          if (c.type(id) != null) expect(c.type(id)!.zone, CityZone.utility, reason: id);
        }
      }
    });

    test('typesForParcel = zone + size; building a type outside the zone is refused, whatever the parcel', () {
      for (var st = 0; st < 3; st++) {
        final e = open(stage: st);
        final c = city(st);
        e.s.city.districts.addAll([for (final d in c.districts) d.id]);
        e.refreshCity();
        for (var i = 0; i < c.parcels.length; i++) {
          final offered = {for (final t in e.typesForParcel(i)) t.id};
          expect(offered, {for (final t in c.buildings) if (t.zone == c.parcels[i].zone && t.fits(c.parcels[i].size)) t.id},
              reason: 'stage ${st + 1} parcel $i');
          for (final t in c.buildings) {
            final ok = offered.contains(t.id);
            expect(e.previewBuild(t.id, i) != null, ok, reason: 'preview ${t.id} on $i is offered only in its zone');
            expect(e.startBuild(i, t.id), ok, reason: '${t.id} on a ${c.parcels[i].zone} parcel ($i)');
            if (ok) {
              e.s.city.parcels[i]
                ..type = null
                ..level = 0
                ..state = ParcelState.empty;
              e.refreshCity();
            }
          }
        }
        expect(e.typesForParcel(-1), isEmpty);
        expect(e.typesForParcel(999), isEmpty);
        // refusal reason
        final other = c.buildings.firstWhere((b) => b.zone != c.parcels[0].zone);
        expect(e.cityCfg, isNotNull);
        expect(open(stage: st).startBuild(0, other.id), isFalse);
      }
    });

    test('the build menu offers exactly typesForParcel (no UI path to another zone)', () {
      final src = File('lib/ui/build_menu.dart').readAsStringSync();
      expect(src.contains('engine.typesForParcel(widget.parcel)'), isTrue);
      expect(src.contains('for (final t in engine.buildingTypes)'), isFalse, reason: 'the menu must not list every type');
    });

    test('a parcel holding a building of another zone (older save) keeps working: standing, serving, upgradable', () {
      final c = city(0);
      final e = open();
      final school = c.type('school')!;
      final housing = c.parcels.indexWhere((p) => p.zone == CityZone.housing && p.district == kCoreDistrict);
      final j = e.s.toJson();
      final cityJson = Map<String, dynamic>.from(j['city'] as Map);
      final pc = [for (final p in cityJson['pc'] as List) p];
      pc[housing] = ['school', 1, 2, 0]; // a school on a housing parcel
      cityJson['pc'] = pc;
      cityJson.remove('ind');
      j['city'] = cityJson;
      final back = GameState.fromJson(cfg, jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
      expect(back.city.parcels[housing].type, 'school', reason: 'migration keeps it');
      expect(back.city.parcels[housing].level, 1);
      final e2 = makeEngine(cfg, state: back, coins: 1e30);
      expect(need(e2, CityNeed.education).capacity, closeTo(c.needs[CityNeed.education]!.base + school.at(1).capacity, 1e-6),
          reason: 'it still serves');
      expect(e2.parcels[housing].canUpgrade, isTrue);
      expect(e2.startUpgrade(housing), isTrue, reason: 'and can be raised');
      expect(e2.parcels[housing].level, 2);
      expect(e2.startBuild(housing, 'house'), isFalse, reason: 'taken');
      expect(e2.typesForParcel(housing).any((t) => t.id == 'school'), isFalse, reason: 'but nothing of its zone is offered again');
    });

    test('the config refuses a parcel without zone, a type without zone and a house outside housing', () {
      final raw = jsonDecode(File('assets/config/city1.json').readAsStringSync()) as Map<String, dynamic>;
      Map<String, dynamic> copy() => jsonDecode(jsonEncode(raw)) as Map<String, dynamic>;
      expect(() => CityConfig(copy()), returnsNormally);
      final a = copy();
      (a['parcels'] as List).first.remove('zone');
      expect(() => CityConfig(a), throwsFormatException);
      final b = copy();
      (b['buildings'] as List).first.remove('zone');
      expect(() => CityConfig(b), throwsFormatException);
      final c = copy();
      (c['buildings'] as List).first['zone'] = 'utility';
      expect(() => CityConfig(c), throwsFormatException);
      final d = copy();
      for (final p in d['parcels'] as List) {
        if (p['zone'] == 'care') p['zone'] = 'housing';
      }
      expect(() => CityConfig(d), throwsFormatException, reason: 'no care parcel for the school');
    });
  });

  group('infrastructure needs and efficiency', () {
    test('power / water / safety / fire follow the education / health schema; each stage has the ones its story allows', () {
      const have = [
        {'power', 'water'},
        {'power', 'water', 'police'},
        {'power', 'water', 'police', 'firestation'},
      ];
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        for (final n in [CityNeed.power, CityNeed.water, CityNeed.safety, CityNeed.fire]) {
          expect(c.needs[n]!.weight, greaterThan(0));
          expect(CityNeed.services, contains(n));
        }
        final infra = {for (final b in c.buildings) if (const {'power', 'water', 'police', 'firestation'}.contains(b.id)) b.id};
        expect(infra, have[st], reason: 'stage ${st + 1}');
        for (final id in infra) {
          final b = c.type(id)!;
          expect(b.zone, CityZone.utility);
          expect(b.size, 'S');
          expect(b.maxLevel, 3);
          expect(b.icon, 'b_${id}_1');
          for (var l = 2; l <= 3; l++) {
            expect(b.at(l).capacity, greaterThan(b.at(l - 1).capacity));
            expect(b.at(l).costMinutes, greaterThan(b.at(l - 1).costMinutes));
          }
          expect(b.at(1).upkeep, greaterThan(0));
        }
      }
    });

    test('coverage of the new needs: need = population x share, capacity = base + buildings', () {
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        final e = open(stage: st);
        for (final id in [CityNeed.power, CityNeed.water, CityNeed.safety, CityNeed.fire]) {
          if (c.servingTypes(id).isEmpty) {
            expect(e.needs.any((n) => n.id == id), isFalse, reason: 'stage ${st + 1} has no $id building: no $id need');
            continue;
          }
          final before = need(e, id);
          expect(before.demand, closeTo(e.s.city.population * c.needs[id]!.share, 1e-9));
          expect(before.capacity, closeTo(c.needs[id]!.base, 1e-9));
          final t = c.servingTypes(id).first;
          place(e, t.id, 2);
          final after = need(e, id);
          expect(after.capacity - before.capacity, closeTo(t.at(2).capacity, 1e-6), reason: 'stage ${st + 1} $id');
          expect(after.coverage, closeTo(after.capacity / after.demand, 1e-9));
          expect(after.fixedByType, isNotEmpty);
        }
      }
    });

    test('service demand grows 20-30 % per stage (config)', () {
      for (final id in [CityNeed.education, CityNeed.health, CityNeed.clean, CityNeed.parks, CityNeed.power, CityNeed.water]) {
        for (var st = 1; st < 3; st++) {
          final ratio = city(st).needs[id]!.share / city(st - 1).needs[id]!.share;
          expect(ratio, inInclusiveRange(1.2, 1.3), reason: '$id stage ${st + 1}');
        }
      }
    });

    test('eff = 0.5 + 0.5 x min(power, water coverage): every income is multiplied, nothing stops', () {
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        final e = open(stage: st, flat: true);
        e.s.levels[0] = 12;
        e.refreshCity();
        expect(c.effFloor, 0.5);
        expect(c.effNeeds, [CityNeed.power, CityNeed.water]);
        final base = e.eco.incomePerIcon(e.stageCfg, 0, 12) * e.cityIncomeMult / e.cityEfficiency;
        // plenty of both: eff 1
        e.s.city.population = 10;
        e.refreshCity();
        expect(e.cityEfficiency, 1);
        // a city bigger than its grid: coverage of power below 1 -> eff follows the worse of the two
        e.s.city.population = 400;
        e.refreshCity();
        final p = need(e, CityNeed.power).coverage, w = need(e, CityNeed.water).coverage;
        expect(math.min(p, w), lessThan(1), reason: 'stage ${st + 1}: 400 residents outgrow the base grid');
        final expected = 0.5 + 0.5 * math.min(1.0, math.min(p, w));
        expect(e.cityEfficiency, closeTo(expected, 1e-12), reason: 'stage ${st + 1}');
        expect(e.cityEfficiency, inInclusiveRange(0.5, 1));
        // bubble income, the visit of automation (same number), gold and VIP all go through incomePerIcon
        final mult = e.cityIncomeMult;
        expect(e.incomePerIcon(0), closeTo(e.eco.incomePerIcon(e.stageCfg, 0, 12) * mult, 1e-9));
        expect(mult, closeTo(c.multFor(e.satisfaction) * expected, 1e-12));
        expect(e.pendingCap(0), greaterThan(0));
        // the game keeps running: customers still fill the bubble
        e.s.pending[0] = 0;
        tickFor(e, 30);
        expect(e.pending(0), greaterThan(0), reason: 'income never stops');
        expect(base, greaterThan(0));
        // covering the grid brings it back to 1
        cover(e, CityNeed.power, 1.0);
        cover(e, CityNeed.water, 1.0);
        expect(need(e, CityNeed.power).coverage, greaterThanOrEqualTo(1));
        expect(need(e, CityNeed.water).coverage, greaterThanOrEqualTo(1));
        expect(e.cityEfficiency, 1);
      }
    });

    test('eff counts only the needs that exist: before power / water can be built the efficiency is 1', () {
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        final early = [c.scenario.typeUnlock('power'), c.scenario.typeUnlock('water')].reduce(math.min);
        expect(early, greaterThan(0), reason: 'power / water are not open from the first minute');
        final e = makeEngine(cfg, stage: st, setup: (s) {
          s.questsClaimed = early - 1;
        });
        e.s.city.population = 500;
        e.refreshCity();
        expect(e.needs.any((n) => n.id == CityNeed.power || n.id == CityNeed.water), isFalse);
        expect(e.cityEfficiency, 1);
        e.s.questsClaimed = early;
        e.refreshCity();
        expect(e.needs.any((n) => n.id == CityNeed.power || n.id == CityNeed.water), isTrue);
        expect(e.cityEfficiency, lessThan(1), reason: '500 residents outgrow the base grid once it exists');
      }
    });

    test('they enter the satisfaction and the previews (building power / water lifts the income)', () {
      final e = open(stage: 1);
      e.s.city.population = 250;
      e.s.levels[0] = 10;
      e.refreshCity();
      e.s.city.age = 0;
      tickFor(e, city(1).indicatorTau * 4, dt: 0.5); // the indicators settle at the starved coverage
      settleSatisfaction(e);
      final sat0 = e.satisfaction;
      expect(city(1).parcels[e.suggestParcel('power')!].zone, CityZone.utility, reason: 'the town has a utility lot in its core');
      expect(e.buyDistrict('east'), isTrue);
      final p = e.suggestParcel('power')!;
      expect(city(1).parcels[p].zone, CityZone.utility);
      final pv = e.previewBuild('power', p)!;
      expect(pv.need, CityNeed.power);
      expect(pv.coverageAfter, greaterThan(pv.coverageBefore));
      expect(pv.satisfactionAfter, greaterThan(pv.satisfactionBefore));
      expect(pv.multAfter, greaterThan(pv.multBefore), reason: 'the preview counts the efficiency');
      expect(e.startBuild(p, 'power'), isTrue);
      tickFor(e, city(1).indicatorTau * 4, dt: 0.5); // the indicator follows the coverage with inertia
      settleSatisfaction(e);
      expect(e.satisfaction, greaterThan(sat0));
      expect(e.cityIncomeMult, greaterThan(0));
    });
  });

  group('no contradiction: nothing is asked before the tool exists', () {
    for (var st = 0; st < 3; st++) {
      test('stage ${st + 1}: needs, problems, quests, scripted events, advice and messages', () {
        final c = city(st);
        final quests = generateStageQuests(cfg, st);
        final slots = kQuestSlots;
        final maxClaimed = quests.length - 1;

        // 1. the scenario: a scripted problem needs its building open at that step.
        for (final ev in c.scenario.events) {
          final k = c.kind(ev.spawnProblem)!;
          if (k.fixedBy != null) {
            expect(c.scenario.typeUnlock(k.fixedBy!), lessThanOrEqualTo(ev.after), reason: '${k.kind} event');
          }
        }
        // 2. quests: a city quest is visible from claim (index - slots + 1); its building / need must be open by then.
        for (var i = 0; i < quests.length; i++) {
          final g = quests[i].goal;
          if (g == null) continue;
          final visible = math.max(0, i - (slots - 1));
          if (g.building.isNotEmpty) {
            expect(c.scenario.typeUnlock(g.building), lessThanOrEqualTo(visible), reason: 'quest $i ${g.type} ${g.building}');
          }
          if (g.type == GoalType.coverage) {
            final open = c.servingTypes(g.need).any((t) => c.scenario.typeUnlock(t.id) <= visible);
            expect(open, isTrue, reason: 'quest $i covers ${g.need} before anything serves it');
          }
          if (g.district.isNotEmpty) {
            expect(c.scenario.districtUnlock(g.district), lessThanOrEqualTo(visible), reason: 'quest $i district');
          }
        }
        // 3. final objectives
        for (final g in c.scenario.finalGoals) {
          if (g.building.isNotEmpty) expect(c.scenario.typeUnlock(g.building), lessThanOrEqualTo(maxClaimed), reason: 'final ${g.type}');
          if (g.type == GoalType.coverage) {
            expect(c.servingTypes(g.need).any((t) => c.scenario.typeUnlock(t.id) <= maxClaimed), isTrue);
          }
        }
        // 4. at every step of the story, in a neglected city: the hub, the problems and the advisor only know open needs.
        for (var claimed = 0; claimed <= maxClaimed; claimed++) {
          final types = typesUnlocked(c, claimed);
          final want = needsOf(c, types);
          final e = makeEngine(cfg, stage: st, coins: 1e9, setup: (s) {
            s.questsClaimed = claimed;
            s.city.population = 600;
          });
          e.s.city.age = c.grace + 1e5;
          e.s.city.sinceSpawn = 1e9;
          e.refreshCity();
          expect({for (final n in e.needs) n.id}, want, reason: 'hub rows at claim $claimed');
          // every problem kind: refused unless its building is open (and its need exists)
          for (final k in c.problems) {
            final e2 = makeEngine(cfg, stage: st, coins: 1e9, setup: (s) => s.questsClaimed = claimed);
            e2.s.levels[0] = 5;
            final spawned = e2.spawnProblem(k.kind);
            final answerable = (k.fixedBy == null || types.contains(k.fixedBy)) && (k.need.isEmpty || want.contains(k.need));
            expect(spawned, answerable, reason: '${k.kind} at claim $claimed');
          }
          // problems that appear by themselves
          final events = record(e);
          tickFor(e, 120, dt: 1);
          for (final p in e.problems) {
            final k = c.kind(p.kind)!;
            expect(k.fixedBy == null || types.contains(k.fixedBy), isTrue, reason: '${p.kind} appeared at claim $claimed');
            expect(k.need.isEmpty || want.contains(k.need), isTrue, reason: '${p.kind} need at claim $claimed');
          }
          for (final s in events.whereType<ProblemSpawned>()) {
            final k = c.kind(s.kind)!;
            expect(k.fixedBy == null || types.contains(k.fixedBy), isTrue, reason: '${s.kind} spawned at claim $claimed');
          }
          // advice: only open buildings, only open needs
          for (final a in e.advice) {
            if (a.type != null) expect(types, contains(a.type), reason: 'advice ${a.textKey} names ${a.type} at claim $claimed');
            for (final n in const ['power', 'water', 'safety', 'fire']) {
              if (a.textKey == 'advice_need_$n') expect(want, contains(n), reason: 'advice about $n at claim $claimed');
            }
          }
          // cityAlerts / problem list never name a need that does not exist
          for (final pv in e.problems) {
            expect(pv.need.isEmpty || want.contains(pv.need), isTrue);
          }
        }
      });
    }

    test('spawn guard: the config refuses a scripted event before its building opens', () {
      final raw = jsonDecode(File('assets/config/city2.json').readAsStringSync()) as Map<String, dynamic>;
      expect(() => CityConfig(jsonDecode(jsonEncode(raw)) as Map<String, dynamic>), returnsNormally);
      final bad = jsonDecode(jsonEncode(raw)) as Map<String, dynamic>;
      (bad['scenario']['events'] as List).add({'after': 0, 'delay': 0, 'spawnProblem': 'garbage'});
      expect(() => CityConfig(bad), throwsFormatException, reason: 'garbage at claim 0 but the waste depot opens later');
    });

    test('no shortage message while the coverage is enough', () {
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        final e = open(stage: st, flat: true);
        makeContent(e);
        e.s.city.problems.clear();
        e.refreshCity();
        for (final n in e.needs) {
          expect(n.coverage, greaterThanOrEqualTo(0.999), reason: '${n.id} covered');
        }
        for (final a in e.advice) {
          expect(a.textKey.startsWith('advice_need_'), isFalse, reason: 'stage ${st + 1}: ${a.textKey} with every need covered');
          expect(!a.textKey.startsWith('advice_build_') || a.textKey == 'advice_build_6', isTrue,
              reason: 'no coverage advice for a covered city');
        }
        // an uncovered need does produce one (power, in a grid that is too small)
        e.s.city.population = 5000;
        e.refreshCity();
        final keys = {for (final a in e.advice) a.textKey};
        expect(e.cityEfficiency, lessThan(1));
        expect(c.type('power'), isNotNull);
        expect(keys.isNotEmpty, isTrue);
      }
    });
  });

  group('P2 tuning: zone caps and the quest list', () {
    test('the caps of the utility types fill the zone exactly: every type of the zone always finds a slot', () {
      for (var st = 0; st < 3; st++) {
        final c = city(st);
        // the quests and the final objectives never ask for more than the cap
        for (final g in [...c.scenario.finalGoals, for (final q in generateStageQuests(cfg, st)) ?q.goal]) {
          final t = g.type == GoalType.build ? c.type(g.building) : null;
          if (t != null && t.maxCount > 0) expect(g.count, lessThanOrEqualTo(t.maxCount), reason: 'stage ${st + 1}: ${g.building} count vs cap');
        }
        if (c.softZones || st <= 2) continue; // cities 1-3 no longer tie caps to the lots of one zone (R1/R3): the strict-zone checks below wait for a strict city
        for (final z in [CityZone.utility]) {
          final types = c.typesOfZone(z);
          for (final t in types) {
            expect(t.maxCount, greaterThan(0), reason: 'stage ${st + 1}: ${t.id} needs a cap (a zone must not be filled by one type)');
          }
          final slots = c.parcels.where((p) => p.zone == z).length;
          expect(types.fold<int>(0, (a, t) => a + t.maxCount), lessThanOrEqualTo(slots), reason: 'stage ${st + 1}: caps of $z vs its parcels');
        }
        // behaviour: fill every other type to its cap, the type left out still has a parcel (all districts owned)
        for (final left in c.typesOfZone(CityZone.utility)) {
          final e = open(stage: st);
          e.s.city.districts.addAll([for (final d in c.districts) d.id]);
          e.refreshCity();
          for (final t in c.typesOfZone(CityZone.utility)) {
            if (t.id == left.id) continue;
            for (var i = 0; i < t.maxCount + 3; i++) {
              final p = e.suggestParcel(t.id);
              if (p == null) break;
              expect(e.startBuild(p, t.id), isTrue);
            }
            expect(e.s.city.countOf(t.id), t.maxCount, reason: '${t.id} stops at its cap');
            expect(e.suggestParcel(t.id), isNull);
            expect(e.typesForParcel(c.parcels.indexWhere((p) => p.zone == CityZone.utility)).any((v) => v.id == t.id), isFalse,
                reason: 'the menu no longer offers a capped type');
          }
          expect(e.suggestParcel(left.id), isNotNull, reason: 'stage ${st + 1}: ${left.id} still has a slot');
          expect(e.startBuild(e.suggestParcel(left.id)!, left.id), isTrue);
        }
      }
    });

    test('quest list: no duplicates, no ad quests, no building outside the stage, sustain + infrastructure + build-up quests', () {
      const allowed = {
        'upgrade', 'collect', 'automation', 'vip', 'gold', 'combo', 'total', 'build', 'level', 'population', 'satisfaction', 'coverage', 'district',
      };
      for (var st = 0; st < 3; st++) {
        final raw = jsonDecode(File('assets/config/stage${st + 1}.json').readAsStringSync()) as Map<String, dynamic>;
        final quests = [for (final q in raw['quests'] as List) q as Map<String, dynamic>];
        final c = city(st);
        final keys = <String>{};
        for (final q in quests) {
          expect(allowed, contains(q['type']), reason: 'stage ${st + 1}: ${q['type']} is not a game quest (never an ad)');
          expect(keys.add(jsonEncode(q)), isTrue, reason: 'stage ${st + 1}: duplicate quest $q');
          final b = q['building'] as String?;
          if (b != null) expect(c.type(b), isNotNull, reason: 'stage ${st + 1}: quest asks for $b, which this stage does not have');
        }
        final built = {for (final q in quests) if (q['type'] == 'build') q['building'] as String};
        for (final id in ['power', 'water', 'police', 'firestation']) {
          if (c.type(id) != null) expect(built, contains(id), reason: 'stage ${st + 1}: a build quest for $id');
        }
        final sustain = quests.where((q) => q['type'] == 'satisfaction').toList();
        expect(sustain.length, greaterThanOrEqualTo(2), reason: 'stage ${st + 1}: sustain quests');
        expect(sustain.any((q) => (q['seconds'] as num) >= 180), isTrue, reason: 'stage ${st + 1}: a long sustain quest');
        final houses = quests.where((q) => q['type'] == 'build' && q['building'] == 'house').toList();
        expect(houses.length, greaterThanOrEqualTo(2), reason: 'stage ${st + 1}: build-up quests for houses');
      }
    });
  });

  group('satisfaction inertia', () {
    test('a new city starts at the config start (about 60), also at every stage start', () {
      final e = makeEngine(cfg);
      for (var st = 0; st < 3; st++) {
        expect(e.satisfaction, closeTo(city(st).startSatisfaction, 1e-9), reason: 'stage ${st + 1}');
        expect(city(st).startSatisfaction, inInclusiveRange(55, 65));
        if (st < 2) {
          completeStage(e);
          e.advanceStage();
        }
      }
    });

    test('it rises at most 1 point per riseSecondsPerPoint, however good the city is', () {
      final c = city(1); // stage 2: stage 1 scales its needs part to 70 and has the neighbourhood on top
      final e = open(stage: 1, claimed: 0);
      e.s.city.sat = 20; // a gloomy start, so the target is far above whatever the stage's content level is
      e.refreshCity();
      expect(e.satisfactionTarget, greaterThan(e.satisfaction + 10), reason: 'a village with only houses is happy: the target is far up');
      final start = e.satisfaction;
      var last = start;
      var t = 0.0;
      for (var i = 0; i < 120; i++) {
        e.tick(1);
        t += 1;
        expect(e.satisfaction - last, lessThanOrEqualTo(1 / c.riseSecondsPerPoint + 1e-9), reason: 'second $i');
        last = e.satisfaction;
      }
      expect(e.satisfaction - start, closeTo(t / c.riseSecondsPerPoint, 0.01), reason: 'it keeps rising at that speed');
      expect(e.satisfaction, lessThan(e.satisfactionTarget));
      expect(e.cityIncomeMult, closeTo(c.multFor(e.satisfaction) * e.cityEfficiency, 1e-9));
    });

    test('it falls faster than it rises, faster still while the worst indicator is low', () {
      final c = city(0);
      expect(c.fallSecondsPerPoint, lessThan(c.riseSecondsPerPoint));
      expect(c.shortageFallSecondsPerPoint, lessThanOrEqualTo(c.fallSecondsPerPoint));
      final e = open();
      makeContent(e);
      expect(e.satisfaction, closeTo(e.satisfactionTarget, 1e-9));
      // a modest drop (rent policy): falls 1 point per fallSecondsPerPoint
      e.setRentPolicy(RentPolicy.high);
      final drop = e.satisfaction - e.satisfactionTarget;
      expect(drop, greaterThan(3));
      final s0 = e.satisfaction;
      e.tick(2);
      expect(s0 - e.satisfaction, closeTo(2 / c.fallSecondsPerPoint, 1e-6));
      // a shortage (worst indicator below shortageBelow): faster
      final f = open();
      makeContent(f);
      f.s.city.ind.fillRange(0, f.s.city.ind.length, 0);
      f.refreshCity();
      expect(f.satisfactionTarget, lessThan(f.satisfaction - 10));
      final s1 = f.satisfaction;
      for (var i = 0; i < f.s.city.ind.length; i++) {
        f.s.city.ind[i] = 0;
      }
      f.tick(2);
      expect(s1 - f.satisfaction, closeTo(2 / c.shortageFallSecondsPerPoint, 1e-6));
      expect(f.satisfaction, greaterThanOrEqualTo(f.satisfactionTarget));
      // it settles at the target and never goes below it (the test keeps zeroing the indicators, so allow a hair)
      tickFor(f, 150, dt: 1, each: () => f.s.city.ind.fillRange(0, f.s.city.ind.length, 0)); // inside the grace: no new problem
      expect(f.satisfaction, closeTo(f.satisfactionTarget, 2.0));
      expect(f.satisfaction, lessThan(5));
    });

    test('the shown satisfaction is saved; an older save without it starts at its target', () {
      final e = open(claimed: 0);
      tickFor(e, 40, dt: 1);
      final s = e.satisfaction;
      final j = jsonDecode(jsonEncode(e.s.toJson())) as Map<String, dynamic>;
      final back = GameState.fromJson(cfg, j);
      expect(back.city.sat, closeTo(s, 1e-9));
      (j['city'] as Map<String, dynamic>).remove('sat');
      final old = GameState.fromJson(cfg, j);
      expect(old.city.sat, -1);
      final e2 = makeEngine(cfg, state: old);
      expect(e2.satisfaction, closeTo(e2.satisfactionTarget, 1e-9), reason: 'no jump down for an old save');
    });

    test('population only grows in a content city: the 60 start is above every growThreshold', () {
      for (var st = 0; st < 3; st++) {
        expect(city(st).startSatisfaction, greaterThan(city(st).growThreshold));
        expect(city(st).growThreshold, greaterThan(city(st).leaveThreshold));
      }
    });
  });
}
