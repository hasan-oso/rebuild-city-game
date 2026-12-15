import 'dart:math' as math;

import '../ads/ad_service.dart' show AdMoment, AdService;
import 'city.dart';
import 'crews.dart';
import 'events.dart';
import 'ledger.dart';

/// The 4 phases of a disaster state machine, plus resolved.
enum DisasterPhase {
  warning,
  preparation,
  impact,
  recovery,
  resolved,
}

/// Damage level of a damaged parcel/building.
enum DisasterDamage {
  none,
  light,
  heavy,
}

extension DisasterDamageExt on DisasterDamage {
  /// light = -50% efficiency, heavy = -100% efficiency, none = 0.
  double get efficiencyPenalty => switch (this) {
        DisasterDamage.none => 0.0,
        DisasterDamage.light => 0.5,
        DisasterDamage.heavy => 1.0,
      };

  /// Efficiency factor of building/parcel capacity: 1 - penalty.
  double get efficiencyFactor => switch (this) {
        DisasterDamage.none => 1.0,
        DisasterDamage.light => 0.5,
        DisasterDamage.heavy => 0.0,
      };
}

abstract final class DisasterType {
  // Three stage climactic disasters
  static const String flood = 'flood'; // Stage 1: Flood / Heavy Rain
  static const String storm = 'storm'; // Stage 2: Storm & Blackout
  static const String fire = 'fire'; // Stage 3: Fire

  // Rare small incidents
  static const String minorLeak = 'minorLeak';
  static const String smallFire = 'smallFire';
  static const String shortBlackout = 'shortBlackout';

  static const List<String> climactic = [flood, storm, fire];
  static const List<String> incidents = [minorLeak, smallFire, shortBlackout];

  static bool isClimactic(String type) => climactic.contains(type);
}

/// Tracks damage and recovery on an individual parcel.
class ParcelDamage {
  ParcelDamage({
    required this.parcelIndex,
    required this.damage,
    this.repairCost = 0.0,
    this.buildingType = '',
    this.buildingLevel = 1,
    this.isHouse = false,
    this.residentsDisplaced = 0,
    this.autoRecoveryTimer = 0.0,
  });

  final int parcelIndex;
  DisasterDamage damage;
  double repairCost;
  final String buildingType;
  final int buildingLevel;
  final bool isHouse;
  int residentsDisplaced;
  double autoRecoveryTimer;

  bool get isRepaired => damage == DisasterDamage.none;

  void repair() {
    damage = DisasterDamage.none;
    repairCost = 0.0;
    residentsDisplaced = 0;
  }

  /// Reduces damage and costs by [fraction] (e.g. 0.30 for emergency help ad).
  void reduceDamage(double fraction) {
    repairCost = math.max(0.0, repairCost * (1.0 - fraction));
    residentsDisplaced = math.max(0, (residentsDisplaced * (1.0 - fraction)).round());
    if (fraction >= 1.0) {
      damage = DisasterDamage.none;
    } else if (damage == DisasterDamage.heavy && fraction >= 0.3) {
      damage = DisasterDamage.light;
    }
  }
}

/// One planned hit of a played finale: it becomes an incident in its wave; handled = no damage, expired = this damage.
class FinaleThreat {
  FinaleThreat({
    required this.parcel,
    required this.damage,
    required this.cost,
    required this.displaced,
    required this.isHouse,
    required this.buildingType,
    required this.buildingLevel,
    required this.wave,
    required this.incidentKind,
  });
  final int parcel;
  final DisasterDamage damage;
  final double cost;
  final int displaced;
  final bool isHouse;
  final String buildingType;
  final int buildingLevel;
  final int wave;
  final String incidentKind;
  bool resolved = false;
  bool saved = false;
}

/// Active disaster progressing through 4 phases: warning -> preparation -> impact -> recovery.
class ActiveDisaster {
  ActiveDisaster({
    required this.type,
    required this.isClimactic,
    this.warningDuration = 10.0,
    this.prepDuration = 15.0,
    this.impactDuration = 8.0,
    this.isTutorial = false,
  })  : phase = DisasterPhase.warning,
        phaseTime = 0.0;

  final String type;
  final bool isClimactic;
  final double warningDuration;
  final double prepDuration;
  final double impactDuration;
  final bool isTutorial;

  DisasterPhase phase;
  double phaseTime;

  /// Player prepared via shelters/prep actions; prep cuts impact damage by 50%.
  bool isPrepared = false;
  bool emergencyHelpClaimed = false;

  /// Extra preparation picks of this finale (the rewarded retry bonus of a replay).
  int extraPicks = 0;

  final Map<int, ParcelDamage> damages = {};

  // ---- played finale (REWORK_PLAN 3.3) -------------------------------------------------
  /// True for a climactic disaster that runs as waves with crews.
  bool played = false;
  final List<FinaleThreat> threats = [];
  int wave = -1;
  int saved = 0;

  /// Chosen preparation options (`barrier | generator | crew | shelter`) and the parcel of a targeted one.
  final Map<String, int?> picks = {};
  bool ready = false;
  bool sheltered = false;

  /// Parcels whose threats are turned away (generator) or softened (barrier).
  final Set<int> deflected = {};
  final Set<int> softened = {};
  int stars = 0;
  int totalThreats = 0;

  /// A replay of a finale that was already played (pays only an improvement, keeps the best damage).
  bool replay = false;

  int totalDisplacedResidents = 0;
  double satisfactionPenalty = 0.0;
  double totalDamageScore = 0.0;

  bool get isResolved =>
      phase == DisasterPhase.resolved ||
      (phase == DisasterPhase.recovery && (damages.isEmpty || damages.values.every((d) => d.isRepaired)));

  double get currentPhaseDuration => switch (phase) {
        DisasterPhase.warning => warningDuration,
        DisasterPhase.preparation => prepDuration,
        DisasterPhase.impact => impactDuration,
        DisasterPhase.recovery => double.infinity,
        DisasterPhase.resolved => 0.0,
      };

  double get phaseRemaining => math.max(0.0, currentPhaseDuration - phaseTime);
  double get totalRepairCost => damages.values.fold(0.0, (s, d) => s + d.repairCost);
  int get activeDamagedCount => damages.values.where((d) => !d.isRepaired).length;
}

/// Manages disaster state machine, scheduling, ads, damage and recovery.
class DisasterManager {
  DisasterManager({
    math.Random? rng,
    this.ads,
    this.meta,
    this.ledger,
  }) : rng = rng ?? math.Random();

  final math.Random rng;
  AdService? ads;
  /// Permanent bonuses by effect key (the engine's `metaEffect`: council, later landmarks and the charter).
  double Function(String key)? meta;
  EconomyLedger? ledger;

  /// Crews and the play config (null = the old, banner-only disasters).
  CrewSystem? crews;
  PlayConfig? play;
  CrewCityView Function()? view;

  /// The engine pays the finale reward and stores the stars through these.
  void Function(double coins)? payCoins;
  void Function(int stage, int stars)? onStars;

  /// Best stars so far of a stage (a replay pays only the improvement) and the end-of-finale hook (the engine saves it).
  int Function(int stage)? bestStars;
  void Function()? onResolved;
  int stageIndex = 0;

  /// Extra picks the next replay starts with (set by the rewarded retry bonus, used once).
  int pendingExtraPicks = 0;

  /// Nominal income per minute at the last tick (the reward is paid in minutes of it).
  double lastPerMinute = 0;

  ActiveDisaster? active;
  bool get hasActiveDisaster => active != null && !active!.isResolved;

  double stagePlayTime = 0.0;
  bool firstDisasterTriggered = false;
  bool stageClimacticResolved = false;
  double incidentCooldown = 600.0; // 10 min cooldown between rare incidents
  double climacticTriggerSeconds = 900.0;
  double climacticRepairMinutes = 2.5;
  int stage1Claimed = 0;

  int disastersSurvived = 0;
  double lastDisasterDamage = 0.0;

  void resetForStage(int stage) {
    stagePlayTime = 0.0;
    firstDisasterTriggered = false;
    stageClimacticResolved = false;
    incidentCooldown = 600.0;
    active = null;
    crews?.clear();
  }

  ParcelDamage? damageOf(int parcelIndex) {
    if (!hasActiveDisaster) return null;
    return active!.damages[parcelIndex];
  }

  /// Share of the damage the permanent bonuses (council `disaster_damage_reduction_pct`) take away, clamped to 60 %.
  /// Charter `stormy_season`: disaster damage and the satisfaction penalty grow by `disaster_severity_pct`.
  double get severityMult => math.max(0.1, 1 + (meta?.call('disaster_severity_pct') ?? 0.0) / 100);

  double totalCompositeReduction() => math.min(0.60, (meta?.call('disaster_damage_reduction_pct') ?? 0.0) / 100);

  /// Triggers the mandatory climactic disaster for [stage].
  bool triggerClimacticDisaster({required int stage, required void Function(GameEvent) emit}) {
    if (firstDisasterTriggered || hasActiveDisaster) return false;
    firstDisasterTriggered = true;
    final type = stage == 0 ? DisasterType.flood : (stage == 1 ? DisasterType.storm : DisasterType.fire);
    return startFinale(type, stage: stage, emit: emit);
  }

  /// Starts the finale of [stage]: the played one (waves with crews) when the config has `play`, else the old timed one.
  bool startFinale(String type, {required int stage, required void Function(GameEvent) emit}) {
    final f = play?.finale;
    final ok = startDisaster(
      type,
      isClimactic: true,
      isTutorial: stage == 0,
      warningDuration: f?.warningSeconds ?? 180.0,
      prepDuration: f?.prepSeconds ?? 20.0,
      impactDuration: f == null ? 10.0 : f.waves * f.waveSeconds,
      emit: emit,
    );
    if (ok && f != null && crews != null) {
      active!.played = true;
      active!.replay = stageClimacticResolved;
      if (active!.replay) active!.extraPicks = pendingExtraPicks;
      pendingExtraPicks = 0;
      stageIndex = stage;
    }
    return ok;
  }

  /// Starts a disaster. At most 1 active disaster at any time.
  bool startDisaster(
    String type, {
    bool isClimactic = false,
    bool isTutorial = false,
    double? warningDuration,
    double prepDuration = 15.0,
    double impactDuration = 8.0,
    required void Function(GameEvent) emit,
  }) {
    if (hasActiveDisaster) return false;
    final baseWarning = warningDuration ?? (isClimactic ? 180.0 : 10.0);
    // charter `short_warning`: warning_sec_pct shortens the base warning
    final effectiveWarning = math.max(0.0, baseWarning * (1 + (meta?.call('warning_sec_pct') ?? 0.0) / 100) + (meta?.call('warning_extra_sec') ?? 0.0));
    final d = ActiveDisaster(
      type: type,
      isClimactic: isClimactic,
      warningDuration: effectiveWarning,
      prepDuration: prepDuration,
      impactDuration: impactDuration,
      isTutorial: isTutorial,
    );
    active = d;
    if (isClimactic) firstDisasterTriggered = true;
    ads?.setDisasterActive(true);
    ledger?.logDisasterWarning(type, stagePlayTime);
    emit(DisasterWarningStarted(type, effectiveWarning));
    emit(DisasterPhaseChanged(type, DisasterPhase.warning));
    return true;
  }

  /// Player preparation action during warning or preparation phase.
  /// Prep cuts impact damage by 50%.
  bool prepare() {
    if (!hasActiveDisaster) return false;
    if (active!.phase != DisasterPhase.preparation && active!.phase != DisasterPhase.warning) return false;
    active!.isPrepared = true;
    return true;
  }

  /// Preparation options of the played finale: [option] is one of [FinaleCfg.options]; `barrier` and `generator` need a
  /// built [parcel]. At most `picks` options; picking one again takes it back (null = it was not picked, false = refused).
  bool choosePrep(String option, {int? parcel}) {
    final d = active;
    final f = play?.finale;
    if (d == null || !d.played || f == null) return false;
    if (d.phase != DisasterPhase.warning && d.phase != DisasterPhase.preparation) return false;
    if (!f.options.contains(option)) return false;
    if (d.picks.containsKey(option)) {
      d.picks.remove(option);
      return true;
    }
    if (d.picks.length >= f.picks + d.extraPicks) return false;
    final targeted = option == 'barrier' || option == 'generator';
    if (targeted) {
      final v = view?.call();
      if (parcel == null || v == null || !v.isBuilt(parcel)) return false;
    }
    d.picks[option] = targeted ? parcel : null;
    return true;
  }

  /// The player is done preparing: the impact starts at once.
  void setReady() {
    final d = active;
    if (d == null || !d.played) return;
    if (d.phase == DisasterPhase.preparation || d.phase == DisasterPhase.warning) d.ready = true;
  }

  /// A crew finished a finale incident: the threat is saved.
  void finaleHandled(Incident inc) {
    final d = active;
    if (d == null || !d.played) return;
    final t = inc.payload;
    if (t is FinaleThreat && !t.resolved) {
      t.resolved = true;
      t.saved = true;
      d.saved++;
    }
  }

  /// A finale incident ran out of time: its damage lands.
  void finaleExpired(Incident inc, void Function(GameEvent) emit) {
    final d = active;
    if (d == null || !d.played) return;
    final t = inc.payload;
    if (t is FinaleThreat && !t.resolved) {
      t.resolved = true;
      _commit(d, t, emit);
    }
  }

  /// Applies emergency help ad reward: reduces damage/cost and recovery time by 30%.
  void applyEmergencyHelp({required void Function(GameEvent) emit}) {
    if (!hasActiveDisaster) return;
    final d = active!;
    d.emergencyHelpClaimed = true;
    for (final p in d.damages.values) {
      if (!p.isRepaired) {
        p.reduceDamage(0.3);
      }
    }
    d.satisfactionPenalty = math.max(0.0, d.satisfactionPenalty * 0.7);
    if (d.damages.isNotEmpty && d.damages.values.every((p) => p.isRepaired)) {
      endDisaster(emit);
    }
  }

  /// Immediate coin repair of [parcelIndex].
  bool repairParcel(
    int parcelIndex,
    double availableCoins, {
    required void Function(double paid) onPaid,
    required void Function(GameEvent) emit,
  }) {
    if (!hasActiveDisaster || active!.phase != DisasterPhase.recovery) return false;
    final d = active!;
    final p = d.damages[parcelIndex];
    if (p == null || p.isRepaired) return false;
    if (availableCoins < p.repairCost) return false;

    onPaid(p.repairCost);
    p.repair();
    emit(ParcelRepaired(parcelIndex));

    if (d.damages.isNotEmpty && d.damages.values.every((dmg) => dmg.isRepaired)) {
      endDisaster(emit);
    }
    return true;
  }

  /// Repairs all damaged parcels affordable with [availableCoins].
  int repairAll(
    double availableCoins, {
    required void Function(double paid) onPaid,
    required void Function(GameEvent) emit,
  }) {
    if (!hasActiveDisaster || active!.phase != DisasterPhase.recovery) return 0;
    var count = 0;
    var coinsLeft = availableCoins;
    for (final p in active!.damages.values.toList()) {
      if (p.isRepaired) continue;
      if (coinsLeft >= p.repairCost) {
        final cost = p.repairCost;
        coinsLeft -= cost;
        onPaid(cost);
        p.repair();
        emit(ParcelRepaired(p.parcelIndex));
        count++;
      }
    }
    if (active!.damages.isNotEmpty && active!.damages.values.every((dmg) => dmg.isRepaired)) {
      endDisaster(emit);
    }
    return count;
  }

  /// Ticks disaster state machine and scheduling.
  void tick(
    double dt, {
    required CityEngine city,
    required double perMinute,
    required void Function(GameEvent) emit,
  }) {
    if (dt <= 0) return;
    stagePlayTime += dt;
    lastPerMinute = perMinute;

    if (hasActiveDisaster) {
      final d = active!;
      d.phaseTime += dt;

      switch (d.phase) {
        case DisasterPhase.warning:
          if (d.phaseTime >= d.warningDuration || (d.played && d.ready)) {
            d.phase = DisasterPhase.preparation;
            d.phaseTime = 0.0;
            // A standing shelter automatically prepares the city
            if (city.s.countOf('shelter') > 0) {
              d.isPrepared = true;
            }
            emit(DisasterPhaseChanged(d.type, DisasterPhase.preparation));
          }

        case DisasterPhase.preparation:
          if (city.s.countOf('shelter') > 0) {
            d.isPrepared = true;
          }
          if (d.phaseTime >= d.prepDuration || d.ready) {
            d.phase = DisasterPhase.impact;
            d.phaseTime = 0.0;
            if (d.played) {
              _beginWaves(d, city, perMinute, emit);
            } else {
              _applyImpact(d, city, perMinute, emit);
            }
            emit(DisasterPhaseChanged(d.type, DisasterPhase.impact));
          }

        case DisasterPhase.impact:
          if (d.played) _tickWaves(d, emit);
          if (d.phaseTime >= d.impactDuration) {
            if (d.played) _endWaves(d, city, emit);
            d.phase = DisasterPhase.recovery;
            d.phaseTime = 0.0;
            emit(DisasterPhaseChanged(d.type, DisasterPhase.recovery));
            if (d.damages.isEmpty || d.damages.values.every((p) => p.isRepaired)) {
              endDisaster(emit);
            }
          }

        case DisasterPhase.recovery:
          _tickAutoRecovery(dt, d, city, emit);

        case DisasterPhase.resolved:
          break;
      }
    } else {
      // Progress-based or time-based climactic disaster scheduling
      final shelterUnlocked = city.typeUnlocked('shelter', city.claimed) || city.s.countOf('shelter') > 0;
      final quests = city.claimed;
      final progressTrigger = switch (city.stage) {
        0 => stage1Claimed > 0 ? quests >= stage1Claimed : (shelterUnlocked || quests >= 12),
        1 => shelterUnlocked || quests >= 16,
        2 => shelterUnlocked || quests >= 14,
        _ => false,
      };
      final timeTrigger = !(city.stage == 0 && stage1Claimed > 0) && stagePlayTime >= climacticTriggerSeconds;

      if (!firstDisasterTriggered && (progressTrigger || timeTrigger)) {
        triggerClimacticDisaster(stage: city.stage, emit: emit);
        return;
      }

      // Rare small incidents with long cooldown (e.g. 600s); with the play config the crews system owns them
      incidentCooldown -= dt;
      if (incidentCooldown <= 0 && play == null) {
        incidentCooldown = 600.0;
        if (rng.nextDouble() < 0.35 && city.s.parcels.any((p) => p.level > 0)) {
          final incidents = [DisasterType.minorLeak, DisasterType.smallFire, DisasterType.shortBlackout];
          final type = incidents[rng.nextInt(incidents.length)];
          startDisaster(type, isClimactic: false, emit: emit);
        }
      }
    }
  }

  /// The old, instant impact (a disaster without crews): every hit lands at once.
  void _applyImpact(
    ActiveDisaster d,
    CityEngine city,
    double perMinute,
    void Function(GameEvent) emit,
  ) {
    final plan = _plan(d, city, perMinute, soft: const {});
    if (plan.isEmpty) return;
    for (final t in plan) {
      _commit(d, t, emit);
    }
    _finishImpact(d, city);
  }

  /// Which hits the disaster makes (a share of the built parcels, fewer when prepared) with their damage and price.
  /// The random calls are the same as in the old instant impact, so an unplayed finale costs what it always cost.
  List<FinaleThreat> _plan(ActiveDisaster d, CityEngine city, double perMinute, {required Set<int> soft}) {
    final c = city.cfg;
    if (c == null) return const [];

    final built = <int>[];
    for (var i = 0; i < city.s.parcels.length; i++) {
      if (city.s.parcels[i].level > 0) built.add(i);
    }
    if (built.isEmpty) return const [];

    // Severity scales with city size (count of built parcels)
    int count;
    if (d.isClimactic) {
      count = math.max(1, (built.length * 0.45).round());
    } else {
      count = 1;
    }

    // Preparation cuts impact damage by 50%
    if (d.isPrepared) {
      count = math.max(1, (count * 0.5).round());
    }

    // Type-specific parcel filtering and selection
    final candidates = List<int>.from(built);
    if (d.type == DisasterType.flood) {
      // Low parcels flooded: prefer housing / lower indices
      candidates.sort((a, b) {
        final pa = city.s.parcels[a];
        final pb = city.s.parcels[b];
        final aHouse = c.type(pa.type ?? '')?.isHouse ?? false;
        final bHouse = c.type(pb.type ?? '')?.isHouse ?? false;
        if (aHouse != bHouse) return aHouse ? -1 : 1;
        return a.compareTo(b);
      });
    } else if (d.type == DisasterType.storm || d.type == DisasterType.shortBlackout) {
      // Power grid failure / storm: prefer power / utility parcels
      candidates.sort((a, b) {
        final pa = city.s.parcels[a];
        final pb = city.s.parcels[b];
        final aPower = pa.type == 'power';
        final bPower = pb.type == 'power';
        if (aPower != bPower) return aPower ? -1 : 1;
        return a.compareTo(b);
      });
    } else if (d.type == DisasterType.fire || d.type == DisasterType.smallFire) {
      candidates.shuffle(rng);
    } else {
      candidates.shuffle(rng);
    }

    final selected = candidates.take(count).toList();
    final compRed = totalCompositeReduction();
    final out = <FinaleThreat>[];

    for (final pIdx in selected) {
      final slot = city.s.parcels[pIdx];
      final bType = slot.type ?? '';
      final t = c.type(bType);
      final isHouse = t?.isHouse ?? false;

      // Damage: light = -50% eff, heavy = -100% eff
      final roll = rng.nextDouble();
      final isHeavy = (d.isPrepared ? (roll < 0.25) : (roll < 0.65)) && !soft.contains(pIdx);

      final lc = t?.at(slot.level);
      final minCostBaseline = lc != null ? math.max(20.0, lc.minCost * 0.25) : 30.0;
      final nominalScaledCost = perMinute > 0 ? perMinute * (d.isClimactic ? climacticRepairMinutes : 0.8) : minCostBaseline;
      final baseCost = math.max(minCostBaseline, nominalScaledCost);
      var cost = isHeavy ? baseCost : baseCost * 0.75;

      if (compRed > 0) {
        cost *= (1.0 - math.min(0.70, compRed));
      }
      cost *= severityMult;

      int displaced = 0;
      if (isHouse && lc != null) {
        displaced = (lc.capacity * (isHeavy ? 1.0 : 0.5)).round();
      }
      out.add(FinaleThreat(
        parcel: pIdx,
        damage: isHeavy ? DisasterDamage.heavy : DisasterDamage.light,
        cost: cost,
        displaced: displaced,
        isHouse: isHouse,
        buildingType: bType,
        buildingLevel: slot.level,
        wave: 0,
        incidentKind: _incidentKindFor(d.type, bType, isHouse),
      ));
    }
    return out;
  }

  String _incidentKindFor(String disaster, String buildingType, bool isHouse) {
    if (disaster == DisasterType.fire || disaster == DisasterType.smallFire) return 'fire';
    if (isHouse) return 'sickness';
    if (disaster == DisasterType.storm || disaster == DisasterType.shortBlackout) return 'blackout';
    return 'leak';
  }

  /// A hit lands: the parcel is damaged and its price is on the recovery list.
  void _commit(ActiveDisaster d, FinaleThreat t, void Function(GameEvent) emit) {
    var displaced = t.displaced;
    if (d.sheltered) displaced = 0;
    d.totalDisplacedResidents += displaced;
    d.totalDamageScore += t.damage == DisasterDamage.heavy ? 2.0 : 1.0;
    d.damages[t.parcel] = ParcelDamage(
      parcelIndex: t.parcel,
      damage: t.damage,
      repairCost: t.cost,
      buildingType: t.buildingType,
      buildingLevel: t.buildingLevel,
      isHouse: t.isHouse,
      residentsDisplaced: displaced,
    );
    emit(ParcelDamaged(t.parcel, t.damage));
  }

  /// Penalties and ledger line once every hit of the disaster has landed (or been turned away).
  void _finishImpact(ActiveDisaster d, CityEngine city) {
    d.satisfactionPenalty = d.damages.isEmpty ? 0.0 : (d.damages.length * 4.0).clamp(8.0, 25.0);
    if (d.isPrepared) {
      d.satisfactionPenalty *= 0.5;
    }
    if (d.sheltered) d.satisfactionPenalty *= 0.5;
    final compRed = totalCompositeReduction();
    final penaltyRed = math.min(0.60, compRed * 0.7);
    if (penaltyRed > 0) {
      d.satisfactionPenalty *= (1.0 - penaltyRed);
      d.totalDamageScore *= (1.0 - penaltyRed);
    }
    d.satisfactionPenalty *= severityMult;
    ledger?.logDisasterImpact(d.type, stagePlayTime, d.totalRepairCost, d.isPrepared || city.s.countOf('shelter') > 0);
  }

  // ---- the played finale: waves of incidents -------------------------------------------

  void _beginWaves(ActiveDisaster d, CityEngine city, double perMinute, void Function(GameEvent) emit) {
    final f = play!.finale;
    final cs = crews!;
    final v = view!();
    // what the preparation protects
    for (final e in d.picks.entries) {
      final at = e.value;
      switch (e.key) {
        case 'barrier':
          if (at != null) {
            d.softened
              ..add(at)
              ..addAll(v.neighborsOf(at));
          }
        case 'generator':
          if (at != null) d.deflected.add(at);
        case 'crew':
          cs.addTemporary(f.extraCrewKind);
        case 'shelter':
          d.sheltered = true;
      }
    }
    if (city.s.countOf('shelter') > 0) d.isPrepared = true;
    final plan = _plan(d, city, perMinute, soft: d.softened);
    d.totalThreats = plan.length;
    // turned away by a generator: saved before it starts
    final live = <FinaleThreat>[];
    for (final t in plan) {
      if (d.deflected.contains(t.parcel)) {
        t.resolved = true;
        t.saved = true;
        d.saved++;
      } else {
        live.add(t);
      }
    }
    // spread the rest over the waves by waveShare (the hardest hits last)
    var at = 0;
    for (var w = 0; w < f.waves; w++) {
      final share = w < f.waveShare.length ? f.waveShare[w] : 1.0 / f.waves;
      final n = w == f.waves - 1 ? live.length - at : math.min(live.length - at, (live.length * share).round());
      for (var k = 0; k < n; k++) {
        final t = live[at + k];
        d.threats.add(FinaleThreat(
          parcel: t.parcel,
          damage: t.damage,
          cost: t.cost,
          displaced: t.displaced,
          isHouse: t.isHouse,
          buildingType: t.buildingType,
          buildingLevel: t.buildingLevel,
          wave: w,
          incidentKind: t.incidentKind,
        ));
      }
      at += n;
    }
    cs.finaleActive = true;
    d.wave = -1;
  }

  void _tickWaves(ActiveDisaster d, void Function(GameEvent) emit) {
    final f = play!.finale;
    final w = math.min(f.waves - 1, (d.phaseTime / f.waveSeconds).floor());
    while (d.wave < w) {
      d.wave++;
      _startWave(d, d.wave);
    }
  }

  void _startWave(ActiveDisaster d, int w) {
    final f = play!.finale;
    final cs = crews!;
    final v = view!();
    for (final t in d.threats) {
      if (t.wave != w || t.resolved) continue;
      final inc = cs.spawn(t.incidentKind, t.parcel, v, finale: true, wave: w, payload: t, deadline: f.deadlineSeconds);
      // two hits on one parcel cannot both be open: the second lands at once
      if (inc == null) {
        t.resolved = true;
      }
    }
  }

  /// The last wave is over: whatever is still open lands, then the finale is rated.
  void _endWaves(ActiveDisaster d, CityEngine city, void Function(GameEvent) emit) {
    final cs = crews!;
    for (final inc in List<Incident>.of(cs.incidents)) {
      if (!inc.finale) continue;
      cs.incidents.remove(inc);
      inc.crew = null;
      finaleExpired(inc, emit);
    }
    for (final t in d.threats) {
      if (!t.resolved) {
        t.resolved = true;
        _commit(d, t, emit);
      }
    }
    final f = play!.finale;
    final total = d.totalThreats;
    final ratio = total == 0 ? 1.0 : d.saved / total;
    d.stars = ratio >= f.starsThree ? 3 : (ratio >= f.starsTwo ? 2 : 1);
    cs.finaleActive = false;
    cs.clear();
    _finishImpact(d, city);
  }

  void _tickAutoRecovery(
    double dt,
    ActiveDisaster d,
    CityEngine city,
    void Function(GameEvent) emit,
  ) {
    final hasShelter = city.s.countOf('shelter') > 0;
    final hasFirestation = city.s.countOf('firestation') > 0;
    final hasPower = city.s.countOf('power') > 0;

    for (final p in d.damages.values) {
      if (p.isRepaired) continue;

      double rate = dt;
      if (hasShelter && (d.type == DisasterType.flood || p.isHouse)) {
        rate += dt * 2.0; // Shelter recovers flood damage & displaced residents
      }
      if (hasFirestation && (d.type == DisasterType.fire || d.type == DisasterType.smallFire)) {
        rate += dt * 3.0; // Firestation auto-resolves fire
      }
      if (hasPower && (d.type == DisasterType.storm || d.type == DisasterType.shortBlackout)) {
        rate += dt * 2.0; // Power plant auto-recovers blackout
      }
      rate *= 1 + (meta?.call('recovery_speed_pct') ?? 0.0) / 100; // council: faster recovery

      if (d.sheltered) rate *= 2.0;
      p.autoRecoveryTimer += rate;
      if (p.autoRecoveryTimer >= 30.0) {
        p.repair();
        emit(ParcelRepaired(p.parcelIndex));
      }
    }

    if (d.damages.values.every((p) => p.isRepaired)) {
      endDisaster(emit);
    }
  }

  void endDisaster(void Function(GameEvent) emit) {
    if (active == null) return;
    final d = active!;
    d.phase = DisasterPhase.resolved;
    if (d.isClimactic) {
      stageClimacticResolved = true;
    }
    disastersSurvived++;
    lastDisasterDamage = d.replay && lastDisasterDamage > 0 ? math.min(lastDisasterDamage, d.totalDamageScore) : d.totalDamageScore;
    ledger?.logDisasterResolved(d.type, stagePlayTime);
    ads?.setDisasterActive(false);
    ads?.onNaturalMoment(AdMoment.disasterEnd);
    if (d.played && d.stars > 0) {
      final f = play!.finale;
      final paid = d.replay ? math.max(0, d.stars - (bestStars?.call(stageIndex) ?? 0)) : d.stars;
      if (paid > 0) payCoins?.call(paid * f.rewardMinutesPerStar * lastPerMinute);
      onStars?.call(stageIndex, d.stars);
    }
    onResolved?.call();
    emit(DisasterEnded(d.type,
        totalDamage: d.totalDamageScore,
        wasPrepared: d.isPrepared,
        stars: d.played ? d.stars : 0,
        saved: d.saved,
        threats: d.totalThreats,
        climactic: d.isClimactic));
    active = null;
  }
}
