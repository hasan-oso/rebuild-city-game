import 'dart:async';

import 'ad_flow.dart';
import 'ad_scheduler.dart';

/// What the UI plugs into the ad service for forced ads (set by the home screen, cleared when it goes away).
class AdForcedHooks {
  const AdForcedHooks({required this.prompt, required this.onRewarded, this.breakPrompt, this.onBreakRewarded});

  /// The event-break intro card (plan 8.2): "Bonus break: +X coins" with the exact amount, a countdown after which it
  /// returns true by itself, and a small "skip" that returns false. The amount is remembered by the caller. Without it
  /// no event break runs.
  final Future<bool> Function()? breakPrompt;

  /// The event-break ad was watched until the reward was earned: pay the amount the card showed (once per call).
  final void Function()? onBreakRewarded;

  /// The rewarded-interstitial pre-screen: reward text, a clear "No thanks", no timer, no auto-dismiss.
  /// true = the player wants to watch. The ad starts only after this returned true.
  final Future<bool> Function() prompt;

  /// The player watched an accepted rewarded interstitial to the end: grant the reward (once per call).
  final void Function() onRewarded;
}

/// The two things a service must provide to the director: is a forced ad preloaded, and show it.
class ForcedAdHost {
  const ForcedAdHost({required this.hasAd, required this.present});

  /// A preloaded ad of this format is ready to show right now.
  final bool Function(ForcedKind kind) hasAd;

  /// Takes the preloaded ad and shows it through the [AdCoordinator] (so it always ends); reloads the next one.
  /// Never throws; completes with the outcome.
  final Future<AdOutcome> Function(ForcedKind kind) present;
}

/// Glue between [AdScheduler] (when), [AdCoordinator] (how an ad ends) and a service's [ForcedAdHost] (what to
/// show). Shared by the AdMob service and FakeAdService, so the real flow is exactly what the tests exercise.
///
/// The home screen calls [onPlayTick] every frame it plays and [onMoment] at natural breaks. A due ad is
/// started from a tick (so the tap gap is always fresh), never directly from a moment.
class AdDirector {
  AdDirector({
    required this.scheduler,
    required this.coordinator,
    required this.host,
    required AdForcedHooks? Function() hooks,
    bool Function()? disasterActive,
    AdLog? log,
  })  : _hooks = hooks,
        _disaster = disasterActive ?? (() => false),
        _log = log {
    coordinator.onOutcome = _onOutcome;
  }

  final AdScheduler scheduler;
  final AdCoordinator coordinator;
  final ForcedAdHost host;
  final AdForcedHooks? Function() _hooks;
  final bool Function() _disaster;
  final AdLog? _log;

  bool _working = false;
  double _tapGap = 999;
  bool _dialogOpen = false;

  /// A forced flow (pre-screen, ad) is in progress.
  bool get working => _working;

  /// The player tapped (resets the 3 s tap gap). Call it for every tap or drag on the game.
  void onTap() => _tapGap = 0;

  /// A dialog / sheet opened or closed. While one is open no forced ad starts.
  void setDialogOpen(bool open) => _dialogOpen = open;

  /// [dt] seconds of ACTIVE play passed (never while paused / closed): counts towards the 5 min, ages the tap gap,
  /// and starts the due forced ad when a fresh natural moment exists and every rule holds.
  void onActivePlaySeconds(double dt) {
    if (dt > 0 && !dt.isInfinite) _tapGap += dt;
    _tickAndConsider(dt);
  }

  /// All-in-one form of the three calls above, for a screen that already tracks the tap gap and the dialogs.
  void onPlayTick(double dt, {required double secondsSinceLastTap, required bool dialogOpen}) {
    _tapGap = secondsSinceLastTap;
    _dialogOpen = dialogOpen;
    _tickAndConsider(dt);
  }

  void _tickAndConsider(double dt) {
    scheduler.tick(dt);
    if (_working) return;
    if (scheduler.checkEventBreak(
      secondsSinceLastTap: _tapGap,
      dialogOpen: _dialogOpen,
      adBusy: coordinator.busy,
      disasterActive: _disaster(),
    )) {
      _working = true;
      unawaited(_runBreak().whenComplete(() => _working = false));
      return;
    }
    final kind = scheduler.check(
      secondsSinceLastTap: _tapGap,
      dialogOpen: _dialogOpen,
      adBusy: coordinator.busy,
      disasterActive: _disaster(),
    );
    if (kind == null) return;
    _working = true;
    unawaited(_run(kind).whenComplete(() => _working = false));
  }

  /// A natural break just happened. The ad starts from the next play tick (so the tap gap is always fresh).
  void onMoment(AdMoment moment) {
    scheduler.moment(moment);
  }

  /// A MAIN event ended (plan 8.2). The event-break ad starts from the next play tick when every rule holds.
  void onEventBreak(EventBreak event) => scheduler.eventBreak(event);

  /// Every ended presentation: any shown full-screen ad starts the 90 s gap, a rewarded ad the player chose
  /// (free coins, x2 ...) also resets the 5 min counter.
  void _onOutcome(AdOutcome out) {
    if (!out.shown) return;
    scheduler.fullScreenEnded();
    if (out.kind == AdKind.rewarded) scheduler.rewardedChosen();
  }

  Future<void> _run(ForcedKind kind) async {
    try {
      _say('${kind.name} is due and a natural moment (${scheduler.lastMoment?.name}) is fresh');
      if (!host.hasAd(kind)) {
        scheduler.postpone('${kind.name} not loaded');
        return;
      }
      if (kind == ForcedKind.interstitial) {
        await coordinator.hold(() async {
          final out = await host.present(kind);
          _afterShow(kind, out, null);
        });
        return;
      }
      final hooks = _hooks();
      if (hooks == null) {
        scheduler.postpone('no pre-screen available');
        return;
      }
      await coordinator.hold(() async {
        final accepted = await coordinator.askPrompt(hooks.prompt);
        if (!accepted) {
          scheduler.declined();
          return;
        }
        if (_disaster()) {
          // The pre-screen was open when a disaster started: no forced ad during a disaster, even an accepted one.
          scheduler.postpone('a disaster started while the pre-screen was open');
          return;
        }
        if (!host.hasAd(kind)) {
          scheduler.postpone('${kind.name} expired while the pre-screen was open');
          return;
        }
        final out = await host.present(kind);
        _afterShow(kind, out, hooks);
      });
    } catch (e) {
      _say('forced ad flow failed: $e');
      scheduler.postpone('error');
    }
  }

  /// The event-break rewarded interstitial: nothing at all without a loaded ad (no card, no spinner); then the intro card;
  /// the ad starts by itself when the card ends with "watch"; the reward is paid once, only when earned. A skip costs
  /// nothing. It never resets or consumes the timed scheduler.
  Future<void> _runBreak() async {
    const kind = ForcedKind.rewardedInterstitial;
    try {
      final hooks = _hooks();
      final ask = hooks?.breakPrompt;
      if (hooks == null || ask == null) {
        scheduler.breakDropped('no intro card available');
        return;
      }
      if (!host.hasAd(kind)) {
        scheduler.breakDropped('rewarded interstitial not loaded');
        return;
      }
      _say('event break ${scheduler.pendingBreak?.name} starts');
      await coordinator.hold(() async {
        if (!await coordinator.askPrompt(ask)) {
          scheduler.breakSkipped();
          return;
        }
        if (_disaster()) {
          scheduler.breakDropped('a disaster started while the card was open');
          return;
        }
        if (!host.hasAd(kind)) {
          scheduler.breakDropped('expired while the card was open');
          return;
        }
        final out = await host.present(kind);
        if (!out.shown) {
          scheduler.breakDropped('did not show (${out.end.name})');
          return;
        }
        scheduler.breakShown();
        if (out.earned) {
          try {
            hooks.onBreakRewarded?.call();
          } catch (e) {
            _say('break reward callback failed: $e');
          }
        }
      });
    } catch (e) {
      _say('event break flow failed: $e');
      scheduler.breakDropped('error');
    }
  }

  void _afterShow(ForcedKind kind, AdOutcome out, AdForcedHooks? hooks) {
    if (!out.shown) {
      scheduler.postpone('${kind.name} did not show (${out.end.name})');
      return;
    }
    scheduler.forcedShown(kind);
    if (kind == ForcedKind.rewardedInterstitial && out.earned) {
      try {
        hooks?.onRewarded();
      } catch (e) {
        _say('reward callback failed: $e');
      }
    }
  }

  void _say(String m) => _log?.call(m);
}
