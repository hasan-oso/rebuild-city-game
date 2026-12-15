import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/economy.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// A save written by the PUBLISHED code (tag rework-base, test/fixtures/save_v3_published.json) must open in every later
/// phase and lose nothing. Every phase that removes a system adds its compensation check here.
void main() {
  final cfg = loadCfg();
  final raw = json.decode(File('test/fixtures/save_v3_published.json').readAsStringSync()) as Map<String, dynamic>;

  test('the published save loads with every number intact', () {
    final s = GameState.fromJson(cfg, raw);
    expect(s.coins, closeTo((raw['coins'] as num).toDouble(), 1e-9));
    // Stage 1 lanes went from 50 old levels to 10 big ones: every level is kept, rounded up (5 old = 1 new).
    final st = cfg.stage(raw['stage'] as int);
    expect(s.levels, [for (final x in (raw['levels'] as List).cast<int>()) (x * st.cap / st.oldLaneCap).ceil()]);
    expect(s.gems, (raw['gems'] as int) + st.migrationGems, reason: 'compensation for the changed lanes');
    // Saved again and reloaded, it is not converted a second time and the gift is not paid twice.
    final again = GameState.fromJson(cfg, json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
    expect(again.levels, s.levels);
    expect(again.gems, s.gems);
    expect(s.stage, raw['stage']);
    final parcels = (raw['city'] as Map<String, dynamic>)['pc'] as List;
    var built = 0;
    for (var i = 0; i < parcels.length; i++) {
      final p = parcels[i] as List;
      if ((p[1] as int) > 0) {
        built++;
        expect(s.city.parcels[i].level, p[1], reason: 'parcel $i keeps its level');
        expect(s.city.parcels[i].type, p[0], reason: 'parcel $i keeps its building');
      }
    }
    expect(built, greaterThan(0));
  });

  test('the old save plays on: buildings that stand on a lot of another (old) zone keep working, no exception for 10 minutes', () {
    final s = GameState.fromJson(cfg, raw);
    final e = GameEngine(cfg, s, rng: math.Random(5));
    addTearDown(e.dispose);
    e.refreshCity();
    final before = e.s.coins;
    for (var i = 0; i < 600; i++) {
      e.tick(1.0);
    }
    expect(e.s.coins, greaterThan(before), reason: 'income keeps flowing');
    expect(e.s.city.parcels.where((p) => p.level > 0).length, greaterThan(0));
  });

  test('a save written now loads back to the same state (round trip)', () {
    final s = GameState.fromJson(cfg, raw);
    final again = GameState.fromJson(cfg, json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
    expect(json.encode(again.toJson()), json.encode(s.toJson()));
  });

  test('investor requests, helicopter and citizen voice are gone: each used one pays 10 minutes of income once', () {
    // The published fixture used neither (no claimed investor request, helicopter ready): nothing is paid.
    final none = GameState.fromJson(cfg, raw);
    expect(none.coins, closeTo((raw['coins'] as num).toDouble(), 1e-9));
    // A save that used both: one claimed investor request, the helicopter was claimed recently (accumulator below its cooldown).
    final used = Map<String, dynamic>.from(raw)
      ..['cir'] = ['inv_x']
      ..['hps'] = 12.0;
    final life = Map<String, dynamic>.from((raw['life'] as Map).cast<String, dynamic>())..['c'] = 40;
    used['life'] = life;
    final s = GameState.fromJson(cfg, used);
    final base = GameState.fromJson(cfg, raw);
    final perMinute = Economy(cfg).nominalRate(base) * 60;
    expect(s.coins - base.coins, closeTo(perMinute * cfg.removedSystemCompMinutes * 2, perMinute * 0.01), reason: 'two systems, 10 min each');
    // Saved again, the compensation is not paid a second time (the save is now at rework level 2).
    final saved = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
    expect(saved['rw'], kSaveRework);
    expect(saved.containsKey('cir'), isFalse);
    expect(saved.containsKey('hps'), isFalse);
    expect(GameState.fromJson(cfg, saved).coins, closeTo(s.coins, 1e-6));
  });

  // ---- R4: general upgrades, managers and finished stages become council levels, gems and region stars ----

  /// The published save as a later player might have it: two stages behind them, upgrades bought, managers levelled.
  Map<String, dynamic> richPublished({int rw = 0}) {
    final m = json.decode(json.encode(raw)) as Map<String, dynamic>;
    m['stage'] = 2;
    m['levels'] = [20, 20, 20, 20, 20, 20];
    if (rw > 0) m['rw'] = rw;
    m['gu'] = {'water_pipes': 5, 'rain_drains': 2, 'unknown_old': 3};
    m['mgrLv'] = {'baker': 4, 'merchant': 1};
    m['mgrCd'] = {'baker': 5, 'chef': 2};
    m['fst'] = [3, 1, 0, 0, 0];
    m['life'] = {...(m['life'] as Map<String, dynamic>), 'sc': 2};
    m['gems'] = 17;
    return m;
  }

  /// The same save without the three removed systems: what the migration must leave exactly as it was.
  Map<String, dynamic> withoutOldSystems(Map<String, dynamic> m) =>
      (json.decode(json.encode(m)) as Map<String, dynamic>)..['gu'] = {}..['mgrLv'] = {}..['mgrCd'] = {};

  test('R4: the published save opens with an empty council, no stars and nothing lost', () {
    final s = GameState.fromJson(cfg, raw);
    expect(s.council.bought, isEmpty);
    expect(s.council.granted, isEmpty);
    expect(s.council.spentStars, 0);
    expect(s.region.totalStars, 0);
    expect(s.region.activeCity, 'village');
    expect(s.gems, (raw['gems'] as int) + cfg.stage(raw['stage'] as int).migrationGems);
  });

  test('R4: old general upgrades become council levels, overflow and manager progress pay gems, nothing else changes', () {
    final m = richPublished();
    final s = GameState.fromJson(cfg, m);
    final base = GameState.fromJson(cfg, withoutOldSystems(m));
    // water_pipes (5) -> svc_range_1 holds 3, the other 2 pay 8 gems each; rain_drains (2) -> cr_damage_1 fully; the unknown id is ignored
    expect(s.council.granted, {'svc_range_1': 3, 'cr_damage_1': 2});
    expect(s.council.bought, isEmpty);
    expect(s.council.spentStars, 0, reason: 'the migration never spends stars');
    // baker level 4 -> 3 levels x 6 gems; cards 5 + 2 -> 7 x 2 gems; overflow 2 x 8
    final expectedGems = 2 * cfg.councilCfg.overflowGemsPerLevel + 3 * cfg.councilCfg.gemsPerManagerLevel + 7 * cfg.councilCfg.gemsPerManagerCard;
    expect(expectedGems, 16 + 18 + 14);
    expect(s.gems - base.gems, expectedGems);
    expect(s.gems, greaterThanOrEqualTo(m['gems'] as int), reason: 'gems never go down');
    // no coin, building, quest or story loss
    expect(s.coins, base.coins);
    expect(s.levels, base.levels);
    expect(s.pending, base.pending);
    expect(s.stage, base.stage);
    expect(s.questsClaimed, base.questsClaimed);
    expect(s.life.toJson(), base.life.toJson());
    expect(json.encode(s.city.toJson()), json.encode(base.city.toJson()));
    // and the levels really work in the engine
    final e = GameEngine(cfg, s, rng: math.Random(1));
    addTearDown(e.dispose);
    expect(e.metaEffect('service_range_pct'), 12);
    expect(e.metaEffect('disaster_damage_reduction_pct'), 8);
  });

  test('R4: two finished stages become two finished cities with their goals; a 3-star finale gives the mastery star', () {
    final s = GameState.fromJson(cfg, richPublished());
    expect(s.region.starsOf('village'), 3);
    expect(s.region.starsOf('town'), 2);
    expect(s.region.starsOf('city'), 0);
    expect(s.region.totalStars, 5);
    expect(s.region.activeCity, 'city');
    // the stars are the council's pool and nothing is spent
    expect(s.council.availableStars(s.region.totalStars), 5);
  });

  test('R4: the migration runs once: a saved and reloaded game gains no second compensation', () {
    final first = GameState.fromJson(cfg, richPublished());
    final saved = json.decode(json.encode(first.toJson())) as Map<String, dynamic>;
    expect(saved['rw'], kSaveRework);
    expect(kSaveRework, 5); // R8 raised the rework level (retention blocks); R6 had raised it to 4
    for (final k in ['gu', 'mgrLv', 'mgrCd', 'act', 'gct']) {
      expect(saved.containsKey(k), isFalse, reason: 'the old key $k is gone');
    }
    final second = GameState.fromJson(cfg, saved);
    expect(second.gems, first.gems);
    expect(second.council.toJson(), first.council.toJson());
    expect(second.region.toJson(), first.region.toJson());
    expect(second.coins, first.coins);
    expect(json.encode(second.toJson()), json.encode(first.toJson()));
    // an old leftover key in a save that is already at level 3 is NOT paid again
    final tampered = Map<String, dynamic>.from(saved)..['gu'] = {'water_pipes': 5}..['mgrCd'] = {'baker': 9};
    final third = GameState.fromJson(cfg, tampered);
    expect(third.gems, first.gems);
    expect(third.council.toJson(), first.council.toJson());
  });

  test('R4: a save at rework level 2 migrates the same way as one from before the reworks', () {
    final a = GameState.fromJson(cfg, richPublished(rw: 2));
    expect(a.council.granted, {'svc_range_1': 3, 'cr_damage_1': 2});
    final base = GameState.fromJson(cfg, withoutOldSystems(richPublished(rw: 2)));
    expect(a.gems - base.gems, 48);
    expect(a.coins, base.coins, reason: 'no coin is taken or added by the R4 step');
    expect(a.region.totalStars, 5);
  });

  test('R4: the gem compensation is capped', () {
    final m = richPublished(rw: 2);
    m['mgrCd'] = {'baker': 100000};
    final s = GameState.fromJson(cfg, m);
    final base = GameState.fromJson(cfg, withoutOldSystems(m));
    expect(s.gems - base.gems, cfg.councilCfg.maxCompensationGems);
  });

  test('R4: a player who finished every stage keeps playing the last city and has city 4 waiting', () {
    final m = richPublished(rw: 2);
    m['stage'] = 2;
    m['done'] = true;
    m['fst'] = [3, 3, 3, 0, 0];
    m['life'] = {...(m['life'] as Map<String, dynamic>), 'sc': 3};
    final s = GameState.fromJson(cfg, m);
    expect(s.gameCompleted, isTrue);
    expect(s.region.isFinished('city'), isTrue);
    expect(s.region.starsOf('city'), 2, reason: 'finished + goals; the third city mastery is not a finale rating');
    expect(s.region.totalStars, 3 + 3 + 2);
    expect(s.region.isUnlocked(cfg.regionCfg, 'harbor'), isTrue);
    expect(s.region.activeCity, 'harbor');
  });
}
