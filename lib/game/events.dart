import 'disaster.dart' show DisasterDamage, DisasterPhase;

/// Things the UI/audio layers react to. Emitted synchronously by [GameEngine].
/// `b` / `lane` is the lane (plot index inside the current stage). Old events keep their `b` field
/// and also expose `lane`.
sealed class GameEvent {
  const GameEvent();
}

class BuildingBuilt extends GameEvent {
  const BuildingBuilt(this.b);
  final int b;
  int get lane => b;
}

class BuildingUpgraded extends GameEvent {
  const BuildingUpgraded(this.b, this.level, {required this.newForm});
  final int b;
  final int level;
  final bool newForm;
  int get lane => b;
}

/// A building's bubble was tapped: everything pending was collected (with the combo bonus).
class BubbleCollected extends GameEvent {
  const BubbleCollected(this.lane, this.amount, this.combo);
  final int lane;
  final double amount;
  final int combo;
  int get b => lane;
}

/// A VIP customer was tapped. [x] is the lane position (0..1) of the VIP at that moment.
class VipServed extends GameEvent {
  const VipServed(this.b, this.amount, this.customerId, this.x, {this.combo = 1});
  final int b;
  final double amount;
  final int customerId;
  final double x;
  final int combo;
  int get lane => b;
}

/// Auto-collect collected [amount] from building [lane].
class AutoCollected extends GameEvent {
  const AutoCollected(this.lane, this.amount, [this.count = 1]);
  final int lane;
  final double amount;
  final int count;
  int get b => lane;
}

class AutoCollectUnlocked extends GameEvent {
  const AutoCollectUnlocked(this.lane);
  final int lane;
  int get b => lane;
}

class ManagerAssigned extends GameEvent {
  const ManagerAssigned(this.managerId, this.lane);
  final String managerId;
  final int lane;
  int get b => lane;
}

class ManagerUnassigned extends GameEvent {
  const ManagerUnassigned(this.managerId, this.lane);
  final String managerId;
  final int lane;
  int get b => lane;
}

/// A council node level was bought with stars.
class CouncilBought extends GameEvent {
  const CouncilBought(this.nodeId, this.level);
  final String nodeId;
  final int level;
}

/// A city of the region earned new stars ([gained] new, [total] of that city).
class CityStarsEarned extends GameEvent {
  const CityStarsEarned(this.cityId, this.gained, this.total);
  final String cityId;
  final int gained;
  final int total;
}

class GoldSpawned extends GameEvent {
  const GoldSpawned(this.spot);
  final int spot;
}

class GoldCollected extends GameEvent {
  const GoldCollected(this.spot, this.amount, this.combo);
  final int spot;
  final double amount;
  final int combo;
}

class GoldExpired extends GameEvent {
  const GoldExpired();
}

class ComboChanged extends GameEvent {
  const ComboChanged(this.combo, this.mult);
  final int combo;
  final double mult;
}

class QuestReady extends GameEvent {
  const QuestReady(this.slot);
  final int slot;
}

class QuestClaimed extends GameEvent {
  const QuestClaimed(this.slot, this.reward);
  final int slot;
  final double reward;
}

/// The final quest (every building at the stage cap) is done. Nothing advances by itself:
/// the UI shows "Next stage" and calls `GameEngine.advanceStage()`.
class StageReady extends GameEvent {
  const StageReady();
}

/// A stage was started from zero (after `advanceStage()` / `startStage()`). [stage] is 0-based.
class StageStarted extends GameEvent {
  const StageStarted(this.stage);
  final int stage;
}

/// `advanceStage()` was called on the last stage: the game is complete, play continues on the last map.
class GameCompleted extends GameEvent {
  const GameCompleted();
}



/// A purchase was refused for lack of coins. [cost] is what it needed (0 when unknown), [retry] carries the same
/// purchase out again (returns true when it went through): the low-money ad strip calls it once after the reward
/// paid the missing coins. The engine itself never calls [retry].
class CannotAfford extends GameEvent {
  const CannotAfford({this.cost = 0, this.retry});
  final double cost;
  final bool Function()? retry;
}

class BoostStarted extends GameEvent {
  const BoostStarted();
}

/// A free-coins rewarded ad paid [amount] (already in the wallet, counted as earned); the cooldown started.
class AdCoinsClaimed extends GameEvent {
  const AdCoinsClaimed(this.amount);
  final double amount;
}

/// An upgrade carried a building across an income milestone of the stage file: its income was
/// multiplied by [mult]. [level] is the milestone's building level (not the level reached). One event
/// per crossed milestone, in ascending level order, right after the BuildingBuilt / BuildingUpgraded event.
class MilestoneReached extends GameEvent {
  const MilestoneReached(this.lane, this.level, this.mult);
  final int lane;
  final int level;
  final double mult;
  int get b => lane;
}

/// A story beat became available (its condition is true and the player has not read it).
/// Emitted once per beat per session; `GameEngine.nextStory()` returns it until `markStorySeen(id)`.
/// Beats that trigger while the engine is being created (app start) are not announced here:
/// call `nextStory()` after the first frame.
class StoryTriggered extends GameEvent {
  const StoryTriggered(this.id);
  final String id;
}

/// An achievement reached its target. Emitted once per achievement per session (never for one that was
/// already done when the game loaded: `GameEngine.achievementsClaimable` counts those).
class AchievementReady extends GameEvent {
  const AchievementReady(this.id);
  final String id;
}

// ---- City Life ----------------------------------------------------------------------------------

/// A city problem appeared ([id] is unique within the stage, [kind] = housing|garbage|outbreak|dropout|blackout).
/// Its marker sits over `GameEngine.problems` -> `anchorType` / `anchor`.
class ProblemSpawned extends GameEvent {
  const ProblemSpawned(this.id, this.kind);
  final String id;
  final String kind;
}

/// How a city problem went away ([ProblemSolved.how]).
abstract final class ProblemEnd {
  /// The Mayor paid for it (Solve button).
  static const String paid = 'paid';

  /// Deprecated (v2: its civic project was built). Never produced in v3.
  static const String project = 'project';

  /// v3: a building of its `fixedBy` type was finished and the coverage is back (or a scripted problem was
  /// answered with that building).
  static const String building = 'building';

  /// Its cause went away without the Mayor (e.g. people left, so coverage rose).
  static const String cleared = 'cleared';

  /// It ran out (`maxAge`, e.g. a blackout repaired by the utility). Not counted as solved.
  static const String expired = 'expired';
}

/// A city problem went away; [how] is one of [ProblemEnd].
class ProblemSolved extends GameEvent {
  const ProblemSolved(this.id, this.kind, {this.how = ProblemEnd.paid});
  final String id;
  final String kind;
  final String how;

  /// Paid or fixed by a building: show the thank-you floater.
  bool get byMayor => how == ProblemEnd.paid || how == ProblemEnd.building || how == ProblemEnd.project;
}

/// A construction started on [parcel]: [type] towards [level] (1 = a new building, more = an upgrade).
class BuildStarted extends GameEvent {
  const BuildStarted(this.parcel, this.type, this.level);
  final int parcel;
  final String type;
  final int level;
}

/// The construction on [parcel] is finished: [type] stands at [level] (pop animation, dust, sfx).
class BuildFinished extends GameEvent {
  const BuildFinished(this.parcel, this.type, this.level);
  final int parcel;
  final String type;
  final int level;
}

/// District [id] was bought: its parcels are usable and the camera bounds grow.
class DistrictBought extends GameEvent {
  const DistrictBought(this.id);
  final String id;
}

/// The residents' mood (0 furious .. 4 delighted) changed.
class MoodChanged extends GameEvent {
  const MoodChanged(this.mood);
  final int mood;
}

/// Services became underfunded (capacity halved: the budget stayed negative with an empty wallet) or funded again.
class UnderfundedChanged extends GameEvent {
  const UnderfundedChanged(this.underfunded);
  final bool underfunded;
}

/// Deprecated (v2 housing lots): never emitted in v3 (see [BuildFinished]).
class HouseBuilt extends GameEvent {
  const HouseBuilt(this.index, this.level);
  final int index;
  final int level;
}

/// Deprecated (v2 civic projects): never emitted in v3.
class ProjectBuilt extends GameEvent {
  const ProjectBuilt(this.id, this.level);
  final String id;
  final int level;
}

/// The population of the stage reached [population] (a milestone of the city file) for the first time.
class PopulationMilestone extends GameEvent {
  const PopulationMilestone(this.population);
  final int population;
}

/// The city rating changed (1..5 stars).
class CityStarsChanged extends GameEvent {
  const CityStarsChanged(this.stars);
  final int stars;
}

/// Net rent (rent minus upkeep, when positive) credited since the last pulse (every `rent.pulseSeconds`);
/// the coins are already in the wallet. For coin floaters over the houses.
class RentCollected extends GameEvent {
  const RentCollected(this.amount);
  final double amount;
}


/// A disaster entered a new phase ([phase]: warning, preparation, impact, recovery).
class DisasterPhaseChanged extends GameEvent {
  const DisasterPhaseChanged(this.type, this.phase);
  final String type;
  final DisasterPhase phase;
}

/// A disaster warning was issued (slice/notification event).
class DisasterWarningStarted extends GameEvent {
  const DisasterWarningStarted(this.type, this.warningSeconds);
  final String type;
  final double warningSeconds;
}

/// A disaster ended (all parcels/buildings repaired/cleared).
class DisasterEnded extends GameEvent {
  const DisasterEnded(this.type, {required this.totalDamage, required this.wasPrepared, this.stars = 0, this.saved = 0, this.threats = 0, this.climactic = false});
  final String type;
  final double totalDamage;
  final bool wasPrepared;

  /// Finale rating 1..3 (0 = not a played finale), threats saved of all threats.
  final int stars, saved, threats;
  final bool climactic;
}

/// A small incident appeared on [parcel] (crews and incidents, lib/game/crews.dart).
class IncidentSpawned extends GameEvent {
  const IncidentSpawned(this.id, this.kind, this.parcel);
  final int id;
  final String kind;
  final int parcel;
}

/// A crew finished an incident; [reward] coins were paid as thanks (0 in a finale wave).
class IncidentHandled extends GameEvent {
  const IncidentHandled(this.id, this.kind, this.parcel, this.reward);
  final int id;
  final String kind;
  final int parcel;
  final double reward;
}

/// An incident ran out of time; [loss] coins were lost.
class IncidentExpired extends GameEvent {
  const IncidentExpired(this.id, this.kind, this.parcel, this.loss);
  final int id;
  final String kind;
  final int parcel;
  final double loss;
}

/// A crew left for an incident.
class CrewDispatched extends GameEvent {
  const CrewDispatched(this.crewId, this.incidentId);
  final int crewId;
  final int incidentId;
}


/// A parcel suffered disaster damage.
class ParcelDamaged extends GameEvent {
  const ParcelDamaged(this.parcel, this.damage);
  final int parcel;
  final DisasterDamage damage;
}

/// A parcel was repaired from disaster damage.
class ParcelRepaired extends GameEvent {
  const ParcelRepaired(this.parcel);
  final int parcel;
}

/// A landmark stage finished ([complete] = the last one): the toast and the region view show it (R6).
class LandmarkStageDone extends GameEvent {
  const LandmarkStageDone(this.id, this.stage, this.complete);
  final String id;
  final int stage;
  final bool complete;
}

/// A new term began ([index] terms completed so far, [stars] banked by the one that just ended).
class NewTermStarted extends GameEvent {
  const NewTermStarted(this.index, this.stars);
  final int index;
  final int stars;
}
