// ignore_for_file: avoid_print
// Rework R5 calibration of cities 4 and 5 with the real engine and the real bots: a 5-stage config is assembled in memory
// (stages 1..3 as shipped, 4 and 5 from assets/config/{stage,city}{4,5}.json, adjacency_r5.json blocks, requests_r5 cards).
// The lane ids of the new stages are NEW BuildingId names the engine does not have yet; here they are mapped to the five
// ids of stage 3 so the economy runs unchanged. Run: flutter test test/sim/r5_calibrate_test.dart
// (env R5_STAGES=4,5 R5_PROFILES=ads,ideal R5_SEEDS=1)
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import '../unit/r5_support.dart';
import 'bot.dart';

void main() {
  final stages = (Platform.environment['R5_STAGES'] ?? '4,5').split(',').map(int.parse).toList();
  final profiles = (Platform.environment['R5_PROFILES'] ?? 'ads,ideal').split(',');
  final seeds = (Platform.environment['R5_SEEDS'] ?? '1').split(',').map(int.parse).toList();
  test('r5 calibrate', () {
    final cfg = r5Config();
    for (final st in stages) {
      for (final pn in profiles) {
        final ads = pn == 'ads';
        final p = BotProfile(ads ? 'ideal+ads' : 'ideal',
            period: 4, watch: 4, expectedMult: 1.4, ads: ads, adGap: 180, stageCapHours: double.parse(Platform.environment['R5_CAP'] ?? '14'), onlyStage: true);
        for (final seed in seeds) {
          final sw = Stopwatch()..start();
          final engine = GameEngine(cfg, GameState(cfg, stage: st - 1), rng: math.Random(seed));
          final r = Bot(engine, p).run(seed).stages.first;
          if (Platform.environment['R5_LOG'] == '1') {
            final cs = engine.s.city;
            final taken = [for (var i = 0; i < cs.parcels.length; i++) if (cs.parcels[i].type != null) '$i:${cs.parcels[i].type}${cs.parcels[i].level}'];
            print('  parcels taken ${taken.join(' ')}');
            print('  claimed ${engine.s.questsClaimed}, free dock lots ${engine.freeLots('dock').length}');
          }
          engine.dispose();
          print('stage $st $pn seed $seed: ${(r.duration / 60).toStringAsFixed(1)} min finished=${r.finished} '
              'stall [${r.stall}] maxGap ${(r.maxGap / 60).toStringAsFixed(1)} wall ${sw.elapsed.inSeconds}s earned ${r.earned.toStringAsExponential(2)} endRate ${r.endRate.toStringAsExponential(2)}');
          if (Platform.environment['R5_LOG'] == '1') {
            print('  marks ${r.marks}');
            print('  quests ${r.questLog.join(' | ')}');
            print('  city ${r.city}');
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
