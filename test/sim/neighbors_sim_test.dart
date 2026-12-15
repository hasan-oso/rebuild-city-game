import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';

/// Two otherwise identical bots play city 1; one places buildings with the neighbourhood preview, the other by the old
/// rule (first free lot of the building's zone). The neighbourhood is the heart of the stage: the ignoring bot needs at
/// least 30 % more stage time (rework_bots_test.dart has the same criterion on its own seeds; this one uses six).
void main() {
  test('city 1: the bot that ignores the neighbourhood needs >= 1.3x the stage time of the neighbour-reading bot', () {
    final cfg = EconomyConfig.loadFile();
    BotProfile prof(bool ign) =>
        BotProfile('p', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, stageCapHours: 4, ignoreNeighbors: ign);
    double minutes(bool ign, int seed) {
      final e = GameEngine(cfg, GameState(cfg), rng: math.Random(seed));
      final r = Bot(e, prof(ign)).run(seed);
      e.dispose();
      // never finishing counts as the cap
      return r.stages.first.marks.containsKey('ready') ? r.stages.first.duration / 60 : 240.0;
    }

    final a = [for (var s = 1; s <= 6; s++) minutes(false, s)];
    final b = [for (var s = 1; s <= 6; s++) minutes(true, s)];
    final ma = a.reduce((x, y) => x + y) / a.length, mb = b.reduce((x, y) => x + y) / b.length;
    // ignore: avoid_print
    print('stage time: reader ${ma.toStringAsFixed(1)} min, ignorer ${mb.toStringAsFixed(1)} min, ratio ${(mb / ma).toStringAsFixed(2)}');
    expect(mb, greaterThanOrEqualTo(ma * 1.3));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
