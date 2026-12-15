import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/adjacency.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';

import 'unit_support.dart';

/// R1: where a building stands matters (neighbours, soft zones, service reach, trade income).
void main() {
  final cfg = loadCfg();
  final city = cfg.city(0)!;
  final graph = city.neighbors!;
  final adj = city.adjacency!;

  List<ParcelSlot> empty() => [for (var i = 0; i < city.parcels.length; i++) ParcelSlot()];
  void put(List<ParcelSlot> ps, int i, String type, [int level = 1]) {
    ps[i] = ParcelSlot(type: type, level: level, state: ParcelState.built);
  }

  AdjResult eval(List<ParcelSlot> ps) => evaluateAdjacency(adj, graph, CityEngine.adjParcels(city, ps));

  test('city 1 graph: symmetric, in range, every lot has >= 2 neighbours; cities 2 and 3 have one too', () {
    expect(graph.length, city.parcels.length);
    for (var i = 0; i < graph.length; i++) {
      expect(graph[i].length, greaterThanOrEqualTo(2), reason: 'lot $i');
      for (final j in graph[i]) {
        expect(j, inInclusiveRange(0, graph.length - 1));
        expect(j, isNot(i));
        expect(graph[j], contains(i), reason: 'symmetric $i-$j');
      }
    }
    expect(city.softZones, isTrue);
    expect(cfg.city(1)!.softZones, isTrue);
    expect(cfg.city(2)!.softZones, isTrue);
  });

  test('every rule names a real building or tag', () {
    final names = {'*', for (final b in city.buildings) ...[b.id, ...b.tags]};
    for (final r in adj.rules) {
      expect(names, contains(r.a));
      expect(names, contains(r.b));
    }
  });

  test('soft zones: a school fits a housing lot in every converted city (soft zones); without the graph the zones are strict', () {
    final e = makeEngine(cfg, coins: 1e9);
    e.s.questsClaimed = 20;
    e.refreshCity();
    final housingLot = city.parcels.indexWhere((p) => p.zone == CityZone.housing);
    expect(e.typesForParcel(housingLot).map((t) => t.id), containsAll(['school', 'house', 'shop']));
    final e2 = makeEngine(cfg, stage: 1, coins: 1e9);
    e2.s.questsClaimed = 30;
    e2.refreshCity();
    final housing2 = cfg.city(1)!.parcels.indexWhere((p) => p.zone == CityZone.housing);
    expect(e2.typesForParcel(housing2).map((t) => t.id), containsAll(['school', 'house']));
    final e3 = makeEngine(cfg, stage: 2, coins: 1e9);
    e3.s.questsClaimed = 30;
    e3.refreshCity();
    final housing3 = cfg.city(2)!.parcels.indexWhere((p) => p.zone == CityZone.housing);
    expect(e3.typesForParcel(housing3).map((t) => t.id), containsAll(['school', 'house']));
    final strict = makeEngine(loadCfg(graph: false), stage: 2, coins: 1e9);
    final housingS = strict.cityCfg!.parcels.indexWhere((p) => p.zone == CityZone.housing);
    expect(strict.typesForParcel(housingS).map((t) => t.id), isNot(contains('school')));
  });

  test('park next to a house: more residents, happier city; workshop next to a house: fewer residents, unhappier', () {
    final base = empty();
    put(base, 0, 'house');
    final alone = eval(base);
    expect(alone.capMult[0], closeTo(1 + adj.zoneMatchBonus, 1e-9), reason: 'lot 0 is a housing lot: own-zone bonus only');
    final withPark = [...base.map((p) => p.copy())];
    put(withPark, 1, 'park');
    final g = eval(withPark);
    expect(g.capMult[0], greaterThan(alone.capMult[0]));
    expect(g.sat, greaterThan(0));
    final withShop = [...base.map((p) => p.copy())];
    put(withShop, 1, 'workshop');
    final b = eval(withShop);
    expect(b.capMult[0], lessThan(alone.capMult[0]));
    expect(b.sat, lessThan(0));
  });

  test('shops: a house next door helps, a rival shop hurts, a workshop helps; a far-away shop is neutral', () {
    final ps = empty();
    put(ps, 2, 'shop'); // lot 2: commerce lot, neighbours 0, 8, 12, 13
    final alone = eval(ps).yieldMult[2];
    final nearHouse = [...ps.map((p) => p.copy())];
    put(nearHouse, 0, 'house');
    expect(eval(nearHouse).yieldMult[2], greaterThan(alone));
    final rival = [...ps.map((p) => p.copy())];
    put(rival, 12, 'shop');
    expect(eval(rival).yieldMult[2], lessThan(alone));
    final work = [...ps.map((p) => p.copy())];
    put(work, 8, 'workshop');
    expect(eval(work).yieldMult[2], greaterThan(alone));
    final far = [...ps.map((p) => p.copy())];
    put(far, 16, 'shop');
    expect(eval(far).yieldMult[2], closeTo(alone, 1e-9));
  });

  test('services reach only houses within 2 lots: a clinic by the houses covers more than one at the far end', () {
    final ps = empty();
    put(ps, 0, 'house');
    put(ps, 1, 'house');
    put(ps, 9, 'house');
    final near = [...ps.map((p) => p.copy())];
    put(near, 2, 'clinic'); // lot 2 is 1 hop from 0, 2 from 1 and 9
    final far = [...ps.map((p) => p.copy())];
    put(far, 17, 'clinic');
    expect(eval(near).reach[2], greaterThan(eval(far).reach[17]));
    expect(eval(far).reach[17], closeTo(adj.reachFloor, 1e-9), reason: 'no house in reach = the floor');
    expect(eval(near).reach[2], lessThanOrEqualTo(1 + adj.zoneMatchBonus + 1e-9));
  });

  test('previewPlacement: the number is positive where a building fits, negative where it hurts, and names the neighbours it touches', () {
    final ps = empty();
    put(ps, 0, 'house');
    put(ps, 1, 'house');
    final parcels = CityEngine.adjParcels(city, ps);
    AdjParcel cand(String id) {
      final t = city.type(id)!;
      return AdjParcel(
          type: id, tags: t.tags, typeZone: t.zone, parcelZone: city.parcels[9].zone, house: t.isHouse, trade: t.isTrade, service: !t.isHouse && !t.isTrade);
    }

    final park = previewPlacement(adj, graph, parcels, 9, cand('park'));
    final work = previewPlacement(adj, graph, parcels, 9, cand('workshop'));
    expect(park.score, greaterThan(work.score));
    expect(work.bad, isTrue);
    expect(work.neighbors.keys, containsAll([0, 1]));
    expect(work.neighbors[0]!, lessThan(0));
  });

  test('income: a shop next to houses pays more than the same shop alone; the city engine uses it', () {
    GameEngine build(List<(int, String)> lots) {
      final e = makeEngine(cfg, coins: 1e9, flatCity: true);
      e.s.questsClaimed = 20;
      for (final (i, t) in lots) {
        e.s.city.parcels[i]
          ..type = t
          ..level = 2
          ..state = ParcelState.built;
      }
      e.refreshCity();
      return e;
    }

    final lonely = build([(2, 'shop'), (16, 'house')]);
    final social = build([(2, 'shop'), (0, 'house')]);
    expect(social.rentPerSecond, greaterThan(lonely.rentPerSecond));
    final rivals = build([(2, 'shop'), (12, 'shop'), (16, 'house')]);
    final single = build([(2, 'shop'), (16, 'house')]);
    // two rival shops earn less than two independent shops would (each loses 25 %)
    final two = rivals.rentPerSecond - single.rentPerSecond;
    final one = single.rentPerSecond - build([(16, 'house')]).rentPerSecond;
    expect(two, lessThan(one * 1.5));
  });

  test('moving a building: costs coins, keeps the level, frees the old lot, refuses taken / far-away / unaffordable moves', () {
    final e = makeEngine(cfg, coins: 1e9);
    e.s.questsClaimed = 20;
    e.s.city.parcels[0]
      ..type = 'house'
      ..level = 2
      ..state = ParcelState.built;
    e.refreshCity();
    final cost = e.moveCost(0)!;
    expect(cost, greaterThan(0));
    expect(e.moveBuilding(0, 0), isFalse);
    e.s.city.parcels[1]
      ..type = 'house'
      ..level = 1
      ..state = ParcelState.built;
    expect(e.moveBuilding(0, 1), isFalse, reason: 'taken');
    final before = e.s.coins;
    expect(e.moveBuilding(0, 3), isTrue);
    expect(e.s.coins, closeTo(before - cost, 1e-6));
    expect(e.s.city.parcels[0].level, 0);
    expect(e.s.city.parcels[3].type, 'house');
    expect(e.s.city.parcels[3].level, 2);
    expect(e.moveCost(0), isNull, reason: 'nothing stands on lot 0 now');
    e.s.coins = 0;
    expect(e.moveBuilding(3, 4), isFalse, reason: 'cannot pay');
    expect(e.s.city.parcels[3].level, 2);
    expect(e.moveBuilding(3, 4, free: true), isTrue, reason: 'a watched ad makes it free');
  });

  test('placement previews list every free lot the type fits, with a number', () {
    final e = makeEngine(cfg, coins: 1e9);
    e.s.questsClaimed = 20;
    e.s.city.districts.addAll(['north', 'east']);
    e.s.city.parcels[0]
      ..type = 'house'
      ..level = 1
      ..state = ParcelState.built;
    e.refreshCity();
    final pv = e.placementPreviews('park');
    expect(pv.containsKey(0), isFalse, reason: 'lot 0 is taken');
    expect(pv.keys, containsAll([1, 2, 3]));
    expect(pv[1]!.score, greaterThan(pv[3]!.score), reason: 'lot 1 touches the house, lot 3 does not');
    expect(e.placementPreviews('house').keys, isNot(contains(0)));
    expect(makeEngine(cfg, stage: 1).placementPreviews('house'), isNotEmpty, reason: 'city 2 has a graph now');
    expect(makeEngine(cfg, stage: 2).placementPreviews('house'), isNotEmpty, reason: 'city 3 has a graph now');
    expect(makeEngine(loadCfg(graph: false), stage: 2).placementPreviews('house'), isEmpty, reason: 'no graph, no previews');
  });
}
