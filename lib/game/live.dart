import 'dart:math' as math;

/// Numbers of the living city (REWORK_PLAN 3.5), from economy.json `play.live`.
class LiveCfg {
  LiveCfg(Map<String, dynamic> j)
      : dayCycleSeconds = (j['dayCycleSeconds'] as num).toDouble(),
        dayStart = (j['dayStart'] as num).toDouble(),
        residentsPerWalker = (j['residentsPerWalker'] as num).toDouble(),
        maxWalkers = (j['maxWalkers'] as num).toInt(),
        buildingsPerVehicle = (j['buildingsPerVehicle'] as num).toInt(),
        maxVehicles = (j['maxVehicles'] as num).toInt(),
        maxMoving = (j['maxMoving'] as num).toInt(),
        maxParticles = (j['maxParticles'] as num).toInt(),
        hopSeconds = (j['hopSeconds'] as num).toDouble(),
        vehicleHopSeconds = (j['vehicleHopSeconds'] as num).toDouble(),
        lingerSeconds = (j['lingerSeconds'] as num).toDouble(),
        cheerSeconds = (j['cheerSeconds'] as num).toDouble(),
        happyAbove = (j['happyAbove'] as num).toDouble(),
        sadBelow = (j['sadBelow'] as num).toDouble(),
        maxBalloons = (j['maxBalloons'] as num).toInt(),
        maxTrash = (j['maxTrash'] as num).toInt(),
        maxSmoke = (j['maxSmoke'] as num).toInt(),
        smokeTypes = [for (final t in (j['smokeTypes'] as List)) t as String],
        lingerTypes = [for (final t in (j['lingerTypes'] as List)) t as String];
  final double dayCycleSeconds, dayStart, residentsPerWalker, hopSeconds, vehicleHopSeconds, lingerSeconds, cheerSeconds, happyAbove, sadBelow;
  final int maxWalkers, buildingsPerVehicle, maxVehicles, maxMoving, maxParticles, maxBalloons, maxTrash, maxSmoke;
  final List<String> smokeTypes, lingerTypes;
}

/// What the living city reads from the game each frame.
abstract class LiveFacts {
  int get parcelCount;
  bool isBuilt(int parcel);
  String? typeOf(int parcel);
  List<int> neighborsOf(int parcel);
  double get population;
  double get satisfaction;

  /// A flood or storm is going on (umbrellas).
  bool get raining;
}

/// A resident on the move: walks the neighbour graph one hop at a time, lingers at parks and shops.
class Walker {
  Walker(this.from, this.to, this.shirt, this.k);
  int from, to;
  double k; // 0..1 along from -> to
  final int shirt;
  double linger = 0;
  double cheer = 0;
}

/// A bus or a truck driving the neighbour graph.
class Vehicle {
  Vehicle(this.from, this.to, this.kind, this.k);
  int from, to;
  double k;
  final String kind; // bus | truck
}

/// The residents, the vehicles, the night and the mood of the city. Pure logic (no Flutter): the stage view draws it. Seeded,
/// so the same play shows the same city.
class LiveCity {
  LiveCity(this.cfg, {int seed = 7}) : _rng = math.Random(seed);
  final LiveCfg cfg;
  final math.Random _rng;
  final List<Walker> walkers = [];
  final List<Vehicle> vehicles = [];
  double _last = -1;

  /// 0 = broad day, 1 = full night: a short dusk, a night, a short dawn inside one cycle.
  double night(double t) {
    final u = ((t / cfg.dayCycleSeconds) + cfg.dayStart) % 1.0;
    if (u < 0.5) return 0;
    if (u < 0.6) return (u - 0.5) / 0.1;
    if (u < 0.85) return 1;
    return 1 - (u - 0.85) / 0.15;
  }

  /// Mood of the city: 1 happy (balloons, flowers), -1 neglected (rubbish, dark windows), 0 in between.
  int mood(double satisfaction) => satisfaction >= cfg.happyAbove ? 1 : (satisfaction < cfg.sadBelow ? -1 : 0);

  /// Residents shown for [population] (never above the caps).
  int walkerTarget(double population) => math.min(cfg.maxWalkers, (population / cfg.residentsPerWalker).floor());

  int vehicleTarget(int built) => math.min(cfg.maxVehicles, built ~/ cfg.buildingsPerVehicle);

  /// Everything that moves (the plan caps it at 40 together with the crews).
  int get moving => walkers.length + vehicles.length;

  /// Residents cheer for a moment (a crew saved a building, the finale was won).
  void cheer() {
    for (final w in walkers) {
      w.cheer = cfg.cheerSeconds;
    }
  }

  int _pick(LiveFacts f, int at, {int avoid = -1}) {
    final nb = [for (final n in f.neighborsOf(at)) if (f.isBuilt(n)) n];
    if (nb.isEmpty) return at;
    final weights = [
      for (final n in nb) (cfg.lingerTypes.contains(f.typeOf(n)) ? 3.0 : 1.0) * (n == avoid ? 0.3 : 1.0),
    ];
    var r = _rng.nextDouble() * weights.fold<double>(0, (a, b) => a + b);
    for (var i = 0; i < nb.length; i++) {
      r -= weights[i];
      if (r <= 0) return nb[i];
    }
    return nb.last;
  }

  /// Advances to engine time [t]; adds / removes walkers and vehicles towards their targets.
  void update(double t, LiveFacts f) {
    final dt = _last < 0 ? 0.0 : (t - _last).clamp(0.0, 0.25);
    _last = t;
    final built = [for (var i = 0; i < f.parcelCount; i++) if (f.isBuilt(i)) i];
    final wt = built.isEmpty ? 0 : walkerTarget(f.population);
    final vt = vehicleTarget(built.length);
    while (walkers.length < wt && moving < cfg.maxMoving) {
      final at = built[_rng.nextInt(built.length)];
      walkers.add(Walker(at, _pick(f, at), _rng.nextInt(6), _rng.nextDouble()));
    }
    while (walkers.length > wt) {
      walkers.removeLast();
    }
    while (vehicles.length < vt && moving < cfg.maxMoving) {
      final at = built[_rng.nextInt(built.length)];
      vehicles.add(Vehicle(at, _pick(f, at), vehicles.length.isEven ? 'bus' : 'truck', _rng.nextDouble()));
    }
    while (vehicles.length > vt) {
      vehicles.removeLast();
    }
    for (final w in walkers) {
      if (w.cheer > 0) w.cheer = math.max(0, w.cheer - dt);
      if (!f.isBuilt(w.from) || !f.isBuilt(w.to)) {
        w.from = built.isEmpty ? w.from : built[_rng.nextInt(built.length)];
        w.to = _pick(f, w.from);
        w.k = 0;
        continue;
      }
      if (w.linger > 0) {
        w.linger = math.max(0, w.linger - dt);
        continue;
      }
      w.k += dt / cfg.hopSeconds;
      if (w.k >= 1) {
        w.k = 0;
        final arrived = w.to;
        final prev = w.from;
        w.from = arrived;
        w.to = _pick(f, arrived, avoid: prev);
        if (cfg.lingerTypes.contains(f.typeOf(arrived))) w.linger = cfg.lingerSeconds * (0.5 + _rng.nextDouble());
      }
    }
    for (final v in vehicles) {
      if (!f.isBuilt(v.from) || !f.isBuilt(v.to)) {
        v.from = built.isEmpty ? v.from : built[_rng.nextInt(built.length)];
        v.to = _pick(f, v.from);
        v.k = 0;
        continue;
      }
      v.k += dt / cfg.vehicleHopSeconds;
      if (v.k >= 1) {
        v.k = 0;
        final prev = v.from;
        v.from = v.to;
        v.to = _pick(f, v.from, avoid: prev);
      }
    }
  }
}
