// Crews and incidents (REWORK_PLAN 3.3). Pure logic: a small incident sits on a built parcel with a deadline, the
// player sends one of a limited number of crews, choosing which incident first is the costly decision. The finale of a
// city uses the same incidents in three waves (disaster.dart). Numbers: assets/config/economy.json `play`; texts: ARB.
import 'dart:math' as math;
import 'live.dart';

/// What the crew system needs to know about the city (the engine implements it over the city state).
abstract class CrewCityView {
  int get parcelCount;
  bool isBuilt(int parcel);
  String? typeOf(int parcel);

  /// Neighbour parcels (the `neighbors` graph; empty when the city has none).
  List<int> neighborsOf(int parcel);

  /// Sum of the levels of the finished buildings of [type].
  int levelSum(String type);

  /// First parcel with a finished building of [type], or -1.
  int firstParcelOf(String type);
}

class IncidentKindCfg {
  IncidentKindCfg(this.id, Map<String, dynamic> j)
      : crew = j['crew'] as String,
        handleSeconds = (j['handleSeconds'] as num).toDouble(),
        deadlineSeconds = (j['deadlineSeconds'] as num).toDouble(),
        spreadSeconds = (j['spreadSeconds'] as num).toDouble(),
        damageMinutes = (j['damageMinutes'] as num).toDouble(),
        rewardMinutes = (j['rewardMinutes'] as num).toDouble(),
        targets = [for (final t in (j['targets'] as List? ?? const [])) t as String];
  final String id;

  /// The crew kind that works at full speed (`fire | repair | medical`).
  final String crew;
  final double handleSeconds, deadlineSeconds, spreadSeconds;

  /// Minutes of the nominal income lost when it is not handled (times the weight of the building), and paid as thanks when it is.
  final double damageMinutes, rewardMinutes;

  /// Building types it may hit (empty = any).
  final List<String> targets;
}

class FinaleCfg {
  FinaleCfg(Map<String, dynamic> j)
      : warningSeconds = (j['warningSeconds'] as num).toDouble(),
        prepSeconds = (j['prepSeconds'] as num).toDouble(),
        waves = (j['waves'] as num).toInt(),
        waveSeconds = (j['waveSeconds'] as num).toDouble(),
        waveShare = [for (final x in j['waveShare'] as List) (x as num).toDouble()],
        deadlineSeconds = (j['deadlineSeconds'] as num).toDouble(),
        starsTwo = (j['starsTwo'] as num).toDouble(),
        starsThree = (j['starsThree'] as num).toDouble(),
        rewardMinutesPerStar = (j['rewardMinutesPerStar'] as num).toDouble(),
        picks = (j['picks'] as num).toInt(),
        retryBonusPicks = ((j['retryBonusPicks'] ?? 0) as num).toInt(),
        options = [for (final o in j['options'] as List) o as String],
        extraCrewKind = j['extraCrewKind'] as String;
  final double warningSeconds, prepSeconds, waveSeconds, deadlineSeconds, starsTwo, starsThree, rewardMinutesPerStar;
  final int waves, picks;

  /// Extra preparation picks of a replay when the player watched the optional rewarded ad for it.
  final int retryBonusPicks;
  final List<double> waveShare;

  /// The preparation options (`barrier | generator | crew | shelter`).
  final List<String> options;
  final String extraCrewKind;
}

class PlayConfig {
  PlayConfig(Map<String, dynamic> j)
      : freeCrews = (j['crews']['free'] as num).toInt(),
        levelsPerCrew = (j['crews']['levelsPerCrew'] as num).toInt(),
        maxCrews = (j['crews']['max'] as num).toInt(),
        crewSources = {for (final e in (j['crews']['sources'] as Map).entries) e.key as String: e.value as String},
        travelSecondsPerHop = (j['crews']['travelSecondsPerHop'] as num).toDouble(),
        minTravelSeconds = (j['crews']['minTravelSeconds'] as num).toDouble(),
        returnFactor = (j['crews']['returnFactor'] as num).toDouble(),
        rangeHops = (j['crews']['rangeHops'] as num).toInt(),
        rangeFactor = (j['crews']['rangeFactor'] as num).toDouble(),
        wrongKindFactor = (j['crews']['wrongKindFactor'] as num).toDouble(),
        firstAfterPlaySeconds = (j['incidents']['firstAfterPlaySeconds'] as num).toDouble(),
        gapMin = (j['incidents']['gapSeconds'][0] as num).toDouble(),
        gapMax = (j['incidents']['gapSeconds'][1] as num).toDouble(),
        maxActive = (j['incidents']['maxActive'] as num).toInt(),
        minBuilt = (j['incidents']['minBuilt'] as num).toInt(),
        kinds = {
          for (final e in (j['incidents']['kinds'] as Map).entries) e.key as String: IncidentKindCfg(e.key as String, e.value as Map<String, dynamic>),
        },
        weights = {for (final e in (j['incidents']['weights'] as Map).entries) e.key as String: (e.value as num).toDouble()},
        live = LiveCfg(j['live'] as Map<String, dynamic>),
        finale = FinaleCfg(j['finale'] as Map<String, dynamic>);
  final LiveCfg live;
  final int freeCrews, levelsPerCrew, maxCrews, rangeHops, maxActive, minBuilt;
  final Map<String, String> crewSources;
  final double travelSecondsPerHop, minTravelSeconds, returnFactor, rangeFactor, wrongKindFactor;
  final double firstAfterPlaySeconds, gapMin, gapMax;
  final Map<String, IncidentKindCfg> kinds;
  final Map<String, double> weights;
  final FinaleCfg finale;

  double weightOf(String? type) => weights[type ?? ''] ?? 1.0;
}

enum CrewPhase { idle, going, working, returning }

class Crew {
  Crew(this.id, this.kind, {this.temporary = false});
  final int id;

  /// `fire | repair | medical`, or `general` for the free crew (everything at the slow speed).
  final String kind;
  final bool temporary;
  CrewPhase phase = CrewPhase.idle;
  Incident? target;

  /// Seconds left in the current phase and its total (for the progress ring).
  double left = 0, total = 0;

  /// Parcel the crew drives from, and where it goes back to.
  int station = -1;

  /// Parcel of the last job (the truck is drawn driving back from it).
  int lastParcel = -1;

  bool get idle => phase == CrewPhase.idle;
}

class Incident {
  Incident(this.id, this.kind, this.parcel, this.deadline, {this.finale = false, this.wave = 0, this.payload, this.weight = 1.0});
  final int id;
  final String kind;
  final int parcel;
  final double deadline;
  final bool finale;
  final int wave;
  final double weight;

  /// What the finale attaches to a threat (the damage it will do when not handled).
  final Object? payload;
  double age = 0;
  bool spread = false;
  Crew? crew;

  double get left => math.max(0, deadline - age);
  bool get taken => crew != null;
}

/// The crews and the open incidents of the city.
class CrewSystem {
  CrewSystem(this.cfg, {math.Random? rng}) : rng = rng ?? math.Random(0xC8E3) {
    gapLeft = cfg.gapMin;
  }
  final PlayConfig cfg;
  final math.Random rng;

  final List<Crew> crews = [];
  final List<Incident> incidents = [];
  int _nextId = 1;
  int _nextCrew = 1;

  /// Seconds until the next random incident (counts down only while none is open and none is due).
  double gapLeft = 0;

  /// Set while a finale runs: temporary extra crews (the preparation `crew`) and no random incidents.
  bool finaleActive = false;

  /// Callbacks (the engine turns them into events and coins).
  void Function(Incident i)? onSpawned, onHandled, onExpired;
  void Function(Crew c, Incident i)? onDispatched;

  int get crewCapacity => cfg.maxCrews;

  /// Rebuilds the crew list from the buildings: one free crew plus one per level of a crew building (cap `max`); busy
  /// crews are kept, idle ones are added or dropped. Temporary crews stay.
  void sync(CrewCityView v) {
    final want = <String>[for (var i = 0; i < cfg.freeCrews; i++) 'general'];
    for (final e in cfg.crewSources.entries) {
      final n = v.levelSum(e.key) ~/ cfg.levelsPerCrew;
      for (var i = 0; i < n; i++) {
        want.add(e.value);
      }
    }
    if (want.length > cfg.maxCrews) want.removeRange(cfg.maxCrews, want.length);
    final perm = crews.where((c) => !c.temporary).toList();
    final next = <Crew>[];
    final pool = [...perm];
    for (final k in want) {
      final i = pool.indexWhere((c) => c.kind == k);
      if (i >= 0) {
        next.add(pool.removeAt(i));
      } else {
        next.add(Crew(_nextCrew++, k));
      }
    }
    // busy crews that no longer exist (a building was moved) finish their job first
    next.addAll(pool.where((c) => !c.idle));
    next.addAll(crews.where((c) => c.temporary));
    crews
      ..clear()
      ..addAll(next);
    for (final c in crews) {
      c.station = _stationOf(c, v);
    }
  }

  int _stationOf(Crew c, CrewCityView v) {
    if (c.kind != 'general') {
      for (final e in cfg.crewSources.entries) {
        if (e.value == c.kind) {
          final p = v.firstParcelOf(e.key);
          if (p >= 0) return p;
        }
      }
    }
    return hub(v);
  }

  /// The most connected built parcel (the general crew's depot).
  int hub(CrewCityView v) {
    var best = -1, bestN = -1;
    for (var i = 0; i < v.parcelCount; i++) {
      if (!v.isBuilt(i)) continue;
      final n = v.neighborsOf(i).length;
      if (n > bestN) {
        best = i;
        bestN = n;
      }
    }
    return best;
  }

  /// Adds a temporary crew of [kind] (the finale preparation); gone when [clearTemporary] runs.
  Crew addTemporary(String kind) {
    final c = Crew(_nextCrew++, kind, temporary: true);
    crews.add(c);
    return c;
  }

  void clearTemporary() {
    for (final c in crews.where((c) => c.temporary && c.target != null)) {
      c.target?.crew = null;
    }
    crews.removeWhere((c) => c.temporary);
  }

  List<Crew> get idleCrews => [for (final c in crews) if (c.idle) c];
  Incident? byId(int id) {
    for (final i in incidents) {
      if (i.id == id) return i;
    }
    return null;
  }

  Incident? atParcel(int parcel) {
    for (final i in incidents) {
      if (i.parcel == parcel) return i;
    }
    return null;
  }

  /// Hops between two parcels over the neighbour graph (large when unreachable or no graph).
  int hops(CrewCityView v, int a, int b) {
    if (a < 0 || b < 0) return 3;
    if (a == b) return 0;
    final seen = {a};
    var frontier = [a];
    for (var d = 1; d <= 8; d++) {
      final next = <int>[];
      for (final p in frontier) {
        for (final q in v.neighborsOf(p)) {
          if (seen.add(q)) {
            if (q == b) return d;
            next.add(q);
          }
        }
      }
      if (next.isEmpty) break;
      frontier = next;
    }
    return 6;
  }

  /// Seconds a crew would need: drive there plus the work (slower for a crew of another kind, faster inside the
  /// range of its station).
  ({double travel, double work}) estimate(Crew c, Incident inc, CrewCityView v) {
    final k = cfg.kinds[inc.kind]!;
    final h = hops(v, c.station, inc.parcel);
    final travel = math.max(cfg.minTravelSeconds, h * cfg.travelSecondsPerHop);
    var work = k.handleSeconds;
    if (c.kind != k.crew) work *= cfg.wrongKindFactor;
    if (h <= cfg.rangeHops && c.kind != 'general') work *= cfg.rangeFactor;
    return (travel: travel, work: work);
  }

  /// The idle crew that finishes [inc] soonest, or null.
  Crew? bestCrewFor(Incident inc, CrewCityView v) {
    Crew? best;
    var bestT = double.infinity;
    for (final c in crews) {
      if (!c.idle) continue;
      final e = estimate(c, inc, v);
      final t = e.travel + e.work;
      if (t < bestT) {
        best = c;
        bestT = t;
      }
    }
    return best;
  }

  /// Sends a crew (the given one, else the best idle one) to [incidentId]. False when it is gone, taken or no crew is free.
  bool dispatch(int incidentId, CrewCityView v, {int? crewId}) {
    final inc = byId(incidentId);
    if (inc == null || inc.taken) return false;
    Crew? c;
    if (crewId != null) {
      for (final x in crews) {
        if (x.id == crewId && x.idle) c = x;
      }
    } else {
      c = bestCrewFor(inc, v);
    }
    if (c == null) return false;
    final e = estimate(c, inc, v);
    c
      ..phase = CrewPhase.going
      ..target = inc
      ..left = e.travel
      ..total = e.travel;
    inc.crew = c;
    c.lastParcel = inc.parcel;
    onDispatched?.call(c, inc);
    return true;
  }

  /// Opens an incident of [kind] on [parcel] (null when that parcel already has one).
  Incident? spawn(String kind, int parcel, CrewCityView v,
      {bool finale = false, int wave = 0, Object? payload, double? deadline}) {
    final k = cfg.kinds[kind];
    if (k == null || atParcel(parcel) != null) return null;
    final inc = Incident(_nextId++, kind, parcel, deadline ?? k.deadlineSeconds,
        finale: finale, wave: wave, payload: payload, weight: cfg.weightOf(v.typeOf(parcel)));
    incidents.add(inc);
    onSpawned?.call(inc);
    return inc;
  }

  void clear() {
    incidents.clear();
    for (final c in crews) {
      c
        ..phase = CrewPhase.idle
        ..target = null;
    }
    clearTemporary();
  }

  /// Crew work and travel speed factor (council `crew_speed_pct`); deadlines still run in real time.
  double speedMult = 1.0;

  /// Charter `more_incidents`: the random incident clock runs this much faster (1 = normal).
  double rateMult = 1.0;

  /// Advances crews, deadlines and (when [allowRandom]) the random incident clock. [playSeconds] = active play so far.
  void tick(double dt, CrewCityView v, {required double playSeconds, required bool allowRandom, int stage = 0}) {
    if (dt <= 0) return;
    // crews
    for (final c in crews) {
      if (c.idle) continue;
      c.left -= dt * speedMult;
      if (c.left > 0) continue;
      switch (c.phase) {
        case CrewPhase.going:
          final inc = c.target;
          if (inc == null || !incidents.contains(inc)) {
            _sendHome(c, v);
          } else {
            final e = estimate(c, inc, v);
            c
              ..phase = CrewPhase.working
              ..left = e.work
              ..total = e.work;
          }
        case CrewPhase.working:
          final inc = c.target;
          if (inc != null && incidents.remove(inc)) {
            inc.crew = null;
            onHandled?.call(inc);
          }
          _sendHome(c, v);
        case CrewPhase.returning:
          c
            ..phase = CrewPhase.idle
            ..target = null
            ..left = 0;
        case CrewPhase.idle:
          break;
      }
    }
    // temporary crews are dropped once they are idle again and no finale runs
    if (!finaleActive) crews.removeWhere((c) => c.temporary && c.idle);
    // deadlines and spread
    for (final inc in List<Incident>.of(incidents)) {
      inc.age += dt;
      final k = cfg.kinds[inc.kind]!;
      if (!inc.finale && !inc.spread && inc.age >= k.spreadSeconds && !inc.taken) {
        inc.spread = true;
        _spreadFrom(inc, v);
      }
      if (inc.age >= inc.deadline) {
        incidents.remove(inc);
        final c = inc.crew;
        if (c != null) {
          inc.crew = null;
          _sendHome(c, v);
        }
        onExpired?.call(inc);
      }
    }
    // random incidents
    if (allowRandom && !finaleActive) {
      if (playSeconds >= cfg.firstAfterPlaySeconds && incidents.length < cfg.maxActive) {
        gapLeft -= dt * rateMult;
        if (gapLeft <= 0) {
          gapLeft = cfg.gapMin + rng.nextDouble() * (cfg.gapMax - cfg.gapMin);
          spawnRandom(v);
        }
      }
    }
  }

  void _sendHome(Crew c, CrewCityView v) {
    final back = math.max(cfg.minTravelSeconds, c.total * cfg.returnFactor);
    c
      ..phase = CrewPhase.returning
      ..left = back
      ..total = back
      ..target = null;
  }

  /// A random incident on a built parcel (not the one that already has one); null when the city is too small.
  Incident? spawnRandom(CrewCityView v, {String? kind}) {
    final built = [for (var i = 0; i < v.parcelCount; i++) if (v.isBuilt(i) && atParcel(i) == null) i];
    if (built.length < cfg.minBuilt) return null;
    final kinds = kind != null ? [kind] : cfg.kinds.keys.toList();
    for (var tries = 0; tries < 8; tries++) {
      final k = kinds[rng.nextInt(kinds.length)];
      final kc = cfg.kinds[k]!;
      final fit = [for (final p in built) if (kc.targets.isEmpty || kc.targets.contains(v.typeOf(p))) p];
      if (fit.isEmpty) continue;
      return spawn(k, fit[rng.nextInt(fit.length)], v);
    }
    return null;
  }

  void _spreadFrom(Incident inc, CrewCityView v) {
    if (incidents.length >= cfg.maxActive + 1) return;
    final n = [for (final q in v.neighborsOf(inc.parcel)) if (v.isBuilt(q) && atParcel(q) == null) q];
    if (n.isEmpty) return;
    spawn(inc.kind, n[rng.nextInt(n.length)], v);
  }
}
