import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/adjacency.dart';
import 'package:omranha/game/city.dart';

import 'unit_support.dart';

/// R3: cities 2 and 3 carry the neighbourhood system (graph, soft zones, their own rules) and ten big levels
/// gated by finished city buildings, like city 1. These tests describe the SHAPE of that data (no balance numbers:
/// the numbers are tuned by test/sim).
void main() {
  final cfg = loadCfg(gates: true);

  for (final stage in [1, 2]) {
    final n = stage + 1;
    final city = cfg.city(stage)!;
    final st = cfg.stage(stage);
    final graph = city.neighbors!;
    final adj = city.adjacency!;
    final city1Rules = {for (final r in cfg.city(0)!.adjacency!.rules) '${r.a}|${r.b}'};

    group('city $n', () {
      test('graph: symmetric, in range, no self loops, every lot has >= 2 neighbours, connected', () {
        expect(city.softZones, isTrue);
        expect(graph.length, city.parcels.length);
        for (var i = 0; i < graph.length; i++) {
          expect(graph[i].length, greaterThanOrEqualTo(2), reason: 'lot $i');
          for (final j in graph[i]) {
            expect(j, inInclusiveRange(0, graph.length - 1));
            expect(j, isNot(i));
            expect(graph[j], contains(i), reason: 'symmetric $i-$j');
          }
        }
        final seen = {0};
        final todo = [0];
        while (todo.isNotEmpty) {
          for (final q in graph[todo.removeLast()]) {
            if (seen.add(q)) todo.add(q);
          }
        }
        expect(seen.length, graph.length, reason: 'one connected town');
      });

      test('every rule names a real building or tag, and the stage has its own block in adjacency.json', () {
        final names = {'*', for (final b in city.buildings) ...[b.id, ...b.tags]};
        for (final r in adj.rules) {
          expect(names, contains(r.a), reason: '${r.a}|${r.b}');
          expect(names, contains(r.b), reason: '${r.a}|${r.b}');
        }
        expect(identical(adj, cfg.city(0)!.adjacency), isFalse);
      });

      test('at least two rules that city 1 does not have (so each city plays differently)', () {
        final own = {for (final r in adj.rules) '${r.a}|${r.b}'};
        final reversed = {for (final r in adj.rules) '${r.b}|${r.a}'};
        final fresh = own.where((k) => !city1Rules.contains(k) && !city1Rules.contains(k.split('|').reversed.join('|')));
        expect(fresh.length, greaterThanOrEqualTo(2), reason: 'new rules: $fresh (reversed $reversed)');
      });

      test('free parcels: more parcels than required buildings, and the sum of the type limits exceeds the parcels', () {
        final free = city.parcels.length - city.required.length;
        expect(free, greaterThanOrEqualTo(10), reason: 'lots left for houses / trade / second copies');
        for (final id in city.required) {
          expect(city.type(id), isNotNull, reason: id);
          expect(city.scenario.typeUnlocks.containsKey(id), isTrue, reason: '$id needs an unlock entry');
        }
        var limit = 0;
        for (final b in city.buildings) {
          limit += b.maxCount > 0 ? b.maxCount : city.parcels.length;
        }
        expect(limit, greaterThan(city.parcels.length), reason: 'not everything fits everywhere: the player chooses');
      });

      test('trade buildings (optional) exist and never take the lots of the required ones', () {
        for (final id in ['shop', 'workshop']) {
          final t = city.type(id)!;
          expect(t.optional, isTrue, reason: id);
          expect(t.isTrade, isTrue, reason: id);
          expect(city.scenario.typeUnlocks.containsKey(id), isTrue, reason: id);
        }
        expect(city.required, isNot(contains('shop')));
      });

      test('zones are soft: every zone of the city is used by lots, and all four zone colours exist', () {
        final zones = {for (final p in city.parcels) p.zone};
        expect(zones, containsAll([CityZone.housing, CityZone.care, CityZone.utility, CityZone.commerce]));
      });

      test('ten big levels: cap 10, ascending gates in 2..cap that never ask for more buildings than lots', () {
        expect(st.cap, 10);
        expect(st.levelGates.length, greaterThanOrEqualTo(8));
        var last = 0;
        for (final e in (st.levelGates.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
          expect(e.key, inInclusiveRange(2, st.cap));
          expect(e.value, greaterThanOrEqualTo(last), reason: 'level ${e.key}');
          last = e.value;
          expect(e.value, lessThanOrEqualTo(city.parcels.length));
        }
        expect(st.oldLaneCap, greaterThan(st.cap), reason: 'old saves are converted');
        expect(st.migrationGems, greaterThan(0));
      });

      test('quests only ask for lane levels the cap allows, and the milestones are the big-level ones', () {
        for (final q in st.quests) {
          if (q.type == 'upgrade') expect(q.target, inInclusiveRange(2, st.cap));
        }
        expect(st.milestones.map((m) => m.key), [2, 4, 6, 8, 10]);
      });
    });
  }

  test('adjacency.json: stage 2 and stage 3 each override the full rule set of their city', () {
    final a1 = cfg.city(0)!.adjacency!, a2 = cfg.city(1)!.adjacency!, a3 = cfg.city(2)!.adjacency!;
    expect(a2.rules.length, isNot(a1.rules.length));
    expect(a2.rules.any((r) => r.a == 'water' || r.a == 'guard'), isTrue, reason: 'town: water frontage / guarded streets');
    expect(a3.rules.any((r) => r.a == 'landmark'), isTrue, reason: 'city: landmark halo');
    expect(a3.rules.any((r) => r.a == 'industrial'), isTrue, reason: 'city: industry');
    expect(a2.hops, isNot(a3.hops), reason: 'the reach of services differs per city');
    for (final a in [a2, a3]) {
      expect(a.satCap, greaterThan(0));
      expect(a.rules.every((r) => !(r.onA.isNone && r.onB.isNone)), isTrue);
    }
    expect(AdjEffect.none.isNone, isTrue);
  });
}
