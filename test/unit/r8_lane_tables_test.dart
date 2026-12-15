// R8: the late steps of city 1's lanes are split into smaller ones (tables in stage1.json). A save written on the published
// config (levels in published steps) must open with the same income and the same coins spent.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

double _oldIncome(double base, int level, List<MapEntry<int, double>> ms) {
  var m = 1.0;
  for (final e in ms) {
    if (level >= e.key) m *= e.value;
  }
  return level <= 0 ? 0 : base * level * m;
}

void main() {
  final cfg = loadCfg(gates: true, tables: true);
  final st = cfg.stage(0);
  Map<String, dynamic> load(String f) => json.decode(File('test/fixtures/$f').readAsStringSync()) as Map<String, dynamic>;

  test('stage 1 has lane tables, stages 2 and 3 have none', () {
    expect(st.hasLaneTables, isTrue);
    expect(cfg.stage(1).hasLaneTables, isFalse);
    expect(cfg.stage(2).hasLaneTables, isFalse);
    for (var lane = 0; lane < st.lanes; lane++) {
      final m = st.levelMaps[lane];
      expect(m.length, 11, reason: 'one entry per published level 0..10');
      expect(m.first, 0);
      for (var i = 1; i < m.length; i++) {
        expect(m[i], greaterThan(m[i - 1]));
      }
      expect(st.buildings[lane].costs!.length, m.last);
      expect(st.buildings[lane].incomes!.length, m.last + 1);
    }
    expect(st.levelMaps[0], [for (var i = 0; i <= 10; i++) i], reason: 'the first lane keeps the published steps');
    expect(st.levelMaps[2].last, greaterThan(30), reason: 'the last lane has many more steps');
  });

  test('at every published level the table gives the published income and the published cumulative price', () {
    final eco = GameEngine(cfg, GameState(cfg)).eco;
    for (var lane = 0; lane < st.lanes; lane++) {
      final b = st.buildings[lane];
      var spent = 0.0;
      final m = st.levelMaps[lane];
      for (var old = 0; old <= 10; old++) {
        final nl = m[old];
        expect(eco.incomePerIcon(st, lane, nl), closeTo(_oldIncome(b.baseIncome, old, st.milestones.map((e) => MapEntry(e.key, e.value)).toList()), 1e-3 * (1 + _oldIncome(b.baseIncome, old, st.milestones.map((e) => MapEntry(e.key, e.value)).toList()))), reason: 'income lane $lane level $old');
        final cum = old == 0 ? 0.0 : b.baseCost * (math.pow(b.costGrowth, old) - 1) / (b.costGrowth - 1);
        spent = eco.bulkCost(st, lane, 0, nl);
        // the split steps may be priced a few percent above the published step (one scalar, tools/r8_split.js --scale)
        expect(spent, inInclusiveRange(cum * (1 - 1e-6), cum * 1.12 + 1e-6), reason: 'price lane $lane level $old');
        if (lane == 0) expect(spent, closeTo(cum, 1e-4 * (1 + cum)));
      }
    }
  });

  test('the level gates keep their published meaning on every lane', () {
    for (var lane = 0; lane < st.lanes; lane++) {
      final m = st.levelMaps[lane];
      for (final g in st.levelGates.entries) {
        expect(st.levelLimit(g.value - 1, lane), lessThanOrEqualTo(m[g.key - 1]), reason: 'lane $lane needs ${g.value} buildings for published level ${g.key}');
        expect(st.levelLimit(0, lane), m[(st.levelGates.keys.reduce(math.min)) - 1]);
      }
      expect(st.levelLimit(99, lane), m.last);
      // a free upgrade is one published level, however finely the lane is split
      expect(st.stepUp(lane, m[4], m.last), m[5]);
      if (m[5] - m[4] > 1) expect(st.stepUp(lane, m[4] + 1, m.last), m[5]);
    }
  });

  for (final f in ['save_city1_mid_old_6min.json', 'save_city1_mid_old_40min.json', 'save_city1_mid_old_90min.json']) {
    test('a mid-city save of the published config ($f) opens with the same income, coins, quests and city', () {
      final raw = load(f);
      expect(raw['r8l'], isNull, reason: 'the fixture was written before the tables');
      final s = GameState.fromJson(cfg, raw);
      expect(s.coins, closeTo((raw['coins'] as num).toDouble(), 1e-6));
      expect(s.totalEarned, closeTo((raw['total'] as num).toDouble(), 1e-6));
      expect(s.questsClaimed, raw['qc']);
      final oldLevels = (raw['levels'] as List).cast<int>();
      for (var lane = 0; lane < oldLevels.length; lane++) {
        expect(s.levels[lane], st.levelMaps[lane][oldLevels[lane]], reason: 'lane $lane');
      }
      final eco = GameEngine(cfg, s).eco;
      var oldNominal = 0.0;
      for (var lane = 0; lane < oldLevels.length; lane++) {
        oldNominal += _oldIncome(st.buildings[lane].baseIncome, oldLevels[lane], st.milestones.map((e) => MapEntry(e.key, e.value)).toList()) / cfg.avgVisitInterval;
      }
      expect(eco.nominalRate(s), closeTo(oldNominal, 1e-6 * (1 + oldNominal)), reason: 'no income lost or gained');
      final parcels = (raw['city'] as Map<String, dynamic>)['pc'] as List;
      for (var i = 0; i < parcels.length; i++) {
        expect(s.city.parcels[i].level, (parcels[i] as List)[1], reason: 'parcel $i');
      }
      // saved again: marked, not converted a second time
      final again = GameState.fromJson(cfg, json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
      expect(s.toJson()['r8l'], 1);
      expect(again.levels, s.levels);
      // it runs on
      final e = GameEngine(cfg, s, rng: math.Random(1));
      for (var i = 0; i < 600; i++) {
        e.tick(0.5);
      }
      expect(e.s.coins, greaterThan(0));
      e.dispose();
    });
  }
  test('three save shapes: a published (50-level) save, a rework-4 save and a rework-5 save with retention blocks each remap the lanes exactly once', () {
    final m = st.levelMaps;
    // 1) the published save (rw missing, lanes of 50 levels): 50 old levels = published level 10, then the table
    final pub = json.decode(File('test/fixtures/save_v3_published.json').readAsStringSync()) as Map<String, dynamic>;
    final sPub = GameState.fromJson(cfg, pub);
    final oldPub = (pub['levels'] as List).cast<int>();
    for (var lane = 0; lane < oldPub.length; lane++) {
      expect(sPub.levels[lane], m[lane][(oldPub[lane] * 10 / 50).ceil()], reason: 'published lane $lane');
    }
    // 2) a rework-4 save of the published lane scale
    final r4 = load('save_city1_mid_old_40min.json');
    expect(r4['rw'], 4);
    final s4 = GameState.fromJson(cfg, r4);
    final old4 = (r4['levels'] as List).cast<int>();
    for (var lane = 0; lane < old4.length; lane++) {
      expect(s4.levels[lane], m[lane][old4[lane]]);
    }
    // 3) a rework-5 save written by the code before the lane tables: retention blocks present, no r8l marker
    final base = GameState.fromJson(cfg, r4);
    base.ret.adjacencyBonuses = 7;
    base.ret.weeklyWins = 2;
    base.ret.disastersSurvived = 3;
    base.ret.satHeldSec = 123;
    final r5 = json.decode(json.encode(base.toJson())) as Map<String, dynamic>;
    expect(r5['rw'], 5);
    expect(r5['r8l'], 1);
    expect(r5['rc'], isNotNull);
    r5.remove('r8l');
    r5['levels'] = old4;
    final s5 = GameState.fromJson(cfg, r5);
    for (var lane = 0; lane < old4.length; lane++) {
      expect(s5.levels[lane], m[lane][old4[lane]], reason: 'rework-5 lane $lane');
    }
    expect(s5.ret.adjacencyBonuses, 7);
    expect(s5.ret.weeklyWins, 2);
    expect(s5.ret.disastersSurvived, 3);
    expect(s5.ret.satHeldSec, closeTo(123, 1e-9));
    expect(json.encode(s5.ret.calendar.toJson()), json.encode(base.ret.calendar.toJson()));
    expect(json.encode(s5.ret.mayor.toJson()), json.encode(base.ret.mayor.toJson()));
    expect(json.encode(s5.ret.visitors.toJson()), json.encode(base.ret.visitors.toJson()));
    // saved again (marker set) and loaded again: not remapped a second time, retention intact
    final again = GameState.fromJson(cfg, json.decode(json.encode(s5.toJson())) as Map<String, dynamic>);
    expect(again.levels, s5.levels);
    expect(again.ret.adjacencyBonuses, 7);
    expect(again.ret.weeklyWins, 2);
  });
}
