// Mayor Campaign (v3): the city of the current stage. Parcels hold real buildings (house, school, clinic, waste,
// park, university) that work the moment they are bought (a short cosmetic construction site only animates the map);
// needs vs capacity give coverage; indicators follow the coverage with
// inertia; population grows only in a content city and leaves an unhappy one; satisfaction -> mood / stars /
// income multiplier; a budget (rent vs upkeep); problems; districts; the scenario (unlocks, scripted events, goals)
// and the advisor. Pure logic, no widgets. Every number lives in assets/config/city{N}.json (see its `_note`);
// texts live only in the ARB files (`bld_<id>_name|desc`, `need_<id>`, `district_<id>`, `mood_<n>`,
// `advice_<kind>_<n>`, `prob_<kind>_name|desc`, `quest_<type>`, `lock_quests`).
import 'dart:math' as math;

import 'adjacency.dart';
import 'disaster.dart' show DisasterDamageExt, DisasterManager;
import 'events.dart';
import 'state.dart' show LifeStats;

export 'events.dart' show ProblemEnd;

/// Rent policy (a real trade-off: rent multiplier vs satisfaction).
enum RentPolicy { cheap, fair, high }

/// What stands on a parcel: nothing, a first construction, a finished building, or a finished building that is
/// being raised one level (it keeps serving at its current level meanwhile).
enum ParcelState { empty, building, built, upgrading }

/// The needs of a city (`need_<id>` in ARB). `housing` is served by houses, the others by services. A need only
/// exists (hub row, satisfaction, problems, quests, advice) once a building type that serves it is buildable
/// ([CityEngine.needActive]); `power` and `water` also set the production efficiency ([CityConfig.efficiency]).
abstract final class CityNeed {
  static const String housing = 'housing';
  static const String education = 'education';
  static const String health = 'health';
  static const String clean = 'clean';
  static const String parks = 'parks';
  static const String power = 'power';
  static const String water = 'water';
  static const String safety = 'safety';
  static const String fire = 'fire';

  /// Income buildings (shops, workshops) serve no need: they pay by the neighbourhood rules. Not in [all].
  static const String trade = 'trade';

  /// Index order of every per-need list ([CityDerived.value] etc.). New needs are appended (saves keep working).
  static const List<String> all = [housing, education, health, clean, parks, power, water, safety, fire];

  /// The needs served by service buildings (indicators with inertia).
  static const List<String> services = [education, health, clean, parks, power, water, safety, fire];

  static int indexOf(String id) => all.indexOf(id);
}

/// Parcel zones (`zone_<id>` in ARB): every parcel has one, every building type has one, and a type can only be
/// built on a parcel of its own zone.
abstract final class CityZone {
  /// Houses of every kind.
  static const String housing = 'housing';

  /// Education and health (school, university, clinic).
  static const String care = 'care';

  /// Utilities: police, fire station, waste, power, water, parks.
  static const String utility = 'utility';

  /// Shops and workshops (income buildings). Only cities with a neighbour graph use it.
  static const String commerce = 'commerce';
  static const List<String> all = [housing, care, utility, commerce];
}

/// Deprecated (v2 names kept for the UI until the UI wave moves to [CityNeed]).
abstract final class CityIndicator {
  static const String education = CityNeed.education;
  static const String health = CityNeed.health;
  static const String clean = CityNeed.clean;
  static const String housing = CityNeed.housing;
  static const String parks = CityNeed.parks;

  /// v3: the satisfaction (0..100).
  static const String happiness = 'happiness';
  static const List<String> rated = CityNeed.all;
  static const Set<String> all = {education, health, clean, housing, parks, happiness};
}

/// Problem kinds (`prob_<kind>_name|desc`, marker sprite `pb_<kind>`).
abstract final class ProblemKind {
  static const String housing = 'housing';
  static const String garbage = 'garbage';
  static const String outbreak = 'outbreak';
  static const String dropout = 'dropout';
  static const String blackout = 'blackout';
  static const List<String> all = [housing, garbage, outbreak, dropout, blackout];
}

/// Scenario goal types (stage quests and the final objectives). Text key: `quest_<type>`.
abstract final class GoalType {
  /// `{building, count}`: that many finished buildings of the type stand.
  static const String build = 'build';

  /// `{count}`: residents.
  static const String population = 'population';

  /// `{min, seconds}`: satisfaction held at `min`+ for `seconds` in a row.
  static const String satisfaction = 'satisfaction';

  /// `{need, min}`: coverage of a service need at `min` percent (capped at 100).
  static const String coverage = 'coverage';

  /// `{district}`: that district is bought.
  static const String district = 'district';

  /// `{building, level}`: one building of the type finished at that level.
  static const String level = 'level';

  /// Survived at least `count` disasters.
  static const String surviveDisaster = 'surviveDisaster';

  /// Survived a disaster with damage score <= `min`.
  static const String disasterDamage = 'disasterDamage';

  static const Set<String> all = {
    build,
    population,
    satisfaction,
    coverage,
    district,
    level,
    surviveDisaster,
    disasterDamage,
  };
}

/// Id of the district owned from the start.
const String kCoreDistrict = 'core';

/// The four purchasable districts (`district_<id>` in ARB, `core` too).
const List<String> kDistricts = ['north', 'south', 'east', 'west'];

// ---- config -----------------------------------------------------------------------------------

double _d(Map<String, dynamic> m, String k, [double? def]) {
  final v = m[k];
  if (v is num) return v.toDouble();
  if (def != null) return def;
  throw FormatException('city config: missing number "$k"');
}

int _i(Map<String, dynamic> m, String k, [int? def]) {
  final v = m[k];
  if (v is num) return v.toInt();
  if (def != null) return def;
  throw FormatException('city config: missing integer "$k"');
}

Map<String, dynamic> _m(Map<String, dynamic> m, String k) {
  final v = m[k];
  if (v is Map<String, dynamic>) return v;
  throw FormatException('city config: missing block "$k"');
}

List<double> _dl(dynamic v) => (v as List).map((e) => (e as num).toDouble()).toList();

/// One level of a building type.
class LevelCfg {
  LevelCfg(Map<String, dynamic> j)
      : costMinutes = _d(j, 'costMinutes'),
        minCost = _d(j, 'minCost'),
        capacity = _d(j, 'capacity'),
        upkeep = _d(j, 'upkeep', 0),
        yieldFrac = _d(j, 'yield', 0);

  /// Price in minutes of the stage's nominal income (at least [minCost]).
  final double costMinutes;
  final double minCost;

  /// Residents (house) or service units (the others) this level provides.
  final double capacity;

  /// Running cost per second as a fraction of the nominal income per second.
  final double upkeep;

  /// Income per second (fraction of the nominal income per second) of a trade building, before the neighbourhood.
  final double yieldFrac;
}

/// Art id of each building type seen so far (`sprite` alias of city JSON, else the type id): lets widgets name
/// `b_<art>_<level>` from a bare type id.
final Map<String, String> kSpriteBase = <String, String>{};

/// A building type placed on parcels (`buildings` of city{N}.json).
class BuildingTypeCfg {
  BuildingTypeCfg(Map<String, dynamic> j)
      : id = j['id'] as String,
        need = j['need'] as String,
        zone = (j['zone'] as String?) ?? '',
        spriteBase = (j['sprite'] as String?) ?? (j['id'] as String),
        size = (j['size'] as String?) ?? 'S',
        parcelSizes = [for (final p in (j['parcels'] as List? ?? [j['size'] ?? 'S'])) p as String],
        costGrowth = _d(j, 'costGrowth', 1),
        maxCount = (j['maxCount'] as num?)?.toInt() ?? 0,
        tags = {for (final t in (j['tags'] as List? ?? const [])) t as String},
        optional = j['optional'] == true,
        reach = j['reach'] != false,
        levels = [for (final l in j['levels'] as List) LevelCfg(l as Map<String, dynamic>)] {
    kSpriteBase[id] = spriteBase;
    if (!CityNeed.all.contains(need) && need != CityNeed.trade) throw FormatException('building $id: unknown need "$need"');
    if (!CityZone.all.contains(zone)) throw FormatException('building $id: zone must be one of ${CityZone.all}');
    if ((need == CityNeed.housing) != (zone == CityZone.housing)) {
      throw FormatException('building $id: only houses live in the housing zone');
    }
    if (size != 'S' && size != 'L') throw FormatException('building $id: size must be S or L');
    if (parcelSizes.isEmpty || parcelSizes.any((p) => p != 'S' && p != 'L') || (size == 'L' && parcelSizes.contains('S'))) {
      throw FormatException('building $id: parcels must list S and/or L (an L building only fits L)');
    }
    if (levels.isEmpty) throw FormatException('building $id: no levels');
    if (costGrowth < 1) throw FormatException('building $id: costGrowth < 1');
    if (maxCount < 0) throw FormatException('building $id: maxCount < 0');
  }

  final String id;

  /// A neighbourhood service: it only helps the housing within a few lots (adjacency.json `serviceReach`).
  final bool reach;

  /// The need it serves (`housing` for houses).
  final String need;

  /// The parcel zone it may be built in (`housing | care | utility`).
  final String zone;

  /// Art id of the sprites (`b_<spriteBase>_<level>`): the type id, or the `sprite` alias of the JSON while a type
  /// has no art of its own.
  final String spriteBase;

  /// Footprint (sprite size): `S` or `L`.
  final String size;

  /// Parcel sizes it may stand on (default: its own size only). A small type allowed on large parcels can block
  /// them, so a stage with a large-only type keeps its small types off them.
  final List<String> parcelSizes;

  /// Every building of this type already standing in the stage multiplies the price of a new one by this.
  final double costGrowth;

  /// At most this many buildings of the type per stage (0 = unlimited). Keeps a zone from being filled with one type
  /// (the sum of the caps of a zone is at most its parcels, so every type of the zone always finds a slot).
  final int maxCount;

  /// Free labels the neighbourhood rules can name (`green`, `industrial`, `commerce`, ...).
  final Set<String> tags;

  /// An optional type (shop, workshop) never takes the lots that the still unbuilt [CityConfig.required] types need.
  final bool optional;
  final List<LevelCfg> levels;

  int get maxLevel => levels.length;
  String get nameKey => 'bld_${id}_name';
  String get descKey => 'bld_${id}_desc';

  /// Sprite of the level-1 building (card icon).
  String get icon => 'b_${spriteBase}_1';
  String sprite(int level) => 'b_${spriteBase}_${level.clamp(1, maxLevel)}';
  bool get isHouse => need == CityNeed.housing;

  /// An income building: it serves no need, it pays by itself (level `yield`) and the neighbourhood scales it.
  bool get isTrade => need == CityNeed.trade;

  /// Level [level] (1-based, clamped).
  LevelCfg at(int level) => levels[(level - 1).clamp(0, maxLevel - 1)];

  /// Whether this type can stand on a parcel of [parcelSize].
  bool fits(String parcelSize) => parcelSizes.contains(parcelSize);

  /// Whether this type may be built on [p]: its zone and a fitting size.
  bool fitsParcel(ParcelCfg p) => zone == p.zone && fits(p.size);

  /// Whether it may stand on [p] when zones are soft (size only).
  bool fitsSize(ParcelCfg p) => fits(p.size);
}

/// One parcel of the stage (`parcels` of city{N}.json; index = parcel index of the art json).
class ParcelCfg {
  ParcelCfg(Map<String, dynamic> j)
      : size = (j['size'] as String?) ?? 'S',
        zone = (j['zone'] as String?) ?? '',
        district = (j['district'] as String?) ?? kCoreDistrict {
    if (size != 'S' && size != 'L') throw FormatException('parcel: size must be S or L');
    if (!CityZone.all.contains(zone)) throw FormatException('parcel: zone must be one of ${CityZone.all}');
  }
  final String size;

  /// `housing | care | utility`: what may be built here.
  final String zone;
  final String district;
}

class DistrictCfg {
  DistrictCfg(Map<String, dynamic> j)
      : id = j['id'] as String,
        costMinutes = _d(j, 'costMinutes'),
        minCost = _d(j, 'minCost') {
    if (!kDistricts.contains(id)) throw FormatException('unknown district "$id"');
  }
  final String id;
  final double costMinutes;
  final double minCost;
  String get nameKey => 'district_$id';
}

class NeedCfg {
  NeedCfg(this.id, Map<String, dynamic> j)
      : share = _d(j, 'share', 1),
        base = _d(j, 'base', 0),
        weight = _d(j, 'weight', 1);
  final String id;

  /// Need units per resident (services).
  final double share;

  /// Capacity the city has without any building (services; housing uses `population.baseHousing`).
  final double base;

  /// Weight in the satisfaction average.
  final double weight;
}

/// What an income building adds to the city per level: service capacity (saturating at [maxCapacity]),
/// extra need (e.g. the factory's garbage) or a capacity boost of one building type (e.g. the library helps schools).
class LaneEffect {
  LaneEffect(Map<String, dynamic> j)
      : lane = _i(j, 'lane'),
        need = (j['need'] as String?) ?? '',
        capacityPerLevel = _d(j, 'capacityPerLevel', 0),
        maxCapacity = _d(j, 'maxCapacity', 1e12),
        needPerLevel = _d(j, 'needPerLevel', 0),
        boost = (j['boost'] as String?) ?? '',
        boostPerLevel = _d(j, 'boostPerLevel', 0),
        boostMax = _d(j, 'boostMax', 0) {
    if (need.isNotEmpty && !CityNeed.services.contains(need)) throw FormatException('lane effect: bad need "$need"');
    if (need.isEmpty && boost.isEmpty) throw const FormatException('lane effect: needs "need" or "boost"');
  }
  final int lane;
  final String need;
  final double capacityPerLevel, maxCapacity, needPerLevel;
  final String boost;
  final double boostPerLevel, boostMax;
}

class RentPolicyCfg {
  RentPolicyCfg(Map<String, dynamic> j)
      : mult = _d(j, 'mult'),
        satisfaction = _d(j, 'satisfaction');
  final double mult;

  /// Points added to the satisfaction.
  final double satisfaction;

  /// Deprecated (v2 name).
  double get happiness => satisfaction;
}

class ProblemKindCfg {
  ProblemKindCfg(this.kind, Map<String, dynamic> j)
      : trigger = j['trigger'] as String,
        need = (j['need'] as String?) ?? '',
        threshold = _d(j, 'threshold', 0),
        clearAt = _d(j, 'clearAt', 0),
        chance = _d(j, 'chance', 0),
        minAge = _d(j, 'minAge', 0),
        drainPerSec = _d(j, 'drainPerSec', 0),
        maxDrain = _d(j, 'maxDrain', 0),
        incomePenalty = _d(j, 'incomePenalty', 0),
        costMinutes = _d(j, 'costMinutes'),
        minCost = _d(j, 'minCost'),
        fixedBy = j['fixedBy'] as String?,
        anchor = j['anchor'] as String,
        preferLanes = [for (final l in (j['preferLanes'] as List? ?? const [])) (l as num).toInt()],
        maxAge = _d(j, 'maxAge', 0) {
    if (!ProblemKind.all.contains(kind)) throw FormatException('unknown problem kind "$kind"');
    if (!const {'coverage', 'shortage', 'chance'}.contains(trigger)) {
      throw FormatException('problem $kind: unknown trigger "$trigger"');
    }
    if (trigger == 'coverage' && (!CityNeed.services.contains(need) || clearAt < threshold)) {
      throw FormatException('problem $kind: a coverage trigger needs a service need and clearAt >= threshold');
    }
    if (trigger == 'shortage' && need != CityNeed.housing) throw FormatException('problem $kind: shortage drains housing');
    if (need.isNotEmpty && !CityNeed.all.contains(need)) throw FormatException('problem $kind: bad need "$need"');
    if (!const {'parcel', 'lane'}.contains(anchor)) throw FormatException('problem $kind: unknown anchor "$anchor"');
  }

  final String kind;

  /// `coverage` (coverage of [need] < [threshold]), `shortage` (shortage / demand > [threshold]) or `chance`.
  final String trigger;

  /// Need it drains ('' = none, e.g. a blackout costs income instead).
  final String need;
  final double threshold;

  /// Coverage at which a coverage problem clears by itself (shortage problems: shortage <= threshold - clearAt).
  final double clearAt;
  final double chance;

  /// Seconds into the stage before it may appear by itself (on top of the grace period).
  final double minAge;
  final double drainPerSec, maxDrain;

  /// Income lost by the anchored lane while active (0..1).
  final double incomePenalty;
  final double costMinutes, minCost;

  /// Building type whose completion fixes it ('null' = only paying or its cause going away).
  final String? fixedBy;

  /// `parcel` (a house / free parcel) or `lane` (an income building, [preferLanes] first).
  final String anchor;
  final List<int> preferLanes;

  /// Seconds after which it ends by itself (0 = never).
  final double maxAge;

  String get nameKey => 'prob_${kind}_name';
  String get descKey => 'prob_${kind}_desc';

  /// The indicator it drains (v2 name; `happiness` = none).
  String get indicator => need.isEmpty ? CityIndicator.happiness : need;
}

/// One scenario goal: a stage quest of a city type or one of the final objectives.
class CityGoal {
  const CityGoal(this.type,
      {this.building = '', this.need = '', this.district = '', this.count = 0, this.level = 0, this.min = 0, this.seconds = 0});

  factory CityGoal.fromJson(Map<String, dynamic> j) {
    final type = j['type'] as String;
    if (!GoalType.all.contains(type)) throw FormatException('unknown city goal "$type"');
    int n(String k) => j[k] is num ? (j[k] as num).toInt() : 0;
    final g = CityGoal(
      type,
      building: (j['building'] as String?) ?? '',
      need: (j['need'] as String?) ?? '',
      district: (j['district'] as String?) ?? '',
      count: n('count'),
      level: n('level'),
      min: n('min'),
      seconds: n('seconds'),
    );
    final ok = switch (type) {
      GoalType.build => g.building.isNotEmpty && g.count >= 1,
      GoalType.level => g.building.isNotEmpty && g.level >= 1,
      GoalType.population => g.count >= 1,
      GoalType.satisfaction => g.min >= 1 && g.min <= 100 && g.seconds >= 1,
      GoalType.coverage => CityNeed.services.contains(g.need) && g.min >= 1 && g.min <= 100,
      GoalType.surviveDisaster => g.count >= 1,
      GoalType.disasterDamage => true,
      _ => kDistricts.contains(g.district),
    };
    if (!ok) throw FormatException('city goal "$type": bad or missing fields in $j');
    return g;
  }

  final String type;
  final String building;
  final String need;
  final String district;
  final int count;
  final int level;

  /// Satisfaction / coverage threshold in percent.
  final int min;
  final int seconds;

  /// Quest target: buildings, level, residents, seconds, percent or 1 (district).
  double get target => switch (type) {
        GoalType.build || GoalType.population || GoalType.surviveDisaster => count.toDouble(),
        GoalType.level => level.toDouble(),
        GoalType.satisfaction => seconds.toDouble(),
        GoalType.coverage || GoalType.disasterDamage => min.toDouble(),
        _ => 1,
      };

  /// ARB key of the objective text (`quest_<type>`).
  String get textKey => 'quest_$type';
}

/// A scripted event of the scenario: [after] claimed quests (+ [delay] seconds), a problem of [spawnProblem] or a disaster of [spawnDisaster] appears.
class ScenarioEvent {
  ScenarioEvent(Map<String, dynamic> j)
      : after = _i(j, 'after'),
        delay = _d(j, 'delay', 0),
        spawnProblem = (j['spawnProblem'] as String?) ?? '',
        spawnDisaster = (j['spawnDisaster'] as String?) ?? '' {
    if (spawnProblem.isNotEmpty && !ProblemKind.all.contains(spawnProblem)) {
      throw FormatException('scenario event: unknown problem "$spawnProblem"');
    }
  }
  final int after;
  final double delay;
  final String spawnProblem;
  final String spawnDisaster;
}

/// Unlocks (claimed quests needed), scripted events and the final objectives of a stage.
class ScenarioCfg {
  ScenarioCfg(Map<String, dynamic> j)
      : typeUnlocks = {
          for (final e in ((_m(j, 'unlocks')['types'] as Map<String, dynamic>?) ?? const {}).entries)
            e.key: (e.value as num).toInt(),
        },
        districtUnlocks = {
          for (final e in ((_m(j, 'unlocks')['districts'] as Map<String, dynamic>?) ?? const {}).entries)
            e.key: (e.value as num).toInt(),
        },
        events = [for (final e in (j['events'] as List? ?? const [])) ScenarioEvent(e as Map<String, dynamic>)],
        stakes = {for (final e in ((j['stakes'] as Map<String, dynamic>?) ?? const {}).entries) e.key: (e.value as num).toDouble()},
        finalGoals = [for (final g in (j['final'] as List? ?? const [])) CityGoal.fromJson(g as Map<String, dynamic>)];

  ScenarioCfg.empty()
      : typeUnlocks = const {},
        districtUnlocks = const {},
        events = const [],
        stakes = const {},
        finalGoals = const [];

  /// Building type -> claimed quests needed (missing = open from the start).
  final Map<String, int> typeUnlocks;

  /// District -> claimed quests needed (missing = open from the start).
  final Map<String, int> districtUnlocks;
  final List<ScenarioEvent> events;

  /// R8: how much the player's choices are worth in this city: multipliers of the coins a citizen request pays or costs (`request`),
  /// of the reward and damage of a small incident (`incident`) and of the finale reward per star (`finale`). Missing = 1.
  final Map<String, double> stakes;
  double stake(String k) => stakes[k] ?? 1.0;

  /// Objectives the final quest needs on top of "every income building at the cap".
  final List<CityGoal> finalGoals;

  int typeUnlock(String id) => typeUnlocks[id] ?? 0;
  int districtUnlock(String id) => districtUnlocks[id] ?? 0;
}

/// Deprecated (v2 housing lots): kept so the old UI compiles until the UI wave; always empty.
@Deprecated('v3: houses are buildings on parcels (CityConfig.buildings)')
class HouseCfg {
  const HouseCfg();
  int get count => 0;
  List<int> get capacity => const [];
  int get maxLevel => 0;
  int capacityAt(int level) => 0;
}

/// Deprecated (v2 civic projects were removed in v3); never instantiated.
@Deprecated('v3: civic projects were removed; services are buildings on parcels')
class ProjectCfg {
  const ProjectCfg._();
  String get id => '';
  String get icon => '';
  String get indicator => '';
  String? get landmark => null;
  String get nameKey => '';
  String get descKey => '';
  int get maxLevel => 0;
}

/// Typed view over one city{N}.json (version 2).
class CityConfig {
  CityConfig(Map<String, dynamic> j, {Map<String, dynamic>? adjacencyJson})
      : raw = j,
        required = [for (final r in (j['required'] as List? ?? const [])) r as String],
        neighbors = j['neighbors'] is List
            ? [for (final l in j['neighbors'] as List) [for (final x in l as List) (x as num).toInt()]]
            : null,
        adjacency = (j['neighbors'] is List && adjacencyJson != null) ? AdjacencyConfig(adjacencyJson) : null,
        needs = {for (final n in CityNeed.all) n: NeedCfg(n, _m(_m(j, 'needs'), n))},
        indicatorTau = _d(j, 'indicatorTau'),
        avgWeight = _d(_m(j, 'satisfaction'), 'avgWeight'),
        worstWeight = _d(_m(j, 'satisfaction'), 'worstWeight'),
        needsScale = (_m(j, 'satisfaction')['needsScale'] as num?)?.toDouble() ?? 1.0,
        problemPenalty = _d(_m(j, 'satisfaction'), 'problemPenalty'),
        solveBump = _d(_m(j, 'satisfaction'), 'solveBump'),
        bumpDecayPerSec = _d(_m(j, 'satisfaction'), 'bumpDecayPerSec'),
        maxBump = _d(_m(j, 'satisfaction'), 'maxBump'),
        moods = _dl(_m(j, 'satisfaction')['moods']),
        moodHysteresis = _d(_m(j, 'satisfaction'), 'moodHysteresis', 0),
        startSatisfaction = _d(_m(j, 'satisfaction'), 'start', 60),
        riseSecondsPerPoint = _d(_m(j, 'satisfaction'), 'riseSecondsPerPoint', 6),
        fallSecondsPerPoint = _d(_m(j, 'satisfaction'), 'fallSecondsPerPoint', 2),
        shortageFallSecondsPerPoint = _d(_m(j, 'satisfaction'), 'shortageFallSecondsPerPoint', 1),
        shortageBelow = _d(_m(j, 'satisfaction'), 'shortageBelow', 40),
        effFloor = _d(_m(j, 'efficiency'), 'floor', 0.5),
        effNeeds = [for (final n in (_m(j, 'efficiency')['needs'] as List)) n as String],
        multMin = _d(_m(j, 'incomeMult'), 'min'),
        multMax = _d(_m(j, 'incomeMult'), 'max'),
        neutral = _d(_m(j, 'incomeMult'), 'neutral'),
        multFull = _d(_m(j, 'incomeMult'), 'full', 100),
        stars = _dl(j['stars']),
        baseHousing = _d(_m(j, 'population'), 'baseHousing'),
        startPopulation = _d(_m(j, 'population'), 'startPopulation'),
        demandBase = _d(_m(j, 'population'), 'demandBase'),
        laneWeights = _dl(_m(j, 'population')['laneWeights']),
        laneOldLevels = j['laneOldLevels'] is List ? [for (final l in j['laneOldLevels'] as List) _dl(l)] : const [],
        growthPerSec = _d(_m(j, 'population'), 'growthPerSec'),
        growThreshold = _d(_m(j, 'population'), 'growThreshold'),
        leaveThreshold = _d(_m(j, 'population'), 'leaveThreshold'),
        leaveSeconds = _d(_m(j, 'population'), 'leaveSeconds'),
        leavePerSec = _d(_m(j, 'population'), 'leavePerSec'),
        minPopulation = _d(_m(j, 'population'), 'minPopulation'),
        popMilestones = [for (final m in _m(j, 'population')['milestones'] as List) (m as num).toInt()],
        buildings = [for (final b in j['buildings'] as List) BuildingTypeCfg(b as Map<String, dynamic>)],
        laneEffects = [for (final e in (j['laneEffects'] as List? ?? const [])) LaneEffect(e as Map<String, dynamic>)],
        maxIncomeShare = _d(_m(j, 'budget'), 'maxIncomeShare'),
        underfundedAfter = _d(_m(j, 'budget'), 'underfundedAfter'),
        underfundedFactor = _d(_m(j, 'budget'), 'underfundedFactor'),
        rentPerResident = _d(_m(j, 'rent'), 'perResident'),
        policies = {
          for (final p in RentPolicy.values) p: RentPolicyCfg(_m(_m(_m(j, 'rent'), 'policies'), p.name)),
        },
        satMin = _dl(_m(j, 'rent')['satisfactionFactor'])[0],
        satMax = _dl(_m(j, 'rent')['satisfactionFactor'])[1],
        rentPulse = _d(_m(j, 'rent'), 'pulseSeconds'),
        cosmeticBuildSeconds = _d(j, 'cosmeticBuildSeconds'),
        districts = [for (final d in j['districts'] as List) DistrictCfg(d as Map<String, dynamic>)],
        parcels = [for (final p in j['parcels'] as List) ParcelCfg(p as Map<String, dynamic>)],
        grace = _d(_m(j, 'problems'), 'grace'),
        gap = _d(_m(j, 'problems'), 'gap'),
        maxActive = _i(_m(j, 'problems'), 'maxActive'),
        checkEvery = _d(_m(j, 'problems'), 'checkEvery'),
        kindCooldown = _d(_m(j, 'problems'), 'kindCooldown'),
        problems = [
          for (final e in _m(_m(j, 'problems'), 'kinds').entries) ProblemKindCfg(e.key, e.value as Map<String, dynamic>),
        ],
        scenario = j['scenario'] is Map<String, dynamic> ? ScenarioCfg(j['scenario'] as Map<String, dynamic>) : ScenarioCfg.empty() {
    if (j['version'] != 2) throw const FormatException('city config: version 2 expected');
    if (multMin > 1 || multMax < 1 || neutral <= 0 || neutral >= 100 || multFull <= neutral || multFull > 100) {
      throw const FormatException('city config: incomeMult needs min <= 1 <= max and 0 < neutral < full <= 100');
    }
    if (moods.length != 4) throw const FormatException('city config: satisfaction.moods needs 4 thresholds (mood 0..4)');
    if (startSatisfaction < 0 || startSatisfaction > 100 || riseSecondsPerPoint <= 0 || fallSecondsPerPoint <= 0 ||
        shortageFallSecondsPerPoint <= 0) {
      throw const FormatException('city config: satisfaction start / inertia out of range');
    }
    if (effFloor < 0 || effFloor > 1 || effNeeds.any((n) => !CityNeed.services.contains(n))) {
      throw const FormatException('city config: efficiency needs a floor 0..1 and service needs');
    }
    for (final b in buildings) {
      if (_types.containsKey(b.id)) throw FormatException('city config: duplicate building ${b.id}');
      _types[b.id] = b;
    }
    if (!buildings.any((b) => b.isHouse)) throw const FormatException('city config: a house type is needed');
    final ds = {kCoreDistrict, for (final d in districts) d.id};
    if (ds.length != districts.length + 1) throw const FormatException('city config: duplicate district');
    for (final p in parcels) {
      if (!ds.contains(p.district)) throw FormatException('city config: parcel in unknown district ${p.district}');
    }
    for (final b in buildings) {
      if (!parcels.any((p) => fits(b, p))) throw FormatException('city config: no ${b.zone} parcel fits ${b.id}');
    }
    for (final k in problems) {
      if (k.fixedBy != null && !_types.containsKey(k.fixedBy)) {
        throw FormatException('problem ${k.kind}: unknown fixedBy ${k.fixedBy}');
      }
      if (k.trigger == 'coverage' && servingTypes(k.need).isEmpty) {
        throw FormatException('problem ${k.kind}: no building serves ${k.need}');
      }
    }
    for (final n in CityNeed.services) {
      if (needs[n]!.share < 0 || needs[n]!.base < 0) throw FormatException('need $n: share / base must be >= 0');
    }
    for (final e in laneEffects) {
      if (e.boost.isNotEmpty && !_types.containsKey(e.boost)) throw FormatException('lane effect: unknown boost ${e.boost}');
    }
    for (final id in scenario.typeUnlocks.keys) {
      if (!_types.containsKey(id)) throw FormatException('scenario: unlock of unknown building $id');
    }
    for (final id in scenario.districtUnlocks.keys) {
      if (!ds.contains(id)) throw FormatException('scenario: unlock of unknown district $id');
    }
    for (final g in scenario.finalGoals) {
      checkGoal(g);
    }
    for (final e in scenario.events) {
      final k = kind(e.spawnProblem);
      if (k == null) throw FormatException('scenario: event spawns unknown problem ${e.spawnProblem}');
      // No problem before the building that serves its need can be built (the player must be able to answer it).
      if (k.fixedBy != null && scenario.typeUnlock(k.fixedBy!) > e.after) {
        throw FormatException('scenario: ${k.kind} appears after ${e.after} quests but ${k.fixedBy} unlocks later');
      }
    }
    for (final n in CityNeed.all) {
      _weights[CityNeed.indexOf(n)] = needs[n]!.weight;
    }
  }

  final Map<String, dynamic> raw;
  final Map<String, NeedCfg> needs;
  final List<double> _weights = List.filled(CityNeed.all.length, 1);

  /// Seconds for a service indicator to cover ~63 % of the way to its coverage target.
  final double indicatorTau;
  /// Share of the satisfaction the five needs can give alone (1 = all of it; city 1: the rest must come from the neighbourhood).
  final double needsScale;
  final double avgWeight, worstWeight, problemPenalty, solveBump, bumpDecayPerSec, maxBump;

  /// Satisfaction thresholds of mood 1, 2, 3, 4 (below the first = mood 0).
  final List<double> moods;
  final double moodHysteresis;

  /// Satisfaction a new city starts at, and its inertia: it rises at most 1 point per [riseSecondsPerPoint] seconds
  /// and falls 1 point per [fallSecondsPerPoint] (per [shortageFallSecondsPerPoint] while the worst indicator is
  /// below [shortageBelow]).
  final double startSatisfaction, riseSecondsPerPoint, fallSecondsPerPoint, shortageFallSecondsPerPoint, shortageBelow;

  /// Production efficiency `eff = effFloor + (1 - effFloor) * min(coverage of [effNeeds], capped at 1)`; a need that
  /// is not buildable yet counts as covered.
  final double effFloor;
  final List<String> effNeeds;
  final double multMin, multMax, neutral;

  /// Satisfaction from which the income multiplier is at [multMax] (default 100): a plateau below 100 makes a small
  /// layout mistake cost little while a really poor city still earns much less.
  final double multFull;

  /// Satisfaction thresholds for 2, 3, 4, 5 stars.
  final List<double> stars;
  final double baseHousing, startPopulation, demandBase, growthPerSec;
  final double growThreshold, leaveThreshold, leaveSeconds, leavePerSec, minPopulation;
  final List<double> laneWeights;

  /// R8: per lane, the published lane level the city rules (weights, per-level effects) see for each table level (empty = the same number).
  final List<List<double>> laneOldLevels;
  double laneLevel(int lane, int l) => lane >= laneOldLevels.length ? l.toDouble() : laneOldLevels[lane][l.clamp(0, laneOldLevels[lane].length - 1)];
  final List<int> popMilestones;
  final List<BuildingTypeCfg> buildings;
  final Map<String, BuildingTypeCfg> _types = {};
  final List<LaneEffect> laneEffects;
  final double maxIncomeShare, underfundedAfter, underfundedFactor;

  /// Rent per resident living in a house, per second, as a fraction of the nominal income per second.
  final double rentPerResident;
  final Map<RentPolicy, RentPolicyCfg> policies;
  final double satMin, satMax, rentPulse;

  /// Seconds a new / raised building shows its construction site on the map. Purely cosmetic: the building works
  /// (capacity, upkeep, quests, unlocks) from the moment it is bought.
  final double cosmeticBuildSeconds;
  final List<DistrictCfg> districts;
  final List<ParcelCfg> parcels;
  final double grace, gap, checkEvery, kindCooldown;
  final int maxActive;
  final List<ProblemKindCfg> problems;
  final ScenarioCfg scenario;

  /// Parcel graph (`neighbors` of cityN.json, symmetric) and the neighbourhood rules; both null = the old city
  /// (strict zones, no adjacency).
  final List<List<int>>? neighbors;

  /// Types the scenario cannot be finished without (one each): optional types leave room for the unbuilt ones.
  final List<String> required;
  final AdjacencyConfig? adjacency;

  /// Zones are soft (a bonus, not a rule) in cities with a neighbourhood graph.
  bool get softZones => adjacency != null && neighbors != null;

  /// Whether [t] may be built on [p] in this city.
  bool fits(BuildingTypeCfg t, ParcelCfg p) => softZones ? t.fitsSize(p) : t.fitsParcel(p);

  double weightOf(int needIndex) => _weights[needIndex];
  BuildingTypeCfg? type(String? id) => id == null ? null : _types[id];
  DistrictCfg? district(String id) {
    for (final d in districts) {
      if (d.id == id) return d;
    }
    return null;
  }

  ProblemKindCfg? kind(String k) {
    for (final p in problems) {
      if (p.kind == k) return p;
    }
    return null;
  }

  /// Building types serving [need], config order.
  Iterable<BuildingTypeCfg> servingTypes(String need) => buildings.where((b) => b.need == need);

  /// Building types of a parcel zone, config order.
  Iterable<BuildingTypeCfg> typesOfZone(String zone) => buildings.where((b) => b.zone == zone);

  /// Throws if [g] names a building / need / district this city does not have.
  void checkGoal(CityGoal g) {
    if (g.building.isNotEmpty && !_types.containsKey(g.building)) {
      throw FormatException('city goal ${g.type}: unknown building ${g.building}');
    }
    if (g.district.isNotEmpty && district(g.district) == null) {
      throw FormatException('city goal ${g.type}: unknown district ${g.district}');
    }
    if (g.type == GoalType.level && g.level > _types[g.building]!.maxLevel) {
      throw FormatException('city goal level: ${g.building} has no level ${g.level}');
    }
  }

  /// Income multiplier for [satisfaction]: [multMin] at 0, 1.0 at [neutral], [multMax] from [multFull] (default 100) up (piecewise linear).
  double multFor(double satisfaction) {
    final h = satisfaction.clamp(0.0, 100.0);
    if (h <= neutral) return multMin + (1 - multMin) * h / neutral;
    if (h >= multFull) return multMax;
    return 1 + (multMax - 1) * (h - neutral) / (multFull - neutral);
  }

  int starsFor(double satisfaction) {
    var s = 1;
    for (final t in stars) {
      if (satisfaction >= t) s++;
    }
    return s;
  }

  int moodFor(double satisfaction) {
    var m = 0;
    for (final t in moods) {
      if (satisfaction >= t) m++;
    }
    return m;
  }

  // ---- deprecated v2 names (UI shims) ----
  @Deprecated('v3: houses are buildings on parcels')
  HouseCfg get houses => const HouseCfg();
  @Deprecated('v3: civic projects were removed')
  List<ProjectCfg> get projects => const [];
  @Deprecated('v3: civic projects were removed')
  ProjectCfg? project(String id) => null;
  double get neutralHappiness => neutral;
  Map<String, double> get weights => {for (final n in CityNeed.all) n: needs[n]!.weight};
}

// ---- state ------------------------------------------------------------------------------------

/// What stands on one parcel. [level] = the level that works (0 = nothing); [state] building / upgrading is the
/// cosmetic construction site shown for `cosmeticBuildSeconds` after a purchase ([progress] = seconds shown so far).
class ParcelSlot {
  ParcelSlot({this.type, this.level = 0, this.state = ParcelState.empty, this.progress = 0});
  String? type;
  int level;
  ParcelState state;
  double progress;

  bool get busy => state == ParcelState.building || state == ParcelState.upgrading;
  ParcelSlot copy() => ParcelSlot(type: type, level: level, state: state, progress: progress);
  List<Object> toJson() => [type ?? '', level, state.index, progress];
}

class ProblemState {
  ProblemState(this.id, this.kind, this.anchorType, this.anchor,
      {this.age = 0, this.drained = 0, this.scripted = false, this.served = false});
  final String id;
  final String kind;

  /// `lane` (income building) or `parcel`.
  final String anchorType;
  final int anchor;

  /// Seconds since it appeared.
  double age;

  /// Indicator points drained so far (given back when it goes away).
  double drained;

  /// Spawned by the scenario: it only goes away when paid or when a building of its `fixedBy` type is bought / raised.
  bool scripted;

  /// A building of its `fixedBy` type was bought or raised while it was active.
  bool served;

  Map<String, dynamic> toJson() =>
      {'id': id, 'k': kind, 't': anchorType, 'a': anchor, 'g': age, 'd': drained, 'sc': scripted, 'sv': served};
}

/// The city of the CURRENT stage (saved as the optional `city` block; reset when a stage starts).
class CityState {
  CityState._(this.parcels, this.population);

  /// A brand-new city for [c] (null = a stage without city: everything empty).
  factory CityState.fresh(CityConfig? c) {
    final s = CityState._([for (var i = 0; i < (c?.parcels.length ?? 0); i++) ParcelSlot()], c?.startPopulation ?? 0);
    if (c != null) {
      s.districts.add(kCoreDistrict);
      s.sat = c.startSatisfaction;
    }
    return s;
  }

  final List<ParcelSlot> parcels;

  /// Owned districts (`core` always).
  final Set<String> districts = {};
  double population;
  RentPolicy policy = RentPolicy.fair;
  final List<ProblemState> problems = [];

  /// Seconds played in this stage (grace period, `minAge`).
  double age = 0;
  double sinceSpawn = 0;

  /// Per kind: seconds before it may appear again.
  final Map<String, double> cooldowns = {};

  /// Serial of the next problem id.
  int serial = 0;

  /// Problem kinds that appeared in this stage (story `problemFirst`).
  final Set<String> spawnedKinds = {};

  /// The satisfaction the city shows (0..100): it follows the target with inertia (-1 = not set: an old save, it
  /// starts at the target).
  double sat = -1;

  /// Temporary satisfaction bonus after solving problems (decays).
  double bump = 0;

  /// Highest population / star rating / satisfaction reached in this stage (story beats).
  int maxPop = 0;
  int maxStars = 0;
  double maxSat = 0;

  /// Current values (0..100) of the service indicators, in [CityNeed.services] order (empty until the engine starts).
  final List<double> ind = [];

  /// Seconds the satisfaction has been below `leaveThreshold` without a break.
  double lowTime = 0;

  /// Satisfaction threshold -> seconds it has been held at or above it without a break.
  final Map<int, double> held = {};

  /// Scenario events already fired, and the seconds waited by the ones that are due.
  final Set<int> eventsDone = {};
  final Map<int, double> eventWait = {};

  /// Seconds of unpaid deficit (budget negative with an empty wallet); [underfunded] halves service capacity.
  double deficitTime = 0;
  bool underfunded = false;

  /// Mood shown (0..4, -1 = not computed yet).
  int mood = -1;

  /// City buildings finished in this stage (builds and upgrades).
  int completed = 0;

  int disastersSurvived = 0;
  double lastDisasterDamage = 0.0;
  bool firstDisasterTriggered = false;

  /// The finale of this city was played to its end (kept so a reload does not start it again).
  bool climacticResolved = false;
  double stagePlayTime = 0.0;

  bool owns(String district) => districts.contains(district);

  /// Finished buildings of [type] standing at [minLevel]+.
  int countOf(String type, {int minLevel = 1}) {
    var n = 0;
    for (final p in parcels) {
      if (p.type == type && p.level >= minLevel) n++;
    }
    return n;
  }

  /// Highest finished level of [type] (0 = none).
  int maxLevelOf(String type) {
    var m = 0;
    for (final p in parcels) {
      if (p.type == type && p.level > m) m = p.level;
    }
    return m;
  }

  /// Finished buildings of any type.
  int get standing => parcels.where((p) => p.level > 0).length;

  /// House levels standing (each build or upgrade of a house counts).
  int get houseLevels {
    var n = 0;
    for (final p in parcels) {
      if (p.type == 'house') n += p.level;
    }
    return n;
  }

  @Deprecated('v3: houses are buildings on parcels')
  List<int> get houses => const [];
  @Deprecated('v3: civic projects were removed')
  Map<String, int> get projects => const {};
  int get projectLevels => 0;

  Map<String, dynamic> toJson() => {
        'pc': [for (final p in parcels) p.toJson()],
        'ds': districts.toList()..sort(),
        'pop': population,
        'pol': policy.name,
        'pb': [for (final p in problems) p.toJson()],
        'age': age,
        'ss': sinceSpawn,
        'cd': {for (final k in cooldowns.keys.toList()..sort()) k: cooldowns[k]},
        'n': serial,
        'k': spawnedKinds.toList()..sort(),
        'b': bump,
        'sat': sat,
        'mp': maxPop,
        'ms': maxStars,
        'mx': maxSat,
        'ind': ind,
        'lt': lowTime,
        'hd': {for (final k in held.keys.toList()..sort()) '$k': held[k]},
        'ev': eventsDone.toList()..sort(),
        'ew': {for (final k in eventWait.keys.toList()..sort()) '$k': eventWait[k]},
        'dt': deficitTime,
        'uf': underfunded,
        'mo': mood,
        'cp': completed,
        'ds_surv': disastersSurvived,
        'ds_dmg': lastDisasterDamage,
        'ds_1st': firstDisasterTriggered,
        'ds_res': climacticResolved,
        'ds_time': stagePlayTime,
      };

  /// Lenient: unknown types / kinds / districts are dropped, levels clamped, wrong types fall back to fresh values.
  factory CityState.fromJson(CityConfig? c, Map<String, dynamic> j) {
    final s = CityState.fresh(c);
    if (c == null) return s;
    double n(String k, double def) => j[k] is num ? (j[k] as num).toDouble() : def;
    int i(String k, [int def = 0]) => j[k] is num ? (j[k] as num).toInt() : def;
    final pc = j['pc'];
    if (pc is List) {
      for (var x = 0; x < s.parcels.length && x < pc.length; x++) {
        final e = pc[x];
        if (e is! List || e.length < 4 || e[0] is! String || e[1] is! num || e[2] is! num || e[3] is! num) continue;
        final t = c.type(e[0] as String);
        // Migration-safe: a building of another zone than its parcel's (an older save) keeps standing and working.
        if (t == null || !t.fits(c.parcels[x].size)) continue;
        final p = s.parcels[x];
        p.type = t.id;
        p.level = (e[1] as num).toInt().clamp(0, t.maxLevel);
        final st = (e[2] as num).toInt();
        p.state = st >= 0 && st < ParcelState.values.length ? ParcelState.values[st] : ParcelState.built;
        p.progress = (e[3] as num).toDouble().clamp(0.0, 1e9);
        // A construction site is cosmetic: it is simply finished after a reload; nothing at level 0.
        if (p.level == 0) {
          p
            ..type = null
            ..state = ParcelState.empty;
        } else {
          p.state = ParcelState.built;
        }
        p.progress = 0;
      }
    }
    final ds = j['ds'];
    if (ds is List) {
      for (final d in c.districts) {
        if (ds.contains(d.id)) s.districts.add(d.id);
      }
    }
    s.population = n('pop', s.population).clamp(0.0, 1e9);
    s.policy = RentPolicy.values.firstWhere((x) => x.name == j['pol'], orElse: () => RentPolicy.fair);
    final pb = j['pb'];
    if (pb is List) {
      for (final e in pb.whereType<Map<String, dynamic>>()) {
        final kind = e['k'];
        final type = e['t'];
        if (kind is! String || c.kind(kind) == null || e['id'] is! String || e['a'] is! num) continue;
        if (type != 'lane' && type != 'parcel') continue;
        if (s.problems.any((x) => x.kind == kind) || s.problems.length >= c.maxActive) continue;
        s.problems.add(ProblemState(e['id'] as String, kind, type as String, (e['a'] as num).toInt(),
            age: e['g'] is num ? (e['g'] as num).toDouble() : 0,
            drained: e['d'] is num ? (e['d'] as num).toDouble() : 0,
            scripted: e['sc'] == true,
            served: e['sv'] == true));
      }
    }
    s.age = n('age', 0);
    s.sinceSpawn = n('ss', 0);
    final cd = j['cd'];
    if (cd is Map) {
      for (final k in c.problems) {
        final v = cd[k.kind];
        if (v is num && v > 0) s.cooldowns[k.kind] = v.toDouble();
      }
    }
    s.serial = i('n');
    final k = j['k'];
    if (k is List) {
      for (final kc in c.problems) {
        if (k.contains(kc.kind)) s.spawnedKinds.add(kc.kind);
      }
    }
    s.bump = n('b', 0).clamp(0.0, c.maxBump);
    s.sat = j['sat'] is num ? (j['sat'] as num).toDouble().clamp(0.0, 100.0) : -1;
    s.maxPop = i('mp');
    s.maxStars = i('ms');
    s.maxSat = n('mx', 0).clamp(0.0, 100.0);
    final ind = j['ind'];
    // An older save with fewer needs keeps its indicators; the new ones settle at their target (CityEngine.init).
    if (ind is List && ind.isNotEmpty && ind.length <= CityNeed.services.length && ind.every((v) => v is num)) {
      s.ind.addAll([for (final v in ind) (v as num).toDouble().clamp(0.0, 100.0)]);
    }
    s.lowTime = n('lt', 0);
    final hd = j['hd'];
    if (hd is Map) {
      for (final e in hd.entries) {
        final key = int.tryParse('${e.key}');
        if (key != null && e.value is num) s.held[key] = (e.value as num).toDouble();
      }
    }
    final ev = j['ev'];
    if (ev is List) {
      for (final v in ev) {
        if (v is num && v >= 0 && v < c.scenario.events.length) s.eventsDone.add(v.toInt());
      }
    }
    final ew = j['ew'];
    if (ew is Map) {
      for (final e in ew.entries) {
        final key = int.tryParse('${e.key}');
        if (key != null && key >= 0 && key < c.scenario.events.length && e.value is num) {
          s.eventWait[key] = (e.value as num).toDouble();
        }
      }
    }
    s.deficitTime = n('dt', 0);
    s.underfunded = j['uf'] == true;
    s.mood = i('mo', -1).clamp(-1, 4);
    s.completed = i('cp');
    s.disastersSurvived = i('ds_surv', 0);
    s.lastDisasterDamage = n('ds_dmg', 0.0);
    s.firstDisasterTriggered = (j['ds_1st'] as bool?) ?? false;
    s.climacticResolved = (j['ds_res'] as bool?) ?? false;
    s.stagePlayTime = n('ds_time', 0.0);
    return s;
  }
}

// ---- views (what the UI shows) ------------------------------------------------------------------

class LevelView {
  const LevelView({
    required this.level,
    required this.cost,
    required this.seconds,
    required this.capacity,
    required this.upkeep,
    required this.upkeepShare,
    required this.sprite,
  });
  final int level;

  /// Price of building / upgrading to this level now.
  final double cost;

  /// Seconds of the cosmetic construction site (the level works at once).
  final double seconds;
  final double capacity;

  /// Upkeep per second at the current nominal income, and as a share of it.
  final double upkeep;
  final double upkeepShare;
  final String sprite;
}

class BuildingTypeView {
  const BuildingTypeView({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.icon,
    required this.size,
    required this.zone,
    required this.need,
    required this.unlocked,
    required this.lockKey,
    required this.lockQuests,
    required this.levels,
    required this.built,
    required this.inProgress,
    required this.servedUnits,
    required this.cost,
    required this.canAfford,
    required this.freeParcels,
  });
  final String id;
  final String nameKey;
  final String descKey;

  /// Level-1 sprite (`b_<id>_1`).
  final String icon;

  /// `S` or `L` (fits only large parcels).
  final String size;

  /// The parcel zone it is built in (`housing | care | utility`).
  final String zone;

  /// The need it serves (`need_<need>`).
  final String need;
  final bool unlocked;

  /// `lock_quests` ("Unlocks after {count} more objectives") while locked, null otherwise.
  final String? lockKey;

  /// Quests still to claim before it unlocks (0 when unlocked).
  final int lockQuests;
  final List<LevelView> levels;

  /// Buildings of this type (they work from the purchase on), and how many of them still show a new-building site.
  final int built;
  final int inProgress;

  /// Capacity (residents / service units) its finished buildings provide right now.
  final double servedUnits;

  /// Price of a new level-1 building now.
  final double cost;
  final bool canAfford;

  /// Free owned parcels it fits on.
  final int freeParcels;
}

class ParcelView {
  const ParcelView({
    required this.index,
    required this.size,
    required this.zone,
    required this.district,
    required this.districtOwned,
    required this.type,
    required this.level,
    required this.maxLevel,
    required this.state,
    required this.progress,
    required this.remainingSeconds,
    required this.canUpgrade,
    required this.upgradeCost,
    required this.canAffordUpgrade,
    required this.speedUpCost,
    required this.canAffordSpeedUp,
  });
  final int index;
  final String size;

  /// `housing | care | utility`: the types that may be built here ([CityEngine.typesForParcel]).
  final String zone;
  final String district;
  final bool districtOwned;

  /// Building type (null = empty parcel).
  final String? type;

  /// The level that works (it counts from the purchase on).
  final int level;
  final int maxLevel;

  /// `building` / `upgrading` = the cosmetic construction site (cosmeticBuildSeconds), then `built`.
  final ParcelState state;

  /// Cosmetic site progress 0..1 and seconds left (0 when no site is shown).
  final double progress;
  final double remainingSeconds;

  /// A building below its max level (also while its site is still shown).
  final bool canUpgrade;
  final double upgradeCost;
  final bool canAffordUpgrade;

  /// Deprecated: there is nothing to speed up any more (always 0 / false).
  final double speedUpCost;
  final bool canAffordSpeedUp;
}

class DistrictView {
  const DistrictView({
    required this.id,
    required this.nameKey,
    required this.owned,
    required this.unlocked,
    required this.lockQuests,
    required this.cost,
    required this.canAfford,
    required this.parcelCount,
  });
  final String id;
  final String nameKey;
  final bool owned;
  final bool unlocked;
  final int lockQuests;
  final double cost;
  final bool canAfford;
  final int parcelCount;
}

class NeedView {
  const NeedView({
    required this.id,
    required this.nameKey,
    required this.coverage,
    required this.value,
    required this.capacity,
    required this.demand,
    required this.fixedByType,
  });
  final String id;
  final String nameKey;

  /// capacity / demand (may exceed 1).
  final double coverage;

  /// Indicator 0..100 (inertia, minus problem drains).
  final double value;

  /// "x of y served": capacity and demand in residents / service units.
  final double capacity;
  final double demand;

  /// The building type that serves it (first one in config order).
  final String fixedByType;
}

/// One line of the advisor: `kind` = build | upgrade | district | problem | policy.
/// `args` holds the numbers of the ARB text (`count`, `pct`, `level`); the UI adds `building` (from [type]) and
/// `district` (from [district]) names where the text has them.
class AdviceView {
  const AdviceView({
    required this.kind,
    required this.urgency,
    required this.textKey,
    this.type,
    this.parcel,
    this.district,
    this.problemId,
    this.args = const {},
  });
  final String kind;
  final String? type;
  final int? parcel;
  final String? district;
  final String? problemId;

  /// 0..1, the list is sorted by it (most urgent first).
  final double urgency;
  final String textKey;
  final Map<String, int> args;
}

class ProblemView {
  const ProblemView({
    required this.id,
    required this.kind,
    required this.nameKey,
    required this.descKey,
    required this.need,
    required this.cost,
    required this.canAfford,
    required this.anchorType,
    required this.anchor,
    required this.age,
    required this.drained,
    required this.incomePenalty,
    required this.fixedByType,
    required this.scripted,
  });
  final String id;
  final String kind;
  final String nameKey;
  final String descKey;

  /// Need it drains ('' = none).
  final String need;
  final double cost;
  final bool canAfford;

  /// `lane` (income building, [anchor] = lane) or `parcel` ([anchor] = parcel index).
  final String anchorType;
  final int anchor;
  final double age;
  final double drained;
  final double incomePenalty;

  /// Building type whose completion fixes it (null = none).
  final String? fixedByType;
  final bool scripted;

  /// Deprecated (v2 name).
  String get indicator => need.isEmpty ? CityIndicator.happiness : need;
  @Deprecated('v3: use fixedByType')
  String? get fixedByProject => null;
}

/// What-if numbers of a build / upgrade once it is finished (indicators settled on both sides).
class BuildPreview {
  const BuildPreview({
    required this.type,
    required this.parcel,
    required this.level,
    required this.need,
    required this.cost,
    required this.seconds,
    required this.capacityAdded,
    required this.coverageBefore,
    required this.coverageAfter,
    required this.satisfactionBefore,
    required this.satisfactionAfter,
    required this.multBefore,
    required this.multAfter,
    required this.upkeepBefore,
    required this.upkeepAfter,
    required this.budgetBefore,
    required this.budgetAfter,
    required this.populationAfter,
  });
  final String type;
  final int parcel;

  /// Level the building will have.
  final int level;
  final String need;
  final double cost;
  final double seconds;
  final double capacityAdded;

  /// Coverage (capacity / demand) of [need].
  final double coverageBefore, coverageAfter;
  final double satisfactionBefore, satisfactionAfter;
  final double multBefore, multAfter;

  /// Coins per second.
  final double upkeepBefore, upkeepAfter, budgetBefore, budgetAfter;

  /// Population the housing allows after it (houses), the current one otherwise.
  final double populationAfter;
}

/// One objective of the final quest (or of a scenario step): [goal] null = "every income building at the cap".
class GoalView {
  const GoalView(this.goal, this.textKey, this.progress, this.target, this.done);
  final CityGoal? goal;
  final String textKey;
  final double progress;
  final double target;
  final bool done;
}

/// Deprecated (v2 housing lots): never produced in v3.
@Deprecated('v3: use ParcelView')
class HouseView {
  const HouseView({
    required this.index,
    required this.level,
    required this.maxLevel,
    required this.capacity,
    required this.nextCapacity,
    required this.rentPerSec,
    required this.cost,
    required this.canAfford,
  });
  final int index;
  final int level;
  final int maxLevel;
  final int capacity;
  final int nextCapacity;
  final double rentPerSec;
  final double cost;
  final bool canAfford;
  bool get maxed => level >= maxLevel;
}

/// Deprecated (v2 civic projects): never produced in v3.
@Deprecated('v3: civic projects were removed')
class ProjectView {
  const ProjectView({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.icon,
    required this.indicator,
    required this.level,
    required this.maxLevel,
    required this.cost,
    required this.canAfford,
    required this.locked,
    required this.lockKey,
    required this.lockLane,
    required this.lockLevel,
    required this.lockIndicator,
    required this.lockValue,
    required this.landmark,
    required this.gains,
  });
  final String id;
  final String nameKey;
  final String descKey;
  final String icon;
  final String indicator;
  final int level;
  final int maxLevel;
  final double cost;
  final bool canAfford;
  final bool locked;
  final String? lockKey;
  final int lockLane;
  final int lockLevel;
  final String? lockIndicator;
  final int lockValue;
  final String? landmark;
  final Map<String, double> gains;
  bool get maxed => level >= maxLevel;
}

/// Deprecated (v2 what-if); `previewCity` still answers it for the old UI.
class CityPreview {
  const CityPreview(this.incomeMult, this.rentPerSecond, this.happiness, this.stars, this.demand, this.capacity);
  final double incomeMult;
  final double rentPerSecond;
  final double happiness;
  final int stars;
  final double demand;
  final double capacity;
}

/// Everything derived from the city state (recomputed by [CityEngine.refresh]). Per-need lists follow [CityNeed.all].
class CityDerived {
  final List<double> need = List.filled(CityNeed.all.length, 0);
  final List<double> capacity = List.filled(CityNeed.all.length, 0);
  final List<double> coverage = List.filled(CityNeed.all.length, 1);

  /// Settled indicator (100 * min(1, coverage); housing: 100 - shortage %).
  final List<double> target = List.filled(CityNeed.all.length, 100);

  /// Indicator now (services with inertia), minus the drains of active problems.
  final List<double> value = List.filled(CityNeed.all.length, 100);
  double demand = 0, housingCap = 0, shortage = 0, vacancy = 0;
  double avg = 0, worst = 0, satisfaction = 50, incomeMult = 1, policyMult = 1, rentFactor = 1;

  /// Satisfaction the indicators call for now (the shown [satisfaction] follows it with inertia).
  double satTarget = 50;

  /// Production efficiency (power / water), 1 when covered or not buildable yet.
  double eff = 1;

  /// Traffic congestion ratio (0..1) in Stage 2 & 3.
  double congestion = 0;

  /// Traffic income efficiency (1.0 - 0.12 * congestion).
  double get trafficEff => 1.0 - 0.12 * congestion;

  /// City multiplier of every income: satisfaction multiplier x efficiency.
  double get totalMult => incomeMult * eff;

  /// Per need: it exists now (a building type serving it is buildable). Housing always.
  final List<bool> active = List.filled(CityNeed.all.length, true);

  /// Rent and upkeep per second as fractions of the nominal income per second.
  double rentFrac = 0, upkeepFrac = 0;

  /// Part of [rentFrac] paid by trade buildings, and the neighbourhood evaluation behind this snapshot (null in cities without a graph).
  double tradeFrac = 0;
  AdjResult? adj;
  int stars = 1;
  int moodRaw = 2;

  /// Per lane: income multiplier (city multiplier times active blackout penalties).
  List<double> laneMult = const [];

  double get budgetFrac => rentFrac - upkeepFrac;

  /// v2 names.
  double get happiness => satisfaction;
  double get capacityHousing => housingCap;
  double valueOf(String id) => id == CityIndicator.happiness ? satisfaction : value[math.max(0, CityNeed.indexOf(id))];
}

// ---- engine -----------------------------------------------------------------------------------

/// Runs one stage's city: [GameEngine] owns one, calls [tick] from its own tick, and wraps the actions
/// (paying, events, story) around [applyBuild], [complete], [buyDistrictNow] and [resolve].
class CityEngine {
  CityEngine(
    this.cfg,
    this.s,
    this.life,
    int lanes, {
    Set<int> holds = const {},
    int Function()? claimedQuests,
    this.disasterManager,
    this.stage = 0,
    this.meta,
    this.guideType,
    this.districtBoost,
  })  : holds = Set.of(holds),
        _claimedQuests = claimedQuests {
    d.laneMult = List.filled(lanes, 1.0);
  }

  DisasterManager? disasterManager;
  int stage;
  /// Permanent bonuses by effect key (the engine's `metaEffect`): council levels today.
  final double Function(String key)? meta;
  double _meta(String key) => meta?.call(key) ?? 0.0;

  /// Output boost of the manager seated in a district (0 = none): that district's shops earn more and its services reach further.
  final double Function(String district)? districtBoost;
  double _district(int p) => districtBoost == null || cfg == null ? 0.0 : districtBoost!(cfg!.parcels[p].district);

  /// The building type the guided start lets the player build before its quest unlocks it (null = none).
  final String? Function()? guideType;

  /// Tests / tools: keeps the shown satisfaction at this value (no inertia) while set.
  double? pinSat;

  /// Claimed quests of the stage (what unlocks building types, so which needs exist).
  final int Function()? _claimedQuests;
  int get claimed => _claimedQuests?.call() ?? 0;

  final CityConfig? cfg;
  final CityState s;
  final LifeStats life;
  final CityDerived d = CityDerived();
  final CityDerived _scratch = CityDerived();

  /// Satisfaction thresholds whose held time is tracked ([CityState.held]).
  final Set<int> holds;
  double _checkTimer = 0;
  int _lastStars = 0;

  bool get enabled => cfg != null;

  /// Computes the derived values once, settles the indicators of a new city and sets the star / mood /
  /// population baselines (no events).
  void init(List<int> levels) {
    final c = cfg;
    if (c != null && s.ind.length != CityNeed.services.length) {
      _compute(c, levels, s.parcels, s.population, s.policy, s.problems, s.bump, null, s.underfunded, d);
      // A new city settles every indicator; an older save with fewer needs keeps its own and settles the new ones.
      for (var i = s.ind.length + 1; i < CityNeed.all.length; i++) {
        s.ind.add(d.target[i]);
      }
    }
    if (c != null && s.sat < 0) {
      _compute(c, levels, s.parcels, s.population, s.policy, s.problems, s.bump, s.ind, s.underfunded, d);
      s.sat = d.satTarget;
    }
    refresh(levels);
    _lastStars = d.stars;
    if (c == null) return;
    if (s.mood < 0) s.mood = d.moodRaw;
    if (d.stars > s.maxStars) s.maxStars = d.stars;
    if (d.stars > life.maxStars) life.maxStars = d.stars;
    _noteSat();
    final pop = s.population.floor();
    if (pop > s.maxPop) s.maxPop = pop;
    if (pop > life.maxPopulation) life.maxPopulation = pop;
  }

  void refresh(List<int> levels) {
    final c = cfg;
    if (d.laneMult.length != levels.length) d.laneMult = List.filled(levels.length, 1.0);
    if (c == null) {
      for (var b = 0; b < d.laneMult.length; b++) {
        d.laneMult[b] = 1.0;
      }
      return;
    }
    _compute(c, levels, s.parcels, s.population, s.policy, s.problems, s.bump,
        s.ind.length == CityNeed.services.length ? s.ind : null, s.underfunded, d,
        sat: s.sat >= 0 ? s.sat : null);
  }

  /// Whether [need] exists now: housing always, a service once a building type that serves it is buildable
  /// ([claimed] quests unlock the types). A need that does not exist has no hub row, no weight in the satisfaction,
  /// no problem, no quest and no advice; power / water that do not exist count as covered.
  bool needActive(String need, [int? claimedQuests]) {
    final c = cfg;
    if (c == null) return false;
    return _needActive(c, need, claimedQuests ?? claimed);
  }

  static bool _needActive(CityConfig c, String need, int claimedQuests) {
    if (need == CityNeed.housing) return true;
    for (final b in c.buildings) {
      if (b.need == need && claimedQuests >= c.scenario.typeUnlock(b.id)) return true;
    }
    return false;
  }

  /// Capacity multiplier of [t] from the income buildings (e.g. the library boosts schools).
  static double _boost(CityConfig c, List<int> levels, String t) {
    var m = 1.0;
    for (final e in c.laneEffects) {
      if (e.boost != t || e.lane >= levels.length) continue;
      m += math.min(e.boostMax, e.boostPerLevel * c.laneLevel(e.lane, levels[e.lane]));
    }
    return m;
  }

  /// [ind] null = indicators settled at their targets (previews); [sat] = the satisfaction shown (null = the target).
  /// The neighbourhood evaluation of [parcels] (null in a city without a neighbour graph).
  AdjResult? adjacencyOf(CityConfig c, List<ParcelSlot> parcels) {
    final adj = c.adjacency, g = c.neighbors;
    if (adj == null || g == null) return null;
    final r = evaluateAdjacency(adj, g, adjParcels(c, parcels));
    final k = 1 + _meta('adjacency_bonus_pct') / 100; // council: the good side of a neighbourhood counts more
    if (k > 1) {
      for (var i = 0; i < r.capMult.length; i++) {
        if (r.capMult[i] > 1) r.capMult[i] = 1 + (r.capMult[i] - 1) * k;
        if (r.yieldMult[i] > 1) r.yieldMult[i] = 1 + (r.yieldMult[i] - 1) * k;
        if (r.score[i] > 0) r.score[i] *= k;
      }
      if (r.sat > 0) r.sat *= k;
    }
    return r;
  }

  /// What each parcel holds, for the rules.
  static List<AdjParcel> adjParcels(CityConfig c, List<ParcelSlot> parcels) => [
        for (var i = 0; i < parcels.length; i++) _adjParcel(c, parcels[i], c.parcels[i].zone),
      ];

  static AdjParcel _adjParcel(CityConfig c, ParcelSlot slot, String parcelZone) {
    final t = slot.level > 0 ? c.type(slot.type) : null;
    if (t == null) return AdjParcel(parcelZone: parcelZone);
    return AdjParcel(
      type: t.id,
      tags: t.tags,
      typeZone: t.zone,
      parcelZone: parcelZone,
      house: t.isHouse,
      trade: t.isTrade,
      service: !t.isHouse && !t.isTrade && t.reach,
      housingCap: t.isHouse ? t.at(slot.level).capacity : 0,
    );
  }

  void _compute(
    CityConfig c,
    List<int> levels,
    List<ParcelSlot> parcels,
    double population,
    RentPolicy policy,
    List<ProblemState> problems,
    double bump,
    List<double>? ind,
    bool underfunded,
    CityDerived out, {
    double? sat,
  }) {
    final n = CityNeed.all.length;
    final claimedNow = claimed;
    for (var i = 0; i < n; i++) {
      out.active[i] = _needActive(c, CityNeed.all[i], claimedNow);
    }
    var activity = 0.0;
    for (var b = 0; b < levels.length && b < c.laneWeights.length; b++) {
      activity += c.laneWeights[b] * c.laneLevel(b, levels[b]);
    }
    out.demand = c.demandBase + activity;
    var housing = c.baseHousing;
    for (var i = 1; i < n; i++) {
      final nc = c.needs[CityNeed.all[i]]!;
      out.capacity[i] = nc.base;
      out.need[i] = population * nc.share;
    }
    for (final e in c.laneEffects) {
      if (e.need.isEmpty || e.lane >= levels.length) continue;
      final i = CityNeed.indexOf(e.need);
      final lv = c.laneLevel(e.lane, levels[e.lane]);
      if (e.capacityPerLevel > 0) out.capacity[i] += math.min(e.maxCapacity, e.capacityPerLevel * lv);
      if (e.needPerLevel > 0) out.need[i] += e.needPerLevel * lv;
    }
    final service = underfunded ? c.underfundedFactor : 1.0;
    var upkeep = 0.0;
    var tradeFrac = 0.0;
    final adj = adjacencyOf(c, parcels);
    out.adj = adj;
    for (var p = 0; p < parcels.length; p++) {
      final slot = parcels[p];
      if (slot.level <= 0) continue;
      final t = c.type(slot.type);
      if (t == null) continue;
      final lc = t.at(slot.level);
      upkeep += lc.upkeep;
      final dmg = disasterManager?.damageOf(p);
      final effFactor = dmg?.damage.efficiencyFactor ?? 1.0;
      if (t.isHouse) {
        housing += lc.capacity * effFactor * (adj?.capMult[p] ?? 1.0);
      } else if (t.isTrade) {
        tradeFrac += lc.yieldFrac * effFactor * math.max(0.0, adj?.yieldMult[p] ?? 1.0) * (1 + _district(p));
      } else {
        out.capacity[CityNeed.indexOf(t.need)] += lc.capacity * service * _boost(c, levels, t.id) * effFactor * (adj?.reach[p] ?? 1.0) * (1 + _district(p));
      }
    }
    out.tradeFrac = tradeFrac;
    final range = 1.0 + _meta('service_range_pct') / 100; // council: every service reaches further
    if (range > 1) {
      for (var i = 1; i < out.capacity.length; i++) {
        out.capacity[i] *= range;
      }
    }
    // charter `costly_upkeep` (upkeep_cost_pct) makes the services dearer to run
    upkeep *= math.max(0.4, 1.0 - _meta('upkeep_discount_pct') / 100) * math.max(0.1, 1 + _meta('upkeep_cost_pct') / 100);
    // charter `scarce_water` / `power_shortage`: the utilities deliver less
    for (final k in const [CityNeed.water, CityNeed.power]) {
      final pct = _meta('${k}_supply_pct');
      if (pct != 0) out.capacity[CityNeed.indexOf(k)] *= math.max(0.0, 1 + pct / 100);
    }
    out.housingCap = housing;
    out.shortage = math.max(0.0, out.demand - housing);
    out.vacancy = math.max(0.0, housing - out.demand);
    out.need[0] = out.demand;
    out.capacity[0] = housing;
    out.coverage[0] = housing / math.max(out.demand, 1.0);
    out.target[0] = 100 - math.min(100.0, 100 * out.shortage / math.max(out.demand, 1.0));
    for (var i = 1; i < n; i++) {
      out.coverage[i] = out.need[i] > 1e-9 ? out.capacity[i] / out.need[i] : 10.0;
      out.target[i] = 100 * math.min(1.0, out.coverage[i]);
    }
    for (var i = 0; i < n; i++) {
      out.value[i] = ind == null || i == 0 ? out.target[i] : ind[i - 1];
    }
    for (var p = 0; p < problems.length; p++) {
      final pr = problems[p];
      final k = c.kind(pr.kind);
      if (k == null || k.need.isEmpty) continue;
      final i = CityNeed.indexOf(k.need);
      out.value[i] -= pr.drained;
    }
    var sum = 0.0;
    var wSum = 0.0;
    var worst = 100.0;
    for (var i = 0; i < n; i++) {
      final v = out.value[i].clamp(0.0, 100.0);
      out.value[i] = v;
      final w = out.active[i] ? c.weightOf(i) : 0.0;
      if (w <= 0) continue;
      sum += w * v;
      wSum += w;
      if (v < worst) worst = v;
    }
    out.avg = wSum > 0 ? sum / wSum : 100;
    out.worst = worst;
    final pol = c.policies[policy]!;
    final disasterPenalty = (disasterManager?.hasActiveDisaster == true) ? disasterManager!.active!.satisfactionPenalty : 0.0;

    var cover = 1.0;
    for (final nid in c.effNeeds) {
      final i = CityNeed.indexOf(nid);
      if (out.active[i]) cover = math.min(cover, out.coverage[i]);
    }
    out.eff = c.effFloor + (1 - c.effFloor) * cover;

    // Traffic congestion in the bigger cities; the council's transport speed clears it.
    var congestionSatPenalty = 0.0;
    out.congestion = 0.0;
    if (stage >= 1 && meta != null) {
      final totalLevels = levels.fold(0, (s, l) => s + l);
      if (totalLevels > 30) {
        final basePopThreshold = c.startPopulation * 1.5;
        final netPop = math.max(0.0, population - basePopThreshold);
        final netLevels = (totalLevels - 30.0);
        final rawCongestion = (netPop / 60.0) + (netLevels / 40.0);
        if (rawCongestion > 0) {
          final totalRed = (_meta('transport_speed_pct') / 100).clamp(0.0, 0.85);
          final netCongestion = math.max(0.0, rawCongestion * (1.0 - totalRed));
          out.congestion = (netCongestion / 6.0).clamp(0.0, 1.0);
          congestionSatPenalty = 6.0 * out.congestion;
        }
      }
    }

    out.satTarget = ((c.needsScale * (c.avgWeight * out.avg + c.worstWeight * out.worst) - c.problemPenalty * problems.length - disasterPenalty - congestionSatPenalty + pol.satisfaction + bump + (adj?.sat ?? 0)) *
        (1 + _meta('satisfaction_pct') / 100))
        .clamp(0.0, 100.0);
    out.satisfaction = sat ?? out.satTarget;
    out.incomeMult = c.multFor(out.satisfaction);
    out.stars = c.starsFor(out.satisfaction);
    out.moodRaw = c.moodFor(out.satisfaction);
    out.policyMult = pol.mult;
    out.rentFactor = c.satMin + (c.satMax - c.satMin) * out.satisfaction / 100;
    final occupants = math.max(0.0, math.min(population, housing) - c.baseHousing);
    out.rentFrac = occupants * c.rentPerResident * out.policyMult * out.rentFactor + tradeFrac;
    out.upkeepFrac = upkeep;
    for (var b = 0; b < out.laneMult.length; b++) {
      var m = out.incomeMult * out.eff;
      for (var i = 0; i < problems.length; i++) {
        final pr = problems[i];
        if (pr.anchorType != 'lane' || pr.anchor != b) continue;
        final k = c.kind(pr.kind);
        if (k != null && k.incomePenalty > 0) m *= 1 - k.incomePenalty;
      }
      out.laneMult[b] = m;
    }
  }

  // ---- time ------------------------------------------------------------------------------------

  /// Advances the city by [dt] seconds: constructions, indicators, population, problems, the scenario's
  /// scripted events, held satisfaction, milestones, stars and mood. [claimed] = quests claimed in the stage.
  /// Returns true when something the story / achievements / UI care about changed.
  bool tick(double dt, List<int> levels, int claimed, math.Random rng, void Function(GameEvent) emit) {
    final c = cfg;
    if (c == null) return false;
    var changed = false;
    s.age += dt;
    s.sinceSpawn += dt;
    if (s.bump > 0) s.bump = math.max(0, s.bump - c.bumpDecayPerSec * dt);
    if (s.cooldowns.isNotEmpty) {
      s.cooldowns.updateAll((_, v) => v - dt);
      s.cooldowns.removeWhere((_, v) => v <= 0);
    }
    for (var i = 0; i < s.parcels.length; i++) {
      final p = s.parcels[i];
      if (!p.busy) continue;
      p.progress += dt;
      if (p.progress >= c.cosmeticBuildSeconds) {
        complete(i, levels, emit);
        changed = true;
      }
    }
    refresh(levels);
    // Indicators follow their coverage target with inertia.
    if (s.ind.length == CityNeed.services.length) {
      final k = 1 - math.exp(-dt / math.max(c.indicatorTau, 1e-6));
      for (var i = 0; i < s.ind.length; i++) {
        s.ind[i] += (d.target[i + 1] - s.ind[i]) * k;
      }
    }
    // Satisfaction follows what the indicators call for with inertia: +1 point per riseSecondsPerPoint at most,
    // falling faster (and faster still while the worst indicator is low).
    if (pinSat != null) {
      s.sat = pinSat!;
    } else if (s.sat < 0) {
      s.sat = d.satTarget;
    } else if (d.satTarget > s.sat) {
      s.sat = math.min(d.satTarget, s.sat + dt / c.riseSecondsPerPoint);
    } else if (d.satTarget < s.sat) {
      final per = d.worst < c.shortageBelow ? c.shortageFallSecondsPerPoint : c.fallSecondsPerPoint;
      s.sat = math.max(d.satTarget, s.sat - dt / per);
    }
    d.satisfaction = s.sat;
    // Population: grows toward min(demand, housing) only in a content city, leaves an unhappy one.
    final cap = d.housingCap;
    final target = math.min(d.demand, cap);
    if (s.population > cap) {
      s.population = math.max(cap, s.population - c.growthPerSec * dt);
    } else if (s.population < target && d.satisfaction >= c.growThreshold) {
      s.population = math.min(target, s.population + c.growthPerSec * dt);
    }
    if (s.age >= c.grace && d.satisfaction < c.leaveThreshold) {
      s.lowTime += dt;
      if (s.lowTime >= c.leaveSeconds && s.population > c.minPopulation) {
        s.population = math.max(c.minPopulation, s.population - c.leavePerSec * dt);
      }
    } else {
      s.lowTime = 0;
    }
    for (var i = s.problems.length - 1; i >= 0; i--) {
      final p = s.problems[i];
      final k = c.kind(p.kind)!;
      p.age += dt;
      if (p.drained < k.maxDrain) p.drained = math.min(k.maxDrain, p.drained + k.drainPerSec * dt);
      if (k.maxAge > 0 && p.age >= k.maxAge) {
        resolve(i, ProblemEnd.expired, emit);
        changed = true;
      }
    }
    refresh(levels);
    for (final h in holds) {
      s.held[h] = d.satisfaction >= h ? (s.held[h] ?? 0) + dt : 0;
    }
    _checkTimer += dt;
    if (_checkTimer >= c.checkEvery) {
      _checkTimer = 0;
      if (_autoClear(emit)) {
        changed = true;
        refresh(levels);
      }
      if (_scenarioEvents(levels, claimed, c.checkEvery, rng, emit)) changed = true;
      if (_trySpawn(levels, claimed, rng, emit)) changed = true;
    }
    final pop = s.population.floor();
    if (pop > s.maxPop) {
      for (final m in c.popMilestones) {
        if (m > s.maxPop && m <= pop) emit(PopulationMilestone(m));
      }
      s.maxPop = pop;
      if (pop > life.maxPopulation) life.maxPopulation = pop;
      changed = true;
    }
    if (_noteSat()) changed = true;
    if (checkStars(emit)) changed = true;
    if (checkMood(emit)) changed = true;
    return changed;
  }

  /// Records the best satisfaction of the stage / the game. True when the stage record grew by a whole point.
  bool _noteSat() {
    final v = d.satisfaction;
    final grew = v.floor() > s.maxSat.floor();
    if (v > s.maxSat) s.maxSat = v;
    if (v.floor() > life.maxSatisfaction) life.maxSatisfaction = v.floor();
    return grew;
  }

  /// Emits [CityStarsChanged] when the rating moved since the last check. Returns true if it did.
  bool checkStars(void Function(GameEvent) emit) {
    if (!enabled || d.stars == _lastStars) return false;
    _lastStars = d.stars;
    emit(CityStarsChanged(d.stars));
    if (d.stars > s.maxStars) s.maxStars = d.stars;
    if (d.stars > life.maxStars) life.maxStars = d.stars;
    return true;
  }

  /// Moves the shown mood with a small hysteresis and emits [MoodChanged]. Returns true if it moved.
  bool checkMood(void Function(GameEvent) emit) {
    final c = cfg;
    if (c == null) return false;
    final raw = d.moodRaw;
    if (s.mood < 0) {
      s.mood = raw;
      return false;
    }
    var m = s.mood;
    if (raw > m) {
      m = raw;
    } else if (raw < m && d.satisfaction < c.moods[m - 1] - c.moodHysteresis) {
      m = raw;
    }
    if (m == s.mood) return false;
    s.mood = m;
    emit(MoodChanged(m));
    return true;
  }

  /// Budget bookkeeping of one tick (the engine moved the coins): [deficit] = upkeep above rent, [broke] = the
  /// wallet could not pay its share. Emits [UnderfundedChanged] when the state flips.
  void noteBudget(double dt, {required bool deficit, required bool broke, required List<int> levels, required void Function(GameEvent) emit}) {
    final c = cfg;
    if (c == null) return;
    if (!deficit) {
      s.deficitTime = 0;
      if (s.underfunded) {
        s.underfunded = false;
        refresh(levels);
        emit(const UnderfundedChanged(false));
      }
      return;
    }
    if (broke) {
      s.deficitTime += dt;
      if (!s.underfunded && s.deficitTime >= c.underfundedAfter) {
        s.underfunded = true;
        refresh(levels);
        emit(const UnderfundedChanged(true));
      }
    } else if (!s.underfunded) {
      s.deficitTime = 0;
    }
  }

  /// Coverage of need index [i] (capacity / demand).
  double coverageAt(int i) => d.coverage[i];

  /// > 0 while the trigger of [k] holds (bigger = worse); [margin] makes it stricter (clearing).
  double _severity(ProblemKindCfg k) {
    switch (k.trigger) {
      case 'coverage':
        final cov = d.coverage[CityNeed.indexOf(k.need)];
        return cov < k.threshold ? (k.threshold - cov) / math.max(k.threshold, 1e-9) + 1e-9 : 0;
      case 'shortage':
        final pct = d.shortage / math.max(d.demand, 1.0);
        return pct > k.threshold ? pct - k.threshold + 1e-9 : 0;
      default:
        return 0;
    }
  }

  bool _cleared(ProblemKindCfg k, ProblemState p) {
    if (p.scripted) return p.served;
    switch (k.trigger) {
      case 'coverage':
        return d.coverage[CityNeed.indexOf(k.need)] >= k.clearAt;
      case 'shortage':
        return d.shortage / math.max(d.demand, 1.0) <= k.threshold - k.clearAt;
      default:
        return false;
    }
  }

  /// A kind may appear by itself only when the player has a building that fixes it (or it has none).
  bool _eligible(ProblemKindCfg k, int claimed) =>
      _answerable(k, claimed) &&
      s.age >= k.minAge &&
      !s.cooldowns.containsKey(k.kind) &&
      !s.problems.any((p) => p.kind == k.kind) &&
      (k.fixedBy == null || typeUnlocked(k.fixedBy!, claimed));

  /// A problem may exist only when the player can already answer it: its building type is buildable and its need
  /// exists (the no-contradiction rule: nothing is asked of the player before the tool is in his hands).
  bool _answerable(ProblemKindCfg k, int claimedQuests) {
    if (k.fixedBy != null && claimedQuests < (cfg?.scenario.typeUnlock(k.fixedBy!) ?? 0)) return false;
    return k.need.isEmpty || _needActive(cfg!, k.need, claimedQuests);
  }

  bool _autoClear(void Function(GameEvent) emit) {
    final c = cfg!;
    var any = false;
    for (var i = s.problems.length - 1; i >= 0; i--) {
      final p = s.problems[i];
      final k = c.kind(p.kind)!;
      if (k.trigger == 'chance' && !p.scripted) continue;
      if (_cleared(k, p)) {
        resolve(i, p.served ? ProblemEnd.building : ProblemEnd.cleared, emit);
        any = true;
      }
    }
    return any;
  }

  /// A quest was claimed: scenario events due at once (delay 0) fire now. True if a problem appeared.
  bool onClaimed(List<int> levels, int claimed, math.Random rng, void Function(GameEvent) emit) =>
      cfg != null && _scenarioEvents(levels, claimed, 0, rng, emit);

  bool _scenarioEvents(List<int> levels, int claimed, double step, math.Random rng, void Function(GameEvent) emit) {
    final c = cfg!;
    var any = false;
    for (var i = 0; i < c.scenario.events.length; i++) {
      if (s.eventsDone.contains(i)) continue;
      final e = c.scenario.events[i];
      if (claimed < e.after) continue;
      final waited = (s.eventWait[i] ?? 0) + step;
      s.eventWait[i] = waited;
      if (waited < e.delay) continue;
      if (e.spawnDisaster.isNotEmpty) {
        if (disasterManager?.startDisaster(e.spawnDisaster, isClimactic: true, emit: emit) == true) {
          s.eventsDone.add(i);
          s.eventWait.remove(i);
          any = true;
          continue;
        }
      }
      final active = s.problems.where((p) => p.kind == e.spawnProblem).firstOrNull;
      if (active != null) {
        active.scripted = true;
      } else if (s.problems.length >= c.maxActive || !spawn(c.kind(e.spawnProblem)!, levels, rng, emit, scripted: true)) {
        continue; // retry at the next check
      }
      s.eventsDone.add(i);
      s.eventWait.remove(i);
      any = true;
    }
    return any;
  }

  bool _trySpawn(List<int> levels, int claimed, math.Random rng, void Function(GameEvent) emit) {
    final c = cfg!;
    if (s.age < c.grace || s.problems.length >= c.maxActive || s.sinceSpawn < c.gap) return false;
    ProblemKindCfg? pick;
    var worst = 0.0;
    for (final k in c.problems) {
      if (k.trigger == 'chance' || !_eligible(k, claimed)) continue;
      final sev = _severity(k);
      if (sev > worst) {
        worst = sev;
        pick = k;
      }
    }
    if (pick == null) {
      for (final k in c.problems) {
        if (k.trigger != 'chance' || !_eligible(k, claimed)) continue;
        if (rng.nextDouble() < k.chance) {
          pick = k;
          break;
        }
      }
    }
    if (pick == null) return false;
    return spawn(pick, levels, rng, emit);
  }

  /// Puts a problem of [k] on the map now (no trigger / grace / gap check). False if one of that kind is active
  /// or there is nothing to anchor it to.
  bool spawn(ProblemKindCfg k, List<int> levels, math.Random rng, void Function(GameEvent) emit, {bool scripted = false}) {
    if (s.problems.any((p) => p.kind == k.kind) || !_answerable(k, claimed)) return false;
    var type = k.anchor;
    var anchor = -1;
    if (type == 'parcel') {
      for (var i = 0; i < s.parcels.length && anchor < 0; i++) {
        if (s.parcels[i].type == 'house' && s.parcels[i].level > 0) anchor = i;
      }
      for (var i = 0; i < s.parcels.length && anchor < 0; i++) {
        if (s.parcels[i].state == ParcelState.empty && s.owns(cfg!.parcels[i].district)) anchor = i;
      }
      if (anchor < 0) type = 'lane';
    }
    if (type == 'lane') {
      var n = 0;
      for (final l in k.preferLanes) {
        if (l >= 0 && l < levels.length && levels[l] > 0) n++;
      }
      final preferred = n > 0;
      if (!preferred) {
        for (var l = 0; l < levels.length; l++) {
          if (levels[l] > 0) n++;
        }
      }
      if (n == 0) return false;
      var pickIdx = n == 1 ? 0 : rng.nextInt(n);
      if (preferred) {
        for (final l in k.preferLanes) {
          if (l >= 0 && l < levels.length && levels[l] > 0 && pickIdx-- == 0) anchor = l;
        }
      } else {
        for (var l = 0; l < levels.length; l++) {
          if (levels[l] > 0 && pickIdx-- == 0) anchor = l;
        }
      }
    }
    final p = ProblemState('${k.kind}_${s.serial++}', k.kind, type, anchor, scripted: scripted);
    s.problems.add(p);
    s.sinceSpawn = 0;
    s.spawnedKinds.add(k.kind);
    emit(ProblemSpawned(p.id, p.kind));
    refresh(levels);
    return true;
  }

  /// Removes problem [i]: its drain is given back; paid / building ends lift the satisfaction a little.
  void resolve(int i, String how, void Function(GameEvent) emit) {
    final c = cfg!;
    final p = s.problems.removeAt(i);
    s.cooldowns[p.kind] = c.kindCooldown;
    if (how != ProblemEnd.expired) life.problemsSolved++;
    if (how == ProblemEnd.paid || how == ProblemEnd.building) s.bump = math.min(c.maxBump, s.bump + c.solveBump);
    emit(ProblemSolved(p.id, p.kind, how: how));
  }

  // ---- scenario --------------------------------------------------------------------------------------

  bool typeUnlocked(String type, int claimed) => claimed >= (cfg?.scenario.typeUnlock(type) ?? 0) || type == guideType?.call();
  bool districtUnlocked(String id, int claimed) => claimed >= (cfg?.scenario.districtUnlock(id) ?? 0);

  /// Current value of [g] in the units of [CityGoal.target].
  double goalValue(CityGoal g) {
    final c = cfg;
    if (c == null) return 0;
    return switch (g.type) {
      GoalType.build => s.countOf(g.building).toDouble(),
      GoalType.level => s.maxLevelOf(g.building).toDouble(),
      GoalType.population => s.population.floorToDouble(),
      GoalType.satisfaction => s.held[g.min] ?? 0,
      GoalType.coverage => (100 * math.min(1.0, d.coverage[CityNeed.indexOf(g.need)])).floorToDouble(),
      GoalType.surviveDisaster => (disasterManager?.disastersSurvived ?? s.disastersSurvived).toDouble(),
      GoalType.disasterDamage => (disasterManager?.disastersSurvived ?? s.disastersSurvived) > 0 &&
              (disasterManager?.lastDisasterDamage ?? s.lastDisasterDamage) <= g.target
          ? g.target
          : 0.0,
      _ => s.owns(g.district) ? 1 : 0,
    };
  }

  bool goalDone(CityGoal g) => goalValue(g) >= g.target;

  // ---- costs and actions ------------------------------------------------------------------------------

  double levelCost(BuildingTypeCfg t, int level, double perMinute) {
    final lc = t.at(level);
    // new-term charter `pricey_materials`: every construction costs more (build_cost_pct, 0 without a charter)
    final charter = 1 + _meta('build_cost_pct') / 100;
    final base = math.max(lc.minCost, perMinute * lc.costMinutes) * charter;
    if (level > 1 || t.costGrowth == 1) return base;
    return base * math.pow(t.costGrowth, s.countOf(t.id));
  }

  /// Land price; the new-term charter `fewer_plots` makes land scarcer: `land_cost_pct` is its percent (0 without one).
  double districtCost(DistrictCfg dc, double perMinute) =>
      math.max(dc.minCost, perMinute * dc.costMinutes) * (1 + _meta('land_cost_pct') / 100);
  double problemCost(ProblemKindCfg k, double perMinute) => math.max(k.minCost, perMinute * k.costMinutes);

  /// Seconds the cosmetic construction site of [parcel] is still shown.
  double remainingSeconds(int parcel) {
    final p = s.parcels[parcel];
    if (!p.busy) return 0;
    return math.max(0.0, cfg!.cosmeticBuildSeconds - p.progress);
  }

  @Deprecated('v3: buildings work at once, nothing to speed up')
  double speedUpCost(int parcel, double perMinute) => 0;

  /// Why [type] cannot be started on [parcel] right now (ignoring money), or null if it can.
  String? buildBlock(int parcel, String type, int claimed) {
    final c = cfg;
    if (c == null || parcel < 0 || parcel >= s.parcels.length) return 'parcel';
    final t = c.type(type);
    if (t == null) return 'type';
    if (!typeUnlocked(type, claimed)) return 'locked';
    final pc = c.parcels[parcel];
    if (!s.owns(pc.district)) return 'district';
    if (s.parcels[parcel].state != ParcelState.empty) return 'taken';
    if (!c.softZones && t.zone != pc.zone) return 'zone';
    if (t.optional && freeOwnedLots() - 1 < unbuiltRequired()) return 'reserve';
    // houses and second copies never take the last lots the unlocked required buildings still need
    if (!t.optional && c.softZones && !(c.required.contains(type) && s.countOf(type) == 0) && freeOwnedLots() - 1 < unbuiltRequiredOpen(claimed)) {
      return 'reserve';
    }
    if (!t.fits(pc.size)) return 'size';
    if (atMax(t)) return 'max';
    return null;
  }

  /// The stage already holds [BuildingTypeCfg.maxCount] buildings of [t] (standing or under construction).
  bool atMax(BuildingTypeCfg t) => t.maxCount > 0 && s.countOf(t.id) >= t.maxCount;

  /// The building types the player may be offered on [parcel]: its zone and its size (locked ones included, the
  /// views say whether they are unlocked). Building anything else there is refused ([buildBlock] = 'zone').
  List<BuildingTypeCfg> typesForParcel(int parcel) {
    final c = cfg;
    if (c == null || parcel < 0 || parcel >= c.parcels.length) return const [];
    final pc = c.parcels[parcel];
    return [
      for (final t in c.buildings)
        if (c.fits(t, pc) && !atMax(t)) t,
    ];
  }

  /// Upgrade cost of [parcel] (null if it cannot be upgraded now).
  double? upgradeCost(int parcel, double perMinute) {
    final c = cfg;
    if (c == null || parcel < 0 || parcel >= s.parcels.length) return null;
    final p = s.parcels[parcel];
    final t = c.type(p.type);
    if (t == null || p.level <= 0 || p.level >= t.maxLevel) return null;
    return levelCost(t, p.level + 1, perMinute);
  }

  /// Builds [type] (level 1) on [parcel] (already paid): it works now; the map shows a site for a moment.
  void applyBuild(int parcel, String type, List<int> levels, void Function(GameEvent) emit) {
    final p = s.parcels[parcel];
    p
      ..type = type
      ..level = 1
      ..state = ParcelState.building
      ..progress = 0;
    _counted(cfg!.type(type)!, levels, emit);
  }

  /// Empty parcels of the owned districts.
  int freeOwnedLots() {
    final c = cfg!;
    var n = 0;
    for (var i = 0; i < s.parcels.length; i++) {
      if (s.parcels[i].state == ParcelState.empty && s.owns(c.parcels[i].district)) n++;
    }
    return n;
  }

  /// Required types (see [CityConfig.required]) with no building yet: each needs one free lot.
  int unbuiltRequired() => cfg!.required.where((id) => s.countOf(id) == 0).length;

  /// The same, only for the required types the scenario has unlocked after [claimed] quests.
  int unbuiltRequiredOpen(int claimed) => cfg!.required.where((id) => s.countOf(id) == 0 && typeUnlocked(id, claimed)).length;

  /// The neighbourhood preview of building [type] on every free owned parcel it fits (empty in a city without a graph):
  /// the number shown on the parcel, and which neighbours gain or lose.
  Map<int, Placement> placementPreviews(String type) {
    final c = cfg, t = c?.type(type);
    final adj = c?.adjacency, g = c?.neighbors;
    if (c == null || t == null || adj == null || g == null || atMax(t)) return const {};
    final base = adjParcels(c, s.parcels);
    final out = <int, Placement>{};
    for (var i = 0; i < s.parcels.length; i++) {
      final pc = c.parcels[i];
      if (s.parcels[i].state != ParcelState.empty || !s.owns(pc.district) || !c.fits(t, pc)) continue;
      out[i] = previewPlacement(
        adj,
        g,
        base,
        i,
        AdjParcel(
          type: t.id,
          tags: t.tags,
          typeZone: t.zone,
          parcelZone: pc.zone,
          house: t.isHouse,
          trade: t.isTrade,
          service: !t.isHouse && !t.isTrade && t.reach,
          housingCap: t.isHouse ? t.at(1).capacity : 0,
        ),
      );
    }
    return out;
  }

  /// Price of moving the finished building on [parcel] (null when it cannot move or the city has no moving rule).
  double? moveCost(int parcel, double perMinute) {
    final adj = cfg?.adjacency;
    if (adj == null || parcel < 0 || parcel >= s.parcels.length) return null;
    final p = s.parcels[parcel];
    if (p.level <= 0 || p.state != ParcelState.built) return null;
    return math.max(adj.moveMinCost, adj.moveCostMinutes * perMinute);
  }

  /// Why [parcel] cannot receive the building of [from] (null = it can).
  String? moveBlock(int from, int to) {
    final c = cfg;
    if (c == null || c.adjacency == null) return 'city';
    if (from < 0 || to < 0 || from >= s.parcels.length || to >= s.parcels.length || from == to) return 'parcel';
    final src = s.parcels[from];
    final t = c.type(src.type);
    if (t == null || src.level <= 0 || src.state != ParcelState.built) return 'source';
    if (s.parcels[to].state != ParcelState.empty) return 'taken';
    if (!s.owns(c.parcels[to].district)) return 'district';
    if (!c.fits(t, c.parcels[to])) return 'size';
    return null;
  }

  /// Moves the finished building of [from] to the empty parcel [to] (already paid); level and capacity stay.
  void applyMove(int from, int to, List<int> levels) {
    final src = s.parcels[from];
    s.parcels[to]
      ..type = src.type
      ..level = src.level
      ..state = ParcelState.built
      ..progress = 0;
    src
      ..type = null
      ..level = 0
      ..state = ParcelState.empty
      ..progress = 0;
    refresh(levels);
  }

  /// Raises [parcel] one level (already paid): the new level works now; the map shows a site for a moment.
  void applyUpgrade(int parcel, List<int> levels, void Function(GameEvent) emit) {
    final p = s.parcels[parcel];
    final t = cfg!.type(p.type)!;
    p
      ..level = math.min(t.maxLevel, p.level + 1)
      ..state = ParcelState.upgrading
      ..progress = 0;
    _counted(t, levels, emit);
  }

  /// Bookkeeping of a purchase that took effect: counters, problems it fixes (gone at once when the coverage is
  /// back, scripted ones always).
  void _counted(BuildingTypeCfg t, List<int> levels, void Function(GameEvent) emit) {
    final c = cfg!;
    s.completed++;
    life.cityBuilt++;
    if (t.isHouse) life.housesBuilt++;
    for (final pr in s.problems) {
      if (c.kind(pr.kind)?.fixedBy == t.id) pr.served = true;
    }
    refresh(levels);
    if (_autoClear(emit)) refresh(levels);
  }

  /// Ends the cosmetic construction site of [parcel] (emits [BuildFinished] for the pop animation unless [silent]).
  void complete(int parcel, List<int> levels, void Function(GameEvent) emit, {bool silent = false}) {
    final p = s.parcels[parcel];
    if (!p.busy) return;
    p
      ..state = ParcelState.built
      ..progress = 0;
    if (!silent) emit(BuildFinished(parcel, p.type!, p.level));
  }

  /// Ends every cosmetic construction site at once, silently (offline time passed).
  void finishSites(List<int> levels, void Function(GameEvent) emit) {
    for (var i = 0; i < s.parcels.length; i++) {
      complete(i, levels, emit, silent: true);
    }
  }

  void buyDistrictNow(String id, List<int> levels) {
    s.districts.add(id);
    life.districtsBought++;
    refresh(levels);
  }

  /// The best free parcel for [type]: in an owned district, fitting, exact size first, the core first, then by index.
  /// Every empty owned parcel [type] may be built on now (what a player who picks a lot without reading the
  /// neighbourhood chooses from).
  List<int> freeLots(String type) {
    final c = cfg;
    final t = c?.type(type);
    if (c == null || t == null || atMax(t)) return const [];
    return [
      for (var i = 0; i < s.parcels.length; i++)
        if (s.parcels[i].state == ParcelState.empty && s.owns(c.parcels[i].district) && c.fits(t, c.parcels[i])) i,
    ];
  }

  int? suggestParcel(String type, {bool useNeighbors = true}) {
    final c = cfg;
    final t = c?.type(type);
    if (c == null || t == null || atMax(t)) return null;
    final pv = useNeighbors ? placementPreviews(type) : const <int, Placement>{};
    int? best;
    var bestRank = 1 << 30;
    var bestScore = -1e9;
    for (var i = 0; i < s.parcels.length; i++) {
      final pc = c.parcels[i];
      if (s.parcels[i].state != ParcelState.empty || !s.owns(pc.district) || !c.fits(t, pc)) continue;
      final rank = (pc.size == t.size ? 0 : 2) + (pc.district == kCoreDistrict ? 0 : 1);
      final score = pv[i]?.score ?? 0.0;
      if (pv.isNotEmpty ? (score > bestScore + 1e-9 || (score > bestScore - 1e-9 && rank < bestRank)) : rank < bestRank) {
        bestRank = rank;
        bestScore = score;
        best = i;
      }
    }
    return best;
  }

  // ---- previews ---------------------------------------------------------------------------------------

  /// What-if after [type] stands at its next level on [parcel] (a new building, or the upgrade of the one there).
  /// Null when the parcel cannot take it.
  BuildPreview? previewBuild(String type, int parcel, List<int> levels, double nominal, double perMinute) {
    final c = cfg;
    final t = c?.type(type);
    if (c == null || t == null || parcel < 0 || parcel >= s.parcels.length) return null;
    final cur = s.parcels[parcel];
    final upgrade = cur.type == type && cur.level > 0;
    if (!upgrade && (cur.state != ParcelState.empty || !c.fits(t, c.parcels[parcel]))) return null;
    final level = upgrade ? cur.level + 1 : 1;
    if (level > t.maxLevel) return null;
    final parcels = [for (final p in s.parcels) p];
    parcels[parcel] = ParcelSlot(type: type, level: level, state: ParcelState.built);
    final before = _scratch;
    _compute(c, levels, s.parcels, s.population, s.policy, s.problems, s.bump, null, s.underfunded, before);
    final ni = CityNeed.indexOf(t.need);
    final covBefore = ni >= 0 ? before.coverage[ni] : 1.0;
    final satBefore = before.satisfaction;
    final multBefore = before.totalMult;
    final upBefore = before.upkeepFrac * nominal;
    final budBefore = before.budgetFrac * nominal;
    final capBefore = ni >= 0 ? before.capacity[ni] : 0.0;
    var pop = s.population;
    final after = CityDerived()..laneMult = List.filled(levels.length, 1.0);
    if (t.isHouse) {
      _compute(c, levels, parcels, pop, s.policy, s.problems, s.bump, null, s.underfunded, after);
      pop = math.max(pop, math.min(after.demand, after.housingCap));
    }
    final problems = [
      for (final p in s.problems)
        if (!(c.kind(p.kind)?.fixedBy == type && (p.scripted || _clearsWith(c.kind(p.kind)!, parcels, levels, pop)))) p,
    ];
    _compute(c, levels, parcels, pop, s.policy, problems, s.bump, null, s.underfunded, after);
    return BuildPreview(
      type: type,
      parcel: parcel,
      level: level,
      need: t.need,
      cost: levelCost(t, level, perMinute),
      seconds: c.cosmeticBuildSeconds,
      capacityAdded: ni >= 0 ? after.capacity[ni] - capBefore : 0,
      coverageBefore: covBefore,
      coverageAfter: ni >= 0 ? after.coverage[ni] : 1.0,
      satisfactionBefore: satBefore,
      satisfactionAfter: after.satisfaction,
      multBefore: multBefore,
      multAfter: after.totalMult,
      upkeepBefore: upBefore,
      upkeepAfter: after.upkeepFrac * nominal,
      budgetBefore: budBefore,
      budgetAfter: after.budgetFrac * nominal,
      populationAfter: pop,
    );
  }

  bool _clearsWith(ProblemKindCfg k, List<ParcelSlot> parcels, List<int> levels, double pop) {
    if (k.trigger == 'chance') return false;
    final x = CityDerived()..laneMult = List.filled(levels.length, 1.0);
    _compute(cfg!, levels, parcels, pop, s.policy, s.problems, s.bump, null, s.underfunded, x);
    if (k.trigger == 'coverage') return x.coverage[CityNeed.indexOf(k.need)] >= k.clearAt;
    return x.shortage / math.max(x.demand, 1.0) <= k.threshold - k.clearAt;
  }

  /// Settled what-if with another rent policy and/or without problem [solve] (v2 `previewCity`).
  CityPreview preview(List<int> levels, double nominal, {RentPolicy? policy, String? solve}) {
    final c = cfg;
    if (c == null) return const CityPreview(1, 0, 50, 1, 0, 0);
    final out = CityDerived()..laneMult = List.filled(levels.length, 1.0);
    final problems = [for (final p in s.problems) if (p.id != solve) p];
    _compute(c, levels, s.parcels, s.population, policy ?? s.policy, problems, s.bump,
        s.ind.length == CityNeed.services.length ? s.ind : null, s.underfunded, out);
    return CityPreview(out.totalMult, out.rentFrac * nominal, out.satisfaction, out.stars, out.demand, out.housingCap);
  }

  // ---- advisor ----------------------------------------------------------------------------------------

  /// The first unlocked type serving [need] (null = none yet).
  BuildingTypeCfg? servingType(String need, int claimed) {
    final c = cfg;
    if (c == null) return null;
    BuildingTypeCfg? any;
    for (final t in c.servingTypes(need)) {
      if (!typeUnlocked(t.id, claimed)) continue;
      if (suggestParcel(t.id) != null) return t;
      any ??= t;
    }
    return any;
  }

  /// A finished building of [type] that can be raised (lowest level first).
  int? upgradable(String type) {
    final c = cfg;
    final t = c?.type(type);
    if (t == null) return null;
    int? best;
    for (var i = 0; i < s.parcels.length; i++) {
      final p = s.parcels[i];
      if (p.type != type || p.state != ParcelState.built || p.level >= t.maxLevel) continue;
      if (best == null || p.level < s.parcels[best].level) best = i;
    }
    return best;
  }

  /// The next district the player may buy (scenario order of unlock, then config order), null = none.
  String? nextDistrict(int claimed, {BuildingTypeCfg? forType}) {
    final c = cfg;
    if (c == null) return null;
    String? best;
    var bestAt = 1 << 30;
    for (final dc in c.districts) {
      if (s.owns(dc.id) || !districtUnlocked(dc.id, claimed)) continue;
      if (forType != null && !_hasParcel(dc.id, forType)) continue;
      final at = c.scenario.districtUnlock(dc.id);
      if (at < bestAt) {
        bestAt = at;
        best = dc.id;
      }
    }
    return best;
  }

  /// The district has a parcel of the zone and size [t] needs.
  bool _hasParcel(String district, BuildingTypeCfg t) {
    final c = cfg!;
    for (var i = 0; i < c.parcels.length; i++) {
      if (c.parcels[i].district == district && c.fits(t, c.parcels[i])) return true;
    }
    return false;
  }

  AdviceView? _adviceFor(String type, double urgency, String key, int claimed, Map<String, int> args, {bool preferUpgrade = false}) {
    final c = cfg!;
    final t = c.type(type);
    if (t == null || !typeUnlocked(type, claimed)) return null;
    final up = upgradable(type);
    if (preferUpgrade && up != null) {
      return AdviceView(kind: 'upgrade', type: type, parcel: up, urgency: urgency, textKey: key, args: args);
    }
    final parcel = suggestParcel(type);
    if (parcel != null) return AdviceView(kind: 'build', type: type, parcel: parcel, urgency: urgency, textKey: key, args: args);
    if (up != null) {
      return AdviceView(kind: 'upgrade', type: type, parcel: up, urgency: urgency, textKey: 'advice_upgrade_1', args: args);
    }
    final dist = nextDistrict(claimed, forType: t);
    if (dist != null) {
      return AdviceView(kind: 'district', type: type, district: dist, urgency: urgency, textKey: 'advice_district_1');
    }
    return null;
  }

  /// Text key of "this need is short, build [type]" (`advice_build_<n>` for the first five needs, then `advice_need_<id>`).
  static String adviceKeyForNeed(String need) {
    final i = CityNeed.indexOf(need);
    return i >= 0 && i < 5 ? 'advice_build_${i + 1}' : 'advice_need_$need';
  }

  /// At most three advices, most urgent first: problems, the scenario's open goals ([goals]), the needs,
  /// the budget and the rent policy.
  List<AdviceView> advice(int claimed, List<CityGoal> goals) {
    final c = cfg;
    if (c == null) return const [];
    final out = <AdviceView>[];
    void add(AdviceView? a) {
      if (a != null) out.add(a);
    }

    for (final p in s.problems) {
      final k = c.kind(p.kind)!;
      if (!_answerable(k, claimed)) continue;
      final fix = k.fixedBy != null && typeUnlocked(k.fixedBy!, claimed) ? k.fixedBy : null;
      out.add(AdviceView(
        kind: 'problem',
        type: fix,
        problemId: p.id,
        urgency: math.min(0.95, 0.85 + p.age / 6000),
        textKey: 'advice_problem_${ProblemKind.all.indexOf(p.kind) + 1}',
      ));
    }
    if (s.underfunded) {
      out.add(const AdviceView(kind: 'policy', urgency: 0.9, textKey: 'advice_policy_3'));
    } else if (d.budgetFrac < 0) {
      out.add(const AdviceView(kind: 'policy', urgency: 0.5, textKey: 'advice_policy_2'));
    }
    for (final g in goals) {
      if (goalDone(g)) continue;
      switch (g.type) {
        case GoalType.build:
          add(_adviceFor(g.building, 0.75, 'advice_build_6', claimed, const {}));
        case GoalType.level:
          final up = upgradable(g.building);
          if (up != null && s.maxLevelOf(g.building) < g.level) {
            out.add(AdviceView(kind: 'upgrade', type: g.building, parcel: up, urgency: 0.75, textKey: 'advice_upgrade_2', args: {'level': g.level}));
          } else if (s.countOf(g.building, minLevel: 0) == 0) {
            add(_adviceFor(g.building, 0.75, 'advice_build_6', claimed, const {}));
          }
        case GoalType.district:
          if (!s.owns(g.district) && districtUnlocked(g.district, claimed)) {
            out.add(AdviceView(kind: 'district', district: g.district, urgency: 0.75, textKey: 'advice_district_2'));
          }
        case GoalType.population:
          final house = c.servingTypes(CityNeed.housing).first;
          final missing = math.max(0, g.count - s.population.floor());
          if (d.housingCap < g.count) {
            add(_adviceFor(house.id, 0.7, 'advice_build_1', claimed, {'count': missing}));
          }
        case GoalType.coverage:
          final t = servingType(g.need, claimed);
          if (t != null) {
            final pct = (100 * math.min(1.0, d.coverage[CityNeed.indexOf(g.need)])).round();
            add(_adviceFor(t.id, 0.7, adviceKeyForNeed(g.need), claimed, {'pct': pct}));
          }
        case GoalType.satisfaction:
          final w = _worstNeed(claimed);
          if (w > 0) {
            final t = servingType(CityNeed.all[w], claimed);
            final pct = (100 * math.min(1.0, d.coverage[w])).round();
            if (t != null) add(_adviceFor(t.id, 0.65, adviceKeyForNeed(CityNeed.all[w]), claimed, {'pct': pct}));
          } else if (d.shortage > 0) {
            add(_adviceFor('house', 0.65, 'advice_build_1', claimed, {'count': d.shortage.ceil()}));
          }
      }
    }
    if (d.shortage >= 1) {
      final house = c.servingTypes(CityNeed.housing).first;
      final ratio = d.shortage / math.max(d.demand, 1.0);
      add(_adviceFor(house.id, 0.3 + 0.6 * math.min(1.0, ratio * 2), 'advice_build_1', claimed, {'count': d.shortage.ceil()}));
    }
    var maxW = 0.0;
    for (var i = 1; i < CityNeed.all.length; i++) {
      maxW = math.max(maxW, c.weightOf(i));
    }
    for (var i = 1; i < CityNeed.all.length; i++) {
      final cov = d.coverage[i];
      // No message about a need before its building can be built, none while the coverage is enough.
      if (cov >= 1 || maxW <= 0 || !_needActive(c, CityNeed.all[i], claimed)) continue;
      final t = servingType(CityNeed.all[i], claimed);
      if (t == null) continue;
      final urgency = 0.25 + 0.6 * (1 - cov) * c.weightOf(i) / maxW;
      add(_adviceFor(t.id, urgency, adviceKeyForNeed(CityNeed.all[i]), claimed, {'pct': (100 * cov).round()},
          preferUpgrade: cov > 0.75));
    }
    if (s.policy == RentPolicy.high && d.satisfaction < c.growThreshold) {
      out.add(const AdviceView(kind: 'policy', urgency: 0.45, textKey: 'advice_policy_1'));
    }
    out.sort((a, b) => b.urgency.compareTo(a.urgency));
    final seen = <String>{};
    final top = <AdviceView>[];
    for (final a in out) {
      final key = '${a.kind}|${a.type}|${a.district}|${a.problemId}|${a.parcel}';
      if (!seen.add(key)) continue;
      top.add(a);
      if (top.length == 3) break;
    }
    return top;
  }

  /// Index of the existing need with the lowest indicator (0 = housing).
  int _worstNeed(int claimedQuests) {
    var w = 0;
    for (var i = 1; i < CityNeed.all.length; i++) {
      if (cfg!.weightOf(i) > 0 && _needActive(cfg!, CityNeed.all[i], claimedQuests) && d.value[i] < d.value[w]) w = i;
    }
    return w;
  }

  // ---- views -----------------------------------------------------------------------------------------

  List<ParcelView> parcelViews(double perMinute, double coins) {
    final c = cfg;
    if (c == null) return const [];
    return [
      for (var i = 0; i < s.parcels.length; i++) _parcelView(c, i, perMinute, coins),
    ];
  }

  ParcelView _parcelView(CityConfig c, int i, double perMinute, double coins) {
    final p = s.parcels[i];
    final pc = c.parcels[i];
    final t = c.type(p.type);
    final up = upgradeCost(i, perMinute);
    final rem = remainingSeconds(i);
    final total = c.cosmeticBuildSeconds;
    return ParcelView(
      index: i,
      size: pc.size,
      zone: pc.zone,
      district: pc.district,
      districtOwned: s.owns(pc.district),
      type: p.type,
      level: p.level,
      maxLevel: t?.maxLevel ?? 0,
      state: p.state,
      progress: p.busy && total > 0 ? (p.progress / total).clamp(0.0, 1.0) : 0,
      remainingSeconds: rem,
      canUpgrade: up != null,
      upgradeCost: up ?? 0,
      canAffordUpgrade: up != null && coins >= up,
      speedUpCost: 0,
      canAffordSpeedUp: false,
    );
  }

  List<BuildingTypeView> typeViews(List<int> levels, int claimed, double nominal, double perMinute, double coins) {
    final c = cfg;
    if (c == null) return const [];
    return [for (final t in c.buildings) _typeView(c, t, levels, claimed, nominal, perMinute, coins)];
  }

  BuildingTypeView _typeView(CityConfig c, BuildingTypeCfg t, List<int> levels, int claimed, double nominal, double perMinute,
      double coins) {
    final unlocked = typeUnlocked(t.id, claimed);
    var served = 0.0;
    var built = 0;
    var running = 0;
    final boost = _boost(c, levels, t.id) * (s.underfunded && !t.isHouse ? c.underfundedFactor : 1);
    for (final p in s.parcels) {
      if (p.type != t.id) continue;
      if (p.level > 0) {
        built++;
        served += t.at(p.level).capacity * (t.isHouse ? 1 : boost);
      }
      if (p.state == ParcelState.building) running++;
    }
    var free = 0;
    for (var i = 0; i < s.parcels.length; i++) {
      if (s.parcels[i].state == ParcelState.empty && s.owns(c.parcels[i].district) && c.fits(t, c.parcels[i])) free++;
    }
    if (atMax(t)) free = 0;
    final cost = levelCost(t, 1, perMinute);
    return BuildingTypeView(
      id: t.id,
      nameKey: t.nameKey,
      descKey: t.descKey,
      icon: t.icon,
      size: t.size,
      zone: t.zone,
      need: t.need,
      unlocked: unlocked,
      lockKey: unlocked ? null : 'lock_quests',
      lockQuests: unlocked ? 0 : c.scenario.typeUnlock(t.id) - claimed,
      levels: [
        for (var l = 1; l <= t.maxLevel; l++)
          LevelView(
            level: l,
            cost: levelCost(t, l, perMinute),
            seconds: c.cosmeticBuildSeconds,
            capacity: t.at(l).capacity,
            upkeep: t.at(l).upkeep * nominal,
            upkeepShare: t.at(l).upkeep,
            sprite: t.sprite(l),
          ),
      ],
      built: built,
      inProgress: running,
      servedUnits: served,
      cost: cost,
      canAfford: unlocked && coins >= cost,
      freeParcels: free,
    );
  }

  List<DistrictView> districtViews(int claimed, double perMinute, double coins) {
    final c = cfg;
    if (c == null) return const [];
    return [
      for (final dc in c.districts)
        DistrictView(
          id: dc.id,
          nameKey: dc.nameKey,
          owned: s.owns(dc.id),
          unlocked: districtUnlocked(dc.id, claimed),
          lockQuests: math.max(0, c.scenario.districtUnlock(dc.id) - claimed),
          cost: districtCost(dc, perMinute),
          canAfford: !s.owns(dc.id) && districtUnlocked(dc.id, claimed) && coins >= districtCost(dc, perMinute),
          parcelCount: c.parcels.where((p) => p.district == dc.id).length,
        ),
    ];
  }

  List<NeedView> needViews() {
    final c = cfg;
    if (c == null) return const [];
    final q = claimed;
    return [
      for (var i = 0; i < CityNeed.all.length; i++)
        if (_needActive(c, CityNeed.all[i], q))
          NeedView(
            id: CityNeed.all[i],
            nameKey: 'need_${CityNeed.all[i]}',
            coverage: d.coverage[i],
            value: d.value[i],
            capacity: d.capacity[i],
            demand: d.need[i],
            fixedByType: c.servingTypes(CityNeed.all[i]).firstOrNull?.id ?? '',
          ),
    ];
  }

  List<ProblemView> problemViews(double perMinute, double coins) {
    if (cfg == null) return const [];
    return [for (final p in s.problems) _problemView(p, perMinute, coins)];
  }

  ProblemView _problemView(ProblemState p, double perMinute, double coins) {
    final k = cfg!.kind(p.kind)!;
    final cost = problemCost(k, perMinute);
    return ProblemView(
      id: p.id,
      kind: p.kind,
      nameKey: k.nameKey,
      descKey: k.descKey,
      need: k.need,
      cost: cost,
      canAfford: coins >= cost,
      anchorType: p.anchorType,
      anchor: p.anchor,
      age: p.age,
      drained: p.drained,
      incomePenalty: k.incomePenalty,
      fixedByType: k.fixedBy,
      scripted: p.scripted,
    );
  }
}
