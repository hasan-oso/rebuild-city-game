// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';
import 'sim_support.dart';

/// R8 balance check: the retention systems (mayor calendar, mayor medals, city visitors) are a reason to come back, not a
/// speed-up. A player who plays one 20-minute session a day (the rest of the day away, the offline income credited) and
/// claims EVERYTHING every day (today's calendar gift, every reached medal, the first option of every visitor, no ad
/// doubles) must not finish a city much faster than the same player who claims nothing. The limit is 5 percent of the
/// active play time; if it is exceeded only the numbers of mayor_calendar.json, mayor_achievements.json and
/// city_visitors.json may be lowered (never this threshold, never a shared economy number).
const _sessionSeconds = 1200.0;
const _awaySeconds = 24 * 3600.0 - _sessionSeconds;
const _maxDays = 40;

class _Run {
  _Run(this.days, this.playSeconds, this.finished, this.calendarClaims, this.medalPoints, this.visitors);
  final int days;
  final double playSeconds;
  final bool finished;
  final int calendarClaims, medalPoints, visitors;
}

_Run _play(EconomyConfig cfg, int stage, int seed, {required bool claim}) {
  final e = GameEngine(cfg, GameState(cfg, stage: stage), rng: math.Random(seed));
  final profile = const BotProfile('daily', period: 30, watch: 8, expectedMult: 1.25, firstSession: 5, stageCapHours: 1000, onlyStage: true).withRetention(claim);
  final start = DateTime.utc(2026, 3, 2, 8);
  var days = 0;
  var finished = false;
  for (var d = 0; d < _maxDays; d++) {
    final now = start.add(Duration(days: d));
    if (d > 0) {
      e.time += _awaySeconds;
      e.applyOffline(_awaySeconds);
    }
    e.noteDay(now);
    days = d + 1;
    final res = Bot(e, profile).run(seed * 100 + d, until: e.time + _sessionSeconds);
    if (res.stages.first.finished) {
      finished = true;
      break;
    }
  }
  final r = _Run(days, e.s.playSeconds, finished, e.s.ret.calendar.totalClaims, e.s.ret.mayor.points, e.s.ret.visitors.helped);
  e.dispose();
  return r;
}

void main() {
  final cfg = EconomyConfig.loadFile();
  for (var stage = 0; stage < 3; stage++) {
    test('city ${stage + 1}: claiming every retention reward every day finishes it at most 5 percent faster', () {
      final none = [for (final seed in simSeeds) _play(cfg, stage, seed, claim: false)];
      final all = [for (final seed in simSeeds) _play(cfg, stage, seed, claim: true)];
      for (var i = 0; i < simSeeds.length; i++) {
        expect(none[i].finished, isTrue, reason: 'claims nothing, seed ${simSeeds[i]}');
        expect(all[i].finished, isTrue, reason: 'claims everything, seed ${simSeeds[i]}');
      }
      final a = avgOf(none.map((r) => r.playSeconds)), b = avgOf(all.map((r) => r.playSeconds));
      final dayA = avgOf(none.map((r) => r.days.toDouble())), dayB = avgOf(all.map((r) => r.days.toDouble()));
      final ratio = a / b;
      print('retention city ${stage + 1}: claims nothing ${minutes(a)} play over ${dayA.toStringAsFixed(1)} days, claims everything ${minutes(b)} '
          'over ${dayB.toStringAsFixed(1)} days, speed-up x${ratio.toStringAsFixed(3)} '
          '(calendar claims ${avgOf(all.map((r) => r.calendarClaims.toDouble())).toStringAsFixed(1)}, '
          'medal points ${avgOf(all.map((r) => r.medalPoints.toDouble())).toStringAsFixed(0)}, '
          'visitors ${avgOf(all.map((r) => r.visitors.toDouble())).toStringAsFixed(1)})');
      expect(ratio, lessThanOrEqualTo(1.05), reason: 'the retention rewards must not be a speed-up (city ${stage + 1})');
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
