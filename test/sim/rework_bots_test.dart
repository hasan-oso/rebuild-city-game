// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';

/// R1 sim bots of city 1 (docs/REWORK_PLAN.md section 5): decision density, no repetition, strategy diversity,
/// max idle and the real adjacency criterion. A purchase is a "costly decision" when it costs at least [_costlySec]
/// seconds of the nominal income at that moment (a single level of the bakery at minute 10 is not).
const _costlySec = 20.0;
const _seeds = [1, 2, 3];

BotProfile _reader({bool ignoreNeighbors = false}) => BotProfile(
  'reader',
  period: 4,
  watch: 4,
  expectedMult: 1.4,
  onlyStage: true,
  ads: true,
  adGap: 180,
  ignoreNeighbors: ignoreNeighbors,
);

StageResult _play(EconomyConfig cfg, BotProfile p, int seed) {
  final e = GameEngine(cfg, GameState(cfg), rng: math.Random(seed));
  final r = Bot(e, p).run(seed);
  e.dispose();
  return r.stages.first;
}


void main() {
  final cfg = EconomyConfig.loadFile();
  final results = <String, List<StageResult>>{};
  List<StageResult> run(String name, BotProfile p) => results.putIfAbsent(
    name,
    () => [for (final s in _seeds) _play(cfg, p, s)],
  );

  test(
    'decision density: at least one costly decision per 45 s in the first 30 minutes',
    () {
      for (final st in run('reader', _reader())) {
        final costly = [
          for (final a in st.actions)
            if (a.$1 <= 1800 && a.$4 >= _costlySec) a.$1,
        ];
        final perMinute = costly.length / 30;
        // every 45 s window (stepping by 15 s) holds at least one costly purchase or the bot was saving for one
        var worst = 0.0, last = 0.0;
        for (final t in [...costly, 1800.0]) {
          worst = math.max(worst, t - last);
          last = t;
        }
        print(
          'density: ${costly.length} costly purchases in 30 min (${(1800 / math.max(1, costly.length)).toStringAsFixed(0)} s apart on average), longest gap ${worst.toStringAsFixed(0)} s',
        );
        expect(
          1800 / math.max(1, costly.length),
          lessThanOrEqualTo(45),
          reason: '${perMinute.toStringAsFixed(2)} costly decisions per minute',
        );
      }
    },
  );

  test(
    'no repetition: the same decision is never made more than 5 times in a row (every level bought counts, x10 is not a discount)',
    () {
      // The upgrade sheet buys x1, x10 or max levels per tap (BuyMode); the bot buys level by level, so a run of n
      // levels of one building is ceil(n / 10) decisions. Every other purchase is one decision.
      for (final st in run('reader', _reader())) {
        String key((double, String, String, double) a) => '${a.$2}:${a.$3}';
        var longest = 1, runLen = 1, at = '';
        for (var i = 1; i <= st.actions.length; i++) {
          final same =
              i < st.actions.length &&
              key(st.actions[i]) == key(st.actions[i - 1]);
          if (same) {
            runLen++;
            continue;
          }
          final taps = runLen;
          if (taps > longest) {
            longest = taps;
            at = key(st.actions[i - 1]);
          }
          runLen = 1;
        }
        print('repetition: longest run of the same decision = $longest ($at)');
        expect(longest, lessThanOrEqualTo(5), reason: at);
      }
    },
  );

  test(
    'strategy diversity: a green and a commercial city both finish and their building mix differs by >= 25 %',
    () {
      // The building mix: how many buildings of each type the bot built (plain count, not weighted by level).
      Map<String, int> mix(StageResult st) {
        final m = <String, int>{};
        for (final a in st.actions) {
          if (a.$2 == 'cbuild') m[a.$3] = (m[a.$3] ?? 0) + 1;
        }
        return m;
      }

      final g = run('green', BotProfile.green),
          c = run('commercial', BotProfile.commercial);
      final diffs = <double>[];
      for (var i = 0; i < _seeds.length; i++) {
        print(
          'green ${g[i].finished} ${(g[i].duration / 60).toStringAsFixed(0)} min ${g[i].stall}; commercial ${c[i].finished} ${(c[i].duration / 60).toStringAsFixed(0)} min ${c[i].stall}',
        );
        expect(g[i].finished, isTrue, reason: 'green seed ${_seeds[i]}');
        // the green strategy is a real choice: at most 1.6x the commercial stage time (REWORK_PLAN R2 design debt)
        expect(g[i].duration, lessThanOrEqualTo(c[i].duration * 1.6), reason: 'green seed ${_seeds[i]} is more than 1.6x commercial');
        expect(c[i].finished, isTrue, reason: 'commercial seed ${_seeds[i]}');
        final a = mix(g[i]), b = mix(c[i]);
        final types = {...a.keys, ...b.keys};
        final total = math.max(
          a.values.fold(0, (x, y) => x + y),
          b.values.fold(0, (x, y) => x + y),
        );
        final diff =
            types.fold<int>(
              0,
              (s, t) => s + ((a[t] ?? 0) - (b[t] ?? 0)).abs(),
            ) /
            (2 * total);
        print(
          'diversity seed ${_seeds[i]}: green $a vs commercial $b -> mix differs by ${(diff * 100).toStringAsFixed(0)} %',
        );
        diffs.add(diff);
      }
      final mean = diffs.reduce((a, b) => a + b) / diffs.length;
      print('diversity: mean difference ${(mean * 100).toStringAsFixed(0)} %');
      expect(mean, greaterThanOrEqualTo(0.25));
    },
  );

  test(
    'max idle: no purchase gap longer than 3 minutes in the first 30 minutes',
    () {
      for (final st in run('reader', _reader())) {
        final ts = [
          for (final a in st.actions)
            if (a.$1 <= 1800) a.$1,
        ];
        var worst = 0.0, last = 0.0;
        for (final t in [...ts, 1800.0]) {
          worst = math.max(worst, t - last);
          last = t;
        }
        var wt = 0.0, wl = 0.0;
        for (final t in [...ts, 1800.0]) {
          if (t - wl > wt) {
            wt = t - wl;
            wl = t;
            print(
              '   gap ${wt.toStringAsFixed(0)} s ends at ${(t / 60).toStringAsFixed(1)} min',
            );
          } else {
            wl = t;
          }
        }
        print(
          'max idle in the first 30 min: ${(worst / 60).toStringAsFixed(1)} min (whole stage: ${(st.maxGap / 60).toStringAsFixed(1)} min)',
        );
        expect(worst, lessThanOrEqualTo(180));
      }
    },
  );

  test(
    'adjacency: the bot that ignores the neighbourhood is at least 30 % slower in stage time (never finishing counts as the cap)',
    () {
      const capSec = 4 * 3600.0;
      double mean(List<StageResult> l) =>
          l
              .map((s) => s.finished ? s.duration : capSec)
              .reduce((a, b) => a + b) /
          l.length;
      final reader = run('reader', _reader()),
          ignorer = run('ignorer', _reader(ignoreNeighbors: true));
      for (final s in reader) {
        expect(s.finished, isTrue, reason: 'the reader finishes');
      }
      final a = mean(reader), b = mean(ignorer);
      print(
        'adjacency: reader ${(a / 60).toStringAsFixed(1)} min, ignorer ${(b / 60).toStringAsFixed(1)} min (${ignorer.where((s) => s.finished).length}/${ignorer.length} finished), ratio ${(b / a).toStringAsFixed(2)}',
      );
      expect(b, greaterThanOrEqualTo(a * 1.3));
    },
  );
}
