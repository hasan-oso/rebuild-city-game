import 'dart:async';

import '../config/ads_config.dart';

// Pure-Dart core of every full-screen ad (no SDK, no Flutter): the AdMob service, FakeAdService and the
// tests all run through it, so the freeze-proofing rules live in exactly one place.
//
// One presentation = one [AdRun]:
//   showing --earned--> rewarded --dismissed--> dismissed
//   showing --dismissed--> dismissed          showing --failedToShow--> failed
// and it ALWAYS ends: on a dismiss / failure callback, [AdFlowTiming.resumeTimeout] after the app came
// back from the ad with no dismiss callback, or [AdFlowTiming.hardCap] after it started when neither a
// resume nor a dismiss ever arrived. The reward is decided once, at the first `earned`; repeated
// callbacks and anything arriving after the end are ignored (and logged).

/// Which full-screen format a flow belongs to.
enum AdKind { rewarded, rewardedInterstitial, interstitial }

/// Phase of one ad kind. [idle]: nothing in flight. [loading]: a load is running.
/// [showing] / [rewarded]: on screen (before / after the reward). [dismissed] / [failed]: how the last one ended.
enum AdPhase { idle, loading, showing, rewarded, dismissed, failed }

/// Why a run ended.
enum AdEnd { dismissed, failedToShow, resumeTimeout, hardTimeout, aborted }

/// Receives one line per state transition (the services pass `debugPrint`).
typedef AdLog = void Function(String message);

/// Time source of the flow. Production uses [SystemAdClock]; tests use [FakeAdClock].
abstract class AdClock {
  const AdClock();
  DateTime now();
  Timer schedule(Duration after, void Function() callback);
}

class SystemAdClock extends AdClock {
  const SystemAdClock();

  @override
  DateTime now() => DateTime.now();

  @override
  Timer schedule(Duration after, void Function() callback) => Timer(after, callback);
}

/// Deterministic clock: time only moves through [advance] / [step]; microtasks are settled between timers.
class FakeAdClock extends AdClock {
  FakeAdClock([DateTime? start])
      : _start = start ?? DateTime.utc(2026, 1, 1),
        _now = start ?? DateTime.utc(2026, 1, 1);

  final DateTime _start;
  DateTime _now;
  int _seq = 0;
  final List<_FakeTimer> _timers = <_FakeTimer>[];

  @override
  DateTime now() => _now;

  /// Fake time that has passed since the clock was created.
  Duration get elapsed => _now.difference(_start);

  int get pendingTimers => _timers.length;

  @override
  Timer schedule(Duration after, void Function() callback) {
    final due = _now.add(after.isNegative ? Duration.zero : after);
    final t = _FakeTimer(this, due, _seq++, callback);
    _timers.add(t);
    return t;
  }

  /// Lets every pending microtask (awaits, completers) run.
  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.value();
    }
  }

  /// Jumps to the next pending timer and fires everything due at that instant. False when none is pending.
  Future<bool> step() async {
    await settle();
    if (_timers.isEmpty) return false;
    final next = _timers.reduce(_earlier);
    if (next.due.isAfter(_now)) _now = next.due;
    await _fireDue(_now);
    return true;
  }

  /// Moves time forward by [d], firing every timer that falls inside it in order.
  Future<void> advance(Duration d) async {
    final end = _now.add(d);
    while (true) {
      await settle();
      final due = _timers.where((t) => !t.due.isAfter(end)).toList();
      if (due.isEmpty) break;
      final next = due.reduce(_earlier);
      if (next.due.isAfter(_now)) _now = next.due;
      await _fireDue(_now);
    }
    if (end.isAfter(_now)) _now = end;
    await settle();
  }

  Future<void> _fireDue(DateTime at) async {
    while (true) {
      final due = _timers.where((t) => !t.due.isAfter(at)).toList();
      if (due.isEmpty) break;
      due.reduce(_earlier)._fire();
      await settle();
    }
  }

  static _FakeTimer _earlier(_FakeTimer a, _FakeTimer b) {
    final c = a.due.compareTo(b.due);
    if (c != 0) return c < 0 ? a : b;
    return a.seq < b.seq ? a : b;
  }
}

class _FakeTimer implements Timer {
  _FakeTimer(this._clock, this.due, this.seq, this._callback);

  final FakeAdClock _clock;
  final DateTime due;
  final int seq;
  final void Function() _callback;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  @override
  void cancel() {
    _active = false;
    _clock._timers.remove(this);
  }

  void _fire() {
    if (!_active) return;
    _active = false;
    _clock._timers.remove(this);
    _callback();
  }
}

/// The three timers of the flow (values in [AdsConfig]).
class AdFlowTiming {
  const AdFlowTiming({
    this.resumeTimeout = const Duration(seconds: AdsConfig.adResumeTimeoutSec),
    this.hardCap = const Duration(seconds: AdsConfig.adHardCapSec),
    this.minShow = const Duration(seconds: AdsConfig.adMinShowSec),
    this.promptCap = const Duration(seconds: AdsConfig.adPromptCapSec),
    this.absenceSlack = const Duration(seconds: AdsConfig.adAbsenceSlackSec),
  });

  /// Release this long after the app resumed from the ad with no dismiss callback.
  final Duration resumeTimeout;

  /// Release this long after the ad started when no resume / dismiss arrives at all.
  final Duration hardCap;

  /// A resume sooner than this after the start (and without a pause) is not the ad closing.
  final Duration minShow;

  /// The pre-screen counts as declined after this long.
  final Duration promptCap;

  /// A return to the app this soon after an ad ended is the ad closing, not an offline absence.
  final Duration absenceSlack;
}

/// How one run ended. [earned] is the only thing that decides the reward; it is true at most once per run.
class AdOutcome {
  const AdOutcome({
    required this.kind,
    required this.tag,
    required this.runId,
    required this.end,
    required this.shown,
    required this.earned,
    required this.earnedSignals,
    required this.elapsed,
  });

  /// "There was no ad to show" (nothing loaded): not shown, nothing earned.
  const AdOutcome.none(this.kind, {this.tag = ''})
      : runId = 0,
        end = AdEnd.aborted,
        shown = false,
        earned = false,
        earnedSignals = 0,
        elapsed = Duration.zero;

  final AdKind kind;
  final String tag;
  final int runId;
  final AdEnd end;

  /// The ad was (or must be assumed to have been) on screen.
  final bool shown;

  /// The reward callback fired at least once before the end: pay once.
  final bool earned;

  /// How many reward callbacks arrived (informational; the reward is still paid once).
  final int earnedSignals;

  /// Time from the start of the presentation to its end, on the flow clock.
  final Duration elapsed;

  bool get timedOut => end == AdEnd.resumeTimeout || end == AdEnd.hardTimeout;

  @override
  String toString() => 'AdOutcome(${kind.name}#$runId $tag end=${end.name} shown=$shown earned=$earned '
      'signals=$earnedSignals after ${elapsed.inMilliseconds} ms)';
}

/// State of one ad kind. [begin] starts a presentation ([AdRun]); [busy] is true only while one is on screen.
class AdFlow {
  AdFlow(
    this.kind, {
    this.clock = const SystemAdClock(),
    this.timing = const AdFlowTiming(),
    AdLog? log,
    this.onChanged,
    this.onRunStarted,
    this.onRunEnded,
  }) : _log = log;

  final AdKind kind;
  final AdClock clock;
  final AdFlowTiming timing;
  final void Function()? onChanged;
  final void Function(AdRun run)? onRunStarted;
  final void Function(AdRun run, AdOutcome outcome)? onRunEnded;
  final AdLog? _log;

  AdRun? _run;
  bool _loading = false;
  AdPhase _rest = AdPhase.idle;
  int _runs = 0;
  bool _closed = false;

  /// Current phase: the run's while one is on screen, else loading, else how the last one ended / idle.
  AdPhase get phase {
    final r = _run;
    if (r != null && !r.isDone) return r._phase;
    return _loading ? AdPhase.loading : _rest;
  }

  /// A full-screen ad is on screen (showing or rewarded).
  bool get busy {
    final r = _run;
    return r != null && !r.isDone;
  }

  AdRun? get current => busy ? _run : null;

  int get runCount => _runs;

  /// The slot reports its preload / on-demand load here (shown as [AdPhase.loading] while nothing is on screen).
  void markLoading(bool loading) {
    if (_loading == loading) return;
    _loading = loading;
    if (!busy) _logLine(loading ? 'load started' : 'load ended');
    _changed();
  }

  /// Starts a presentation. A previous run that is somehow still open is closed first (never two at once).
  AdRun begin({String tag = ''}) {
    final old = _run;
    if (old != null && !old.isDone) old._finish(AdEnd.aborted, 'replaced by a new presentation');
    final run = AdRun._(this, ++_runs, tag);
    _run = run;
    _logLine('${run._name}: idle -> showing');
    run._start();
    onRunStarted?.call(run);
    _changed();
    return run;
  }

  /// The app left the foreground (the ad's own screen took over).
  void appPaused() => _run?.appPaused();

  /// The app is in the foreground again: arms the safety timeout of a run that is still open.
  void appResumed() => _run?.appResumed();

  /// Ends whatever is open (service disposed): the awaiting UI is released, an earned reward is kept.
  void close() {
    _closed = true;
    final r = _run;
    if (r != null && !r.isDone) r._finish(AdEnd.aborted, 'flow closed');
  }

  void _runEnded(AdRun run, AdPhase from, AdPhase to, AdOutcome outcome, String why) {
    _rest = to;
    _logLine('${run._name}: ${from.name} -> ${to.name} ($why) $outcome');
    onRunEnded?.call(run, outcome);
    _changed();
  }

  void _transition(AdRun run, AdPhase from, AdPhase to, String why) {
    _logLine('${run._name}: ${from.name} -> ${to.name} ($why)');
    _changed();
  }

  void _logLine(String m) => _log?.call('${kind.name} $m');

  void _changed() {
    if (_closed) return;
    onChanged?.call();
  }
}

/// One full-screen presentation. The SDK callbacks call the event methods below; every one of them is
/// idempotent and safe in any order. [result] always completes.
class AdRun {
  AdRun._(this._flow, this.id, this.tag) : _startedAt = _flow.clock.now();

  final AdFlow _flow;
  final int id;
  final String tag;
  final DateTime _startedAt;
  final Completer<AdOutcome> _done = Completer<AdOutcome>();

  AdPhase _phase = AdPhase.showing;
  bool _ended = false;
  Timer? _hardTimer;
  Timer? _resumeTimer;
  bool _shown = false;
  bool _earned = false;
  bool _leftApp = false;
  int _earnedSignals = 0;

  String get _name => '#$id${tag.isEmpty ? '' : ' ($tag)'}';

  /// Completes with the outcome; never fails, never hangs.
  Future<AdOutcome> get result => _done.future;

  bool get isDone => _ended;
  AdPhase get phase => _phase;
  bool get hasEarned => _earned;
  DateTime get startedAt => _startedAt;

  void _start() {
    _hardTimer = _flow.clock.schedule(_flow.timing.hardCap, () {
      _finish(AdEnd.hardTimeout, 'no dismiss and no resume within ${_flow.timing.hardCap.inSeconds} s');
    });
  }

  /// onAdShowedFullScreenContent.
  void shown() {
    if (_ignore('shown')) return;
    _shown = true;
    _flow._logLine('$_name: shown callback');
  }

  /// onUserEarnedReward. The reward counts once, however often this repeats.
  void earned() {
    if (_ignore('earned')) return;
    _earnedSignals++;
    if (_earned) {
      _flow._logLine('$_name: repeated earned callback ignored (#$_earnedSignals)');
      return;
    }
    _earned = true;
    _shown = true;
    final from = _phase;
    _phase = AdPhase.rewarded;
    _flow._transition(this, from, _phase, 'user earned the reward');
  }

  /// onAdDismissedFullScreenContent.
  void dismissed() {
    if (_ignore('dismissed')) return;
    _shown = true;
    _finish(AdEnd.dismissed, 'dismiss callback');
  }

  /// onAdFailedToShowFullScreenContent (or `show` threw).
  void failedToShow([String why = '']) {
    if (_ignore('failedToShow')) return;
    _finish(AdEnd.failedToShow, 'failed to show${why.isEmpty ? '' : ': $why'}');
  }

  /// The app moved to the background (the ad took over the screen).
  void appPaused() {
    if (isDone) return;
    _leftApp = true;
    _resumeTimer?.cancel();
    _resumeTimer = null;
    _flow._logLine('$_name: app paused during the ad');
  }

  /// The app is back in the foreground: arms the safety timeout (unless this is a stale event).
  void appResumed() {
    if (isDone) return;
    final since = _flow.clock.now().difference(_startedAt);
    if (!_leftApp && since < _flow.timing.minShow) {
      _flow._logLine('$_name: resume ${since.inMilliseconds} ms after the start ignored (stale)');
      return;
    }
    _resumeTimer?.cancel();
    _resumeTimer = _flow.clock.schedule(_flow.timing.resumeTimeout, () {
      _finish(AdEnd.resumeTimeout, 'no dismiss ${_flow.timing.resumeTimeout.inSeconds} s after the app resumed');
    });
    _flow._logLine('$_name: app resumed, safety timeout ${_flow.timing.resumeTimeout.inSeconds} s armed');
  }

  /// Ends the run (and releases the UI) no matter what. Used by the timers and by [AdFlow.close].
  void abort(String why) => _finish(AdEnd.aborted, why);

  bool _ignore(String event) {
    if (!isDone) return false;
    _flow._logLine('$_name: late $event callback ignored');
    return true;
  }

  void _finish(AdEnd end, String why) {
    if (isDone) return;
    _ended = true;
    _hardTimer?.cancel();
    _resumeTimer?.cancel();
    _hardTimer = null;
    _resumeTimer = null;
    final shown = _shown || _leftApp || _earned;
    final timeout = end == AdEnd.resumeTimeout || end == AdEnd.hardTimeout;
    final failed = !_earned && (end == AdEnd.failedToShow || end == AdEnd.aborted || (timeout && !shown));
    final to = failed ? AdPhase.failed : AdPhase.dismissed;
    final outcome = AdOutcome(
      kind: _flow.kind,
      tag: tag,
      runId: id,
      end: end,
      shown: shown,
      earned: _earned,
      earnedSignals: _earnedSignals,
      elapsed: _flow.clock.now().difference(_startedAt),
    );
    // State first, then the future: listeners and whoever awaits the result see the flow already released.
    final from = _phase;
    _phase = to;
    _flow._runEnded(this, from, to, outcome, why);
    _done.complete(outcome);
  }
}

/// UI-side belt and braces around any ad future ([AdService] already completes in every case): returns the
/// answer of [run], or false when it throws or has not answered after [limit] (a little above the hard cap),
/// so a screen that awaits an ad can never stay locked. true = the reward was earned.
Future<bool> guardAdFuture(
  Future<bool> Function() run, {
  Duration limit = const Duration(seconds: AdsConfig.adUiGuardSec),
}) {
  final done = Completer<bool>();
  void finish(bool v) {
    if (!done.isCompleted) done.complete(v);
  }

  final timer = Timer(limit, () => finish(false));
  try {
    run().then<void>(finish, onError: (Object _) => finish(false));
  } catch (_) {
    finish(false);
  }
  return done.future.whenComplete(timer.cancel);
}

/// One coordinator per service: the three flows, the "something is in progress" flag (pre-screen, on-demand
/// load, ad on screen) and the lifecycle fan-out. Pure Dart; the AdMob service and FakeAdService share it.
class AdCoordinator {
  AdCoordinator({
    this.clock = const SystemAdClock(),
    this.timing = const AdFlowTiming(),
    AdLog? log,
    this.onChanged,
  }) : _log = log {
    for (final k in AdKind.values) {
      _flows[k] = AdFlow(
        k,
        clock: clock,
        timing: timing,
        log: log,
        onChanged: _changed,
        onRunStarted: (run) {
          _lastStart = run.startedAt;
          _lastEnd = null;
        },
        onRunEnded: (run, outcome) {
          _lastEnd = clock.now();
          lastOutcome = outcome;
          try {
            onOutcome?.call(outcome);
          } catch (e) {
            _log?.call('outcome listener failed: $e');
          }
        },
      );
    }
  }

  final AdClock clock;
  final AdFlowTiming timing;
  final void Function()? onChanged;
  final AdLog? _log;
  final Map<AdKind, AdFlow> _flows = <AdKind, AdFlow>{};

  int _holds = 0;
  DateTime? _lastStart;
  DateTime? _lastEnd;

  /// The outcome of the most recent presentation of any kind.
  AdOutcome? lastOutcome;

  /// Called synchronously when any presentation ends (the scheduler learns about every full-screen ad here).
  void Function(AdOutcome outcome)? onOutcome;

  AdFlow flow(AdKind kind) => _flows[kind]!;

  /// A full-screen ad is on screen.
  bool get fullScreenActive => _flows.values.any((f) => f.busy);

  /// A prompt, an on-demand load or an ad is in progress: no second one may start, rewarded buttons wait.
  bool get busy => _holds > 0 || fullScreenActive;

  /// Marks "in progress" around [body] (pre-screen, on-demand load, the ad itself); always released.
  Future<T> hold<T>(Future<T> Function() body) async {
    _holds++;
    _changed();
    try {
      return await body();
    } finally {
      _holds = _holds > 0 ? _holds - 1 : 0;
      _changed();
    }
  }

  /// Runs the pre-screen. An answer that never comes (or an error) counts as "no" after [AdFlowTiming.promptCap].
  Future<bool> askPrompt(Future<bool> Function() prompt) async {
    final answer = Completer<bool>();
    final timer = clock.schedule(timing.promptCap, () {
      if (answer.isCompleted) return;
      _log?.call('prompt unanswered for ${timing.promptCap.inSeconds} s: treated as declined');
      answer.complete(false);
    });
    Future<bool>.sync(prompt).then<void>((v) {
      if (!answer.isCompleted) answer.complete(v);
    }, onError: (Object e) {
      _log?.call('prompt failed: $e');
      if (!answer.isCompleted) answer.complete(false);
    });
    final result = await answer.future;
    timer.cancel();
    return result;
  }

  /// Starts a presentation, hands the run to [show] (which wires the SDK callbacks to it and shows the ad)
  /// and returns when the run ended. Completes in every case: a throwing or hanging [show] ends the run too.
  Future<AdOutcome> present(
    AdKind kind, {
    String tag = '',
    required FutureOr<void> Function(AdRun run) show,
  }) async {
    final run = flow(kind).begin(tag: tag);
    try {
      final r = show(run);
      if (r is Future<void>) {
        unawaited(r.catchError((Object e) {
          run.failedToShow('show threw: $e');
        }));
      }
    } catch (e) {
      run.failedToShow('show threw: $e');
    }
    return run.result;
  }

  void appPaused() {
    for (final f in _flows.values) {
      f.appPaused();
    }
  }

  void appResumed() {
    for (final f in _flows.values) {
      f.appResumed();
    }
  }

  /// True when the time since [since] (the moment the app was last saved, i.e. when it left) was an ad on
  /// screen: an ad is open now, or one ended just before the return. Not an offline absence then.
  bool absenceWasAd(DateTime since) {
    final start = _lastStart;
    if (start == null) return false;
    final now = clock.now();
    final end = _lastEnd;
    if (end == null) return now.difference(start) <= timing.hardCap + timing.absenceSlack;
    return !end.isBefore(since) && now.difference(end) <= timing.absenceSlack;
  }

  void close() {
    for (final f in _flows.values) {
      f.close();
    }
  }

  void _changed() => onChanged?.call();
}
