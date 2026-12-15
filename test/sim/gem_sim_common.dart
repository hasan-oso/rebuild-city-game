import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

/// Gems must not shorten a stage by more than 6 % (free) / 10 % (with ad gems). Averaged over the fixed seeds because two
/// runs that differ only by the swaps diverge chaotically.
void gemStageTests(int st) {
  test('gem economy stage ${st + 1}: swapper vs no-gems shortening (<= 6 % free, <= 10 % ads)', () {
    final cfg = EconomyConfig.loadFile();
    double mean(BotProfile p) {
      final d = [for (final s in simSeeds) runStage(cfg, p, s, st).stages.first.duration / 60];
      // ignore: avoid_print
      print('gem sim stage ${st + 1} ${p.name}: ${[for (final x in d) x.toStringAsFixed(1)]}');
      return avgOf([for (final x in d) x * 60]);
    }
    final noGems = mean(BotProfile.noGems), swap = mean(BotProfile.gemSwapper), swapAds = mean(BotProfile.gemSwapperAds);
    expect((noGems - swap) / noGems, lessThanOrEqualTo(0.06), reason: 'free gems, stage ${st + 1}');
    expect((noGems - swapAds) / noGems, lessThanOrEqualTo(0.10), reason: 'ad gems, stage ${st + 1}');
  }, timeout: const Timeout(Duration(minutes: 12)));
}
