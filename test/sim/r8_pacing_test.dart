// R8 pacing of city 1 (docs/r8-pacing.md): no long wait between two purchases anywhere in the city, and the player's choices matter.
// Purchases only: the citizen cards that come every 90-150 s are NOT purchases and do not reset the clock (the engine's own `maxGap` does).
// Old config (published): longest gap after minute 5 = ideal 25-27 min, ad watcher 19-31 min, casual 50-88 min; request stakes 1 (spread 7-8 %).
// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

BotProfile _p(String n, {required double period, required double watch, bool ads = false, double mult = 1.4, double first = 0, bool worst = false}) => BotProfile(
  n,
  period: period,
  watch: watch,
  expectedMult: mult,
  firstSession: first,
  stageCapHours: 8,
  onlyStage: true,
  ads: ads,
  adGap: ads ? 180 : 60,
  worstAnswers: worst,
);

/// Longest wait between two purchases that starts after minute 5 (minutes), cards excluded; the end of the stage counts as a purchase.
double _maxGap(StageResult r) {
  var last = 0.0, worst = 0.0;
  for (final a in [...r.actions.where((a) => a.$2 != 'card'), (r.duration, 'end', '', 0.0)]) {
    if (last >= 300) worst = worst < a.$1 - last ? a.$1 - last : worst;
    last = a.$1;
  }
  return worst / 60;
}

void main() {
  final cfg = EconomyConfig.loadFile();

  test('no wait longer than 4.5 min between two purchases after minute 5 (ideal and ad watcher), 16 min (casual)', () {
    final profiles = {
      'ideal': (_p('ideal', period: 4, watch: 4), 4.5),
      'ad watcher': (_p('ads', period: 4, watch: 4, ads: true), 4.5),
      'casual': (_p('casual', period: 60, watch: 8, mult: 1.25, first: 20), 16.0),
    };
    for (final e in profiles.entries) {
      for (final seed in simSeeds) {
        final r = runStage(cfg, e.value.$1, seed, 0).stages.first;
        final g = _maxGap(r);
        print('${e.key} seed $seed: finished ${r.finished} ${(r.duration / 60).toStringAsFixed(1)} min, longest purchase gap ${g.toStringAsFixed(1)} min');
        expect(r.finished, isTrue, reason: '${e.key} seed $seed');
        expect(g, lessThanOrEqualTo(e.value.$2), reason: '${e.key} seed $seed');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('stakes: answering the citizen requests the other way round moves the ad watcher finish time by 10-15 %', () {
    double mean(bool worst) {
      var t = 0.0;
      for (final seed in simSeeds) {
        final r = runStage(cfg, _p('ads', period: 4, watch: 4, ads: true, worst: worst), seed, 0).stages.first;
        expect(r.finished, isTrue, reason: 'worst=$worst seed $seed');
        t += r.duration;
      }
      return t / simSeeds.length / 60;
    }

    final a = mean(false), b = mean(true);
    final spread = (a - b).abs() / (a > b ? a : b);
    print('requests by value $a min, against the value $b min, spread ${(spread * 100).toStringAsFixed(1)} %');
    expect(spread, inInclusiveRange(0.10, 0.15));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
