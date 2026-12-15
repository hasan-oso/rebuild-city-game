import 'dart:math' as math;

import 'config.dart';
import 'state.dart';

/// Pure formulas over [EconomyConfig]. No mutable state here.
/// Every per-building formula takes the [StageConfig] it belongs to and the lane (plot index).
class Economy {
  const Economy(this.cfg);
  final EconomyConfig cfg;

  StageConfig stageOf(GameState s) => cfg.stage(s.stage);

  double milestoneMult(StageConfig st, int level) {
    var m = 1.0;
    for (final e in st.milestones) {
      if (level >= e.key) m *= e.value;
    }
    return m;
  }

  /// Coins one customer visit is worth at [level] (no temporary boost, no combo).
  double incomePerIcon(StageConfig st, int lane, int level, {double managerBoost = 0.0}) {
    if (level <= 0) return 0;
    final b = st.buildings[lane];
    final f = b.incomes != null && level < b.incomes!.length ? b.incomes![level] : level * milestoneMult(st, level);
    return b.baseIncome * f * (1.0 + managerBoost);
  }

  /// Coins per second a building produces on average (no boost, no combo).
  double incomeRate(StageConfig st, int lane, int level, {double managerBoost = 0.0}) =>
      incomePerIcon(st, lane, level, managerBoost: managerBoost) / cfg.avgVisitInterval;

  /// The most coins a building can hold uncollected at [level]: [EconomyConfig.pendingCapSeconds]
  /// seconds of its income. [boost] is the temporary boost multiplier currently applied to visits.
  double pendingCap(StageConfig st, int lane, int level, {double boost = 1}) =>
      cfg.pendingCapSeconds * incomeRate(st, lane, level) * boost;

  /// Cost of going from [level] to level+1 (level 0 = building it).
  double upgradeCost(StageConfig st, int lane, int level) {
    final c = st.buildings[lane];
    if (c.costs != null && level >= 0 && level < c.costs!.length) return c.costs![level];
    return c.baseCost * math.pow(c.costGrowth, level);
  }

  /// Cost of [n] consecutive levels starting at [level] (geometric sum).
  double bulkCost(StageConfig st, int lane, int level, int n) {
    if (n <= 0) return 0;
    if (st.buildings[lane].costs != null && level + n <= st.buildings[lane].costs!.length) {
      var sum = 0.0;
      for (var i = 0; i < n; i++) {
        sum += upgradeCost(st, lane, level + i);
      }
      return sum;
    }
    final g = st.buildings[lane].costGrowth;
    return upgradeCost(st, lane, level) * (math.pow(g, n) - 1) / (g - 1);
  }

  /// Largest n <= maxN affordable with [coins].
  int maxAffordable(StageConfig st, int lane, int level, double coins, int maxN) {
    var n = 0;
    var spent = 0.0;
    while (n < maxN) {
      final next = upgradeCost(st, lane, level + n);
      if (spent + next > coins) break;
      spent += next;
      n++;
    }
    return n;
  }

    /// Coins/second if every customer visit were collected (nominal, unboosted, no combo).
  double nominalRate(GameState s, {double Function(int lane)? managerBoostOf}) {
    final st = stageOf(s);
    var r = 0.0;
    for (var b = 0; b < st.lanes; b++) {
      final boost = managerBoostOf != null ? managerBoostOf(b) : 0.0;
      r += incomeRate(st, b, s.levels[b], managerBoost: boost);
    }
    return r;
  }

  /// Offline earnings for [seconds] away (50% of income on active auto-collect buildings).
  double offlineEarnings(
    GameState s,
    double seconds, {
    bool Function(int lane)? isAutoActive,
    double Function(int lane)? managerBoostOf,
    double? capHours,
  }) {
    final secs = math.min(seconds, (capHours ?? cfg.offlineCapHours) * 3600);
    if (secs < cfg.offlineMinSeconds) return 0;
    final st = stageOf(s);
    var perSec = 0.0;
    final factor = cfg.autoCollect.offlineFactor;
    final isAuto = isAutoActive ?? ((lane) => st.isFreeAuto(lane) || (s.autoUnlocked.length > lane && s.autoUnlocked[lane]));
    for (var b = 0; b < st.lanes; b++) {
      final lvl = s.levels[b];
      if (lvl <= 0) continue;
      if (isAuto(b)) {
        final boost = managerBoostOf != null ? managerBoostOf(b) : 0.0;

        perSec += incomeRate(st, b, lvl, managerBoost: boost) * factor;
      }
    }
    return perSec * secs;
  }

  double dailyReward(GameState s, int day) {
    final minutes = cfg.dailyMinutes[day.clamp(0, cfg.dailyMinutes.length - 1)];
    return math.max(cfg.dailyMinReward, nominalRate(s) * 60 * minutes);
  }
}
