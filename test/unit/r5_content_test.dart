// Rework R5: schema and consistency checks of the data of cities 4 (harbour) and 5 (green valley):
// assets/config/{city,stage}{4,5}.json, adjacency_r5.json, requests_r5.json, l10n_r5.json.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/adjacency.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/requests.dart';

import 'r5_support.dart';

const _langs = ['en', 'ar', 'tr'];
final _arb = {
  for (final l in _langs) l: r5Json('../../lib/l10n/app_$l.arb'),
};

Map<String, dynamic> _arbOf(String l) => _arb[l]!;

void main() {
  final l10n = r5Json('l10n_r5.json');
  final cities = {4: r5Json('city4.json'), 5: r5Json('city5.json')};
  final stages = {4: r5Json('stage4.json'), 5: r5Json('stage5.json')};
  final adjacency = r5Adjacency();
  final adjR5 = r5Json('adjacency_r5.json');

  bool hasKey(String k, [String lang = 'en']) =>
      (l10n[k] is Map && (l10n[k] as Map)[lang] is String && ((l10n[k] as Map)[lang] as String).trim().isNotEmpty) ||
      ((_arbOf(lang)[k]) is String && (_arbOf(lang)[k] as String).trim().isNotEmpty);

  for (final n in [4, 5]) {
    final city = cities[n]!;
    final stage = stages[n]!;

    group('city $n', () {
      test('loads with the shipped parsers (5 stages assembled in memory)', () {
        final cfg = r5Config();
        expect(cfg.stageCount, 5);
        expect(cfg.stage(n - 1).lanes, 5);
        expect(cfg.city(n - 1), isNotNull);
        expect(cfg.city(n - 1)!.softZones, isTrue, reason: 'neighbours + adjacency switch the soft zones on');
      });

      test('more parcels than city 3, and a neighbour graph that is symmetric, connected and without loops', () {
        final parcels = city['parcels'] as List;
        final nb = [for (final l in city['neighbors'] as List) [for (final x in l as List) (x as num).toInt()]];
        expect(parcels.length, greaterThan(28), reason: 'city 3 has 28');
        expect(parcels.length, n == 4 ? 34 : 38);
        expect(nb.length, parcels.length);
        for (var i = 0; i < nb.length; i++) {
          expect(nb[i].toSet().length, nb[i].length, reason: 'duplicate neighbour of $i');
          expect(nb[i].length, greaterThanOrEqualTo(2), reason: 'parcel $i has fewer than 2 neighbours');
          for (final j in nb[i]) {
            expect(j, inInclusiveRange(0, parcels.length - 1));
            expect(j, isNot(i), reason: 'self loop on $i');
            expect(nb[j], contains(i), reason: 'neighbours not symmetric: $i -> $j');
          }
        }
        final seen = <int>{0};
        final todo = [0];
        while (todo.isNotEmpty) {
          for (final j in nb[todo.removeLast()]) {
            if (seen.add(j)) todo.add(j);
          }
        }
        expect(seen.length, parcels.length, reason: 'the parcel graph must be connected');
        // the art json (once rendered) and the config agree on parcel count, size and district
        final art = File('assets/stages/stage$n/city.json');
        if (art.existsSync()) {
          final a = r5ArtParcels(art);
          expect(a.length, parcels.length);
          for (var i = 0; i < a.length; i++) {
            expect(a[i].$1, (parcels[i] as Map)['size'], reason: 'size of parcel $i');
            expect(a[i].$2, (parcels[i] as Map)['district'], reason: 'district of parcel $i');
          }
        }
      });

      test('parcel zones, sizes and districts are valid; every building type fits some parcel; L types only on L', () {
        final c = r5Config().city(n - 1)!;
        final sizes = {for (final p in c.parcels) p.size};
        expect(sizes, containsAll(['S', 'L']));
        for (final t in c.buildings) {
          expect(c.parcels.any((p) => t.fits(p.size)), isTrue, reason: t.id);
          expect(t.levels.length, anyOf(2, 3), reason: t.id);
          if (t.size == 'L') {
            expect(t.parcelSizes, ['L'], reason: '${t.id} is large: only L parcels');
          }
        }
        final lCount = c.parcels.where((p) => p.size == 'L').length;
        final lTypes = c.buildings.where((t) => t.size == 'L').length;
        expect(lTypes, greaterThanOrEqualTo(2));
        expect(lCount, greaterThanOrEqualTo(lTypes), reason: 'every L type finds an L parcel');
      });

      test('every need has a serving building; required types exist; more wanted buildings than parcels', () {
        final c = r5Config().city(n - 1)!;
        for (final need in CityNeed.services) {
          expect(c.servingTypes(need), isNotEmpty, reason: need);
        }
        for (final r in c.required) {
          expect(c.type(r), isNotNull, reason: 'required $r');
        }
        final wanted = c.buildings.fold<int>(0, (s, t) => s + (t.maxCount == 0 ? 3 : t.maxCount));
        expect(wanted, greaterThan(c.parcels.length), reason: 'parcels are scarce on purpose (plan 3.1)');
      });

      test('stage file: 5 lanes, cap, about 10 big level gates, 45+ quests, a campaign-length window', () {
        final lanes = stage['buildings'] as List;
        expect(lanes.length, 5);
        expect(stage['id'], n);
        expect(stage['cap'], 12);
        final gates = {for (final e in (stage['levelGates'] as Map).entries) int.parse(e.key): (e.value as num).toInt()};
        expect(gates.length, inInclusiveRange(9, 11));
        var last = 0;
        for (var l = 3; l <= 12; l++) {
          expect(gates[l], isNotNull, reason: 'gate of level $l');
          expect(gates[l]!, greaterThan(last));
          last = gates[l]!;
        }
        expect(last, lessThanOrEqualTo((city['parcels'] as List).length), reason: 'gate needs more buildings than parcels');
        expect((stage['quests'] as List).length, greaterThanOrEqualTo(45));
        final win = (stage['timeTarget']['adsMinutes'] as List).map((e) => (e as num).toDouble()).toList();
        expect(win[0], greaterThanOrEqualTo(240), reason: 'cities 4 and 5 are the longest of the campaign');
        for (var i = 1; i < lanes.length; i++) {
          final a = lanes[i - 1] as Map, b = lanes[i] as Map;
          expect(b['baseIncome'], greaterThan(a['baseIncome']));
          expect(b['baseCost'], greaterThan(a['baseCost']));
        }
      });

      test('every quest building is buildable (unlocked) before the quest appears; counts and levels are reachable', () {
        final c = r5Config().city(n - 1)!;
        final quests = stage['quests'] as List;
        final lanes = (stage['buildings'] as List).length;
        for (var i = 0; i < quests.length; i++) {
          final q = quests[i] as Map<String, dynamic>;
          final claims = math.max(0, i - 2); // quest i is handed out after max(0, i-2) claims
          final type = q['type'] as String;
          if (type == 'build' || type == 'level') {
            final b = q['building'] as String;
            final t = c.type(b);
            expect(t, isNotNull, reason: 'quest $i: unknown building $b');
            expect(c.scenario.typeUnlock(b), lessThanOrEqualTo(claims), reason: 'quest $i ($type $b) appears after $claims claims but $b unlocks after ${c.scenario.typeUnlock(b)}');
            if (type == 'build') {
              final cnt = (q['count'] as num).toInt();
              if (t!.maxCount > 0) expect(cnt, lessThanOrEqualTo(t.maxCount), reason: 'quest $i builds $cnt $b, max ${t.maxCount}');
            } else {
              expect((q['level'] as num).toInt(), lessThanOrEqualTo(t!.maxLevel), reason: 'quest $i: $b has ${t.maxLevel} levels');
            }
          }
          if (type == 'district') {
            final d = q['district'] as String;
            expect(c.scenario.districtUnlock(d), lessThanOrEqualTo(claims), reason: 'district $d');
          }
          if (type == 'upgrade') {
            expect(q['lane'] as num, lessThan(lanes));
            expect((q['level'] as num).toInt(), lessThanOrEqualTo(12));
          }
          if (type == 'coverage') {
            final need = q['need'] as String;
            expect(c.servingTypes(need).any((t) => c.scenario.typeUnlock(t.id) <= claims), isTrue, reason: 'quest $i coverage of $need');
          }
        }
        // every scripted problem has its fixing building open when it appears (CityConfig also checks this on load)
        for (final e in c.scenario.events) {
          final k = c.kind(e.spawnProblem)!;
          expect(c.scenario.typeUnlock(k.fixedBy!), lessThanOrEqualTo(e.after));
        }
        // lots: before a district opens, the quests so far must fit on the lots owned (core + opened districts)
        final owned = <String, int>{};
        for (final p in c.parcels) {
          owned[p.district] = (owned[p.district] ?? 0) + 1;
        }
        for (var i = 0; i < quests.length; i++) {
          final claims = math.max(0, i - 2);
          var lots = owned['core']!;
          for (final d in c.districts) {
            if (c.scenario.districtUnlock(d.id) <= claims) lots += owned[d.id] ?? 0;
          }
          final needed = {
            for (var k = 0; k <= i; k++)
              if ((quests[k] as Map)['type'] == 'build') (quests[k] as Map)['building'] as String: 0,
          }.length;
          expect(lots, greaterThan(needed), reason: 'quest $i: $needed different building types asked, $lots lots reachable');
        }
        // required types: all open before the lots of the first districts can be filled by other buildings
        for (final r in c.required) {
          expect(c.scenario.typeUnlock(r), lessThanOrEqualTo(24), reason: 'required $r unlocks too late');
        }
      });

      test('twist data: goals ask for buildings that are open by then', () {
        final c = r5Config().city(n - 1)!;
        final twist = city['twist'] as Map<String, dynamic>;
        final goals = twist['goals'] as List;
        expect(goals.length, greaterThanOrEqualTo(3));
        for (final g in goals) {
          final after = ((g as Map)['afterQuests'] as num).toInt();
          expect(after, lessThan((stage['quests'] as List).length));
          if (twist['kind'] == 'contracts') {
            for (final t in ['dock', 'cannery', 'workshop']) {
              expect(c.scenario.typeUnlock(t), lessThanOrEqualTo(after), reason: '$t before contract goal');
            }
          } else {
            for (final t in ['solar', 'recycling', 'park']) {
              expect(c.scenario.typeUnlock(t), lessThanOrEqualTo(after), reason: '$t before carbon goal');
            }
          }
        }
        // new incident kinds target building types of this city
        final kinds = ((city['play'] as Map)['incidents'] as Map)['kinds'] as Map<String, dynamic>;
        for (final e in kinds.entries) {
          for (final t in (e.value['targets'] as List)) {
            expect(c.type(t as String), isNotNull, reason: 'incident ${e.key} targets unknown $t');
          }
        }
        final fin = (city['play'] as Map)['finale'] as Map;
        expect((fin['options'] as List).length, 4);
        expect((city['star3'] as Map)['nameKey'], isA<String>());
      });

      test('adjacency block stage$n parses and names only known buildings, tags or *', () {
        final c = r5Config().city(n - 1)!;
        final block = adjR5['stage$n'] as Map<String, dynamic>;
        final a = AdjacencyConfig({...adjacency, ...block});
        expect(a, isNotNull);
        final ids = {for (final t in c.buildings) t.id};
        final tags = {for (final t in c.buildings) ...t.tags};
        for (final r in block['rules'] as List) {
          for (final k in ['a', 'b']) {
            final v = (r as Map)[k] as String;
            expect(v == '*' || ids.contains(v) || tags.contains(v), isTrue, reason: 'rule key "$v" is no building / tag of city $n');
          }
        }
        final newTypes = n == 4 ? ['dock', 'warehouse', 'cannery', 'lighthouse', 'terminal'] : ['gasplant', 'solar', 'wind', 'battery', 'recycling', 'solarpark'];
        final mentioned = {for (final r in block['rules'] as List) ...[(r as Map)['a'], r['b']]};
        for (final t in newTypes) {
          expect(mentioned, contains(t), reason: 'new type $t has no neighbourhood rule');
        }
      });
    });
  }

  group('requests_r5', () {
    final req = r5Requests();
    final rq = RequestsConfig(req);
    final mine = [for (final c in r5Json('requests_r5.json')['cards'] as List) c as Map<String, dynamic>];

    test('at least 12 new cards per city, unique ids, two choices, balanced, chains resolve', () {
      for (final n in [4, 5]) {
        final cs = mine.where((c) => c['city'] == n).toList();
        expect(cs.length, greaterThanOrEqualTo(12), reason: 'city $n');
        expect(cs.where((c) => (c['cond'] as Map).containsKey('after')).length, greaterThanOrEqualTo(1), reason: 'a chain per city');
      }
      expect({for (final c in rq.cards) c.id}.length, rq.cards.length, reason: 'ids unique across requests.json + requests_r5.json');
      for (final m in mine) {
        final c = rq.byId(m['id'] as String)!;
        expect(c.choices.length, 2);
        final a = rq.valueOf(c.choices[0]), b = rq.valueOf(c.choices[1]);
        final gap = (a - b).abs() / math.max(a.abs(), b.abs());
        expect(gap, lessThanOrEqualTo(rq.maxGap + 1e-9), reason: c.id);
      }
    });

    test('a card needing a building only names buildings of its own city; cards without one still carry a city', () {
      for (final m in mine) {
        final n = (m['city'] as num).toInt();
        final c = r5Config().city(n - 1)!;
        for (final t in ((m['cond'] as Map)['types'] as List? ?? const [])) {
          expect(c.type(t as String), isNotNull, reason: '${m['id']} needs $t, not in city $n');
        }
        final prefix = n == 4 ? 'h_' : 'g_';
        expect((m['id'] as String).startsWith(prefix), isTrue);
      }
    });
  });

  group('l10n_r5', () {
    final keys = [for (final k in l10n.keys) if (!k.startsWith('_')) k];

    test('every entry has en, ar and tr text; ar is Arabic, tr is not Arabic; same placeholders everywhere', () {
      expect(keys.length, greaterThan(150));
      final arabic = RegExp(r'[؀-ۿ]');
      final ph = RegExp(r'\{(\w+)\}');
      for (final k in keys) {
        final m = l10n[k] as Map<String, dynamic>;
        for (final l in _langs) {
          expect(m[l], isA<String>(), reason: '$k.$l');
          expect((m[l] as String).trim(), isNotEmpty, reason: '$k.$l');
        }
        expect(arabic.hasMatch(m['ar'] as String), isTrue, reason: '$k.ar must be Arabic');
        expect(arabic.hasMatch(m['en'] as String), isFalse, reason: '$k.en');
        expect(arabic.hasMatch(m['tr'] as String), isFalse, reason: '$k.tr');
        final sets = {for (final l in _langs) (ph.allMatches(m[l] as String).map((x) => x.group(1)!).toSet().toList()..sort()).join(',')};
        expect(sets.length, 1, reason: '$k: placeholders differ between languages ($sets)');
        expect(m['en'], isNot(equals(m['ar'])));
      }
    });

    test('no key of l10n_r5 clashes with an existing ARB key', () {
      for (final k in keys) {
        expect(_arbOf('en').containsKey(k), isFalse, reason: '$k already exists in app_en.arb');
      }
    });

    test('every string key the R5 data refers to exists (en, ar, tr), in l10n_r5.json or in the ARB files', () {
      final need = <String>{};
      for (final n in [4, 5]) {
        final city = cities[n]!;
        need.add('stageName$n');
        need.add('stageTag$n');
        for (final b in city['buildings'] as List) {
          final id = (b as Map)['id'];
          need..add('bld_${id}_name')..add('bld_${id}_desc');
        }
        for (final b in stages[n]!['buildings'] as List) {
          final id = (b as Map)['id'] as String;
          need.add('building${id[0].toUpperCase()}${id.substring(1)}');
        }
        final play = city['play'] as Map;
        for (final k in ((play['incidents'] as Map)['kinds'] as Map).keys) {
          need.add('incident_$k');
        }
        for (final o in (play['finale'] as Map)['options'] as List) {
          final key = (o as Map)['nameKey'] as String;
          need..add(key)..add('${key}_desc');
        }
        need.add('p${n}_finale_title');
        need.add('p${n}_finale_warn');
        final s3 = city['star3'] as Map;
        need..add(s3['nameKey'] as String)..add(s3['descKey'] as String);
        const idle = {'upgrade': 'questUpgrade', 'collect': 'questCollect', 'vip': 'questVip', 'gold': 'questGold', 'combo': 'questCombo', 'total': 'questTotal'};
        for (final q in stages[n]!['quests'] as List) {
          final t = (q as Map)['type'] as String;
          need.add(idle[t] ?? 'quest_$t');
        }
        final twist = city['twist'] as Map;
        for (final g in twist['goals'] as List) {
          need.add('quest_${(g as Map)['type']}');
        }
        if (twist['kind'] == 'contracts') {
          for (final g in (twist['goods'] as Map).keys) {
            need.add('good_$g');
          }
          need.add('good_any');
          for (final c in twist['contracts'] as List) {
            need.add('contract_${(c as Map)['id']}_name');
          }
          need.addAll(['contract_title', 'contract_offer', 'contract_accept', 'contract_skip', 'contract_progress', 'contract_done', 'contract_late', 'contract_full']);
        } else {
          need.addAll(['carbon_title', 'carbon_meter', 'carbon_smog', 'carbon_clean', 'carbon_tip', 'carbon_power_share']);
        }
      }
      for (final c in mine) {
        for (final k in ['text', 'a', 'b']) {
          need.add('req_${c['id']}_$k');
        }
      }
      for (final k in need) {
        for (final l in _langs) {
          expect(hasKey(k, l), isTrue, reason: 'missing string $k ($l)');
        }
      }
    });

    test('Turkish text is never shouted (no all-caps words) and Arabic has no stray Latin words', () {
      for (final k in keys) {
        final m = l10n[k] as Map<String, dynamic>;
        expect(RegExp(r'\b[A-ZÇĞİÖŞÜ]{4,}\b').hasMatch(m['tr'] as String), isFalse, reason: '$k.tr');
        expect(RegExp(r'[A-Za-z]{3,}').hasMatch((m['ar'] as String).replaceAll(RegExp(r'\{\w+\}'), '')), isFalse, reason: '$k.ar has Latin letters');
      }
    });
  });
}

final List<Map<String, dynamic>> _mine = [for (final c in r5Json('requests_r5.json')['cards'] as List) c as Map<String, dynamic>];
List<Map<String, dynamic>> get mine => _mine;
