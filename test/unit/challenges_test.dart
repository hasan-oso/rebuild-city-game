import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/challenges.dart';

void main() {
  final cfg = ChallengeConfig.fromString(File('assets/config/challenges.json').readAsStringSync());

  test('config size: >= 12 daily and >= 6 weekly templates with valid data', () {
    expect(cfg.daily.length, greaterThanOrEqualTo(12));
    expect(cfg.weekly.length, greaterThanOrEqualTo(6));
    expect({for (final t in cfg.daily) t.id}.length, cfg.daily.length);
    expect({for (final t in cfg.weekly) t.id}.length, cfg.weekly.length);
    expect(cfg.daily.map((t) => t.category).toSet().length, greaterThanOrEqualTo(cfg.dailyCount));
    for (final t in cfg.weekly) {
      expect(t.starSeconds.length, 3);
      expect(t.starSeconds[0], lessThanOrEqualTo(t.timeLimitSec));
      expect(t.starSeconds[0] > t.starSeconds[1] && t.starSeconds[1] > t.starSeconds[2], isTrue);
    }
  });

  test('day numbers and weeks', () {
    expect(dayNumberOf(1970, 1, 1), 0);
    expect(dayNumberOf(2000, 3, 1), 11017);
    expect(dayNumberOf(2026, 12, 11), dayNumberOf(2026, 12, 10) + 1);
    expect(dayNumberOf(2024, 3, 1) - dayNumberOf(2024, 2, 28), 2); // leap year
    // Monday 2026-12-07 .. Sunday 2026-12-13 share a week
    final mon = dayNumberOf(2026, 12, 7);
    for (var i = 0; i < 7; i++) {
      expect(weekNumberOf(mon + i), weekNumberOf(mon));
    }
    expect(weekNumberOf(mon + 7), weekNumberOf(mon) + 1);
  });

  test('rng is deterministic and spread', () {
    final a = SeededRng.mix(1, 2, 3), b = SeededRng.mix(1, 2, 3);
    expect([for (var i = 0; i < 20; i++) a.nextInt(1000)], [for (var i = 0; i < 20; i++) b.nextInt(1000)]);
    final seen = <int>{};
    final r = SeededRng(42);
    for (var i = 0; i < 500; i++) {
      final v = r.nextInt(10);
      expect(v, inInclusiveRange(0, 9));
      seen.add(v);
    }
    expect(seen.length, 10);
  });

  test('daily generation is deterministic, distinct categories, varies across days, targets grow with tier', () {
    final a = cfg.generateDaily(dayNumber: 20800, seed: 7, tier: 1);
    final b = cfg.generateDaily(dayNumber: 20800, seed: 7, tier: 1);
    expect(a.map((c) => '${c.templateId}:${c.target}').toList(), b.map((c) => '${c.templateId}:${c.target}').toList());
    expect(a.length, cfg.dailyCount);
    final seenSets = <String>{};
    for (var day = 20000; day < 20400; day++) {
      final d = cfg.generateDaily(dayNumber: day, seed: 7, tier: 2);
      expect(d.length, 3);
      expect({for (final c in d) cfg.dailyTemplate(c.templateId)!.category}.length, 3);
      expect({for (final c in d) c.templateId}.length, 3);
      for (final c in d) {
        expect(c.target, greaterThanOrEqualTo(1));
      }
      seenSets.add(d.map((c) => c.templateId).join(','));
    }
    expect(seenSets.length, greaterThan(100));
    // all templates get used over a year
    final used = <String>{};
    for (var day = 0; day < 365; day++) {
      for (final c in cfg.generateDaily(dayNumber: day, seed: 1, tier: 1)) {
        used.add(c.templateId);
      }
    }
    expect(used.length, cfg.daily.length);
    // other seed, other mix; higher tier, higher sum-targets, capped
    final s2 = cfg.generateDaily(dayNumber: 20800, seed: 8, tier: 1).map((c) => c.templateId).join();
    expect(s2 == a.map((c) => c.templateId).join(), isFalse);
    final t1 = cfg.generateDaily(dayNumber: 5, seed: 3, tier: 1);
    final t5 = cfg.generateDaily(dayNumber: 5, seed: 3, tier: 5);
    for (var i = 0; i < t1.length; i++) {
      expect(t5[i].templateId, t1[i].templateId);
      expect(t5[i].target, greaterThanOrEqualTo(t1[i].target));
    }
    final t99 = cfg.generateDaily(dayNumber: 5, seed: 3, tier: 99);
    for (var i = 0; i < t1.length; i++) {
      final tpl = cfg.dailyTemplate(t99[i].templateId)!;
      if (!tpl.isMax) expect(t99[i].target, lessThanOrEqualTo((tpl.base * (1 + cfg.growthCap)).round()));
    }
  });

  test('weekly generation is deterministic and never repeats back to back; covers all templates', () {
    final seen = <String>{};
    String? prev;
    for (var w = 2900; w < 2900 + 24; w++) {
      final a = cfg.generateWeekly(weekNumber: w, seed: 11);
      final b = cfg.generateWeekly(weekNumber: w, seed: 11);
      expect(a.templateId, b.templateId);
      expect(a.mapSeed, b.mapSeed);
      expect(a.decorReward, b.decorReward);
      expect(a.decorReward, isNotEmpty);
      expect(a.templateId == prev, isFalse);
      prev = a.templateId;
      seen.add(a.templateId);
    }
    expect(seen.length, cfg.weekly.length);
    expect(cfg.generateWeekly(weekNumber: 2900, seed: 11).mapSeed, isNot(cfg.generateWeekly(weekNumber: 2901, seed: 11).mapSeed));
  });

  test('refresh: new day regenerates, same day keeps progress, clock moved back is ignored', () {
    final s = ChallengeState();
    expect(s.refresh(cfg, dayNumber: 100, seed: 5, tier: 1), isTrue);
    expect(s.daily.length, 3);
    final first = s.daily.first;
    s.report(cfg, cfg.dailyTemplate(first.templateId)!.metric, 1);
    expect(s.refresh(cfg, dayNumber: 100, seed: 5, tier: 1), isFalse);
    expect(s.daily.first.progress, greaterThan(0));
    expect(s.refresh(cfg, dayNumber: 99, seed: 5, tier: 1), isFalse);
    expect(s.lastDay, 100);
    expect(s.refresh(cfg, dayNumber: 101, seed: 5, tier: 1), isTrue);
    expect(s.daily.every((c) => c.progress == 0), isTrue);
  });

  void finishAll(ChallengeState s, {double pct = 0}) {
    for (var i = 0; i < s.daily.length; i++) {
      final t = cfg.dailyTemplate(s.daily[i].templateId)!;
      s.report(cfg, t.metric, s.daily[i].target.toDouble());
      expect(s.claimDaily(cfg, i, rewardPct: pct), isNotNull);
    }
  }

  test('progress: sum adds, max keeps best, claim once, streak grows and resets after a missed day', () {
    final s = ChallengeState();
    s.refresh(cfg, dayNumber: 100, seed: 5, tier: 1);
    expect(s.claimDaily(cfg, 0), isNull); // not done yet
    expect(s.claimDaily(cfg, 9), isNull);
    finishAll(s);
    expect(s.streak, 1);
    expect(s.claimDaily(cfg, 0), isNull); // already claimed
    expect(s.totalDailyDone, 3);
    s.refresh(cfg, dayNumber: 101, seed: 5, tier: 1);
    finishAll(s);
    expect(s.streak, 2);
    s.refresh(cfg, dayNumber: 102, seed: 5, tier: 1);
    finishAll(s);
    expect(s.streak, 3);
    final bonus = s.claimStreakBonus(cfg);
    expect(bonus, isNotNull);
    expect(s.claimStreakBonus(cfg), isNull);
    s.refresh(cfg, dayNumber: 105, seed: 5, tier: 1); // missed two days
    expect(s.streak, 0);
    expect(s.bestStreak, 3);
    finishAll(s);
    expect(s.streak, 1);
  });

  test('max metric keeps the best value; reward percent scales and rounds up to at least 1', () {
    final s = ChallengeState();
    s.daily = [DailyChallenge(templateId: 'reach_satisfaction', target: 70, reward: const Reward('gems', 8))];
    s.lastDay = 1;
    s.report(cfg, 'satisfaction_reached', 65);
    s.report(cfg, 'satisfaction_reached', 40);
    expect(s.daily.first.progress, 65);
    expect(s.daily.first.done, isFalse);
    s.report(cfg, 'satisfaction_reached', 72);
    expect(s.claimDaily(cfg, 0, rewardPct: 25)!.amount, 10);
    s.daily = [DailyChallenge(templateId: 'play_minutes', target: 1, reward: const Reward('gems', 0))];
    s.report(cfg, 'play_minutes', 1);
    expect(s.claimDaily(cfg, 0)!.amount, 1);
  });

  test('weekly stars, payouts only for new stars, decor once', () {
    final s = ChallengeState()..refresh(cfg, dayNumber: 20800, seed: 9, tier: 1);
    final t = cfg.weeklyTemplate(s.weekly!.templateId)!;
    expect(ChallengeState.weeklyStars(t, goalMet: false, seconds: 10), 0);
    expect(ChallengeState.weeklyStars(t, goalMet: true, seconds: t.timeLimitSec + 1), 0);
    expect(ChallengeState.weeklyStars(t, goalMet: true, seconds: t.starSeconds[0]), 1);
    expect(ChallengeState.weeklyStars(t, goalMet: true, seconds: t.starSeconds[1]), 2);
    expect(ChallengeState.weeklyStars(t, goalMet: true, seconds: t.starSeconds[2]), 3);
    expect(s.submitWeekly(cfg, goalMet: false, seconds: 100), isNull);
    final p1 = s.submitWeekly(cfg, goalMet: true, seconds: t.starSeconds[0])!;
    expect(p1.stars, 1);
    expect(p1.gems, cfg.gemsByStars[1]);
    expect(p1.decor, '');
    expect(s.submitWeekly(cfg, goalMet: true, seconds: t.starSeconds[0]), isNull);
    final p3 = s.submitWeekly(cfg, goalMet: true, seconds: t.starSeconds[2])!;
    expect(p3.gems, cfg.gemsByStars[2]! + cfg.gemsByStars[3]!);
    expect(p3.decor, s.weekly!.decorReward);
    expect(s.weekly!.bestStars, 3);
    expect(s.submitWeekly(cfg, goalMet: true, seconds: 1), isNull);
    // next week: fresh challenge, old result gone
    s.refresh(cfg, dayNumber: 20807, seed: 9, tier: 1);
    expect(s.weekly!.bestStars, 0);
  });

  test('save round trip keeps everything', () {
    final s = ChallengeState()..refresh(cfg, dayNumber: 300, seed: 2, tier: 3);
    finishAllLocal(s);
    s.submitWeekly(cfg, goalMet: true, seconds: 400);
    final back = ChallengeState.fromJson(json.decode(json.encode(s.toJson())) as Map<String, dynamic>);
    expect(back.toJson(), s.toJson());
    expect(back.streak, s.streak);
    expect(ChallengeState.fromJson(null).daily, isEmpty);
  });
}

void finishAllLocal(ChallengeState s) {
  final cfg = ChallengeConfig.fromString(File('assets/config/challenges.json').readAsStringSync());
  for (var i = 0; i < s.daily.length; i++) {
    s.report(cfg, cfg.dailyTemplate(s.daily[i].templateId)!.metric, s.daily[i].target.toDouble());
    s.claimDaily(cfg, i);
  }
}
