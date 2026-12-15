// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

/// Attack bots (ad flooder, reward / gem exploiters, their combination) must not finish a stage faster than the floor,
/// and the climactic disaster of the stage must be survived by every bot. One stage per file (parallel), from its start.
const _attackFloorMin = [45.0, 60.0, 75.0];
/// Ad-watcher lower bounds of the old speedrun test (stage 2 was 80, the economy test uses 75); stage 1 = plan 3.6.
const _speedMin = [90.0, 80.0, 95.0];

void speedrunStageTests(int st) {
  test('speedrun stage ${st + 1}: attack bots stay above the floor, the disaster is survived', () {
    final cfg = EconomyConfig.loadFile();
    final profiles = <String, BotProfile>{
      'adFlooder': BotProfile.adFlooder,
      'rewardExploiter': BotProfile.rewardExploiter,
      'gemExchangeExploiter': BotProfile.gemExchangeExploiter,
      'speedrunAttackCombo': BotProfile.speedrunAttackCombo,
    };
    for (final e in profiles.entries) {
      final runs = [for (final s in simSeeds) runStage(cfg, e.value, s, st).stages.first];
      final m = avgOf([for (final r in runs) r.duration]) / 60;
      print('speedrun stage ${st + 1} ${e.key}: ${m.toStringAsFixed(1)} min (floor ${_attackFloorMin[st]})');
      expect(m, greaterThanOrEqualTo(_attackFloorMin[st]), reason: '${e.key} finished stage ${st + 1} in $m min');
      for (final r in runs) {
        expect(r.finished, isTrue, reason: '${e.key} stage ${st + 1} did not finish');
      }
    }
    final ads = [for (final s in simSeeds) runStage(cfg, BotProfile.idealAds, s, st).stages.first];
    final no = [for (final s in simSeeds) runStage(cfg, BotProfile.ideal, s, st).stages.first];
    final a = avgOf([for (final r in ads) r.duration]) / 60, n = avgOf([for (final r in no) r.duration]) / 60;
    print('speedrun stage ${st + 1}: ideal ads ${a.toStringAsFixed(1)} min, no ads ${n.toStringAsFixed(1)} min, ratio ${(n / a).toStringAsFixed(2)}');
    expect(a, inInclusiveRange(_speedMin[st], adsMax[st]), reason: 'idealAds stage ${st + 1}');
    expect(n / a, inInclusiveRange(ratioMin[st], ratioMax[st]), reason: 'no ads / ads');
    for (final r in [...ads, ...no]) {
      expect(r.finished, isTrue);
    }
  }, timeout: const Timeout(Duration(minutes: 12)));
}
