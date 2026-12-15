import '../config/ads_config.dart';
import 'ad_flow.dart' show AdClock, AdLog, SystemAdClock;
import 'ad_limits.dart' show AdCounters;

// Pacing of FORCED ads (plain interstitial and rewarded interstitial). Pure Dart: no SDK, no Flutter, no UI.
// The home screen reports play-time ticks and natural moments; the AdMob / fake service asks [AdScheduler.check]
// what to show. The player's own rewarded buttons are not paced here (they only reset the counter).
//
// Rules (numbers in AdsConfig):
//  - Every `forcedAdIntervalSec` (5 min) of ACTIVE play one forced ad becomes due. Paused / closed time never
//    counts: only [AdScheduler.tick] advances the counter.
//  - Slots alternate: plain interstitial, then rewarded interstitial, then plain interstitial ...
//  - A due ad is shown only at a natural moment (quest claim, upgrade / build / parcel / hire / land done, stage
//    change, back from the offline dialog, end of a disaster) that is still fresh (`momentWindowSec`). With no
//    fresh moment it keeps waiting for the next one; it is never forced.
//  - Never within 3 s of the last tap, with a dialog open, while a disaster is active, in the first-session grace
//    window, while another ad is in progress, or within 90 s of the end of ANY full-screen ad (forced or chosen by
//    the player).
//  - A rewarded ad the player chose resets the counter (and starts the 90 s gap).
//  - A declined pre-screen counts as an offer (the counter restarts). After two declines in a row the next
//    rewarded-interstitial slot is a plain interstitial (and the decline streak starts over).
//  - A missing / failed ad postpones the due ad by 60 s of play, silently.

/// A natural break in play, reported by the home screen. [upgrade] covers every "the player just finished building
/// something" break: an income-lane upgrade, a build, a parcel, a hire, a land purchase. [disasterEnd] is reported once
/// the disaster is over AND its result dialog was closed.
/// [upgrade] is kept for the old call sites and tests; the home screen no longer sends it (an upgrade tap is an action,
/// never a moment for an ad). [dialogClosed]: a dialog, hub or sheet just closed (audit 2026-12-12: forced ads only at
/// dialog-close points).
enum AdMoment { questClaim, upgrade, stageChange, offlineReturn, disasterEnd, dialogClosed }

/// A MAIN event that just ended (plan 8.2), the only moments an event-break rewarded interstitial may start at.
enum EventBreak { disasterResult, mainQuest, districtUnlock, cityFinished, landmarkStage }

/// The two forced formats.
enum ForcedKind { interstitial, rewardedInterstitial }

/// The numbers of the scheduler (defaults from [AdsConfig]; tests pass their own).
class AdSchedulerTiming {
  const AdSchedulerTiming({
    this.interval = const Duration(seconds: AdsConfig.forcedAdIntervalSec),
    this.fullScreenGap = const Duration(seconds: AdsConfig.fullScreenGapSec),
    this.tapGap = const Duration(seconds: AdsConfig.minSecondsSinceTap),
    this.momentWindow = const Duration(seconds: AdsConfig.momentWindowSec),
    this.afterEmergencyQuiet = const Duration(seconds: AdsConfig.afterEmergencyQuietSec),
    this.postpone = const Duration(seconds: AdsConfig.loadFailurePostponeSec),
    this.declinesBeforePlain = AdsConfig.declinesBeforePlain,
    this.eventBreakGap = const Duration(seconds: AdsConfig.eventBreakMinGapSec),
    this.eventBreakSeparation = const Duration(seconds: AdsConfig.eventBreakSeparationSec),
  });

  final Duration interval;
  final Duration fullScreenGap;
  final Duration tapGap;
  final Duration momentWindow;
  final Duration afterEmergencyQuiet;
  final Duration postpone;
  final int declinesBeforePlain;

  /// Active play between two event-break ads, and the separation after ANY full-screen ad (plan 8.2).
  final Duration eventBreakGap;
  final Duration eventBreakSeparation;
}

class AdScheduler {
  AdScheduler({
    AdClock clock = const SystemAdClock(),
    this.timing = const AdSchedulerTiming(),
    bool Function()? inGrace,
    AdLog? log,
    this.counters,
  })  : _clock = clock,
        _inGrace = inGrace ?? (() => false),
        _log = log {
    _initCounters();
  }

  final AdSchedulerTiming timing;
  final AdClock _clock;
  final bool Function() _inGrace;
  final AdLog? _log;
  final AdCounters? counters;

  double _play = 0; // all active play seconds
  double _sinceReset = 0; // active seconds since the last forced ad / offer / chosen rewarded ad

  void _initCounters() {
    final c = counters;
    if (c == null) return;
    final now = _clock.now();
    if (c.lastActiveEpochMs > 0) {
      final last = DateTime.fromMillisecondsSinceEpoch(c.lastActiveEpochMs);
      if (now.difference(last).inMinutes >= 30) {
        c.forcedSinceReset = 0.0;
        _say('absence >= 30 min: forced ad counter reset to 0');
      }
    }
    _sinceReset = c.forcedSinceReset;
    _play = c.forcedPlay;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_play >= limitSec && _sinceReset >= limitSec) {
      _sinceReset = limitSec;
      _due = true;
    }
  }

  void _syncCounters() {
    final c = counters;
    if (c != null) {
      c.forcedSinceReset = _sinceReset;
      c.forcedPlay = _play;
      c.lastActiveEpochMs = _clock.now().millisecondsSinceEpoch;
      c.onChanged?.call();
    }
  }
  bool _due = false;
  double? _momentAt; // play time of the latest natural moment
  AdMoment? _moment;
  double _postponedUntil = 0;
  double _quietUntil = 0;
  int _slot = 0; // 0 = interstitial, 1 = rewarded interstitial, ...
  int _declines = 0;
  DateTime? _lastFullScreen;

  // Event breaks (plan 8.2) live beside the timed scheduler and never touch its counter / slots.
  double _lastBreakPlay = -1e9; // play time of the last event break offered (shown or skipped)
  double? _breakAt; // play time of the pending event break
  EventBreak? _break;
  int _breaksShown = 0;
  int _breaksSkipped = 0;

  /// Total active play time seen so far, in seconds.
  double get playSeconds => _play;

  /// Active seconds since the counter was last reset (stops growing once the ad is due).
  double get activeSeconds => _sinceReset;

  /// The interval is over; the ad waits for a natural moment.
  bool get due => _due;

  /// Declined pre-screens in a row.
  int get declinesInRow => _declines;

  /// The format of the current slot before the decline rule (strict alternation, interstitial first).
  ForcedKind get slotKind => _slot.isEven ? ForcedKind.interstitial : ForcedKind.rewardedInterstitial;

  /// The format that will be shown next: the slot's, except that after [AdSchedulerTiming.declinesBeforePlain]
  /// declines in a row a rewarded-interstitial slot becomes a plain interstitial.
  ForcedKind get nextKind =>
      slotKind == ForcedKind.rewardedInterstitial && _declines >= timing.declinesBeforePlain ? ForcedKind.interstitial : slotKind;

  // ---------------------------------------------------------------- inputs

  /// Active play time passed (the home screen's frame ticks while the game runs; never while paused or closed).
  void tick(double dt) {
    if (!(dt > 0) || dt.isInfinite) return;
    _play += dt;
    _syncCounters();
    if (_due) return;
    _sinceReset += dt;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_sinceReset >= limitSec && _play >= limitSec) {
      _sinceReset = limitSec;
      _due = true;
      _say('due after ${_sinceReset.toStringAsFixed(0)} s of play: ${nextKind.name} waits for a natural moment');
    }
  }

  /// A natural break just happened.
  void moment(AdMoment m) {
    if (m == AdMoment.disasterEnd) {
      // the end of an emergency is not a break for an ad: the player gets a quiet minute first (plan 3.3)
      _quietUntil = _play + timing.afterEmergencyQuiet.inMicroseconds / 1e6;
      return;
    }
    _momentAt = _play;
    _moment = m;
  }

  /// Any full-screen ad (forced or chosen by the player) was on screen and ended: starts the 90 s gap.
  void fullScreenEnded() => _lastFullScreen = _clock.now();

  /// The player chose a rewarded ad (free coins, x2 boost / offline / quest / gold) and watched it: the counter
  /// starts over and nothing forced is due any more.
  void rewardedChosen() {
    _sinceReset = 0;
    _due = false;
    _momentAt = null;
    _postponedUntil = 0;
    _syncCounters();
    _say('rewarded ad chosen by the player: counter reset');
  }

  /// A forced ad was shown. The slot is used up; a plain interstitial in a rewarded-interstitial slot ends
  /// the decline streak, and so does an accepted rewarded interstitial.
  void forcedShown(ForcedKind kind) {
    if (slotKind == ForcedKind.rewardedInterstitial) _declines = 0;
    _slot++;
    _restart('${kind.name} shown');
    _syncCounters();
  }

  /// The rewarded-interstitial pre-screen was declined: it counts as offered (the counter restarts).
  void declined() {
    _declines++;
    _slot++;
    _restart('pre-screen declined (#$_declines in a row)');
    _syncCounters();
  }

  /// No ad loaded, or it failed to show: try again after [AdSchedulerTiming.postpone] of play, silently.
  void postpone([String why = '']) {
    _postponedUntil = _play + timing.postpone.inMicroseconds / 1e6;
    _say('postponed ${timing.postpone.inSeconds} s${why.isEmpty ? '' : ' ($why)'}');
  }

  void _restart(String why) {
    _sinceReset = 0;
    _due = false;
    _momentAt = null;
    _postponedUntil = 0;
    _say('$why; next slot ${nextKind.name}');
  }

  // ---------------------------------------------------------------- decision

  /// What to show right now, or null. Cheap and free of side effects: call it as often as you like.
  /// [secondsSinceLastTap] is the game's own play-time tap gap, [dialogOpen] any open dialog, [adBusy] a
  /// pre-screen / load / full-screen ad already in progress, [disasterActive] a disaster is going on.
  ForcedKind? check({
    required double secondsSinceLastTap,
    required bool dialogOpen,
    required bool adBusy,
    bool disasterActive = false,
  }) {
    if (!_due || adBusy || dialogOpen || disasterActive) return null;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_play < limitSec) return null;
    if (_inGrace()) return null;
    // NaN fails the comparison too, which is the safe answer.
    if (!(secondsSinceLastTap >= timing.tapGap.inMicroseconds / 1e6)) return null;
    if (_play < _postponedUntil || _play < _quietUntil) return null;
    final m = _momentAt;
    if (m == null || _play - m > timing.momentWindow.inMicroseconds / 1e6) return null;
    if (!_gapOver()) return null;
    return nextKind;
  }

  // ---------------------------------------------------------------- event breaks (plan 8.2)

  /// Event-break ads shown / intro cards skipped so far (tests, sim).
  int get breaksShown => _breaksShown;
  int get breaksSkipped => _breaksSkipped;
  EventBreak? get pendingBreak => _breakAt == null ? null : _break;

  /// A MAIN event just ended. Ignored during the grace; a newer event replaces an older pending one.
  void eventBreak(EventBreak e) {
    if (_inGrace()) return;
    _breakAt = _play;
    _break = e;
    _say('event break ${e.name} reported');
  }

  /// Should the event-break ad start now? Side effects only to forget an event that can no longer be shown: a stale one
  /// (older than the moment window), or one whose break found the 240 s gap or the 60 s full-screen separation unmet
  /// (it must appear AT its break, so it is dropped, never queued). The timed scheduler is not touched.
  bool checkEventBreak({
    required double secondsSinceLastTap,
    required bool dialogOpen,
    required bool adBusy,
    bool disasterActive = false,
  }) {
    final at = _breakAt;
    if (at == null) return false;
    if (_play - at > timing.momentWindow.inMicroseconds / 1e6 || _inGrace()) {
      _breakAt = null;
      return false;
    }
    if (adBusy || dialogOpen || disasterActive) return false;
    if (!(secondsSinceLastTap >= timing.tapGap.inMicroseconds / 1e6)) return false;
    if (_play - _lastBreakPlay < timing.eventBreakGap.inMicroseconds / 1e6 || !_separated()) {
      _say('event break dropped (gap / separation not over)');
      _breakAt = null;
      return false;
    }
    return true;
  }

  bool _separated() {
    final last = _lastFullScreen;
    if (last == null) return true;
    final elapsed = _clock.now().difference(last);
    return !elapsed.isNegative && elapsed >= timing.eventBreakSeparation;
  }

  /// The event-break ad was shown: its gap starts. The timed counter is NOT reset (the scheduled ad is only delayed by
  /// its own 90 s full-screen gap, which the ended ad starts).
  void breakShown() {
    _lastBreakPlay = _play;
    _breakAt = null;
    _breaksShown++;
  }

  /// The intro card was skipped: no reward, no penalty; it counts as offered (the gap starts).
  void breakSkipped() {
    _lastBreakPlay = _play;
    _breakAt = null;
    _breaksSkipped++;
    _say('event break skipped by the player');
  }

  /// Dropped silently (no ad loaded, expired while the card was open, ...).
  void breakDropped([String why = '']) {
    _breakAt = null;
    _say('event break dropped${why.isEmpty ? '' : ' ($why)'}');
  }

  /// The moment that made the last [check] succeed (for logs).
  AdMoment? get lastMoment => _moment;

  bool _gapOver() {
    final last = _lastFullScreen;
    if (last == null) return true;
    final now = _clock.now();
    final elapsed = now.difference(last);
    if (elapsed.isNegative) {
      _lastFullScreen = now; // the clock moved back: restart the gap instead of blocking for the whole shift
      return false;
    }
    return elapsed >= timing.fullScreenGap;
  }

  void _say(String m) => _log?.call('scheduler: $m');
}
