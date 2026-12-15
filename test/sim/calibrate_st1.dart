// ignore_for_file: avoid_print, prefer_interpolation_to_compose_strings, unused_import
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';
import 'bot.dart';

void main() {
  test('calibrate', () {
    final cfg = EconomyConfig.loadFile('assets/config/economy.json');
    for (final profile in [BotProfile.speedrunAttackCombo, BotProfile.idealAds, BotProfile.ideal]) {
      final engine = GameEngine(cfg, GameState(cfg, stage: 0), rng: math.Random(1));
      final r = Bot(engine, profile).run(1);
      final st = r.stages[0];
      final d = (st.duration / 60.0).toStringAsFixed(1);
      print(profile.name + ': ' + d + ' min (finished=' + st.finished.toString() + ')');
    }
  });
}
