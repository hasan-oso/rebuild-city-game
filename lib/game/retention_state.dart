import 'city_visitors.dart';
import 'mayor_achievements.dart';
import 'mayor_calendar.dart';
import 'retention_reward.dart';

/// Everything the R8 retention systems keep in the save (docs/r8-retention.md): the mayor calendar (`mc`), the mayor
/// achievements and rank (`ma`), the city visitors (`cv`) and the few counters and timers the engine has to record for
/// them (`rc`). All blocks are optional in the save: a missing or broken block loads as empty and costs nothing.
class RetentionState {
  RetentionState();

  CalendarState calendar = CalendarState();
  MayorState mayor = MayorState();
  VisitorState visitors = VisitorState();

  /// Neighbour bonuses made (each building placed with a good neighbourhood), lifetime.
  int adjacencyBonuses = 0;

  /// Disasters finished with 3 stars / finished at all, lifetime.
  int disasters3Stars = 0;
  int disastersSurvived = 0;

  /// Uses of the optional emergency-help offer, lifetime.
  int emergencyHelps = 0;

  /// Weekly sprints won, lifetime.
  int weeklyWins = 0;

  /// Active play seconds with a satisfaction of 80 or more (the achievement counts minutes).
  double satHeldSec = 0;

  /// Income boost of a visitor: multiplier and the active-play seconds left.
  double boostMult = 1;
  double boostLeft = 0;

  /// Highest day number (days since 1970) the engine has seen from the device clock. A clock moved back behind it
  /// is treated as tampering: the calendar neither claims nor repairs until the real date catches up (the same idea
  /// as `maxObservedDateKey` of the old daily gift).
  int maxDay = 0;

  /// Runtime only: seconds since the last one-second retention step, and a screen that must not be covered by a visitor
  /// (a dialog or a full-screen ad is up: the home screen sets it every tick).
  double acc = 0;
  bool hold = false;

  MayorPerks? _perks;
  int _perksPoints = -1;

  /// The perks of the current rank, cached by rank points (the engine asks on every income computation).
  MayorPerks perksOf(MayorConfig cfg) {
    if (_perks == null || _perksPoints != mayor.points) {
      _perks = mayor.perks(cfg);
      _perksPoints = mayor.points;
    }
    return _perks!;
  }

  /// The visitor boost is running.
  bool get boostActive => boostLeft > 0 && boostMult > 1;

  Map<String, dynamic> counterJson() => {
        'ad': adjacencyBonuses,
        'd3': disasters3Stars,
        'ds': disastersSurvived,
        'eh': emergencyHelps,
        'ww': weeklyWins,
        'sh': satHeldSec,
        if (boostActive) 'bm': boostMult,
        if (boostActive) 'bl': boostLeft,
        'md': maxDay,
      };

  void loadCounters(Object? j) {
    if (j is! Map) return;
    adjacencyBonuses = retInt(j['ad']).clamp(0, 100000000);
    disasters3Stars = retInt(j['d3']).clamp(0, 100000000);
    disastersSurvived = retInt(j['ds']).clamp(0, 100000000);
    emergencyHelps = retInt(j['eh']).clamp(0, 100000000);
    weeklyWins = retInt(j['ww']).clamp(0, 100000000);
    satHeldSec = retDouble(j['sh']).clamp(0, 1e12).toDouble();
    boostMult = retDouble(j['bm'], 1).clamp(1, 100).toDouble();
    boostLeft = retDouble(j['bl']).clamp(0, 86400).toDouble();
    if (boostLeft <= 0) boostMult = 1;
    maxDay = retInt(j['md']).clamp(0, 100000000);
  }
}
