import 'dart:math' as math;

import 'city.dart' show CityGoal, GoalType;
import 'config.dart';
import 'economy.dart';
import 'state.dart';

/// Quest types. The idle ones (upgrade .. combo) come from the core loop; the city ones (build .. level) are the
/// scenario steps of the Mayor Campaign and carry a [QuestDef.goal]; [finalStage] is appended by code.
enum QuestType {
  upgrade,
  collect,
  vip,
  total,
  gold,
  combo,

  /// `{building, count}`: that many finished buildings of the type.
  build,

  /// `{count}`: residents.
  population,

  /// `{min, seconds}`: satisfaction held at min+ for that many seconds in a row.
  satisfaction,

  /// `{need, min}`: coverage of a service need at min percent.
  coverage,

  /// `{district}`: that district bought.
  district,

  /// `{building, level}`: one building of the type finished at that level.
  level,
  finalStage,
}

const Map<String, QuestType> _cityTypes = {
  GoalType.build: QuestType.build,
  GoalType.population: QuestType.population,
  GoalType.satisfaction: QuestType.satisfaction,
  GoalType.coverage: QuestType.coverage,
  GoalType.district: QuestType.district,
  GoalType.level: QuestType.level,
};

/// One generated quest. `building` is a lane index (plot order of the stage) for [QuestType.upgrade];
/// city quests carry their [goal] (building type, need, district, thresholds).
class QuestDef {
  const QuestDef(this.type, this.target, {this.building = -1, this.goal, this.reward = 0.0});
  final QuestType type;
  final double target;
  final int building;
  final CityGoal? goal;
  final double reward;
  int get lane => building;
  bool get isFinal => type == QuestType.finalStage;
  bool get isCity => goal != null;

  /// Relative quests count from the moment the quest appeared.
  bool get relative =>
      type == QuestType.collect ||
      type == QuestType.vip ||
      type == QuestType.gold;
}

/// Quests of [stage] (0-based) generated from the stage file; the last entry is always the final quest.
List<QuestDef> generateStageQuests(EconomyConfig cfg, int stage) {
  final st = cfg.stage(stage);
  final out = <QuestDef>[];
  for (final t in st.quests) {
    switch (t.type) {
      case 'upgrade':
        final lane = t.lane.clamp(0, st.lanes - 1);
        final level = math.min(st.capOf(lane), math.max(1, t.target.round()));
        out.add(QuestDef(QuestType.upgrade, level.toDouble(), building: lane, reward: t.reward));
      case 'collect':
        out.add(QuestDef(QuestType.collect, t.target, reward: t.reward));
      case 'vip':
        out.add(QuestDef(QuestType.vip, t.target, reward: t.reward));
      case 'total':
        out.add(QuestDef(QuestType.total, t.target, reward: t.reward));
      case 'gold':
        out.add(QuestDef(QuestType.gold, t.target, reward: t.reward));
      case 'combo':
        out.add(QuestDef(QuestType.combo, t.target, reward: t.reward));
      default:
        final type = _cityTypes[t.type];
        final g = t.goal;
        if (type == null || g == null) throw FormatException('unknown quest type ${t.type} in stage ${st.id}');
        out.add(QuestDef(type, g.target, goal: g, reward: t.reward));
    }
  }
  out.add(const QuestDef(QuestType.finalStage, 0));
  return out;
}

/// Quest progress/reward helpers (stateless). City goals are measured by [goalValue] (set by the engine to its
/// city; null = a city goal never progresses) and the final quest also needs [finalGoals].
class QuestRules {
  QuestRules(this.cfg, this.eco);
  final EconomyConfig cfg;
  final Economy eco;

  /// Current value of a city goal (same units as its target); null = the stage has no city (city goals count as done).
  double Function(CityGoal g)? goalValue;

  /// City objectives of the current stage's final quest (on top of every building at the cap).
  List<CityGoal> finalGoals = const [];

  double statFor(QuestType t, GameState s) => switch (t) {
        QuestType.collect => s.stats.collected.toDouble(),
        QuestType.vip => s.stats.vipServed.toDouble(),
        QuestType.gold => s.stats.goldCollected.toDouble(),
        _ => 0,
      };

  /// Lanes that have reached the stage cap.
  int lanesAtCap(GameState s) {
    final st = cfg.stage(s.stage);
    var n = 0;
    for (var i = 0; i < s.levels.length; i++) {
      if (s.levels[i] >= st.capOf(i)) n++;
    }
    return n;
  }

  bool goalDone(CityGoal g) {
    final v = goalValue;
    return v == null || v(g) >= g.target;
  }

  /// Final objectives already met.
  int finalGoalsDone() => finalGoals.where(goalDone).length;

  /// Current progress value (same units as def.target).
  double progress(QuestDef d, QuestSlotState slot, GameState s) {
    final g = d.goal;
    if (g != null) {
      // A stage without a city layer has nothing to measure: its city quests count as done.
      final v = goalValue;
      return v == null ? d.target : math.min(v(g), d.target);
    }
    switch (d.type) {
      case QuestType.upgrade:
        return s.levels[d.building].toDouble();
      case QuestType.total:
        return s.totalEarned;
      case QuestType.combo:
        return slot.best.toDouble();
      case QuestType.finalStage:
        return (lanesAtCap(s) + finalGoalsDone()).toDouble();
      default:
        return statFor(d.type, s) - slot.baseline;
    }
  }

  double target(QuestDef d, GameState s) => d.isFinal ? (s.levels.length + finalGoals.length).toDouble() : d.target;

  bool isDone(QuestDef d, QuestSlotState slot, GameState s) => progress(d, slot, s) >= target(d, s);

  double reward(QuestDef d, GameState s) {
    if (d.reward > 0) return d.isFinal ? d.reward * 3 : d.reward;
    final base = math.max(cfg.questMinReward, eco.nominalRate(s) * cfg.questRewardSeconds);
    return d.isFinal ? base * 3 : base;
  }
}
