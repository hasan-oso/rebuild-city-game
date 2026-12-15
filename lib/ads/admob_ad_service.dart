import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ads_config.dart';
import 'ad_director.dart';
import 'ad_flow.dart';
import 'ad_policy.dart';
import 'ad_scheduler.dart';
import 'ad_service.dart';

/// AdMob implementation of [AdService]. Every SDK call is wrapped: nothing here ever throws, and
/// every failure (no consent, no fill, timeout, SDK error) simply means "no ad".
///
/// Flow: UMP consent -> MobileAds.initialize() -> preload rewarded, interstitial and rewarded interstitial.
/// - Rewarded (incl. the free-coins placement): preloaded, shown only on a user tap, never held back
///   by the forced-ad pacing; reward only via onUserEarnedReward. A watched one resets the forced-ad counter.
/// - Forced ads (interstitial, rewarded interstitial): preloaded, so they show instantly; WHEN is decided by
///   [AdScheduler] (every 5 min of active play, alternating, only at a natural moment, see ad_scheduler.dart);
///   the rewarded interstitial starts only after the UI pre-screen returned true. No ad loaded = postponed 60 s.
///
/// Showing goes through [AdCoordinator] (lib/ads/ad_flow.dart): an explicit state machine per ad that always
/// ends (dismiss / failure callback, 8 s after the app resumed from the ad, or a 3 min hard cap), pays a reward
/// that was earned even if the dismiss callback is lost, and logs every transition with debugPrint.
class AdMobAdService extends AdService {
  /// [counters]: the half-price counters the UI loaded from its save (omit for in-memory ones).
  AdMobAdService({AdPolicy? policy, AdCounters? counters}) : _policy = policy ?? AdPolicy(counters: counters) {
    // Built eagerly: the director listens to every ended ad (a rewarded ad the player chose resets the counter).
    _coord = AdCoordinator(log: _log, onChanged: _notify);
    _policy.playedSeconds = () => playedSeconds?.call();
    _scheduler = AdScheduler(inGrace: () => !_policy.adsVisible(), log: _log, counters: _policy.limits.counters);
    _director = AdDirector(
      scheduler: _scheduler,
      coordinator: _coord,
      hooks: () => forcedHooks,
      disasterActive: () => _disaster,
      log: _log,
      host: ForcedAdHost(hasAd: _hasForcedAd, present: _presentForced),
    );
  }

  final AdPolicy _policy;

  static void _log(String m) => debugPrint('[ads] $m');

  late final AdCoordinator _coord;
  late final AdScheduler _scheduler;
  late final AdDirector _director;

  late final _AdSlot<RewardedAd> _rewarded = _rewardedSlot(AdsConfig.rewardedId, AdKind.rewarded);

  /// Free-coins placement: its own preloaded ad only when [AdsConfig.freeCoinsId] is a different
  /// unit; with the shared test unit it simply uses the one rewarded ad.
  late final _AdSlot<RewardedAd> _freeCoins =
      AdsConfig.freeCoinsId == AdsConfig.rewardedId ? _rewarded : _rewardedSlot(AdsConfig.freeCoinsId, null);

  _AdSlot<RewardedAd> _rewardedSlot(String unitId, AdKind? flowKind) => _AdSlot<RewardedAd>(
        request: (onLoaded, onFailed) => RewardedAd.load(
          adUnitId: unitId,
          request: const AdRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: onLoaded,
            onAdFailedToLoad: (_) => onFailed(),
          ),
        ),
        canLoad: () => _adsReady,
        onChanged: _notify,
        onLoading: flowKind == null ? null : _coord.flow(flowKind).markLoading,
      );

  _AdSlot<RewardedAd> _slotFor(RewardedKind kind) => kind.usesFreeCoinsUnit ? _freeCoins : _rewarded;

  late final _AdSlot<InterstitialAd> _interstitial = _AdSlot<InterstitialAd>(
    request: (onLoaded, onFailed) => InterstitialAd.load(
      adUnitId: AdsConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: onLoaded,
        onAdFailedToLoad: (_) => onFailed(),
      ),
    ),
    canLoad: () => _adsReady,
    onChanged: _notify,
    onLoading: _coord.flow(AdKind.interstitial).markLoading,
  );

  late final _AdSlot<RewardedInterstitialAd> _rewardedInterstitial = _AdSlot<RewardedInterstitialAd>(
    request: (onLoaded, onFailed) => RewardedInterstitialAd.load(
      adUnitId: AdsConfig.rewardedInterstitialId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: onLoaded,
        onAdFailedToLoad: (_) => onFailed(),
      ),
    ),
    canLoad: () => _adsReady,
    onChanged: _notify,
    onLoading: _coord.flow(AdKind.rewardedInterstitial).markLoading,
  );

  Future<void>? _initFuture;
  bool _initFinished = false;
  bool _canRequestAds = false;
  bool _sdkReady = false;
  bool _privacyRequired = false;
  bool _disposed = false;
  bool _disaster = false;

  bool get _adsReady => !_disposed && _canRequestAds && _sdkReady;

  /// Ads can work or are about to (init still running): a missing ad then means "loading", not "off".
  bool get _adsUsable => !_disposed && (!_initFinished || (_canRequestAds && _sdkReady));

  // ---------------------------------------------------------------- init / consent

  @override
  Future<void> init() => _initFuture ??= _doInit();

  Future<void> _doInit() async {
    try {
      await _gatherConsent();
      await _refreshConsentState();
      if (_canRequestAds) await _startSdk();
    } catch (_) {
      // Ads simply stay unavailable.
    }
    _initFinished = true;
    _notify();
  }

  Future<void> _gatherConsent() async {
    try {
      final updated = Completer<void>();
      if (AdsConfig.umpDebugEea) {
        // Test builds only: forget the stored answer so the form shows again at every start.
        await ConsentInformation.instance.reset();
      }
      ConsentInformation.instance.requestConsentInfoUpdate(
        AdsConfig.umpDebugEea
            ? ConsentRequestParameters(
                consentDebugSettings: ConsentDebugSettings(
                  debugGeography: DebugGeography.debugGeographyEea,
                  testIdentifiers: AdsConfig.umpTestDevice.isEmpty ? null : <String>[AdsConfig.umpTestDevice],
                ),
              )
            : ConsentRequestParameters(),
        () {
          if (!updated.isCompleted) updated.complete();
        },
        (FormError error) {
          if (!updated.isCompleted) updated.complete();
        },
      );
      await updated.future.timeout(
        const Duration(seconds: AdsConfig.sdkInitTimeoutSec),
        onTimeout: () {},
      );
    } catch (_) {
      // Fall through: canRequestAds() below still reflects any cached consent.
    }
    try {
      // The player may take as long as they like to read the form, so no timeout here.
      await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {});
    } catch (_) {}
  }

  Future<void> _refreshConsentState() async {
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      _canRequestAds = false;
    }
    try {
      final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      _privacyRequired = status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      _privacyRequired = false;
    }
    if (!_canRequestAds) {
      // Consent withdrawn (or never given): drop anything already loaded.
      _rewarded.clear();
      _freeCoins.clear();
      _interstitial.clear();
      _rewardedInterstitial.clear();
    }
    _notify();
  }

  Future<void> _startSdk() async {
    if (!_sdkReady) {
      try {
        await MobileAds.instance.initialize().timeout(
          const Duration(seconds: AdsConfig.sdkInitTimeoutSec),
        );
      } on TimeoutException {
        // Requests issued now are queued by the SDK; carry on.
      } catch (_) {
        return; // SDK unusable: no ads.
      }
      if (AdsConfig.testDeviceIds.isNotEmpty) {
        try {
          await MobileAds.instance.updateRequestConfiguration(
            RequestConfiguration(testDeviceIds: List<String>.of(AdsConfig.testDeviceIds)),
          );
        } catch (_) {}
      }
      _sdkReady = true;
    }
    _rewarded.load();
    _freeCoins.load();
    _interstitial.load();
    _rewardedInterstitial.load();
    _notify();
  }

  // ---------------------------------------------------------------- session / availability

  @override
  bool get adsVisible => _policy.adsVisible();

  @override
  bool get rewardedAvailable => rewardedStatusFor(RewardedKind.incomeBoost) == RewardedStatus.ready;

  @override
  RewardedStatus rewardedStatusFor(RewardedKind kind) => _policy.rewardedStatus(
        adsUsable: _adsUsable,
        adLoaded: _adsReady && _slotFor(kind).ready,
        busy: _coord.busy, // a pre-screen, an on-demand load or an ad on screen
        kind: kind,
        disasterActive: _disaster,
      );

  @override
  AdCounters get counters => _policy.limits.counters;

  @override
  bool get disasterActive => _disaster;

  @override
  void setDisasterActive(bool active) {
    if (_disposed || _disaster == active) return;
    _disaster = active;
    _log('disaster ${active ? 'started: forced ads and lowMoney paused' : 'over'}');
    _notify();
  }

  @override
  bool get fullScreenAdActive => _coord.fullScreenActive;

  @override
  void onAppPaused() => _coord.appPaused();

  @override
  void onAppResumed() => _coord.appResumed();

  @override
  bool absenceWasAd(DateTime since) => _coord.absenceWasAd(since);

  // ---------------------------------------------------------------- formats

  @override
  Future<bool> showRewarded(RewardedKind kind) async {
    if (rewardedStatusFor(kind) != RewardedStatus.ready) return false; // includes "another ad in progress"
    final slot = _slotFor(kind);
    final ad = slot.take();
    if (ad == null) return false;
    try {
      final out = await _coord.present(
        AdKind.rewarded,
        tag: kind.name,
        show: (run) {
          ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
            onAdShowedFullScreenContent: (_) => run.shown(),
            onAdDismissedFullScreenContent: (_) => run.dismissed(),
            onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
          );
          return ad.show(onUserEarnedReward: (_, _) => run.earned());
        },
      );
      _policy.limits.recordEnded(kind, shown: out.shown, earned: out.earned);
      return out.earned;
    } catch (_) {
      return false;
    } finally {
      _disposeAd(ad);
      slot.load();
      _notify();
    }
  }

  // ---------------------------------------------------------------- forced ads

  @override
  void onTap() {
    if (!_disposed) _director.onTap();
  }

  @override
  void setDialogOpen(bool open) {
    if (!_disposed) _director.setDialogOpen(open);
  }

  @override
  void onActivePlaySeconds(double dt) {
    if (_disposed) return;
    checkGraceEdge();
    _director.onActivePlaySeconds(dt);
  }

  @override
  void onPlayTick(double dt, {required double secondsSinceLastTap, required bool dialogOpen}) {
    if (_disposed) return;
    checkGraceEdge();
    _director.onPlayTick(dt, secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
  }

  @override
  void onNaturalMoment(AdMoment moment) {
    if (_disposed) return;
    _director.onMoment(moment);
  }

  @override
  void onEventBreak(EventBreak event) {
    if (_disposed) return;
    _director.onEventBreak(event);
  }

  @override
  bool get adFlowBusy => _coord.busy || _director.working;

  bool _hasForcedAd(ForcedKind kind) =>
      _adsReady && (kind == ForcedKind.interstitial ? _interstitial.ready : _rewardedInterstitial.ready);

  /// Takes the preloaded ad and shows it through the coordinator (always ends); reloads the next one.
  Future<AdOutcome> _presentForced(ForcedKind kind) async {
    if (kind == ForcedKind.interstitial) {
      final ad = _interstitial.take();
      if (ad == null) return const AdOutcome.none(AdKind.interstitial);
      try {
        return await _coord.present(
          AdKind.interstitial,
          tag: 'milestone',
          show: (run) {
            ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
              onAdShowedFullScreenContent: (_) => run.shown(),
              onAdDismissedFullScreenContent: (_) => run.dismissed(),
              onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
            );
            return ad.show();
          },
        );
      } catch (_) {
        return const AdOutcome.none(AdKind.interstitial);
      } finally {
        _disposeAd(ad);
        _interstitial.load();
      }
    }
    final ad = _rewardedInterstitial.take();
    if (ad == null) return const AdOutcome.none(AdKind.rewardedInterstitial);
    try {
      return await _coord.present(
        AdKind.rewardedInterstitial,
        tag: 'offer',
        show: (run) {
          ad.fullScreenContentCallback = FullScreenContentCallback<RewardedInterstitialAd>(
            onAdShowedFullScreenContent: (_) => run.shown(),
            onAdDismissedFullScreenContent: (_) => run.dismissed(),
            onAdFailedToShowFullScreenContent: (_, error) => run.failedToShow('$error'),
          );
          return ad.show(onUserEarnedReward: (_, _) => run.earned());
        },
      );
    } catch (_) {
      return const AdOutcome.none(AdKind.rewardedInterstitial);
    } finally {
      _disposeAd(ad);
      _rewardedInterstitial.load();
    }
  }

  // ---------------------------------------------------------------- privacy options

  @override
  bool get privacyOptionsRequired => _privacyRequired;

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? error) {});
    } catch (_) {}
    try {
      await _refreshConsentState();
      if (_canRequestAds) await _startSdk();
    } catch (_) {}
  }

  // ---------------------------------------------------------------- helpers

  void _notify() {
    if (_disposed) return;
    try {
      notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _coord.close();
    _rewarded.close();
    _freeCoins.close();
    _interstitial.close();
    _rewardedInterstitial.close();
    super.dispose();
  }
}

void _disposeAd(Ad ad) {
  try {
    ad.dispose().catchError((Object _) {});
  } catch (_) {}
}

/// One preloaded full-screen ad with retry/backoff, a load watchdog and expiry.
class _AdSlot<T extends Ad> {
  _AdSlot({required this.request, required this.canLoad, required this.onChanged, this.onLoading});

  /// Starts one SDK load; must call exactly one of the two callbacks (the watchdog covers silence).
  final Future<void> Function(void Function(T ad) onLoaded, void Function() onFailed) request;
  final bool Function() canLoad;
  final void Function() onChanged;

  /// Reports "a load is running" to the ad kind's state machine (phase loading), when it has one.
  final void Function(bool loading)? onLoading;

  T? _ad;
  bool _loading = false;
  bool _closed = false;
  int _failures = 0;
  int _seq = 0;
  Timer? _retry;
  Timer? _watchdog;
  Timer? _expiry;

  bool get ready => _ad != null;

  void _setLoading(bool value) {
    if (_loading == value) return;
    _loading = value;
    onLoading?.call(value);
  }

  /// Hands the loaded ad to the caller (who now owns and disposes it).
  T? take() {
    final ad = _ad;
    _ad = null;
    _expiry?.cancel();
    if (ad != null) onChanged();
    return ad;
  }

  void load() {
    if (_closed || _loading || _ad != null || !canLoad()) return;
    _setLoading(true);
    final seq = ++_seq;
    _retry?.cancel();
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: AdsConfig.loadWatchdogSec), () => _fail(seq));
    unawaited(_start(seq));
  }

  Future<void> _start(int seq) async {
    try {
      await request((ad) => _loaded(seq, ad), () => _fail(seq));
    } catch (_) {
      _fail(seq);
    }
  }

  void _loaded(int seq, T ad) {
    if (seq == _seq) {
      _watchdog?.cancel();
      _setLoading(false);
    }
    if (_closed || _ad != null || !canLoad()) {
      _disposeAd(ad);
      return;
    }
    _failures = 0;
    _ad = ad;
    _expiry?.cancel();
    _expiry = Timer(const Duration(minutes: AdsConfig.adExpiryMinutes), _expire);
    onChanged();
  }

  void _fail(int seq) {
    if (seq != _seq || !_loading) return;
    _watchdog?.cancel();
    _setLoading(false);
    _failures++;
    if (_closed) return;
    final secs = math.min(
      AdsConfig.retryMaxSec,
      AdsConfig.retryBaseSec * (1 << math.min(_failures - 1, 10)),
    );
    _retry?.cancel();
    _retry = Timer(Duration(seconds: secs), load);
  }

  void _expire() {
    final ad = _ad;
    _ad = null;
    if (ad != null) _disposeAd(ad);
    onChanged();
    load();
  }

  /// Drops the loaded ad and cancels everything in flight (consent withdrawn).
  void clear() {
    _seq++; // late callbacks of the old request are ignored
    _setLoading(false);
    _failures = 0;
    _retry?.cancel();
    _watchdog?.cancel();
    _expiry?.cancel();
    final ad = _ad;
    _ad = null;
    if (ad != null) _disposeAd(ad);
  }

  void close() {
    _closed = true;
    clear();
  }
}
