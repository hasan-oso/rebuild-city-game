// Neighbourhood rules (REWORK_PLAN 3.1): where a building stands matters. Pure logic: no Flutter, no engine.
// All numbers live in assets/config/adjacency.json; the neighbour graph lives in cityN.json (`neighbors`).
import 'dart:math' as math;

/// The effect of one neighbour on a building (all optional):
/// [cap] = fraction of house capacity, [yieldPct] = fraction of the income of a trade building,
/// [sat] = satisfaction points of the whole city (summed over every pair, capped by [AdjacencyConfig.satCap]).
class AdjEffect {
  const AdjEffect({this.cap = 0, this.yieldPct = 0, this.sat = 0});
  factory AdjEffect.fromJson(Object? j) {
    if (j is! Map) return none;
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0;
    return AdjEffect(cap: d('cap'), yieldPct: d('yield'), sat: d('sat'));
  }
  static const AdjEffect none = AdjEffect();
  final double cap, yieldPct, sat;
  bool get isNone => cap == 0 && yieldPct == 0 && sat == 0;
}

/// `a` / `b` = a building id, a tag or `*`; [onA] hits the parcel holding `a`, [onB] the one holding `b`.
class AdjRule {
  AdjRule(Map<String, dynamic> j)
      : a = j['a'] as String,
        b = j['b'] as String,
        onA = AdjEffect.fromJson(j['onA']),
        onB = AdjEffect.fromJson(j['onB']);
  final String a, b;
  final AdjEffect onA, onB;
}

/// What a parcel holds, as far as the rules care.
class AdjParcel {
  const AdjParcel({
    this.type,
    this.tags = const {},
    this.typeZone = '',
    this.parcelZone = '',
    this.house = false,
    this.service = false,
    this.trade = false,
    this.housingCap = 0,
  });
  static const AdjParcel empty = AdjParcel();
  final String? type;
  final Set<String> tags;
  final String typeZone, parcelZone;
  final bool house, service, trade;

  /// Residents the house holds before any adjacency effect (0 for anything else).
  final double housingCap;
  bool get built => type != null;
  bool matches(String key) => key == '*' || key == type || tags.contains(key);
}

class AdjacencyConfig {
  AdjacencyConfig(Map<String, dynamic> j)
      : zoneMatchBonus = (j['zoneMatchBonus'] as num).toDouble(),
        hops = (j['serviceReach']['hops'] as num).toInt(),
        reachFloor = (j['serviceReach']['floor'] as num).toDouble(),
        reachFullShare = (j['serviceReach']['fullShare'] as num).toDouble(),
        satCap = (j['satCap'] as num).toDouble(),
        satToPct = (j['satToPct'] as num).toDouble(),
        moveCostMinutes = (j['move']['costMinutes'] as num).toDouble(),
        moveMinCost = (j['move']['minCost'] as num).toDouble(),
        rules = [for (final r in j['rules'] as List) AdjRule(r as Map<String, dynamic>)] {
    if (reachFloor < 0 || reachFloor > 1 || reachFullShare <= 0 || reachFullShare > 1 || hops < 1) {
      throw const FormatException('adjacency: serviceReach out of range');
    }
  }

  /// Bonus (fraction) a building gets on a parcel of its own zone.
  final double zoneMatchBonus;

  /// Services cover houses at most this many parcels away.
  final int hops;

  /// A service with no house in reach still gives [reachFloor] of its capacity; with [reachFullShare] of all housing in
  /// reach it gives all of it.
  final double reachFloor, reachFullShare;
  final double satCap;

  /// Preview number: one satisfaction point counts as this many percent.
  final double satToPct;
  final double moveCostMinutes, moveMinCost;
  final List<AdjRule> rules;
}

/// What the neighbourhood does to a city.
class AdjResult {
  AdjResult(int n)
      : capMult = List.filled(n, 1.0),
        yieldMult = List.filled(n, 1.0),
        reach = List.filled(n, 1.0),
        score = List.filled(n, 0.0);

  /// Per parcel: house capacity multiplier / trade income multiplier (zone bonus included) / service reach 0..1.
  final List<double> capMult, yieldMult, reach;

  /// Per parcel: net effect in percent points (what the preview shows, neighbours included).
  final List<double> score;

  /// Satisfaction points of the whole city, capped by the config.
  double sat = 0;
}

/// Parcels within [hops] steps of [from] (not including it).
Set<int> withinHops(List<List<int>> neighbors, int from, int hops) {
  final seen = <int>{from};
  var frontier = [from];
  for (var h = 0; h < hops; h++) {
    final next = <int>[];
    for (final p in frontier) {
      for (final q in neighbors[p]) {
        if (seen.add(q)) next.add(q);
      }
    }
    frontier = next;
  }
  seen.remove(from);
  return seen;
}

/// Evaluates every rule of [cfg] over the built parcels [ps] on the graph [neighbors].
AdjResult evaluateAdjacency(AdjacencyConfig cfg, List<List<int>> neighbors, List<AdjParcel> ps) {
  final n = ps.length;
  final r = AdjResult(n);
  var satSum = 0.0;
  for (var p = 0; p < n; p++) {
    final a = ps[p];
    if (!a.built) continue;
    if (a.typeZone.isNotEmpty && a.typeZone == a.parcelZone) {
      r.capMult[p] += cfg.zoneMatchBonus;
      r.yieldMult[p] += cfg.zoneMatchBonus;
      r.score[p] += cfg.zoneMatchBonus * 100;
    }
  }
  for (var p = 0; p < n; p++) {
    for (final q in neighbors[p]) {
      if (q <= p || q >= n) continue;
      final a = ps[p], b = ps[q];
      if (!a.built || !b.built) continue;
      for (final rule in cfg.rules) {
        var pa = a, pb = b, ia = p, ib = q;
        var hit = pa.matches(rule.a) && pb.matches(rule.b);
        if (!hit && pb.matches(rule.a) && pa.matches(rule.b)) {
          pa = b;
          pb = a;
          ia = q;
          ib = p;
          hit = true;
        }
        if (!hit) continue;
        satSum += rule.onA.sat + rule.onB.sat;
        _apply(cfg, r, ia, pa, rule.onA);
        _apply(cfg, r, ib, pb, rule.onB);
      }
    }
  }
  r.sat = satSum.clamp(-cfg.satCap, cfg.satCap).toDouble();
  // services: how much housing do they reach
  var totalHousing = 0.0;
  for (final x in ps) {
    if (x.house) totalHousing += x.housingCap;
  }
  for (var p = 0; p < n; p++) {
    if (!ps[p].service) continue;
    if (totalHousing <= 0) {
      r.reach[p] = cfg.reachFloor;
      continue;
    }
    var near = 0.0;
    for (final q in withinHops(neighbors, p, cfg.hops)) {
      if (q < n && ps[q].house) near += ps[q].housingCap;
    }
    final share = math.min(1.0, (near / totalHousing) / cfg.reachFullShare);
    r.reach[p] = cfg.reachFloor + (1 - cfg.reachFloor) * share;
    if (ps[p].typeZone.isNotEmpty && ps[p].typeZone == ps[p].parcelZone) r.reach[p] *= 1 + cfg.zoneMatchBonus;
  }
  return r;
}

void _apply(AdjacencyConfig cfg, AdjResult r, int p, AdjParcel who, AdjEffect e) {
  if (e.isNone) return;
  if (who.house) {
    r.capMult[p] += e.cap;
    r.score[p] += e.cap * 100;
  }
  if (who.trade) {
    r.yieldMult[p] += e.yieldPct;
    r.score[p] += e.yieldPct * 100;
  }
  // satisfaction is global ([AdjResult.sat], capped); each side shows its own share in its preview number
  r.score[p] += e.sat * cfg.satToPct;
}

/// What building [newType] on [parcel] would do: the net number shown on the parcel in the preview
/// (percent points: own zone bonus + own and neighbours' effects, satisfaction counted as satToPct each), and per neighbour
/// whether it gains (+) or loses (-).
class Placement {
  Placement(this.parcel, this.score, this.neighbors, this.satDelta, this.reachShare);
  final int parcel;
  final double score;
  final Map<int, double> neighbors;
  final double satDelta;

  /// For a service: share of the housing it would reach (0..1), else 0.
  final double reachShare;
  int get shown => score.round();
  bool get good => score > 0.5;
  bool get bad => score < -0.5;
}

Placement previewPlacement(AdjacencyConfig cfg, List<List<int>> neighbors, List<AdjParcel> ps, int parcel, AdjParcel candidate) {
  List<AdjParcel> with_(AdjParcel? c) => [
        for (var i = 0; i < ps.length; i++) i == parcel ? (c ?? AdjParcel(parcelZone: ps[i].parcelZone)) : ps[i],
      ];
  final base = evaluateAdjacency(cfg, neighbors, with_(null));
  final after = evaluateAdjacency(cfg, neighbors, with_(candidate));
  final per = <int, double>{};
  var total = 0.0;
  for (var i = 0; i < ps.length; i++) {
    final d = after.score[i] - base.score[i];
    if (i != parcel && d.abs() > 1e-9) per[i] = d;
    total += d;
  }
  final dSat = after.sat - base.sat;
  var share = 0.0;
  if (candidate.service) {
    share = cfg.reachFloor == 1 ? 1 : ((after.reach[parcel] - cfg.reachFloor) / (1 - cfg.reachFloor)).clamp(0.0, 1.0);
  }
  // a service is worth its reach: show the reach as part of the number (below full reach = negative lean)
  if (candidate.service) total += (share - 0.5) * 20;
  return Placement(parcel, total, per, dSat, share);
}
