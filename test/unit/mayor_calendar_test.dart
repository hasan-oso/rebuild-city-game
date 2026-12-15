import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/mayor_calendar.dart';
import 'package:omranha/game/retention_reward.dart';

void main() {
  final cfg = CalendarConfig.fromString(File('assets/config/mayor_calendar.json').readAsStringSync());

  test('config: 7 rising days, big day 7, 4 chests on 7/14/21/28, caps sane', () {
    expect(cfg.week.length, 7);
    for (var i = 1; i < 7; i++) {
      expect(cfg.week[i].reward.coinMinutes, greaterThanOrEqualTo(cfg.week[i - 1].reward.coinMinutes));
    }
    expect(cfg.week[6].reward.coinMinutes, greaterThan(cfg.week[5].reward.coinMinutes));
    expect(cfg.week[6].reward.stars, greaterThan(0));
    expect([for (final c in cfg.chests) c.day], [7, 14, 21, 28]);
    expect(cfg.trackLength, 28);
    expect(cfg.chests.last.reward.gems, greaterThan(cfg.chests.first.reward.gems));
  });

  test('consecutive days: cells 1..7 then repeat, freeze earned on day 7 (capped), chests auto-open', () {
    final s = CalendarState();
    final cells = <int>[];
    var chests = 0;
    var freezeEarned = 0;
    for (var d = 100; d < 128; d++) {
      final c = s.claim(cfg, d)!;
      cells.add(c.weekDay);
      chests += c.chests.length;
      if (c.freezeEarned) freezeEarned++;
      expect(c.usedFreezes, 0);
      expect(c.droppedSteps, 0);
      expect(c.cycleCompleted, d == 127);
    }
    expect(cells.sublist(0, 8), [1, 2, 3, 4, 5, 6, 7, 1]);
    expect(chests, 4);
    expect(freezeEarned, 2, reason: 'capped by maxFreezes = 2 even though 4 weeks were done');
    expect(s.freezes, 2);
    expect(s.streak, 28);
    expect(s.trackDays, 0);
    expect(s.cycles, 1);
  });

  test('cannot claim twice a day; a clock moved backwards never claims or corrupts', () {
    final s = CalendarState();
    expect(s.claim(cfg, 50), isNotNull);
    expect(s.claim(cfg, 50), isNull);
    expect(s.canClaim(50), isFalse);
    expect(s.claim(cfg, 40), isNull);
    expect(s.missedDays(40), 0);
    expect(s.canRepairWithAd(cfg, 40), isFalse);
    expect(s.streak, 1);
    expect(s.lastClaimDay, 50);
    expect(s.claim(cfg, 51), isNotNull);
    expect(s.streak, 2);
  });

  test('a freeze covers a missed day: streak keeps rising and the freeze is spent', () {
    final s = CalendarState();
    for (var d = 0; d < 7; d++) {
      s.claim(cfg, d);
    }
    expect(s.freezes, 1);
    final c = s.claim(cfg, 8)!; // day 7 missed
    expect(c.usedFreezes, 1);
    expect(c.droppedSteps, 0);
    expect(s.streak, 8);
    expect(s.freezes, 0);
    expect(c.weekDay, 1);
  });

  test('no freeze: the streak drops one step per missed day, never to zero from a single miss', () {
    final s = CalendarState();
    for (var d = 0; d < 5; d++) {
      s.claim(cfg, d);
    }
    expect(s.freezes, 0);
    final c = s.claim(cfg, 6)!; // one missed day
    expect(c.droppedSteps, 1);
    expect(s.streak, 5); // 5 -> 4 -> claim -> 5
    expect(c.weekDay, 5);
    expect(s.totalClaims, 6);
  });

  test('long absence: the drop is capped and the streak is at least one claim', () {
    final s = CalendarState();
    for (var d = 0; d < 20; d++) {
      s.claim(cfg, d);
    }
    final before = s.streak;
    final c = s.claim(cfg, 20 + 400)!;
    expect(c.droppedSteps, cfg.maxDropPerLapse);
    expect(s.streak, before - cfg.maxDropPerLapse + 1);
    final fresh = CalendarState();
    fresh.claim(cfg, 1);
    fresh.claim(cfg, 900);
    expect(fresh.streak, 1);
  });

  test('chest opens on the 7th track day even after misses (track days never reset by a miss)', () {
    final s = CalendarState();
    var opened = 0;
    for (final d in [0, 1, 2, 5, 9, 10, 20]) {
      opened += s.claim(cfg, d)!.chests.length;
    }
    expect(s.totalClaims, 7);
    expect(opened, 1);
    expect(s.trackDays, 7);
  });

  test('repair with ad: only for 1..2 uncovered days, once per cooldown, keeps the streak', () {
    final s = CalendarState();
    for (var d = 0; d < 5; d++) {
      s.claim(cfg, d);
    }
    expect(s.canRepairWithAd(cfg, 5), isFalse, reason: 'nothing missed');
    expect(s.canRepairWithAd(cfg, 6), isTrue);
    expect(s.canRepairWithAd(cfg, 7), isTrue); // 2 days missed
    expect(s.canRepairWithAd(cfg, 8), isFalse); // 3 uncovered > 2
    expect(s.repair(cfg, 6), isTrue);
    expect(s.streak, 5);
    final c = s.claim(cfg, 6)!;
    expect(c.droppedSteps, 0);
    expect(s.streak, 6);
    // a second lapse within the cooldown cannot be repaired
    expect(s.canRepairWithAd(cfg, 8), isFalse);
    expect(s.repair(cfg, 8), isFalse);
    // after the cooldown it can again
    expect(s.canRepairWithAd(cfg, 6 + cfg.repairCooldownDays + 2), isFalse, reason: 'gap too long by then');
    expect(s.totalRepairs, 1);
  });

  test('repair is not possible after claiming, on the first day ever, or when the clock is back', () {
    final s = CalendarState();
    expect(s.canRepairWithAd(cfg, 10), isFalse);
    s.claim(cfg, 10);
    expect(s.canRepairWithAd(cfg, 10), isFalse);
    expect(s.repair(cfg, 10), isFalse);
    expect(s.canRepairWithAd(cfg, 3), isFalse);
  });

  test('cooldown ends: a later lapse can be repaired again', () {
    final s = CalendarState();
    for (var d = 0; d < 3; d++) {
      s.claim(cfg, d);
    }
    expect(s.repair(cfg, 4), isTrue);
    s.claim(cfg, 4);
    for (var d = 5; d <= 12; d++) {
      s.claim(cfg, d);
    }
    s.freezes = 0; // the day-7 freeze would cover the miss, take it away to test the repair only
    expect(s.canRepairWithAd(cfg, 14), isTrue);
    expect(s.canRepairWithAd(cfg, 4 + cfg.repairCooldownDays - 1), isFalse);
  });

  test('freezes cover part of a gap, the ad repair covers the rest', () {
    final s = CalendarState();
    for (var d = 0; d < 7; d++) {
      s.claim(cfg, d);
    }
    expect(s.freezes, 1);
    // days 7, 8 and 9 missed, claim on 10: the freeze covers one, two stay uncovered
    expect(s.uncoveredDays(10), 2);
    expect(s.canRepairWithAd(cfg, 10), isTrue);
    expect(s.repair(cfg, 10), isTrue);
    final c = s.claim(cfg, 10)!;
    expect(c.droppedSteps, 0);
    expect(s.streak, 8);
  });

  test('ad doubling is honoured only on flagged days, and only coins and gems double', () {
    final s = CalendarState();
    final c1 = s.claim(cfg, 1, adDoubled: true)!; // day 1 not flagged
    expect(c1.doubled, isFalse);
    expect(c1.dayReward, cfg.week[0].reward);
    final c2 = s.claim(cfg, 2, adDoubled: true)!; // day 2 flagged
    expect(c2.doubled, isTrue);
    expect(c2.dayReward.coinMinutes, cfg.week[1].reward.coinMinutes * 2);
    expect(c2.dayReward.gems, cfg.week[1].reward.gems * 2);
    final s2 = CalendarState();
    for (var d = 0; d < 6; d++) {
      s2.claim(cfg, d);
    }
    final c7 = s2.claim(cfg, 6, adDoubled: true)!;
    expect(c7.weekDay, 7);
    expect(c7.dayReward.stars, cfg.week[6].reward.stars, reason: 'stars are never doubled');
  });

  test('reward scaling: minutes of income, floor for tiny income, no NaN or negative', () {
    const r = RetReward(coinMinutes: 10);
    expect(r.coins(100), 10 * 60 * 100);
    expect(r.coins(0.0001, minCoins: cfg.minCoins), cfg.minCoins);
    expect(r.coins(-5), 0);
    expect(r.coins(double.nan), 0);
    expect(r.coins(double.infinity), 0);
    expect(const RetReward(gems: 3).coins(100, minCoins: 300), 0);
    expect(r.coins(1e12), 6e14, reason: 'scales with a late city');
  });

  test('claim total = day reward + chests', () {
    final s = CalendarState();
    for (var d = 0; d < 6; d++) {
      s.claim(cfg, d);
    }
    final c = s.claim(cfg, 6)!;
    expect(c.chests.length, 1);
    expect(c.total.coinMinutes, cfg.week[6].reward.coinMinutes + cfg.chests.first.reward.coinMinutes);
    expect(c.total.gems, cfg.week[6].reward.gems + cfg.chests.first.reward.gems);
    expect(c.total.stars, cfg.week[6].reward.stars + cfg.chests.first.reward.stars);
  });

  test('status helpers show the drop before claiming', () {
    final s = CalendarState();
    for (var d = 0; d < 4; d++) {
      s.claim(cfg, d);
    }
    expect(s.streakAfterMisses(cfg, 4), 4);
    expect(s.nextWeekDay(cfg, 4), 5);
    expect(s.streakAfterMisses(cfg, 6), 2);
    expect(s.nextWeekDay(cfg, 6), 3);
  });

  test('save round trip, tolerant of garbage and missing fields', () {
    final s = CalendarState();
    for (var d = 0; d < 9; d++) {
      s.claim(cfg, d);
    }
    s.repair(cfg, 12);
    final back = CalendarState.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(back.toJson(), s.toJson());
    for (final bad in [
      null,
      5,
      'x',
      <String, dynamic>{},
      {'st': 'a', 'lc': null, 'fz': -3, 'td': 1e30, 'cy': double.nan},
    ]) {
      final x = CalendarState.fromJson(bad);
      expect(x.streak, greaterThanOrEqualTo(0));
      expect(x.freezes, inInclusiveRange(0, 10));
      expect(x.trackDays, lessThanOrEqualTo(1000));
      expect(x.claim(cfg, 1000), isNotNull);
    }
    expect(CalendarState.fromJson({'st': 4}).bestStreak, 4);
  });

  test('config is strict about the week and skips bad chests', () {
    expect(() => CalendarConfig.fromJson({'week': []}), throwsFormatException);
    final c = CalendarConfig.fromJson({
      'week': [
        for (var i = 0; i < 7; i++) {'coinMinutes': i},
      ],
      'chests': [
        {'day': 99, 'gems': 1},
        {'day': 7, 'gems': 1},
        5,
      ],
    });
    expect(c.chests.length, 1);
    expect(c.maxFreezes, 2);
  });
}
