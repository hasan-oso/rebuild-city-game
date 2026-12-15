import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';

void main() {
  test('a full bot game tells the whole story once and earns the progress achievements', () {
    final cfg = EconomyConfig.loadFile();
    final engine = GameEngine(cfg, GameState(cfg), rng: math.Random(1));
    final result = Bot(engine, BotProfile.idealAds).run(1);
    expect(result.completed, isTrue);
    final told = <String>[];
    for (var b = engine.nextStory(); b != null; b = engine.nextStory()) {
      told.add(b.id);
      engine.markStorySeen(b.id);
    }
    expect(told, [for (final b in cfg.story) b.id], reason: 'every beat, once, in story order');
    expect(engine.chronicle.length, engine.storyTotal);
    final done = {for (final a in engine.achievements) if (a.done) a.id};
    expect(done, containsAll(['collect50', 'combo4', 'stage1', 'stage2', 'stage3', 'build12', 'upgrade100']));
    expect(done, containsAll(['houses5', 'solve5', 'city10', 'land1', 'happy80']), reason: 'the mayor achievements of a played game');
    expect(engine.s.life.stagesCompleted, 3);
    expect(engine.s.life.buildingsBuilt, 12);
    expect(engine.s.life.upgrades, greaterThan(engine.s.stats.upgrades), reason: 'life spans all stages, stats only the last');
    var coins = 0.0;
    for (final a in engine.achievements.where((a) => a.done)) {
      coins += engine.claimAchievement(a.id);
    }
    expect(coins, greaterThan(0));
    expect(engine.achievementsClaimable, 0);
    engine.dispose();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
