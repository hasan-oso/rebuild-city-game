import 'dart:convert';

/// The city council (REWORK_PLAN 3.7 / R4): ONE tree of permanent upgrades bought with stars. It replaces the 15
/// general upgrades and the manager-level menu. Pure logic: no Flutter, no clock, no randomness.
///
/// Numbers live in `assets/config/council.json`. Strings use derived keys `councilNode_<id>_name` / `_desc` and
/// `councilBranch_<branch>` (listed in docs/r4-r6-logic.md).

class CouncilNode {
  const CouncilNode({
    required this.id,
    required this.branch,
    required this.tier,
    required this.costs,
    required this.effects,
    required this.requires,
    required this.minTerm,
  });

  factory CouncilNode.fromJson(Map<String, dynamic> j) => CouncilNode(
        id: j['id'] as String,
        branch: j['branch'] as String,
        tier: (j['tier'] as num).toInt(),
        costs: [for (final c in (j['costs'] as List)) (c as num).toInt()],
        effects: {
          for (final e in (j['effects'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble(),
        },
        requires: {
          for (final e in ((j['requires'] as Map<String, dynamic>?) ?? {}).entries) e.key: (e.value as num).toInt(),
        },
        minTerm: (j['minTerm'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String branch;
  final int tier;

  /// Star price of level 1, 2, ... ([maxLevel] entries).
  final List<int> costs;

  /// Effect key -> value added PER LEVEL.
  final Map<String, double> effects;

  /// Node id -> minimum level of that node needed before this one can be bought.
  final Map<String, int> requires;

  /// Number of COMPLETED new terms (NewTermState.termsCompleted) needed before this node can be bought.
  final int minTerm;

  int get maxLevel => costs.length;
  String get nameKey => 'councilNode_${id}_name';
  String get descKey => 'councilNode_${id}_desc';
}

/// What a published save earns when its old upgrade systems are removed.
class CouncilMigration {
  const CouncilMigration({required this.grantedLevels, required this.gems});

  /// Free node levels (not paid with stars; they do not count as spent).
  final Map<String, int> grantedLevels;

  /// Gems that compensate levels the new tree cannot hold, plus old manager cards and levels.
  final int gems;
}

class CouncilConfig {
  CouncilConfig._(this.branches, this.nodes, this.effectCaps, this.legacyUpgradeMap, this.overflowGemsPerLevel,
      this.gemsPerManagerCard, this.gemsPerManagerLevel, this.maxCompensationGems);

  factory CouncilConfig.fromJson(Map<String, dynamic> j) {
    final list = [for (final n in (j['nodes'] as List)) CouncilNode.fromJson(n as Map<String, dynamic>)];
    final leg = (j['legacy'] as Map<String, dynamic>?) ?? const {};
    return CouncilConfig._(
      [for (final b in (j['branches'] as List? ?? const [])) b as String],
      {for (final n in list) n.id: n},
      {
        for (final e in ((j['effectCaps'] as Map<String, dynamic>?) ?? {}).entries) e.key: (e.value as num).toDouble(),
      },
      {
        for (final e in ((leg['generalUpgrades'] as Map<String, dynamic>?) ?? {}).entries) e.key: e.value as String,
      },
      (leg['overflowGemsPerLevel'] as num?)?.toInt() ?? 8,
      (leg['gemsPerManagerCard'] as num?)?.toInt() ?? 2,
      (leg['gemsPerManagerLevel'] as num?)?.toInt() ?? 6,
      (leg['maxCompensationGems'] as num?)?.toInt() ?? 1500,
    );
  }

  factory CouncilConfig.fromString(String s) => CouncilConfig.fromJson(json.decode(s) as Map<String, dynamic>);

  /// Branch ids in display order.
  final List<String> branches;
  final Map<String, CouncilNode> nodes;
  final Map<String, double> effectCaps;
  final Map<String, String> legacyUpgradeMap;
  final int overflowGemsPerLevel;
  final int gemsPerManagerCard;
  final int gemsPerManagerLevel;
  final int maxCompensationGems;

  /// Sum of every star price (the whole tree).
  int get totalStarCost => nodes.values.fold(0, (a, n) => a + n.costs.fold(0, (x, c) => x + c));

  /// Converts the old general upgrades and managers of a published save into free council levels and gems.
  /// Fair rule: every old level is honoured up to the new node's max; the rest and all manager progress pay gems.
  CouncilMigration migrateLegacy({
    Map<String, int> generalUpgrades = const {},
    Map<String, int> managerLevels = const {},
    Map<String, int> managerCards = const {},
  }) {
    final granted = <String, int>{};
    var gems = 0;
    for (final e in generalUpgrades.entries) {
      final nodeId = legacyUpgradeMap[e.key];
      final node = nodeId == null ? null : nodes[nodeId];
      if (node == null || e.value <= 0) continue;
      final have = granted[node.id] ?? 0;
      final want = have + e.value;
      final give = want > node.maxLevel ? node.maxLevel : want;
      granted[node.id] = give;
      gems += (want - give) * overflowGemsPerLevel;
    }
    for (final e in managerLevels.entries) {
      if (e.value > 1) gems += (e.value - 1) * gemsPerManagerLevel;
    }
    for (final c in managerCards.values) {
      if (c > 0) gems += c * gemsPerManagerCard;
    }
    if (gems > maxCompensationGems) gems = maxCompensationGems;
    return CouncilMigration(grantedLevels: granted, gems: gems);
  }
}

enum CouncilBuyResult { ok, unknownNode, maxLevel, locked, needsPrerequisite, needsTerm, notEnoughStars }

class CouncilState {
  CouncilState();

  /// Levels bought with stars.
  final Map<String, int> bought = {};

  /// Levels given free by the legacy migration (count toward the level, never toward spent stars).
  final Map<String, int> granted = {};

  /// Stars spent on [bought] levels (kept so a config price change cannot corrupt the balance).
  int spentStars = 0;

  int levelOf(String id) => (bought[id] ?? 0) + (granted[id] ?? 0);

  /// Stars available to spend: everything earned (NewTermState.earnedStars(region)) minus what was spent.
  int availableStars(int earnedStars) => earnedStars - spentStars < 0 ? 0 : earnedStars - spentStars;

  /// Price of the next level of [id], or null when it is maxed or unknown.
  int? nextCost(CouncilConfig cfg, String id) {
    final n = cfg.nodes[id];
    if (n == null) return null;
    final l = levelOf(id);
    if (l >= n.maxLevel) return null;
    // Granted levels are free; the price index follows the TOTAL level.
    return n.costs[l];
  }

  CouncilBuyResult check(CouncilConfig cfg, String id, {required int earnedStars, required int termsCompleted}) {
    final n = cfg.nodes[id];
    if (n == null) return CouncilBuyResult.unknownNode;
    if (levelOf(id) >= n.maxLevel) return CouncilBuyResult.maxLevel;
    if (termsCompleted < n.minTerm) return CouncilBuyResult.needsTerm;
    for (final r in n.requires.entries) {
      if (levelOf(r.key) < r.value) return CouncilBuyResult.needsPrerequisite;
    }
    if (availableStars(earnedStars) < (nextCost(cfg, id) ?? 0)) return CouncilBuyResult.notEnoughStars;
    return CouncilBuyResult.ok;
  }

  /// Buys one level. Returns [CouncilBuyResult.ok] and mutates only on success.
  CouncilBuyResult buy(CouncilConfig cfg, String id, {required int earnedStars, required int termsCompleted}) {
    final r = check(cfg, id, earnedStars: earnedStars, termsCompleted: termsCompleted);
    if (r != CouncilBuyResult.ok) return r;
    final cost = nextCost(cfg, id)!;
    spentStars += cost;
    bought[id] = (bought[id] ?? 0) + 1;
    return r;
  }

  /// Total value of an effect key (sum of level * per-level value), clamped to the config cap when one exists.
  double effect(CouncilConfig cfg, String key) {
    var sum = 0.0;
    for (final n in cfg.nodes.values) {
      final v = n.effects[key];
      if (v != null) sum += v * levelOf(n.id);
    }
    final cap = cfg.effectCaps[key];
    return cap != null && sum > cap ? cap : sum;
  }

  /// Multiplier form for a percent key: 1 + pct / 100.
  double multiplier(CouncilConfig cfg, String key) => 1.0 + effect(cfg, key) / 100.0;

  /// Applies the legacy migration once (idempotent: a second call changes nothing).
  void applyMigration(CouncilMigration m) {
    for (final e in m.grantedLevels.entries) {
      final cur = granted[e.key] ?? 0;
      if (e.value > cur) granted[e.key] = e.value;
    }
  }

  /// Refunds every star and clears bought levels (a respec; granted levels stay). Returns stars refunded.
  int respec() {
    final r = spentStars;
    bought.clear();
    spentStars = 0;
    return r;
  }

  Map<String, dynamic> toJson() => {
        'b': Map<String, int>.from(bought),
        'g': Map<String, int>.from(granted),
        'sp': spentStars,
      };

  factory CouncilState.fromJson(Map<String, dynamic>? j) {
    final s = CouncilState();
    if (j == null) return s;
    for (final e in ((j['b'] as Map?) ?? {}).entries) {
      final v = (e.value as num).toInt();
      if (v > 0) s.bought[e.key as String] = v;
    }
    for (final e in ((j['g'] as Map?) ?? {}).entries) {
      final v = (e.value as num).toInt();
      if (v > 0) s.granted[e.key as String] = v;
    }
    s.spentStars = ((j['sp'] ?? 0) as num).toInt();
    return s;
  }

  /// Drops unknown ids and clamps levels after a config change (call once after load).
  void sanitize(CouncilConfig cfg) {
    bought.removeWhere((k, v) => !cfg.nodes.containsKey(k));
    granted.removeWhere((k, v) => !cfg.nodes.containsKey(k));
    for (final n in cfg.nodes.values) {
      if ((bought[n.id] ?? 0) > n.maxLevel) bought[n.id] = n.maxLevel;
      if ((granted[n.id] ?? 0) > n.maxLevel) granted[n.id] = n.maxLevel;
    }
    if (spentStars < 0) spentStars = 0;
  }
}
