// R8: a casual player (8 minutes of play every hour) must finish city 1 on every seed, and not much later than the ideal player.
// Old config (income multiplier neutral at satisfaction 75): casual 381 / 230 / not finished in 480 min, seed 3 never finishes -> fails.
// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

BotProfile _p(String n, {required double period, required double watch, double mult = 1.4, double first = 0}) =>
    BotProfile(n, period: period, watch: watch, expectedMult: mult, firstSession: first, stageCapHours: 8, onlyStage: true, ads: false, adGap: 60);

void main() {
  test('casual player finishes city 1 on all seeds, in at most 3.0x the ideal no-ads time', () {
    final cfg = EconomyConfig.loadFile();
    final ideal = _p('ideal', period: 4, watch: 4), casual = _p('casual', period: 60, watch: 8, mult: 1.25, first: 20);
    var ti = 0.0, tc = 0.0;
    for (final seed in simSeeds) {
      final a = runStage(cfg, ideal, seed, 0).stages.first, c = runStage(cfg, casual, seed, 0).stages.first;
      print('seed $seed: ideal ${(a.duration / 60).toStringAsFixed(1)} min, casual ${(c.duration / 60).toStringAsFixed(1)} min finished ${c.finished}');
      expect(a.finished, isTrue, reason: 'ideal seed $seed');
      expect(c.finished, isTrue, reason: 'casual seed $seed: ${c.stall}');
      ti += a.duration;
      tc += c.duration;
    }
    print('casual / ideal = ${(tc / ti).toStringAsFixed(2)}');
    expect(tc / ti, lessThanOrEqualTo(3.0));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
