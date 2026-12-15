import 'dart:convert';

import 'retention_reward.dart';

/// Mayor's calendar (REWORK_PLAN 8, "a reason to come back tomorrow"): a 7-day repeating login calendar with rising
/// rewards and a big day-7 prize, plus a 28-day track with 4 milestone chests. Pure logic: the caller passes the DAY
/// NUMBER (see `dayNumberOf` in challenges.dart); no clock, no randomness, no ad code.
///
/// A missed day never resets to zero: a stored freeze covers it, otherwise the streak drops one step per uncovered
/// missed day (at most `maxDropPerLapse` steps per absence). One optional rewarded ad can repair the lapse
/// (`canRepairWithAd` / `repair`), once per `repairCooldownDays`.
///
/// Numbers live in `assets/config/mayor_calendar.json`. Strings: see docs/r8-retention.md.

class CalendarDayDef {
  const CalendarDayDef({required this.reward, required this.adDouble});
  final RetReward reward;

  /// The claim screen may offer "double with an ad" for this day (the module only flags it).
  final bool adDouble;
}

class CalendarChestDef {
  const CalendarChestDef({required this.day, required this.reward});

  /// Track day (1..trackLength) that opens the chest.
  final int day;
  final RetReward reward;
}

class CalendarConfig {
  CalendarConfig._(this.week, this.chests, this.trackLength, this.maxFreezes, this.maxDropPerLapse,
      this.repairCooldownDays, this.repairMaxMissed, this.minCoins);

  factory CalendarConfig.fromJson(Map<String, dynamic> j) {
    final days = <CalendarDayDef>[];
    for (final d in (j['week'] as List? ?? const [])) {
      if (d is! Map) continue;
      days.add(CalendarDayDef(reward: retRewardFromConfig(d), adDouble: d['adDouble'] == true));
    }
    if (days.length != 7) throw const FormatException('mayor_calendar: week needs exactly 7 days');
    final track = retInt(j['trackLength'], 28).clamp(7, 365);
    final chests = <CalendarChestDef>[];
    for (final c in (j['chests'] as List? ?? const [])) {
      if (c is! Map) continue;
      final day = retInt(c['day']);
      if (day < 1 || day > track) continue;
      chests.add(CalendarChestDef(day: day, reward: retRewardFromConfig(c)));
    }
    chests.sort((a, b) => a.day.compareTo(b.day));
    return CalendarConfig._(
      days,
      chests,
      track,
      retInt(j['maxFreezes'], 2).clamp(0, 10),
      retInt(j['maxDropPerLapse'], 3).clamp(0, 1000),
      retInt(j['repairCooldownDays'], 7).clamp(1, 365),
      retInt(j['repairMaxMissed'], 2).clamp(1, 30),
      retDouble(j['minCoins'], 0),
    );
  }

  factory CalendarConfig.fromString(String s) => CalendarConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);

  final List<CalendarDayDef> week;
  final List<CalendarChestDef> chests;
  final int trackLength;

  /// Stored freezes (one is earned each time day 7 of the week is claimed).
  final int maxFreezes;

  /// Most streak steps one absence can cost.
  final int maxDropPerLapse;
  final int repairCooldownDays;

  /// An ad repair only covers a lapse of up to this many uncovered missed days.
  final int repairMaxMissed;
  final double minCoins;
}

/// What a claim gave.
class CalendarClaim {
  const CalendarClaim({
    required this.weekDay,
    required this.streak,
    required this.dayReward,
    required this.chests,
    required this.usedFreezes,
    required this.droppedSteps,
    required this.freezeEarned,
    required this.doubled,
    required this.cycleCompleted,
  });

  /// 1..7, the calendar cell that was claimed.
  final int weekDay;
  final int streak;
  final RetReward dayReward;

  /// Chests opened by this claim (track milestones), already NOT included in [dayReward].
  final List<CalendarChestDef> chests;
  final int usedFreezes;
  final int droppedSteps;
  final bool freezeEarned;
  final bool doubled;
  final bool cycleCompleted;

  RetReward get total => chests.fold(dayReward, (a, c) => a + c.reward);
}

class CalendarState {
  CalendarState();

  factory CalendarState.fromJson(Object? j) {
    final s = CalendarState();
    if (j is! Map) return s;
    s.streak = retInt(j['st']).clamp(0, 1000000);
    s.bestStreak = retInt(j['bs']).clamp(s.streak, 1000000);
    s.lastClaimDay = retInt(j['lc'], -1);
    s.freezes = retInt(j['fz']).clamp(0, 10);
    s.trackDays = retInt(j['td']).clamp(0, 1000);
    s.cycles = retInt(j['cy']).clamp(0, 1000000);
    s.lastRepairDay = retInt(j['lr'], -1000000);
    s.totalClaims = retInt(j['tc']).clamp(0, 1000000);
    s.totalRepairs = retInt(j['tr']).clamp(0, 1000000);
    return s;
  }

  /// Current streak (claimed days with misses already applied; 0 = never claimed).
  int streak = 0;
  int bestStreak = 0;

  /// Day number of the last claim; -1 = never.
  int lastClaimDay = -1;
  int freezes = 0;

  /// Days claimed in the current 28-day track (0..trackLength-1).
  int trackDays = 0;
  int cycles = 0;
  int lastRepairDay = -1000000;
  int totalClaims = 0;
  int totalRepairs = 0;

  /// Today's claim is open. A clock moved backwards (today <= last claim) never opens it.
  bool canClaim(int today) => today > lastClaimDay;

  /// Missed days since the last claim (0 on the first day ever, or on a clock moved backwards).
  int missedDays(int today) {
    if (lastClaimDay < 0 || today <= lastClaimDay) return 0;
    return today - lastClaimDay - 1;
  }

  /// Missed days a freeze does not cover.
  int uncoveredDays(int today) {
    final m = missedDays(today);
    return m > freezes ? m - freezes : 0;
  }

  /// Streak value a claim made today would start from (shows "your streak will drop to N" before claiming).
  int streakAfterMisses(CalendarConfig cfg, int today) {
    final drop = uncoveredDays(today).clamp(0, cfg.maxDropPerLapse);
    final v = streak - drop;
    return v < 0 ? 0 : v;
  }

  /// The week cell (1..7) a claim today would fill.
  int nextWeekDay(CalendarConfig cfg, int today) => streakAfterMisses(cfg, today) % 7 + 1;

  bool canRepairWithAd(CalendarConfig cfg, int today) {
    if (lastClaimDay < 0 || !canClaim(today)) return false;
    final u = uncoveredDays(today);
    if (u < 1 || u > cfg.repairMaxMissed) return false;
    // a clock moved backwards since the last repair gives a negative gap: no repair until it is far enough forward
    return today - lastRepairDay >= cfg.repairCooldownDays;
  }

  /// Applies the ad repair: the uncovered missed days count as played, the streak and freezes stay untouched.
  /// The caller shows the rewarded ad FIRST and calls this only when the reward was earned.
  bool repair(CalendarConfig cfg, int today) {
    if (!canRepairWithAd(cfg, today)) return false;
    lastClaimDay = today - 1;
    // freezes that covered part of the gap are not spent (the whole gap is forgiven)
    lastRepairDay = today;
    totalRepairs++;
    return true;
  }

  /// Claims today. [adDoubled]: the player earned the optional ad; only honoured on days flagged `adDouble`.
  /// Returns null when nothing can be claimed (already claimed today, or the clock moved backwards).
  CalendarClaim? claim(CalendarConfig cfg, int today, {bool adDoubled = false}) {
    if (!canClaim(today)) return null;
    final missed = missedDays(today);
    final used = missed < freezes ? missed : freezes;
    freezes -= used;
    final uncovered = missed - used;
    final drop = uncovered.clamp(0, cfg.maxDropPerLapse);
    streak = streak - drop < 0 ? 0 : streak - drop;
    streak++;
    if (streak > bestStreak) bestStreak = streak;
    lastClaimDay = today;
    totalClaims++;
    trackDays++;

    final cell = (streak - 1) % 7;
    final def = cfg.week[cell];
    final doubled = adDoubled && def.adDouble;
    final reward = doubled ? def.reward.doubled() : def.reward;

    var freezeEarned = false;
    if (cell == 6 && freezes < cfg.maxFreezes) {
      freezes++;
      freezeEarned = true;
    }

    final chests = [for (final c in cfg.chests) if (c.day == trackDays) c];
    var cycleDone = false;
    if (trackDays >= cfg.trackLength) {
      trackDays = 0;
      cycles++;
      cycleDone = true;
    }
    return CalendarClaim(
      weekDay: cell + 1,
      streak: streak,
      dayReward: reward,
      chests: chests,
      usedFreezes: used,
      droppedSteps: drop,
      freezeEarned: freezeEarned,
      doubled: doubled,
      cycleCompleted: cycleDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'st': streak,
        'bs': bestStreak,
        'lc': lastClaimDay,
        'fz': freezes,
        'td': trackDays,
        'cy': cycles,
        'lr': lastRepairDay,
        'tc': totalClaims,
        'tr': totalRepairs,
      };
}
