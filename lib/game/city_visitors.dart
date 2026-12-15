import 'dart:convert';

import 'challenges.dart' show SeededRng;
import 'retention_reward.dart';

/// City visitors (REWORK_PLAN 8): a friendly timed surprise during ACTIVE PLAY with a small choice of two options.
/// One option per visitor may be doubled by an optional rewarded ad (flag only). Pure logic: time is the save's
/// active play seconds (never the wall clock), the seed is passed in, no ad code.
///
/// Rules: never while an emergency runs, at most one waiting, it expires harmlessly, at most `dailyCap` per day.
/// Numbers live in `assets/config/city_visitors.json`. Strings: `visitor_<id>_name` / `_text`, `visitorOpt*`.

class VisitorOptionDef {
  const VisitorOptionDef({
    this.coinMinutes = 0,
    this.boostMult = 1,
    this.boostSeconds = 0,
    this.satisfaction = 0,
    this.gems = 0,
    this.stars = 0,
    this.adDouble = false,
  });

  factory VisitorOptionDef.fromJson(Map<String, dynamic> j) => VisitorOptionDef(
        coinMinutes: retDouble(j['coinMinutes']).clamp(0, 1e5).toDouble(),
        boostMult: retDouble(j['boostMult'], 1).clamp(1, 100).toDouble(),
        boostSeconds: retInt(j['boostSeconds']).clamp(0, 86400),
        satisfaction: retInt(j['satisfaction']).clamp(0, 100),
        gems: retInt(j['gems']).clamp(0, 10000),
        stars: retInt(j['stars']).clamp(0, 1000),
        adDouble: j['adDouble'] == true,
      );

  final double coinMinutes;
  final double boostMult;
  final int boostSeconds;
  final int satisfaction;
  final int gems;
  final int stars;

  /// The visitor screen may offer "double with an ad" on this option.
  final bool adDouble;

  /// Label family for the UI: `coins`, `boost`, `satisfaction`, `gems` or `stars` -> ARB `visitorOpt<Family>`.
  String get primary {
    if (coinMinutes > 0) return 'coins';
    if (boostSeconds > 0 && boostMult > 1) return 'boost';
    if (satisfaction > 0) return 'satisfaction';
    if (gems > 0) return 'gems';
    return 'stars';
  }
}

class VisitorKindDef {
  const VisitorKindDef({required this.id, required this.weight, required this.options});
  final String id;
  final int weight;
  final List<VisitorOptionDef> options;
  String get nameKey => 'visitor_${id}_name';
  String get textKey => 'visitor_${id}_text';
}

class VisitorConfig {
  VisitorConfig._(this.kinds, this.firstAfterSec, this.intervalMinSec, this.intervalMaxSec, this.expireSec,
      this.afterEmergencyDelaySec, this.dailyCap, this.minCoins);

  factory VisitorConfig.fromJson(Map<String, dynamic> j) {
    final kinds = <VisitorKindDef>[];
    for (final k in (j['kinds'] as List? ?? const [])) {
      if (k is! Map) continue;
      final opts = [
        for (final o in (k['options'] as List? ?? const []))
          if (o is Map) VisitorOptionDef.fromJson(o.cast<String, dynamic>()),
      ];
      if (opts.length != 2) continue;
      kinds.add(VisitorKindDef(id: '${k['id']}', weight: retInt(k['weight'], 1).clamp(1, 1000), options: opts));
    }
    if (kinds.isEmpty) throw const FormatException('city_visitors: kinds needed');
    final lo = retInt(j['intervalMinSec'], 240).clamp(10, 100000);
    final hi = retInt(j['intervalMaxSec'], 420).clamp(lo, 1000000);
    return VisitorConfig._(
      kinds,
      retInt(j['firstAfterSec'], 420).clamp(0, 1000000),
      lo,
      hi,
      retInt(j['expireSec'], 120).clamp(10, 100000),
      retInt(j['afterEmergencyDelaySec'], 45).clamp(0, 100000),
      retInt(j['dailyCap'], 14).clamp(1, 1000),
      retDouble(j['minCoins'], 0),
    );
  }

  factory VisitorConfig.fromString(String s) => VisitorConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);

  final List<VisitorKindDef> kinds;
  final int firstAfterSec;
  final int intervalMinSec;
  final int intervalMaxSec;
  final int expireSec;
  final int afterEmergencyDelaySec;
  final int dailyCap;
  final double minCoins;

  VisitorKindDef? kind(String id) {
    for (final k in kinds) {
      if (k.id == id) return k;
    }
    return null;
  }
}

/// A visitor waiting for the player.
class VisitorOffer {
  const VisitorOffer({required this.kindId, required this.startedSec, required this.expiresSec});

  factory VisitorOffer.fromJson(Object? j) {
    if (j is! Map) throw const FormatException('visitor offer');
    return VisitorOffer(
      kindId: '${j['k']}',
      startedSec: retInt(j['s']),
      expiresSec: retInt(j['e']),
    );
  }

  final String kindId;
  final int startedSec;
  final int expiresSec;

  Map<String, dynamic> toJson() => {'k': kindId, 's': startedSec, 'e': expiresSec};
}

/// What a chosen option gives. The engine pays: coins from [reward] (minutes of income), gems, stars; applies the
/// income boost and the satisfaction points (clamped by the engine).
class VisitorOutcome {
  const VisitorOutcome({
    required this.kindId,
    required this.optionIndex,
    required this.reward,
    required this.boostMult,
    required this.boostSeconds,
    required this.satisfaction,
    required this.doubled,
  });
  final String kindId;
  final int optionIndex;
  final RetReward reward;
  final double boostMult;
  final int boostSeconds;
  final int satisfaction;
  final bool doubled;
}

class VisitorTick {
  const VisitorTick({this.spawned, this.expired = false});

  /// A visitor that just arrived.
  final VisitorOffer? spawned;

  /// The waiting visitor left (nothing lost).
  final bool expired;
}

class VisitorState {
  VisitorState();

  factory VisitorState.fromJson(Object? j) {
    final s = VisitorState();
    if (j is! Map) return s;
    s.nextAtSec = retInt(j['n'], -1);
    s.spawnCount = retInt(j['c']).clamp(0, 100000000);
    s.lastPlaySec = retInt(j['t']).clamp(0, 1 << 40);
    s.day = retInt(j['d'], -1);
    s.todayCount = retInt(j['dc']).clamp(0, 100000);
    s.lastKind = '${j['lk'] ?? ''}';
    s.helped = retInt(j['h']).clamp(0, 100000000);
    s.missed = retInt(j['m']).clamp(0, 100000000);
    s.doubledCount = retInt(j['x']).clamp(0, 100000000);
    try {
      if (j['w'] != null) s.waiting = VisitorOffer.fromJson(j['w']);
    } on FormatException {
      s.waiting = null;
    }
    return s;
  }

  /// Play second of the next arrival; -1 = not scheduled yet.
  int nextAtSec = -1;

  /// Number of arrivals so far (the stream index of the seeded random numbers).
  int spawnCount = 0;
  int lastPlaySec = 0;
  int day = -1;
  int todayCount = 0;
  String lastKind = '';
  VisitorOffer? waiting;
  int helped = 0;
  int missed = 0;
  int doubledCount = 0;

  int _interval(VisitorConfig cfg, int seed) {
    final span = cfg.intervalMaxSec - cfg.intervalMinSec + 1;
    return cfg.intervalMinSec + SeededRng.mix(seed, spawnCount, 13).nextInt(span);
  }

  /// Call about once a second (or less) during active play. [playSec] = the save's active play seconds,
  /// [day] = day number (for the daily cap), [emergency] = a disaster/emergency is running. A play counter that moved
  /// backwards (restored save) never creates a backlog: the schedule is pulled back to at most one interval ahead.
  VisitorTick tick(VisitorConfig cfg, {required int playSec, required int seed, required int day, bool emergency = false}) {
    if (playSec < lastPlaySec) {
      final w = waiting;
      if (w != null && w.expiresSec > playSec + cfg.expireSec) {
        waiting = VisitorOffer(kindId: w.kindId, startedSec: playSec, expiresSec: playSec + cfg.expireSec);
      }
      if (nextAtSec > playSec + cfg.intervalMaxSec) nextAtSec = playSec + cfg.intervalMaxSec;
    }
    lastPlaySec = playSec;
    if (day != this.day) {
      this.day = day;
      todayCount = 0;
    }
    if (nextAtSec < 0) {
      nextAtSec = playSec + cfg.firstAfterSec;
      return const VisitorTick();
    }
    var expired = false;
    final w = waiting;
    if (w != null) {
      if (playSec >= w.expiresSec) {
        waiting = null;
        missed++;
        expired = true;
        nextAtSec = playSec + _interval(cfg, seed);
      }
      return VisitorTick(expired: expired);
    }
    if (playSec < nextAtSec) return const VisitorTick();
    if (emergency) {
      nextAtSec = playSec + cfg.afterEmergencyDelaySec;
      return const VisitorTick();
    }
    if (todayCount >= cfg.dailyCap) {
      nextAtSec = playSec + cfg.intervalMaxSec;
      return const VisitorTick();
    }
    final rng = SeededRng.mix(seed, spawnCount, 7);
    final pool = cfg.kinds.length > 1 ? [for (final k in cfg.kinds) if (k.id != lastKind) k] : cfg.kinds;
    final total = pool.fold<int>(0, (a, k) => a + k.weight);
    var roll = rng.nextInt(total);
    var pick = pool.last;
    for (final k in pool) {
      if (roll < k.weight) {
        pick = k;
        break;
      }
      roll -= k.weight;
    }
    final offer = VisitorOffer(kindId: pick.id, startedSec: playSec, expiresSec: playSec + cfg.expireSec);
    waiting = offer;
    lastKind = pick.id;
    spawnCount++;
    todayCount++;
    nextAtSec = playSec + cfg.expireSec + _interval(cfg, seed);
    return VisitorTick(spawned: offer);
  }

  /// Picks an option of the waiting visitor. Returns null when nobody waits, the index is wrong, or the visitor
  /// already left ([playSec] past its end: it expires instead). [adDoubled] only counts when the option has the flag.
  VisitorOutcome? choose(VisitorConfig cfg, int optionIndex, {required int playSec, required int seed, bool adDoubled = false}) {
    final w = waiting;
    if (w == null) return null;
    final kind = cfg.kind(w.kindId);
    if (kind == null || optionIndex < 0 || optionIndex >= kind.options.length) return null;
    if (playSec >= w.expiresSec) {
      waiting = null;
      missed++;
      nextAtSec = playSec + _interval(cfg, seed);
      return null;
    }
    final o = kind.options[optionIndex];
    final dbl = adDoubled && o.adDouble;
    final f = dbl ? 2 : 1;
    waiting = null;
    helped++;
    if (dbl) doubledCount++;
    nextAtSec = playSec + _interval(cfg, seed);
    return VisitorOutcome(
      kindId: kind.id,
      optionIndex: optionIndex,
      reward: RetReward(coinMinutes: o.coinMinutes * f, gems: o.gems * f, stars: o.stars),
      boostMult: o.boostMult,
      boostSeconds: o.boostSeconds * f,
      satisfaction: o.satisfaction * f,
      doubled: dbl,
    );
  }

  /// "Not now": the visitor leaves, nothing is lost and nothing is gained.
  void dismiss(VisitorConfig cfg, {required int playSec, required int seed}) {
    if (waiting == null) return;
    waiting = null;
    missed++;
    nextAtSec = playSec + _interval(cfg, seed);
  }

  Map<String, dynamic> toJson() => {
        'n': nextAtSec,
        'c': spawnCount,
        't': lastPlaySec,
        'd': day,
        'dc': todayCount,
        'lk': lastKind,
        'h': helped,
        'm': missed,
        'x': doubledCount,
        if (waiting != null) 'w': waiting!.toJson(),
      };
}
