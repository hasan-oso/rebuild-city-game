import 'dart:math' as math;

import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';

/// Fixed seeds of every sim (no sweeps over random seeds: the same numbers on every run).
const simSeeds = [1, 2, 3];

/// Stage windows of the plan (docs/REWORK_PLAN.md 3.6 and docs/CLASSIC_PLAN.md P2) for the ad-watching bot, in minutes.
/// Stage 1 (city 1) is 90-120 min for the normal player since the rework; stages 2 and 3 keep the classic windows until
/// R3 rebuilds them. [ratio*] = no-ads player / ad watcher: the rework plan says <= 1.5 (no wall that only ads cross).
const adsMin = [90.0, 75.0, 95.0];
const adsMax = [120.0, 105.0, 130.0];
const ratioMin = [1.15, 1.6, 1.6];
const ratioMax = [1.5, 2.2, 2.2];

/// One stage played on its own from its start (every stage starts from zero), so the stages run in parallel files.
BotResult runStage(EconomyConfig cfg, BotProfile p, int seed, int stage) {
  final engine = GameEngine(cfg, GameState(cfg, stage: stage), rng: math.Random(seed));
  final r = Bot(engine, p.stageOnly()).run(seed);
  engine.dispose();
  return r;
}

double avgOf(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
String minutes(double sec) => '${(sec / 60).toStringAsFixed(1)} min';
