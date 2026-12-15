import '../config/ads_config.dart';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'ad_director.dart';
import 'ad_flow.dart';
import 'ad_limits.dart';
import 'ad_policy.dart' show AdPolicy;
import 'ad_scheduler.dart';
import 'ad_service.dart';

/// One callback the scripted "SDK" delivers to the flow.
enum AdSignal { shown, earned, dismissed, failedToShow, pause, resume }

/// A signal at an offset from the moment the ad is shown (or from the moment the gate opens).
class AdScriptStep {
  const AdScriptStep(this.at, this.signal);
  final Duration at;
  final AdSignal signal;
}

/// A whole fake ad: which callbacks arrive and when. The factories cover every sequence a real SDK can
/// produce (and a few it should not), each with the outcome the flow must reach:
/// - [earns]: the reward must be paid once.
/// - [releaseAt]: when (offset from the show) the awaiting future must complete, exactly, on the fake clock.
/// - [waitsForCap]: the script never delivers a dismiss or a resume, so only the hard cap can release it.
class AdScript {
  const AdScript(
    this.name,
    this.steps, {
    required this.earns,
    required this.releaseAt,
    this.waitsForCap = false,
    this.throwsOnShow = false,
  });

  static const AdFlowTiming _t = AdFlowTiming();
  static const Duration _zero = Duration.zero;

  final String name;
  final List<AdScriptStep> steps;
  final bool earns;
  final Duration releaseAt;
  final bool waitsForCap;
  final bool throwsOnShow;

  /// The ad was on screen (a shown / earned / dismissed / pause signal arrives).
  bool get shows => steps.any(
        (s) => s.signal == AdSignal.shown || s.signal == AdSignal.earned || s.signal == AdSignal.dismissed || s.signal == AdSignal.pause,
      );

  /// Watched to the end, reward earned, then closed.
  factory AdScript.earnedThenDismissed({Duration watch = _zero, Duration endCard = _zero}) => AdScript(
        'earned+dismissed',
        [
          const AdScriptStep(_zero, AdSignal.shown),
          AdScriptStep(watch, AdSignal.earned),
          AdScriptStep(watch + endCard, AdSignal.dismissed),
        ],
        earns: true,
        releaseAt: watch + endCard,
      );

  /// Closed early: no reward.
  factory AdScript.dismissedOnly({Duration watch = _zero}) => AdScript(
        'dismissed only',
        [const AdScriptStep(_zero, AdSignal.shown), AdScriptStep(watch, AdSignal.dismissed)],
        earns: false,
        releaseAt: watch,
      );

  /// The SDK could not show it.
  factory AdScript.failedToShow({Duration after = _zero}) => AdScript(
        'failedToShow',
        [AdScriptStep(after, AdSignal.failedToShow)],
        earns: false,
        releaseAt: after,
      );

  /// No callback at all and the app never leaves or returns: only the hard cap releases it.
  factory AdScript.silent() => AdScript('silent', const [], earns: false, releaseAt: _t.hardCap, waitsForCap: true);

  /// The ad took the screen and gave it back, but no callback arrived: released [AdFlowTiming.resumeTimeout] after the return.
  factory AdScript.silentThenResume({Duration watch = const Duration(seconds: 10)}) => AdScript(
        'no callbacks, pause+resume',
        [const AdScriptStep(_zero, AdSignal.pause), AdScriptStep(watch, AdSignal.resume)],
        earns: false,
        releaseAt: watch + _t.resumeTimeout,
      );

  /// The reward arrived, the dismiss callback got lost, the app came back: still paid once, released after the timeout.
  factory AdScript.earnedLostDismiss({Duration watch = const Duration(seconds: 5), Duration back = const Duration(seconds: 3)}) => AdScript(
        'earned, dismiss lost',
        [
          const AdScriptStep(_zero, AdSignal.shown),
          const AdScriptStep(_zero, AdSignal.pause),
          AdScriptStep(watch, AdSignal.earned),
          AdScriptStep(watch + back, AdSignal.resume),
        ],
        earns: true,
        releaseAt: watch + back + _t.resumeTimeout,
      );

  /// The reward arrived and nothing else ever did (no dismiss, no resume): the hard cap releases it, the reward is kept.
  factory AdScript.earnedOnly({Duration watch = const Duration(seconds: 5)}) => AdScript(
        'earned, nothing else',
        [const AdScriptStep(_zero, AdSignal.shown), AdScriptStep(watch, AdSignal.earned)],
        earns: true,
        releaseAt: _t.hardCap,
        waitsForCap: true,
      );

  /// Every callback delivered more than once, plus late ones after the end: paid once, released at the first dismiss.
  factory AdScript.repeated({Duration watch = const Duration(seconds: 4)}) {
    const s = Duration(seconds: 1);
    return AdScript(
      'repeated callbacks',
      [
        const AdScriptStep(_zero, AdSignal.shown),
        const AdScriptStep(_zero, AdSignal.shown),
        AdScriptStep(watch, AdSignal.earned),
        AdScriptStep(watch, AdSignal.earned),
        AdScriptStep(watch + s, AdSignal.earned),
        AdScriptStep(watch + s * 2, AdSignal.dismissed),
        AdScriptStep(watch + s * 2, AdSignal.dismissed),
        AdScriptStep(watch + s * 3, AdSignal.earned),
        AdScriptStep(watch + s * 4, AdSignal.dismissed),
      ],
      earns: true,
      releaseAt: watch + s * 2,
    );
  }

  /// The player leaves the app mid-ad and comes back while it is still playing, then it ends normally
  /// (every signal after the return arrives within the safety timeout).
  factory AdScript.pauseResumeDuringAd({
    Duration pausedAt = const Duration(seconds: 2),
    Duration away = const Duration(seconds: 6),
    Duration closeAfterBack = const Duration(seconds: 4),
    bool reward = true,
  }) {
    final back = pausedAt + away;
    return AdScript(
      'pause+resume mid-ad',
      [
        const AdScriptStep(_zero, AdSignal.shown),
        AdScriptStep(pausedAt, AdSignal.pause),
        AdScriptStep(back, AdSignal.resume),
        if (reward) AdScriptStep(back + closeAfterBack ~/ 2, AdSignal.earned),
        AdScriptStep(back + closeAfterBack, AdSignal.dismissed),
      ],
      earns: reward,
      releaseAt: back + closeAfterBack,
    );
  }

  /// A "resumed" right after the start (no pause) is stale and must not release a running ad.
  factory AdScript.staleResume() => AdScript(
        'stale resume',
        const [
          AdScriptStep(_zero, AdSignal.shown),
          AdScriptStep(Duration(milliseconds: 500), AdSignal.resume),
          AdScriptStep(Duration(seconds: 20), AdSignal.earned),
          AdScriptStep(Duration(seconds: 25), AdSignal.dismissed),
        ],
        earns: true,
        releaseAt: const Duration(seconds: 25),
      );

  /// `show` itself throws.
  factory AdScript.throwsOnShow() => AdScript('show throws', const [], earns: false, releaseAt: _zero, throwsOnShow: true);

  /// A random sequence with random delays. [reward] false leaves out every reward signal (plain interstitial).
  factory AdScript.random(math.Random rng, {bool reward = true}) {
    Duration ms(int lo, int hi) => Duration(milliseconds: lo + rng.nextInt(hi - lo + 1));
    final makers = <AdScript Function()>[
      if (reward) ...<AdScript Function()>[
        () => AdScript.earnedThenDismissed(watch: ms(0, 40000), endCard: ms(0, 20000)),
        () => AdScript.earnedThenDismissed(watch: ms(0, 3000)),
        () => AdScript.earnedLostDismiss(watch: ms(1000, 40000), back: ms(100, 5000)),
        () => AdScript.repeated(watch: ms(0, 30000)),
        () => AdScript.pauseResumeDuringAd(pausedAt: ms(300, 20000), away: ms(1000, 30000), closeAfterBack: ms(0, 7500)),
        AdScript.staleResume,
        () => AdScript.earnedOnly(watch: ms(0, 40000)),
      ],
      () => AdScript.dismissedOnly(watch: ms(0, 60000)),
      () => AdScript.dismissedOnly(),
      () => AdScript.failedToShow(after: ms(0, 3000)),
      () => AdScript.silentThenResume(watch: ms(3000, 60000)),
      AdScript.silent,
      AdScript.throwsOnShow,
      () => AdScript.pauseResumeDuringAd(
            pausedAt: ms(300, 20000),
            away: ms(1000, 30000),
            closeAfterBack: ms(0, 7500),
            reward: false,
          ),
    ];
    return makers[rng.nextInt(makers.length)]();
  }

  @override
  String toString() => 'AdScript($name, releaseAt ${releaseAt.inMilliseconds} ms, earns $earns)';
}

/// No SDK. By default it instantly "watches" every rewarded ad (earned, then dismissed). For widget tests, the
/// balance sim and the ad stress tests: [queue] injects any [AdScript], [gate] holds the ad "on screen", and it
/// runs through the same [AdCoordinator], [AdScheduler] and [AdDirector] as the AdMob service.
///
/// Forced ads are OFF by default ([forcedAds] false: play ticks and moments are ignored) so the many UI tests that
/// play for minutes or cross a stage change stay free of ads and dialogs; set it to run the real scheduler.
///
/// The per-kind limits (lowMoney gap, half-price cooldown / daily maximum) always run, on [clock]; the fake starts no
/// timer for them (a pending timer would fail widget tests), so a listener is not told when a gap ends: re-read
/// `rewardedStatusFor` on the next frame / pump.
class FakeAdService extends AdService {
  FakeAdService({
    this.available = true,
    this.grantsReward = true,
    this.inGrace = false,
    this.off = false,
    this.forcedAds = false,
    AdClock? clock,
    this.printLogs = false,
    AdSchedulerTiming schedulerTiming = const AdSchedulerTiming(),
    AdCounters? counters,
  })  : clock = clock ?? const SystemAdClock() {
    limits = RewardedLimits(now: this.clock.now, counters: counters);
    // Built eagerly: the director listens to every ended ad (a rewarded ad the player chose resets the counter).
    _coord = AdCoordinator(clock: this.clock, log: _log, onChanged: refresh);
    scheduler = AdScheduler(clock: this.clock, timing: schedulerTiming, inGrace: () => !adsVisible, log: _log, counters: limits.counters);
    director = AdDirector(
      scheduler: scheduler,
      coordinator: _coord,
      hooks: () => forcedHooks,
      disasterActive: () => _disaster,
      log: _log,
      host: ForcedAdHost(
        hasAd: (kind) => !off && (forcedLoaded[kind] ?? false),
        present: _presentForced,
      ),
    );
  }

  /// An ad is loaded (false = still loading: buttons show disabled).
  bool available;

  /// The ad is watched to the end (false = the player closed it early). Applies when no script is queued.
  bool grantsReward;

  /// Forces the grace window on (every ad hidden), on top of the real rule fed by [playedSeconds] (the first 5 minutes
  /// of active play of a new player).
  bool inGrace;

  /// Ads cannot run at all (consent refused): rewarded buttons are hidden.
  bool off;

  /// Run the forced-ad scheduler on [onPlayTick] / [onNaturalMoment] (see the class comment).
  bool forcedAds;

  /// Time source of the flow and of the scripted delays ([FakeAdClock] makes a test deterministic).
  final AdClock clock;

  /// Echo the flow's transition logs to debugPrint (they are always collected in [logs]).
  final bool printLogs;

  /// When set, the ad stays "playing" until it completes; the scripted signals start then.
  Future<void>? gate;

  /// Scripts for the next ads (rewarded and forced alike), used in order; an empty queue plays a default ad:
  /// watched to the end when [grantsReward], closed early otherwise (a plain interstitial is always just closed).
  final List<AdScript> scripts = <AdScript>[];

  /// A forced ad of this format is preloaded (false = "load failure": the due ad is postponed silently).
  final Map<ForcedKind, bool> forcedLoaded = <ForcedKind, bool>{
    ForcedKind.interstitial: true,
    ForcedKind.rewardedInterstitial: true,
  };

  int rewardedShown = 0;

  /// Legacy offers asked of this service (the adapters in [AdService] report a natural moment; nothing is shown).
  int offers = 0;
  final List<RewardedKind> rewardedKinds = <RewardedKind>[];
  int interstitialsShown = 0;
  int rewardedInterstitialsShown = 0;

  /// Lifecycle events the service was told about.
  int pauses = 0;
  int resumes = 0;
  final List<String> logs = <String>[];
  bool _disposed = false;

  /// The service's own rewarded-kind limits (lowMoney gap, half-price cooldown / daily maximum).
  late final RewardedLimits limits;

  late final AdCoordinator _coord;
  late final AdScheduler scheduler;
  late final AdDirector director;
  bool _disaster = false;

  AdCoordinator get coordinator => _coord;
  AdFlow flowFor(AdKind kind) => _coord.flow(kind);

  /// Outcome of the most recent presentation.
  AdOutcome? get lastOutcome => _coord.lastOutcome;

  /// Adds [script] to the queue (the next ad that is shown plays it).
  void queue(AdScript script) => scripts.add(script);

  void _log(String m) {
    logs.add(m);
    if (printLogs) debugPrint('[ads/fake] $m');
  }

  /// Tells listeners that a flag above changed (the real service notifies by itself).
  void refresh() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _coord.close();
    super.dispose();
  }

  @override
  Future<void> init() async {}

  @override
  bool get rewardedAvailable => rewardedStatusFor(RewardedKind.incomeBoost) == RewardedStatus.ready;

  @override
  bool get adsVisible => !inGrace && AdPolicy.graceLeft(playedSeconds?.call(), AdsConfig.firstSessionNoAdsSec) == Duration.zero;

  @override
  RewardedStatus rewardedStatusFor(RewardedKind kind) {
    if (!adsVisible) return RewardedStatus.grace;
    if (off) return RewardedStatus.unavailable;
    final limit = limits.statusFor(kind, disasterActive: _disaster);
    if (limit != null) return limit;
    return available && !_coord.busy ? RewardedStatus.ready : RewardedStatus.loading;
  }

  @override
  AdCounters get counters => limits.counters;

  @override
  bool get disasterActive => _disaster;

  @override
  void setDisasterActive(bool active) {
    if (_disposed || _disaster == active) return;
    _disaster = active;
    refresh();
  }

  @override
  Future<bool> maybeOfferRewardedInterstitial({
    required Future<bool> Function() prompt,
    required double secondsSinceLastTap,
    required bool dialogOpen,
  }) {
    offers++;
    return super.maybeOfferRewardedInterstitial(
      prompt: prompt,
      secondsSinceLastTap: secondsSinceLastTap,
      dialogOpen: dialogOpen,
    );
  }

  @override
  bool get fullScreenAdActive => _coord.fullScreenActive;

  @override
  bool get adFlowBusy => _coord.busy || director.working;

  @override
  void onAppPaused() {
    pauses++;
    _coord.appPaused();
  }

  @override
  void onAppResumed() {
    resumes++;
    _coord.appResumed();
  }

  @override
  bool absenceWasAd(DateTime since) => _coord.absenceWasAd(since);

  @override
  void onTap() {
    if (forcedAds && !_disposed) director.onTap();
  }

  @override
  void setDialogOpen(bool open) {
    if (forcedAds && !_disposed) director.setDialogOpen(open);
  }

  @override
  void onActivePlaySeconds(double dt) {
    if (_disposed) return;
    checkGraceEdge();
    if (forcedAds) director.onActivePlaySeconds(dt);
  }

  @override
  void onPlayTick(double dt, {required double secondsSinceLastTap, required bool dialogOpen}) {
    if (_disposed) return;
    checkGraceEdge();
    if (!forcedAds) return;
    director.onPlayTick(dt, secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
  }

  @override
  void onNaturalMoment(AdMoment moment) {
    if (!forcedAds || _disposed) return;
    director.onMoment(moment);
  }

  @override
  void onEventBreak(EventBreak event) {
    if (!forcedAds || _disposed) return;
    director.onEventBreak(event);
  }

  AdScript _nextScript(ForcedKind? forced) {
    if (scripts.isNotEmpty) return scripts.removeAt(0);
    if (forced == ForcedKind.interstitial) return AdScript.dismissedOnly();
    return grantsReward ? AdScript.earnedThenDismissed() : AdScript.dismissedOnly();
  }

  /// Delivers the scripted signals to [run]. Signals at offset zero arrive synchronously (an instant ad).
  Future<void> _play(AdRun run, AdScript script) async {
    if (script.throwsOnShow) throw StateError('scripted show failure');
    final g = gate;
    if (g != null) await g;
    for (final step in script.steps) {
      void fire() {
        switch (step.signal) {
          case AdSignal.shown:
            run.shown();
          case AdSignal.earned:
            run.earned();
          case AdSignal.dismissed:
            run.dismissed();
          case AdSignal.failedToShow:
            run.failedToShow('scripted');
          case AdSignal.pause:
            onAppPaused();
          case AdSignal.resume:
            onAppResumed();
        }
      }

      if (step.at == Duration.zero) {
        fire();
      } else {
        clock.schedule(step.at, fire);
      }
    }
  }

  Future<AdOutcome> _presentForced(ForcedKind kind) async {
    final out = await _coord.present(
      kind == ForcedKind.interstitial ? AdKind.interstitial : AdKind.rewardedInterstitial,
      tag: kind.name,
      show: (run) => _play(run, _nextScript(kind)),
    );
    if (out.shown) {
      if (kind == ForcedKind.interstitial) {
        interstitialsShown++;
      } else {
        rewardedInterstitialsShown++;
      }
    }
    return out;
  }

  @override
  Future<bool> showRewarded(RewardedKind kind) async {
    if (rewardedStatusFor(kind) != RewardedStatus.ready) return false;
    rewardedShown++;
    rewardedKinds.add(kind);
    final out = await _coord.present(AdKind.rewarded, tag: kind.name, show: (run) => _play(run, _nextScript(null)));
    limits.recordEnded(kind, shown: out.shown, earned: out.earned);
    refresh();
    return out.earned;
  }

  @override
  bool get privacyOptionsRequired => false;

  @override
  Future<void> showPrivacyOptions() async {}
}
