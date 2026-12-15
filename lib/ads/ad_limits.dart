
import 'ad_service.dart' show RewardedKind, RewardedStatus;

/// Persistable counters for rewarded ad cooldowns, daily caps, and anti-tamper monotonic clocks.
class AdCounters {
  AdCounters({
    this.halfPriceDay = '',
    this.halfPriceCount = 0,
    this.halfPriceLastMs = 0,
    this.forcedSinceReset = 0.0,
    this.forcedPlay = 0.0,
    this.lastActiveEpochMs = 0,
    this.globalLastRewardedMs = 0,
    this.todayDayKey = '',
    this.todayTotalRewarded = 0,
    this.lowMoneyCount = 0,
    this.lowMoneyLastMs = 0,
    this.adCoinsCount = 0,
    this.adCoinsLastMs = 0,
    this.maxObservedEpochMs = 0,
    this.onChanged,
  });

  /// Calendar day (`yyyy-mm-dd`, device clock) that [halfPriceCount] belongs to; '' = never used.
  String halfPriceDay;

  /// Half-price ads EARNED on [halfPriceDay].
  int halfPriceCount;

  /// Epoch milliseconds of the last earned half-price ad (0 = never).
  int halfPriceLastMs;

  /// Active play time since the last forced interstitial (or reset).
  double forcedSinceReset;

  /// Total active play seconds across sessions.
  double forcedPlay;

  /// Epoch milliseconds when the player was last active.
  int lastActiveEpochMs;

  /// Epoch milliseconds of ANY last rewarded ad (enforces global >=45s cooldown).
  int globalLastRewardedMs;

  /// Current calendar day (`yyyy-mm-dd`) for daily limits.
  String todayDayKey;

  /// Total rewarded ads watched on [todayDayKey].
  int todayTotalRewarded;

  /// Low-money ads watched today and last timestamp.
  int lowMoneyCount;
  int lowMoneyLastMs;

  /// Ad-coins ads watched today and last timestamp.
  int adCoinsCount;
  int adCoinsLastMs;


  /// Monotonically highest epoch ms ever observed. Detects and resists clock rewinds.
  int maxObservedEpochMs;

  /// Called after the service changed a field (save fields here). Never required.
  void Function()? onChanged;

  AdCounters copy() => AdCounters(
        halfPriceDay: halfPriceDay,
        halfPriceCount: halfPriceCount,
        halfPriceLastMs: halfPriceLastMs,
        forcedSinceReset: forcedSinceReset,
        forcedPlay: forcedPlay,
        lastActiveEpochMs: lastActiveEpochMs,
        globalLastRewardedMs: globalLastRewardedMs,
        todayDayKey: todayDayKey,
        todayTotalRewarded: todayTotalRewarded,
        lowMoneyCount: lowMoneyCount,
        lowMoneyLastMs: lowMoneyLastMs,
        adCoinsCount: adCoinsCount,
        adCoinsLastMs: adCoinsLastMs,
        maxObservedEpochMs: maxObservedEpochMs,
      );

  @override
  String toString() =>
      'AdCounters(day $todayDayKey, total $todayTotalRewarded, globalLast $globalLastRewardedMs, maxObs $maxObservedEpochMs)';
}

/// What may stop an OPTIONAL rewarded button (plan 8.2, owner order 2026-12-12): nothing about timing. No cooldown between two
/// optional ads, no daily or session cap, no "wait N minutes" state: after the start grace a player may watch as many as they
/// like in a row. The only verdict left is that the low-money offer does not apply during a disaster (a context rule, not a
/// pacing one). Optional views never wait for the 5 min separation or a recent forced ad (it is the forced ads that wait for
/// them). The class keeps the persisted [counters] (forced-ad play counters live in the same record).
class RewardedLimits {
  RewardedLimits({DateTime Function()? now, AdCounters? counters}) : counters = counters ?? AdCounters();

  final AdCounters counters;

  /// The limit's verdict for [kind]: null = nothing holds it back.
  RewardedStatus? statusFor(RewardedKind kind, {bool disasterActive = false}) {
    if (kind == RewardedKind.lowMoney && disasterActive) return RewardedStatus.unavailable;
    return null;
  }

  /// An optional ad ended. Nothing is counted any more (no cooldown or cap to feed).
  void recordEnded(RewardedKind kind, {required bool shown, required bool earned}) {}
}
