import 'dart:convert';

/// Long-term landmark projects (REWORK_PLAN 3.6 collections). A landmark is built in 3 to 5 stages; each stage costs
/// a lot (hours of the current income plus gems for the later ones) and then takes some play time to build. Every
/// finished stage adds a REGION-WIDE bonus. Landmarks belong to the player, not to one city, and survive new terms.
/// Pure logic: the caller passes time as `dt` and checks/pays money itself.
///
/// Numbers live in `assets/config/landmarks.json`. Strings: `landmark_<id>_name`, `landmark_<id>_aura`.

class LandmarkStage {
  const LandmarkStage({required this.coinHours, required this.gems, required this.workSeconds});

  /// Price in HOURS of the current city's income (the engine converts: coins = coinHours * 3600 * incomePerSec),
  /// so the cost stays meaningful in every city.
  final double coinHours;
  final int gems;

  /// Build time in play seconds (only counted while the game ticks).
  final int workSeconds;
}

class LandmarkDef {
  const LandmarkDef({
    required this.id,
    required this.unlockStars,
    required this.halo,
    required this.stages,
    required this.effects,
  });
  final String id;

  /// Earned stars (NewTermState.earnedStars) needed to start the first stage.
  final int unlockStars;

  /// Halo colour as RRGGBB, unique per landmark.
  final String halo;
  final List<LandmarkStage> stages;

  /// Effect key -> value added per FINISHED stage.
  final Map<String, double> effects;

  int get stageCount => stages.length;
  String get nameKey => 'landmark_${id}_name';
  String get auraKey => 'landmark_${id}_aura';
}

class StageQuote {
  const StageQuote({required this.coinHours, required this.gems});
  final double coinHours;
  final int gems;
}

enum LandmarkStatus { locked, available, building, complete }

enum StartCheck { ok, unknown, locked, complete, alreadyBuilding, tooManyBuilding }

/// A stage that finished during [LandmarkState.tick].
class StageDone {
  const StageDone(this.id, this.stage, this.complete);
  final String id;

  /// 1-based number of the stage just finished.
  final int stage;
  final bool complete;
}

class LandmarkConfig {
  LandmarkConfig._(this.landmarks, this.maxParallel, this.speedupGemsPerMinute, this.effectCaps,
      {this.adMinStageSeconds = 600, this.adCutSeconds = 300});

  factory LandmarkConfig.fromJson(Map<String, dynamic> j) {
    final list = [
      for (final l in (j['landmarks'] as List))
        LandmarkDef(
          id: (l as Map<String, dynamic>)['id'] as String,
          unlockStars: (l['unlockStars'] as num).toInt(),
          halo: l['halo'] as String,
          stages: [
            for (final s in (l['stages'] as List))
              LandmarkStage(
                coinHours: ((s as Map<String, dynamic>)['coinHours'] as num).toDouble(),
                gems: (s['gems'] as num).toInt(),
                workSeconds: (s['workSeconds'] as num).toInt(),
              ),
          ],
          effects: {for (final e in (l['effects'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble()},
        ),
    ];
    return LandmarkConfig._(
      {for (final l in list) l.id: l},
      ((j['maxParallel'] ?? 2) as num).toInt(),
      ((j['speedupGemsPerMinute'] ?? 1) as num).toInt(),
      {for (final e in ((j['effectCaps'] as Map<String, dynamic>?) ?? {}).entries) e.key: (e.value as num).toDouble()},
      adMinStageSeconds: ((j['adSpeedup']?['minStageSeconds'] ?? 600) as num).toInt(),
      adCutSeconds: ((j['adSpeedup']?['cutSeconds'] ?? 300) as num).toInt(),
    );
  }

  factory LandmarkConfig.fromString(String s) => LandmarkConfig.fromJson(json.decode(s) as Map<String, dynamic>);

  final Map<String, LandmarkDef> landmarks;
  final int maxParallel;
  final int speedupGemsPerMinute;
  final Map<String, double> effectCaps;

  /// The rewarded speed-up: stages of at least [adMinStageSeconds] lose [adCutSeconds] per ad (no cap per stage).
  final int adMinStageSeconds, adCutSeconds;
}

class LandmarkProject {
  /// Finished stages (0..stageCount).
  int stagesDone = 0;

  /// True while the next stage is under construction.
  bool building = false;
  double remainingSec = 0;
}

class LandmarkState {
  LandmarkState();

  final Map<String, LandmarkProject> projects = {};

  LandmarkProject _p(String id) => projects.putIfAbsent(id, LandmarkProject.new);

  int stagesDone(String id) => projects[id]?.stagesDone ?? 0;

  int get buildingCount => projects.values.where((p) => p.building).length;

  int completeCount(LandmarkConfig cfg) =>
      cfg.landmarks.values.where((d) => stagesDone(d.id) >= d.stageCount).length;

  LandmarkStatus status(LandmarkConfig cfg, String id, {required int earnedStars}) {
    final d = cfg.landmarks[id];
    if (d == null) return LandmarkStatus.locked;
    final p = projects[id];
    if ((p?.stagesDone ?? 0) >= d.stageCount) return LandmarkStatus.complete;
    if (p?.building ?? false) return LandmarkStatus.building;
    return earnedStars >= d.unlockStars ? LandmarkStatus.available : LandmarkStatus.locked;
  }

  /// Price of the next stage with the council discount ([discountPct], key `landmark_discount_pct`, plus the
  /// landmark bonus of the same key from [effect]). Null when there is no next stage.
  StageQuote? quote(LandmarkConfig cfg, String id, {double discountPct = 0}) {
    final d = cfg.landmarks[id];
    if (d == null) return null;
    final done = stagesDone(id);
    if (done >= d.stageCount) return null;
    final s = d.stages[done];
    final f = 1.0 - (discountPct.clamp(0, 50)) / 100.0;
    return StageQuote(coinHours: (s.coinHours * f * 100).round() / 100.0, gems: (s.gems * f).round());
  }

  StartCheck canStart(LandmarkConfig cfg, String id, {required int earnedStars}) {
    final d = cfg.landmarks[id];
    if (d == null) return StartCheck.unknown;
    if (stagesDone(id) >= d.stageCount) return StartCheck.complete;
    if (projects[id]?.building ?? false) return StartCheck.alreadyBuilding;
    if (earnedStars < d.unlockStars) return StartCheck.locked;
    if (buildingCount >= cfg.maxParallel) return StartCheck.tooManyBuilding;
    return StartCheck.ok;
  }

  /// Begins the next stage. The caller has ALREADY checked and taken the price from [quote]. Returns the check
  /// result; nothing changes unless it is [StartCheck.ok].
  StartCheck start(LandmarkConfig cfg, String id, {required int earnedStars}) {
    final r = canStart(cfg, id, earnedStars: earnedStars);
    if (r != StartCheck.ok) return r;
    final p = _p(id);
    p.building = true;
    p.remainingSec = cfg.landmarks[id]!.stages[p.stagesDone].workSeconds.toDouble();
    return r;
  }

  /// Advances every construction by [dt] seconds of play. Returns the stages that finished.
  List<StageDone> tick(LandmarkConfig cfg, double dt) {
    final done = <StageDone>[];
    if (dt <= 0) return done;
    for (final e in projects.entries) {
      final p = e.value;
      if (!p.building) continue;
      p.remainingSec -= dt;
      if (p.remainingSec <= 0) {
        p.building = false;
        p.remainingSec = 0;
        p.stagesDone++;
        final d = cfg.landmarks[e.key];
        done.add(StageDone(e.key, p.stagesDone, d != null && p.stagesDone >= d.stageCount));
      }
    }
    return done;
  }

  /// Gems to finish the current construction now (1 gem per started minute by default); null when not building.
  int? speedUpCost(LandmarkConfig cfg, String id) {
    final p = projects[id];
    if (p == null || !p.building) return null;
    final minutes = (p.remainingSec / 60).ceil();
    return (minutes < 1 ? 1 : minutes) * cfg.speedupGemsPerMinute;
  }

  /// Finishes the current construction (the caller took the gems). Returns the finished stage or null.
  StageDone? finishNow(LandmarkConfig cfg, String id) {
    final p = projects[id];
    if (p == null || !p.building) return null;
    p.building = false;
    p.remainingSec = 0;
    p.stagesDone++;
    final d = cfg.landmarks[id];
    return StageDone(id, p.stagesDone, d != null && p.stagesDone >= d.stageCount);
  }

  /// Region-wide total of an effect key over all finished stages, clamped to the config cap.
  double effect(LandmarkConfig cfg, String key) {
    var sum = 0.0;
    for (final d in cfg.landmarks.values) {
      final v = d.effects[key];
      if (v != null) sum += v * stagesDone(d.id);
    }
    final cap = cfg.effectCaps[key];
    return cap != null && sum > cap ? cap : sum;
  }

  Map<String, dynamic> toJson() => {
        for (final e in projects.entries)
          if (e.value.stagesDone > 0 || e.value.building)
            e.key: {'s': e.value.stagesDone, 'b': e.value.building, 'r': e.value.remainingSec},
      };

  factory LandmarkState.fromJson(Map<String, dynamic>? j) {
    final s = LandmarkState();
    if (j == null) return s;
    for (final e in j.entries) {
      final m = (e.value as Map).cast<String, dynamic>();
      final p = LandmarkProject()
        ..stagesDone = ((m['s'] ?? 0) as num).toInt()
        ..building = m['b'] == true
        ..remainingSec = ((m['r'] ?? 0) as num).toDouble();
      s.projects[e.key] = p;
    }
    return s;
  }

  /// Drops unknown landmarks and clamps stage counts after a config change (call once after load).
  void sanitize(LandmarkConfig cfg) {
    projects.removeWhere((k, v) => !cfg.landmarks.containsKey(k));
    for (final e in projects.entries) {
      final n = cfg.landmarks[e.key]!.stageCount;
      if (e.value.stagesDone >= n) {
        e.value.stagesDone = n;
        e.value.building = false;
      }
      if (e.value.stagesDone < 0) e.value.stagesDone = 0;
      if (e.value.remainingSec < 0) e.value.remainingSec = 0;
    }
  }
}
