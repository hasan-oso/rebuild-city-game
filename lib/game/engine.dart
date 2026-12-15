import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'achievements.dart';
import 'challenges.dart';
import 'city_visitors.dart';
import 'mayor_achievements.dart';
import 'mayor_calendar.dart';
import 'retention_reward.dart';
import 'landmarks.dart';
import 'new_term.dart';
import 'weekly_sprint.dart';
import 'adjacency.dart' show Placement;
import 'city.dart';
import 'config.dart';
import 'economy.dart';
import 'events.dart';
import 'requests.dart';
import 'council.dart';
import 'region.dart';
import 'quests.dart';
import 'state.dart';
import 'story.dart';
import '../ads/ad_service.dart' show AdService, RewardedKind;
import 'crews.dart';
import 'disaster.dart';
import 'ledger.dart';

part 'engine_r6.dart';
part 'engine_r8.dart';

enum BuyMode { one, ten, max }

class BuyQuote {
  const BuyQuote({
    required this.count,
    required this.cost,
    required this.canAfford,
    this.atCap = false,
    this.locked = false,
    this.gateNeed = 0,
  });
  final int count;
  final double cost;
  final bool canAfford;
  final bool atCap;
  final bool locked;

  /// > 0: the next level needs this many finished buildings in the village (level gate), count is 0.
  final int gateNeed;
  bool get gated => gateNeed > 0;
}

class DailyGiftSpec {
  const DailyGiftSpec({required this.incomeSeconds, required this.gems});
  final int incomeSeconds;
  final int gems;
}

const List<DailyGiftSpec> kDailyGiftSchedule = [
  DailyGiftSpec(incomeSeconds: 60, gems: 1),
  DailyGiftSpec(incomeSeconds: 90, gems: 1),
  DailyGiftSpec(incomeSeconds: 120, gems: 1),
  DailyGiftSpec(incomeSeconds: 150, gems: 2),
  DailyGiftSpec(incomeSeconds: 180, gems: 2),
  DailyGiftSpec(incomeSeconds: 240, gems: 2),
  DailyGiftSpec(incomeSeconds: 300, gems: 3),
];

class DailyGiftReward {
  const DailyGiftReward({
    required this.day,
    required this.coins,
    required this.gems,
  });
  final int day;
  final double coins;
  final int gems;
}

class WheelSlot {
  const WheelSlot({
    required this.id,
    required this.weight,
    this.coinsIncomeSec = 0,
    this.gems = 0,
    this.boostSec = 0,
  });
  final String id;
  final int weight;
  final int coinsIncomeSec;
  final int gems;
  final int boostSec;
}

/// Prizes are sized for a wheel with no daily cap (owner order 2026-12-12): an average spin is worth about 25 seconds of
/// income, in line with the other repeatable ad rewards; the 5-minute boost slot is rare so boosts cannot pile up.
const List<WheelSlot> kWheelSlots = [
  WheelSlot(id: 'coins_small', weight: 39, coinsIncomeSec: 18),
  WheelSlot(id: 'gems_small', weight: 12, gems: 1),
  WheelSlot(id: 'coins_medium', weight: 20, coinsIncomeSec: 45),
  WheelSlot(id: 'coins_mid', weight: 13, coinsIncomeSec: 30),
  WheelSlot(id: 'boost_five', weight: 2, boostSec: 300),
  WheelSlot(id: 'gems_medium', weight: 5, gems: 2),
  WheelSlot(id: 'coins_big', weight: 5, coinsIncomeSec: 72),
  WheelSlot(id: 'coins_large', weight: 4, coinsIncomeSec: 54),
];

class WheelPrize {
  const WheelPrize({
    required this.slot,
    required this.id,
    required this.coins,
    required this.gems,
    required this.boostSeconds,
  });
  final int slot;
  final String id;
  final double coins;
  final int gems;
  final double boostSeconds;
}

const List<String> kAllManagerIds = [
  'baker',
  'merchant',
  'chef',
  'pharmacist',
  'foreman',
  'power_engineer',
  'plumber',
  'sanitation_officer',
  'teacher',
  'doctor',
  'police_chief',
  'fire_fighter',
  'transport_manager',
  'archaeologist',
  'hotel_manager',
  'park_keeper',
];

class Customer {
  Customer(this.id, this.lane, this.variant, this.vip, this.dir, this.speed, this.x);
  final int id;
  final int lane;
  final int variant;
  final bool vip;

  /// +1 walks left to right, -1 right to left.
  final int dir;

  /// Lane-widths per second.
  final double speed;

  /// Position along the lane, 0 (left edge) .. 1 (right edge).
  double x;

  /// True once the customer passed the building's anchor (and added money to its pile).
  bool visited = false;
  bool served = false;
  double phase = 0;
}

/// The gold bubble currently on screen: one of `cfg.goldSpots` fixed spots, [ttl] seconds left.
class GoldSpot {
  GoldSpot(this.spot, this.ttl);
  final int spot;
  double ttl;
}

/// One step of the stage's scenario (a normal quest) for the Objectives tab: [claimed] = done and paid,
/// [slot] = visible right now in that quest slot (null = not handed out yet, or claimed).
class ScenarioStep {
  const ScenarioStep(this.index, this.def, {required this.claimed, this.slot});
  final int index;
  final QuestDef def;
  final bool claimed;
  final int? slot;
  bool get active => slot != null;
}

class QuestView {
  const QuestView(this.slot, this.def, this.progress, this.target, this.done, this.reward);
  final int slot;
  final QuestDef def;
  final double progress;
  final double target;
  final bool done;
  final double reward;
}

/// Whole game simulation. Drive it with [tick]; mutate it with the action methods.
class GameEngine extends ChangeNotifier {
  GameEngine(this.cfg, this.s, {math.Random? rng, this.ads})
      : eco = Economy(cfg),
        rng = rng ?? math.Random() {
    _disaster = DisasterManager(rng: this.rng, ads: ads, meta: metaEffect, ledger: ledger);
    _disaster.climacticTriggerSeconds = cfg.climacticTriggerSeconds;
    _disaster.climacticRepairMinutes = cfg.climacticRepairMinutes;
    _disaster.stage1Claimed = cfg.climacticStage1Claimed;
    final play = cfg.play;
    if (play != null) {
      crews = CrewSystem(play, rng: math.Random(0xC8E3))
        ..onSpawned = ((i) => _emit(IncidentSpawned(i.id, i.kind, i.parcel)))
        ..onDispatched = ((c, i) => _emit(CrewDispatched(c.id, i.id)))
        ..onHandled = _incidentHandled
        ..onExpired = _incidentExpired;
      _disaster
        ..crews = crews
        ..play = play
        ..view = (() => _crewView)
        ..payCoins = ((x) => _addCoins(x * _stake('finale'), 'finale'))
        ..bestStars = ((stage) => stage >= 0 && stage < s.finaleStars.length ? s.finaleStars[stage] : 0)
        ..onResolved = (() {
          s.city.climacticResolved = _disaster.stageClimacticResolved;
          s.city.disastersSurvived = _disaster.disastersSurvived;
          s.city.lastDisasterDamage = _disaster.lastDisasterDamage;
          _mark();
        })
        ..onStars = ((stage, stars) {
          if (stage >= 0 && stage < s.finaleStars.length && stars > s.finaleStars[stage]) {
            s.finaleStars[stage] = stars;
            if (stage == s.stage) _reportCity();
            _mark();
          }
        });
    }
    rules = QuestRules(cfg, eco);
    stageQuests = generateStageQuests(cfg, s.stage);
    _resetRuntime();
    // A save may point past a (re-tuned) quest list: drop such slots instead of crashing.
    for (var i = 0; i < kQuestSlots; i++) {
      final st = s.slots[i];
      if (st != null && st.index >= stageQuests.length) s.slots[i] = null;
    }
    _refillQuests();
    _initMeta();
  }

  final EconomyConfig cfg;
  final Economy eco;
  final GameState s;
  final math.Random rng;
  final AdService? ads;
  late final DisasterManager _disaster;

  /// Crews and open incidents (null in a config without `play`).
  CrewSystem? crews;
  late final CrewCityView _crewView = _EngineCrewView(this);

  /// The crews' view of the city (tests).
  CrewCityView get crewViewForTest => _crewView;
  double _crewSyncLeft = 0;

  void _incidentHandled(Incident i) {
    if (guideActive && s.guide == 4) _guideHandled = true;
    if (i.finale) {
      _disaster.finaleHandled(i);
      _emit(IncidentHandled(i.id, i.kind, i.parcel, 0));
      return;
    }
    final reward = crews!.cfg.kinds[i.kind]!.rewardMinutes * _stake('incident') * _perMinute;
    if (reward > 0) _addCoins(reward, 'incident');
    _emit(IncidentHandled(i.id, i.kind, i.parcel, reward));
    _mark();
  }

  void _incidentExpired(Incident i) {
    if (i.finale) {
      _disaster.finaleExpired(i, _emit);
      _emit(IncidentExpired(i.id, i.kind, i.parcel, 0));
      return;
    }
    final loss = math.min(s.coins, crews!.cfg.kinds[i.kind]!.damageMinutes * _stake('incident') * i.weight * _perMinute);
    s.coins -= loss;
    _emit(IncidentExpired(i.id, i.kind, i.parcel, loss));
    _mark();
  }

  /// Sends a crew to an open incident (the best idle one, or [crewId]). The one costly choice of the small incidents.
  bool dispatchCrew(int incidentId, {int? crewId}) {
    final cs = crews;
    if (cs == null) return false;
    sinceLastTap = 0;
    // A council free fix: the first incidents of the day are put out at once (finale incidents always need a crew).
    final inc = cs.byId(incidentId);
    if (inc != null && !inc.taken && !inc.finale && freeFixesLeft > 0) {
      s.freeFixesUsed++;
      cs.incidents.remove(inc);
      _incidentHandled(inc);
      _mark();
      notifyListeners();
      return true;
    }
    final ok = cs.dispatch(incidentId, _crewView, crewId: crewId);
    if (ok) notifyListeners();
    return ok;
  }

  /// Opens an incident of [kind] on a built parcel (tests, the guided start); null when none fits.
  Incident? spawnIncident({String? kind, int? parcel}) {
    final cs = crews;
    if (cs == null) return null;
    if (parcel != null) {
      final k = kind ?? 'fire';
      return cs.spawn(k, parcel, _crewView);
    }
    return cs.spawnRandom(_crewView, kind: kind);
  }
  DisasterManager get disaster => _disaster;
  late final QuestRules rules;
  late List<QuestDef> stageQuests;

  final List<Customer> customers = [];
  final StreamController<GameEvent> _events = StreamController<GameEvent>.broadcast(sync: true);
  Stream<GameEvent> get events => _events.stream;
  final EconomyLedger ledger = EconomyLedger();

  double time = 0;

  /// Selected lane in the UI.
  int selected = 0;
  int combo = 0;
  double comboLeft = 0;

  /// The gold bubble on screen, if any (max one at a time).
  GoldSpot? goldSpot;

  /// Seconds since the player last tapped anything (used by ad pacing).
  double sinceLastTap = 999;


  late List<double> _visitTimer;
  late List<double> _autoCollectTimer;
  late double _vipCooldown;
  late double _sinceGold;
  late List<bool> _ready;
  double _questCheck = 0;

  /// The city of the current stage (recreated when a stage starts).
  late CityEngine _city;
  double _rentAcc = 0;
  double _rentTimer = 0;

  /// Upkeep paid out of the wallet since the stage started (this session; for the sims / stats).
  double upkeepPaid = 0;

  /// Story beats not triggered and not read yet, in story order.
  final List<StoryBeat> _storyOpen = [];

  /// Ids of the beats announced this session (read ones included).
  final Set<String> _storyTriggered = {};

  /// Achievements already reported (done): [AchievementReady] is emitted once per id.
  final Set<String> _achNotified = {};
  int _nextCustomerId = 1;
  int _lastGoldSpot = -1;
  bool _dirty = false;

  // ---- derived -----------------------------------------------------------

  int get stage => s.stage;
  StageConfig get stageCfg => cfg.stage(s.stage);

  /// Number of lanes (buildings) of the current stage: 3 / 4 / 5.
  int get lanes => stageCfg.lanes;

  /// Level cap of the current stage.
  int get cap => stageCfg.cap;
  bool get isLastStage => s.stage >= cfg.stageCount - 1;
  bool get gameCompleted => s.gameCompleted;

  /// True when every building reached the cap and the final quest is out: the UI offers "Next stage".
  bool get stageReady => s.stageReady;

  /// Lane indexes of the current stage (0 until lanes-1).
  List<int> get stageBuildings => List.generate(lanes, (i) => i);

  /// Building definition of [lane] (id, baseIncome, baseCost, costGrowth).
  BuildingCfg bld(int lane) => stageCfg.buildings[lane];
  bool isUnlocked(int lane) => lane >= 0 && lane < lanes;
  bool isBuilt(int lane) => s.levels[lane] > 0;
  int get builtCount => s.levels.where((l) => l > 0).length;
  int formOf(int lane) => stageCfg.formFor(s.levels[lane], lane);
  /// The multiplier and length the income-boost ad really gives (stage value or the global one): the button text is built from these.
  double get boostOfferMult => stageCfg.adNum('boostMult') ?? cfg.boostMult;
  int get boostOfferMinutes => (cfg.boostSeconds / 60).round();

  double get boostMult => (s.boostLeft > 0 ? (stageCfg.adNum('boostMult') ?? cfg.boostMult) : 1.0) * (s.reqBoostLeft > 0 ? 1 + s.reqBoostPct / 100 : 1.0) * (s.ret.boostActive ? s.ret.boostMult : 1.0);
  double get comboMult => combo <= 1 ? 1.0 : math.min(cfg.comboMax, 1 + cfg.comboStep * (combo - 1));

  /// City income multiplier of [lane] right now (happiness multiplier times an active blackout on it).
  double _laneMult(int lane) {
    final m = _city.d.laneMult;
    return (lane >= 0 && lane < m.length ? m[lane] : 1.0) * metaIncomeMult;
  }

  /// Income boost from manager assigned to [lane] (0.0 if none).
  double managerBoostOf(int lane) {
    if (lane < 0 || lane >= s.assignedManagers.length) return 0.0;
    final mId = s.assignedManagers[lane];
    if (mId == null) return 0.0;
    return managerBoostFor(mId);
  }

  /// Income boost one manager gives wherever he sits: the base boost raised by the council's `manager_effect_pct`.
  double managerBoostFor(String managerId) =>
      cfg.managers.incomeBoostForLevel(1) * math.max(0.0, 1 + metaEffect('manager_effect_pct') / 100);

  /// Coins one customer visit of [lane] adds to its pile right now (with temporary boost, manager boost and the city
  /// income multiplier, without combo).
  double incomePerIcon(int lane) =>
      eco.incomePerIcon(stageCfg, lane, s.levels[lane], managerBoost: managerBoostOf(lane)) *
      boostMult *
      _laneMult(lane);

  /// Coins per second [lane] produces on average right now (with boost, without combo).
  double incomeRate(int lane) => incomePerIcon(lane) / cfg.avgVisitInterval;

  /// Coins per second all buildings together produce right now (with boost, without combo).
  double get incomePerSecond {
    var r = 0.0;
    for (var b = 0; b < lanes; b++) {
      r += incomeRate(b);
    }
    return r;
  }

  /// Money waiting in the building's bubble.
  double pending(int lane) => s.pending[lane];

  /// The most the bubble can hold: `pending.capSeconds` seconds of the building's income.
  double pendingCap(int lane) => eco.pendingCap(stageCfg, lane, s.levels[lane], boost: boostMult * _laneMult(lane));

  /// The pile is at the cap: nothing more accrues until it is collected (UI pulses the bubble).
  bool isFull(int lane) {
    if (!isBuilt(lane)) return false;
    final c = pendingCap(lane);
    return s.pending[lane] >= c - c * 1e-9;
  }

  void _emit(GameEvent e) {
    _events.add(e);
    _retOnEvent(e);
    _metaOnEvent(e);
  }

  /// Payout of the weekly sprint that just ended (R6, engine_r6.dart).
  WeeklyPayout? _lastSprintPayout;
  void _mark() => _dirty = true;

  /// For the part file engine_r6.dart (extension members may not call the protected notifyListeners).
  void _notify() => notifyListeners();

  double _nextVisit() => (cfg.visitMin + rng.nextDouble() * (cfg.visitMax - cfg.visitMin));

  void _addCoins(double v, [String source = 'building']) {
    s.coins += v;
    s.totalEarned += v;
    ledger.recordCoins(source, v);
  }

  /// Sizes and resets everything that only lives in memory (not in the save).
  void _resetRuntime() {
    customers.clear();
    final n = lanes;
    _visitTimer = List.generate(n, (b) => s.levels[b] > 0 ? 0.8 + rng.nextDouble() : _nextVisit());
    _autoCollectTimer = List.generate(n, (_) => cfg.autoCollect.interval);
    _vipCooldown = 45;
    _sinceGold = 0;
    goldSpot = null;
    _lastGoldSpot = -1;
    combo = 0;
    comboLeft = 0;
    selected = stageCfg.freeBuilding;
    _ready = List.filled(kQuestSlots, false);
    final cc = cfg.city(s.stage);
    rules.finalGoals = cc?.scenario.finalGoals ?? const [];
    _city = CityEngine(cc, s.city, s.life, n,
        claimedQuests: () => s.questsClaimed,
        disasterManager: _disaster,
        stage: s.stage,
        meta: metaEffect,
        districtBoost: _districtBoost,
        guideType: () => s.guide == 2 ? 'park' : null,
        holds: {
      for (final q in stageQuests)
        if (q.goal?.type == GoalType.satisfaction) q.goal!.min,
      for (final g in rules.finalGoals)
        if (g.type == GoalType.satisfaction) g.min,
    })
      ..init(s.levels);
    rules.goalValue = _city.enabled ? _city.goalValue : null;
    _disaster.stagePlayTime = 0.0;
    _disaster.stageClimacticResolved = s.city.climacticResolved;
    _disaster.firstDisasterTriggered = s.city.climacticResolved;
    _disaster.disastersSurvived = math.max(_disaster.disastersSurvived, s.city.disastersSurvived);
    if (s.city.climacticResolved) _disaster.lastDisasterDamage = s.city.lastDisasterDamage;
    _rentAcc = 0;
    _rentTimer = 0;
    upkeepPaid = 0;
  }

  // ---- guided start (REWORK_PLAN 4.5) ----------------------------------------
  // 0 collect a bubble, 1 build a house, 2 put a park next to it (the green effect), 3 answer the first neighbour,
  // 4 put out the first small fire with the crew, 5 claim the first goal. Skippable at any step; only a brand-new game
  // runs it. Nothing here touches the economy: it only points, unlocks the park for step 2 and raises the two events.

  static const int guideSteps = 6;
  bool get guideActive => s.guide < guideSteps;
  int get guideStep => s.guide;
  double _guideClock = 0;
  int _guideParcel = -1;
  int _guideFires = 0;

  /// The parcel the guide points at right now (an empty plot to build on, or the one with the fire / the neighbour), or -1.
  int get guideParcel => guideActive ? _guideParcel : -1;

  void skipGuide() {
    if (!guideActive) return;
    _guideEnd();
  }

  void _guideEnd() {
    s.guide = guideSteps;
    _guideParcel = -1;
    _mark();
    notifyListeners();
  }

  void _guideTo(int step) {
    s.guide = step;
    _guideParcel = -1;
    _guideClock = 0;
    if (step == 3) _guideAnsweredBase = s.reqAnswered;
    if (step == 4) {
      _guideFires = 0;
      _guideHandled = false;
    }
    if (step == 5) s.guideBase = s.questsClaimed;
    _mark();
    notifyListeners();
  }

  bool _parcelBuilt(int i) => i >= 0 && i < s.city.parcels.length && s.city.parcels[i].state == ParcelState.built;

  int _firstBuiltOf(String type) {
    for (var i = 0; i < s.city.parcels.length; i++) {
      if (_parcelBuilt(i) && s.city.parcels[i].type == type) return i;
    }
    return -1;
  }

  /// An empty owned plot that takes [type]; with [near] the neighbour of that parcel is preferred, else the one with the
  /// most neighbours (so the second building can still sit beside it).
  int _guidePlot(String type, {int near = -1}) {
    final c = _city;
    var best = -1, bestScore = -1;
    for (var i = 0; i < s.city.parcels.length; i++) {
      if (s.city.parcels[i].state != ParcelState.empty) continue;
      if (c.buildBlock(i, type, s.questsClaimed) != null) continue;
      final nb = _crewView.neighborsOf(i);
      if (near >= 0 && !nb.contains(near)) continue;
      final free = nb.where((n) => s.city.parcels[n].state == ParcelState.empty).length;
      final score = near >= 0 ? 10 - i % 7 : nb.length * 2 + free;
      if (score > bestScore) {
        best = i;
        bestScore = score;
      }
    }
    return best;
  }

  void _tickGuide(double dt) {
    if (!guideActive || !hasCity) return;
    _guideClock += dt;
    switch (s.guide) {
      case 0:
        if (s.stats.collected >= 1) _guideTo(1);
      case 1:
        final house = _firstBuiltOf('house');
        if (house >= 0) {
          _guideTo(2);
        } else if (_guideParcel < 0 || s.city.parcels[_guideParcel].state != ParcelState.empty) {
          _guideParcel = _guidePlot('house');
        }
      case 2:
        final house = _firstBuiltOf('house');
        if (house < 0) {
          _guideTo(1);
          return;
        }
        final park = _firstBuiltOf('park');
        if (park >= 0) {
          _guideTo(3);
        } else if (_guideParcel < 0 || s.city.parcels[_guideParcel].state != ParcelState.empty) {
          _guideParcel = _guidePlot('park', near: house);
          if (_guideParcel < 0) _guideParcel = _guidePlot('park');
        }
      case 3:
        // the first neighbour comes at once: any card the picker offers for this city
        if (s.reqPending == null) {
          final rq = cfg.requests;
          final card = rq == null || s.reqAnswered > _guideAnsweredBase
              ? null
              : RequestPicker.pick(
                  rq, (playSeconds: 1e9, countOf: countOfCityBuilding, needPercent: (n) => _city.d.valueOf(n)), s.reqSeen.toSet(), s.reqDue, _reqRng,
                  cityNo: s.stage + 1);
          if (card == null) {
            _guideTo(4);
            return;
          }
          s.reqPending = card.id;
          _guideParcel = requestParcel;
          notifyListeners();
        } else {
          _guideParcel = requestParcel;
        }
      case 4:
        final cs = crews;
        if (cs == null) {
          _guideTo(5);
          return;
        }
        if (cs.incidents.isNotEmpty) {
          _guideParcel = cs.incidents.first.parcel;
        } else if (_guideClock > 1) {
          // handled, or lost: the first fire is shown at most twice
          final at = _firstBuiltOf('house');
          if (_guideHandled || _guideFires >= 2 || at < 0 || spawnIncident(kind: 'fire', parcel: at) == null) {
            _guideTo(5);
          } else {
            _guideFires++;
          }
        }
      case 5:
        if (s.questsClaimed > s.guideBase) _guideEnd();
    }
  }

  bool _guideHandled = false;
  int _guideAnsweredBase = 0;

  // ---- citizen requests (REWORK_PLAN 3.2) ----------------------------------

  /// The card waiting for an answer (a neighbour stands on the map with a marker), or null.
  RequestCard? get pendingRequest {
    final id = s.reqPending;
    return id == null ? null : cfg.requests?.byId(id);
  }

  /// The parcel the resident with the pending request stands at: a building of the card's own kind, else a house,
  /// else any building (-1 = none built yet).
  int get requestParcel {
    final c = pendingRequest;
    if (c == null) return -1;
    final v = _crewView;
    for (final t in [...c.types, 'house']) {
      final p = v.firstParcelOf(t);
      if (p >= 0) return p;
    }
    for (var i = 0; i < v.parcelCount; i++) {
      if (v.isBuilt(i)) return i;
    }
    return -1;
  }

  /// Own random stream: asking for a card must not shift the seeded sequence of the economy and the sims.
  final math.Random _reqRng = math.Random(0x5EED);

  void _tickRequests(double dt) {
    final rq = cfg.requests;
    if (rq == null) return;
    if (s.reqBoostLeft > 0) {
      s.reqBoostLeft = math.max(0, s.reqBoostLeft - dt);
      if (s.reqBoostLeft == 0) {
        s.reqBoostPct = 0;
        _mark();
      }
    }
    if (s.reqPending != null) return;
    if (_disaster.hasActiveDisaster) return;
    if (s.playSeconds < rq.firstAfterSeconds) return;
    s.reqTimer -= dt * (1 + metaEffect('request_time_pct') / 100); // council: neighbours come by sooner
    if (s.reqTimer > 0) return;
    final card = RequestPicker.pick(
      rq,
      (
        playSeconds: s.playSeconds,
        countOf: countOfCityBuilding,
        needPercent: (n) => _city.d.valueOf(n),
      ),
      s.reqSeen.toSet(),
      s.reqDue,
      _reqRng,
      cityNo: s.stage + 1,
    );
    s.reqTimer = rq.minSeconds + _reqRng.nextDouble() * (rq.maxSeconds - rq.minSeconds);
    if (card == null) return;
    s.reqPending = card.id;
    s.reqDue.remove(card.id);
    notifyListeners();
  }

  /// Coins one cost effect takes right now (positive number).
  /// R8: the multiplier city `scenario.stakes` puts on [kind] (`request` | `incident` | `finale`); 1 where the city has none.
  double _stake(String kind) => _city.cfg?.scenario.stake(kind) ?? 1.0;
  double stakeOf(String kind) => _stake(kind);

  double requestCoins(RequestEffect e) => (eco.nominalRate(s) * 60 * e.value.abs() * _stake('request'));

  /// Whether choice [i] of the pending card can be paid.
  bool canAnswerRequest(int i) {
    final c = pendingRequest;
    if (c == null || i < 0 || i >= c.choices.length) return false;
    var need = 0.0;
    for (final e in c.choices[i].effects) {
      if (e.isCost) need += requestCoins(e);
    }
    return s.coins >= need;
  }

  /// Applies choice [i] of the pending card. Returns false when there is none or it cannot be paid.
  bool answerRequest(int i) {
    final rq = cfg.requests;
    final c = pendingRequest;
    if (rq == null || c == null || !canAnswerRequest(i)) return false;
    final ch = c.choices[i];
    for (final e in ch.effects) {
      switch (e.k) {
        case 'c':
          final v = requestCoins(e);
          if (e.value < 0) {
            s.coins -= v;
          } else {
            // charter `picky_residents`: request_patience_pct below zero = thanks pay less
            _addCoins(v * (1 + metaEffect('request_reward_pct') / 100) * math.max(0.1, 1 + metaEffect('request_patience_pct') / 100), 'request');
          }
        case 'g':
          addGems(e.value.round());
        case 'b':
          final cc = _city.cfg;
          if (cc != null) s.city.bump = math.min(cc.maxBump, math.max(0, s.city.bump + e.value));
        case 'm':
          s.reqBoostPct = e.value;
          s.reqBoostLeft = e.sec;
      }
    }
    s.reqPending = null;
    s.reqAnswered++;
    _metaRequestAnswered(rq.valueOf(ch) >= rq.valueOf(c.choices[1 - i]));
    // history, oldest first: the picker keeps a card out of the draw until half of the eligible deck was shown since
    s.reqSeen.remove(c.id);
    s.reqSeen.add(c.id);
    if (ch.followUp != null) s.reqDue[ch.followUp!] = s.playSeconds + rq.followUpDelaySeconds;
    s.reqTimer = rq.minSeconds + _reqRng.nextDouble() * (rq.maxSeconds - rq.minSeconds);
    _cityChanged();
    _mark();
    return true;
  }

  // ---- time --------------------------------------------------------------

  void tick(double dt) {
    if (dt <= 0) return;
    time += dt;
    s.playSeconds += dt;
    sinceLastTap += dt;
    ledger.tick(dt);
    if (s.boostLeft > 0) {
      s.boostLeft = math.max(0, s.boostLeft - dt);
      if (s.boostLeft == 0) _mark();
    }
    _tickRequests(dt);
    _tickGuide(dt);
    if (combo > 0) {
      comboLeft -= dt;
      if (comboLeft <= 0) {
        combo = 0;
        comboLeft = 0;
        _emit(const ComboChanged(0, 1));
        _mark();
      }
    }
    _vipCooldown -= dt;
    _tickGold(dt);
    _spawnVisits(dt);
    _moveCustomers(dt);
    _tickAutoCollect(dt);
    _tickCity(dt);
    _metaTick(dt);
    _questCheck += dt;
    if (_questCheck >= 0.4) {
      _questCheck = 0;
      _checkQuestReady();
      _checkStageReady();
    }
    if (_dirty) {
      _dirty = false;
      notifyListeners();
    }
  }

  void _spawnVisits(double dt) {
    for (var b = 0; b < lanes; b++) {
      if (!isBuilt(b)) continue;
      _visitTimer[b] -= dt;
      if (_visitTimer[b] > 0) continue;
      final inLane = customers.where((c) => c.lane == b).length;
      if (inLane >= cfg.maxPerLane) {
        _visitTimer[b] = 0.8;
        continue;
      }
      _visitTimer[b] = _nextVisit();
      final vip = _vipCooldown <= 0 &&
          !customers.any((c) => c.vip) &&
          rng.nextDouble() < cfg.vipChance;
      final dir = rng.nextBool() ? 1 : -1;
      final secs = vip ? cfg.vipWalkSeconds : cfg.walkSeconds * (0.85 + rng.nextDouble() * 0.3);
      final speed = 1.12 / secs;
      final c = Customer(_nextCustomerId++, b, rng.nextInt(4), vip, dir, speed, dir > 0 ? -0.06 : 1.06);
      c.phase = rng.nextDouble() * 6.28;
      customers.add(c);
      if (vip) _vipCooldown = cfg.vipCooldown;
    }
  }

  void _moveCustomers(double dt) {
    for (var i = customers.length - 1; i >= 0; i--) {
      final c = customers[i];
      final prev = c.x;
      c.x += c.dir * c.speed * dt;
      c.phase += dt * 9;
      if (!c.visited && !c.vip) {
        final crossed = c.dir > 0 ? (prev < cfg.anchor && c.x >= cfg.anchor) : (prev > cfg.anchor && c.x <= cfg.anchor);
        if (crossed) {
          c.visited = true;
          _accrue(c.lane);
        }
      }
      if (c.x < -0.12 || c.x > 1.12) customers.removeAt(i);
    }
  }

  /// A customer passed the anchor: its visit adds income to the building's pile (until the cap).
  void _accrue(int lane) {
    final capNow = pendingCap(lane);
    final p = s.pending[lane];
    if (p >= capNow) return;
    s.pending[lane] = math.min(capNow, p + incomePerIcon(lane));
    _mark();
  }

  // ---- gold coin ---------------------------------------------------------

  void _tickGold(double dt) {
    _sinceGold += dt;
    final g = goldSpot;
    if (g != null) {
      g.ttl -= dt;
      if (g.ttl <= 0) {
        goldSpot = null;
        _emit(const GoldExpired());
        _mark();
      }
      return;
    }
    if (_sinceGold < cfg.goldCooldown || builtCount == 0) return;
    if (rng.nextDouble() < cfg.goldChancePerSec * dt) _spawnGold();
  }

  void _spawnGold([int? forced]) {
    var spot = forced?.clamp(0, cfg.goldSpots - 1) ?? rng.nextInt(cfg.goldSpots);
    if (forced == null && cfg.goldSpots > 1 && spot == _lastGoldSpot) {
      spot = (spot + 1 + rng.nextInt(cfg.goldSpots - 1)) % cfg.goldSpots;
    }
    _lastGoldSpot = spot;
    _sinceGold = 0;
    goldSpot = GoldSpot(spot, cfg.goldTtl);
    _emit(GoldSpawned(spot));
    _mark();
  }

  /// Puts a gold coin on [spot] (random if null) right now, ignoring cooldown and chance
  /// (tests, tutorials). Replaces a gold coin already out.
  void spawnGold([int? spot]) {
    goldSpot = null;
    _spawnGold(spot);
    notifyListeners();
  }

  // ---- collecting --------------------------------------------------------

  /// Registers one more bubble in the combo chain and returns the new combo count.
  int _bumpCombo() {
    combo = comboLeft > 0 ? combo + 1 : 1;
    comboLeft = cfg.comboWindow;
    if (combo > s.stats.bestCombo) s.stats.bestCombo = combo;
    if (combo > s.life.bestCombo) s.life.bestCombo = combo;
    for (var i = 0; i < kQuestSlots; i++) {
      final slot = s.slots[i];
      if (slot != null && stageQuests[slot.index].type == QuestType.combo && combo > slot.best) {
        slot.best = combo;
      }
    }
    return combo;
  }

  /// Manual tap on a building's bubble: collects EVERYTHING pending (times the combo bonus).
  /// Returns coins gained (0 if nothing was pending).
  double collectBuilding(int lane) {
    sinceLastTap = 0;
    if (!isUnlocked(lane) || !isBuilt(lane)) return 0;
    final base = s.pending[lane];
    if (base <= 0) return 0;
    s.pending[lane] = 0;
    _bumpCombo();
    final amount = base * comboMult * (1 + metaEffect('collect_bonus_pct') / 100);
    _addCoins(amount);
    s.stats.collected++;
    s.life.collected++;
    _emit(BubbleCollected(lane, amount, combo));
    if (combo > 1) _emit(ComboChanged(combo, comboMult));
    _afterProgress();
    notifyListeners();
    return amount;
  }

  /// The best (highest value per visit) built building: gold coins are worth that, times `gold.mult`.
  double get bestIncomePerIcon {
    var best = 0.0;
    for (var b = 0; b < lanes; b++) {
      if (isBuilt(b)) best = math.max(best, incomePerIcon(b));
    }
    return best;
  }

  /// Tap on the gold bubble. Returns coins gained (0 if there is none).
  double collectGold() {
    sinceLastTap = 0;
    final g = goldSpot;
    if (g == null) return 0;
    goldSpot = null;
    _bumpCombo();
    final amount = bestIncomePerIcon * cfg.goldMult * comboMult;
    _addCoins(amount, 'manual');
    s.stats.goldCollected++;
    s.life.goldCollected++;
    _emit(GoldCollected(g.spot, amount, combo));
    if (combo > 1) _emit(ComboChanged(combo, comboMult));
    _afterProgress();
    notifyListeners();
    return amount;
  }

  /// Tap on a VIP customer. Returns coins gained.
  double serveVip(int customerId) {
    sinceLastTap = 0;
    final i = customers.indexWhere((c) => c.id == customerId && c.vip && !c.served);
    if (i < 0) return 0;
    final c = customers[i];
    c.served = true;
    customers.removeAt(i);
    _bumpCombo();
    final amount = incomePerIcon(c.lane) * cfg.vipMult * comboMult;
    _addCoins(amount, 'manual');
    s.stats.vipServed++;
    s.life.vipServed++;
    _emit(VipServed(c.lane, amount, c.id, c.x, combo: combo));
    if (combo > 1) _emit(ComboChanged(combo, comboMult));
    _afterProgress();
    notifyListeners();
    return amount;
  }

  /// Gives extra coins that count as earned (rewarded-ad bonuses etc.).
  void grant(double amount, [String source = 'building']) {
    if (amount <= 0) return;
    _addCoins(amount, source);
    notifyListeners();
  }

  void registerTap() => sinceLastTap = 0;

  // ---- auto-collect & managers -------------------------------------------

  bool isAlwaysManual(int lane) => stageCfg.isAlwaysManual(lane);
  bool isFreeAuto(int lane) => stageCfg.isFreeAuto(lane);
  bool isAutoEligible(int lane) => stageCfg.isAutoEligible(lane);
  bool isAutoUnlocked(int lane) =>
      lane >= 0 && lane < s.autoUnlocked.length && s.autoUnlocked[lane];

  bool isAutoActive(int lane) {
    if (lane < 0 || lane >= lanes || !isBuilt(lane)) return false;
    // plan 3.4: after the first play minutes every building collects by itself, for free (manual stays a bonus)
    if (s.playSeconds >= cfg.autoCollect.freeAfterSeconds) return true;
    if (stageCfg.isAlwaysManual(lane)) return false;
    if (stageCfg.isFreeAuto(lane)) return true;
    return isAutoUnlocked(lane) &&
        s.assignedManagers.length > lane &&
        s.assignedManagers[lane] != null;
  }

  bool unlockAutoCollect(int lane) {
    if (lane < 0 || lane >= lanes || !isAutoEligible(lane)) return false;
    if (s.autoUnlocked[lane]) return true;
    s.autoUnlocked[lane] = true;
    _autoCollectTimer[lane] = cfg.autoCollect.interval;
    _emit(AutoCollectUnlocked(lane));
    _mark();
    notifyListeners();
    return true;
  }

  bool assignManager(String managerId, int lane) {
    if (lane < 0 || lane >= lanes || !isBuilt(lane)) return false;
    for (var i = 0; i < s.assignedManagers.length; i++) {
      if (s.assignedManagers[i] == managerId) {
        s.assignedManagers[i] = null;
        _emit(ManagerUnassigned(managerId, i));
      }
    }
    s.assignedManagers[lane] = managerId;
    _emit(ManagerAssigned(managerId, lane));
    _mark();
    notifyListeners();
    return true;
  }

  bool unassignManager(int lane) {
    if (lane < 0 || lane >= s.assignedManagers.length) return false;
    final current = s.assignedManagers[lane];
    if (current == null) return false;
    s.assignedManagers[lane] = null;
    _emit(ManagerUnassigned(current, lane));
    _mark();
    notifyListeners();
    return true;
  }

  void _tickAutoCollect(double dt) {
    for (var b = 0; b < lanes; b++) {
      if (!isAutoActive(b)) continue;
      _autoCollectTimer[b] -= dt;
      if (_autoCollectTimer[b] <= 0) {
        _autoCollectTimer[b] += cfg.autoCollect.interval;
        if (s.pending[b] > 0) {
          final take = s.pending[b] * cfg.autoCollect.ratio;
          s.pending[b] -= take;
          _addCoins(take);
          s.stats.autoCollected++;
          s.life.autoCollected++;
          _emit(AutoCollected(b, take));
          _afterProgress();
          _mark();
        }
      }
    }
  }

  /// Charges [cost] when the wallet has it. Otherwise emits [CannotAfford] with [retry] (the same purchase again).
  bool _pay(double cost, bool Function() retry) {
    sinceLastTap = 0;
    if (s.coins < cost) {
      _emit(CannotAfford(cost: cost, retry: retry));
      return false;
    }
    s.coins -= cost;
    return true;
  }

  // ---- buying ------------------------------------------------------------

  void select(int lane) {
    if (lane == selected) return;
    selected = lane;
    notifyListeners();
  }

  /// What buying [mode] levels of [lane] costs now. [costMult] scales the price (the half-price ad passes 0.5): the
  /// count is what the coins afford at the scaled price and [BuyQuote.cost] is the scaled price.
  BuyQuote quote(int lane, BuyMode mode, {double costMult = 1}) {
    if (!isUnlocked(lane)) return const BuyQuote(count: 0, cost: 0, canAfford: false, locked: true);
    final level = s.levels[lane];
    if (level >= stageCfg.capOf(lane)) return const BuyQuote(count: 0, cost: 0, canAfford: false, atCap: true);
    final room = laneLimitOf(lane) - level;
    if (room <= 0) return BuyQuote(count: 0, cost: 0, canAfford: false, gateNeed: stageCfg.gateFor(level + 1, lane));
    final limit = switch (mode) { BuyMode.one => 1, BuyMode.ten => math.min(10, room), BuyMode.max => room };
    var n = eco.maxAffordable(stageCfg, lane, level, s.coins / costMult, limit);
    if (n == 0) {
      return BuyQuote(count: 1, cost: eco.upgradeCost(stageCfg, lane, level) * costMult, canAfford: false);
    }
    if (mode == BuyMode.one) n = 1;
    return BuyQuote(count: n, cost: eco.bulkCost(stageCfg, lane, level, n) * costMult, canAfford: true);
  }

  /// Buys [mode] levels of [lane]. [costMult] scales the price (see [quote]); the coins are charged once, here.
  /// A purchase the wallet cannot pay emits [CannotAfford] (with the cost and a retry of this very call).
  bool buy(int lane, BuyMode mode, {double costMult = 1}) {
    sinceLastTap = 0;
    final q = quote(lane, mode, costMult: costMult);
    if (q.locked || q.atCap || q.gated) return false;
    if (!q.canAfford) {
      _emit(CannotAfford(cost: q.cost, retry: () => buy(lane, mode, costMult: costMult)));
      return false;
    }
    final before = s.levels[lane];
    s.coins -= q.cost;
    s.levels[lane] = before + q.count;
    s.stats.upgrades += q.count;
    s.life.upgrades += q.count;
    ledger.recordUpgrade();
    selected = lane;
    if (before == 0) {
      s.life.buildingsBuilt++;
      _visitTimer[lane] = 1.2;
      _emit(BuildingBuilt(lane));
    } else {
      final newForm = stageCfg.formFor(s.levels[lane], lane) != stageCfg.formFor(before, lane);
      _emit(BuildingUpgraded(lane, s.levels[lane], newForm: newForm));
    }
    // One event per income milestone this purchase carried the building across.
    for (final m in stageCfg.milestones) {
      if (m.key > stageCfg.oldLevelOf(lane, before) && m.key <= stageCfg.oldLevelOf(lane, s.levels[lane])) _emit(MilestoneReached(lane, m.key, m.value));
    }
    _city.refresh(s.levels);
    _city.checkStars(_emit);
    _city.checkMood(_emit);
    _checkStageReady();
    _afterProgress();
    notifyListeners();
    return true;
  }

  /// Finished buildings of the city (the level gate counts them).
  int get cityBuildingCount => _city.enabled ? s.city.parcels.where((p) => p.level > 0).length : 1 << 20;

  /// Highest level an income building may buy now (stage cap, lowered by the level gate while the village is small).
  int get laneLimit => stageCfg.levelLimit(cityBuildingCount);
  int laneLimitOf(int lane) => stageCfg.levelLimit(cityBuildingCount, lane);

  bool get allAtCap {
    for (var i = 0; i < s.levels.length; i++) {
      if (s.levels[i] < stageCfg.capOf(i)) return false;
    }
    return true;
  }



  // ---- boosts / offline / daily -----------------------------------------

  // ---- free-coins rewarded ad (the ads layer shows the ad, then calls claimAdCoins) ----

  /// Coins the next free-coins ad pays: max(minReward, minutes x the nominal income per minute).
  double get adCoinsAmount => math.max(cfg.adCoinsMinReward, eco.nominalRate(s) * 60 * (stageCfg.adNum('adCoinsMinutes') ?? cfg.adCoinsMinutes));

  /// Coins the automatic event-break rewarded interstitial pays (plan 8.2): [EconomyConfig.eventBreakMinutes] of the
  /// city's current nominal income, never below the city's floor. The card shows exactly this number before the ad.
  double get eventBreakAmount => math.max(
        stageCfg.adNum('eventBreakMinReward') ?? cfg.eventBreakMinReward,
        eco.nominalRate(s) * 60 * (stageCfg.adNum('eventBreakMinutes') ?? cfg.eventBreakMinutes),
      ).roundToDouble();

  /// Pays a watched event-break ad: [amount] (the number the card showed) counted as earned, like [grant]. Once per call.
  double claimEventBreak(double amount) {
    if (!(amount > 0)) return 0;
    _addCoins(amount, 'eventBreak');
    ledger.recordAd('eventBreak');
    _afterProgress();
    notifyListeners();
    return amount;
  }

  /// Pays [adCoinsAmount] after a watched free-coins ad (counted as earned, like [grant]) and counts `life.adCoins`.
  /// No cooldown and no daily cap (owner order 2026-12-12): the next view may follow at once.
  double claimAdCoins() {
    sinceLastTap = 0;
    final amount = adCoinsAmount;
    _addCoins(amount, 'adCoins');
    ledger.recordAd('adCoins');
    s.life.adCoins++;
    _emit(AdCoinsClaimed(amount));
    _afterProgress();
    notifyListeners();
    return amount;
  }

  // ---- low-money and half-price rewarded ads (the ads layer shows the ad, then calls these) ----

  /// Coins the "You need X more" ad pays for a [shortfall]: the shortfall plus a margin
  /// (`lowMoney.overshoot` x it), at least `lowMoney.minMinutes` of nominal income, at most `lowMoney.capMinutes`
  /// of nominal income (never below `lowMoney.minReward`). Above the cap the ad cannot cover the shortfall alone.
  double lowMoneyAmount(double shortfall) {
    final perMinute = _perMinute;
    final floor = perMinute * cfg.lowMoneyMinMinutes;
    final cap = math.max(cfg.lowMoneyMinReward, perMinute * cfg.lowMoneyCapMinutes);
    final want = math.max(shortfall > 0 ? shortfall * cfg.lowMoneyOvershoot : 0.0, floor);
    return math.min(math.max(want, cfg.lowMoneyMinReward), cap);
  }

  /// A watched low-money ad pays [amount] (counted as earned, like [grant]) and, when the wallet then covers [cost],
  /// carries out the refused purchase with [retry] exactly once. Returns true when [retry] ran and went through.
  bool payLowMoney(double amount, {required double cost, bool Function()? retry}) {
    sinceLastTap = 0;
    grant(amount, 'lowMoney');
    ledger.recordAd('lowMoney');
    if (retry == null || s.coins + 1e-9 < cost) return false;
    return retry();
  }

  /// The price factor of the half-price upgrade ad (`halfPrice.factor`).
  double get halfPriceFactor => cfg.halfPriceFactor;

  /// The price factor of the half-price ad for an upgrade costing [cost]: half, but the discount never exceeds
  /// `halfPrice.capMinutes` of the nominal income.
  double halfPriceFactorFor(double cost) => cost <= 0 ? 1.0 : math.max(cfg.halfPriceFactor, 1 - (stageCfg.adNum('halfPriceCapMinutes') ?? cfg.halfPriceCapMinutes) * _perMinute / cost);

  /// An upgrade costing [cost] is worth a half-price ad: at least `halfPrice.minMinutes` of nominal income.
  bool halfPriceWorth(double cost) => cost >= _perMinute * cfg.halfPriceMinMinutes;

  void startBoost([double seconds = 300.0]) {
    s.boostLeft = (s.boostLeft + seconds).clamp(0.0, 1800.0);
    _emit(const BoostStarted());
    notifyListeners();
  }

  bool get hasAffordableBuildingUpgrade {
    for (var i = 0; i < lanes; i++) {
      if (isUnlocked(i) && quote(i, BuyMode.one).canAfford) return true;
    }
    return false;
  }

  double get coins => s.coins;

  int countOfCityBuilding(String type) => s.city.countOf(type);

  bool get hasEmptyPlot => hasCity
      ? parcels.any((p) => p.state == ParcelState.empty && p.districtOwned)
      : [for (var i = 0; i < lanes; i++) i].any((i) => isUnlocked(i) && !isBuilt(i));

  bool get hasBuildAlert =>
      hasEmptyPlot ||
      hasAffordableBuildingUpgrade;

  // ---- Phase B4: Free Upgrade for All --------------------------------------

  int get freeUpgradeAds => s.freeUpgradeAds;

  bool get hasAnyBuildingUnderCap {
    for (var i = 0; i < lanes; i++) {
      if (isBuilt(i) && s.levels[i] < laneLimitOf(i)) return true;
    }
    return false;
  }

  bool canWatchFreeUpgradeAd(DateTime now) {
    if (!hasAnyBuildingUnderCap) return false;
    return s.freeUpgradeAds < 3;
  }

  bool recordFreeUpgradeAdWatched(DateTime now) {
    if (!canWatchFreeUpgradeAd(now)) return false;
    ledger.recordAd('freeUpgrade');
    s.freeUpgradeAds++;
    if (s.freeUpgradeAds >= 3) {
      for (var i = 0; i < lanes; i++) {
        if (isBuilt(i) && s.levels[i] < laneLimitOf(i)) {
          final before = s.levels[i];
          s.levels[i] = stageCfg.stepUp(i, before, laneLimitOf(i));
          s.stats.upgrades++;
          s.life.upgrades++;
          final newForm = stageCfg.formFor(s.levels[i], i) != stageCfg.formFor(before, i);
          _emit(BuildingUpgraded(i, s.levels[i], newForm: newForm));
          for (final m in stageCfg.milestones) {
            if (m.key > stageCfg.oldLevelOf(i, before) && m.key <= stageCfg.oldLevelOf(i, s.levels[i])) {
              _emit(MilestoneReached(i, m.key, m.value));
            }
          }
        }
      }
      _city.refresh(s.levels);
      _city.checkStars(_emit);
      _city.checkMood(_emit);
      _checkStageReady();
      _afterProgress();

      s.freeUpgradeAds = 0; // no cooldown, no daily cap: the next three views may follow at once
    }
    notifyListeners();
    return true;
  }

  bool isNeedActive(String need) => _city.needActive(need);

  // ---- Council and region (REWORK_PLAN 3.6 / 3.7, R4) --------------------------------

  /// One helper for every permanent bonus (docs/r4-r6-logic.md section 7): percent keys add, the consumer converts
  /// to a multiplier. Council levels today; landmarks and the term charter join here in R6.
  double metaEffect(String key) {
    final lc = cfg.landmarksCfg, nt = cfg.newTermCfg;
    var v = s.council.effect(cfg.councilCfg, key) + (lc == null ? 0.0 : s.landmarks.effect(lc, key));
    if (nt != null) {
      // the term's charter (signed percent; fewer_plots becomes the land price)
      v += key == 'land_cost_pct'
          ? -nt.charterEffect(s.newTerm.charter, 'free_plots_pct') * nt.landCostFactor
          : nt.charterEffect(s.newTerm.charter, key);
    }
    // R8: the permanent perks of the mayor rank (income percent, longer offline cap); capped in mayor_achievements.json
    if (key == 'income_pct') {
      v += mayorPerks.incomePct;
    } else if (key == 'offline_cap_hours') {
      v += mayorPerks.offlineHours;
    }
    // decor on its spots (challenges.json `decor`): each shown piece adds a little satisfaction
    if (key == 'satisfaction_pct' && s.decorShown.isNotEmpty) {
      v += s.decorShown.length * (cfg.challengesCfg?.decorSatisfactionPctEach ?? 0);
    }
    return v;
  }

  /// Income multiplier of the permanent systems: council `income_pct` times the region bonus of the finished cities.
  double get metaIncomeMult =>
      (1 + metaEffect('income_pct') / 100) *
      (1 + s.region.incomePct(cfg.regionCfg, councilRegionPct: metaEffect('region_income_pct')) / 100) *
      (cfg.newTermCfg == null ? 1.0 : s.newTerm.permanentIncomeMultiplier(cfg.newTermCfg!));

  /// Region bonus (percent) alone, for the region screen.
  double get regionIncomePct => s.region.incomePct(cfg.regionCfg, councilRegionPct: metaEffect('region_income_pct'));

  /// Stars ever earned (the region's; banked term stars join in R6) and what the council can still spend.
  int get earnedStars => s.newTerm.earnedStars(s.region);
  int get availableStars => s.council.availableStars(earnedStars);

  /// Completed new terms (R6 wires the new term; the council's tier-3 nodes need them).
  int get termsCompleted => s.newTerm.termsCompleted;

  CouncilBuyResult councilCheck(String id) => councilNodeActive(id) || !cfg.councilCfg.nodes.containsKey(id)
      ? s.council.check(cfg.councilCfg, id, earnedStars: earnedStars, termsCompleted: termsCompleted)
      : CouncilBuyResult.locked;

  /// Buys one council level with stars. Mutates only on [CouncilBuyResult.ok].
  CouncilBuyResult buyCouncil(String id) {
    if (!councilNodeActive(id)) return CouncilBuyResult.locked;
    final r = s.council.buy(cfg.councilCfg, id, earnedStars: earnedStars, termsCompleted: termsCompleted);
    if (r == CouncilBuyResult.ok) {
      _emit(CouncilBought(id, s.council.levelOf(id)));
      _cityChanged();
      _mark();
    }
    return r;
  }

  /// Free respec: every bought level is refunded, the levels of the migration stay. Returns the stars refunded.
  int respecCouncil() {
    final n = s.council.respec();
    if (n > 0) {
      _cityChanged();
      _mark();
    }
    return n;
  }

  /// Council nodes whose effects a later update still has to wire: shown but not buyable, so no star is wasted
  /// (none left since R6).
  static const Set<String> _kLaterEffectKeys = <String>{}; // R6: every council effect is wired now

  /// True when [id] has an effect that does something today.
  bool councilNodeActive(String id) {
    final n = cfg.councilCfg.nodes[id];
    return n != null && n.effects.keys.any((k) => !_kLaterEffectKeys.contains(k));
  }

  /// True when at least one council level can be bought with the stars at hand (the bottom-bar dot).
  bool get hasCouncilPurchase {
    for (final n in cfg.councilCfg.nodes.values) {
      if (councilNodeActive(n.id) && councilCheck(n.id) == CouncilBuyResult.ok) return true;
    }
    return false;
  }

  /// Region milestones ready to claim (stars reached, not claimed yet).
  List<RegionMilestone> get readyMilestones => s.region.readyMilestones(cfg.regionCfg);

  /// Claims a region milestone: its gems are paid now (its decor goes to the collection in R6).
  MilestoneReward? claimMilestone(String id) {
    final r = s.region.claimMilestone(cfg.regionCfg, id);
    if (r == null) return null;
    addGems(r.gems);
    if (r.decor.isNotEmpty) s.decor.add(r.decor);
    _mark();
    notifyListeners();
    return r;
  }

  /// Daily council perks: free relocations and free incident fixes left today.
  int get freeMovesLeft => math.max(0, metaEffect('free_relocations_per_day').floor() - s.freeMovesUsed);
  int get freeFixesLeft => math.max(0, metaEffect('free_incident_fix_per_day').floor() - s.freeFixesUsed);

  static const Set<String> _kFactoryTypes = {'factory', 'industry'};

  /// Finished factories with a finished house next to them (the mastery of the third city; 0 while a city has no factories).
  int get factoriesBesideHomes {
    final c = _city.cfg;
    final g = c?.neighbors;
    if (c == null || g == null) return 0;
    final ps = s.city.parcels;
    var n = 0;
    for (var i = 0; i < ps.length && i < g.length; i++) {
      if (ps[i].level <= 0 || !_kFactoryTypes.contains(ps[i].type)) continue;
      for (final q in g[i]) {
        if (q < ps.length && ps[q].level > 0 && (c.type(ps[q].type)?.isHouse ?? false)) {
          n++;
          break;
        }
      }
    }
    return n;
  }

  bool _masteryMetFor(RegionCityDef def) {
    switch (def.mastery.metric) {
      case 'finale_stars':
        return finaleBestStars >= def.mastery.target;
      case 'factories_beside_homes':
        return factoriesBesideHomes <= def.mastery.target;
      default:
        return false; // contracts and carbon belong to cities 4 and 5 (R5 content, not wired yet)
    }
  }

  /// Folds the current city into the region record (idempotent). A city counts as finished once its stage is ready
  /// (every quest and goal of the stage was met), so goals count with it.
  void _reportCity() {
    final rc = cfg.regionCfg;
    if (s.stage >= rc.cities.length) return;
    final def = rc.cities[s.stage];
    final done = s.stageReady || s.gameCompleted;
    final got = s.region.report(
      rc,
      def.id,
      CityResult(
        finished: done,
        goalsAll: done,
        masteryMet: done && _masteryMetFor(def),
        finaleStars: finaleBestStars,
        refIncomePerSec: done ? incomePerSecond : 0,
        playSeconds: done ? _disaster.stagePlayTime : 0,
      ),
    );
    if (got > 0) {
      _emit(CityStarsEarned(def.id, got, s.region.starsOf(def.id)));
      _mark();
    }
  }

  /// Adds offline earnings for [seconds] away. Returns the amount (0 if too short). The city stays paused; a
  /// cosmetic construction site simply ends.
  double applyOffline(double seconds) {
    if (seconds > 0) _city.finishSites(s.levels, _emit);
    final capHours = cfg.offlineCapHours + metaEffect('offline_cap_hours');
    final amount = eco.offlineEarnings(
          s,
          seconds,
          isAutoActive: isAutoActive,
          managerBoostOf: managerBoostOf,
          capHours: capHours,
        ) *
        metaIncomeMult;
    if (amount > 0) {
      _addCoins(amount);
    }
    final secs = math.min(seconds, capHours * 3600);
    if (secs >= cfg.offlineMinSeconds) {
      for (var b = 0; b < lanes; b++) {
        if (!isBuilt(b)) continue;
        if (!isAutoActive(b)) {
          final cap = eco.pendingCap(stageCfg, b, s.levels[b]);
          final produced = incomeRate(b) * secs;
          s.pending[b] = math.min(cap, s.pending[b] + produced);
        }
      }
    }
    if (amount > 0) {
      notifyListeners();
    }
    return amount;
  }

  static int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  void addGems(int amount) {
    if (amount <= 0) return;
    s.gems += amount;
    notifyListeners();
  }

  bool spendGems(int amount) {
    if (amount <= 0) return true;
    if (s.gems < amount) return false;
    s.gems -= amount;
    notifyListeners();
    return true;
  }

  bool dailyAvailable(DateTime now) {
    s.checkShopDailyReset(dateKey(now));
    return s.lastDailyDate != dateKey(now);
  }

  /// Index (0..6) of the reward that a claim today would give.
  int dailyDayToClaim(DateTime now) {
    final y = dateKey(now.subtract(const Duration(days: 1)));
    if (s.lastDailyDate == y && s.dailyDay >= 0) return (s.dailyDay + 1) % kDailyGiftSchedule.length;
    return 0;
  }

  DailyGiftReward claimDailyGift(DateTime now) {
    noteDay(now);
    if (!dailyAvailable(now)) return const DailyGiftReward(day: 0, coins: 0, gems: 0);
    final dayIdx = dailyDayToClaim(now);
    s.dailyDay = dayIdx;
    s.lastDailyDate = dateKey(now);

    final spec = kDailyGiftSchedule[dayIdx % kDailyGiftSchedule.length];
    final coins = math.max(cfg.dailyMinReward, eco.nominalRate(s) * spec.incomeSeconds);
    _addCoins(coins);
    if (spec.gems > 0) addGems(spec.gems);

    notifyListeners();
    return DailyGiftReward(
      day: dayIdx + 1,
      coins: coins,
      gems: spec.gems,
    );
  }

  double dailyRewardAmount(DateTime now) =>
      math.max(cfg.dailyMinReward, eco.nominalRate(s) * kDailyGiftSchedule[dailyDayToClaim(now)].incomeSeconds);

  double claimDaily(DateTime now, {int mult = 1}) {
    final res = claimDailyGift(now);
    if (mult > 1 && res.coins > 0) {
      _addCoins(res.coins * (mult - 1));
    }
    return res.coins * mult;
  }

  /// Lucky Wheel
  bool wheelSpinAvailable(DateTime now) => true; // no daily cap on an optional ad (owner order 2026-12-12)

  WheelPrize? spinLuckyWheel(DateTime now, {math.Random? rng}) {
    final r = (rng ?? this.rng).nextInt(100);
    var accum = 0;
    var chosen = 0;
    for (var i = 0; i < kWheelSlots.length; i++) {
      accum += kWheelSlots[i].weight;
      if (r < accum) {
        chosen = i;
        break;
      }
    }
    final slot = kWheelSlots[chosen];
    var coins = 0.0;
    if (slot.coinsIncomeSec > 0) {
      coins = math.max(cfg.dailyMinReward, eco.nominalRate(s) * slot.coinsIncomeSec);
      _addCoins(coins);
    }
    if (slot.gems > 0) addGems(slot.gems);
    if (slot.boostSec > 0) s.boostLeft += slot.boostSec;

    notifyListeners();
    return WheelPrize(
      slot: chosen,
      id: slot.id,
      coins: coins,
      gems: slot.gems,
      boostSeconds: slot.boostSec.toDouble(),
    );
  }

  /// Shop ad offers
  bool claimShopAdGems(DateTime now) {
    addGems(2);
    notifyListeners();
    return true;
  }

  double get gemExchangeCooldownLeft =>
      math.max(0.0, cfg.gemExchangeCooldownSeconds - (time - s.lastGemExchangeTime));

  bool get isGemExchangeOnCooldown => gemExchangeCooldownLeft > 0;

  int gemExchangeCostForTier(int tier) => switch (tier) {
        1 => cfg.gemExchangeTier1Cost,
        2 => cfg.gemExchangeTier2Cost,
        _ => cfg.gemExchangeTier3Cost,
      };

  double gemExchangeSecondsForTier(int tier) => switch (tier) {
        1 => cfg.gemExchangeTier1Minutes * 60,
        2 => cfg.gemExchangeTier2Minutes * 60,
        _ => cfg.gemExchangeTier3Minutes * 60,
      };

  double gemExchangeValueForTier(int tier) {
    final sec = gemExchangeSecondsForTier(tier);
    return math.max(50.0, eco.nominalRate(s) * sec);
  }

  bool canBuyShopCoinsWithGems(int tier, [DateTime? now]) {
    final dt = now ?? DateTime.now();
    s.checkShopDailyReset(dateKey(dt));
    if (s.gemExchangesToday >= cfg.gemExchangeDailyLimit) return false;
    if (isGemExchangeOnCooldown) return false;
    final cost = gemExchangeCostForTier(tier);
    return s.gems >= cost;
  }

  bool buyShopCoinsWithGems(int tier, [DateTime? now]) {
    final dt = now ?? DateTime.now();
    s.checkShopDailyReset(dateKey(dt));
    if (s.gemExchangesToday >= cfg.gemExchangeDailyLimit) return false;
    if (isGemExchangeOnCooldown) return false;
    final cost = gemExchangeCostForTier(tier);
    if (s.gems < cost) return false;

    spendGems(cost);
    s.gemExchangesToday++;
    s.lastGemExchangeTime = time;

    final coins = gemExchangeValueForTier(tier);
    _addCoins(coins);
    notifyListeners();
    return true;
  }

  bool claimOfflineGems4x(double baseAmount) {
    if (s.gems < cfg.offline4xGemsCost || baseAmount <= 0) return false;
    spendGems(cfg.offline4xGemsCost);
    grant(baseAmount * 3);
    notifyListeners();
    return true;
  }

  bool get hasShopBadge {
    // R8: with the mayor calendar the shop no longer carries a daily gift (the calendar is the one daily reward)
    if (dailyGiftFolded) return false;
    final now = DateTime.now();
    s.checkShopDailyReset(dateKey(now));
    return dailyAvailable(now);
  }

  // ---- quests ------------------------------------------------------------

  double _baselineFor(QuestDef d) => d.relative ? rules.statFor(d.type, s) : 0;

  void _refillQuests() {
    if (s.gameCompleted) return;
    final normal = stageQuests.length - 1;
    for (var i = 0; i < kQuestSlots; i++) {
      if (s.slots[i] != null) continue;
      if (s.questsHandedOut < normal) {
        final idx = s.questsHandedOut;
        s.slots[i] = QuestSlotState(idx, _baselineFor(stageQuests[idx]));
        s.questsHandedOut++;
      } else if (!s.finalHandedOut && s.questsClaimed >= normal) {
        s.slots[i] = QuestSlotState(normal, 0);
        s.finalHandedOut = true;
      }
      _ready[i] = false;
    }
  }

  /// True while the final quest is not out yet (normal quests are still unclaimed).
  bool get finalQuestLocked => !s.gameCompleted && !s.finalHandedOut;

  QuestView? questView(int slot) {
    final st = s.slots[slot];
    if (st == null) return null;
    final d = stageQuests[st.index];
    final p = rules.progress(d, st, s);
    final t = rules.target(d, s);
    return QuestView(slot, d, p, t, p >= t, rules.reward(d, s));
  }

  void _checkQuestReady() {
    for (var i = 0; i < kQuestSlots; i++) {
      final v = questView(i);
      if (v == null) {
        _ready[i] = false;
        continue;
      }
      if (v.done && !_ready[i]) {
        _ready[i] = true;
        _emit(QuestReady(i));
        _mark();
      } else if (!v.done) {
        _ready[i] = false;
      }
    }
  }

  /// The final quest is satisfied once it is out, every building is at the cap and the scenario's city
  /// objectives are met (satisfaction held, population, mandatory buildings...).
  void _checkStageReady() {
    if (s.gameCompleted || s.stageReady || !s.finalHandedOut) return;
    if (!_disaster.stageClimacticResolved) {
      if (!_disaster.firstDisasterTriggered && !_disaster.hasActiveDisaster) {
        _disaster.triggerClimacticDisaster(stage: stage, emit: _emit);
      }
      return;
    }
    if (rules.lanesAtCap(s) < lanes) return;
    for (final g in rules.finalGoals) {
      if (!rules.goalDone(g)) return;
    }
    s.stageReady = true;
    _reportCity();
    _emit(const StageReady());
    _evalStory();
    _mark();
  }

  /// Claims a finished quest. [rewardMult] is 2 after a rewarded ad. Returns coins gained.
  /// Claiming the final quest only pays its reward: the stage advances with [advanceStage].
  double claimQuest(int slot, {int rewardMult = 1}) {
    sinceLastTap = 0;
    final v = questView(slot);
    if (v == null || !v.done) return 0;
    final reward = v.reward * rewardMult;
    _addCoins(reward, 'quest');
    if (rewardMult > 1) {
      ledger.recordAd('questDouble');
    }
    s.slots[slot] = null;
    _ready[slot] = false;
    s.questsClaimed++;
    // Scripted problems due at this very claim strike now, before the fix this claim unlocks can be bought.
    if (_city.onClaimed(s.levels, s.questsClaimed, rng, _emit)) _afterProgress();
    _emit(QuestClaimed(slot, reward));
    if (v.def.isFinal) {
      _checkStageReady();
    } else {
      _refillQuests();
    }
    _evalStory();
    notifyListeners();
    return reward;
  }

  // ---- stages ------------------------------------------------------------

  /// Starts [stage] (0-based) from zero: start coins, the free building at level 1, nothing pending,
  /// no automation, fresh stats and quests, no customers. Emits [StageStarted].
  void startStage(int stage) {
    s.startStage(cfg, stage);
    s.coins *= math.max(0.0, 1 + metaEffect('start_coins_pct') / 100);
    // charter `grumpy_city`: the city starts less happy (it climbs back by itself)
    if (s.city.sat >= 0) s.city.sat = (s.city.sat * math.max(0.0, 1 + metaEffect('satisfaction_start_pct') / 100)).clamp(0.0, 100.0);
    if (s.stage < cfg.regionCfg.cities.length) s.region.activeCity = cfg.regionCfg.cities[s.stage].id;
    s.gameCompleted = false;
    ledger.resetForStage();
    _disaster.resetForStage(stage);
    stageQuests = generateStageQuests(cfg, s.stage);
    _resetRuntime();
    _refillQuests();
    _emit(StageStarted(s.stage));
    _afterProgress();
    notifyListeners();
  }

  /// Called by the UI after the "Next stage" celebration: moves to the next stage and starts it
  /// from zero. On the last stage it completes the game instead (the player keeps playing the map).
  /// Does nothing unless [stageReady].
  void advanceStage() {
    if (!s.stageReady) return;
    _reportCity();
    s.life.stagesCompleted++;
    if (isLastStage) {
      s.stageReady = false;
      s.gameCompleted = true;
      _reportCity();
      for (var i = 0; i < kQuestSlots; i++) {
        s.slots[i] = null;
        _ready[i] = false;
      }
      _emit(const GameCompleted());
      _afterProgress();
      notifyListeners();
    } else {
      startStage(s.stage + 1);
    }
  }

  // ---- City (Mayor Campaign) ---------------------------------------------------------
  // docs/mayor-contract.md section 4. Prices are minutes of the nominal income (no boost, no city multiplier).

  /// True when the stage has a city layer (city{N}.json).
  bool get hasCity => _city.enabled;

  /// City config of the current stage (null = no city layer).
  CityConfig? get cityCfg => _city.cfg;

  int get population => s.city.population.floor();

  /// People who want to live here (the jobs of the income buildings).
  int get populationDemand => _city.d.demand.round();
  int get housingCapacity => _city.d.housingCap.round();

  /// People who want to live here but have no home: max(0, demand - capacity) ([housingVacancy] = the opposite).
  int get housingShortage => _city.d.shortage.round();
  int get housingVacancy => _city.d.vacancy.round();

  /// Satisfaction 0..100 (0.6 x weighted average of the needs + 0.4 x the worst need - problems + rent policy).
  double get satisfaction => _city.d.satisfaction;

  /// Mood face 0 (furious) .. 4 (delighted), with a little hysteresis.
  int get mood => s.city.mood < 0 ? _city.d.moodRaw : s.city.mood;
  int get cityStars => _city.d.stars;

  /// Multiplier on every bubble income, automation, gold and VIP: the satisfaction multiplier (0.5 .. 1.4 with the
  /// shipped config) times the efficiency [cityEfficiency]; 1 without a city.
  double get cityIncomeMult => _city.enabled ? _city.d.totalMult : 1.0;

  /// The satisfaction the indicators call for right now: [satisfaction] follows it with inertia (start 60, at most
  /// +1 point per `riseSecondsPerPoint`). Tests and tools use it to pin the city.
  double get satisfactionTarget => _city.d.satTarget;

  /// Tests / tools: pins the shown satisfaction at [value] (null = back to the inertia). The city is recomputed.
  void pinSatisfaction(double? value) {
    _city.pinSat = value;
    if (value != null) s.city.sat = value;
    _cityChanged();
  }

  /// Production efficiency `0.5 + 0.5 * min(power coverage, water coverage)` (floor in the city json): 1 while the
  /// power / water are covered or not buildable yet. It lowers the income, it never stops the game.
  double get cityEfficiency => _city.enabled ? _city.d.eff : 1.0;

  /// Traffic congestion ratio (0..1) in Stage 2 & 3.
  double get trafficCongestion => _city.enabled ? _city.d.congestion : 0.0;

  /// Traffic income efficiency (1.0 - 0.12 * trafficCongestion).
  double get trafficEfficiency => _city.enabled ? _city.d.trafficEff : 1.0;

  /// Rent and upkeep per second right now; [budgetPerSecond] = rent - upkeep (negative = paid from the income,
  /// at most `budget.maxIncomeShare` of it).
  double get rentPerSecond => _city.enabled ? _city.d.rentFrac * _nominal * metaIncomeMult : 0;
  double get upkeepPerSecond => _city.enabled ? _city.d.upkeepFrac * _nominal : 0;
  double get budgetPerSecond => rentPerSecond - upkeepPerSecond;

  /// Services work at reduced capacity (budget negative with an empty wallet for `budget.underfundedAfter` s).
  bool get underfunded => s.city.underfunded;
  RentPolicy get rentPolicy => s.city.policy;
  List<ParcelView> get parcels => _city.parcelViews(_perMinute, s.coins);
  List<BuildingTypeView> get buildingTypes => _city.typeViews(s.levels, s.questsClaimed, _nominal, _perMinute, s.coins);

  /// The types the build menu may offer on [parcel]: those of its zone (housing | care | utility) and size, locked
  /// ones included (`unlocked` tells). Building any other type there is refused by [startBuild].
  List<BuildingTypeView> typesForParcel(int parcel) {
    final ids = {for (final t in _city.typesForParcel(parcel)) t.id};
    return [
      for (final t in buildingTypes)
        if (ids.contains(t.id)) t,
    ];
  }
  List<DistrictView> get districts => _city.districtViews(s.questsClaimed, _perMinute, s.coins);
  List<NeedView> get needs => _city.needViews();
  List<ProblemView> get problems => _city.problemViews(_perMinute, s.coins);

  /// At most three advices, most urgent first (problems, the open scenario goals, the needs, the budget).
  List<AdviceView> get advice => _city.advice(s.questsClaimed, _openGoals());

  /// Active problems plus an underfunded city (the red badge of the city button).
  int get cityAlerts => s.city.problems.length + (s.city.underfunded ? 1 : 0);

  /// `housing | education | health | clean | parks` indicator (0..100) or `happiness` (= [satisfaction]).
  double cityIndicator(String id) => _city.d.valueOf(id);

  /// What-if once [type] stands at its next level on [parcel] (null if the parcel cannot take it).
  BuildPreview? previewBuild(String type, int parcel) => _city.previewBuild(type, parcel, s.levels, _nominal, _perMinute);

  /// Best free parcel for [type]: owned district, fitting size (exact first), the core first, then by index.
  int? suggestParcel(String type, {bool useNeighbors = true}) => _city.suggestParcel(type, useNeighbors: useNeighbors);

  /// Satisfaction points the neighbourhood gives the city right now (0 in a city without a neighbour graph).
  double get adjacencySat => _city.enabled ? (_city.d.adj?.sat ?? 0) : 0;

  /// The empty parcels [type] may be built on now.
  List<int> freeLots(String type) => _city.freeLots(type);

  /// Whether [type] / district [id] is open in the scenario (claimed quests).
  bool typeUnlocked(String type) => _city.typeUnlocked(type, s.questsClaimed);
  bool districtUnlocked(String id) => _city.districtUnlocked(id, s.questsClaimed);

  /// The final quest's objectives: every income building at the cap (goal null, `questFinal`), then the city goals.
  List<GoalView> get finalGoals {
    final caps = rules.lanesAtCap(s);
    return [
      GoalView(null, 'questFinal', caps.toDouble(), lanes.toDouble(), caps >= lanes),
      for (final g in rules.finalGoals)
        GoalView(g, g.textKey, math.min(_city.goalValue(g), g.target), g.target, rules.goalDone(g)),
    ];
  }

  /// Every normal quest of the stage in scenario order with its state (the Objectives tab).
  List<ScenarioStep> get scenarioSteps {
    final active = <int, int>{};
    for (var i = 0; i < kQuestSlots; i++) {
      final st = s.slots[i];
      if (st != null) active[st.index] = i;
    }
    return [
      for (var i = 0; i < stageQuests.length - 1; i++)
        ScenarioStep(i, stageQuests[i], claimed: i < s.questsHandedOut && !active.containsKey(i), slot: active[i]),
    ];
  }

  /// Goals of the visible quests that are not done yet (+ the final ones once the final quest is out).
  List<CityGoal> _openGoals() {
    final out = <CityGoal>[];
    for (var i = 0; i < kQuestSlots; i++) {
      final st = s.slots[i];
      final g = st == null ? null : stageQuests[st.index].goal;
      if (g != null && !rules.goalDone(g)) out.add(g);
    }
    if (s.finalHandedOut) out.addAll(rules.finalGoals.where((g) => !rules.goalDone(g)));
    return out;
  }

  /// Deprecated v2 names (the UI wave removes their uses).
  double get cityHappiness => satisfaction;
  @Deprecated('v3: houses are buildings on parcels (parcels / startBuild)')
  List<HouseView> get houses => const [];
  @Deprecated('v3: civic projects were removed (buildingTypes / startBuild)')
  List<ProjectView> get projects => const [];
  @Deprecated('v3: use startBuild / startUpgrade')
  bool buildHouse(int i) => false;
  @Deprecated('v3: civic projects were removed')
  bool buildProject(String id) => false;

  /// What-if with another rent policy and/or without problem [solve] (v2 API; [house] / [project] are ignored).
  CityPreview previewCity({RentPolicy? policy, int? house, String? project, String? solve}) =>
      _city.preview(s.levels, _nominal, policy: policy, solve: solve);

  /// Nominal income per second / minute (no boost, no city multiplier): city prices are minutes of it.
  double get _nominal => eco.nominalRate(s);
  double get _perMinute => _nominal * 60;

  /// Nominal income per minute (the unit of rewards and prices of the play layer).
  double get nominalPerMinute => _perMinute;

  void _tickCity(double dt) {
    if (!_city.enabled) return;
    _disaster.tick(dt, city: _city, perMinute: _perMinute, emit: _emit);
    final cs = crews;
    if (cs != null) {
      cs.speedMult = math.max(0.2, 1 + metaEffect('crew_speed_pct') / 100);
      cs.rateMult = math.max(0.2, 1 + metaEffect('incident_rate_pct') / 100);
      _crewSyncLeft -= dt;
      if (_crewSyncLeft <= 0) {
        _crewSyncLeft = 1;
        cs.sync(_crewView);
      }
      cs.tick(dt, _crewView,
          playSeconds: s.playSeconds,
          allowRandom: !_disaster.hasActiveDisaster && s.reqPending == null,
          stage: s.stage);
    }
    if (_city.tick(dt, s.levels, s.questsClaimed, rng, _emit)) {
      _afterProgress();
      _mark();
    }
    final nominal = _nominal;
    final net = (_city.d.rentFrac * metaIncomeMult - _city.d.upkeepFrac) * nominal;
    if (net >= 0) {
      if (net > 0) {
        final r = net * dt;
        _addCoins(r);
        _rentAcc += r;
      }
      _city.noteBudget(dt, deficit: false, broke: false, levels: s.levels, emit: _emit);
    } else {
      // Upkeep above rent: the rest comes out of the income, at most a share of it; an empty wallet for too
      // long leaves the services underfunded.
      final due = math.min(-net * dt, _city.cfg!.maxIncomeShare * incomePerSecond * dt);
      final paid = math.min(due, s.coins);
      s.coins -= paid;
      upkeepPaid += paid;
      _city.noteBudget(dt, deficit: true, broke: s.coins <= 1e-9, levels: s.levels, emit: _emit);
    }
    _rentTimer += dt;
    if (_rentTimer >= _city.cfg!.rentPulse) {
      _rentTimer = 0;
      if (_rentAcc > 0) {
        _emit(RentCollected(_rentAcc));
        _rentAcc = 0;
        _mark();
      }
    }
  }

  /// Builds [type] (level 1) on the empty [parcel]: it works at once (capacity, upkeep, quests, unlocks); the map
  /// shows a cosmetic site for `cosmeticBuildSeconds`, then [BuildFinished]. False when the parcel is not free / not
  /// owned, the type is locked or does not fit, or the player cannot afford it (then [CannotAfford] is emitted).
  bool startBuild(int parcel, String type) {
    sinceLastTap = 0;
    if (_city.buildBlock(parcel, type, s.questsClaimed) != null) return false;
    final cost = _city.levelCost(_city.cfg!.type(type)!, 1, _perMinute) * _discount('build_discount_pct');
    if (!_pay(cost, () => startBuild(parcel, type))) return false;
    final preview = _city.placementPreviews(type)[parcel];
    _emit(BuildStarted(parcel, type, 1));
    _metaBuilt('place', parcel, type, preview: preview);
    _city.applyBuild(parcel, type, s.levels, _emit);
    _cityChanged();
    _checkQuestReady();
    return true;
  }

  /// Price factor of a council discount key (never below a quarter of the price).
  double _discount(String key) => math.max(0.25, 1 - metaEffect(key) / 100);

  /// What building [type] would do on each free parcel (neighbourhood preview), see [CityEngine.placementPreviews].
  Map<int, Placement> placementPreviews(String type) => _city.placementPreviews(type);

  /// Price of moving the finished building on [parcel] (null: it cannot move).
  double? moveCost(int parcel) => _city.moveCost(parcel, _perMinute);

  /// Moves the finished building of [from] to the empty parcel [to]: [moveCost] coins, or free when [free] (a watched
  /// ad). Level and capacity stay; the neighbourhood is re-evaluated at once.
  bool moveBuilding(int from, int to, {bool free = false}) {
    sinceLastTap = 0;
    if (_city.moveBlock(from, to) != null) return false;
    final cost = _city.moveCost(from, _perMinute)!;
    var perk = false;
    if (!free && freeMovesLeft > 0) {
      perk = true; // a council free relocation: no coins, no ad
    } else if (!free && !_pay(cost, () => moveBuilding(from, to))) {
      return false;
    }
    if (perk) s.freeMovesUsed++;
    final t = s.city.parcels[from].type!;
    final lv = s.city.parcels[from].level;
    _city.applyMove(from, to, s.levels);
    _emit(BuildStarted(to, t, lv));
    _emit(BuildFinished(to, t, lv));
    _metaBuilt('move', to, t);
    _cityChanged();
    return true;
  }

  /// Raises the building on [parcel] one level. Like [startBuild] the new level works at once; the map shows a
  /// cosmetic site for `cosmeticBuildSeconds`, then [BuildFinished].
  bool startUpgrade(int parcel) {
    sinceLastTap = 0;
    final base = _city.upgradeCost(parcel, _perMinute);
    final cost = base == null ? null : base * _discount('upgrade_discount_pct');
    if (cost == null || !_pay(cost, () => startUpgrade(parcel))) return false;
    final p = s.city.parcels[parcel];
    _emit(BuildStarted(parcel, p.type!, p.level + 1));
    _metaBuilt('upgrade', parcel, p.type!);
    _city.applyUpgrade(parcel, s.levels, _emit);
    _cityChanged();
    _checkQuestReady();
    return true;
  }

  /// Deprecated: buildings work the moment they are bought, there is nothing to speed up (always false).
  @Deprecated('v3: buildings work at once, nothing to speed up')
  bool speedUp(int parcel) => false;

  /// Buys district [id] (unlocked by the scenario, not owned yet): its parcels become usable.
  bool buyDistrict(String id) {
    sinceLastTap = 0;
    final dc = _city.cfg?.district(id);
    if (dc == null || s.city.owns(id) || !_city.districtUnlocked(id, s.questsClaimed)) return false;
    if (!_pay(_city.districtCost(dc, _perMinute), () => buyDistrict(id))) return false;
    _city.buyDistrictNow(id, s.levels);
    _emit(DistrictBought(id));
    _cityChanged();
    return true;
  }

  /// Pays for problem [id] (its `cost`). False if unknown or not affordable.
  bool solveProblem(String id) {
    sinceLastTap = 0;
    final i = s.city.problems.indexWhere((p) => p.id == id);
    if (i < 0) return false;
    final k = _city.cfg!.kind(s.city.problems[i].kind)!;
    if (!_pay(_city.problemCost(k, _perMinute), () => solveProblem(id))) return false;
    _city.resolve(i, ProblemEnd.paid, _emit);
    _cityChanged();
    return true;
  }

  void setRentPolicy(RentPolicy p) {
    if (!_city.enabled || s.city.policy == p) return;
    s.city.policy = p;
    _cityChanged();
  }

  /// Puts a problem of [kind] on the map right now, ignoring grace, gap and its trigger (tests, tutorials).
  /// False if the stage has no such kind, one is already active or there is nothing to anchor it to.
  bool spawnProblem(String kind, {bool scripted = false}) {
    final k = _city.cfg?.kind(kind);
    if (k == null || !_city.spawn(k, s.levels, rng, _emit, scripted: scripted)) return false;
    _cityChanged();
    return true;
  }

  /// Recomputes the city after `s.city` was edited directly (tests, tools); emits star / mood changes.
  void refreshCity() => _cityChanged();

  // ---- Disasters -----------------------------------------------------------------

  int get disastersSurvived => _disaster.disastersSurvived;
  double get lastDisasterDamage => _disaster.lastDisasterDamage;

  /// Player preparation action during disaster warning or preparation phase.
  /// Prep cuts impact damage by 50%.
  bool prepareDisaster() {
    sinceLastTap = 0;
    final ok = _disaster.prepare();
    if (ok) {
      _cityChanged();
    }
    return ok;
  }

  /// Immediate coin repair of [parcelIndex].
  bool repairDisasterParcel(int parcelIndex) {
    sinceLastTap = 0;
    final ok = _disaster.repairParcel(
      parcelIndex,
      s.coins,
      onPaid: (cost) => s.coins -= cost,
      emit: _emit,
    );
    if (ok) {
      _cityChanged();
    }
    return ok;
  }

  /// Repairs all damaged parcels affordable with current coins.
  int repairAllDisasters() {
    sinceLastTap = 0;
    final count = _disaster.repairAll(
      s.coins,
      onPaid: (cost) => s.coins -= cost,
      emit: _emit,
    );
    if (count > 0) {
      _cityChanged();
    }
    return count;
  }

  /// Starts the played finale of the current stage (the scheduled trigger does the same; tests, a later replay).
  bool startFinale() {
    final type = s.stage == 0 ? DisasterType.flood : (s.stage == 1 ? DisasterType.storm : DisasterType.fire);
    final ok = _disaster.startFinale(type, stage: s.stage, emit: _emit);
    if (ok) _cityChanged();
    return ok;
  }

  /// The finale of this city was played and the city is still waiting in it: it can be played again for more stars
  /// (a replay pays only the stars above the best so far; the best damage counts for the city's damage goal).
  bool get canReplayFinale =>
      _disaster.stageClimacticResolved && !_disaster.hasActiveDisaster && !s.gameCompleted && cfg.play != null && _disaster.crews != null;

  /// Best finale stars of the current city (0 = not played).
  int get finaleBestStars => s.stage < s.finaleStars.length ? s.finaleStars[s.stage] : 0;

  bool replayFinale() {
    if (!canReplayFinale) return false;
    return startFinale();
  }

  /// Preparation pick of the played finale (see [DisasterManager.choosePrep]).
  bool choosePrep(String option, {int? parcel}) {
    sinceLastTap = 0;
    final ok = _disaster.choosePrep(option, parcel: parcel);
    if (ok) notifyListeners();
    return ok;
  }

  /// The player is ready: the first wave comes now.
  void finaleReady() {
    sinceLastTap = 0;
    _disaster.setReady();
    notifyListeners();
  }

  bool _incidentHelpGiven = false;

  /// The "emergency help" offer (REWORK_PLAN 3.3): one extra crew, offered while a finale wave is running or while every
  /// crew is busy with an open incident; once per finale / per run of incidents.
  bool get emergencyCrewOffer {
    final cs = _disaster.crews;
    final play = cfg.play;
    if (cs == null || play == null) return false;
    if (cs.incidents.isEmpty) _incidentHelpGiven = false;
    final d = _disaster.active;
    if (d != null && d.played) return d.phase.name == 'impact' && !d.emergencyHelpClaimed;
    return cs.incidents.isNotEmpty && cs.idleCrews.isEmpty && !_incidentHelpGiven;
  }

  /// The reward of the emergency-help ad: one extra (temporary) crew that is gone when the emergency is over.
  bool grantEmergencyCrew() {
    if (!emergencyCrewOffer) return false;
    final d = _disaster.active;
    if (d != null && d.played) {
      d.emergencyHelpClaimed = true;
    } else {
      _incidentHelpGiven = true;
    }
    _disaster.crews!.addTemporary(cfg.play!.finale.extraCrewKind);
    s.ret.emergencyHelps++;
    notifyListeners();
    return true;
  }

  /// Applies emergency help: reduces damage and repair costs by 30%.
  void applyEmergencyHelp() {
    s.ret.emergencyHelps++;
    _disaster.applyEmergencyHelp(emit: _emit);
    _cityChanged();
  }

  /// Watches emergency help rewarded ad to reduce disaster damage by 30%.
  Future<bool> watchEmergencyHelp() async {
    if (ads == null) return false;
    final earned = await ads!.showRewarded(RewardedKind.emergencyHelp);
    if (earned) {
      applyEmergencyHelp();
    }
    return earned;
  }

  /// Triggers a disaster directly (tests, scenarios, cheats).
  bool triggerDisaster(
    String type, {
    bool isClimactic = false,
    bool isTutorial = false,
    double? warningDuration,
    double prepDuration = 15.0,
    double impactDuration = 8.0,
  }) {
    final ok = _disaster.startDisaster(
      type,
      isClimactic: isClimactic,
      isTutorial: isTutorial,
      warningDuration: warningDuration ?? (isClimactic ? 180.0 : 10.0),
      prepDuration: prepDuration,
      impactDuration: impactDuration,
      emit: _emit,
    );
    if (ok) {
      _cityChanged();
    }
    return ok;
  }

  void _cityChanged() {
    _city.refresh(s.levels);
    _city.checkStars(_emit);
    _city.checkMood(_emit);
    _checkStageReady();
    _afterProgress();
    notifyListeners();
  }

  // ---- lifetime: days, story, achievements ---------------------------------------

  /// Counts [now]'s calendar day as a played day (`life.daysPlayed`), at most once per day and only
  /// moving forward (turning the phone clock back never adds days). Call it when the game starts;
  /// [claimDaily] calls it too.
  void noteDay(DateTime now) {
    final k = dateKey(now);
    s.checkShopDailyReset(k);
    if (k > s.perkDay) {
      s.perkDay = k;
      s.freeMovesUsed = 0;
      s.freeFixesUsed = 0;
    }
    _noteRetentionDay(now);
    refreshChallenges(now);
    if (k <= s.lastPlayDate) return;
    s.lastPlayDate = k;
    s.life.daysPlayed++;
    _afterProgress();
    notifyListeners();
  }

  /// Story / achievement bookkeeping after anything that changed progress.
  void _afterProgress() {
    _checkAchievements();
    _evalStory();
  }

  /// Beats a returning player never gets (their condition already held at startup, see StoryBeat.quietForReturning).
  final Set<String> _storyQuiet = <String>{};

  /// Startup: story / achievement state that comes with the save.
  void _initMeta() {
    _storyOpen.addAll(cfg.story);
    if (s.legacyStoryBackfill) {
      // A save from before the story: the player already lived through the earlier chapters, so those
      // beats go straight into the chronicle. They still meet the guide of their current stage,
      // and the introduction, once.
      s.legacyStoryBackfill = false;
      for (final b in cfg.story) {
        final w = b.when;
        if (w.type == StoryTrigger.firstLaunch) continue;
        if (w.type == StoryTrigger.stageStart && w.stage == s.stage + 1) continue;
        if (_storyReached(w)) s.storySeen.add(b.id);
      }
    }
    if (s.legacyCityBackfill) {
      // A save from before City Life: the city beats of the stages already behind the player can never
      // trigger, so they go straight into the chronicle (readable there).
      s.legacyCityBackfill = false;
      for (final b in cfg.story) {
        final w = b.when;
        if (StoryTrigger.city.contains(w.type) && w.stage < s.stage + 1) s.storySeen.add(b.id);
      }
    }
    if (s.storySeen.contains('intro')) {
      // A returning player never meets the later pages of the new-player intro.
      for (final b in cfg.story) {
        if (b.quietForReturning && _storyReached(b.when)) _storyQuiet.add(b.id);
      }
    }
    for (final a in cfg.achievements) {
      if (_achValue(a) >= a.target) _achNotified.add(a.id);
    }
    _evalStory();
  }

  // ---- story ---------------------------------------------------------------------

  /// Number of beats in the story (the chronicle shows `chronicle.length` of them).
  int get storyTotal => cfg.story.length;

  /// Beats the player has read, in story order.
  List<StoryBeat> get chronicle => [
        for (final b in cfg.story)
          if (s.storySeen.contains(b.id)) b,
      ];

  /// The first beat (in story order) that was triggered and is not read yet, or null.
  StoryBeat? nextStory() {
    for (final b in cfg.story) {
      if (_storyTriggered.contains(b.id) && !s.storySeen.contains(b.id)) return b;
    }
    return null;
  }

  /// The player read (or skipped) beat [id]: it never triggers again and joins the chronicle.
  /// Unknown ids are ignored. The UI should persist the game afterwards.
  void markStorySeen(String id) {
    if (!cfg.story.any((b) => b.id == id)) return;
    if (s.storySeen.add(id)) notifyListeners();
  }

  /// Triggers every beat whose condition holds now (normally done by the actions themselves).
  void evaluateStory() => _evalStory();

  /// True when the condition of [w] is met by the state, for the current stage or any earlier one.
  bool _storyReached(StoryWhen w) {
    final cur = s.stage + 1;
    bool lane(bool Function(int level) test) => w.lane >= 0 && w.lane < s.levels.length && test(s.levels[w.lane]);
    final c = s.city;
    bool city(bool now) => cur > w.stage || (cur == w.stage && now);
    return switch (w.type) {
      StoryTrigger.firstLaunch => true,
      StoryTrigger.stageStart => cur >= w.stage,
      StoryTrigger.built => cur > w.stage || (cur == w.stage && lane((l) => l > 0)),
      StoryTrigger.level => cur > w.stage || (cur == w.stage && lane((l) => l >= w.level)),
      StoryTrigger.questsClaimed => cur > w.stage || (cur == w.stage && s.questsClaimed >= w.count),
      StoryTrigger.stageReady => cur > w.stage || (cur == w.stage && (s.stageReady || s.gameCompleted)),
      StoryTrigger.gameComplete => s.gameCompleted,
      StoryTrigger.firstVip => s.life.vipServed >= 1,
      StoryTrigger.firstGold => s.life.goldCollected >= 1,
      StoryTrigger.firstAutomation => s.life.autoCollected >= 1 && (s.stage > 0 || s.playSeconds >= w.afterPlay),
      StoryTrigger.combo => s.life.bestCombo >= w.count,
      StoryTrigger.lifetimeCollected => s.life.collected >= w.count,
      StoryTrigger.problemFirst => city(w.key.isEmpty ? c.spawnedKinds.isNotEmpty : c.spawnedKinds.contains(w.key)),
      StoryTrigger.housesBuilt => city(c.houseLevels >= w.count),
      StoryTrigger.populationReached => city(c.maxPop >= w.count),
      StoryTrigger.cityStars => city(c.maxStars >= w.count),
      StoryTrigger.buildingDone => city((w.key.isEmpty ? c.standing : c.countOf(w.key)) >= math.max(1, w.count)),
      StoryTrigger.districtBought => city(w.key.isEmpty ? c.districts.length - 1 >= math.max(1, w.count) : c.owns(w.key)),
      StoryTrigger.satisfactionReached => city(c.maxSat >= w.count),
      _ => false,
    };
  }

  /// A beat triggers only while its condition holds; stage beats only during their own stage
  /// (so a later stage's beat can never fire early, and a stage left behind never replays).
  bool _storyLive(StoryWhen w) => _storyReached(w) && (!w.isStageBound || w.stage == s.stage + 1);

  void _evalStory() {
    if (_storyOpen.isEmpty) return;
    final fired = <StoryBeat>[];
    _storyOpen.removeWhere((b) {
      if (s.storySeen.contains(b.id) || _storyQuiet.contains(b.id)) return true;
      if (!_storyLive(b.when)) return false;
      fired.add(b);
      return true;
    });
    if (fired.isEmpty) return;
    for (final b in fired) {
      _storyTriggered.add(b.id);
    }
    for (final b in fired) {
      _emit(StoryTriggered(b.id));
    }
    _mark();
  }

  // ---- achievements ---------------------------------------------------------------

  int _achValue(AchievementDef a) => switch (a.stat) {
        'collected' => s.life.collected,
        'vipServed' => s.life.vipServed,
        'goldCollected' => s.life.goldCollected,
        'upgrades' => s.life.upgrades,
        'bestCombo' => s.life.bestCombo,
        'stagesCompleted' => s.life.stagesCompleted,
        'buildingsBuilt' => s.life.buildingsBuilt,
        'daysPlayed' => s.life.daysPlayed,
        'housesBuilt' => s.life.housesBuilt,
        'problemsSolved' => s.life.problemsSolved,
        'maxPopulation' => s.life.maxPopulation,
        'maxStars' => s.life.maxStars,
        'cityBuilt' => s.life.cityBuilt,
        'districtsBought' => s.life.districtsBought,
        'maxSatisfaction' => s.life.maxSatisfaction,
        'adCoins' => s.life.adCoins,
        _ => 0,
      };

  /// Coins a claim of [a] pays: the fixed rewardCoins, but never more than rewardMinutes of the income the city has
  /// right now (a trophy of a late stage claimed in stage 1 must not buy the whole stage); without rewardCoins it is
  /// rewardMinutes of income.
  double _achReward(AchievementDef a) {
    final byIncome = math.max(cfg.questMinReward, eco.nominalRate(s) * 60 * a.rewardMinutes);
    return a.rewardCoins > 0 ? math.min(a.rewardCoins, byIncome) : byIncome;
  }

  AchievementView _achView(AchievementDef a) {
    final v = _achValue(a);
    return AchievementView(
      id: a.id,
      nameKey: a.nameKey,
      descKey: a.descKey,
      icon: a.icon,
      progress: math.min(v, a.target),
      target: a.target,
      done: v >= a.target,
      claimed: s.claimedAchievements.contains(a.id),
      reward: _achReward(a),
      rewardGems: a.rewardGems,
      tier: a.tier,
    );
  }

  /// Every achievement in file order, with progress, state and the reward a claim would pay now.
  List<AchievementView> get achievements => [for (final a in cfg.achievements) _achView(a)];

  /// Achievements that are done and not claimed yet (the badge number on the trophy button).
  int get achievementsClaimable {
    var n = 0;
    for (final a in cfg.achievements) {
      if (_achValue(a) >= a.target && !s.claimedAchievements.contains(a.id)) n++;
    }
    return n;
  }

  /// Claims the reward of a finished achievement (once). Returns the coins paid, 0 if [id] is unknown,
  /// not done or already claimed. The coins count as earned.
  double claimAchievement(String id) {
    sinceLastTap = 0;
    final i = cfg.achievements.indexWhere((a) => a.id == id);
    if (i < 0) return 0;
    final a = cfg.achievements[i];
    if (s.claimedAchievements.contains(id) || _achValue(a) < a.target) return 0;
    final reward = _achReward(a);
    _addCoins(reward);
    if (a.rewardGems > 0) {
      addGems(a.rewardGems);
    }
    s.claimedAchievements.add(id);
    notifyListeners();
    return reward;
  }

  void _checkAchievements() {
    var any = false;
    for (final a in cfg.achievements) {
      if (_achNotified.contains(a.id) || _achValue(a) < a.target) continue;
      _achNotified.add(a.id);
      _emit(AchievementReady(a.id));
      any = true;
    }
    if (any) _mark();
  }

  @override
  void dispose() {
    _events.close();
    super.dispose();
  }
}

/// What the crews see of the city.
class _EngineCrewView implements CrewCityView {
  _EngineCrewView(this.e);
  final GameEngine e;

  @override
  int get parcelCount => e.s.city.parcels.length;

  @override
  bool isBuilt(int parcel) => parcel >= 0 && parcel < parcelCount && e.s.city.parcels[parcel].level > 0;

  @override
  String? typeOf(int parcel) => parcel >= 0 && parcel < parcelCount ? e.s.city.parcels[parcel].type : null;

  @override
  List<int> neighborsOf(int parcel) {
    final g = e.cityCfg?.neighbors;
    return g == null || parcel < 0 || parcel >= g.length ? const [] : g[parcel];
  }

  @override
  int levelSum(String type) {
    var n = 0;
    for (final p in e.s.city.parcels) {
      if (p.type == type && p.level > 0) n += p.level;
    }
    return n;
  }

  @override
  int firstParcelOf(String type) {
    for (var i = 0; i < parcelCount; i++) {
      final p = e.s.city.parcels[i];
      if (p.type == type && p.level > 0) return i;
    }
    return -1;
  }
}
