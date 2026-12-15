import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;

import 'achievements.dart';
import 'city.dart';
import 'crews.dart';
import 'challenges.dart';
import 'city_visitors.dart';
import 'mayor_achievements.dart';
import 'mayor_calendar.dart';
import 'council.dart';
import 'landmarks.dart';
import 'new_term.dart';
import 'region.dart';
import 'ids.dart';
import 'requests.dart';
import 'story.dart';

num _n(Map<String, dynamic> m, String k) => m[k] as num;
double _d(Map<String, dynamic> m, String k) => _n(m, k).toDouble();
int _i(Map<String, dynamic> m, String k) => _n(m, k).toInt();
Map<String, dynamic> _m(Map<String, dynamic> m, String k) => m[k] as Map<String, dynamic>;
List<double> _dl(dynamic v) => (v as List).map((e) => (e as num).toDouble()).toList();
List<int> _il(dynamic v) => (v as List).map((e) => (e as num).toInt()).toList();

/// Stage-local building definition. Upgrade cost from level L = baseCost * costGrowth^L.
class BuildingCfg {
  BuildingCfg(Map<String, dynamic> j)
      : id = BuildingId.values.byName(j['id'] as String),
        baseIncome = _d(j, 'baseIncome'),
        baseCost = _d(j, 'baseCost'),
        costGrowth = _d(j, 'costGrowth'),
        costs = j['costs'] is List ? _dl(j['costs']) : null,
        incomes = j['incomes'] is List ? _dl(j['incomes']) : null;
  final BuildingId id;

  /// Optional tables (R8, stage 1): `costs[l]` = price of level l -> l+1, `incomes[l]` = income factor at level l (replaces level x milestone multiplier).
  /// They let the lane have more, smaller steps in the late game while the first levels stay as published.
  final List<double>? costs;
  final List<double>? incomes;

  /// Coins one customer visit is worth at level 1 (times level times milestone multiplier).
  final double baseIncome;
  final double baseCost;
  final double costGrowth;
}

/// One quest of a stage file. [target] is the level (upgrade), the count (collect /
/// vip / gold / combo) or the coins earned in this stage (total); city quests (build, population, satisfaction,
/// coverage, district, level) carry their [goal] and its target.
class QuestTemplate {
  QuestTemplate(Map<String, dynamic> j)
      : type = j['type'] as String,
        lane = j.containsKey('lane') ? _i(j, 'lane') : -1,
        goal = GoalType.all.contains(j['type']) ? CityGoal.fromJson(j) : null,
        target = GoalType.all.contains(j['type'])
            ? CityGoal.fromJson(j).target
            : ((j['level'] ?? j['count'] ?? j['target']) as num).toDouble(),
        reward = j.containsKey('reward') ? (j['reward'] as num).toDouble() : 0.0;
  final String type;

  /// Lane index (upgrade quests), otherwise -1.
  final int lane;
  final double target;

  /// The scenario goal of a city quest (null for the idle quests).
  final CityGoal? goal;

  /// Fixed coins reward of this quest.
  final double reward;
}

/// Auto-collect configuration from assets/config/economy.json.
class AutoCollectConfig {
  AutoCollectConfig(Map<String, dynamic> j)
      : ratio = _d(j, 'ratio'),
        interval = _d(j, 'interval'),
        offlineFactor = _d(j, 'offlineFactor'),
        freeAfterSeconds = j.containsKey('freeAfterSeconds') ? _d(j, 'freeAfterSeconds') : 600.0;

  /// Play seconds (all sessions) after which every building auto-collects for free (plan 3.4: 10 minutes).
  final double freeAfterSeconds;

  /// Ratio of pending coins collected per cycle (0.60 = 60%).
  final double ratio;

  /// Seconds between auto-collect cycles (25.0s).
  final double interval;

  /// Fraction of nominal income earned offline for active auto-collect buildings (0.50 = 50%).
  final double offlineFactor;
}

class ManagerLevelDef {
  ManagerLevelDef(Map<String, dynamic> j)
      : lv = _i(j, 'lv'),
        income = _d(j, 'income');
  final int lv;
  final double income;
}

class ManagerDef {
  ManagerDef(Map<String, dynamic> j)
      : id = j['id'] as String,
        category = (j['category'] as String?) ?? 'commerce',
        avatar = (j['avatar'] as Map<String, dynamic>?) ?? const {};
  final String id;
  final String category;
  final Map<String, dynamic> avatar;
}

class ManagersConfig {
  ManagersConfig(Map<String, dynamic> j)
      : maxLevel = _i(j, 'maxLevel'),
        cardsToNext = _il(j['cardsToNext']),
        levels = [for (final l in j['levels'] as List) ManagerLevelDef(l as Map<String, dynamic>)],
        managers = [for (final m in (j['managers'] as List? ?? [])) ManagerDef(m as Map<String, dynamic>)];

  final int maxLevel;
  final List<int> cardsToNext;
  final List<ManagerLevelDef> levels;
  final List<ManagerDef> managers;

  double incomeBoostForLevel(int level) {
    if (level <= 0) return 0.0;
    final idx = (level - 1).clamp(0, levels.length - 1);
    return levels[idx].income;
  }

  int cardsNeededForLevel(int level) {
    if (level < 1 || level >= maxLevel) return 0;
    return cardsToNext[(level - 1).clamp(0, cardsToNext.length - 1)];
  }

  ManagerDef? byId(String id) {
    for (final m in managers) {
      if (m.id == id) return m;
    }
    return null;
  }
}

/// Everything that is specific to one stage (assets/config/stage{N}.json).
class StageConfig {
  StageConfig(Map<String, dynamic> j)
      : raw = j,
        id = _i(j, 'id'),
        env = j['env'] as String,
        accent = _parseColor(j['accent'] as String),
        cap = _i(j, 'cap'),
        levelForms = _il(j['levelForms']),
        startCoins = _d(j, 'startCoins'),
        freeBuilding = _i(j, 'freeBuilding'),
        buildings = [for (final b in j['buildings'] as List) BuildingCfg(b as Map<String, dynamic>)],
        milestones = [
          for (final m in j['milestones'] as List)
            MapEntry(_i(m as Map<String, dynamic>, 'level'), _d(m, 'mult')),
        ],
        quests = [for (final q in j['quests'] as List) QuestTemplate(q as Map<String, dynamic>)],
        levelGates = {
          for (final e in ((j['levelGates'] as Map<String, dynamic>?) ?? const <String, dynamic>{}).entries) int.parse(e.key): (e.value as num).toInt(),
        };

  /// Level -> number of finished city buildings the village needs before ANY income building may reach it (empty = no gate):
  /// the income lanes only grow as the town around them does.
  final Map<int, int> levelGates;

  /// A stage's own value of an ad reward number (`ads` block of stageN.json: boostMult, adCoinsMinutes, halfPriceCapMinutes), or null = the global one.
  double? adNum(String key) => ((raw['ads'] as Map<String, dynamic>?)?[key] as num?)?.toDouble();

  /// Saves of the old 50-level lanes (no `rw` marker): levels are scaled by cap / oldLaneCap and the player gets
  /// [migrationGems] gems as compensation. 0 = this stage was never converted.
  int get oldLaneCap => ((raw['migration'] as Map<String, dynamic>?)?['oldCap'] as num?)?.toInt() ?? 0;
  /// R8 lane tables: per lane, published level -> level of the table (one entry per published level 0..10). Empty = the lanes are not tabled.
  /// `levelGates`, `levelForms` and `milestones` stay in published levels; [oldLevelOf] converts. A save without the `r8l` marker is mapped on load.
  late final List<List<int>> levelMaps = [
    for (final m in ((raw['migration'] as Map<String, dynamic>?)?['levelMaps'] as List? ?? const [])) [for (final x in m as List) (x as num).toInt()],
  ];
  bool get hasLaneTables => levelMaps.isNotEmpty;

  /// Highest level of [lane].
  int capOf(int lane) => levelMaps.isEmpty || lane < 0 || lane >= levelMaps.length ? cap : levelMaps[lane].last;

  /// The published level [level] of [lane] stands for (the last published level reached).
  int oldLevelOf(int lane, int level) {
    if (levelMaps.isEmpty || lane < 0 || lane >= levelMaps.length) return level;
    final m = levelMaps[lane];
    var k = 0;
    while (k + 1 < m.length && m[k + 1] <= level) {
      k++;
    }
    return k;
  }
  /// The level one published level above [level] (a free upgrade is worth one published level, however finely the lane is split).
  int stepUp(int lane, int level, int limit) {
    if (levelMaps.isEmpty || lane < 0 || lane >= levelMaps.length) return level + 1;
    final m = levelMaps[lane];
    final k = oldLevelOf(lane, level) + 1;
    return (k < m.length ? m[k] : level + 1).clamp(level + 1, limit < level + 1 ? level + 1 : limit);
  }
  int get migrationGems => ((raw['migration'] as Map<String, dynamic>?)?['gems'] as num?)?.toInt() ?? 0;

  /// Highest lane level open with [buildings] finished city buildings.
  int levelLimit(int buildings, [int lane = -1]) {
    if (levelMaps.isNotEmpty && lane >= 0 && lane < levelMaps.length) {
      final m = levelMaps[lane];
      var lim = m.last;
      for (final e in levelGates.entries) {
        if (buildings < e.value && e.key <= m.length - 1 && m[e.key - 1] < lim) lim = m[e.key - 1];
      }
      return lim;
    }
    var lim = cap;
    for (final e in levelGates.entries) {
      if (buildings < e.value && e.key <= lim) lim = e.key - 1;
    }
    return lim;
  }

  /// Buildings needed to reach [level] (0 = none).
  int gateFor(int level, [int lane = -1]) => levelGates[hasLaneTables && lane >= 0 && lane < levelMaps.length ? oldLevelOf(lane, level - 1) + 1 : level] ?? 0;

  static int _parseColor(String hex) {
    final h = hex.replaceFirst('#', '');
    return int.parse(h.length == 6 ? 'FF$h' : h, radix: 16);
  }

  final Map<String, dynamic> raw;

  /// 1-based stage number.
  final int id;

  /// "village" | "town" | "city".
  final String env;

  /// ARGB colour of the stage (UI accent).
  final int accent;

  /// Level cap of every building of this stage.
  final int cap;

  /// Level thresholds of the building forms (form 0 = rubble below the first one).
  final List<int> levelForms;
  final double startCoins;

  /// Lane built at level 1 when the stage starts.
  final int freeBuilding;

  /// Lane order = plot order.
  final List<BuildingCfg> buildings;
  final List<MapEntry<int, double>> milestones;
  final List<QuestTemplate> quests;

  int get lanes => buildings.length;

  /// Rule 1: The last two buildings in every stage are strictly manual forever.
  bool isAlwaysManual(int lane) => lane >= lanes - 2;

  /// Rule 2: In Stage 1, building 0 is free auto-collect from the start.
  bool isFreeAuto(int lane) => id == 1 && lane == 0;

  /// Rule 3: Any building except the last two and the free auto building can be unlocked.
  bool isAutoEligible(int lane) => !isAlwaysManual(lane) && !isFreeAuto(lane);

  int formFor(int level, [int lane = -1]) {
    level = oldLevelOf(lane, level);
    var form = 0;
    for (var i = 0; i < levelForms.length; i++) {
      if (level >= levelForms[i]) form = i + 1;
    }
    return form;
  }
}

/// Typed view over assets/config/economy.json (global numbers) + stage1..N.json (per stage).
class EconomyConfig {
  EconomyConfig(
    this.raw,
    this.stages, {
    this.story = const [],
    this.achievements = const [],
    this.cities = const [],
    Map<String, dynamic>? managersJson,
    Map<String, dynamic>? councilJson,
    Map<String, dynamic>? regionJson,
    Map<String, dynamic>? requestsJson,
    Map<String, dynamic>? challengesJson,
    Map<String, dynamic>? landmarksJson,
    Map<String, dynamic>? newTermJson,
    Map<String, dynamic>? calendarJson,
    Map<String, dynamic>? mayorJson,
    Map<String, dynamic>? visitorsJson,
    Map<String, dynamic>? firstMinuteJson,
  })  : visitMin = _d(_m(raw, 'customers'), 'visitIntervalMin'),
        visitMax = _d(_m(raw, 'customers'), 'visitIntervalMax'),
        walkSeconds = _d(_m(raw, 'customers'), 'walkSeconds'),
        anchor = _d(_m(raw, 'customers'), 'anchor'),
        maxPerLane = _i(_m(raw, 'customers'), 'maxPerLane'),
        pendingCapSeconds = _d(_m(raw, 'pending'), 'capSeconds'),
        comboWindow = _d(_m(raw, 'combo'), 'window'),
        comboStep = _d(_m(raw, 'combo'), 'step'),
        comboMax = _d(_m(raw, 'combo'), 'maxMult'),
        goldChancePerSec = _d(_m(raw, 'gold'), 'chancePerSec'),
        goldCooldown = _d(_m(raw, 'gold'), 'cooldown'),
        goldTtl = _d(_m(raw, 'gold'), 'ttl'),
        goldMult = _d(_m(raw, 'gold'), 'mult'),
        goldSpots = _i(_m(raw, 'gold'), 'spots'),
        vipChance = _d(_m(raw, 'vip'), 'chance'),
        vipCooldown = _d(_m(raw, 'vip'), 'cooldown'),
        vipWalkSeconds = _d(_m(raw, 'vip'), 'walkSeconds'),
        vipMult = _d(_m(raw, 'vip'), 'mult'),
        boostMult = _d(_m(raw, 'boost'), 'mult'),
        boostSeconds = _d(_m(raw, 'boost'), 'seconds'),
        offlineCapHours = _d(_m(raw, 'offline'), 'capHours'),
        offlineBaseFactor = _d(_m(raw, 'offline'), 'baseFactor'),
        offlineMinSeconds = _d(_m(raw, 'offline'), 'minSeconds'),
        dailyMinutes = _dl(_m(raw, 'daily')['minutes']),
        dailyMinReward = _d(_m(raw, 'daily'), 'minReward'),
        questRewardSeconds = _d(_m(raw, 'quests'), 'rewardSeconds'),
        questMinReward = _d(_m(raw, 'quests'), 'minReward'),
        eventBreakMinutes = raw.containsKey('eventBreak') ? _d(_m(raw, 'eventBreak'), 'minutes') : 10.0,
        eventBreakMinReward = raw.containsKey('eventBreak') ? _d(_m(raw, 'eventBreak'), 'minReward') : 300.0,
        adCoinsMinutes = _d(_m(raw, 'adCoins'), 'minutes'),
        adCoinsMinReward = _d(_m(raw, 'adCoins'), 'minReward'),
        lowMoneyMinMinutes = _d(_m(raw, 'lowMoney'), 'minMinutes'),
        lowMoneyCapMinutes = _d(_m(raw, 'lowMoney'), 'capMinutes'),
        lowMoneyOvershoot = _d(_m(raw, 'lowMoney'), 'overshoot'),
        lowMoneyMinReward = _d(_m(raw, 'lowMoney'), 'minReward'),
        halfPriceMinMinutes = _d(_m(raw, 'halfPrice'), 'minMinutes'),
        halfPriceFactor = _d(_m(raw, 'halfPrice'), 'factor'),
        halfPriceCapMinutes = _m(raw, 'halfPrice').containsKey('capMinutes') ? _d(_m(raw, 'halfPrice'), 'capMinutes') : 1e9,
        climacticTriggerSeconds = raw.containsKey('climacticDisaster') && _m(raw, 'climacticDisaster').containsKey('triggerSeconds') ? _d(_m(raw, 'climacticDisaster'), 'triggerSeconds') : 900.0,
        climacticRepairMinutes = raw.containsKey('climacticDisaster') && _m(raw, 'climacticDisaster').containsKey('repairMinutes') ? _d(_m(raw, 'climacticDisaster'), 'repairMinutes') : 2.5,
        removedSystemCompMinutes = raw.containsKey('migration') && _m(raw, 'migration').containsKey('removedSystemMinutes') ? _d(_m(raw, 'migration'), 'removedSystemMinutes') : 10.0,
        climacticStage1Claimed = raw.containsKey('climacticDisaster') && _m(raw, 'climacticDisaster').containsKey('stage1Claimed') ? _i(_m(raw, 'climacticDisaster'), 'stage1Claimed') : 0,
        climacticMinWarningSeconds = raw.containsKey('climacticDisaster') && _m(raw, 'climacticDisaster').containsKey('minWarningSeconds') ? _d(_m(raw, 'climacticDisaster'), 'minWarningSeconds') : 180.0,
        gemExchangeTier1Cost = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier1Gems') ? _i(_m(raw, 'gemEconomy'), 'tier1Gems') : 40,
        gemExchangeTier1Minutes = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier1Minutes') ? _d(_m(raw, 'gemEconomy'), 'tier1Minutes') : 8.0,
        gemExchangeTier2Cost = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier2Gems') ? _i(_m(raw, 'gemEconomy'), 'tier2Gems') : 100,
        gemExchangeTier2Minutes = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier2Minutes') ? _d(_m(raw, 'gemEconomy'), 'tier2Minutes') : 25.0,
        gemExchangeTier3Cost = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier3Gems') ? _i(_m(raw, 'gemEconomy'), 'tier3Gems') : 250,
        gemExchangeTier3Minutes = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('tier3Minutes') ? _d(_m(raw, 'gemEconomy'), 'tier3Minutes') : 75.0,
        gemExchangeDailyLimit = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('dailyLimit') ? _i(_m(raw, 'gemEconomy'), 'dailyLimit') : 2,
        gemExchangeCooldownSeconds = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('cooldownSeconds') ? _d(_m(raw, 'gemEconomy'), 'cooldownSeconds') : 600.0,
        offline4xGemsCost = raw.containsKey('gemEconomy') && _m(raw, 'gemEconomy').containsKey('offline4xGemsCost') ? _i(_m(raw, 'gemEconomy'), 'offline4xGemsCost') : 40,
        autoCollect = raw.containsKey('autoCollect')
            ? AutoCollectConfig(_m(raw, 'autoCollect'))
            : AutoCollectConfig({'ratio': 0.6, 'interval': 25.0, 'offlineFactor': 0.5, 'freeAfterSeconds': 600.0}),
        requests = requestsJson != null ? RequestsConfig(requestsJson) : null,
        play = raw.containsKey('play') ? PlayConfig(_m(raw, 'play')) : null,
        councilCfg = councilJson != null ? CouncilConfig.fromJson(councilJson) : CouncilConfig.fromJson(const {'nodes': []}),
        regionCfg = regionJson != null ? RegionConfig.fromJson(regionJson) : RegionConfig.fromJson(const {'cities': []}),
        challengesCfg = challengesJson != null ? ChallengeConfig.fromJson(challengesJson) : null,
        landmarksCfg = landmarksJson != null ? LandmarkConfig.fromJson(landmarksJson) : null,
        newTermCfg = newTermJson != null ? NewTermConfig.fromJson(newTermJson) : null,
        calendarCfg = calendarJson != null ? CalendarConfig.fromJson(calendarJson) : null,
        mayorCfg = mayorJson != null ? MayorConfig.fromJson(mayorJson) : null,
        visitorsCfg = visitorsJson != null ? VisitorConfig.fromJson(visitorsJson) : null,
        firstMinute = FirstMinuteConfig.fromJson(firstMinuteJson),
        managers = managersJson != null
            ? ManagersConfig(managersJson)
            : ManagersConfig({
                'maxLevel': 10,
                'cardsToNext': [2, 4, 8, 15, 25, 40, 60, 90, 130],
                'levels': [
                  {'lv': 1, 'income': 0.1},
                  {'lv': 2, 'income': 0.15},
                  {'lv': 3, 'income': 0.2},
                  {'lv': 4, 'income': 0.25},
                  {'lv': 5, 'income': 0.35},
                  {'lv': 6, 'income': 0.45},
                  {'lv': 7, 'income': 0.6},
                  {'lv': 8, 'income': 0.75},
                  {'lv': 9, 'income': 0.85},
                  {'lv': 10, 'income': 1.0},
                ],
                'managers': [],
              }),
        stageCount = _i(raw, 'stageCount') {
    if (stages.length != stageCount) {
      throw FormatException('economy.json says stageCount=$stageCount but ${stages.length} stage files were given');
    }
    for (var i = 0; i < stages.length && i < cities.length; i++) {
      final st = stages[i];
      final c = cities[i];
      if (c.laneWeights.length != st.lanes) {
        throw FormatException('city${i + 1}.json: population.laneWeights needs one entry per building of stage ${st.id}');
      }
      for (final e in c.laneEffects) {
        if (e.lane < 0 || e.lane >= st.lanes) throw FormatException('city${i + 1}.json: lane effect on lane ${e.lane}');
      }
      for (final q in st.quests) {
        final g = q.goal;
        if (g != null) c.checkGoal(g);
      }
    }
  }

  /// [stageJson] = decoded stage1.json .. stageN.json in order. [story] / [achievements] = decoded
  /// story.json / achievements.json (both optional: without them the game has no story / achievements).
  /// [cities] = decoded city1.json .. cityN.json (optional: a stage without one has no City Life layer).
  /// adjacency.json for the city of [stage] (1-based): the shared keys, replaced by its own `stage<N>` block if any.
  static Map<String, dynamic>? _adjacencyOf(Map<String, dynamic>? adjacency, int stage) {
    if (adjacency == null) return null;
    final own = adjacency['stage$stage'];
    return own is Map<String, dynamic> ? {...adjacency, ...own} : adjacency;
  }

  factory EconomyConfig.fromJson(
    Map<String, dynamic> economy,
    List<Map<String, dynamic>> stageJson, {
    Map<String, dynamic>? story,
    Map<String, dynamic>? achievements,
    List<Map<String, dynamic>>? cities,
    Map<String, dynamic>? managers,
    Map<String, dynamic>? council,
    Map<String, dynamic>? region,
    Map<String, dynamic>? adjacency,
    Map<String, dynamic>? requests,
    Map<String, dynamic>? challenges,
    Map<String, dynamic>? landmarks,
    Map<String, dynamic>? newTerm,
    Map<String, dynamic>? calendar,
    Map<String, dynamic>? mayor,
    Map<String, dynamic>? visitors,
    Map<String, dynamic>? firstMinute,
  }) =>
      EconomyConfig(
        economy,
        [for (final s in stageJson) StageConfig(s)],
        story: story == null ? const [] : parseStory(story),
        achievements: achievements == null ? const [] : parseAchievements(achievements),
        cities: cities == null
            ? const []
            : [for (var i = 0; i < cities.length; i++) CityConfig(cities[i], adjacencyJson: _adjacencyOf(adjacency, i + 1))],
        managersJson: managers,
        councilJson: council,
        regionJson: region,
        requestsJson: requests,
        challengesJson: challenges,
        landmarksJson: landmarks,
        newTermJson: newTerm,
        calendarJson: calendar,
        mayorJson: mayor,
        visitorsJson: visitors,
        firstMinuteJson: firstMinute,
      );

  factory EconomyConfig.fromJsonStrings(
    String economy,
    List<String> stageJson, {
    String? story,
    String? achievements,
    List<String>? cities,
    String? managers,
    String? council,
    String? region,
    String? adjacency,
    String? requests,
    String? challenges,
    String? landmarks,
    String? newTerm,
    String? calendar,
    String? mayor,
    String? visitors,
    String? firstMinute,
  }) =>
      EconomyConfig.fromJson(
        json.decode(economy) as Map<String, dynamic>,
        [for (final s in stageJson) json.decode(s) as Map<String, dynamic>],
        story: story == null ? null : json.decode(story) as Map<String, dynamic>,
        achievements: achievements == null ? null : json.decode(achievements) as Map<String, dynamic>,
        cities: cities == null ? null : [for (final c in cities) json.decode(c) as Map<String, dynamic>],
        managers: managers == null ? null : json.decode(managers) as Map<String, dynamic>,
        council: council == null ? null : json.decode(council) as Map<String, dynamic>,
        region: region == null ? null : json.decode(region) as Map<String, dynamic>,
        adjacency: adjacency == null ? null : json.decode(adjacency) as Map<String, dynamic>,
        requests: requests == null ? null : json.decode(requests) as Map<String, dynamic>,
        challenges: challenges == null ? null : json.decode(challenges) as Map<String, dynamic>,
        landmarks: landmarks == null ? null : json.decode(landmarks) as Map<String, dynamic>,
        newTerm: newTerm == null ? null : json.decode(newTerm) as Map<String, dynamic>,
        calendar: calendar == null ? null : json.decode(calendar) as Map<String, dynamic>,
        mayor: mayor == null ? null : json.decode(mayor) as Map<String, dynamic>,
        visitors: visitors == null ? null : json.decode(visitors) as Map<String, dynamic>,
        firstMinute: firstMinute == null ? null : json.decode(firstMinute) as Map<String, dynamic>,
      );

  static int _stageCountOf(String economy) => _i(json.decode(economy) as Map<String, dynamic>, 'stageCount');

  /// Loads economy.json, stage1..N.json, city1..N.json, story.json, achievements.json and managers.json from the asset bundle.
  static Future<EconomyConfig> loadAsset() async {
    const dir = 'assets/config';
    final eco = await rootBundle.loadString('$dir/economy.json');
    final n = _stageCountOf(eco);
    String? mgr;
    try {
      mgr = await rootBundle.loadString('$dir/managers.json');
    } catch (_) {}
    String? cn;
    try {
      cn = await rootBundle.loadString('$dir/council.json');
    } catch (_) {}
    String? rg;
    try {
      rg = await rootBundle.loadString('$dir/region.json');
    } catch (_) {}
    String? rq;
    try {
      rq = await rootBundle.loadString('$dir/requests.json');
    } catch (_) {}
    String? adj;
    try {
      adj = await rootBundle.loadString('$dir/adjacency.json');
    } catch (_) {}
    Future<String?> opt(String name) async {
      try {
        return await rootBundle.loadString('$dir/$name');
      } catch (_) {
        return null;
      }
    }

    return EconomyConfig.fromJsonStrings(
      eco,
      [for (var i = 1; i <= n; i++) await rootBundle.loadString('$dir/stage$i.json')],
      story: await rootBundle.loadString('$dir/story.json'),
      achievements: await rootBundle.loadString('$dir/achievements.json'),
      cities: [for (var i = 1; i <= n; i++) await rootBundle.loadString('$dir/city$i.json')],
      managers: mgr,
      council: cn,
      region: rg,
      adjacency: adj,
      requests: rq,
      challenges: await opt('challenges.json'),
      landmarks: await opt('landmarks.json'),
      newTerm: await opt('new_term.json'),
      calendar: await opt('mayor_calendar.json'),
      mayor: await opt('mayor_achievements.json'),
      visitors: await opt('city_visitors.json'),
      firstMinute: await opt('first_minute.json'),
    );
  }

  /// For tests and simulations (no asset bundle). Stage files (and story.json / achievements.json /
  /// city1..N.json / managers.json when present) are read from the folder of [path].
  static EconomyConfig loadFile([String path = 'assets/config/economy.json']) {
    final file = File(path);
    final eco = file.readAsStringSync();
    final dir = file.parent.path;
    final n = _stageCountOf(eco);
    String? optional(String name) {
      final f = File('$dir/$name');
      return f.existsSync() ? f.readAsStringSync() : null;
    }

    return EconomyConfig.fromJsonStrings(
      eco,
      [for (var i = 1; i <= n; i++) File('$dir/stage$i.json').readAsStringSync()],
      story: optional('story.json'),
      achievements: optional('achievements.json'),
      cities: File('$dir/city1.json').existsSync()
          ? [for (var i = 1; i <= n; i++) File('$dir/city$i.json').readAsStringSync()]
          : null,
      managers: optional('managers.json'),
      council: optional('council.json'),
      region: optional('region.json'),
      adjacency: optional('adjacency.json'),
      requests: optional('requests.json'),
      challenges: optional('challenges.json'),
      landmarks: optional('landmarks.json'),
      newTerm: optional('new_term.json'),
      calendar: optional('mayor_calendar.json'),
      mayor: optional('mayor_achievements.json'),
      visitors: optional('city_visitors.json'),
      firstMinute: optional('first_minute.json'),
    );
  }

  final Map<String, dynamic> raw;
  final List<StageConfig> stages;

  /// Story beats in story order (assets/config/story.json).
  final List<StoryBeat> story;

  /// Lifetime achievements (assets/config/achievements.json).
  final List<AchievementDef> achievements;

  /// City Life config per stage (assets/config/city{N}.json); may be empty (no city layer).
  final List<CityConfig> cities;
  final AutoCollectConfig autoCollect;
  final ManagersConfig managers;

  /// The council tree and the region (assets/config/council.json, region.json); empty when the files are missing.
  final CouncilConfig councilCfg;
  final RegionConfig regionCfg;

  /// Daily / weekly challenges, landmarks and the new term (challenges.json, landmarks.json, new_term.json); null = off.
  final ChallengeConfig? challengesCfg;
  final LandmarkConfig? landmarksCfg;
  final NewTermConfig? newTermCfg;

  /// R8 retention (mayor_calendar.json, mayor_achievements.json, city_visitors.json); null = the system is off.
  final CalendarConfig? calendarCfg;
  final MayorConfig? mayorCfg;
  final VisitorConfig? visitorsCfg;
  /// First-minute UI numbers (assets/config/first_minute.json); defaults when the file is missing.
  final FirstMinuteConfig firstMinute;

  /// Citizen request cards (assets/config/requests.json); null = no requests.
  final RequestsConfig? requests;

  /// Crews, incidents and the finale (economy.json `play`); null in a config without it.
  final PlayConfig? play;
  final int stageCount;
  final double visitMin, visitMax, walkSeconds, anchor;
  final int maxPerLane;

  /// A building stops accruing money once its pending pile is worth this many seconds of its income.
  final double pendingCapSeconds;
  final double comboWindow, comboStep, comboMax;
  final double goldChancePerSec, goldCooldown, goldTtl, goldMult;
  final int goldSpots;
  final double vipChance, vipCooldown, vipWalkSeconds, vipMult;
  final double boostMult, boostSeconds;
  final double offlineCapHours, offlineBaseFactor, offlineMinSeconds;
  final List<double> dailyMinutes;
  final double dailyMinReward;
  final double questRewardSeconds, questMinReward;

  /// Rewarded free-coins ad: reward = max([adCoinsMinReward], [adCoinsMinutes] x nominal income per minute), then
  /// [adCoinsCooldown] seconds of play before the next one, none in the first [adCoinsFirstDelay] s of the first session.
  final double adCoinsMinutes, adCoinsMinReward;

  /// Event-break rewarded interstitial (plan 8.2, automatic, after a main event): reward = max([eventBreakMinReward] (a
  /// stage may set its own `ads.eventBreakMinReward`), [eventBreakMinutes] x the nominal income per minute).
  final double eventBreakMinutes, eventBreakMinReward;

  /// "You need X more" rewarded ad: pays max([lowMoneyOvershoot] x the shortfall, [lowMoneyMinMinutes] of nominal income),
  /// capped at [lowMoneyCapMinutes] of nominal income (never below [lowMoneyMinReward] coins).
  final double lowMoneyMinMinutes, lowMoneyCapMinutes, lowMoneyOvershoot, lowMoneyMinReward;

  /// Half-price upgrade ad: offered for upgrades costing at least [halfPriceMinMinutes] of nominal income;
  /// the player pays [halfPriceFactor] of the price, once, after the reward was earned.
  final double halfPriceMinMinutes, halfPriceFactor;

  /// The half-price ad saves at most this many minutes of the nominal income (the last big levels are not free).
  final double halfPriceCapMinutes;
  final double climacticTriggerSeconds;
  final double climacticMinWarningSeconds;

  /// City 1 only: the finale starts when this many quests are claimed (0 = old rule: shelter unlocked / 15 min).
  final int climacticStage1Claimed;

  /// Minutes of the nominal income paid once for each removed system (investor requests, helicopter) the player had used.
  final double removedSystemCompMinutes;

  /// Minutes of the nominal income one damaged parcel costs to repair after the climactic disaster.
  final double climacticRepairMinutes;
  final int gemExchangeTier1Cost;
  final double gemExchangeTier1Minutes;
  final int gemExchangeTier2Cost;
  final double gemExchangeTier2Minutes;
  final int gemExchangeTier3Cost;
  final double gemExchangeTier3Minutes;
  final int gemExchangeDailyLimit;
  final double gemExchangeCooldownSeconds;
  final int offline4xGemsCost;

  double get avgVisitInterval => (visitMin + visitMax) / 2;
  StageConfig stage(int i) => stages[i.clamp(0, stages.length - 1)];
  int stageCap(int i) => stage(i).cap;

  /// City Life config of stage [i] (0-based), null when the stage has none.
  CityConfig? city(int i) {
    if (cities.isEmpty) return null;
    final k = i.clamp(0, stages.length - 1);
    return k < cities.length ? cities[k] : null;
  }
}

/// UI-facing numbers for the first minute (assets/config/first_minute.json). They change no balance.
class FirstMinuteConfig {
  const FirstMinuteConfig({this.pillReachFactor = 20, this.pillIncomeSeconds = 180});

  factory FirstMinuteConfig.fromJson(Map<String, dynamic>? j) => j == null
      ? const FirstMinuteConfig()
      : FirstMinuteConfig(
          pillReachFactor: ((j['pillReachFactor'] ?? 20) as num).toDouble(),
          pillIncomeSeconds: ((j['pillIncomeSeconds'] ?? 180) as num).toDouble(),
        );

  /// A lot's price pill shows once its price is at most `coins * pillReachFactor + income * pillIncomeSeconds`.
  final double pillReachFactor;

  /// Seconds of current income counted as "soon" in the pill rule.
  final double pillIncomeSeconds;

  /// True when [cost] is within reach of a wallet of [coins] earning [incomePerSec].
  bool reachable(double cost, double coins, double incomePerSec) => cost <= coins * pillReachFactor + incomePerSec * pillIncomeSeconds;
}
