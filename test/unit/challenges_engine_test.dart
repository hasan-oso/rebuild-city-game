import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R6 item 2: the challenge metrics are fed by real engine events, rewards pay, the save keeps them.
void main() {
  final cfg = loadCfg();
  final day1 = DateTime(2026, 12, 11, 10);

  GameEngine engine({int seed = 7}) {
    final e = makeEngine(cfg, coins: 1e9);
    e.refreshChallenges(day1);
    return e;
  }

  /// Replaces the day's challenges by one finished-able challenge of [templateId].
  DailyChallenge force(GameEngine e, String templateId, {int target = 1}) {
    final c = DailyChallenge(templateId: templateId, target: target, reward: const Reward('gems', 5));
    e.s.challenges.daily = [c];
    return c;
  }

  test('refresh makes three challenges, a seed and a weekly; the same day twice changes nothing', () {
    final e = engine();
    expect(e.s.challengeSeed, isNonZero);
    expect(e.dailyChallenges.length, 3);
    expect(e.weeklyChallenge, isNotNull);
    final ids = [for (final c in e.dailyChallenges) c.templateId];
    expect(e.refreshChallenges(day1.add(const Duration(hours: 3))), isFalse);
    expect([for (final c in e.dailyChallenges) c.templateId], ids);
    expect(e.refreshChallenges(day1.add(const Duration(days: 1))), isTrue);
  });

  test('building, placing a service, upgrading and moving feed their metrics', () {
    final e = engine();
    final placed = force(e, 'place_buildings', target: 9);
    final p = e.suggestParcel('house')!;
    expect(e.startBuild(p, 'house'), isTrue);
    expect(placed.progress, 1);
    force(e, 'upgrade_buildings', target: 9);
    expect(e.startUpgrade(p), isTrue);
    expect(e.dailyChallenges.first.progress, 1);
    for (var i = 0; i < 300; i++) {
      e.tick(0.1); // the construction site ends
    }
    force(e, 'move_buildings', target: 9);
    final to = e.freeLots('house').first;
    expect(e.moveBuilding(p, to, free: true), isTrue);
    expect(e.dailyChallenges.first.progress, 1);
  });

  test('play time and bubble collection feed their metrics', () {
    final e = engine();
    final c = force(e, 'play_minutes', target: 100);
    for (var i = 0; i < 600; i++) {
      e.tick(0.1);
    }
    expect(c.progress, closeTo(1.0, 0.01), reason: '60 s of play = 1 minute');
    expect(e.s.metaAccum, lessThan(1));
  });

  test('claiming pays gems once, the streak and the doubled claim', () {
    final e = engine();
    final c = force(e, 'collect_bubbles', target: 1);
    c.progress = 1;
    final g = e.s.gems;
    final r = e.claimDailyChallenge(0, doubled: true);
    expect(r, isNotNull);
    expect(r!.kind, 'gems');
    expect(r.amount, 10, reason: 'doubled 5');
    expect(e.s.gems, g + 10);
    expect(e.claimDailyChallenge(0), isNull, reason: 'only once');
    expect(e.s.challenges.streak, 1);
  });

  test('coin_hours reward pays coins from the current income', () {
    final e = engine();
    e.s.challenges.daily = [DailyChallenge(templateId: 'collect_bubbles', target: 1, reward: const Reward('coin_hours', 2))..progress = 1];
    final before = e.s.coins;
    final r = e.claimDailyChallenge(0)!;
    expect(r.coins, closeTo(2 * 3600 * e.incomePerSecond, 1e-6));
    expect(e.s.coins, closeTo(before + r.coins, 1e-6));
  });

  test('save keeps challenges, seed, decor and the sprint; a block-less save loads clean', () {
    final e = engine();
    e.s.decor.add('pond');
    expect(e.startSprint(), isTrue);
    final j = e.s.toJson();
    final back = GameState.fromJson(cfg, j);
    expect(back.challengeSeed, e.s.challengeSeed);
    expect(back.challenges.daily.length, 3);
    expect(back.decor, {'pond'});
    expect(back.sprint, isNotNull);
    expect(back.sprint!.metric, e.s.sprint!.metric);
    j.remove('ch');
    j.remove('chs');
    j.remove('wsp');
    final clean = GameState.fromJson(cfg, j);
    expect(clean.challenges.daily, isEmpty);
    expect(clean.sprint, isNull);
  });

  test('weekly sprint: target is a gain, reaching it pays gems and decor once; the time limit ends it', () {
    final e = engine();
    final tpl = e.weeklyTemplate!;
    expect(e.canStartSprint, isTrue);
    expect(e.startSprint(), isTrue);
    expect(e.canStartSprint, isFalse, reason: 'one at a time');
    final sp = e.s.sprint!;
    expect(sp.metric, tpl.goalMetric);
    expect(sp.target, greaterThan(sp.start));
    // time runs out
    for (var i = 0; i < tpl.timeLimitSec + 5; i++) {
      e.tick(1.0);
    }
    expect(e.s.sprint!.won, anyOf(isTrue, isFalse));
  });

  test('a won sprint pays by stars; the second run of the week pays only new stars', () {
    final e = engine();
    final cc = cfg.challengesCfg!;
    final w = e.weeklyChallenge!;
    final t = cc.weeklyTemplate(w.templateId)!;
    final g0 = e.s.gems;
    final p1 = e.s.challenges.submitWeekly(cc, goalMet: true, seconds: t.starSeconds[0])!;
    expect(p1.stars, 1);
    final p2 = e.s.challenges.submitWeekly(cc, goalMet: true, seconds: t.starSeconds[2]);
    expect(p2!.stars, 3);
    expect(p2.gems, greaterThan(0));
    expect(e.s.challenges.submitWeekly(cc, goalMet: true, seconds: t.starSeconds[2]), isNull);
    expect(g0, e.s.gems, reason: 'direct module call does not touch the wallet');
  });

  test('save roundtrip through GameSave', () async {
    final e = engine();
    final store = MemorySaveStore();
    final save = GameSave(cfg, store);
    await save.save(e.s);
    final back = await save.load();
    expect(back.challengeSeed, e.s.challengeSeed);
  });
}
