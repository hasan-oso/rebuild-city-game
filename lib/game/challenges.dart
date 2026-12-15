import 'dart:convert';

import 'weekly_sprint.dart';

/// Daily and weekly challenges (REWORK_PLAN 3.6), made without a server: everything is generated from a day or
/// week NUMBER and a seed, so the same inputs always give the same challenges. Pure logic: the caller passes the
/// day number (see [dayNumberOf]), the seed, the player tier and the progress events.
///
/// Numbers live in `assets/config/challenges.json`. Strings: `challengeDaily_<templateId>` (with the target as a
/// placeholder), `challengeWeekly_<templateId>`, `challengeModifier_<key>`, `decor_<id>_name`.

/// Small deterministic generator (SplitMix32 style, only 32-bit arithmetic): same seed, same sequence, on every device.
class SeededRng {
  SeededRng(int seed) : _s = seed & 0xFFFFFFFF;
  int _s;

  /// Mixes several ints into one seed.
  factory SeededRng.mix(int a, int b, [int c = 0]) {
    var h = 0x9E3779B1;
    for (final v in [a, b, c]) {
      h = ((h ^ (v & 0xFFFFFFFF)) * 0x85EBCA6B) & 0xFFFFFFFF;
      h = (h ^ (h >> 15)) & 0xFFFFFFFF;
    }
    return SeededRng(h);
  }

  int nextInt(int max) {
    _s = (_s + 0x9E3779B9) & 0xFFFFFFFF;
    var z = _s;
    z = ((z ^ (z >> 16)) * 0x85EBCA6B) & 0xFFFFFFFF;
    z = ((z ^ (z >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF;
    z = (z ^ (z >> 16)) & 0xFFFFFFFF;
    return max <= 1 ? 0 : z % max;
  }
}

/// Days since 1970-01-01 of a calendar date (pure integer arithmetic, no DateTime, no time zone).
int dayNumberOf(int year, int month, int day) {
  final y = month <= 2 ? year - 1 : year;
  final era = (y >= 0 ? y : y - 399) ~/ 400;
  final yoe = y - era * 400;
  final mp = (month + 9) % 12;
  final doy = (153 * mp + 2) ~/ 5 + day - 1;
  final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
  return era * 146097 + doe - 719468;
}

/// Weeks start on Monday (1970-01-01 was a Thursday).
int weekNumberOf(int dayNumber) => (dayNumber + 3) ~/ 7;

class Reward {
  const Reward(this.kind, this.amount, [this.id = '']);

  /// `gems`, `coin_hours` (the engine converts to coins with the current income) or `decor`.
  final String kind;
  final int amount;
  final String id;

  Map<String, dynamic> toJson() => {'k': kind, 'a': amount, if (id.isNotEmpty) 'i': id};
  factory Reward.fromJson(Map<String, dynamic> j) =>
      Reward(j['k'] as String, ((j['a'] ?? 0) as num).toInt(), (j['i'] as String?) ?? '');

  @override
  bool operator ==(Object other) => other is Reward && other.kind == kind && other.amount == amount && other.id == id;
  @override
  int get hashCode => Object.hash(kind, amount, id);
}

class DailyTemplate {
  const DailyTemplate({
    required this.id,
    required this.category,
    required this.metric,
    required this.base,
    required this.perTier,
    required this.isMax,
    required this.reward,
  });
  final String id;
  final String category;
  final String metric;
  final double base;
  final double perTier;

  /// true: progress is the best value seen (e.g. satisfaction reached); false: progress adds up.
  final bool isMax;
  final Reward reward;

  String get textKey => 'challengeDaily_$id';
}

class WeeklyTemplate {
  const WeeklyTemplate({
    required this.id,
    required this.plots,
    required this.startCoinsFactor,
    required this.forbidden,
    required this.goalMetric,
    required this.goalTarget,
    required this.timeLimitSec,
    required this.starSeconds,
    required this.modifier,
  });
  final String id;
  final int plots;

  /// Start money as a multiple of the cost of the first stage-1 building (the engine maps it).
  final double startCoinsFactor;
  final List<String> forbidden;
  final String goalMetric;
  final double goalTarget;
  final int timeLimitSec;

  /// Finish within these seconds for 1, 2, 3 stars (descending).
  final List<int> starSeconds;
  final String modifier;

  String get textKey => 'challengeWeekly_$id';
}

class ChallengeConfig {
  ChallengeConfig._(this.daily, this.weekly, this.dailyCount, this.streakBonus, this.growthCap, this.decorPool,
      this.gemsByStars, this.decorMinStars);

  factory ChallengeConfig.fromJson(Map<String, dynamic> j) {
    final d = j['daily'] as Map<String, dynamic>;
    final w = j['weekly'] as Map<String, dynamic>;
    final sp = j['sprint'];
    final cfg = ChallengeConfig._(
      [
        for (final t in (j['templates'] as List))
          DailyTemplate(
            id: (t as Map<String, dynamic>)['id'] as String,
            category: t['category'] as String,
            metric: t['metric'] as String,
            base: (t['base'] as num).toDouble(),
            perTier: (t['perTier'] as num).toDouble(),
            isMax: t['mode'] == 'max',
            reward: Reward(t['reward']['kind'] as String, (t['reward']['amount'] as num).toInt()),
          ),
      ],
      [
        for (final t in (w['templates'] as List))
          WeeklyTemplate(
            id: (t as Map<String, dynamic>)['id'] as String,
            plots: (t['plots'] as num).toInt(),
            startCoinsFactor: (t['startCoinsFactor'] as num).toDouble(),
            forbidden: [for (final f in (t['forbidden'] as List)) f as String],
            goalMetric: t['goal']['metric'] as String,
            goalTarget: (t['goal']['target'] as num).toDouble(),
            timeLimitSec: (t['timeLimitSec'] as num).toInt(),
            starSeconds: [for (final s in (t['starSeconds'] as List)) (s as num).toInt()],
            modifier: t['modifier'] as String,
          ),
      ],
      (d['count'] as num).toInt(),
      {
        for (final e in (d['streakBonus'] as Map<String, dynamic>).entries)
          int.parse(e.key): Reward(e.value['kind'] as String, (e.value['amount'] as num).toInt()),
      },
      ((d['perTierGrowthCap'] ?? 4) as num).toDouble(),
      [for (final x in (w['decorPool'] as List)) x as String],
      {for (final e in (w['gemsByStars'] as Map<String, dynamic>).entries) int.parse(e.key): (e.value as num).toInt()},
      ((w['decorMinStars'] ?? 2) as num).toInt(),
    );
    final dc = j['decor'];
    if (dc is Map<String, dynamic>) {
      cfg.decorBaseSlots = ((dc['baseSlots'] ?? 1) as num).toInt();
      cfg.decorSatisfactionPctEach = ((dc['satisfactionPctEach'] ?? 0) as num).toDouble();
    }
    if (sp is Map<String, dynamic>) {
      for (final e in sp.entries) {
        if (e.value is Map<String, dynamic>) cfg.sprint[e.key] = SprintRule.fromJson(e.value as Map<String, dynamic>);
      }
    }
    return cfg;
  }

  factory ChallengeConfig.fromString(String s) => ChallengeConfig.fromJson(json.decode(s) as Map<String, dynamic>);

  /// Decor spots without the council and the satisfaction percent each shown piece adds (challenges.json `decor`).
  int decorBaseSlots = 1;
  double decorSatisfactionPctEach = 0;

  /// Weekly sprint rules by goal metric (the weekly challenge in the player's own city, see weekly_sprint.dart).
  final Map<String, SprintRule> sprint = {};
  final List<DailyTemplate> daily;
  final List<WeeklyTemplate> weekly;
  final int dailyCount;

  /// Streak length -> one-off bonus.
  final Map<int, Reward> streakBonus;

  /// Targets never grow beyond `1 + growthCap` times the base.
  final double growthCap;
  final List<String> decorPool;
  final Map<int, int> gemsByStars;
  final int decorMinStars;

  DailyTemplate? dailyTemplate(String id) {
    for (final t in daily) {
      if (t.id == id) return t;
    }
    return null;
  }

  WeeklyTemplate? weeklyTemplate(String id) {
    for (final t in weekly) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// [dailyCount] challenges for one day. Deterministic in (day, seed); always from different categories when the
  /// config has enough categories; the same player tier gives the same targets.
  List<DailyChallenge> generateDaily({required int dayNumber, required int seed, required int tier, int extraSlots = 0}) {
    final rng = SeededRng.mix(seed, dayNumber, 1);
    final pool = List<DailyTemplate>.of(daily);
    final out = <DailyChallenge>[];
    final usedCat = <String>{};
    final t = tier < 1 ? 1 : tier;
    while (out.length < dailyCount + extraSlots && pool.isNotEmpty) {
      final i = rng.nextInt(pool.length);
      final tpl = pool[i];
      if (usedCat.contains(tpl.category) && pool.any((p) => !usedCat.contains(p.category))) {
        pool.removeAt(i);
        continue;
      }
      pool.removeAt(i);
      usedCat.add(tpl.category);
      var factor = 1 + tpl.perTier * (t - 1);
      if (factor > 1 + growthCap) factor = 1 + growthCap;
      final target = tpl.isMax ? tpl.base.round() : (tpl.base * factor).round().clamp(1, 1 << 30);
      out.add(DailyChallenge(templateId: tpl.id, target: target, reward: tpl.reward));
    }
    return out;
  }

  /// The challenge city of a week. Deterministic in (week, seed).
  WeeklyChallenge generateWeekly({required int weekNumber, required int seed}) {
    final rng = SeededRng.mix(seed, weekNumber, 2);
    // Stride through the templates so consecutive weeks never repeat a city; the seed only shifts the start.
    final stride = weekly.length % 3 == 0 ? 1 : 3;
    final idx = (weekNumber * stride + (seed & 0xFFFF)) % weekly.length;
    final tpl = weekly[idx];
    final decor = decorPool.isEmpty ? '' : decorPool[rng.nextInt(decorPool.length)];
    return WeeklyChallenge(
      weekNumber: weekNumber,
      templateId: tpl.id,
      mapSeed: SeededRng.mix(seed, weekNumber, 3).nextInt(0x7FFFFFFF),
      decorReward: decor,
    );
  }
}

class DailyChallenge {
  DailyChallenge({required this.templateId, required this.target, required this.reward});
  final String templateId;
  final int target;
  final Reward reward;
  double progress = 0;
  bool claimed = false;

  bool get done => progress >= target;

  Map<String, dynamic> toJson() => {'t': templateId, 'n': target, 'r': reward.toJson(), 'p': progress, 'c': claimed};
  factory DailyChallenge.fromJson(Map<String, dynamic> j) {
    final c = DailyChallenge(
      templateId: j['t'] as String,
      target: ((j['n'] ?? 1) as num).toInt(),
      reward: Reward.fromJson((j['r'] as Map).cast<String, dynamic>()),
    );
    c.progress = ((j['p'] ?? 0) as num).toDouble();
    c.claimed = j['c'] == true;
    return c;
  }
}

class WeeklyChallenge {
  WeeklyChallenge({required this.weekNumber, required this.templateId, required this.mapSeed, required this.decorReward});
  final int weekNumber;
  final String templateId;

  /// Seed for the engine's parcel / terrain generator of this week's mini city.
  final int mapSeed;
  final String decorReward;

  /// Best result this week: stars 0..3 (0 = not won yet) and the winning time.
  int bestStars = 0;
  int bestSeconds = 0;

  /// Stars whose reward was already paid (so a better run pays only the difference).
  int paidStars = 0;
  bool decorClaimed = false;

  Map<String, dynamic> toJson() => {
        'w': weekNumber,
        't': templateId,
        'ms': mapSeed,
        'd': decorReward,
        'bs': bestStars,
        'bt': bestSeconds,
        'ps': paidStars,
        'dc': decorClaimed,
      };
  factory WeeklyChallenge.fromJson(Map<String, dynamic> j) {
    final w = WeeklyChallenge(
      weekNumber: ((j['w'] ?? 0) as num).toInt(),
      templateId: j['t'] as String,
      mapSeed: ((j['ms'] ?? 0) as num).toInt(),
      decorReward: (j['d'] as String?) ?? '',
    );
    w.bestStars = ((j['bs'] ?? 0) as num).toInt();
    w.bestSeconds = ((j['bt'] ?? 0) as num).toInt();
    w.paidStars = ((j['ps'] ?? 0) as num).toInt();
    w.decorClaimed = j['dc'] == true;
    return w;
  }
}

/// What a weekly run paid.
class WeeklyPayout {
  const WeeklyPayout({required this.stars, required this.gems, required this.decor});
  final int stars;
  final int gems;
  final String decor;
}

class ChallengeState {
  ChallengeState();

  int lastDay = 0;
  List<DailyChallenge> daily = [];
  int streak = 0;
  int bestStreak = 0;

  /// Last day on which all dailies were claimed (for the streak).
  int lastCompleteDay = 0;
  final Set<int> streakBonusesPaid = {};
  WeeklyChallenge? weekly;
  int totalDailyDone = 0;

  /// Rolls to [dayNumber] when it is newer than the last seen day (an older value, a moved-back clock, changes
  /// nothing). Returns true when new challenges were generated. A missed day resets the streak.
  bool refresh(
    ChallengeConfig cfg, {
    required int dayNumber,
    required int seed,
    required int tier,
    int extraSlots = 0,
  }) {
    var changed = false;
    if (dayNumber > lastDay || daily.isEmpty) {
      if (dayNumber < lastDay) return false;
      if (lastCompleteDay != 0 && dayNumber - lastCompleteDay > 1) {
        streak = 0;
        streakBonusesPaid.clear();
      }
      daily = cfg.generateDaily(dayNumber: dayNumber, seed: seed, tier: tier, extraSlots: extraSlots);
      lastDay = dayNumber;
      changed = true;
    }
    final wk = weekNumberOf(dayNumber);
    if (weekly == null || (wk > weekly!.weekNumber)) {
      weekly = cfg.generateWeekly(weekNumber: wk, seed: seed);
      changed = true;
    }
    return changed;
  }

  /// Reports a game event. Sum metrics add [amount]; max metrics keep the best value.
  void report(ChallengeConfig cfg, String metric, double amount) {
    if (amount <= 0) return;
    for (final c in daily) {
      if (c.claimed) continue;
      final t = cfg.dailyTemplate(c.templateId);
      if (t == null || t.metric != metric) continue;
      if (t.isMax) {
        if (amount > c.progress) c.progress = amount;
      } else {
        c.progress += amount;
      }
    }
  }

  /// Claims a finished daily challenge. Returns its reward (scaled by [rewardPct], the council key
  /// `challenge_reward_pct`), or null. Completing the last one of the day extends the streak.
  Reward? claimDaily(ChallengeConfig cfg, int index, {double rewardPct = 0}) {
    if (index < 0 || index >= daily.length) return null;
    final c = daily[index];
    if (!c.done || c.claimed) return null;
    c.claimed = true;
    totalDailyDone++;
    if (daily.every((x) => x.claimed) && lastCompleteDay != lastDay) {
      streak = (lastCompleteDay != 0 && lastDay - lastCompleteDay == 1) ? streak + 1 : 1;
      lastCompleteDay = lastDay;
      if (streak > bestStreak) bestStreak = streak;
    }
    final scaled = (c.reward.amount * (1 + rewardPct / 100.0)).round();
    return Reward(c.reward.kind, scaled < 1 ? 1 : scaled, c.reward.id);
  }

  /// One-off bonus for the current streak length when a milestone was reached and not paid yet.
  Reward? claimStreakBonus(ChallengeConfig cfg) {
    final r = cfg.streakBonus[streak];
    if (r == null || streakBonusesPaid.contains(streak) || lastCompleteDay != lastDay) return null;
    streakBonusesPaid.add(streak);
    return r;
  }

  /// Stars of a weekly run: 0 when the goal was not met or time ran out; otherwise by the time thresholds.
  static int weeklyStars(WeeklyTemplate t, {required bool goalMet, required int seconds}) {
    if (!goalMet || seconds > t.timeLimitSec) return 0;
    var stars = 0;
    for (final limit in t.starSeconds) {
      if (seconds <= limit) stars++;
    }
    return stars > 3 ? 3 : stars;
  }

  /// Records a weekly run and returns the payout for the NEW stars only (gems by star step; the week's decor item
  /// once at [ChallengeConfig.decorMinStars]). Null when there is no weekly or nothing improved.
  WeeklyPayout? submitWeekly(ChallengeConfig cfg, {required bool goalMet, required int seconds}) {
    final w = weekly;
    if (w == null) return null;
    final t = cfg.weeklyTemplate(w.templateId);
    if (t == null) return null;
    final stars = weeklyStars(t, goalMet: goalMet, seconds: seconds);
    if (stars > w.bestStars || (stars == w.bestStars && stars > 0 && seconds < w.bestSeconds)) {
      w.bestStars = stars;
      w.bestSeconds = seconds;
    }
    if (stars <= w.paidStars) return null;
    var gems = 0;
    for (var s = w.paidStars + 1; s <= stars; s++) {
      gems += cfg.gemsByStars[s] ?? 0;
    }
    w.paidStars = stars;
    var decor = '';
    if (!w.decorClaimed && stars >= cfg.decorMinStars) {
      w.decorClaimed = true;
      decor = w.decorReward;
    }
    return WeeklyPayout(stars: stars, gems: gems, decor: decor);
  }

  Map<String, dynamic> toJson() => {
        'ld': lastDay,
        'd': [for (final c in daily) c.toJson()],
        'st': streak,
        'bst': bestStreak,
        'lc': lastCompleteDay,
        'sp': streakBonusesPaid.toList()..sort(),
        if (weekly != null) 'wk': weekly!.toJson(),
        'td': totalDailyDone,
      };

  factory ChallengeState.fromJson(Map<String, dynamic>? j) {
    final s = ChallengeState();
    if (j == null) return s;
    s.lastDay = ((j['ld'] ?? 0) as num).toInt();
    s.daily = [for (final c in (j['d'] as List? ?? const [])) DailyChallenge.fromJson((c as Map).cast<String, dynamic>())];
    s.streak = ((j['st'] ?? 0) as num).toInt();
    s.bestStreak = ((j['bst'] ?? 0) as num).toInt();
    s.lastCompleteDay = ((j['lc'] ?? 0) as num).toInt();
    for (final x in (j['sp'] as List? ?? const [])) {
      s.streakBonusesPaid.add((x as num).toInt());
    }
    if (j['wk'] != null) s.weekly = WeeklyChallenge.fromJson((j['wk'] as Map).cast<String, dynamic>());
    s.totalDailyDone = ((j['td'] ?? 0) as num).toInt();
    return s;
  }
}
