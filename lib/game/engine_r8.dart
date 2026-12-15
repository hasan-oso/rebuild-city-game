part of 'engine.dart';

// R8 retention systems of the engine (docs/r8-retention.md): the mayor calendar, mayor achievements with ranks and the
// city visitors. A part file like engine_r6.dart. The pure logic lives in mayor_calendar.dart, mayor_achievements.dart and
// city_visitors.dart; this file feeds them the real counters and the real date and pays what they grant. Every method that
// depends on the date takes `now` (the UI passes DateTime.now(), tests pass a fixed date), like the old daily gift.

/// What one retention claim paid: the coins as paid (minutes of the current income converted), gems and council stars.
class RetPayout {
  const RetPayout({this.coins = 0, this.gems = 0, this.stars = 0});
  final double coins;
  final int gems;
  final int stars;

  bool get isEmpty => coins <= 0 && gems <= 0 && stars <= 0;

  RetPayout operator +(RetPayout o) => RetPayout(coins: coins + o.coins, gems: gems + o.gems, stars: stars + o.stars);
}

class CalendarPaid {
  const CalendarPaid(this.claim, this.paid);
  final CalendarClaim claim;
  final RetPayout paid;
}

class MayorPaid {
  const MayorPaid(this.claim, this.paid);
  final MayorClaim claim;
  final RetPayout paid;
}

class VisitorPaid {
  const VisitorPaid(this.outcome, this.paid);
  final VisitorOutcome outcome;
  final RetPayout paid;
}

extension GameEngineRetention on GameEngine {
  CalendarConfig? get _calCfg => cfg.calendarCfg;
  MayorConfig? get _mayCfg => cfg.mayorCfg;
  VisitorConfig? get _visCfg => cfg.visitorsCfg;

  bool get calendarEnabled => _calCfg != null;
  bool get mayorEnabled => _mayCfg != null;
  bool get visitorsEnabled => _visCfg != null;

  /// True when the mayor calendar replaces the old daily gift of the shop (one daily reward only, DECISIONS.md).
  bool get dailyGiftFolded => calendarEnabled;

  // ---- paying -------------------------------------------------------------------------------------

  /// Converts a retention reward with the nominal income of the moment (the same unit offline income and the 8.2 rewarded
  /// interstitial use), pays coins (counted as earned), gems and council stars.
  RetPayout _payRet(RetReward r, {double minCoins = 0}) {
    final coins = r.coins(_nominal, minCoins: minCoins).roundToDouble();
    if (coins > 0) _addCoins(coins, 'retention');
    if (r.gems > 0) s.gems += r.gems;
    if (r.stars > 0) s.newTerm.bankedStars += r.stars;
    _mark();
    return RetPayout(coins: coins, gems: r.gems, stars: r.stars);
  }

  // ---- the date (clock guard) -------------------------------------------------------------------

  /// Days since 1970 of [now]'s local calendar date (the same source the daily challenges use).
  int retDay(DateTime now) => dayNumberOf(now.year, now.month, now.day);

  /// Remembers the highest date seen (called by [GameEngine.noteDay]).
  void _noteRetentionDay(DateTime now) {
    final d = retDay(now);
    if (d > s.ret.maxDay) s.ret.maxDay = d;
  }

  /// The device clock is behind a date it showed before: the calendar neither claims nor repairs until it catches up.
  bool retClockTampered(DateTime now) => retDay(now) < s.ret.maxDay;

  // ---- calendar -----------------------------------------------------------------------------------

  CalendarState get calendar => s.ret.calendar;

  /// Today's calendar gift can be claimed (also false for a clock moved back).
  bool calendarClaimable(DateTime now) {
    final c = _calCfg;
    if (c == null || retClockTampered(now)) return false;
    return s.ret.calendar.canClaim(retDay(now));
  }

  /// Missed days a freeze does not cover (0 on a tampered clock).
  int calendarUncovered(DateTime now) => retClockTampered(now) ? 0 : s.ret.calendar.uncoveredDays(retDay(now));
  int calendarMissed(DateTime now) => retClockTampered(now) ? 0 : s.ret.calendar.missedDays(retDay(now));

  /// The optional ad repair is possible now (the UI also needs a loaded rewarded ad and `adsVisible`).
  bool calendarCanRepair(DateTime now) {
    final c = _calCfg;
    if (c == null || retClockTampered(now)) return false;
    return s.ret.calendar.canRepairWithAd(c, retDay(now));
  }

  /// Days until the repair is allowed again (0 when it is, or when there is nothing to repair).
  int calendarRepairWaitDays(DateTime now) {
    final c = _calCfg;
    if (c == null) return 0;
    final left = c.repairCooldownDays - (retDay(now) - s.ret.calendar.lastRepairDay);
    return left > 0 && left <= c.repairCooldownDays ? left : 0;
  }

  /// The week cell (1..7) a claim today fills.
  int calendarNextCell(DateTime now) {
    final c = _calCfg;
    return c == null ? 1 : s.ret.calendar.nextWeekDay(c, retDay(now));
  }

  /// The reward a claim today gives (the day only; chests come on top when the claim reaches them).
  RetReward calendarTodayReward(DateTime now, {bool doubled = false}) {
    final c = _calCfg;
    if (c == null) return const RetReward();
    final def = c.week[calendarNextCell(now) - 1];
    return doubled && def.adDouble ? def.reward.doubled() : def.reward;
  }

  /// Coins a [RetReward] would pay now (for the labels of the cards).
  double retCoinsFor(RetReward r, {double minCoins = 0}) => r.coins(_nominal, minCoins: minCoins).roundToDouble();

  /// Claims today's calendar gift. [adDoubled] only after the optional ad was earned. Null: nothing to claim.
  CalendarPaid? claimCalendar(DateTime now, {bool adDoubled = false}) {
    final c = _calCfg;
    if (c == null) return null;
    noteDay(now);
    if (retClockTampered(now)) return null;
    final claim = s.ret.calendar.claim(c, retDay(now), adDoubled: adDoubled);
    if (claim == null) return null;
    if (claim.doubled) ledger.recordAd('calendarDouble');
    final paid = _payRet(claim.total, minCoins: c.minCoins);
    _retChanged();
    return CalendarPaid(claim, paid);
  }

  /// Forgives the missed days after the optional repair ad was earned.
  bool repairCalendar(DateTime now) {
    final c = _calCfg;
    if (c == null) return false;
    noteDay(now);
    if (retClockTampered(now)) return false;
    final ok = s.ret.calendar.repair(c, retDay(now));
    if (ok) {
      ledger.recordAd('calendarRepair');
      _retChanged();
    }
    return ok;
  }

  // ---- mayor achievements ----------------------------------------------------------------------

  /// Permanent perks of the current rank (zero without the system).
  MayorPerks get mayorPerks {
    final c = _mayCfg;
    return c == null ? const MayorPerks() : s.ret.perksOf(c);
  }

  int get mayorRankIndex => _mayCfg == null ? 0 : s.ret.mayor.rankIndex(_mayCfg!);

  /// Achievements with a reached, unclaimed tier (the red dot of the Rank tab).
  int get mayorClaimableCount => _mayCfg == null ? 0 : s.ret.mayor.claimable(_mayCfg!).length;

  /// The counters the achievements read (docs/r8-retention.md); each one only ever counts up in the mayor state.
  Map<String, num> mayorCounters() {
    final life = s.life, r = s.ret;
    final lc = cfg.landmarksCfg;
    var lmStages = 0;
    for (final p in s.landmarks.projects.values) {
      lmStages += p.stagesDone;
    }
    final cities = cfg.regionCfg.cities.length;
    final finished = s.region.records.values.where((x) => x.finished).length;
    var council = 0;
    for (final id in cfg.councilCfg.nodes.keys) {
      council += s.council.levelOf(id);
    }
    final income = _nominal;
    return {
      'buildingsBuilt': life.buildingsBuilt,
      'upgrades': life.upgrades,
      'bubblesCollected': life.collected,
      'disasters3Stars': r.disasters3Stars,
      'disastersSurvived': r.disastersSurvived,
      'citiesFinished': finished + s.newTerm.termsCompleted * cities,
      'landmarksBuilt': lc == null ? 0 : s.landmarks.completeCount(lc),
      'landmarkStages': lmStages,
      'challengeStreakBest': s.challenges.bestStreak,
      'dailyChallengesDone': s.challenges.totalDailyDone,
      'weeklyChallengesDone': r.weeklyWins,
      'adjacencyBonuses': r.adjacencyBonuses,
      'termsServed': s.newTerm.termsCompleted,
      'satisfactionHeldMin': (r.satHeldSec / 60).floor(),
      'maxPopulation': life.maxPopulation,
      'starsEarned': earnedStars,
      'councilLevels': council,
      'vipServed': life.vipServed,
      'goldCollected': life.goldCollected,
      'bestCombo': life.bestCombo,
      'playMinutes': (s.playSeconds / 60).floor(),
      'daysPlayed': life.daysPlayed,
      'calendarStreakBest': r.calendar.bestStreak,
      'calendarClaims': r.calendar.totalClaims,
      'visitorsHelped': r.visitors.helped,
      'problemsSolved': life.problemsSolved,
      'districtsBought': life.districtsBought,
      'decorPlaced': s.decorShown.length,
      'maxSatisfaction': life.maxSatisfaction,
      'housesBuilt': life.housesBuilt,
      'incomeDigits': income >= 1 ? (math.log(income) / math.ln10).floor() + 1 : 0,
      'emergencyHelps': r.emergencyHelps,
    };
  }

  /// Claims the next reached tier of [id]; [adDoubled] only after the optional ad was earned (silver and gold only).
  MayorPaid? claimMayor(String id, {bool adDoubled = false}) {
    final c = _mayCfg;
    if (c == null) return null;
    final claim = s.ret.mayor.claim(c, id, adDoubled: adDoubled);
    if (claim == null) return null;
    if (claim.doubled) ledger.recordAd('mayorDouble');
    final paid = _payRet(claim.reward, minCoins: cfg.dailyMinReward);
    _retChanged();
    return MayorPaid(claim, paid);
  }

  /// Claims every reached tier (no ad doubling).
  List<MayorPaid> claimAllMayor() {
    final c = _mayCfg;
    if (c == null) return const [];
    final out = <MayorPaid>[];
    for (final claim in s.ret.mayor.claimAll(c)) {
      out.add(MayorPaid(claim, _payRet(claim.reward, minCoins: cfg.dailyMinReward)));
    }
    if (out.isNotEmpty) _retChanged();
    return out;
  }

  // ---- visitors ---------------------------------------------------------------------------------

  /// The visitor waiting in the city, or null.
  VisitorOffer? get visitorWaiting => s.ret.visitors.waiting;

  /// Active play seconds the waiting visitor stays (0 when none).
  int get visitorSecondsLeft {
    final w = s.ret.visitors.waiting;
    return w == null ? 0 : math.max(0, w.expiresSec - s.playSeconds.floor());
  }

  /// Picks option [index] of the waiting visitor; [adDoubled] only after the optional ad was earned on a flagged option.
  VisitorPaid? chooseVisitor(int index, {bool adDoubled = false}) {
    final c = _visCfg;
    if (c == null) return null;
    final out = s.ret.visitors.choose(c, index, playSec: s.playSeconds.floor(), seed: _retSeed, adDoubled: adDoubled);
    if (out == null) {
      _retChanged();
      return null;
    }
    if (out.doubled) ledger.recordAd('visitorDouble');
    final paid = _payRet(out.reward, minCoins: c.minCoins);
    if (out.boostSeconds > 0 && out.boostMult > 1) {
      final r = s.ret;
      // never stacked: the larger multiplier wins and the longer time wins
      r.boostMult = math.max(r.boostActive ? r.boostMult : 1.0, out.boostMult);
      r.boostLeft = math.max(r.boostLeft, out.boostSeconds.toDouble());
    }
    if (out.satisfaction > 0) _visitorSatisfy(out.satisfaction);
    _retChanged();
    _cityChanged();
    return VisitorPaid(out, paid);
  }

  /// "Not now": the visitor leaves, nothing is lost.
  void dismissVisitor() {
    final c = _visCfg;
    if (c == null || s.ret.visitors.waiting == null) return;
    s.ret.visitors.dismiss(c, playSec: s.playSeconds.floor(), seed: _retSeed);
    _retChanged();
  }

  void _visitorSatisfy(int points) {
    final c = _city.cfg;
    if (c == null) return;
    s.city.bump = math.min(c.maxBump, s.city.bump + points);
  }

  int get _retSeed => s.challengeSeed != 0 ? s.challengeSeed : 0x5EED;

  // ---- the shared alert ---------------------------------------------------------------------------

  /// Something waits in the Mayor hub: today's calendar gift, a claimable medal or a visitor (dot on the City button).
  bool retentionAlert(DateTime now) => calendarClaimable(now) || mayorClaimableCount > 0 || visitorWaiting != null;

  void _retChanged() {
    _mark();
    _notify();
  }

  // ---- hooks called by the engine core -------------------------------------------------------------

  /// One tick of the retention timers (called by [_metaTick] every tick): the visitor boost runs down, and once a second the
  /// play-time counters, the achievements and the visitor schedule step.
  void _retTick(double dt) {
    final r = s.ret;
    if (r.boostLeft > 0) {
      r.boostLeft = math.max(0, r.boostLeft - dt);
      if (r.boostLeft == 0) {
        r.boostMult = 1;
        _mark();
      }
    }
    r.acc += dt;
    if (r.acc < 1) return;
    final step = r.acc;
    r.acc = 0;
    if (_city.enabled && satisfaction >= 80) r.satHeldSec += step;
    final m = _mayCfg;
    if (m != null && r.mayor.update(m, mayorCounters()).isNotEmpty) _mark();
    final v = _visCfg;
    if (v != null && _city.enabled) {
      final emergency = _disaster.hasActiveDisaster || guideActive || r.hold || emergencyCrewOffer;
      final t = r.visitors.tick(v, playSec: s.playSeconds.floor(), seed: _retSeed, day: r.maxDay, emergency: emergency);
      if (t.spawned != null || t.expired) _mark();
    }
  }

  /// Counts the retention counters out of the game events (called by [GameEngine._emit]).
  void _retOnEvent(GameEvent e) {
    if (e is DisasterEnded) {
      s.ret.disastersSurvived++;
      if (e.stars >= 3) s.ret.disasters3Stars++;
    }
  }
}
