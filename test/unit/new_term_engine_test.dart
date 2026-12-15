import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R6 item 4: the new term really restarts the campaign, keeps what it promises, and each charter condition changes the
/// system it names. The migration of the published save to rework level 4.
void main() {
  final cfg = loadCfg();
  final nt = cfg.newTermCfg!;

  /// An engine whose playable cities are all finished.
  GameEngine finished({int terms = 0}) {
    final e = makeEngine(cfg, coins: 1e6);
    e.s.newTerm.termsCompleted = terms;
    final cs = cfg.regionCfg.cities;
    for (var i = 0; i < cfg.stageCount && i < cs.length; i++) {
      e.s.region.records[cs[i].id] = e.s.region.recordOf(cs[i].id)
        ..finished = true
        ..goals = true;
    }
    return e;
  }

  test('not startable before the last playable city is finished', () {
    final e = makeEngine(cfg);
    expect(e.canStartNewTerm, isFalse);
    expect(e.startNewTerm([]), isNull);
    expect(e.s.newTerm.termsCompleted, 0);
    final f = finished();
    expect(f.canStartNewTerm, isTrue);
  });

  test('starting keeps what it promises and resets what it promises', () {
    final e = finished();
    e.s.council.bought['eco_income_1'] = 2;
    e.s.gems = 77;
    e.s.decor.add('pond');
    e.s.claimedAchievements.add('some_achievement');
    e.s.landmarkAdUses['x'] = 1;
    final lm = e.s.landmarks;
    lm.start(cfg.landmarksCfg!, 'town_clock_tower', earnedStars: 0);
    e.s.levels[0] = 9;
    e.s.questsClaimed = 12;
    e.s.finaleStars[0] = 3;
    final regionStars = e.s.region.totalStars;
    final ev = <GameEvent>[];
    e.events.listen(ev.add);
    final pre = e.newTermPreview([])!;
    final tr = e.startNewTerm([]);
    expect(tr, isNotNull);
    expect(tr!.completionStars, pre.completionStars);
    // kept
    expect(e.s.council.levelOf('eco_income_1'), 2);
    expect(e.s.gems, 77);
    expect(e.s.decor, contains('pond'));
    expect(e.s.claimedAchievements, contains('some_achievement'));
    expect(e.s.landmarks.projects['town_clock_tower']!.building, isTrue, reason: 'landmark projects survive');
    expect(e.s.newTerm.termsCompleted, 1);
    expect(e.s.newTerm.bankedStars, regionStars + pre.completionStars);
    expect(e.earnedStars, e.s.newTerm.bankedStars, reason: 'one star pool');
    // reset
    expect(e.stage, 0);
    expect(e.s.region.totalStars, 0);
    expect(e.s.region.activeCity, 'village');
    expect(e.s.questsClaimed, 0);
    expect(e.s.finaleStars.every((x) => x == 0), isTrue);
    expect(e.gameCompleted, isFalse);
    expect(e.s.city.parcels.where((p) => p.level > 0), isEmpty);
    expect(ev.whereType<NewTermStarted>().length, 1);
    // the permanent bonus now applies
    expect(e.metaIncomeMult, greaterThan(1.0 + 0.5 * nt.permanentIncomePct(1) / 100));
  });

  test('the permanent bonus saturates: +10 % after one term, below the cap after many', () {
    expect(nt.permanentIncomePct(1), closeTo(10, 1e-9));
    expect(nt.permanentIncomePct(20), lessThan(nt.incomeCapPct));
    final e = makeEngine(cfg);
    final base = e.metaIncomeMult;
    e.s.newTerm.termsCompleted = 1;
    expect(e.metaIncomeMult, closeTo(base * 1.10, 1e-9));
  });

  test('a charter that conflicts, is unknown or too long is refused and changes nothing', () {
    final e = finished();
    expect(e.startNewTerm(['more_incidents', 'stormy_season']), isNull);
    expect(e.startNewTerm(['no_such_condition']), isNull);
    expect(e.startNewTerm(['scarce_water', 'fewer_plots', 'pricey_materials', 'picky_residents']), isNull);
    expect(e.s.newTerm.termsCompleted, 0);
    expect(e.s.region.totalStars, greaterThan(0));
  });

  test('the charter is saved and the term after it pays by the charter it was played under', () {
    final e = finished();
    e.s.council.bought['svc_range_1'] = 0;
    expect(e.startNewTerm(['pricey_materials']), isNotNull);
    expect(e.s.newTerm.charter, ['pricey_materials']);
    final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
    expect(back.newTerm.charter, ['pricey_materials']);
    expect(back.newTerm.termsCompleted, 1);
    // finish the second term: its completion stars use the pricey_materials bonus
    final f = makeEngine(cfg, state: back);
    for (final c in cfg.regionCfg.cities.take(cfg.stageCount)) {
      f.s.region.records[c.id] = f.s.region.recordOf(c.id)..finished = true;
    }
    final plain = nt.completionStars(regionStars: f.s.region.totalStars, termsCompleted: 1, charter: const []);
    final paid = f.newTermPreview([])!.completionStars;
    expect(paid, greaterThanOrEqualTo(plain));
  });

  group('each charter condition changes the system it names', () {
    GameEngine under(String id, {int stage = 0}) {
      final e = makeEngine(cfg, stage: stage, coins: 1e9);
      e.s.newTerm.charter = [id];
      return e;
    }

    test('slow_economy and income: less income', () {
      final base = makeEngine(cfg);
      base.s.levels[0] = 10;
      final e = under('slow_economy');
      e.s.levels[0] = 10;
      expect(e.incomeRate(0), closeTo(base.incomeRate(0) * 0.85, base.incomeRate(0) * 1e-9));
    });

    test('pricey_materials: builds and upgrades cost 20 % more (the shown price too)', () {
      final base = makeEngine(cfg, coins: 1e9);
      final e = under('pricey_materials');
      final p = base.suggestParcel('house')!;
      final a = base.s.coins, b = e.s.coins;
      base.startBuild(p, 'house');
      e.startBuild(p, 'house');
      expect((b - e.s.coins) / (a - base.s.coins), closeTo(1.2, 1e-9));
    });

    test('tight_budget: half the start coins', () {
      final e = under('tight_budget');
      e.startStage(0);
      final base = makeEngine(cfg);
      expect(e.s.coins, closeTo(base.s.coins * 0.5, 1e-6));
    });

    test('fewer_plots: land costs more', () {
      final base = makeEngine(cfg);
      final e = under('fewer_plots');
      expect(e.metaEffect('land_cost_pct'), closeTo(15 * nt.landCostFactor, 1e-9));
      final d = base.districts.where((x) => x.cost > 0).first;
      final d2 = e.districts.firstWhere((x) => x.id == d.id);
      expect(d2.cost, closeTo(d.cost * (1 + 15 * nt.landCostFactor / 100), d.cost * 1e-9));
    });

    test('costly_upkeep: upkeep grows 40 %', () {
      final base = makeEngine(cfg, stage: 1, coins: 1e9);
      final e = under('costly_upkeep', stage: 1);
      for (final x in [base, e]) {
        x.s.questsClaimed = 99;
        x.refreshCity();
        final p = x.suggestParcel('school')!;
        expect(x.startBuild(p, 'school'), isTrue);
        x.refreshCity();
      }
      expect(e.upkeepPerSecond, greaterThan(base.upkeepPerSecond));
    });

    test('scarce_water and power_shortage: less utility capacity', () {
      GameEngine mk(String? id) {
        final e = makeEngine(cfg, stage: 1, coins: 1e12);
        if (id != null) e.s.newTerm.charter = [id];
        e.s.questsClaimed = 99;
        e.s.city.districts.addAll([for (final d in e.districts) d.id]);
        e.refreshCity();
        return e;
      }
      for (final (id, need) in [('scarce_water', CityNeed.water), ('power_shortage', CityNeed.power)]) {
        final base = mk(null), e = mk(id);
        for (final x in [base, e]) {
          final type = need == CityNeed.water ? 'water' : 'power';
          final p = x.suggestParcel(type);
          expect(p, isNotNull, reason: type);
          expect(x.startBuild(p!, type), isTrue);
          x.refreshCity();
        }
        final nb = base.needs.firstWhere((n) => n.id == need), ne = e.needs.firstWhere((n) => n.id == need);
        expect(ne.capacity, lessThan(nb.capacity), reason: id);
      }
    });

    test('more_incidents and slow_crews: faster incident clock, slower crews', () {
      final e = under('more_incidents');
      e.tick(0.1);
      expect(e.crews!.rateMult, closeTo(1.5, 1e-9));
      final f = under('slow_crews');
      f.tick(0.1);
      expect(f.crews!.speedMult, closeTo(0.75, 1e-9));
    });

    test('stormy_season and short_warning: the disaster manager reads them', () {
      final e = under('stormy_season');
      expect(e.disaster.severityMult, closeTo(1.25, 1e-9));
      final f = under('short_warning');
      expect(f.metaEffect('warning_sec_pct'), -50);
    });

    test('grumpy_city: the city starts less happy', () {
      final e = under('grumpy_city');
      e.startStage(0);
      final base = makeEngine(cfg);
      expect(e.s.city.sat, closeTo(base.s.city.sat * 0.8, 1e-9));
    });

    test('no_helpers: managers give nothing; picky_residents: thanks pay less', () {
      final e = under('no_helpers');
      expect(e.managerBoostFor('baker'), 0);
      final f = under('picky_residents');
      expect(f.metaEffect('request_patience_pct'), -30);
    });
  });

  group('save migration to rework level 4 (the published save)', () {
    final raw = json.decode(File('test/fixtures/save_v3_published.json').readAsStringSync()) as Map<String, dynamic>;

    test('opens with clean R6 blocks, loses nothing, writes rw 4 and a second load changes nothing', () {
      final s = GameState.fromJson(cfg, raw);
      expect(s.newTerm.termsCompleted, 0);
      expect(s.newTerm.bankedStars, 0);
      expect(s.newTerm.charter, isEmpty);
      expect(s.landmarks.projects, isEmpty);
      expect(s.challenges.daily, isEmpty);
      expect(s.decor, isEmpty);
      expect(s.coins, closeTo((raw['coins'] as num).toDouble(), 1e-9));
      final saved = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
      expect(saved['rw'], kSaveRework);
      expect(saved['nt'], isNotNull);
      final again = GameState.fromJson(cfg, saved);
      expect(json.encode(again.toJson()), json.encode(s.toJson()));
      expect(again.gems, s.gems);
    });

    test('a level-3 save with claimed region milestones gets their decor once', () {
      final m = json.decode(json.encode(raw)) as Map<String, dynamic>;
      m['rw'] = 3;
      m['rg'] = {
        'rec': {
          'village': {'f': true, 'g': true, 'm': true},
          'town': {'f': true, 'g': true, 'm': true},
        },
        'cm': ['m3'],
        'ac': 'city',
      };
      final s = GameState.fromJson(cfg, m);
      if (s.region.claimedMilestones.contains('m3')) {
        expect(s.decor, contains('tree_pack'));
      }
      final saved = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
      expect(saved['rw'], kSaveRework);
      expect(GameState.fromJson(cfg, saved).decor, s.decor);
    });

    test('a published player who finished every playable city can start the first term at once', () {
      final m = json.decode(json.encode(raw)) as Map<String, dynamic>;
      m['stage'] = cfg.stageCount - 1;
      m['done'] = true;
      m['life'] = {...(m['life'] as Map<String, dynamic>), 'sc': cfg.stageCount};
      final s = GameState.fromJson(cfg, m);
      final e = makeEngine(cfg, state: s);
      expect(e.canStartNewTerm, isTrue);
      expect(e.startNewTerm([]), isNotNull);
      expect(e.s.newTerm.termsCompleted, 1);
    });
  });
}
