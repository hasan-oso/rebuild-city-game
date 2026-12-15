import 'dart:convert';
import 'dart:math' as math;

import 'region.dart';

/// The "new term" (REWORK_PLAN 3.6, prestige): after the whole campaign is finished the player may start the
/// campaign again. The map and money reset; stars, council levels, collections and gems stay. A term can be played
/// under a "charter": 1 to 3 difficulty conditions that pay a bigger star reward. Pure logic.
///
/// Numbers live in `assets/config/new_term.json`. Strings: `charter_<id>_name` / `charter_<id>_desc`.

class CharterCondition {
  const CharterCondition({required this.id, required this.effects, required this.rewardPct, required this.conflicts});
  final String id;

  /// Effect key -> signed percent the engine applies for the whole term (see docs/r4-r6-logic.md).
  final Map<String, double> effects;

  /// Reward added to the completion stars, in percent.
  final double rewardPct;
  final List<String> conflicts;

  String get nameKey => 'charter_${id}_name';
  String get descKey => 'charter_${id}_desc';
}

enum CharterCheck { ok, tooMany, unknown, duplicate, conflict }

class NewTermConfig {
  NewTermConfig._({
    required this.incomeCapPct,
    required this.halfLifeTerms,
    required this.baseStars,
    required this.starsPerRegionStar,
    required this.firstCompletionBonus,
    required this.diminishPerTerm,
    required this.minFactor,
    required this.baseSlots,
    required this.maxSlots,
    required this.rewardCapPct,
    required this.conditions,
    required this.resets,
    required this.keeps,
    required this.historyMax,
    required this.landCostFactor,
  });

  factory NewTermConfig.fromJson(Map<String, dynamic> j) {
    final pb = j['permanentBonus'] as Map<String, dynamic>;
    final co = j['completion'] as Map<String, dynamic>;
    final ch = j['charter'] as Map<String, dynamic>;
    final list = [
      for (final c in (ch['conditions'] as List))
        CharterCondition(
          id: (c as Map<String, dynamic>)['id'] as String,
          effects: {for (final e in (c['effects'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble()},
          rewardPct: (c['rewardPct'] as num).toDouble(),
          conflicts: [for (final x in (c['conflicts'] as List? ?? const [])) x as String],
        ),
    ];
    return NewTermConfig._(
      incomeCapPct: (pb['incomeCapPct'] as num).toDouble(),
      halfLifeTerms: (pb['halfLifeTerms'] as num).toDouble(),
      baseStars: (co['baseStars'] as num).toDouble(),
      starsPerRegionStar: (co['starsPerRegionStar'] as num).toDouble(),
      firstCompletionBonus: (co['firstCompletionBonus'] as num).toInt(),
      diminishPerTerm: (co['diminishPerTerm'] as num).toDouble(),
      minFactor: (co['minFactor'] as num).toDouble(),
      baseSlots: (ch['baseSlots'] as num).toInt(),
      maxSlots: (ch['maxSlots'] as num).toInt(),
      rewardCapPct: (ch['rewardCapPct'] as num).toDouble(),
      conditions: {for (final c in list) c.id: c},
      resets: [for (final x in (j['resets'] as List)) x as String],
      keeps: [for (final x in (j['keeps'] as List)) x as String],
      historyMax: ((j['history']?['maxEntries'] ?? 20) as num).toInt(),
      landCostFactor: ((j['tuning']?['landCostPerFreePlotsPct'] ?? 2) as num).toDouble(),
    );
  }

  factory NewTermConfig.fromString(String s) => NewTermConfig.fromJson(json.decode(s) as Map<String, dynamic>);

  final double incomeCapPct;
  final double halfLifeTerms;
  final double baseStars;
  final double starsPerRegionStar;
  final int firstCompletionBonus;
  final double diminishPerTerm;
  final double minFactor;
  final int baseSlots;
  final int maxSlots;
  final double rewardCapPct;
  final Map<String, CharterCondition> conditions;

  /// Logical groups the engine must reset / keep (documented in docs/r4-r6-logic.md).
  final List<String> resets;
  final List<String> keeps;
  final int historyMax;

  /// Land price percent per percent of `free_plots_pct` of a charter (scarce land costs more).
  final double landCostFactor;

  /// Permanent income bonus after [terms] completed terms, in percent: `cap * n / (n + halfLife)`.
  /// Rises fast at first, never reaches [incomeCapPct].
  double permanentIncomePct(int terms) {
    if (terms <= 0) return 0;
    return incomeCapPct * terms / (terms + halfLifeTerms);
  }

  /// Charter slots for a player: base plus the council `charter_slots` effect, never above [maxSlots].
  int slots(double councilCharterSlots) {
    final s = baseSlots + councilCharterSlots.floor();
    return s > maxSlots ? maxSlots : (s < 1 ? 1 : s);
  }

  CharterCheck checkCharter(List<String> ids, int slots) {
    if (ids.length > slots) return CharterCheck.tooMany;
    final seen = <String>{};
    for (final id in ids) {
      final c = conditions[id];
      if (c == null) return CharterCheck.unknown;
      if (!seen.add(id)) return CharterCheck.duplicate;
    }
    for (final id in ids) {
      for (final x in conditions[id]!.conflicts) {
        if (seen.contains(x)) return CharterCheck.conflict;
      }
    }
    return CharterCheck.ok;
  }

  /// Total charter reward in percent (capped).
  double charterRewardPct(List<String> ids) {
    var r = 0.0;
    for (final id in ids) {
      r += conditions[id]?.rewardPct ?? 0;
    }
    return r > rewardCapPct ? rewardCapPct : r;
  }

  /// Sum of a charter effect key over the chosen conditions (0 when none touches it).
  double charterEffect(List<String> ids, String key) {
    var v = 0.0;
    for (final id in ids) {
      v += conditions[id]?.effects[key] ?? 0;
    }
    return v;
  }

  /// Stars awarded when a term is completed. [termsCompleted] counts terms finished BEFORE this one (0 for the
  /// first campaign). `floor((base + perStar * regionStars) * diminish * (1 + charter) * (1 + council)) + firstBonus`.
  int completionStars({
    required int regionStars,
    required int termsCompleted,
    required List<String> charter,
    double councilStarBonusPct = 0,
  }) {
    final diminish = math.max(minFactor, 1.0 - diminishPerTerm * termsCompleted);
    final raw = (baseStars + starsPerRegionStar * regionStars) *
        diminish *
        (1 + charterRewardPct(charter) / 100.0) *
        (1 + councilStarBonusPct / 100.0);
    return raw.floor() + (termsCompleted == 0 ? firstCompletionBonus : 0);
  }
}

class TermRecord {
  const TermRecord({required this.stars, required this.regionStars, required this.seconds, required this.charter});
  final int stars;
  final int regionStars;
  final double seconds;
  final List<String> charter;

  Map<String, dynamic> toJson() => {'s': stars, 'r': regionStars, 't': seconds, 'c': charter};
  factory TermRecord.fromJson(Map<String, dynamic> j) => TermRecord(
        stars: ((j['s'] ?? 0) as num).toInt(),
        regionStars: ((j['r'] ?? 0) as num).toInt(),
        seconds: ((j['t'] ?? 0) as num).toDouble(),
        charter: [for (final x in (j['c'] as List? ?? const [])) x as String],
      );
}

/// What [NewTermState.completeAndStartNext] did; the engine uses it to wipe the city side of the save.
class TermTransition {
  const TermTransition({required this.bankedRegionStars, required this.completionStars, required this.newTermIndex});
  final int bankedRegionStars;
  final int completionStars;
  final int newTermIndex;
  int get totalBanked => bankedRegionStars + completionStars;
}

class NewTermState {
  NewTermState();

  /// Terms finished (0 for a player still in the first campaign).
  int termsCompleted = 0;

  /// Stars of finished terms (permanent, spendable in the council).
  int bankedStars = 0;

  /// Charter of the CURRENT term (empty in the first campaign); fixed for the whole term.
  List<String> charter = [];

  /// Play seconds of the current term (the engine adds dt while the game ticks).
  double termSeconds = 0;

  double bestTermSeconds = 0;
  final List<TermRecord> history = [];

  /// Every star the player ever earned and has not lost: banked plus the current region stars.
  int earnedStars(RegionState region) => bankedStars + region.totalStars;

  double permanentIncomePct(NewTermConfig cfg) => cfg.permanentIncomePct(termsCompleted);
  double permanentIncomeMultiplier(NewTermConfig cfg) => 1.0 + permanentIncomePct(cfg) / 100.0;

  void addPlay(double dt) {
    if (dt > 0) termSeconds += dt;
  }

  /// The new term may start once the last city of the campaign is finished.
  bool canStart(RegionConfig rcfg, RegionState region) => region.campaignDone(rcfg);

  /// Completes the current term and begins the next one with [nextCharter]. Returns null (nothing changes) when the
  /// campaign is not done or the charter is invalid for [slots].
  TermTransition? completeAndStartNext({
    required NewTermConfig cfg,
    required RegionConfig rcfg,
    required RegionState region,
    required List<String> nextCharter,
    required int slots,
    double councilStarBonusPct = 0,

    /// The engine knows which cities can be played; null = the region's own rule (the last city of region.json).
    bool? campaignDone,
  }) {
    if (!(campaignDone ?? canStart(rcfg, region))) return null;
    if (cfg.checkCharter(nextCharter, slots) != CharterCheck.ok) return null;
    final bonus = cfg.completionStars(
      regionStars: region.totalStars,
      termsCompleted: termsCompleted,
      charter: charter,
      councilStarBonusPct: councilStarBonusPct,
    );
    final regionStars = region.resetForNewTerm();
    bankedStars += regionStars + bonus;
    history.add(TermRecord(stars: bonus, regionStars: regionStars, seconds: termSeconds, charter: List.of(charter)));
    while (history.length > cfg.historyMax) {
      history.removeAt(0);
    }
    if (bestTermSeconds == 0 || (termSeconds > 0 && termSeconds < bestTermSeconds)) bestTermSeconds = termSeconds;
    termsCompleted++;
    charter = List.of(nextCharter);
    termSeconds = 0;
    return TermTransition(bankedRegionStars: regionStars, completionStars: bonus, newTermIndex: termsCompleted);
  }

  Map<String, dynamic> toJson() => {
        'n': termsCompleted,
        'bk': bankedStars,
        'ch': charter,
        'ts': termSeconds,
        'bt': bestTermSeconds,
        'h': [for (final h in history) h.toJson()],
      };

  factory NewTermState.fromJson(Map<String, dynamic>? j) {
    final s = NewTermState();
    if (j == null) return s;
    s.termsCompleted = ((j['n'] ?? 0) as num).toInt();
    s.bankedStars = ((j['bk'] ?? 0) as num).toInt();
    s.charter = [for (final x in (j['ch'] as List? ?? const [])) x as String];
    s.termSeconds = ((j['ts'] ?? 0) as num).toDouble();
    s.bestTermSeconds = ((j['bt'] ?? 0) as num).toDouble();
    for (final h in (j['h'] as List? ?? const [])) {
      s.history.add(TermRecord.fromJson((h as Map).cast<String, dynamic>()));
    }
    return s;
  }
}
