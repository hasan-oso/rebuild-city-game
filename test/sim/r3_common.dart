// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';
import 'sim_support.dart';

/// R3 (cities 2 and 3 with the neighbourhood system): the time windows of plan 3.6 and the shared test bodies of
/// `economy_sim_st{2,3}`, `speedrun_st{2,3}` and `rework_bots_st{2,3}`. Index = 0-based stage. Stage 1 keeps its own
/// numbers in sim_support.dart.
///
/// Plan 3.6: city 1 is 90-120 min, "then it grows"; the campaign is 15-20 h of active play over five cities, so the
/// ad watcher needs about 150 min in city 2 and 195 min in city 3, and nobody without ads needs more than 1.5x of that.
const r3AdsMin = {1: 130.0, 2: 170.0};
const r3AdsMax = {1: 165.0, 2: 210.0};
const r3RatioMin = 1.15;
const r3RatioMax = 1.5;

/// Floor for the attack bots (ad flooder, exploiters): never faster than city 1's 45 min scaled like the stage windows.
const r3AttackFloorMin = {1: 70.0, 2: 90.0};

/// The ideal players of sim_support / bot.dart with an 8 h cap, so a slow no-ads run is measured instead of cut at 4 h.
BotProfile r3Ideal({bool ads = false, double adFraction = 1.0}) => BotProfile(
      ads ? (adFraction < 1 ? 'ideal+50%ads' : 'ideal+ads') : 'ideal',
      period: 4,
      watch: 4,
      expectedMult: 1.4,
      stageCapHours: 8,
      ads: ads,
      adFraction: adFraction,
      adGap: ads ? 180 : 60,
    );

/// Same criteria as the stage-1 economy sim, with the R3 windows.
void r3EconomyTests(int st) {
  test('economy stage ${st + 1}: ad watcher, no-ads player, half-ads player, ignorer', () {
    final cfg = EconomyConfig.loadFile();
    final sw = Stopwatch()..start();
    final lo = r3AdsMin[st]!, hi = r3AdsMax[st]!;
    List<StageResult> play(BotProfile p) => [for (final s in simSeeds) runStage(cfg, p, s, st).stages.first];
    final ideal = play(r3Ideal()), ads = play(r3Ideal(ads: true)), half = play(r3Ideal(ads: true, adFraction: 0.5));
    final ign = [
      for (final s in simSeeds) runStage(cfg, BotProfile.ignorer(hours: (lo + hi) / 2 * 2.2 / 60), s, st).stages.first,
    ];
    double dur(List<StageResult> l) => avgOf([for (final r in l) r.duration]);
    final di = dur(ideal), da = dur(ads), dh = dur(half);
    print('stage ${st + 1} (${sw.elapsed.inSeconds} s wall): ads ${minutes(da)} (window $lo-$hi), '
        'no-ads ${minutes(di)} ratio ${(di / da).toStringAsFixed(2)} (window $r3RatioMin-$r3RatioMax), 50% ads ${minutes(dh)}');
    print('  per seed ideal ${[for (final r in ideal) (r.duration / 60).toStringAsFixed(1)]} ads ${[for (final r in ads) (r.duration / 60).toStringAsFixed(1)]}');
    print('  max gap ideal ${minutes(avgOf([for (final r in ideal) r.maxGap]))}; ignorer finished ${[for (final r in ign) r.finished]} ${ign.first.stall}');
    for (final l in [ideal, ads, half]) {
      for (final r in l) {
        expect(r.finished, isTrue, reason: 'stage ${st + 1} must finish');
        expect(r.marks['firstPurchase']!, lessThan(15), reason: 'first purchase');
        expect(r.marks['firstCityBuild'], isNotNull, reason: 'the mayor builds');
        expect(r.marks['questsDone'], isNotNull, reason: 'all quests claimed');
      }
    }
    expect(da / 60, inInclusiveRange(lo, hi), reason: 'ad watcher, stage ${st + 1}');
    expect(di / da, inInclusiveRange(r3RatioMin, r3RatioMax), reason: 'no ads / ads, stage ${st + 1}');
    expect(avgOf([for (final r in ideal) r.maxGap]) / 60, lessThanOrEqualTo(10.0), reason: 'max gap');
    expect(dh, greaterThanOrEqualTo(da * 0.90), reason: '50 % ads in the range of the ad watcher');
    expect(dh, lessThanOrEqualTo(di), reason: '50 % ads finishes before no ads');
    for (final r in ign) {
      expect(r.finished, isFalse, reason: 'the city ignorer must stall (stage ${st + 1})');
      expect(r.stall, isNotEmpty);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// Attack bots must not beat the floor and the ad watcher must stay inside its window.
void r3SpeedrunTests(int st) {
  test('speedrun stage ${st + 1}: attack bots stay above the floor, the disaster is survived', () {
    final cfg = EconomyConfig.loadFile();
    final floor = r3AttackFloorMin[st]!;
    final profiles = <String, BotProfile>{
      'adFlooder': BotProfile.adFlooder,
      'rewardExploiter': BotProfile.rewardExploiter,
      'gemExchangeExploiter': BotProfile.gemExchangeExploiter,
      'speedrunAttackCombo': BotProfile.speedrunAttackCombo,
    };
    for (final e in profiles.entries) {
      final runs = [for (final s in simSeeds) runStage(cfg, e.value, s, st).stages.first];
      final m = avgOf([for (final r in runs) r.duration]) / 60;
      print('speedrun stage ${st + 1} ${e.key}: ${m.toStringAsFixed(1)} min (floor $floor)');
      expect(m, greaterThanOrEqualTo(floor), reason: '${e.key} finished stage ${st + 1} in $m min');
      for (final r in runs) {
        expect(r.finished, isTrue, reason: '${e.key} stage ${st + 1} did not finish');
      }
    }
    final ads = [for (final s in simSeeds) runStage(cfg, r3Ideal(ads: true), s, st).stages.first];
    final no = [for (final s in simSeeds) runStage(cfg, r3Ideal(), s, st).stages.first];
    final a = avgOf([for (final r in ads) r.duration]) / 60, n = avgOf([for (final r in no) r.duration]) / 60;
    print('speedrun stage ${st + 1}: ideal ads ${a.toStringAsFixed(1)} min, no ads ${n.toStringAsFixed(1)} min, ratio ${(n / a).toStringAsFixed(2)}');
    expect(a, inInclusiveRange(r3AdsMin[st]!, r3AdsMax[st]!), reason: 'idealAds stage ${st + 1}');
    expect(n / a, inInclusiveRange(r3RatioMin, r3RatioMax), reason: 'no ads / ads');
    for (final r in [...ads, ...no]) {
      expect(r.finished, isTrue);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

// ---------------------------------------------------------------------------------------------------------------
// The five rework bot criteria (docs/REWORK_PLAN.md section 5) of city 2 / 3, same measures as rework_bots_test.dart.

const _costlySec = 20.0;
const _seeds = [1, 2, 3];

/// The player who reads the neighbourhood preview (or, with [ignoreNeighbors], the one who follows the lot colours).
BotProfile r3Reader(int st, {bool ignoreNeighbors = false}) => BotProfile(
      'reader',
      period: 4,
      watch: 4,
      expectedMult: 1.4,
      onlyStage: true,
      stageCapHours: 8,
      ads: true,
      adGap: 180,
      ignoreNeighbors: ignoreNeighbors,
    );

/// Strategy profiles of the city: green = no trade buildings and extra parks; commercial = trade buildings and as few
/// extra houses / services as the scenario allows.
BotProfile r3Green(int st) => BotProfile('green', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, stageCapHours: 8, ads: true, adGap: 180,
    avoidTypes: const {'shop', 'workshop'}, wantTypes: const {'park': 3}, maxCount: const {});
BotProfile r3Commercial(int st) => BotProfile('commercial', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, stageCapHours: 8, ads: true, adGap: 180,
    wantTypes: st == 1 ? const {'shop': 4, 'workshop': 3} : const {'shop': 5, 'workshop': 4},
    maxCount: st == 1 ? const {'school': 2, 'clinic': 2, 'park': 2} : const {'school': 1, 'clinic': 1, 'park': 2});

StageResult _play(EconomyConfig cfg, BotProfile p, int seed, int st) {
  final e = GameEngine(cfg, GameState(cfg, stage: st), rng: math.Random(seed));
  final r = Bot(e, p).run(seed);
  e.dispose();
  return r.stages.first;
}

void r3ReworkBotTests(int st) {
  final cfg = EconomyConfig.loadFile();
  final results = <String, List<StageResult>>{};
  List<StageResult> run(String name, BotProfile p) => results.putIfAbsent(name, () => [for (final s in _seeds) _play(cfg, p, s, st)]);
  final tag = 'city ${st + 1}';
  const to = Timeout(Duration(minutes: 20));

  test('$tag decision density: at least one costly decision per 45 s in the first 30 minutes', () {
    for (final r in run('reader', r3Reader(st))) {
      final costly = [for (final a in r.actions) if (a.$1 <= 1800 && a.$4 >= _costlySec) a.$1];
      print('density: ${costly.length} costly purchases in 30 min (${(1800 / math.max(1, costly.length)).toStringAsFixed(0)} s apart on average)');
      expect(1800 / math.max(1, costly.length), lessThanOrEqualTo(45));
    }
  }, timeout: to);

  test('$tag no repetition: the same decision is never made more than 5 times in a row', () {
    for (final r in run('reader', r3Reader(st))) {
      String key((double, String, String, double) a) => '${a.$2}:${a.$3}';
      var longest = 1, runLen = 1, at = '';
      for (var i = 1; i <= r.actions.length; i++) {
        final same = i < r.actions.length && key(r.actions[i]) == key(r.actions[i - 1]);
        if (same) {
          runLen++;
          continue;
        }
        if (runLen > longest) {
          longest = runLen;
          at = key(r.actions[i - 1]);
        }
        runLen = 1;
      }
      print('repetition: longest run of the same decision = $longest ($at)');
      expect(longest, lessThanOrEqualTo(5), reason: at);
    }
  }, timeout: to);

  test('$tag strategy diversity: a green and a commercial city both finish and their building mix differs by >= 25 %', () {
    Map<String, int> mix(StageResult r) {
      final m = <String, int>{};
      for (final a in r.actions) {
        if (a.$2 == 'cbuild') m[a.$3] = (m[a.$3] ?? 0) + 1;
      }
      return m;
    }

    final g = run('green', r3Green(st)), c = run('commercial', r3Commercial(st));
    final diffs = <double>[];
    for (var i = 0; i < _seeds.length; i++) {
      print('green ${g[i].finished} ${(g[i].duration / 60).toStringAsFixed(0)} min ${g[i].stall}; commercial ${c[i].finished} ${(c[i].duration / 60).toStringAsFixed(0)} min ${c[i].stall}');
      expect(g[i].finished, isTrue, reason: 'green seed ${_seeds[i]}');
      expect(c[i].finished, isTrue, reason: 'commercial seed ${_seeds[i]}');
      final a = mix(g[i]), b = mix(c[i]);
      final types = {...a.keys, ...b.keys};
      final total = math.max(a.values.fold(0, (x, y) => x + y), b.values.fold(0, (x, y) => x + y));
      final diff = types.fold<int>(0, (s, t) => s + ((a[t] ?? 0) - (b[t] ?? 0)).abs()) / (2 * total);
      print('diversity seed ${_seeds[i]}: green $a vs commercial $b -> mix differs by ${(diff * 100).toStringAsFixed(0)} %');
      diffs.add(diff);
    }
    final mean = diffs.reduce((a, b) => a + b) / diffs.length;
    print('diversity: mean difference ${(mean * 100).toStringAsFixed(0)} %');
    expect(mean, greaterThanOrEqualTo(0.25));
  }, timeout: to);

  test('$tag max idle: no purchase gap longer than 3 minutes in the first 30 minutes', () {
    for (final r in run('reader', r3Reader(st))) {
      final ts = [for (final a in r.actions) if (a.$1 <= 1800) a.$1];
      var worst = 0.0, last = 0.0, endsAt = 0.0;
      for (final t in [...ts, 1800.0]) {
        if (t - last > worst) {
          worst = t - last;
          endsAt = t;
        }
        last = t;
      }
      print('max idle in the first 30 min: ${(worst / 60).toStringAsFixed(1)} min, ending at ${(endsAt / 60).toStringAsFixed(1)} min (whole stage: ${(r.maxGap / 60).toStringAsFixed(1)} min)');
      expect(worst, lessThanOrEqualTo(180));
    }
  }, timeout: to);

  test('$tag adjacency: the bot that ignores the neighbourhood is at least 30 % slower (never finishing counts as the cap)', () {
    const capSec = 8 * 3600.0;
    double mean(List<StageResult> l) => l.map((s) => s.finished ? s.duration : capSec).reduce((a, b) => a + b) / l.length;
    final reader = run('reader', r3Reader(st)), ignorer = run('ignorer', r3Reader(st, ignoreNeighbors: true));
    for (final s in reader) {
      expect(s.finished, isTrue, reason: 'the reader finishes');
    }
    final a = mean(reader), b = mean(ignorer);
    print('adjacency: reader ${(a / 60).toStringAsFixed(1)} min, ignorer ${(b / 60).toStringAsFixed(1)} min (${ignorer.where((s) => s.finished).length}/${ignorer.length} finished), ratio ${(b / a).toStringAsFixed(2)}');
    expect(b, greaterThanOrEqualTo(a * 1.3));
  }, timeout: to);
}
