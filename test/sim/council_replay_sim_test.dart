// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';
import 'sim_support.dart';

/// R4 item 6: a player who replays the campaign after buying council upgrades with every star of cities 1-3 (3 stars
/// each = 9) is faster than the one who never opened the council, but never by more than the caps of the configs
/// allow: (1 + income cap) x (1 + region income cap). The stage windows themselves are checked by the speedrun and
/// economy sims, which play WITHOUT any council (a first run).
///
/// The spending is the strongest plain-income plan: Market Days x3 (6 stars) + Bulk Bricks x2 (3 stars).
const _plan = ['eco_income_1', 'eco_income_1', 'eco_income_1', 'bld_discount_1', 'bld_discount_1'];

double _stageSeconds(EconomyConfig cfg, int stage, int seed, {required bool council}) {
  final s = GameState(cfg, stage: stage);
  if (council) {
    for (final c in cfg.regionCfg.cities.take(3)) {
      s.region.records[c.id] = s.region.recordOf(c.id)
        ..finished = true
        ..goals = true
        ..mastery = true;
    }
  }
  final engine = GameEngine(cfg, s, rng: math.Random(seed));
  if (council) {
    for (final id in _plan) {
      expect(engine.buyCouncil(id), isNotNull);
    }
    expect(engine.availableStars, 0, reason: 'all 9 stars are spent');
  }
  final r = Bot(engine, BotProfile.idealAds.stageOnly()).run(seed);
  engine.dispose();
  expect(r.stages.first.finished, isTrue, reason: 'stage ${stage + 1} seed $seed council=$council');
  return r.stages.first.duration;
}

void main() {
  test('a replay with the 9 stars of cities 1-3 spent is faster, within the config caps', () {
    final cfg = EconomyConfig.loadFile();
    final cap = (1 + cfg.councilCfg.effectCaps['income_pct']! / 100) * (1 + cfg.regionCfg.incomeCapPct / 100);
    for (var stage = 0; stage < 3; stage++) {
      final base = avgOf([for (final seed in simSeeds) _stageSeconds(cfg, stage, seed, council: false)]);
      final plus = avgOf([for (final seed in simSeeds) _stageSeconds(cfg, stage, seed, council: true)]);
      final ratio = base / plus;
      print('council replay stage ${stage + 1}: first run ${minutes(base)}, replay with council ${minutes(plus)}, '
          'speed-up x${ratio.toStringAsFixed(3)} (cap x${cap.toStringAsFixed(2)})');
      expect(ratio, greaterThan(1.0), reason: 'the council must make the replay faster (stage ${stage + 1})');
      expect(ratio, lessThanOrEqualTo(cap), reason: 'but not beyond the caps of the configs (stage ${stage + 1})');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
