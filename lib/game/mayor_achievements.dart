import 'dart:convert';

import 'retention_reward.dart';

/// Mayor achievements and the mayor rank ladder (REWORK_PLAN 8). 32 achievements with 3 tiers each (bronze, silver,
/// gold) over plain counters, a reward and rank points per tier, and 14 ranks with small PERMANENT perks.
///
/// The module consumes a plain `Map<String, num>` of counters so it does not depend on engine internals (the exact
/// keys are in docs/r8-retention.md and in [kMayorCounterKeys]). Pure logic: no clock, no randomness, no ad code.
/// Numbers live in `assets/config/mayor_achievements.json`. Strings: `mayorAch_<id>_name` / `_desc` (with `{target}`),
/// `mayorRank_<id>`.

/// Counter keys the engine must provide (missing = 0). Counters only go up for achievements: the highest value ever
/// seen is kept, so a counter that is reset by a new term (or a restored save) never takes a tier away.
const Set<String> kMayorCounterKeys = {
  'buildingsBuilt',
  'upgrades',
  'bubblesCollected',
  'disasters3Stars',
  'disastersSurvived',
  'citiesFinished',
  'landmarksBuilt',
  'challengeStreakBest',
  'dailyChallengesDone',
  'weeklyChallengesDone',
  'adjacencyBonuses',
  'termsServed',
  'satisfactionHeldMin',
  'maxPopulation',
  'starsEarned',
  'councilLevels',
  'vipServed',
  'goldCollected',
  'bestCombo',
  'playMinutes',
  'daysPlayed',
  'calendarStreakBest',
  'calendarClaims',
  'visitorsHelped',
  'problemsSolved',
  'districtsBought',
  'decorPlaced',
  'maxSatisfaction',
  'housesBuilt',
  'incomeDigits',
  'landmarkStages',
  'emergencyHelps',
};

Map<dynamic, dynamic> _map(Object? v) => v is Map ? v : const {};

class MayorTierDef {
  const MayorTierDef({required this.id, required this.reward, required this.points});
  final String id;
  final RetReward reward;
  final int points;
}

class MayorAchievementDef {
  const MayorAchievementDef({required this.id, required this.counter, required this.targets});
  final String id;
  final String counter;

  /// Counter value needed for tier 1, 2, 3 (strictly rising).
  final List<double> targets;

  String get nameKey => 'mayorAch_${id}_name';
  String get descKey => 'mayorAch_${id}_desc';
}

class MayorRankDef {
  const MayorRankDef({required this.id, required this.points});
  final String id;

  /// Total rank points needed.
  final int points;
  String get nameKey => 'mayorRank_$id';
}

/// The permanent perks of a rank.
class MayorPerks {
  const MayorPerks({this.incomePct = 0, this.extraDailySlots = 0, this.offlineHours = 0});

  /// Percent added to the income (the engine adds it to `metaEffect('income_pct')`, it is capped here).
  final double incomePct;

  /// Extra daily challenge slots.
  final int extraDailySlots;

  /// Extra hours of the offline income cap.
  final double offlineHours;
}

class MayorConfig {
  MayorConfig._(this.tiers, this.achievements, this.ranks, this.adDoubleFromTier, this._perks);

  factory MayorConfig.fromJson(Map<String, dynamic> j) {
    final tiers = <MayorTierDef>[
      for (final t in (j['tiers'] as List? ?? const []))
        if (t is Map)
          MayorTierDef(
            id: '${t['id']}',
            reward: retRewardFromConfig(t),
            points: retInt(t['points']).clamp(0, 100000),
          ),
    ];
    if (tiers.length != 3) throw const FormatException('mayor_achievements: exactly 3 tiers needed');
    final ach = <MayorAchievementDef>[];
    final seen = <String>{};
    for (final a in (j['achievements'] as List? ?? const [])) {
      if (a is! Map) continue;
      final id = '${a['id']}';
      final targets = [for (final t in (a['targets'] as List? ?? const [])) retDouble(t)];
      if (targets.length != 3 || !seen.add(id)) continue;
      ach.add(MayorAchievementDef(id: id, counter: '${a['counter']}', targets: targets));
    }
    final ranks = <MayorRankDef>[
      for (final r in (j['ranks'] as List? ?? const []))
        if (r is Map) MayorRankDef(id: '${r['id']}', points: retInt(r['points']).clamp(0, 10000000)),
    ]..sort((a, b) => a.points.compareTo(b.points));
    if (ranks.isEmpty) throw const FormatException('mayor_achievements: ranks needed');
    return MayorConfig._(
      tiers,
      ach,
      ranks,
      retInt(j['adDoubleFromTier'], 1).clamp(0, 3),
      (j['perks'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }

  factory MayorConfig.fromString(String s) => MayorConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);

  final List<MayorTierDef> tiers;
  final List<MayorAchievementDef> achievements;
  final List<MayorRankDef> ranks;

  /// Tier index (0 bronze, 1 silver, 2 gold) from which a claim may be doubled by an optional ad.
  final int adDoubleFromTier;
  final Map<String, dynamic> _perks;

  MayorAchievementDef? byId(String id) {
    for (final a in achievements) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Highest rank index whose threshold [points] reaches.
  int rankIndexFor(int points) {
    var r = 0;
    for (var i = 0; i < ranks.length; i++) {
      if (points >= ranks[i].points) r = i;
    }
    return r;
  }

  /// Points still needed for the next rank (0 at the top).
  int pointsToNextRank(int points) {
    final r = rankIndexFor(points);
    return r + 1 >= ranks.length ? 0 : ranks[r + 1].points - points;
  }

  MayorPerks perksFor(int rankIndex) {
    final r = rankIndex < 0 ? 0 : rankIndex;
    final per = retDouble(_perks['incomePctPerRank']);
    final cap = retDouble(_perks['incomePctCap'], 1e9);
    final slots = [for (final x in (_perks['extraDailySlotAtRanks'] as List? ?? const [])) retInt(x)];
    final off = [for (final x in (_perks['offlineHoursAtRanks'] as List? ?? const [])) retInt(x)];
    final offPer = retDouble(_perks['offlineHoursPerRank']);
    return MayorPerks(
      incomePct: (per * r).clamp(0, cap).toDouble(),
      extraDailySlots: slots.where((x) => x <= r).length,
      offlineHours: off.where((x) => x <= r).length * offPer,
    );
  }

  /// Every counter key the config reads.
  Set<String> get counterKeys => {for (final a in achievements) a.counter};
}

class MayorUnlock {
  const MayorUnlock(this.id, this.tier);
  final String id;

  /// 0 bronze, 1 silver, 2 gold.
  final int tier;
}

class MayorClaim {
  const MayorClaim({
    required this.id,
    required this.tier,
    required this.reward,
    required this.points,
    required this.doubled,
    required this.rankBefore,
    required this.rankAfter,
  });
  final String id;
  final int tier;
  final RetReward reward;
  final int points;
  final bool doubled;
  final int rankBefore;
  final int rankAfter;
  bool get rankUp => rankAfter > rankBefore;
}

class MayorState {
  MayorState();

  factory MayorState.fromJson(Object? j) {
    final s = MayorState();
    if (j is! Map) return s;
    for (final e in _map(j['r']).entries) {
      s.reached['${e.key}'] = retInt(e.value).clamp(0, 3);
    }
    for (final e in _map(j['c']).entries) {
      s.claimed['${e.key}'] = retInt(e.value).clamp(0, 3);
    }
    // a claimed tier is always a reached tier
    s.claimed.forEach((k, v) {
      if ((s.reached[k] ?? 0) < v) s.reached[k] = v;
    });
    s.points = retInt(j['p']).clamp(0, 100000000);
    s.best.addAll({
      for (final e in _map(j['b']).entries) '${e.key}': retDouble(e.value).clamp(0, 1e18).toDouble(),
    });
    return s;
  }

  /// Achievement id -> tiers reached (0..3).
  final Map<String, int> reached = {};

  /// Achievement id -> tiers claimed (0..3).
  final Map<String, int> claimed = {};

  /// Highest value ever seen per counter key.
  final Map<String, double> best = {};

  /// Rank points (added when a tier is CLAIMED).
  int points = 0;

  int rankIndex(MayorConfig cfg) => cfg.rankIndexFor(points);
  MayorPerks perks(MayorConfig cfg) => cfg.perksFor(rankIndex(cfg));

  /// Feeds the counters. Returns the tiers newly reached (nothing is paid yet: see [claim]). Counter values that are
  /// missing, negative, NaN or lower than before are ignored (the best value stays).
  List<MayorUnlock> update(MayorConfig cfg, Map<String, num> counters) {
    final out = <MayorUnlock>[];
    for (final k in cfg.counterKeys) {
      final raw = counters[k];
      if (raw == null || !raw.isFinite) continue;
      final v = raw.toDouble();
      if (v > (best[k] ?? 0)) best[k] = v;
    }
    for (final a in cfg.achievements) {
      final v = best[a.counter] ?? 0;
      var t = 0;
      while (t < 3 && v >= a.targets[t]) {
        t++;
      }
      final before = reached[a.id] ?? 0;
      if (t > before) {
        reached[a.id] = t;
        for (var i = before; i < t; i++) {
          out.add(MayorUnlock(a.id, i));
        }
      }
    }
    return out;
  }

  /// (current value, next target) of an achievement; the target is null when gold was reached.
  ({double value, double? target}) progress(MayorConfig cfg, String id) {
    final a = cfg.byId(id);
    if (a == null) return (value: 0, target: null);
    final v = best[a.counter] ?? 0;
    final t = reached[id] ?? 0;
    return (value: v, target: t >= 3 ? null : a.targets[t]);
  }

  /// Achievements with a reached but unclaimed tier.
  List<String> claimable(MayorConfig cfg) => [
        for (final a in cfg.achievements)
          if ((claimed[a.id] ?? 0) < (reached[a.id] ?? 0)) a.id,
      ];

  /// Claims the next reached tier of [id]. [adDoubled] (the optional ad was earned) only counts from
  /// `adDoubleFromTier`. Returns null when nothing is claimable.
  MayorClaim? claim(MayorConfig cfg, String id, {bool adDoubled = false}) {
    if (cfg.byId(id) == null) return null;
    final done = claimed[id] ?? 0;
    if (done >= (reached[id] ?? 0) || done >= 3) return null;
    final tier = cfg.tiers[done];
    final dbl = adDoubled && done >= cfg.adDoubleFromTier;
    final before = rankIndex(cfg);
    claimed[id] = done + 1;
    points += tier.points;
    return MayorClaim(
      id: id,
      tier: done,
      reward: dbl ? tier.reward.doubled() : tier.reward,
      points: tier.points,
      doubled: dbl,
      rankBefore: before,
      rankAfter: rankIndex(cfg),
    );
  }

  /// Claims everything claimable (no ad doubling).
  List<MayorClaim> claimAll(MayorConfig cfg) {
    final out = <MayorClaim>[];
    for (final id in claimable(cfg)) {
      while (true) {
        final c = claim(cfg, id);
        if (c == null) break;
        out.add(c);
      }
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
        'r': Map<String, int>.of(reached),
        'c': Map<String, int>.of(claimed),
        'b': Map<String, double>.of(best),
        'p': points,
      };
}
