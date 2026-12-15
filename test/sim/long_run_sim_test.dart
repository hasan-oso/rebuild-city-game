// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/game/state.dart';

import 'bot.dart';

/// R6 item 7: a player who plays one 20-minute session a day for 30 days (23 h away in between, the offline income is
/// credited) must always have an affordable, meaningful goal: no dead end, no runaway numbers. The meta layer is played
/// the way a player would: daily challenges are claimed, council levels bought with the stars, landmarks started when
/// they can be paid, and the new term is started as soon as every city is done.
const _days = 30;
const _sessionSeconds = 1200.0;
const _awaySeconds = 23 * 3600.0;

class _Day {
  _Day(this.day);
  final int day;
  int purchases = 0, meta = 0;
  double incomePerSec = 0, coins = 0;
  int stage = 0, terms = 0, stars = 0, councilLevels = 0, landmarkStages = 0;
}

int _councilLevels(GameEngine e) => e.s.council.bought.values.fold(0, (a, b) => a + b);
int _landmarkStages(GameEngine e) => e.s.landmarks.projects.values.fold(0, (a, p) => a + p.stagesDone);

/// What a player does between sessions with the meta layer. Returns how many meta things changed.
int _meta(GameEngine e) {
  var n = 0;
  if (e.canStartNewTerm && e.startNewTerm([]) != null) n++;
  for (var i = 0; i < e.dailyChallenges.length; i++) {
    if (e.dailyChallenges[i].done && !e.dailyChallenges[i].claimed && e.claimDailyChallenge(i) != null) n++;
  }
  while (e.claimChallengeStreak() != null) {
    n++;
  }
  for (final m in List.of(e.readyMilestones)) {
    if (e.claimMilestone(m.id) != null) n++;
  }
  var bought = true;
  while (bought) {
    bought = false;
    final ids = e.cfg.councilCfg.nodes.keys.toList()
      ..sort((a, b) => e.cfg.councilCfg.nodes[a]!.costs.first.compareTo(e.cfg.councilCfg.nodes[b]!.costs.first));
    for (final id in ids) {
      if (e.councilCheck(id).name == 'ok' && e.buyCouncil(id).name == 'ok') {
        bought = true;
        n++;
        break;
      }
    }
  }
  for (final d in e.landmarkDefs) {
    if (e.landmarkStatus(d.id) == LandmarkStatus.available && e.startLandmark(d.id) == LandmarkBuy.ok) n++;
  }
  return n;
}

void main() {
  test('30 days of one daily session: a goal is always at hand and the numbers stay in range', () {
    final cfg = EconomyConfig.loadFile();
    final e = GameEngine(cfg, GameState(cfg), rng: math.Random(7));
    addTearDown(e.dispose);
    const profile = BotProfile('daily', period: 30, watch: 8, expectedMult: 1.25, firstSession: 5, stageCapHours: 1000);
    final days = <_Day>[];
    var idleDays = 0, longestIdle = 0, maxCoinsHours = 0.0;
    final start = DateTime.utc(2026, 3, 2, 8);
    final sw = Stopwatch()..start();
    for (var d = 0; d < _days; d++) {
      final now = start.add(Duration(days: d));
      if (d > 0) {
        e.time += _awaySeconds;
        e.applyOffline(_awaySeconds);
      }
      e.noteDay(now);
      var meta = _meta(e);
      final before = (_councilLevels(e), _landmarkStages(e), e.termsCompleted);
      final bot = Bot(e, profile);
      final res = bot.run(d + 1, until: e.time + _sessionSeconds);
      meta += _meta(e);
      final day = _Day(d)
        ..purchases = [for (final st in res.stages) st.actions.length].fold(0, (a, b) => a + b)
        ..meta = meta
        ..incomePerSec = e.incomePerSecond
        ..coins = e.s.coins
        ..stage = e.stage
        ..terms = e.termsCompleted
        ..stars = e.earnedStars
        ..councilLevels = _councilLevels(e)
        ..landmarkStages = _landmarkStages(e);
      days.add(day);
      final progressed = day.purchases > 0 || meta > 0 || before.$3 != day.terms;
      if (!progressed) {
        idleDays++;
        longestIdle = math.max(longestIdle, idleDays);
      } else {
        idleDays = 0;
      }
      // the wallet never piles up without anything to buy: coins <= 48 h of the income at that moment
      final nominal = e.eco.nominalRate(e.s);
      if (nominal > 0) maxCoinsHours = math.max(maxCoinsHours, e.s.coins / nominal / 3600);
      expect(e.s.coins.isFinite && e.incomePerSecond.isFinite, isTrue, reason: 'day $d finite');
    }
    for (final d in days) {
      if (d.day % 5 == 4 || d.day == 0) {
        print('day ${d.day + 1}: city ${d.stage + 1}, terms ${d.terms}, stars ${d.stars}, council ${d.councilLevels}, landmark stages ${d.landmarkStages}, '
            'purchases ${d.purchases}, meta ${d.meta}, income ${d.incomePerSec.toStringAsExponential(2)}/s');
      }
    }
    print('wall ${sw.elapsed.inSeconds} s; longest run of days without any purchase or meta step: $longestIdle; '
        'wallet at most ${maxCoinsHours.toStringAsFixed(1)} h of income');
    expect(longestIdle, lessThanOrEqualTo(1), reason: 'never two days in a row without a thing to buy or claim');
    expect(days.where((d) => d.purchases + d.meta > 0).length, greaterThanOrEqualTo(_days - 1));
    // runaway numbers: the permanent bonus stays under its cap, income grows but stays far from overflow
    final nt = cfg.newTermCfg!;
    expect(nt.permanentIncomePct(e.termsCompleted), lessThan(nt.incomeCapPct));
    expect(days.last.incomePerSec, lessThan(1e15), reason: 'no runaway income');
    expect(maxCoinsHours, lessThan(48), reason: 'the wallet is spent, not hoarded for more than 2 days of income');
    expect(days.last.stars, greaterThan(days.first.stars - 1));
  }, timeout: const Timeout(Duration(minutes: 12)));
}
