import 'dart:io';
import 'dart:math' as math;

import 'package:omranha/config/ads_config.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/state.dart';

/// How a simulated player treats general city upgrades.
enum GeneralUpgradeStyle {
  none,
  balanced,
  all,
}

/// How a simulated player treats the city.
enum CityStyle {
  /// Follows the scenario, builds services / houses by need (payback against the upgrades), solves problems,
  /// buys districts when it runs out of parcels, picks the best rent policy.
  mayor,

  /// Never touches the city (no building, no problem solving, no district).
  ignore,

  /// Builds and upgrades everything it can, on every parcel, and buys every district as soon as it can.
  overbuild,
}

/// How a simulated player behaves.
///
/// Every [period] seconds the bot has a "session": it taps every building bubble (smallest pile first so the
/// biggest one gets the best combo step), then the VIP and the gold coin, claims quests and buys upgrades and city
/// items. For [watch] seconds after the session start it keeps looking at the screen (once per second) and grabs a
/// VIP / gold coin that would be gone before the next session.
class BotProfile {
  const BotProfile(this.name,
      {required this.period,
      required this.watch,
      required this.expectedMult,
      this.city = CityStyle.mayor,
      this.firstSession = 0,
      this.stageCapHours = 4,
      this.onlyStage = false,
      this.ads = false,
      this.adFraction = 1.0,
      this.adGap = 60,
      this.adGems = false,
      this.swapGems = false,
      this.gemEconomy = false,
      this.generalUpgrades = GeneralUpgradeStyle.none,
      this.ignoreNeighbors = false,
      this.avoidTypes = const {},
      this.wantTypes = const {},
      this.maxCount = const {},
      this.crews = true,
      this.finaleCrews = true,
      this.retention = false,
      this.worstAnswers = false});

  final String name;
  final CityStyle city;
  final GeneralUpgradeStyle generalUpgrades;

  /// Picks the first free lot of the building's own zone (the lot colours) instead of reading the neighbourhood preview.
  final bool ignoreNeighbors;

  /// City building types this player never builds on his own (scenario goals still force them): a strategy.
  final Set<String> avoidTypes;

  /// City building types this player builds early, this many of each, whatever their payback: a strategy.
  final Map<String, int> wantTypes;

  /// Voluntary (not scenario-forced) builds of a type stop at this many buildings: a strategy that keeps its lots free.
  final Map<String, int> maxCount;

  /// Sends crews to the small incidents it sees in a session (a player who ignores them is the `crews: false` one).
  final bool crews;

  /// Plays the finale too: picks two preparations and sends crews to the wave incidents (false = the old timed finale).
  final bool finaleCrews;

  /// Answers every citizen request with the choice the request value rates LOWER (the careless player of the stakes test).
  final bool worstAnswers;

  /// Seconds between two sessions.
  final double period;

  /// When the first session happens (seconds after the game starts).
  final double firstSession;

  /// Seconds after a session start during which the player still watches the screen.
  final double watch;

  /// Manual bonus factor (combo, gold, VIP) the bot assumes when it estimates its income.
  final double expectedMult;

  /// Give up on a stage after this many hours.
  final double stageCapHours;

  /// Play only the stage the engine starts in (stop when it is done).
  final bool onlyStage;

  /// Watches every rewarded ad the game offers (free coins, doubled quest rewards, low-money strip, half-price
  /// upgrade), at most one per [adGap] seconds, with the real cooldowns / daily maximum of AdsConfig and economy.json.
  final bool ads;

  /// Fraction of offers the player accepts (1.0 for Bot A, 0.5 for Bot C).
  final double adFraction;

  /// Seconds between two ads the player is willing to watch.
  final double adGap;

  /// Watches the rewarded ad for gems up to its daily limit.
  final bool adGems;

  /// Whether the bot swaps gems for coins whenever affordable at the best available rate.
  final bool swapGems;

  /// Whether this bot tests the gem economy (claims daily gift and lucky wheel).
  final bool gemEconomy;

  /// R8: claims everything the retention systems give (today's calendar gift, every reached medal, the first option of
  /// every visitor, never an ad double). False = the same player who ignores all three.
  final bool retention;

  bool get mayor => city == CityStyle.mayor;

  /// The same player with [retention] set.
  BotProfile withRetention([bool v = true]) => BotProfile(name,
      period: period,
      watch: watch,
      expectedMult: expectedMult,
      city: city,
      firstSession: firstSession,
      stageCapHours: stageCapHours,
      onlyStage: onlyStage,
      ads: ads,
      adFraction: adFraction,
      adGap: adGap,
      adGems: adGems,
      swapGems: swapGems,
      gemEconomy: gemEconomy,
      generalUpgrades: generalUpgrades,
      ignoreNeighbors: ignoreNeighbors,
      avoidTypes: avoidTypes,
      wantTypes: wantTypes,
      maxCount: maxCount,
      crews: crews,
      finaleCrews: finaleCrews,
      retention: v,
      worstAnswers: worstAnswers);

  /// The same player, but the run stops when the stage the engine starts in is done (used to play each stage on its own,
  /// from its own start, in parallel test files).
  BotProfile stageOnly() => BotProfile(name,
      period: period,
      watch: watch,
      expectedMult: expectedMult,
      city: city,
      firstSession: firstSession,
      stageCapHours: stageCapHours,
      onlyStage: true,
      ads: ads,
      adFraction: adFraction,
      adGap: adGap,
      adGems: adGems,
      swapGems: swapGems,
      gemEconomy: gemEconomy,
      generalUpgrades: generalUpgrades,
      ignoreNeighbors: ignoreNeighbors,
      avoidTypes: avoidTypes,
      wantTypes: wantTypes,
      maxCount: maxCount,
      crews: crews,
      finaleCrews: finaleCrews,
      retention: retention,
      worstAnswers: worstAnswers);

  /// R1 strategies of city 1: a green city (no trade buildings of its own) and a commercial one (no extra parks).
  static const green = BotProfile('green', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, stageCapHours: 8, ads: true, adGap: 180, avoidTypes: {'shop', 'workshop'}, wantTypes: {'park': 2}, maxCount: {});
  static const commercial = BotProfile('commercial', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, stageCapHours: 8, ads: true, adGap: 180, wantTypes: {'shop': 3, 'workshop': 2}, maxCount: {'house': 4, 'school': 1, 'clinic': 1, 'park': 2});

  /// (ب) Active ideal player without ads
  static const ideal = BotProfile('ideal', period: 4, watch: 4, expectedMult: 1.4);

  /// (أ) Active ideal player with all optional rewarded ads
  static const idealAds = BotProfile('ideal+ads', period: 4, watch: 4, expectedMult: 1.4, ads: true, adGap: 180);

  /// (ج) Active ideal player accepting 50% of ad offers
  static const ideal50Ads = BotProfile('ideal+50%ads', period: 4, watch: 4, expectedMult: 1.4, ads: true, adFraction: 0.5, adGap: 180);

  /// Bot «مبدّل جواهر» (يحوّل كل جواهره إلى نقود بأفضل سعر متاح كل ما أمكن - مجاني بلا إعلانات)
  static const gemSwapper = BotProfile('gemSwapper', period: 4, watch: 4, expectedMult: 1.4, swapGems: true, gemEconomy: true);

  /// Bot «مبدّل جواهر مع إعلانات» (مع جواهر الإعلانات ضمن حدودها اليومية)
  static const gemSwapperAds = BotProfile('gemSwapper+adGems', period: 4, watch: 4, expectedMult: 1.4, adGems: true, swapGems: true, gemEconomy: true);

  /// Bot «بلا جواهر» (لا ينفقها)
  static const noGems = BotProfile('noGems', period: 4, watch: 4, expectedMult: 1.4, swapGems: false, gemEconomy: true);

  /// Bot «المستعد المتوازن» (balancedPrepared)
  static const balancedPrepared = BotProfile(
    'balancedPrepared',
    period: 4,
    watch: 4,
    expectedMult: 1.4,
    generalUpgrades: GeneralUpgradeStyle.balanced,
  );

  /// Bot «المحمي بالكامل» (allProtection)
  static const allProtection = BotProfile(
    'allProtection',
    period: 4,
    watch: 4,
    expectedMult: 1.4,
    generalUpgrades: GeneralUpgradeStyle.all,
  );

  /// Bot «غير المستعد» (unprepared)
  static const unprepared = BotProfile(
    'unprepared',
    period: 4,
    watch: 4,
    expectedMult: 1.4,
    generalUpgrades: GeneralUpgradeStyle.none,
    finaleCrews: false,
  );

  /// (أ) Attack Bot: «مُغرِق إعلانات» (adFlooder)
  static const adFlooder = BotProfile('adFlooder', period: 2, watch: 2, expectedMult: 1.4, ads: true, adGap: 0, adGems: true, gemEconomy: true);

  /// (ب) Attack Bot: «مستغل الجواهر والكؤوس والهدايا والمهام» (rewardExploiter)
  static const rewardExploiter = BotProfile('rewardExploiter', period: 2, watch: 2, expectedMult: 1.4, gemEconomy: true);

  /// (ج) Attack Bot: «مستغل التبديل» (gemExchangeExploiter)
  static const gemExchangeExploiter = BotProfile('gemExchangeExploiter', period: 2, watch: 2, expectedMult: 1.4, swapGems: true, gemEconomy: true);

  /// (د) Attack Bot: «المزيج الهجومي» (speedrunAttackCombo)
  static const speedrunAttackCombo = BotProfile('speedrunAttackCombo', period: 2, watch: 2, expectedMult: 1.4, ads: true, adGap: 0, adGems: true, swapGems: true, gemEconomy: true);

  /// [casual] that also watches the rewarded ads.
  static const casualAds = BotProfile('casual+ads', period: 60, watch: 8, expectedMult: 1.25, firstSession: 20, ads: true);

  /// Taps once per minute and then watches for 8 s (and runs the city then).
  static const casual = BotProfile('casual', period: 60, watch: 8, expectedMult: 1.25, firstSession: 20);

  /// Taps like [ideal] but builds everything everywhere (upkeep!).
  static const overbuilder = BotProfile('overbuild', period: 4, watch: 4, expectedMult: 1.4, city: CityStyle.overbuild);

  /// Taps like [ideal] but never touches the city; plays one stage for at most [hours].
  static BotProfile ignorer({double hours = 1.5}) =>
      BotProfile('ignorer', period: 4, watch: 4, expectedMult: 1.4, city: CityStyle.ignore, onlyStage: true, stageCapHours: hours);
}

/// What happened in one stage (each stage starts from zero).
class StageResult {
  StageResult(this.stage);
  final int stage;

  /// Seconds since the stage started.
  final Map<String, double> marks = {};
  final List<String> questLog = [];
  final List<String> cityLog = [];

  /// Key 'L0@25' (lane @ level) -> seconds when a building first reached that level.
  final Map<String, double> levelMarks = {};
  bool finished = false;

  /// Seconds the stage lasted (until StageReady, or until the bot gave up).
  double duration = 0;
  int upgradesBought = 0;
  double earned = 0;
  double endRate = 0;

  /// Every purchase: seconds since the stage started, kind (build | cbuild | cup | district | solve | gup), type, and its
  /// price in seconds of the nominal income at that moment.
  final List<(double, String, String, double)> actions = [];

  /// One sample per sim minute: (seconds, coins earned in the stage, nominal income per minute, city income multiplier, satisfaction).
  final List<(double, double, double, double, double)> trace = [];

  /// Longest time (s) without any purchase while playing, and when it started.
  double maxGap = 0;
  double maxGapAt = 0;

  /// City at the end of the stage.
  final Map<String, double> city = {};

  /// Integral of the city income multiplier / satisfaction over the stage (divide by duration for the average).
  double multSeconds = 0;
  double satSeconds = 0;
  int problemsSpawned = 0;
  int problemsSolved = 0;
  double rentEarned = 0;
  int cityBuilds = 0;

  /// Coins spent on city buildings, districts and problems.
  double citySpent = 0;

  double disasterDamageIncurred = 0;
  double disasterProtectionSpent = 0;
  double disasterRepairSpent = 0;
  Map<String, double> sources = {};
  Map<String, int> adCounts = {};

  /// Seconds since the stage started at which the bot watched a voluntary rewarded ad (R6 measure).
  final List<double> adTimes = [];

  /// Seconds since the stage started of each event-break ad taken (plan 8.2) and of each ad of the timed scheduler
  /// (plain interstitial / rewarded interstitial slots; counted, their boost is not applied).
  final List<double> breakTimes = [];
  final List<double> schedPlainTimes = [];
  final List<double> schedRewardedTimes = [];
  double disasterWarnTime = 0.0;
  double disasterResolvedTime = 0.0;

  /// Why the stage did not finish (ignorer): the final objectives still open.
  String stall = '';
}

class BotResult {
  BotResult(this.profile, this.seed);
  final BotProfile profile;
  final int seed;
  final List<StageResult> stages = [];
  bool completed = false;
  double endTime = 0;

  double get totalDisasterDamage => stages.fold(0.0, (s, st) => s + st.disasterDamageIncurred);
  double get totalDisasterProtection => stages.fold(0.0, (s, st) => s + st.disasterProtectionSpent);
  double get totalDisasterRepair => stages.fold(0.0, (s, st) => s + st.disasterRepairSpent);
  double get totalEarned => stages.fold(0.0, (s, st) => s + st.earned);

  double? mark(int stage, String key) => stage < stages.length ? stages[stage].marks[key] : null;
}

/// One thing the bot could buy next.
class _Cand {
  _Cand(this.kind, this.lane, this.cost, this.payback, {this.id = '', this.parcel = -1, this.type = ''});
  final String kind; // build | acc | range | speed | mgr | cbuild | cup | district | solve
  final int lane;
  final double cost;
  final double payback; // seconds (cost / extra coins per second)
  final String id; // district / problem id
  final int parcel;
  final String type;
}

/// A greedy payback bot on top of [GameEngine].
///
/// Buying policy: one more building level (or a few, up to the next milestone multiplier) gets a payback = cost /
/// extra coins per second; city items get theirs from [GameEngine.previewBuild] (income multiplier and budget after
/// vs before). The bot buys the best affordable payback, but saves up (up to [maxWait]) for a clearly better one.
/// Automation is only bought when an automation quest needs it, and the scenario's city steps (open city quests,
/// scripted problems, the final objectives) are forced the same way, as soon as affordable within [forcedWait] s.
/// Every stage ends with StageReady; the bot then calls advanceStage() right away. City purchases work at once
/// (the construction site is cosmetic), so the bot never waits for a building.
class Bot {
  Bot(this.engine, this.profile);

  final GameEngine engine;
  final BotProfile profile;

  static const dt = 0.1;
  static const watchStep = 1.0;

  /// Never save up for longer than this (seconds of income) for a better item.
  static const maxWait = 1800.0;

  /// Quest-required automation / city steps are waited for when affordable within this many seconds of income.
  static const forcedWait = 90.0;

  /// City purchases slower than this payback are never bought (unless forced).
  static const cityPayback = 3600.0;

  GameState get s => engine.s;
  EconomyConfig get cfg => engine.cfg;

  late final BotResult result;

  /// Probe hook: called once per sim minute with the engine and the seconds since the stage started (tools/r8 probes only).
  void Function(GameEngine engine, double t)? onMinute;
  late StageResult _st;
  double _stageStart = 0;
  double _lastBuy = 0;
  bool _stageDone = false;
  double _nextSession = 0;
  int _startStage = 0;
  double _lastAd = -1e9;

  // Plan 8.2 ad pacing model (counts only; the rewarded-interstitial boost of the timed slots is not applied, as before).
  double _lastFullScreen = -1e9; // engine time of the last full-screen ad of any kind
  double _lastBreakPlay = -1e9; // play seconds of the last event break taken
  double _schedSince = 0; // active play since the last scheduled ad
  double _schedLastTick = 0;
  bool _schedDue = false;
  int _schedSlot = 0;
  late math.Random _rng;

  /// The sim's own calendar: the real clock must never decide a daily limit or a cooldown (that made the gem sim flaky).
  DateTime get _clock => DateTime.utc(2026, 3, 2, 8).add(Duration(milliseconds: (engine.time * 1000).round()));

  double get _t => engine.time - _stageStart;

  /// Plays on; with [until] (engine seconds) it stops there, so a long-run sim can play one daily session at a time.
  BotResult run(int seed, {double? until}) {
    _rng = math.Random(seed);
    _stageStart = engine.time;
    result = BotResult(profile, seed);
    _startStage = s.stage;
    _st = StageResult(s.stage);
    result.stages.add(_st);
    final sub = engine.events.listen(_onEvent);
    _nextSession = engine.time + profile.firstSession;
    var watchUntil = -1.0;
    var nextWatch = 0.0;
    while (!s.gameCompleted) {
      if (_t > profile.stageCapHours * 3600) break;
      if (until != null && engine.time >= until) break;
      if (profile.onlyStage && s.stage != _startStage) break;
      if (engine.time >= _nextSession) {
        _nextSession += profile.period;
        watchUntil = engine.time + profile.watch;
        nextWatch = engine.time + watchStep;
        _session(_nextSession);
      } else if (engine.time < watchUntil && engine.time >= nextWatch) {
        nextWatch += watchStep;
        _watch(_nextSession);
      }
      engine.tick(dt);
      if (_t >= _st.trace.length * 60) {
        _st.trace.add((_t, s.totalEarned, engine.eco.nominalRate(s) * 60, engine.cityIncomeMult, engine.satisfaction));
        onMinute?.call(engine, _t);
      }
      _st.multSeconds += engine.cityIncomeMult * dt;
      _st.satSeconds += engine.satisfaction * dt;
      if (_stageDone) {
        _stageDone = false;
        if (profile.onlyStage) break;
        // The UI plays its celebration, the player taps "Next stage": the next stage starts from zero.
        engine.advanceStage();
      }
    }
    _finishStage(finished: s.gameCompleted || _st.marks.containsKey('ready'));
    result.completed = s.gameCompleted || (profile.onlyStage && _st.finished);
    result.endTime = engine.time;
    sub.cancel();
    return result;
  }

  void _finishStage({required bool finished}) {
    _st.finished = finished;
    if (_st.duration == 0) _st.duration = _t;
    if (_st.earned == 0) {
      _st.earned = s.totalEarned;
      _st.endRate = engine.eco.nominalRate(s);
    }
    if (_st.city.isEmpty) _snapshotCity();
    if (!finished) {
      _st.stall = [
        for (final g in engine.finalGoals)
          if (!g.done) '${g.goal?.type ?? 'caps'}${g.goal == null ? '' : ':${g.goal!.building}${g.goal!.need}${g.goal!.min}${g.goal!.count}${g.goal!.level}'}'
              ' ${g.progress.toStringAsFixed(0)}/${g.target.toStringAsFixed(0)}',
        if (!s.finalHandedOut) 'final quest not out (${s.questsClaimed}/${engine.stageQuests.length - 1} claimed)',
      ].join(', ');
    }
  }

  void _snapshotCity() {
    _st.city
      ..['satisfaction'] = engine.satisfaction
      ..['mult'] = engine.cityIncomeMult
      ..['stars'] = engine.cityStars.toDouble()
      ..['population'] = engine.population.toDouble()
      ..['demand'] = engine.populationDemand.toDouble()
      ..['capacity'] = engine.housingCapacity.toDouble()
      ..['buildings'] = s.city.standing.toDouble()
      ..['districts'] = (s.city.districts.length - 1).toDouble()
      ..['upkeepShare'] = engine.upkeepPerSecond / math.max(1e-9, engine.eco.nominalRate(s))
      ..['rentShare'] = engine.rentPerSecond / math.max(1e-9, engine.eco.nominalRate(s));
    for (final n in engine.needs) {
      _st.city['cov_${n.id}'] = n.coverage;
    }
    for (final p in s.city.parcels) {
      if (p.type != null && p.level > 0) _st.city['n_${p.type}'] = (_st.city['n_${p.type}'] ?? 0) + p.level;
    }
  }

  void _mark(String key) => _st.marks.putIfAbsent(key, () => _t);

  /// A main event ended. The ad-watching player takes the event-break ad (reward = the card's number) when the grace is
  /// over, 300 s of play passed since the last one and no full-screen ad ran in the last 300 s (otherwise the break is
  /// dropped, as in the game). A player who skips every card never takes it.
  void _eventBreak() {
    _schedulerStep(natural: true, afterBreak: false);
    if (!profile.ads || !_graceOver) return;
    if (s.playSeconds - _lastBreakPlay < AdsConfig.eventBreakMinGapSec) return;
    if (engine.time - _lastFullScreen < AdsConfig.eventBreakSeparationSec) return;
    _lastBreakPlay = s.playSeconds;
    _lastFullScreen = engine.time;
    engine.claimEventBreak(engine.eventBreakAmount);
    _st.breakTimes.add(_t);
  }

  /// The timed scheduler (every forcedAdIntervalSec of active play, at a natural moment, never within the separation of
  /// another full-screen ad): counted for every player, ad watcher or not.
  void _schedulerStep({required bool natural, required bool afterBreak}) {
    final dt = s.playSeconds - _schedLastTick;
    _schedLastTick = s.playSeconds;
    if (!_graceOver) {
      _schedSince = 0;
      return;
    }
    _schedSince += dt;
    if (_schedSince >= AdsConfig.forcedAdIntervalSec) _schedDue = true;
    if (_schedDue && natural && engine.time - _lastFullScreen >= AdsConfig.fullScreenGapSec) {
      _schedDue = false;
      _schedSince = 0;
      _lastFullScreen = engine.time;
      (_schedSlot++).isEven ? _st.schedPlainTimes.add(_t) : _st.schedRewardedTimes.add(_t);
    }
  }

  void _onEvent(GameEvent e) {
    switch (e) {
      case QuestClaimed():
        _eventBreak();
      case LandmarkStageDone():
        _eventBreak();
      case DisasterEnded(:final stars) when stars > 0:
        _eventBreak();
      case BuildingBuilt(:final b):
        _schedulerStep(natural: true, afterBreak: false);
        _mark('firstBuild');
        _st.levelMarks.putIfAbsent('L$b@1', () => _t);
      case BuildingUpgraded(:final b, :final level):
        _mark('firstUpgrade');
        _st.upgradesBought++;
        if (level % 5 == 0) _st.levelMarks.putIfAbsent('L$b@$level', () => _t);
        if (engine.allAtCap) _mark('capsDone');
      case StageReady():
        _eventBreak();
        _st.duration = _t;
        _st.earned = s.totalEarned;
        _st.endRate = engine.eco.nominalRate(s);
        _st.sources = Map.of(engine.ledger.breakdown);
        _st.adCounts = Map.of(engine.ledger.adCounts);
        final climacticEvent = engine.ledger.disasters
            .where((ev) => ev.type == (s.stage == 0 ? 'flood' : (s.stage == 1 ? 'storm' : 'fire')))
            .lastOrNull;
        if (climacticEvent != null) {
          _st.disasterWarnTime = climacticEvent.warnedAt;
          _st.disasterResolvedTime = climacticEvent.resolvedAt;
        }
        _mark('ready');
        _snapshotCity();
        _stageDone = true;
      case ProblemSpawned():
        _st.problemsSpawned++;
      case ProblemSolved(:final how):
        if (how != ProblemEnd.expired) _st.problemsSolved++;
      case RentCollected(:final amount):
        _st.rentEarned += amount;
      case BuildFinished(:final type, :final level):
        _st.cityBuilds++;
        _mark('firstCityBuild');
        _mark('built_$type');
        if (_st.cityLog.length < 60) _st.cityLog.add('${(_t / 60).toStringAsFixed(1)}m $type$level');
      case DistrictBought(:final id):
        _eventBreak();
        _mark('district_$id');
        _st.cityLog.add('${(_t / 60).toStringAsFixed(1)}m +$id');
      case StageStarted():
        _finishStageOnStart();
      case AutoCollectUnlocked(:final lane):
        _mark('auto_$lane');
      case GoldCollected():
        _mark('firstGold');
      case VipServed():
        _mark('firstVip');
      case ParcelDamaged(:final parcel):
        final d = engine.disaster.active;
        if (d != null && d.damages.containsKey(parcel)) {
          _st.disasterDamageIncurred += d.damages[parcel]!.repairCost;
        }
      default:
    }
  }

  /// StageStarted fires inside advanceStage: the old stage was already closed by StageReady.
  void _finishStageOnStart() {
    if (_st.stage == s.stage) return;
    _finishStage(finished: true);
    _st = StageResult(s.stage);
    result.stages.add(_st);
    _stageStart = engine.time;
    _lastBuy = engine.time;
    _nextSession = engine.time + profile.firstSession;
  }

  // ---- rewarded ads (only when the profile watches them) -------------------------------

  static final _off = (Platform.environment['SIM_ADS_OFF'] ?? '').split(',');
  bool _kind(String k) => !_off.contains(k);
  /// Seconds one rewarded video physically takes: the only floor between two views of a bot that spams (the game has no
  /// cooldown on optional ads any more, owner order 2026-12-12; the human-paced bots wait their own [BotProfile.adGap]).
  static const adViewSeconds = 30.0;

  /// Plan 8.2 grace: no ad of any kind in the first AdsConfig.firstSessionNoAdsSec of active play.
  bool get _graceOver => s.playSeconds >= AdsConfig.firstSessionNoAdsSec;

  bool get _adOk => profile.ads && _graceOver && engine.time - _lastAd >= math.max(profile.adGap, adViewSeconds) && (_rng.nextDouble() < profile.adFraction);

  void _adWatched() {
    _lastAd = engine.time;
    _lastFullScreen = engine.time;
    _st.marks['ads'] = (_st.marks['ads'] ?? 0) + 1;
    _st.adTimes.add(_t);
  }

  /// The boost ad (x2 income for 5 minutes), whenever boost is inactive.
  void _boostAd() {
    if (_kind('boost') && _adOk && s.boostLeft <= 10) {
      engine.startBoost();
      _adWatched();
    }
  }

  /// The free-coins ad, whenever it is ready.
  void _freeCoins() {
    if (_kind('free') && _adOk && engine.claimAdCoins() > 0) _adWatched();
  }

  // The "free upgrade for all" card lives in the legacy BuildDialog, which the shipped cities (neighbour graph = soft
  // zones) never open: the bot does not use it (decision 2026-12-12, no cooldown on optional ads).

  void _claimTrophies() {
    for (final ach in engine.cfg.achievements) {
      if (!s.claimedAchievements.contains(ach.id)) {
        engine.claimAchievement(ach.id);
      }
    }
  }

  /// The "you need X more" ad while the bot is saving up for a purchase of [cost]. True when it paid.
  bool _lowMoney(double cost) {
    if (!_kind('low') || !_adOk) return false;
    final short = cost - s.coins;
    if (short <= 0) return false;
    // The strip is only shown for a purchase that would take a while (more than the ad's own time).
    if (short / _rate() < profile.adGap) return false;
    engine.payLowMoney(engine.lowMoneyAmount(short), cost: cost);
    _adWatched();
    return true;
  }

  /// A half-price upgrade of an income building: the best affordable-at-half one, if the ad is allowed now.
  bool _halfPrice(List<_Cand> cands, _Cand best) {
    if (!_kind('half') || !_adOk) return false;
    _Cand? pick;
    for (final c in cands) {
      if (c.kind != 'build' || !engine.halfPriceWorth(c.cost) || c.cost * engine.halfPriceFactorFor(c.cost) > s.coins) continue;
      if (pick == null || c.payback < pick.payback) pick = c;
    }
    if (pick == null) return false;
    final f = engine.halfPriceFactorFor(pick.cost);
    if (pick.payback * f > best.payback) return false;
    if (!engine.buy(pick.lane, BuyMode.one, costMult: f)) return false;
    _adWatched();
    _mark('firstPurchase');
    _lastBuy = engine.time;
    return true;
  }

  // ---- taps ---------------------------------------------------------------

  void _dailyAndWheel() {
    if (!profile.gemEconomy) return;
    final now = _clock;
    if (engine.dailyAvailable(now)) {
      engine.claimDaily(now);
    }
    // The wheel and the ad gems are both rewarded ads (no cap and no cooldown any more, owner order 2026-12-12): one view
    // per call, at the bot's own pace (a spamming profile with adGap 0 is held only by the physical length of a video).
    final gemAdOk = _graceOver && (profile.ads || profile.adGems) && engine.time - _lastAd >= math.max(profile.adGap, adViewSeconds) && _rng.nextDouble() < profile.adFraction;
    if (gemAdOk && engine.wheelSpinAvailable(now)) {
      engine.spinLuckyWheel(now);
      _adWatched();
    }
    if (_graceOver && (profile.ads || profile.adGems) && engine.time - _lastAd >= math.max(profile.adGap, adViewSeconds)) {
      engine.claimShopAdGems(now);
      _adWatched();
    }
  }

  void _swapGems() {
    if (!profile.swapGems) return;
    for (final tier in [3, 2, 1]) {
      if (engine.canBuyShopCoinsWithGems(tier)) {
        engine.buyShopCoinsWithGems(tier);
        _mark('gemExchange');
        break;
      }
    }
  }

  /// R8 retention: the calendar gift of the day, every reached medal and the first option of a waiting visitor.
  void _retention() {
    if (!profile.retention) return;
    engine.claimCalendar(_clock);
    engine.claimAllMayor();
    if (engine.visitorWaiting != null) engine.chooseVisitor(0);
  }

  void _session(double nextSessionAt) {
    final lanes = [for (var b = 0; b < engine.lanes; b++) if (engine.isBuilt(b) && s.pending[b] > 0) b];
    lanes.sort((a, b) => s.pending[a].compareTo(s.pending[b]));
    for (final b in lanes) {
      engine.collectBuilding(b);
    }
    _bonuses(always: true, nextSessionAt: nextSessionAt);
    _boostAd();
    _freeCoins();
    _dailyAndWheel();
    _retention();
    _swapGems();
    _claimQuests();
    _claimTrophies();
    if (profile.mayor) _pickRentPolicy();
    _repairDisasters();
    _buyLoop();
  }

  /// Crews go to the incident that runs out first, the finale only when the profile plays it.
  void _dispatchCrews() {
    final cs = engine.crews;
    if (cs == null || !profile.crews) return;
    while (cs.idleCrews.isNotEmpty) {
      final open = [
        for (final i in cs.incidents)
          if (!i.taken && (!i.finale || _playsFinale)) i
      ]..sort((a, b) => a.left.compareTo(b.left));
      if (open.isEmpty || !engine.dispatchCrew(open.first.id)) break;
    }
  }

  /// The first finale is played when the profile does; a replay (forced by the city's damage goal) always is.
  bool get _playsFinale => profile.finaleCrews || (engine.disaster.active?.replay ?? false);

  int _replays = 0;

  /// A finale that left more damage than the city's damage goal allows is played again (at most three times).
  void _maybeReplay() {
    if (!engine.canReplayFinale || _replays >= 3) return;
    final limit = [for (final g in engine.rules.finalGoals) if (g.type == 'disasterDamage') g.min];
    if (limit.isEmpty || engine.lastDisasterDamage <= limit.first) return;
    if (engine.replayFinale()) _replays++;
  }

  void _playFinale() {
    final d = engine.disaster.active;
    if (d == null || !d.played || !_playsFinale) return;
    if (d.phase == DisasterPhase.warning || d.phase == DisasterPhase.preparation) {
      final built = [for (var i = 0; i < s.city.parcels.length; i++) if (s.city.parcels[i].level > 0) i];
      final v = engine.crewViewForTest;
      // the generator on the most valuable building, the extra crew
      built.sort((a, b) => engine.crews!.cfg.weightOf(v.typeOf(b)).compareTo(engine.crews!.cfg.weightOf(v.typeOf(a))));
      if (built.isNotEmpty && d.picks.length < 2) engine.choosePrep('generator', parcel: built.first);
      if (d.picks.length < 2) engine.choosePrep('crew');
      if (d.phase == DisasterPhase.preparation) engine.finaleReady();
    }
  }

  void _repairDisasters() {
    _maybeReplay();
    _dispatchCrews();
    _playFinale();
    if (engine.disaster.hasActiveDisaster) {
      if (engine.disaster.active!.phase == DisasterPhase.warning ||
          engine.disaster.active!.phase == DisasterPhase.preparation) {
        engine.disaster.prepare();
      }
      if (engine.disaster.active!.phase == DisasterPhase.recovery) {
        if (profile.ads && _adOk && !engine.disaster.active!.emergencyHelpClaimed) {
          engine.applyEmergencyHelp();
          _adWatched();
        }
        final coinsBefore = s.coins;
        final count = engine.repairAllDisasters();
        if (count > 0) {
          final spent = coinsBefore - s.coins;
          _st.disasterRepairSpent += spent;
        }
      }
    }
  }

  void _watch(double nextSessionAt) {
    _bonuses(always: false, nextSessionAt: nextSessionAt);
    _claimQuests();
    _dispatchCrews();
    _playFinale();
  }

  /// VIP first, gold last (it is worth the most, so it gets the best combo step). While only watching, a bonus
  /// is taken only when it would be gone before the next session.
  void _bonuses({required bool always, required double nextSessionAt}) {
    final untilSession = nextSessionAt - engine.time;
    for (final c in List.of(engine.customers)) {
      if (!c.vip || c.served) continue;
      final left = (c.dir > 0 ? 1.12 - c.x : c.x + 0.12) / c.speed;
      if (always || left < untilSession + 1.5) engine.serveVip(c.id);
    }
    final g = engine.goldSpot;
    if (g != null && (always || g.ttl < untilSession + 1.5)) engine.collectGold();
  }

  void _claimQuests() {
    for (var guard = 0; guard < 30; guard++) {
      var claimed = false;
      for (var i = 0; i < kQuestSlots; i++) {
        final v = engine.questView(i);
        if (v != null && v.done) {
          if (!v.def.isFinal) {
            final d = v.def;
            final what = d.goal != null
                ? '(${d.goal!.building}${d.goal!.need}${d.goal!.district}${d.target.toInt()})'
                : d.type == QuestType.upgrade
                    ? '(L${d.building}@${d.target.toInt()})'
                    : '';
            _st.questLog.add('${d.type.name}$what ${(_t / 60).toStringAsFixed(1)}m');
          }
          final dbl = _kind('quest') && _adOk;
          engine.claimQuest(i, rewardMult: dbl ? 2 : 1);
          if (dbl) _adWatched();
          claimed = true;
          break;
        }
      }
      if (!claimed) break;
    }
    if (s.finalHandedOut) _mark('questsDone');
  }

  // ---- valuation ------------------------------------------------------------

  double _income(int b, [int? level]) => engine.eco.incomePerIcon(engine.stageCfg, b, level ?? s.levels[b]);

  double _rate() => math.max(engine.incomePerSecond * profile.expectedMult + math.max(0.0, engine.budgetPerSecond), 0.05);

  int _levelsToNextMilestone(int level, int room) {
    var next = 1 << 30;
    for (final e in engine.stageCfg.milestones) {
      if (e.key > level && e.key < next) next = e.key;
    }
    if (next == 1 << 30) return room;
    return math.min(room, next - level);
  }


  List<_Cand> _buildCandidates() {
    final out = <_Cand>[];
    final avg = cfg.avgVisitInterval;
    final mult = engine.cityIncomeMult;
    for (var b = 0; b < engine.lanes; b++) {
      final level = s.levels[b];
      final room = engine.laneLimit - level;
      if (room <= 0) continue;
      var best = double.infinity;
      for (final k in {1, _levelsToNextMilestone(level, room)}) {
        final cost = engine.eco.bulkCost(engine.stageCfg, b, level, k);
        final gain = (_income(b, level + k) - _income(b, level)) / avg * profile.expectedMult * mult;
        if (gain <= 0) continue;
        best = math.min(best, cost / gain);
      }
      if (best.isFinite) out.add(_Cand('build', b, engine.eco.upgradeCost(engine.stageCfg, b, level), best));
    }
    return out;
  }


  // ---- the mayor --------------------------------------------------------------------------

  /// Income the city multiplier applies to (nominal, with the bot's manual bonus factor).
  double get _base => engine.eco.nominalRate(s) * profile.expectedMult;

  /// The rent policy that earns the most right now (multiplier on the income + rent).
  void _pickRentPolicy() {
    final base = _base;
    var best = engine.rentPolicy;
    var bestValue = double.negativeInfinity;
    for (final p in RentPolicy.values) {
      final v = engine.previewCity(policy: p);
      final value = v.incomeMult * base + v.rentPerSecond;
      if (value > bestValue + 1e-9) {
        bestValue = value;
        best = p;
      }
    }
    engine.setRentPolicy(best);
  }

  double _gain(BuildPreview p) => (p.multAfter - p.multBefore) * _base + (p.budgetAfter - p.budgetBefore);


  /// Lowest-level finished building of [type] that can be raised.
  int? _upgradable(String type) {
    final t = engine.cityCfg!.type(type)!;
    int? best;
    for (var i = 0; i < s.city.parcels.length; i++) {
      final p = s.city.parcels[i];
      if (p.type != type || p.level <= 0 || p.level >= t.maxLevel) continue;
      if (best == null || p.level < s.city.parcels[best].level) best = i;
    }
    return best;
  }

  /// The parcel a district would give [type] (first one of its zone and size).
  int? _parcelIn(String district, BuildingTypeCfg t) {
    final c = engine.cityCfg!;
    for (var i = 0; i < c.parcels.length; i++) {
      if (c.parcels[i].district == district && c.fits(t, c.parcels[i]) && s.city.parcels[i].state == ParcelState.empty) return i;
    }
    return null;
  }

  /// Ways to serve [need] more: upgrade a building, a new one on a free parcel, or a district + a new one.
  /// [newOnly] / [type] narrow it down (scenario steps).
  List<_Cand> _serve(String need, {String? type, bool newOnly = false, bool upgradeOnly = false}) {
    final c = engine.cityCfg!;
    final out = <_Cand>[];
    for (final t in c.servingTypes(need)) {
      if (type != null && t.id != type) continue;
      if (type == null && profile.avoidTypes.contains(t.id)) continue;
      if (!engine.typeUnlocked(t.id)) continue;
      void add(String kind, int parcel, double cost, {String district = ''}) {
        final p = engine.previewBuild(t.id, parcel);
        if (p == null) return;
        final g = _gain(p);
        out.add(_Cand(kind, -1, cost, g > 0 ? cost / g : double.infinity, parcel: parcel, type: t.id, id: district));
      }

      final up = newOnly ? null : _upgradable(t.id);
      if (up != null) {
        final views = engine.parcels;
        add('cup', up, views[up].upgradeCost);
      }
      if (upgradeOnly) continue;
      final p = _lot(t.id);
      final cost = engine.buildingTypes.firstWhere((v) => v.id == t.id).cost;
      final capped = type == null && (profile.maxCount[t.id] ?? 1 << 30) <= s.city.countOf(t.id, minLevel: 0);
      if (capped) continue;
      if (p != null) {
        add('cbuild', p, cost);
      } else if (up == null || newOnly) {
        final d = _nextDistrict(t);
        if (d != null) {
          final dp = _parcelIn(d, t);
          final dv = engine.districts.firstWhere((v) => v.id == d);
          if (dp != null) add('district', dp, dv.cost + cost, district: d);
        }
      }
    }
    return out;
  }

  String? _nextDistrict(BuildingTypeCfg t) {
    String? best;
    var bestAt = 1 << 30;
    final c = engine.cityCfg!;
    for (final d in engine.districts) {
      if (d.owned || !d.unlocked) continue;
      if (_parcelIn(d.id, t) == null) continue;
      final at = c.scenario.districtUnlock(d.id);
      if (at < bestAt) {
        bestAt = at;
        best = d.id;
      }
    }
    return best;
  }

  _Cand? _cheapest(List<_Cand> l) {
    _Cand? best;
    for (final c in l) {
      if (best == null || c.cost < best.cost) best = c;
    }
    return best;
  }

  _Cand? _bestPayback(List<_Cand> l) {
    _Cand? best;
    for (final c in l) {
      if (best == null || c.payback < best.payback || (c.payback == best.payback && c.cost < best.cost)) best = c;
    }
    return best;
  }

  /// The need with the lowest indicator that something can still be done about (a free parcel of its zone, an
  /// upgrade or a district): a zone can be full, and the mayor then works on the next worst need.
  String _worstNeed() {
    NeedView? w;
    for (final n in engine.needs) {
      if (w != null && n.value >= w.value) continue;
      if (n.id != CityNeed.housing && _serve(n.id).isEmpty) continue;
      w = n;
    }
    return (w ?? engine.needs.first).id;
  }

  /// Open goals: the visible city quests not done yet, plus the final objectives once the final quest is out.
  List<CityGoal> _goals() {
    final out = <CityGoal>[];
    for (var i = 0; i < kQuestSlots; i++) {
      final v = engine.questView(i);
      final g = v?.def.goal;
      if (g != null && !v!.done) out.add(g);
    }
    if (s.finalHandedOut) {
      for (final g in engine.finalGoals) {
        if (!g.done && g.goal != null) out.add(g.goal!);
      }
    }
    return out;
  }

  /// The scenario step the mayor must take now (cheapest of them), or null.
  _Cand? _forcedCity() {
    final c = engine.cityCfg;
    if (c == null) return null;
    final opts = <_Cand>[];
    for (final p in s.city.problems) {
      final fix = c.kind(p.kind)!.fixedBy;
      if (!p.scripted) continue;
      if (fix != null && engine.typeUnlocked(fix)) {
        opts.addAll(_serve(c.type(fix)!.need, type: fix));
      } else {
        final v = engine.problems.firstWhere((x) => x.id == p.id);
        opts.add(_Cand('solve', -1, v.cost, 0, id: p.id));
      }
    }
    for (final g in _goals()) {
      switch (g.type) {
        case GoalType.build:
          final t = c.type(g.building)!;
          var have = 0;
          for (final p in s.city.parcels) {
            if (p.type == g.building) have++;
          }
          if (have < g.count) opts.addAll(_serve(t.need, type: t.id, newOnly: true));
        case GoalType.level:
          final t = c.type(g.building)!;
          if (s.city.maxLevelOf(g.building) < g.level) {
            // Raise the highest one.
            int? top;
            for (var i = 0; i < s.city.parcels.length; i++) {
              final p = s.city.parcels[i];
              if (p.type != g.building || p.level <= 0 || p.level >= t.maxLevel) continue;
              if (top == null || p.level > s.city.parcels[top].level) top = i;
            }
            if (top != null) {
              opts.add(_Cand('cup', -1, engine.parcels[top].upgradeCost, 0, parcel: top, type: g.building));
            } else if (s.city.countOf(g.building, minLevel: 0) == 0) {
              opts.addAll(_serve(t.need, type: t.id, newOnly: true));
            }
          }
        case GoalType.district:
          final d = engine.districts.where((v) => v.id == g.district && !v.owned && v.unlocked).firstOrNull;
          if (d != null) opts.add(_Cand('district', -1, d.cost, 0, id: d.id));
        case GoalType.population:
          if (engine.housingCapacity < g.count + 5) {
            // raise a house before crowding another onto the map
            final up = _serve(CityNeed.housing, upgradeOnly: true);
            opts.addAll(up.isNotEmpty ? up : _serve(CityNeed.housing));
          } else if (engine.satisfaction < c.growThreshold + 3) {
            final w = _worstNeed();
            opts.addAll(_serve(w));
          }
        case GoalType.coverage:
          opts.addAll(_serve(g.need));
        case GoalType.satisfaction:
          if (engine.satisfaction < g.min) {
            final w = _worstNeed();
            final serveOpts = _serve(w);
            if (serveOpts.isNotEmpty) opts.addAll(serveOpts);
          } else if (engine.satisfaction < g.min + 4) {
            final w = _worstNeed();
            opts.addAll(_serve(w));
          }
      }
    }
    for (final e in profile.wantTypes.entries) {
      final t = c.type(e.key);
      if (t != null && s.questsClaimed >= 7 && engine.typeUnlocked(t.id) && s.city.countOf(t.id, minLevel: 0) < e.value) {
        opts.addAll(_serve(t.need, type: t.id, newOnly: true));
      }
    }
    opts.sort((a, b) => a.cost.compareTo(b.cost));
    _forcedAll = opts;
    return _cheapest(opts);
  }

  List<_Cand> _forcedAll = const [];

  String debugCands() { final c = _buildCandidates(); c.addAll(_cityCandidates()); c.sort((a, b) => a.payback.compareTo(b.payback)); return c.map((x) => '${x.kind}:${x.type}:${x.lane}:${x.id} cost ${x.cost.round()} pb ${x.payback.round()}').join(' | '); }

  String debugForced() { final f = _forcedCity(); return 'forced ${f?.kind} ${f?.type} ${f?.id} cost ${f?.cost} all ${_forcedAll.map((c) => '${c.kind}:${c.type}:${c.id}:${c.cost.round()}').toList()} coins ${s.coins}'; }

  /// City purchases with their payback: problems (paid), and per need the best way to serve it more.
  List<_Cand> _cityCandidates() {
    final out = <_Cand>[];
    final c = engine.cityCfg;
    if (c == null) return out;
    final base = _base;
    final now = engine.previewCity();
    for (final p in engine.problems) {
      final after = engine.previewCity(solve: p.id);
      var gain = (after.incomeMult - now.incomeMult) * base;
      if (p.anchorType == 'lane' && p.incomePenalty > 0) {
        gain += engine.eco.incomeRate(engine.stageCfg, p.anchor, s.levels[p.anchor]) * profile.expectedMult * p.incomePenalty;
      }
      if (gain > 0 && p.cost / gain <= cityPayback) out.add(_Cand('solve', -1, p.cost, p.cost / gain, id: p.id));
    }
    for (final need in [...CityNeed.all, CityNeed.trade]) {
      final best = _bestPayback(_serve(need));
      if (best != null && best.payback <= cityPayback) out.add(best);
    }
    return out;
  }

  /// Overbuilder: everything, everywhere (houses and services round robin on every free parcel, every upgrade,
  /// every district), always before the income upgrades.
  _Cand? _overbuild() {
    final c = engine.cityCfg;
    if (c == null) return null;
    final f = _forcedCity();
    if (f != null) return f;
    final opts = <_Cand>[];
    for (final d in engine.districts) {
      if (!d.owned && d.unlocked) opts.add(_Cand('district', -1, d.cost, 0, id: d.id));
    }
    final views = engine.parcels;
    for (final v in views) {
      if (v.canUpgrade) opts.add(_Cand('cup', -1, v.upgradeCost, 0, parcel: v.index, type: v.type ?? ''));
    }
    BuildingTypeView? fewest;
    for (final t in engine.buildingTypes) {
      if (!t.unlocked || t.freeParcels == 0) continue;
      if (fewest == null || t.built + t.inProgress < fewest.built + fewest.inProgress) fewest = t;
    }
    if (fewest != null) {
      final p = _lot(fewest.id);
      if (p != null) opts.add(_Cand('cbuild', -1, fewest.cost, 0, parcel: p, type: fewest.id));
    }
    for (final p in engine.problems) {
      opts.add(_Cand('solve', -1, p.cost, 0, id: p.id));
    }
    return _cheapest(opts);
  }

  // ---- buying ---------------------------------------------------------------

  /// The lot a new [type] goes on: the best neighbourhood preview, or (the player who ignores the neighbourhood) any free lot at random.
  int? _lot(String type) {
    final free = engine.freeLots(type);
    if (!profile.ignoreNeighbors) {
      // the player who reads the neighbourhood tries every free lot's preview and takes the best outcome
      int? best;
      var bestGain = -double.infinity;
      for (final p in free) {
        final v = engine.previewBuild(type, p);
        if (v == null) continue;
        final g = _gain(v);
        if (g > bestGain + 1e-9) {
          bestGain = g;
          best = p;
        }
      }
      return best ?? engine.suggestParcel(type);
    }
    if (free.isEmpty) return null;
    // follows the colour of the lots: the first free lot of the building's own zone, else the first free lot
    final c = engine.cityCfg!;
    final zone = c.type(type)!.zone;
    for (final p in free) {
      if (c.parcels[p].zone == zone) return p;
    }
    return free.first;
  }

  /// A citizen request card is a decision like any purchase: the player reads both effects and takes the better one.
  void _answerRequest() {
    final c = engine.pendingRequest;
    final rq = engine.cfg.requests;
    if (c == null || rq == null) return;
    final order = [0, 1]..sort((a, b) => profile.worstAnswers ? rq.valueOf(c.choices[a]).compareTo(rq.valueOf(c.choices[b])) : rq.valueOf(c.choices[b]).compareTo(rq.valueOf(c.choices[a])));
    for (final i in order) {
      if (!engine.canAnswerRequest(i)) continue;
      if (engine.answerRequest(i)) {
        _st.actions.add((_t, 'card', c.id, 0.0));
        _lastBuy = engine.time;
        return;
      }
    }
  }

  void _buyLoop() {
    _answerRequest();
    for (var guard = 0; guard < 2000; guard++) {
      if (!_buyOne()) return;
    }
  }

  bool _buyOne() {
    final rate = _rate();
    double timeToAfford(double cost) => math.max(0, cost - s.coins) / rate;

    if (profile.city != CityStyle.ignore && engine.hasCity) {
      final f = profile.city == CityStyle.overbuild ? _overbuild() : _forcedCity();
      final tta = f == null ? 0.0 : timeToAfford(f.cost);
      if (f != null && (profile.city == CityStyle.overbuild || tta <= forcedWait)) {
        if (f.cost <= s.coins) {
          if (_exec(f)) return true;
          for (final g in _forcedAll) {
            if (g != f && g.cost <= s.coins && _exec(g)) return true;
          }
          // the engine refused the step (e.g. every free lot is reserved for a required building): play on
        } else {
          // An upgrade that pays back before the step could be afforded anyway goes first.
          final quick = _buildCandidates().where((c) => c.cost <= s.coins && c.payback <= 2 * tta + 10).toList()
            ..sort((a, b) => a.payback.compareTo(b.payback));
          if (quick.isNotEmpty) return _exec(quick.first);
          return _lowMoney(f.cost); // save up for the scenario step
        }
      }
    }

    final cands = _buildCandidates();
    if (profile.mayor) cands.addAll(_cityCandidates());
    if (cands.isEmpty) return false;
    cands.sort((a, b) => a.payback.compareTo(b.payback));
    final best = cands.first;
    if (profile.ads && _halfPrice(cands, best)) return true;
    if (best.cost <= s.coins) {
      if (_exec(best)) return true;
      // the engine refused it (e.g. a trade lot reserved for a required building): the next best that works
      for (final c in cands) {
        if (c != best && c.cost <= s.coins && _exec(c)) return true;
      }
      return false;
    }
    final affordable = cands.where((c) => c.cost <= s.coins).toList();
    if (affordable.isEmpty) return _lowMoney(best.cost);
    final a = affordable.first;
    // Wait for a clearly better item even after counting the saving time, unless the cheap item barely delays it.
    final tb = timeToAfford(best.cost);
    final wait = tb <= maxWait && tb + best.payback < 0.8 * a.payback && a.cost > 0.1 * best.cost;
    if (wait) return _lowMoney(best.cost);
    return _exec(a);
  }

  bool _exec(_Cand c) {
    final ok = switch (c.kind) {
      'build' => engine.buy(c.lane, BuyMode.one),
      'cbuild' => engine.startBuild(c.parcel, c.type),
      'cup' => engine.startUpgrade(c.parcel),
      'district' => engine.buyDistrict(c.id.isEmpty ? '' : c.id) && (c.parcel < 0 || c.type.isEmpty || _afterDistrict(c)),
      'solve' => engine.solveProblem(c.id),
      _ => false,
    };
    if (ok) {
      if (const {'cbuild', 'cup', 'district', 'solve', 'gup'}.contains(c.kind)) _st.citySpent += c.cost;
      _mark('firstPurchase');
      _st.actions.add((_t, c.kind, c.type.isEmpty ? (c.kind == 'build' ? 'L${c.lane}' : c.id) : c.type, c.cost / math.max(1e-9, engine.eco.nominalRate(s))));
      final gap = _t - (_lastBuy - _stageStart);
      if (gap > _st.maxGap) {
        _st.maxGap = gap;
        _st.maxGapAt = _lastBuy - _stageStart;
      }
      _lastBuy = engine.time;
    }
    return ok;
  }

  /// A district bought for a building: build it right away if the coins are there (otherwise next session).
  bool _afterDistrict(_Cand c) {
    engine.startBuild(c.parcel, c.type);
    return true;
  }
}
