import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import '../sim/bot.dart';
import 'unit_support.dart';

/// R3: a published save that stands in stage 2 or 3 (lane cap 75 / 100, the old city and quests) opens in the new
/// ten-big-level design without losing a level, a coin or a building, and gets the stage's migration gems once.
void main() {
  final cfg = loadCfg(gates: true);

  /// A save as the published code wrote it: no rework marker, old levels, some money and buildings.
  Map<String, dynamic> oldSave(int stage, List<int> oldLevels) {
    final e = makeEngine(cfg, stage: stage, coins: 123456.5, flatCity: false);
    for (var i = 0; i < 3; i++) {
      place(e, 'house', 1);
    }
    place(e, 'clinic', 2);
    final j = json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>;
    j['levels'] = oldLevels;
    j['total'] = 5.0e9;
    j['claimed'] = 7;
    j['gems'] = 11;
    j.remove('rw');
    return j;
  }

  for (final stage in [1, 2]) {
    final st = cfg.stage(stage);
    test('stage ${stage + 1}: old levels scale into the ${st.cap} big ones (rounded up), gems and money are kept or paid once', () {
      final old = [for (var i = 0; i < st.lanes; i++) [st.oldLaneCap, 60, 31, 12, 7][i]];
      final j = oldSave(stage, old);
      final s = GameState.fromJson(cfg, j);
      expect(s.levels, [for (final x in old) (x * st.cap / st.oldLaneCap).ceil()]);
      expect(s.levels.first, st.cap, reason: 'a maxed lane stays maxed');
      expect(s.levels.every((x) => x >= 1 && x <= st.cap), isTrue);
      expect(s.coins, closeTo(123456.5, 1e-6));
      expect(s.totalEarned, closeTo(5.0e9, 1));
      expect(s.gems, 11 + st.migrationGems);
      expect(s.stage, stage);
      // buildings of the city stay where they were
      for (var i = 0; i < s.city.parcels.length; i++) {
        final p = (j['city'] as Map<String, dynamic>)['pc'][i] as List;
        expect(s.city.parcels[i].level, p[1], reason: 'parcel $i');
        if ((p[1] as int) > 0) expect(s.city.parcels[i].type, p[0], reason: 'parcel $i');
      }
      // saving again marks it converted: no second conversion, no second gift
      final again = GameState.fromJson(cfg, json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
      expect(again.levels, s.levels);
      expect(again.gems, s.gems);
      // and it plays on
      final e = GameEngine(cfg, again, rng: math.Random(3));
      addTearDown(e.dispose);
      e.refreshCity();
      for (var i = 0; i < 600; i++) {
        e.tick(1.0);
      }
      expect(e.s.pending.any((x) => x > 0), isTrue, reason: 'the lanes earn again');
      expect(e.s.coins, greaterThanOrEqualTo(0));
    });
  }

  test('the published fixture also loads into stage 2 when its stage is moved there (no exception, no negative number)', () {
    final raw = json.decode(File('test/fixtures/save_v3_published.json').readAsStringSync()) as Map<String, dynamic>;
    final j = Map<String, dynamic>.from(raw)
      ..['stage'] = 1
      ..['levels'] = [75, 40, 20, 5];
    j.remove('city');
    final s = GameState.fromJson(cfg, j);
    expect(s.levels, [10, 6, 3, 1]);
    expect(s.coins, closeTo((raw['coins'] as num).toDouble(), 1e-9));
    expect(s.gems, (raw['gems'] as int) + cfg.stage(1).migrationGems);
  });

  // R8 robustness: the income multiplier curve (city 3: neutral 62) and the finale goal (satisfaction 66) are derived
  // numbers, so a save made in the middle of city 2 or 3 under the old numbers keeps every level, coin, building and
  // the satisfaction it showed, and keeps earning after the load.
  for (final stage in [1, 2]) {
    test('stage ${stage + 1}: a mid-city save round-trips and plays on (levels, money, buildings, satisfaction, quests kept)', () {
      final e0 = GameEngine(cfg, GameState(cfg, stage: stage), rng: math.Random(7));
      addTearDown(e0.dispose);
      Bot(e0, const BotProfile('mid', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, ads: true, adGap: 180)).run(7, until: 25 * 60.0);
      final j = json.decode(json.encode(e0.s.toJson())) as Map<String, dynamic>;
      final s = GameState.fromJson(cfg, j);
      expect(s.levels, e0.s.levels);
      expect(s.coins, closeTo(e0.s.coins, 1e-6));
      expect(s.questsClaimed, e0.s.questsClaimed);
      expect(s.city.sat, closeTo(e0.s.city.sat, 1e-9));
      expect(s.city.standing, e0.s.city.standing);
      expect(s.city.standing, greaterThan(3), reason: 'the bot has built a city by minute 25');
      for (var i = 0; i < s.city.parcels.length; i++) {
        expect(s.city.parcels[i].type, e0.s.city.parcels[i].type, reason: 'parcel $i');
        expect(s.city.parcels[i].level, e0.s.city.parcels[i].level, reason: 'parcel $i');
      }
      final e = GameEngine(cfg, s, rng: math.Random(3));
      addTearDown(e.dispose);
      e.refreshCity();
      final before = [...s.levels];
      final earned = s.totalEarned;
      for (var i = 0; i < 600; i++) {
        e.tick(1.0);
      }
      expect(e.s.levels, before, reason: 'no level is lost by playing on');
      expect(e.s.totalEarned, greaterThan(earned), reason: 'the saved city keeps earning');
      expect(e.cityIncomeMult, greaterThan(0.3));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
