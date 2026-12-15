import 'dart:convert';

/// The region (REWORK_PLAN 3.6): five cities, three stars each (finish / all goals / mastery challenge). Stars unlock
/// the next cities and feed the council. Pure logic: the engine reports results, this keeps the record.
///
/// Numbers live in `assets/config/region.json`. Strings: `regionCity_<id>_name`, `regionMastery_<cityId>_<masteryId>`,
/// `regionMilestone_<id>` (listed in docs/r4-r6-logic.md).

class RegionMastery {
  const RegionMastery({required this.id, required this.metric, required this.target});
  final String id;

  /// What the engine measures; the engine decides `masteryMet` with it (see doc).
  final String metric;
  final double target;
}

class RegionCityDef {
  const RegionCityDef({required this.id, required this.order, required this.unlockStars, required this.mastery});
  final String id;
  final int order;

  /// Total region stars needed to open this city (the previous city must also be finished).
  final int unlockStars;
  final RegionMastery mastery;

  String get nameKey => 'regionCity_${id}_name';
  String get masteryKey => 'regionMastery_${id}_${mastery.id}';
}

class RegionMilestone {
  const RegionMilestone({required this.id, required this.stars, required this.gems, required this.decor});
  final String id;
  final int stars;
  final int gems;
  final String decor;
}

class RegionConfig {
  RegionConfig._(this.cities, this.milestones, this.maxStarsPerCity, this.incomePctPerStar, this.incomeCapPct,
      this.masteryFromFinaleStars);

  factory RegionConfig.fromJson(Map<String, dynamic> j) {
    final cities = [
      for (final c in (j['cities'] as List))
        RegionCityDef(
          id: (c as Map<String, dynamic>)['id'] as String,
          order: (c['order'] as num).toInt(),
          unlockStars: (c['unlockStars'] as num).toInt(),
          mastery: RegionMastery(
            id: c['mastery']['id'] as String,
            metric: c['mastery']['metric'] as String,
            target: (c['mastery']['target'] as num).toDouble(),
          ),
        ),
    ]..sort((a, b) => a.order.compareTo(b.order));
    final ms = [
      for (final m in (j['milestones'] as List? ?? const []))
        RegionMilestone(
          id: (m as Map<String, dynamic>)['id'] as String,
          stars: (m['stars'] as num).toInt(),
          gems: (m['gems'] as num).toInt(),
          decor: m['decor'] as String,
        ),
    ]..sort((a, b) => a.stars.compareTo(b.stars));
    return RegionConfig._(
      cities,
      ms,
      (j['maxStarsPerCity'] as num?)?.toInt() ?? 3,
      ((j['regionIncomePctPerStar'] ?? 0.5) as num).toDouble(),
      ((j['regionIncomeCapPct'] ?? 15) as num).toDouble(),
      (j['legacy']?['masteryFromFinaleStars'] as num?)?.toInt() ?? 3,
    );
  }

  factory RegionConfig.fromString(String s) => RegionConfig.fromJson(json.decode(s) as Map<String, dynamic>);

  final List<RegionCityDef> cities;
  final List<RegionMilestone> milestones;
  final int maxStarsPerCity;
  final double incomePctPerStar;
  final double incomeCapPct;
  final int masteryFromFinaleStars;

  int get maxStars => cities.length * maxStarsPerCity;

  RegionCityDef? city(String id) {
    for (final c in cities) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// What the engine measured when a city ends or is replayed.
class CityResult {
  const CityResult({
    this.finished = false,
    this.goalsAll = false,
    this.masteryMet = false,
    this.finaleStars = 0,
    this.refIncomePerSec = 0,
    this.playSeconds = 0,
  });
  final bool finished;
  final bool goalsAll;
  final bool masteryMet;
  final int finaleStars;
  final double refIncomePerSec;
  final double playSeconds;
}

/// Saved record of one city. Flags only ever go from false to true.
class CityRecord {
  CityRecord();

  bool finished = false;
  bool goals = false;
  bool mastery = false;
  int bestFinaleStars = 0;
  double bestRefIncomePerSec = 0;
  double bestPlaySeconds = 0;

  int get stars => (finished ? 1 : 0) + (goals ? 1 : 0) + (mastery ? 1 : 0);

  Map<String, dynamic> toJson() => {
        'f': finished,
        'g': goals,
        'm': mastery,
        'fs': bestFinaleStars,
        'ri': bestRefIncomePerSec,
        'ps': bestPlaySeconds,
      };

  factory CityRecord.fromJson(Map<String, dynamic> j) {
    final r = CityRecord();
    r.finished = j['f'] == true;
    r.goals = j['g'] == true;
    r.mastery = j['m'] == true;
    r.bestFinaleStars = ((j['fs'] ?? 0) as num).toInt().clamp(0, 3);
    r.bestRefIncomePerSec = ((j['ri'] ?? 0) as num).toDouble();
    r.bestPlaySeconds = ((j['ps'] ?? 0) as num).toDouble();
    return r;
  }
}

class MilestoneReward {
  const MilestoneReward({required this.id, required this.gems, required this.decor});
  final String id;
  final int gems;
  final String decor;
}

class RegionState {
  RegionState();

  final Map<String, CityRecord> records = {};
  final Set<String> claimedMilestones = {};

  /// The city being played now (the engine holds that city's map). Starts in the first city.
  String activeCity = 'village';

  CityRecord recordOf(String id) => records[id] ?? CityRecord();

  int starsOf(String id) => records[id]?.stars ?? 0;

  int get totalStars => records.values.fold(0, (a, r) => a + r.stars);

  bool isFinished(String id) => records[id]?.finished ?? false;

  /// A city is open when the previous city is finished and the region has enough stars.
  bool isUnlocked(RegionConfig cfg, String id) {
    final c = cfg.city(id);
    if (c == null) return false;
    final idx = cfg.cities.indexOf(c);
    if (idx > 0 && !isFinished(cfg.cities[idx - 1].id)) return false;
    return totalStars >= c.unlockStars;
  }

  /// Stars still missing to open [id] (0 when the star condition is met; the previous city may still be unfinished).
  int starsMissing(RegionConfig cfg, String id) {
    final c = cfg.city(id);
    if (c == null) return 0;
    final m = c.unlockStars - totalStars;
    return m < 0 ? 0 : m;
  }

  /// True when the whole campaign is done (the last city finished): the new term may start.
  bool campaignDone(RegionConfig cfg) => cfg.cities.isNotEmpty && isFinished(cfg.cities.last.id);

  /// Switches the played city. Returns false (and changes nothing) when it is locked or unknown.
  bool setActive(RegionConfig cfg, String id) {
    if (!isUnlocked(cfg, id)) return false;
    activeCity = id;
    return true;
  }

  /// Folds a result into the record (flags and bests only improve) and returns the number of NEW stars.
  /// "goals" and "mastery" count only when the city is finished in this or an earlier run.
  int report(RegionConfig cfg, String id, CityResult r) {
    if (cfg.city(id) == null) return 0;
    final rec = records.putIfAbsent(id, CityRecord.new);
    final before = rec.stars;
    if (r.finished) rec.finished = true;
    if (rec.finished && r.goalsAll) rec.goals = true;
    if (rec.finished && r.masteryMet) rec.mastery = true;
    if (r.finaleStars > rec.bestFinaleStars) rec.bestFinaleStars = r.finaleStars.clamp(0, 3);
    if (r.refIncomePerSec > rec.bestRefIncomePerSec) rec.bestRefIncomePerSec = r.refIncomePerSec;
    if (r.finished && r.playSeconds > 0 && (rec.bestPlaySeconds == 0 || r.playSeconds < rec.bestPlaySeconds)) {
      rec.bestPlaySeconds = r.playSeconds;
    }
    return rec.stars - before;
  }

  /// Income bonus in percent for EVERY city: region stars times the per-star rate, boosted by the council key
  /// `region_income_pct` (percent of the base, e.g. 15 means +15 % of this bonus), capped.
  double incomePct(RegionConfig cfg, {double councilRegionPct = 0}) {
    final v = totalStars * cfg.incomePctPerStar * (1 + councilRegionPct / 100.0);
    return v > cfg.incomeCapPct ? cfg.incomeCapPct : v;
  }

  List<RegionMilestone> readyMilestones(RegionConfig cfg) => [
        for (final m in cfg.milestones)
          if (totalStars >= m.stars && !claimedMilestones.contains(m.id)) m,
      ];

  /// Claims one ready milestone; null when it is unknown, not reached or already claimed.
  MilestoneReward? claimMilestone(RegionConfig cfg, String id) {
    for (final m in readyMilestones(cfg)) {
      if (m.id == id) {
        claimedMilestones.add(id);
        return MilestoneReward(id: m.id, gems: m.gems, decor: m.decor);
      }
    }
    return null;
  }

  /// New term: returns the stars of this term (to bank in NewTermState) and clears records, active city and
  /// the milestones. Claimed milestone rewards stay with the player (decor lives in the collection).
  int resetForNewTerm() {
    final s = totalStars;
    records.clear();
    claimedMilestones.clear();
    activeCity = 'village';
    return s;
  }

  /// Published save -> region: every legacy stage below [stagesCompleted] becomes a finished city with its goals
  /// done (the old stage only ended when all of its quests were met); a 3-star finale on a city whose mastery
  /// is a finale rating becomes the mastery star. Never lowers anything. Returns the stars granted.
  int migrateLegacy(RegionConfig cfg, {required int stagesCompleted, List<int> finaleStars = const []}) {
    var granted = 0;
    for (var i = 0; i < stagesCompleted && i < cfg.cities.length; i++) {
      final c = cfg.cities[i];
      final fs = i < finaleStars.length ? finaleStars[i] : 0;
      granted += report(
        cfg,
        c.id,
        CityResult(
          finished: true,
          goalsAll: true,
          masteryMet: c.mastery.metric == 'finale_stars' && fs >= cfg.masteryFromFinaleStars,
          finaleStars: fs,
        ),
      );
    }
    final next = stagesCompleted < cfg.cities.length ? stagesCompleted : cfg.cities.length - 1;
    if (next >= 0 && next < cfg.cities.length) activeCity = cfg.cities[next].id;
    return granted;
  }

  Map<String, dynamic> toJson() => {
        'rec': {for (final e in records.entries) e.key: e.value.toJson()},
        'ms': claimedMilestones.toList()..sort(),
        'act': activeCity,
      };

  factory RegionState.fromJson(Map<String, dynamic>? j) {
    final s = RegionState();
    if (j == null) return s;
    for (final e in ((j['rec'] as Map?) ?? {}).entries) {
      s.records[e.key as String] = CityRecord.fromJson((e.value as Map).cast<String, dynamic>());
    }
    for (final m in ((j['ms'] as List?) ?? const [])) {
      s.claimedMilestones.add(m as String);
    }
    s.activeCity = (j['act'] as String?) ?? 'village';
    return s;
  }
}
