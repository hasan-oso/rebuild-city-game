// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

/// R6 item 6: how many voluntary rewarded ads an ad-watching player sees in a 20-minute session (target 4 to 7: often
/// enough to matter, never a wall), and the player who never watches one still finishes in the plan's ratio.
void main() {
  test('ad-watching bot: 4 to 7 voluntary rewarded views in the first 20 minutes of every city', () {
    final cfg = EconomyConfig.loadFile();
    for (final st in [0, 1, 2]) {
      final counts = <int>[];
      for (final seed in simSeeds) {
        final r = runStage(cfg, BotProfile.idealAds, seed, st).stages.first;
        counts.add(r.adTimes.where((t) => t <= 1200).length);
      }
      final mean = counts.fold(0, (a, b) => a + b) / counts.length;
      print('city ${st + 1}: voluntary rewarded views in 20 min per seed $counts, mean ${mean.toStringAsFixed(1)}');
      for (final c in counts) {
        expect(c, inInclusiveRange(4, 7), reason: 'city ${st + 1}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 12)));

  test('no-ads player: city 1 takes at most the plan ratio of the ad watcher (the economy sims check every city)', () {
    final cfg = EconomyConfig.loadFile();
    double dur(BotProfile p) => avgOf([for (final s in simSeeds) runStage(cfg, p, s, 0).stages.first.duration]);
    final no = dur(BotProfile.ideal), yes = dur(BotProfile.idealAds);
    print('city 1: no ads ${minutes(no)}, ads ${minutes(yes)}, ratio ${(no / yes).toStringAsFixed(2)} (limit ${ratioMax[0]})');
    expect(no / yes, lessThanOrEqualTo(ratioMax[0]));
    expect(no / 60, lessThanOrEqualTo(adsMax[0] * ratioMax[0]), reason: 'the player without ads still finishes city 1 in time');
  }, timeout: const Timeout(Duration(minutes: 12)));
}
