import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_policy.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

void main() {
  late DateTime clock;
  late AdPolicy policy;

  void advance(int seconds) => clock = clock.add(Duration(seconds: seconds));

  setUp(() {
    clock = DateTime(2026, 1, 1, 12);
    policy = AdPolicy(now: () => clock);
  });

  group('grace = first 5 minutes of ACTIVE PLAY (plan 8.2), one gate', () {
    double played = 0;
    setUp(() {
      played = 0;
      policy.playedSeconds = () => played;
    });

    test('a new player is in grace until 300 s of play, then ads are visible', () {
      expect(policy.adsVisible(), isFalse);
      expect(policy.inGrace, isTrue);
      expect(policy.rewardedButtonsAllowed(), isFalse);
      played = AdsConfig.firstSessionNoAdsSec - 1.0;
      expect(policy.adsVisible(), isFalse);
      played = AdsConfig.firstSessionNoAdsSec.toDouble();
      expect(policy.adsVisible(), isTrue);
      expect(policy.graceRemaining(), Duration.zero);
    });

    test('wall-clock time does not count, only play time (closing and reopening keeps the grace)', () {
      played = 100;
      advance(3600 * 5);
      expect(policy.inGrace, isTrue);
      expect(policy.graceRemaining(), Duration(seconds: AdsConfig.firstSessionNoAdsSec - 100));
    });

    test('an existing player who already played longer has no grace', () {
      played = 50000;
      expect(policy.adsVisible(), isTrue);
    });

    test('every rewarded status is grace behind the gate, whatever the kind', () {
      for (final k in RewardedKind.values) {
        expect(policy.rewardedStatus(adsUsable: true, adLoaded: true, busy: false, kind: k), RewardedStatus.grace, reason: k.name);
      }
      played = 700;
      expect(policy.rewardedStatus(adsUsable: true, adLoaded: true, busy: false), RewardedStatus.ready);
    });

    test('without a wired play-time source there is no grace', () {
      policy.playedSeconds = null;
      expect(policy.adsVisible(), isTrue);
    });
  });

  group('rewarded status (free coins and every other rewarded kind)', () {
    RewardedStatus status({bool usable = true, bool loaded = true, bool busy = false}) =>
        policy.rewardedStatus(adsUsable: usable, adLoaded: loaded, busy: busy);

    test('ready from minute 0 of the first session with an ad loaded', () {
      expect(status(), RewardedStatus.ready);
      advance(3600);
      expect(status(), RewardedStatus.ready);
    });

    test('status reflects state directly without grace period', () {
      expect(status(usable: false), RewardedStatus.unavailable);
      expect(status(loaded: false), RewardedStatus.loading);
      expect(status(busy: true), RewardedStatus.loading);
    });

    test('ready right away in a later session', () {
      expect(status(), RewardedStatus.ready);
    });

    test('no ad loaded or another ad in progress = loading; ads that cannot run = unavailable', () {
      expect(status(loaded: false), RewardedStatus.loading);
      expect(status(busy: true), RewardedStatus.loading);
      expect(status(usable: false, loaded: false), RewardedStatus.unavailable);
    });

    test('asking for the status has no side effects (the rewarded button is never paced)', () {
      for (var i = 0; i < 5; i++) {
        expect(status(), RewardedStatus.ready);
      }
    });

    test('with a kind, only the disaster rule applies (after grace and usability, before inventory); no cooldown, no cap', () {
      RewardedStatus of(RewardedKind k, {bool loaded = true, bool usable = true, bool disaster = false}) =>
          policy.rewardedStatus(adsUsable: usable, adLoaded: loaded, busy: false, kind: k, disasterActive: disaster);

      expect(of(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(of(RewardedKind.lowMoney, disaster: true), RewardedStatus.unavailable);
      expect(of(RewardedKind.emergencyHelp, disaster: true), RewardedStatus.ready);
      expect(of(RewardedKind.freeCoins, disaster: true), RewardedStatus.ready);

      // no cooldown, no daily cap: any number of ended ads leaves every kind ready at once (owner order 2026-12-12)
      for (var i = 0; i < 30; i++) {
        policy.limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: true);
        policy.limits.recordEnded(RewardedKind.halfPriceUpgrade, shown: true, earned: true);
        policy.limits.recordEnded(RewardedKind.freeCoins, shown: true, earned: true);
      }
      expect(of(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(of(RewardedKind.lowMoney, usable: false), RewardedStatus.unavailable);
      expect(of(RewardedKind.halfPriceUpgrade), RewardedStatus.ready);
      expect(of(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(of(RewardedKind.halfPriceUpgrade, loaded: false), RewardedStatus.loading);
    });

    test('disaster makes lowMoney unavailable without grace period', () {
      expect(
        policy.rewardedStatus(adsUsable: true, adLoaded: true, busy: false, kind: RewardedKind.lowMoney, disasterActive: true),
        RewardedStatus.unavailable,
      );
    });

    test('the policy owns the limits and the counters (injectable)', () {
      final counters = AdCounters(halfPriceDay: '2026-01-01', halfPriceCount: 8, todayDayKey: '2026-01-01');
      final p = AdPolicy(now: () => clock, counters: counters);
      expect(identical(p.limits.counters, counters), isTrue);
    });

    test('free coins is one more RewardedKind with no pacing of its own', () {
      expect(RewardedKind.values, contains(RewardedKind.freeCoins));
    });
  });
}
