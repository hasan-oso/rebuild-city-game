import '../config/ads_config.dart';
import 'ad_limits.dart';
import 'ad_service.dart' show RewardedKind, RewardedStatus;

/// Pure-Dart rules for the player's own (rewarded button) ads and the new-player grace window. No SDK, no
/// Flutter; the clock is injectable for tests. The pacing of FORCED ads lives in `ad_scheduler.dart`.
///
/// - Grace (plan 8.2): the first [firstSessionNoAdsSec] seconds of ACTIVE PLAY of a new player (the save's total play
///   seconds, [playedSeconds]), whatever the number of sessions: no ad button, no ad offer, no ad chip, no forced ad.
///   A player whose save already holds more play time has none. [adsVisible] is THE gate: every placement and the
///   scheduler ask it (through `AdService.adsVisible` / `rewardedStatusFor`), so a future placement cannot forget it.
/// - Rewarded buttons are user-initiated: they ignore the tap gap, open dialogs and every forced-ad stamp, and
///   they never write a stamp either; only the gate, the SDK state, ad inventory and an ad already in
///   progress matter, plus the per-kind limits of [RewardedLimits] (lowMoney gap, half-price cooldown / daily maximum).
class AdPolicy {
  AdPolicy({
    DateTime Function()? now,
    this.firstSessionNoAdsSec = AdsConfig.firstSessionNoAdsSec,
    AdCounters? counters,
    RewardedLimits? limits,
    this.playedSeconds,
  }) : limits = limits ?? RewardedLimits(now: now, counters: counters);

  final int firstSessionNoAdsSec;

  /// Per-kind limits of the rewarded buttons (and the persistable half-price counters).
  final RewardedLimits limits;

  /// Total ACTIVE play seconds of this player over all sessions (the save's `playSeconds`). Until it is wired
  /// (null) there is no grace; the app wires it at startup.
  double? Function()? playedSeconds;

  /// Time of active play left of the grace window ([Duration.zero] when over or not applicable).
  Duration graceRemaining() => graceLeft(playedSeconds?.call(), firstSessionNoAdsSec);

  /// Grace left for a player with [played] active play seconds (null = unknown = none).
  static Duration graceLeft(double? played, int graceSec) {
    if (played == null || played.isNaN) return Duration.zero;
    final left = graceSec - played;
    if (!(left > 0)) return Duration.zero;
    return Duration(milliseconds: (left * 1000).ceil());
  }

  bool get inGrace => graceRemaining() > Duration.zero;

  /// THE gate: may any ad button, ad offer, ad chip or ad at all be shown to this player right now?
  bool adsVisible() => !inGrace;

  /// Optional (user-initiated) rewarded buttons may be shown.
  bool rewardedButtonsAllowed() => adsVisible();

  /// What a rewarded button (any kind, including free coins) should do right now. Behind the gate; then, with a
  /// [kind], the per-kind limits (lowMoney gap / disaster, half-price cooldown / daily maximum); without one only the
  /// SDK state, inventory and an ad in progress count.
  RewardedStatus rewardedStatus({
    required bool adsUsable,
    required bool adLoaded,
    required bool busy,
    RewardedKind? kind,
    bool disasterActive = false,
  }) {
    if (!adsVisible()) return RewardedStatus.grace;
    if (!adsUsable) return RewardedStatus.unavailable;
    if (kind != null) {
      final limit = limits.statusFor(kind, disasterActive: disasterActive);
      if (limit != null) return limit;
    }
    return adLoaded && !busy ? RewardedStatus.ready : RewardedStatus.loading;
  }
}
