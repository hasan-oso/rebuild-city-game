import 'dart:math' as math;

import 'challenges.dart';
import 'city.dart';
import 'city_visitors.dart';
import 'mayor_achievements.dart';
import 'mayor_calendar.dart';
import 'config.dart';
import 'council.dart';
import 'economy.dart';
import 'landmarks.dart';
import 'new_term.dart';
import 'region.dart';
import 'retention_state.dart';
import 'weekly_sprint.dart';

/// Save format version. Saves with any other version are ignored (fresh game). v3 = Mayor Campaign
/// (new save key too: every v2 player starts from zero).
const int kSaveVersion = 3;

/// Save rework level: 1 = big lane levels, 2 = investor requests / helicopter / citizen voice removed (paid once),
/// 3 = general upgrades and manager levels / cards replaced by the council and the region (migrated once, R4),
/// 4 = challenges, landmarks and the new term (R6; optional blocks, the decor of claimed region milestones is collected),
/// 5 = R8 retention (mayor calendar `mc`, achievements `ma`, visitors `cv`, counters `rc`; optional blocks, an older save
/// loads them empty and loses nothing).
const int kSaveRework = 5;
const int kQuestSlots = 3;

/// Progress counters of the CURRENT stage (reset when a stage starts).
class Stats {
  /// Manual building collections (bubble taps that paid something).
  int collected = 0;
  int vipServed = 0;
  int goldCollected = 0;
  int upgrades = 0;
  int bestCombo = 0;
  int autoCollected = 0;

  void reset() {
    collected = vipServed = goldCollected = upgrades = bestCombo = autoCollected = 0;
  }

  Map<String, dynamic> toJson() => {
        'c': collected,
        'v': vipServed,
        'g': goldCollected,
        'u': upgrades,
        'b': bestCombo,
        'ac': autoCollected,
      };
  void loadJson(Map<String, dynamic> j) {
    collected = (j['c'] ?? 0) as int;
    vipServed = (j['v'] ?? 0) as int;
    goldCollected = (j['g'] ?? 0) as int;
    upgrades = (j['u'] ?? 0) as int;
    bestCombo = (j['b'] ?? 0) as int;
    autoCollected = (j['ac'] ?? 0) as int;
  }
}

/// Lifetime counters: the same counters as [Stats] but NEVER reset by a stage start, plus the
/// stage / building / day counters. Achievements and the story read these.
class LifeStats extends Stats {
  /// Stages finished with "Next stage" (the last stage counts when the game is completed).
  int stagesCompleted = 0;

  /// Buildings built in all stages so far (every stage's free first building counts).
  int buildingsBuilt = 0;

  /// Distinct calendar days the game was played.
  int daysPlayed = 0;

  /// City: house levels finished (every build or upgrade of a house counts), problems solved (paid, fixed by a
  /// building or cleared by their cause going away), the highest population and the best star rating any stage
  /// reached; v3: city buildings finished (builds and upgrades of every type), districts bought and the best
  /// satisfaction (whole points) any stage reached.
  int housesBuilt = 0;
  int problemsSolved = 0;
  int maxPopulation = 0;
  int maxStars = 0;
  int cityBuilt = 0;
  int districtsBought = 0;
  int maxSatisfaction = 0;

  /// Free-coins rewarded ads watched (claimed).
  int adCoins = 0;

  @override
  void reset() {
    super.reset();
    stagesCompleted = buildingsBuilt = daysPlayed = 0;
    housesBuilt = problemsSolved = maxPopulation = maxStars = 0;
    cityBuilt = districtsBought = maxSatisfaction = adCoins = 0;
  }

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'sc': stagesCompleted,
        'bb': buildingsBuilt,
        'dp': daysPlayed,
        'hb': housesBuilt,
        'ps': problemsSolved,
        'mp': maxPopulation,
        'ms': maxStars,
        'cb': cityBuilt,
        'db': districtsBought,
        'mx': maxSatisfaction,
        'ad': adCoins,
      };

  /// Lenient: wrong types become 0 instead of throwing (the optional block never costs a save).
  @override
  void loadJson(Map<String, dynamic> j) {
    int n(String k) => (j[k] is num) ? (j[k] as num).toInt() : 0;
    collected = n('c');
    vipServed = n('v');
    goldCollected = n('g');
    upgrades = n('u');
    bestCombo = n('b');
    autoCollected = n('ac');
    stagesCompleted = n('sc');
    buildingsBuilt = n('bb');
    daysPlayed = n('dp');
    housesBuilt = n('hb');
    problemsSolved = n('ps');
    maxPopulation = n('mp');
    maxStars = n('ms');
    cityBuilt = n('cb');
    districtsBought = n('db');
    maxSatisfaction = n('mx');
    adCoins = n('ad');
  }
}

/// A quest slot: index into the stage's generated quest list + the stat baseline when it appeared.
/// [best] is the highest combo reached since the quest appeared (combo quests only).
class QuestSlotState {
  QuestSlotState(this.index, this.baseline, {this.best = 0});
  final int index;
  final double baseline;
  int best;
  Map<String, dynamic> toJson() => {'i': index, 'b': baseline, 'm': best};
  factory QuestSlotState.fromJson(Map<String, dynamic> j) => QuestSlotState(
        (j['i'] as num).toInt(),
        (j['b'] as num).toDouble(),
        best: ((j['m'] ?? 0) as num).toInt(),
      );
}

class GameState {
  /// A fresh game at the start of [stage] (0-based).
  GameState(EconomyConfig cfg, {int stage = 0}) : slots = List.filled(kQuestSlots, null) {
    startStage(cfg, stage);
  }

  /// Coins in the wallet (stage-local: every stage starts from its own `startCoins`).
  double coins = 0;

  /// Coins earned in the current stage (quest "total" counts this).
  double totalEarned = 0;

  /// 0-based current stage (0..stageCount-1).
  int stage = 0;
  bool gameCompleted = false;

  /// True once the final quest (all buildings at the cap) is satisfied; stays true until
  /// the player advances to the next stage.
  bool stageReady = false;

  /// Per lane (plot order of the stage).
  List<int> levels = [];

  /// Per lane: money waiting to be collected from the building.
  List<double> pending = [];
  /// Auto-collect unlocked status per lane of the current stage.
  List<bool> autoUnlocked = [];

  /// Assigned manager ID (or null) per lane of the current stage.
  List<String?> assignedManagers = [];

  /// Premium currency (gems): persistent across stages.
  int gems = 0;

  /// Date (yyyymmdd) of the current shop daily limits.
  int shopLimitsDate = 0;

  final Stats stats = Stats();

  /// Lifetime counters (never reset by a stage start). Saved as the optional `life` block.
  final LifeStats life = LifeStats();

  /// Ids of the story beats the player has read (saved as `seen`).
  final Set<String> storySeen = <String>{};

  /// Ids of the achievements whose reward was claimed (saved as `ach`).
  final Set<String> claimedAchievements = <String>{};

  /// Free Upgrade for All: ads watched (0..3), cooldown end timestamp, daily count (0..2).
  int freeUpgradeAds = 0;

  /// Total seconds of play over all sessions (saved as `pls`); after `autoCollect.freeAfterSeconds` every building auto-collects.
  double playSeconds = 0.0;

  /// Citizen requests (`rq*` in the save): cards already shown in this cycle, the card waiting for an answer, chain cards
  /// with the play-second they come due, the seconds until the next card, an income boost from an answer.
  final List<String> reqSeen = [];

  /// Best finale rating (0..3) of each stage (the played finale of REWORK_PLAN 3.3).
  final List<int> finaleStars = [0, 0, 0, 0, 0];

  /// Guided start (REWORK_PLAN 4.5): step 0..5, 6 = done / skipped. Only a brand-new game starts at 0 (`GameSave.load`); a
  /// state built any other way, and every published save, counts as done.
  int guide = 6;

  /// Quests claimed when the last step began (the last step wants one more).
  int guideBase = 0;
  String? reqPending;
  final Map<String, double> reqDue = {};
  double reqTimer = 0;
  double reqBoostPct = 0;
  double reqBoostLeft = 0;
  int reqAnswered = 0;

  /// The city council (permanent tree bought with stars, saved as `cn`) and the region (the five cities and their
  /// stars, saved as `rg`). Both survive every stage start.
  CouncilState council = CouncilState();
  RegionState region = RegionState();

  /// R6: daily / weekly challenges (`ch`), the seed that makes them the same on a reinstall (`chs`), the weekly sprint
  /// in progress (`wsp`), the decor collection (`dco`), landmark projects (`lm`) and the new-term state (`nt`).
  ChallengeState challenges = ChallengeState();
  int challengeSeed = 0;
  WeeklySprint? sprint;
  final Set<String> decor = {};

  /// The decor pieces put on the spots (`dcs`, a subset of [decor]) and the district managers by district (`dmg`).
  final List<String> decorShown = [];
  final Map<String, String> districtMgr = {};
  LandmarkState landmarks = LandmarkState();

  /// Rewarded speed-ups used on the stage under construction, per landmark id (`lma`).
  final Map<String, int> landmarkAdUses = {};
  NewTermState newTerm = NewTermState();

  /// R8: mayor calendar, mayor achievements and rank, city visitors and their counters (saved as `mc`, `ma`, `cv`, `rc`).
  RetentionState ret = RetentionState();

  /// Runtime only (not saved): seconds since the last 1 s meta step and the coins counted so far (challenge metrics).
  double metaAccum = 0;
  double metaLastEarned = 0;

  /// Daily council perks: the day (yyyymmdd) the counters below belong to, free moves and free incident fixes used.
  int perkDay = 0;
  int freeMovesUsed = 0;
  int freeFixesUsed = 0;

  /// Gem Economy: coin exchanges today (max 2), last exchange timestamp (cooldown 10m).
  int gemExchangesToday = 0;
  double lastGemExchangeTime = -1e9;

  int maxObservedDateKey = 0;

  /// Checks and resets daily shop counters if [todayKey] (yyyymmdd) differs from [shopLimitsDate].
  void checkShopDailyReset(int todayKey) {
    if (todayKey > maxObservedDateKey) {
      maxObservedDateKey = todayKey;
    }
    // Anti-tamper: if clock was moved backwards, refuse reset
    if (todayKey < maxObservedDateKey) {
      return;
    }
    if (todayKey != shopLimitsDate) {
      shopLimitsDate = todayKey;
      gemExchangesToday = 0;
    }
  }

  /// Date (yyyymmdd) of the last day counted in `life.daysPlayed` (saved as `lpd`).
  int lastPlayDate = 0;

  /// Set by [GameState.fromJson] for a save written before lifetime stats existed (no `life` block):
  /// the engine then marks the story beats the player has obviously lived through as read.
  bool legacyStoryBackfill = false;

  /// The city of the current stage (saved as the optional `city` block, reset when a stage starts).
  CityState city = CityState.fresh(null);

  /// Set by [GameState.fromJson] for a save written before City Life (no `city` block): the city starts
  /// fresh and the city beats of the stages already behind the player go straight into the chronicle.
  bool legacyCityBackfill = false;

  List<QuestSlotState?> slots;

  /// How many normal quests of the current stage were handed out / claimed.
  int questsHandedOut = 0;
  int questsClaimed = 0;
  bool finalHandedOut = false;

  /// Daily reward: local date (yyyymmdd) of last claim and the day index (0..6) claimed then.
  int lastDailyDate = 0;
  int dailyDay = -1;

  /// Seconds of income boost remaining.
  double boostLeft = 0;

  /// Seconds of play before the next free-coins ad may be offered (saved as the remaining value, no timestamp).

  int lastSavedMs = 0;
  int firstLaunchMs = 0;
  int sessions = 0;

  /// '' = follow the phone, otherwise 'ar' | 'tr' | 'en'.
  String localeCode = '';
  bool soundOn = true;

  /// Background music switch (saved as 'mus'; saves without it load with music on).
  bool musicOn = true;

  /// Resets all stage-local progress to the beginning of [stage]: start coins, the free building at
  /// level 1, nothing pending, no automation, no stats, no quests handed out, a fresh city.
  /// Settings, daily reward, boost and timestamps are untouched.
  /// This stage's lanes use the R8 level tables (saved as `r8l`); a save without the marker has old level numbers that are mapped on load.
  bool laneTable = false;

  void startStage(EconomyConfig cfg, int stage) {
    final st = cfg.stage(stage);
    this.stage = stage.clamp(0, cfg.stageCount - 1);
    coins = st.startCoins;
    totalEarned = 0;
    stageReady = false;
    levels = List.filled(st.lanes, 0);
    levels[st.freeBuilding] = 1;
    laneTable = st.hasLaneTables;
    life.buildingsBuilt++;
    pending = List.filled(st.lanes, 0.0);
    autoUnlocked = List.generate(st.lanes, (lane) => st.isFreeAuto(lane));
    assignedManagers = List.filled(st.lanes, null);
    districtMgr.clear(); // the districts of the new city are not bought yet
    stats.reset();
    for (var i = 0; i < slots.length; i++) {
      slots[i] = null;
    }
    questsHandedOut = 0;
    questsClaimed = 0;
    finalHandedOut = false;
    city = CityState.fresh(cfg.city(this.stage));
  }

  /// A save from before lifetime stats existed: start the lifetime counters from what that save knows
  /// (the current stage's counters, the stages already behind it, the buildings standing).
  void _seedLifeFromStage(EconomyConfig cfg) {
    life.collected = stats.collected;
    life.vipServed = stats.vipServed;
    life.goldCollected = stats.goldCollected;
    life.upgrades = stats.upgrades;
    life.bestCombo = stats.bestCombo;
    life.autoCollected = stage >= 1 ? (stats.autoCollected > 0 ? stats.autoCollected : 1) : stats.autoCollected;
    life.stagesCompleted = stage + (gameCompleted ? 1 : 0);
    var built = levels.where((l) => l > 0).length;
    for (var i = 0; i < stage; i++) {
      built += cfg.stage(i).lanes;
    }
    life.buildingsBuilt = built;
    life.daysPlayed = 0;
  }

  Map<String, dynamic> toJson() => {
        'v': kSaveVersion,
        if (laneTable) 'r8l': 1,
        'rw': kSaveRework, // 1 = lanes on the big-level scale, 2 = investor requests / helicopter / citizen voice removed
        'stage': stage,
        'done': gameCompleted,
        'ready': stageReady,
        'coins': coins,
        'total': totalEarned,
        'levels': levels,
        'pending': pending,
        'auto': autoUnlocked,
        'mgrAssigned': assignedManagers,
        'gems': gems,
        'sld': shopLimitsDate,
        'mod': maxObservedDateKey,
        'gxt': gemExchangesToday,
        'lgx': lastGemExchangeTime,
        'fua': freeUpgradeAds,
        'pls': playSeconds,
        'rqs': reqSeen,
        'fst': finaleStars,
        'gd': guide,
        'gdb': guideBase,
        'rqp': reqPending,
        'rqd': reqDue,
        'rqt': reqTimer,
        'rqbp': reqBoostPct,
        'rqbl': reqBoostLeft,
        'rqa': reqAnswered,
        'cn': council.toJson(),
        'rg': region.toJson(),
        'ch': challenges.toJson(),
        'chs': challengeSeed,
        if (sprint != null) 'wsp': sprint!.toJson(),
        'dco': decor.toList()..sort(),
        if (decorShown.isNotEmpty) 'dcs': decorShown,
        if (districtMgr.isNotEmpty) 'dmg': districtMgr,
        'lm': landmarks.toJson(),
        if (landmarkAdUses.isNotEmpty) 'lma': landmarkAdUses,
        'nt': newTerm.toJson(),
        'mc': ret.calendar.toJson(),
        'ma': ret.mayor.toJson(),
        'cv': ret.visitors.toJson(),
        'rc': ret.counterJson(),
        'pk': {'d': perkDay, 'm': freeMovesUsed, 'f': freeFixesUsed},
        'stats': stats.toJson(),
        'life': life.toJson(),
        'seen': storySeen.toList(),
        'ach': claimedAchievements.toList(),
        'lpd': lastPlayDate,
        'slots': [for (final s in slots) s?.toJson()],
        'qh': questsHandedOut,
        'qc': questsClaimed,
        'qf': finalHandedOut,
        'dd': lastDailyDate,
        'dday': dailyDay,
        'boost': boostLeft,
        'saved': lastSavedMs,
        'first': firstLaunchMs,
        'sess': sessions,
        'loc': localeCode,
        'snd': soundOn,
        'mus': musicOn,
        'city': city.toJson(),
      };

  /// Throws [FormatException] for any save that is not version [kSaveVersion].
  factory GameState.fromJson(EconomyConfig cfg, Map<String, dynamic> j) {
    if (j['v'] != kSaveVersion) {
      throw FormatException('unsupported save version ${j['v']}');
    }
    final stage = ((j['stage'] ?? 0) as int).clamp(0, cfg.stageCount - 1);
    final st = cfg.stage(stage);
    final s = GameState(cfg, stage: stage);
    s.gameCompleted = j['done'] == true;
    s.stageReady = j['ready'] == true && !s.gameCompleted;
    s.coins = (j['coins'] as num?)?.toDouble() ?? s.coins;
    s.totalEarned = (j['total'] as num?)?.toDouble() ?? 0;
    final lv = (j['levels'] as List?)?.cast<num>();
    final lmaps = st.levelMaps;
    final remap = lmaps.isNotEmpty && j['r8l'] == null;
    s.laneTable = lmaps.isNotEmpty;
    // A save from before the 10-big-level lanes: 50 old levels = 10 new ones (rounded up: nothing is lost).
    final oldCap = st.oldLaneCap;
    final published = lmaps.isNotEmpty ? lmaps[0].length - 1 : st.cap; // lane cap of the published 10-level lanes
    final convert = ((j['rw'] ?? 0) as num) < 1 && oldCap > published && lv != null && lv.any((x) => x > 0);
    if (lv != null) {
      for (var i = 0; i < s.levels.length && i < lv.length; i++) {
        final x = lv[i].toInt();
        s.levels[i] = (remap && i < lmaps.length ? lmaps[i][(convert ? (x * published / oldCap).ceil() : x).clamp(0, published)] : convert ? (x * st.cap / oldCap).ceil() : x).clamp(0, st.cap);
      }
    }
    final pe = (j['pending'] as List?)?.cast<num>();
    if (pe != null) {
      for (var i = 0; i < s.pending.length && i < pe.length; i++) {
        s.pending[i] = pe[i].toDouble().clamp(0.0, double.maxFinite);
      }
    }
    if (j['auto'] is List) {
      final aList = (j['auto'] as List).cast<dynamic>();
      s.autoUnlocked = List.generate(
        st.lanes,
        (i) => i < aList.length ? aList[i] == true : st.isFreeAuto(i),
      );
    } else {
      // Save migration from legacy 'acc' / 'mgr'
      s.autoUnlocked = List.generate(st.lanes, (i) => st.isFreeAuto(i));
      final acc = j['acc'] as List?;
      if (acc != null) {
        var refund = 0.0;
        for (var i = 0; i < st.lanes && i < acc.length; i++) {
          final m = acc[i] as Map<String, dynamic>?;
          if (m != null && m['o'] == true) {
            if (!st.isAlwaysManual(i)) {
              s.autoUnlocked[i] = true;
            }
            final bCost = st.buildings[i].baseCost;
            refund += bCost * 60;
            final r = (m['r'] ?? 0) as int;
            final sp = (m['s'] ?? 0) as int;
            refund += bCost * (r * 100 + sp * 80);
          }
        }
        if (j['mgr'] == true) {
          refund += 5000000;
        }
        s.coins += refund;
      }
    }
    if (j['mgrAssigned'] is List) {
      final mList = j['mgrAssigned'] as List;
      s.assignedManagers = List.generate(
        st.lanes,
        (i) => i < mList.length ? (mList[i] as String?) : null,
      );
    }
    s.gems = ((j['gems'] ?? 0) as num).toInt() + (convert ? st.migrationGems : 0);
    s.shopLimitsDate = ((j['sld'] ?? 0) as num).toInt();
    s.maxObservedDateKey = ((j['mod'] ?? 0) as num).toInt();
    s.gemExchangesToday = ((j['gxt'] ?? 0) as num).toInt();
    s.lastGemExchangeTime = ((j['lgx'] ?? -1e9) as num).toDouble();
    s.freeUpgradeAds = ((j['fua'] ?? 0) as num).toInt();
    s.playSeconds = ((j['pls'] ?? 0.0) as num).toDouble();
    if (j['rqs'] is List) s.reqSeen.addAll((j['rqs'] as List).whereType<String>());
    if (j['fst'] is List) {
      final f = j['fst'] as List;
      for (var i = 0; i < f.length && i < s.finaleStars.length; i++) {
        s.finaleStars[i] = (f[i] as num).toInt().clamp(0, 3);
      }
    }
    s.guide = ((j['gd'] ?? 6) as num).toInt().clamp(0, 6);
    s.guideBase = ((j['gdb'] ?? 0) as num).toInt();
    s.reqPending = j['rqp'] as String?;
    if (j['rqd'] is Map) {
      for (final e in (j['rqd'] as Map).entries) {
        if (e.key is String && e.value is num) s.reqDue[e.key as String] = (e.value as num).toDouble();
      }
    }
    s.reqTimer = ((j['rqt'] ?? 0.0) as num).toDouble();
    s.reqBoostPct = ((j['rqbp'] ?? 0.0) as num).toDouble();
    s.reqBoostLeft = ((j['rqbl'] ?? 0.0) as num).toDouble();
    s.reqAnswered = ((j['rqa'] ?? 0) as num).toInt();
    if (j['stats'] is Map<String, dynamic>) s.stats.loadJson(j['stats'] as Map<String, dynamic>);
    final sl = j['slots'] as List?;
    if (sl != null) {
      for (var i = 0; i < s.slots.length && i < sl.length; i++) {
        s.slots[i] = sl[i] == null ? null : QuestSlotState.fromJson(sl[i] as Map<String, dynamic>);
      }
    }
    s.questsHandedOut = (j['qh'] ?? 0) as int;
    s.questsClaimed = (j['qc'] ?? 0) as int;
    s.finalHandedOut = j['qf'] == true;
    s.lastDailyDate = (j['dd'] ?? 0) as int;
    s.dailyDay = (j['dday'] ?? -1) as int;
    s.boostLeft = (j['boost'] as num?)?.toDouble() ?? 0;
    s.lastSavedMs = (j['saved'] ?? 0) as int;
    s.firstLaunchMs = (j['first'] ?? 0) as int;
    s.sessions = (j['sess'] ?? 0) as int;
    s.localeCode = (j['loc'] ?? '') as String;
    s.soundOn = j['snd'] != false;
    s.musicOn = j['mus'] != false;
    // Optional blocks (saves from before the story update have none of them).
    if (j['life'] is Map<String, dynamic>) {
      s.life.loadJson(j['life'] as Map<String, dynamic>);
    } else {
      s._seedLifeFromStage(cfg);
      s.legacyStoryBackfill = true;
    }
    if (j['seen'] is List) s.storySeen.addAll((j['seen'] as List).whereType<String>());
    if (j['ach'] is List) s.claimedAchievements.addAll((j['ach'] as List).whereType<String>());
    s.lastPlayDate = j['lpd'] is num ? (j['lpd'] as num).toInt() : 0;
    if (j['city'] is Map<String, dynamic>) {
      s.city = CityState.fromJson(cfg.city(stage), j['city'] as Map<String, dynamic>);
    } else {
      s.legacyCityBackfill = true;
    }
    // R4: council, region and the daily perk counters (optional blocks; a clean default when missing).
    s.council = CouncilState.fromJson(j['cn'] is Map ? (j['cn'] as Map).cast<String, dynamic>() : null)..sanitize(cfg.councilCfg);
    s.region = RegionState.fromJson(j['rg'] is Map ? (j['rg'] as Map).cast<String, dynamic>() : null);
    // R6: challenges, sprint, decor, landmarks, new term (all optional blocks).
    Map<String, dynamic>? blk(String k) => j[k] is Map ? (j[k] as Map).cast<String, dynamic>() : null;
    s.challenges = ChallengeState.fromJson(blk('ch'));
    s.challengeSeed = j['chs'] is num ? (j['chs'] as num).toInt() : 0;
    s.sprint = WeeklySprint.fromJson(blk('wsp'));
    if (j['dco'] is List) s.decor.addAll((j['dco'] as List).whereType<String>());
    if (j['dcs'] is List) s.decorShown.addAll((j['dcs'] as List).whereType<String>().where(s.decor.contains));
    if (j['dmg'] is Map) {
      for (final e in (j['dmg'] as Map).entries) {
        if (e.key is String && e.value is String) s.districtMgr[e.key as String] = e.value as String;
      }
    }
    s.landmarks = LandmarkState.fromJson(blk('lm'));
    if (cfg.landmarksCfg != null) s.landmarks.sanitize(cfg.landmarksCfg!);
    if (j['lma'] is Map) {
      for (final e in (j['lma'] as Map).entries) {
        if (e.value is num) s.landmarkAdUses[e.key.toString()] = (e.value as num).toInt();
      }
    }
    s.newTerm = NewTermState.fromJson(blk('nt'));
    // R8 retention (optional blocks; every reader is tolerant, a missing block is an empty system).
    s.ret.calendar = CalendarState.fromJson(j['mc']);
    s.ret.mayor = MayorState.fromJson(j['ma']);
    s.ret.visitors = VisitorState.fromJson(j['cv']);
    s.ret.loadCounters(j['rc']);
    if (j['pk'] is Map) {
      final pk = j['pk'] as Map;
      s.perkDay = pk['d'] is num ? (pk['d'] as num).toInt() : 0;
      s.freeMovesUsed = pk['m'] is num ? (pk['m'] as num).toInt() : 0;
      s.freeFixesUsed = pk['f'] is num ? (pk['f'] as num).toInt() : 0;
    }
    // R4 migration (runs once: the saved `rw` becomes 3): the 15 general upgrades become free council levels, the
    // levels they cannot hold and the old manager levels / cards pay gems (capped), the finished stages become
    // finished cities of the region. Nothing is taken away: coins, gems, buildings and quests stay as they were.
    if (((j['rw'] ?? 0) as num) < 3) {
      Map<String, int> ints(dynamic m) => m is Map
          ? {for (final e in m.entries) if (e.value is num) e.key.toString(): (e.value as num).toInt()}
          : <String, int>{};
      final m = cfg.councilCfg.migrateLegacy(
        generalUpgrades: ints(j['gu']),
        managerLevels: ints(j['mgrLv']),
        managerCards: ints(j['mgrCd']),
      );
      s.council.applyMigration(m);
      s.gems += m.gems;
      final done = math.max(s.life.stagesCompleted, stage + (s.gameCompleted ? 1 : 0));
      s.region.migrateLegacy(cfg.regionCfg, stagesCompleted: math.min(done, cfg.stageCount), finaleStars: s.finaleStars);
    }
    // R6 migration (runs once: the saved `rw` becomes 4): the decor of region milestones claimed before the collection
    // existed is added to it. The other R6 blocks start clean; their seeds are made at the first refresh.
    if (((j['rw'] ?? 0) as num) < 4) {
      for (final m in cfg.regionCfg.milestones) {
        if (s.region.claimedMilestones.contains(m.id) && m.decor.isNotEmpty) s.decor.add(m.decor);
      }
    }
    // R2: the three removed systems pay once: 10 minutes of the nominal income for each one the player had used.
    if (((j['rw'] ?? 0) as num) < 2) {
      final used = (j['cir'] is List && (j['cir'] as List).isNotEmpty ? 1 : 0) +
          (j['hps'] is num && (j['hps'] as num) < 600 && s.life.collected > 0 ? 1 : 0);
      if (used > 0) s.coins += Economy(cfg).nominalRate(s) * 60 * cfg.removedSystemCompMinutes * used;
    }
    return s;
  }
}
