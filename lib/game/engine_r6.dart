part of 'engine.dart';

// R6 "no end" systems of the engine: daily / weekly challenges, landmarks and the new term. A part file so the
// work stays apart from the core engine; extension members reach the engine's private state.

/// What a claim paid, for the result dialog.
class AppliedReward {
  const AppliedReward({required this.kind, required this.amount, this.coins = 0, this.decor = ''});

  /// `gems`, `coin_hours` or `decor`.
  final String kind;

  /// Gems, or hours of income (`coin_hours`).
  final int amount;

  /// Coins paid for a `coin_hours` reward.
  final double coins;
  final String decor;
}

/// Where the weekly sprint stands, for the challenges view.
class SprintView {
  const SprintView({
    required this.templateId,
    required this.metric,
    required this.target,
    required this.current,
    required this.elapsed,
    required this.limit,
    required this.running,
    required this.stars,
    required this.bestStars,
    required this.starSeconds,
  });
  final String templateId;
  final String metric;
  final double target;
  final double current;
  final double elapsed;
  final int limit;
  final bool running;

  /// Stars of the run that just ended (0 when not won) / best this week.
  final int stars;
  final int bestStars;
  final List<int> starSeconds;
}

extension GameEngineChallenges on GameEngine {
  ChallengeConfig? get _chCfg => cfg.challengesCfg;

  bool get challengesEnabled => _chCfg != null;

  /// City index 1..5 plus the completed terms (capped by the config at +400 %).
  int get challengeTier => s.stage + 1 + math.min(termsCompleted, 3);

  List<DailyChallenge> get dailyChallenges => s.challenges.daily;

  /// Daily challenges that are finished and wait for a claim (the dot on the City button and the goal chip).
  int get challengesClaimable => challengesEnabled ? s.challenges.daily.where((c) => c.done && !c.claimed).length : 0;

  /// Rolls the daily / weekly challenges to [now]'s date (call at start and on app resume).
  bool refreshChallenges([DateTime? now]) {
    final cc = _chCfg;
    if (cc == null) return false;
    if (s.challengeSeed == 0) s.challengeSeed = rng.nextInt(0x7FFFFFFE) + 1;
    final d = now ?? DateTime.now();
    final changed = s.challenges.refresh(
      cc,
      dayNumber: dayNumberOf(d.year, d.month, d.day),
      seed: s.challengeSeed,
      tier: challengeTier,
      extraSlots: mayorPerks.extraDailySlots,
    );
    if (changed) {
      final w = s.sprint;
      if (w != null && w.week != s.challenges.weekly?.weekNumber) s.sprint = null;
      _mark();
      _notify();
    }
    return changed;
  }

  void _chReport(String metric, double amount) {
    final cc = _chCfg;
    if (cc == null || amount <= 0) return;
    s.challenges.report(cc, metric, amount);
  }

  /// Feeds the game events into the challenge metrics (called by [GameEngine._emit]).
  void _metaOnEvent(GameEvent e) {
    if (_chCfg == null) return;
    if (e is BubbleCollected) {
      _chReport('bubble_collected', 1);
    } else if (e is QuestClaimed) {
      _chReport('goal_done', 1);
    } else if (e is ProblemSolved) {
      if (e.byMayor) _chReport('alert_cleared', 1);
    } else if (e is IncidentHandled) {
      _chReport('incident_fixed', 1);
    } else if (e is CrewDispatched) {
      _chReport('crew_dispatched', 1);
    }
  }

  /// Metrics of a construction the player just paid for (called by startBuild / startUpgrade / moveBuilding).
  void _metaBuilt(String kind, int parcel, String type, {Placement? preview}) {
    if (kind == 'place' && preview != null && preview.good) s.ret.adjacencyBonuses++;
    if (_chCfg == null) return;
    switch (kind) {
      case 'place':
        _chReport('building_placed', 1);
        final t = _city.cfg?.type(type);
        if (t != null && CityNeed.services.contains(t.need)) _chReport('service_built', 1);
        if (preview != null && preview.good) _chReport('good_adjacency_made', 1);
      case 'upgrade':
        _chReport('building_upgraded', 1);
      case 'move':
        _chReport('building_moved', 1);
    }
  }

  /// Metrics of an answered citizen request.
  void _metaRequestAnswered(bool good) {
    _chReport('request_answered', 1);
    if (good) _chReport('request_good_choice', 1);
  }

  /// The one-second meta step: play minutes, satisfaction, income hours, the weekly sprint.
  void _metaTick(double dt) {
    s.newTerm.addPlay(dt);
    _retTick(dt);
    _tickLandmarks(dt);
    final cc = _chCfg;
    if (cc == null) return;
    _chReport('play_minutes', dt / 60);
    s.metaAccum += dt;
    if (s.metaAccum < 1) return;
    final step = s.metaAccum;
    s.metaAccum = 0;
    _chReport('satisfaction_reached', satisfaction);
    final inc = incomePerSecond * 3600;
    if (s.metaLastEarned > 0 && inc > 0) {
      final d = s.totalEarned - s.metaLastEarned;
      if (d > 0) _chReport('income_hours_earned', d / inc);
    }
    s.metaLastEarned = s.totalEarned;
    _tickSprint(cc, step);
  }

  /// The streak bonus waiting to be claimed (3 or 7 days in a row), or null.
  Reward? get streakBonusReady {
    final cc = _chCfg;
    if (cc == null) return null;
    final c = s.challenges;
    final r = cc.streakBonus[c.streak];
    if (r == null || c.streakBonusesPaid.contains(c.streak) || c.lastCompleteDay != c.lastDay) return null;
    return r;
  }

  /// Claims finished daily challenge [index]. [doubled] = the player watched the ad that doubles it (the dialog shows the
  /// doubled amount before the ad). Null when nothing could be claimed.
  AppliedReward? claimDailyChallenge(int index, {bool doubled = false}) {
    final cc = _chCfg;
    if (cc == null) return null;
    final r = s.challenges.claimDaily(cc, index, rewardPct: metaEffect('challenge_reward_pct'));
    if (r == null) return null;
    if (doubled) ledger.recordAd('challengeDouble');
    return _payReward(r, doubled ? 2 : 1);
  }

  /// The streak bonus of the day (3 and 7 days in a row), once per milestone.
  AppliedReward? claimChallengeStreak() {
    final cc = _chCfg;
    if (cc == null) return null;
    final r = s.challenges.claimStreakBonus(cc);
    return r == null ? null : _payReward(r, 1);
  }

  /// What claiming daily [index] would pay now (with the council bonus), for the "x2" label shown before the ad.
  AppliedReward? previewDailyReward(int index, {int mult = 1}) {
    final cc = _chCfg;
    if (cc == null || index < 0 || index >= s.challenges.daily.length) return null;
    final c = s.challenges.daily[index];
    final amount = math.max(1, (c.reward.amount * (1 + metaEffect('challenge_reward_pct') / 100)).round()) * mult;
    return AppliedReward(
      kind: c.reward.kind,
      amount: amount,
      coins: c.reward.kind == 'coin_hours' ? amount * 3600 * incomePerSecond : 0,
    );
  }

  AppliedReward _payReward(Reward r, int mult) {
    final amount = r.amount * mult;
    switch (r.kind) {
      case 'gems':
        addGems(amount);
        _mark();
        return AppliedReward(kind: 'gems', amount: amount);
      case 'coin_hours':
        final coins = amount * 3600 * incomePerSecond;
        grant(coins, 'challenge');
        _mark();
        return AppliedReward(kind: 'coin_hours', amount: amount, coins: coins);
      default:
        if (r.id.isNotEmpty) s.decor.add(r.id);
        _mark();
        _notify();
        return AppliedReward(kind: 'decor', amount: amount, decor: r.id);
    }
  }

  // ---- weekly sprint -------------------------------------------------------------------------

  WeeklyChallenge? get weeklyChallenge => s.challenges.weekly;

  WeeklyTemplate? get weeklyTemplate {
    final w = s.challenges.weekly;
    return w == null ? null : _chCfg?.weeklyTemplate(w.templateId);
  }

  /// The metric of the weekly goal measured in the current city.
  double sprintMetric(String metric) {
    switch (metric) {
      case 'population':
        return population.toDouble();
      case 'happiness':
        return satisfaction;
      case 'income_per_sec':
        return incomePerSecond;
      case 'service_coverage_pct':
        final ids = CityNeed.services;
        var sum = 0.0;
        for (final id in ids) {
          sum += cityIndicator(id);
        }
        return ids.isEmpty ? 0 : sum / ids.length;
      case 'good_adjacency_count':
        final adj = _city.enabled ? _city.d.adj : null;
        if (adj == null) return 0;
        var n = 0;
        for (var i = 0; i < adj.score.length && i < s.city.parcels.length; i++) {
          if (s.city.parcels[i].level > 0 && adj.score[i] > 0.5) n++;
        }
        return n.toDouble();
    }
    return 0;
  }

  /// Can a weekly sprint start now? (a template exists, none is running, the sprint of this week was not won with 3 stars)
  bool get canStartSprint {
    final w = s.challenges.weekly;
    final cc = _chCfg;
    if (w == null || cc == null || !_city.enabled) return false;
    if (s.sprint != null && s.sprint!.running) return false;
    final t = cc.weeklyTemplate(w.templateId);
    return t != null && cc.sprint.containsKey(t.goalMetric) && w.bestStars < 3;
  }

  /// Starts this week's sprint in the current city. False when it cannot start.
  bool startSprint() {
    if (!canStartSprint) return false;
    final cc = _chCfg!;
    final w = s.challenges.weekly!;
    final t = cc.weeklyTemplate(w.templateId)!;
    final start = sprintMetric(t.goalMetric);
    s.sprint = WeeklySprint(
      week: w.weekNumber,
      metric: t.goalMetric,
      start: start,
      target: cc.sprint[t.goalMetric]!.targetFor(t.goalMetric, start),
      limitSeconds: t.timeLimitSec,
    );
    _mark();
    _notify();
    return true;
  }

  /// Drops the running sprint without a result.
  void abandonSprint() {
    if (s.sprint == null) return;
    s.sprint = null;
    _mark();
    _notify();
  }

  /// Payout of the sprint that just ended, for the result dialog (cleared by [takeSprintResult]).
  WeeklyPayout? get lastSprintPayout => _lastSprintPayout;

  void _tickSprint(ChallengeConfig cc, double step) {
    final sp = s.sprint;
    if (sp == null || !sp.running) return;
    sp.elapsed += step;
    final cur = sprintMetric(sp.metric);
    if (cur >= sp.target) {
      sp.won = true;
      s.ret.weeklyWins++;
      _lastSprintPayout = s.challenges.submitWeekly(cc, goalMet: true, seconds: sp.elapsed.ceil());
      final p = _lastSprintPayout;
      if (p != null) {
        if (p.gems > 0) addGems(p.gems);
        if (p.decor.isNotEmpty) s.decor.add(p.decor);
      }
      _mark();
      _notify();
    } else if (sp.elapsed >= sp.limitSeconds) {
      sp.won = false;
      s.challenges.submitWeekly(cc, goalMet: false, seconds: sp.limitSeconds);
      _lastSprintPayout = null;
      _mark();
      _notify();
    }
  }

  /// View of the sprint (running or just ended) or of the template when none runs; null without a weekly.
  SprintView? get sprintView {
    final w = s.challenges.weekly;
    final t = weeklyTemplate;
    if (w == null || t == null) return null;
    final sp = s.sprint;
    final cc = _chCfg!;
    if (sp == null) {
      return SprintView(
        templateId: t.id,
        metric: t.goalMetric,
        target: 0,
        current: sprintMetric(t.goalMetric),
        elapsed: 0,
        limit: t.timeLimitSec,
        running: false,
        stars: 0,
        bestStars: w.bestStars,
        starSeconds: t.starSeconds,
      );
    }
    return SprintView(
      templateId: t.id,
      metric: sp.metric,
      target: sp.target,
      current: sprintMetric(sp.metric),
      elapsed: sp.elapsed,
      limit: sp.limitSeconds,
      running: sp.running,
      stars: sp.won == true ? ChallengeState.weeklyStars(t, goalMet: true, seconds: sp.elapsed.ceil()) : 0,
      bestStars: math.max(w.bestStars, 0),
      starSeconds: cc.weeklyTemplate(w.templateId)?.starSeconds ?? t.starSeconds,
    );
  }

  /// Clears the finished sprint after the player saw its result.
  void dismissSprint() {
    final sp = s.sprint;
    if (sp == null || sp.running) return;
    s.sprint = null;
    _lastSprintPayout = null;
    _mark();
    _notify();
  }
}

// ---- landmarks (REWORK_PLAN 3.6 collections) ----------------------------------------------------

enum LandmarkBuy { ok, unknown, locked, complete, busy, tooMany, noCoins, noGems }

/// What starting the next stage of a landmark costs right now.
class LandmarkOffer {
  const LandmarkOffer({required this.coins, required this.gems, required this.workSeconds, required this.stage, required this.stages});
  final double coins;
  final int gems;
  final int workSeconds;

  /// 1-based number of the stage to build and the total.
  final int stage;
  final int stages;
}

extension GameEngineLandmarks on GameEngine {
  LandmarkConfig? get _lmCfg => cfg.landmarksCfg;

  bool get landmarksEnabled => _lmCfg != null;

  List<LandmarkDef> get landmarkDefs => _lmCfg == null ? const [] : _lmCfg!.landmarks.values.toList();

  LandmarkStatus landmarkStatus(String id) =>
      _lmCfg == null ? LandmarkStatus.locked : s.landmarks.status(_lmCfg!, id, earnedStars: earnedStars);

  int landmarkStagesDone(String id) => s.landmarks.stagesDone(id);

  /// Stars still missing to open [id] (0 when open).
  int landmarkStarsMissing(String id) {
    final d = _lmCfg?.landmarks[id];
    return d == null ? 0 : math.max(0, d.unlockStars - earnedStars);
  }

  /// Seconds left on the stage under construction (0 when none).
  double landmarkRemaining(String id) => s.landmarks.projects[id]?.building == true ? s.landmarks.projects[id]!.remainingSec : 0;

  /// Price of the next stage (coins = hours of the nominal income, the council / landmark discount applied).
  LandmarkOffer? landmarkOffer(String id) {
    final lc = _lmCfg;
    final d = lc?.landmarks[id];
    if (lc == null || d == null) return null;
    final q = s.landmarks.quote(lc, id, discountPct: metaEffect('landmark_discount_pct'));
    if (q == null) return null;
    final done = s.landmarks.stagesDone(id);
    return LandmarkOffer(
      coins: q.coinHours * 3600 * _nominal,
      gems: q.gems,
      workSeconds: d.stages[done].workSeconds,
      stage: done + 1,
      stages: d.stageCount,
    );
  }

  /// Takes the price and starts the next stage of [id]. Mutates nothing unless the result is [LandmarkBuy.ok];
  /// an unaffordable price emits [CannotAfford] (the low-money help) like every other purchase.
  LandmarkBuy startLandmark(String id) {
    final lc = _lmCfg;
    if (lc == null) return LandmarkBuy.unknown;
    final check = s.landmarks.canStart(lc, id, earnedStars: earnedStars);
    switch (check) {
      case StartCheck.unknown:
        return LandmarkBuy.unknown;
      case StartCheck.locked:
        return LandmarkBuy.locked;
      case StartCheck.complete:
        return LandmarkBuy.complete;
      case StartCheck.alreadyBuilding:
        return LandmarkBuy.busy;
      case StartCheck.tooManyBuilding:
        return LandmarkBuy.tooMany;
      case StartCheck.ok:
        break;
    }
    final offer = landmarkOffer(id)!;
    if (s.gems < offer.gems) return LandmarkBuy.noGems;
    if (!_pay(offer.coins, () => startLandmark(id) == LandmarkBuy.ok)) return LandmarkBuy.noCoins;
    if (offer.gems > 0) s.gems -= offer.gems;
    s.landmarks.start(lc, id, earnedStars: earnedStars);
    s.landmarkAdUses.remove(id);
    _mark();
    _notify();
    return LandmarkBuy.ok;
  }

  void _tickLandmarks(double dt) {
    final lc = _lmCfg;
    if (lc == null) return;
    var any = false;
    for (final p in s.landmarks.projects.values) {
      if (p.building) any = true;
    }
    if (!any) return;
    for (final d in s.landmarks.tick(lc, dt)) {
      _landmarkFinished(d);
    }
  }

  void _landmarkFinished(StageDone d) {
    s.landmarkAdUses.remove(d.id);
    _emit(LandmarkStageDone(d.id, d.stage, d.complete));
    _cityChanged();
    _mark();
  }

  /// Gems that finish the stage under construction now (null when [id] is not building).
  int? landmarkSpeedUpGems(String id) => _lmCfg == null ? null : s.landmarks.speedUpCost(_lmCfg!, id);

  /// Finishes the stage now for gems. False when not building or too few gems.
  bool speedUpLandmarkWithGems(String id) {
    final lc = _lmCfg;
    final cost = landmarkSpeedUpGems(id);
    if (lc == null || cost == null || !spendGems(cost)) return false;
    final d = s.landmarks.finishNow(lc, id);
    if (d == null) return false;
    _landmarkFinished(d);
    _notify();
    return true;
  }

  /// A rewarded speed-up is offered for a LONG stage under construction.
  bool landmarkAdSpeedUpOffered(String id) {
    final lc = _lmCfg;
    final d = lc?.landmarks[id];
    final p = s.landmarks.projects[id];
    if (lc == null || d == null || p == null || !p.building) return false;
    if (d.stages[p.stagesDone].workSeconds < lc.adMinStageSeconds) return false;
    return p.remainingSec > 0; // no cap per stage (owner order 2026-12-12)
  }

  /// Seconds one rewarded speed-up takes off (written on the button before the ad).
  int get landmarkAdCutSeconds => _lmCfg?.adCutSeconds ?? 0;

  /// Applies a watched speed-up ad: cuts [landmarkAdCutSeconds] off the remaining time (may finish the stage).
  bool applyLandmarkAdSpeedUp(String id) {
    final lc = _lmCfg;
    if (lc == null || !landmarkAdSpeedUpOffered(id)) return false;
    s.landmarkAdUses[id] = (s.landmarkAdUses[id] ?? 0) + 1;
    ledger.recordAd('landmarkSpeedUp');
    final p = s.landmarks.projects[id]!;
    p.remainingSec = math.max(0, p.remainingSec - lc.adCutSeconds);
    if (p.remainingSec <= 0) {
      final d = s.landmarks.finishNow(lc, id);
      if (d != null) _landmarkFinished(d);
    }
    _mark();
    _notify();
    return true;
  }
}

// ---- the new term (REWORK_PLAN 3.6: the campaign can be played again, forever) ----------------

/// What a new term would give, for the summary screen.
class NewTermPreview {
  const NewTermPreview({
    required this.regionStars,
    required this.completionStars,
    required this.permanentBefore,
    required this.permanentAfter,
    required this.slots,
    required this.charterRewardPct,
    required this.termsCompleted,
  });

  /// Stars of this term that move to the bank, and the completion stars added to them.
  final int regionStars;
  final int completionStars;
  int get totalStars => regionStars + completionStars;

  /// Permanent income bonus in percent now and after this term.
  final double permanentBefore;
  final double permanentAfter;
  final int slots;
  final double charterRewardPct;
  final int termsCompleted;
}

extension GameEngineTerm on GameEngine {
  NewTermConfig? get _ntCfg => cfg.newTermCfg;

  bool get newTermEnabled => _ntCfg != null;

  /// How many charter conditions the player may pick (1 base, more with the council).
  int get charterSlots => _ntCfg?.slots(metaEffect('charter_slots')) ?? 0;

  /// Every city the build can play is finished: the new term may start. Cities beyond [EconomyConfig.stageCount] are
  /// not counted (they are not playable yet), so a campaign of fewer cities still ends.
  bool get playableCampaignDone {
    final cs = cfg.regionCfg.cities;
    final n = math.min(cs.length, cfg.stageCount);
    if (n == 0) return false;
    for (var i = 0; i < n; i++) {
      if (!s.region.isFinished(cs[i].id)) return false;
    }
    return true;
  }

  bool get canStartNewTerm => newTermEnabled && playableCampaignDone;

  CharterCheck checkCharter(List<String> ids) => _ntCfg?.checkCharter(ids, charterSlots) ?? CharterCheck.unknown;

  NewTermPreview? newTermPreview(List<String> charter) {
    final nt = _ntCfg;
    if (nt == null) return null;
    final n = s.newTerm;
    final stars = nt.completionStars(
      regionStars: s.region.totalStars,
      termsCompleted: n.termsCompleted,
      charter: n.charter,
      councilStarBonusPct: metaEffect('term_star_bonus_pct'),
    );
    return NewTermPreview(
      regionStars: s.region.totalStars,
      completionStars: stars,
      permanentBefore: nt.permanentIncomePct(n.termsCompleted),
      permanentAfter: nt.permanentIncomePct(n.termsCompleted + 1),
      slots: charterSlots,
      charterRewardPct: nt.charterRewardPct(n.charter),
      termsCompleted: n.termsCompleted,
    );
  }

  /// Ends the campaign, banks the stars and starts it again from the first city under [charter]. Returns null and
  /// changes nothing when the campaign is not done or the charter is not valid. What is kept and what resets is
  /// listed in new_term.json (`keeps`, `resets`).
  TermTransition? startNewTerm(List<String> charter) {
    final nt = _ntCfg;
    if (nt == null || !canStartNewTerm) return null;
    _reportCity();
    final tr = s.newTerm.completeAndStartNext(
      cfg: nt,
      rcfg: cfg.regionCfg,
      region: s.region,
      nextCharter: charter,
      slots: charterSlots,
      councilStarBonusPct: metaEffect('term_star_bonus_pct'),
      campaignDone: true,
    );
    if (tr == null) return null;
    // the city side resets; council, banked stars, gems, decor, landmarks, achievements and lifetime stats stay
    for (var i = 0; i < s.finaleStars.length; i++) {
      s.finaleStars[i] = 0;
    }
    s.reqSeen.clear();
    s.reqPending = null;
    s.reqDue.clear();
    s.reqTimer = 0;
    s.reqBoostPct = 0;
    s.reqBoostLeft = 0;
    s.reqAnswered = 0;
    s.sprint = null;
    s.metaLastEarned = 0;
    s.gameCompleted = false;
    s.stageReady = false;
    startStage(0);
    _emit(NewTermStarted(tr.newTermIndex, tr.completionStars));
    _mark();
    _notify();
    return tr;
  }
}

// ---- council seats: district managers and decor spots (R6 item 5) --------------------------------

extension GameEngineSeats on GameEngine {
  /// Districts that can host a manager at once (council `svc_districts`).
  int get districtManagerSlots => metaEffect('district_manager_slots').floor();

  /// The manager seated in [district] (null = none).
  String? districtManagerOf(String district) => s.districtMgr[district];

  /// Managers seated now that count against the slots (a district the city no longer owns does not count).
  int get districtManagersSeated => s.districtMgr.keys.where((d) => hasCity && s.city.owns(d)).length;

  /// Seats [managerId] in [district] (null empties the seat). False when the district is not owned, the manager is
  /// unknown, or every seat is taken. A manager sits in one district only: seating him elsewhere moves him.
  bool seatDistrictManager(String district, String? managerId) {
    if (!hasCity || !s.city.owns(district)) return false;
    if (managerId == null) {
      final had = s.districtMgr.remove(district) != null;
      if (had) _districtChanged();
      return had;
    }
    if (!cfg.managers.managers.any((m) => m.id == managerId)) return false;
    final moving = s.districtMgr.entries.where((e) => e.value == managerId).map((e) => e.key).toList();
    final seatedHere = s.districtMgr.containsKey(district);
    final after = districtManagersSeated - moving.length + (seatedHere && !moving.contains(district) ? 0 : 1);
    if (after > districtManagerSlots) return false;
    for (final d in moving) {
      s.districtMgr.remove(d);
    }
    s.districtMgr[district] = managerId;
    _districtChanged();
    return true;
  }

  void _districtChanged() {
    refreshCity();
    _mark();
    _notify();
  }

  /// Output boost of [district] from its manager (0 when none, or when more are seated than the council allows).
  double _districtBoost(String district) {
    final id = s.districtMgr[district];
    if (id == null) return 0.0;
    var rank = 0;
    for (final e in s.districtMgr.entries) {
      if (e.key == district) break;
      rank++;
    }
    if (rank >= districtManagerSlots) return 0.0;
    return managerBoostFor(id);
  }

  // ---- decor spots

  /// Spots for the collection: the base ones plus the council's `decor_slots`.
  int get decorSpots => (cfg.challengesCfg?.decorBaseSlots ?? 0) + metaEffect('decor_slots').floor();

  /// Shows or hides [id] (owned pieces only). False when it is not owned or every spot is used.
  bool toggleDecor(String id) {
    if (!s.decor.contains(id)) return false;
    if (s.decorShown.remove(id)) {
      _mark();
      _notify();
      return true;
    }
    if (s.decorShown.length >= decorSpots) return false;
    s.decorShown.add(id);
    _mark();
    _notify();
    return true;
  }
}

// ---- finale replay: the optional retry bonus (rewarded ad) ------------------------------------------

extension GameEngineRetry on GameEngine {
  /// Extra preparation picks the bonus gives (economy.json `play.finale.retryBonusPicks`).
  int get retryBonusPicks => cfg.play?.finale.retryBonusPicks ?? 0;

  /// The replay can be started with the bonus and it is not taken yet: the hub may show the rewarded offer.
  bool get retryBonusOffered => canReplayFinale && retryBonusPicks > 0 && _disaster.pendingExtraPicks == 0;

  /// The bonus was earned and waits for the replay.
  bool get retryBonusReady => _disaster.pendingExtraPicks > 0;

  /// Pays the rewarded ad of the retry bonus (call once after it was watched); the next replay has the extra picks.
  bool applyRetryBonus() {
    if (!retryBonusOffered) return false;
    _disaster.pendingExtraPicks = retryBonusPicks;
    _notify();
    return true;
  }
}
