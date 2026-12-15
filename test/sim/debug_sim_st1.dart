// ignore_for_file: avoid_print, prefer_interpolation_to_compose_strings, unused_import

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';
import 'dart:math' as math;
import 'bot.dart';

void main() {
  final cfg = EconomyConfig.loadFile('assets/config/economy.json');
  final engine = GameEngine(cfg, GameState(cfg, stage: 0), rng: math.Random(1));
  final bot = Bot(engine, BotProfile.ideal);
  final r = bot.run(1);
  final st = r.stages[0];
  print('Duration: ' + (st.duration/60).toStringAsFixed(1) + ' min');
  print('Quests claimed: ' + st.questLog.length.toString());
  for (final q in st.questLog) {
    print('  ' + q);
  }
}
