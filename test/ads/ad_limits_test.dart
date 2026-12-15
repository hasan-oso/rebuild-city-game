import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart' show FakeAdClock;
import 'package:omranha/ads/ad_limits.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

/// Owner order 2026-12-12: the player's OPTIONAL rewarded buttons have no timing rules at all. No cooldown, no daily or
/// session cap, no "wait N minutes" state: any number of views in a row. (These tests replace the old tests of the
/// 45 s global gap, the lowMoney gap / daily maximum, the free-coins cooldown and the half-price cooldown / daily maximum.)
void main() {
  group('AdCounters', () {
    test('start empty and in memory; copy is independent; onChanged is optional', () {
      final c = AdCounters();
      expect((c.halfPriceDay, c.halfPriceCount, c.halfPriceLastMs), ('', 0, 0));
      final d = AdCounters(halfPriceDay: '2026-01-01', halfPriceCount: 3, halfPriceLastMs: 5).copy();
      d.halfPriceCount = 9;
      expect(AdCounters(halfPriceCount: 3).copy().halfPriceCount, 3);
      expect(d.halfPriceDay, '2026-01-01');
    });
  });

  group('RewardedLimits has no pacing left', () {
    test('after any number of ended ads every kind still has no verdict (nothing holds it back)', () {
      final l = RewardedLimits();
      for (var i = 0; i < 50; i++) {
        for (final k in RewardedKind.values) {
          l.recordEnded(k, shown: true, earned: true);
          expect(l.statusFor(k), isNull, reason: '${k.name} #$i');
        }
      }
    });

    test('the only context rule left: the low-money offer does not apply during a disaster', () {
      final l = RewardedLimits();
      expect(l.statusFor(RewardedKind.lowMoney, disasterActive: true), RewardedStatus.unavailable);
      expect(l.statusFor(RewardedKind.lowMoney), isNull);
      for (final k in RewardedKind.values.where((k) => k != RewardedKind.lowMoney)) {
        expect(l.statusFor(k, disasterActive: true), isNull, reason: k.name);
      }
    });
  });

  group('service level (FakeAdService on a fake clock)', () {
    late FakeAdClock clock;
    late FakeAdService ads;

    setUp(() {
      clock = FakeAdClock();
      ads = FakeAdService(clock: clock);
    });
    tearDown(() => ads.dispose());

    test('10 optional views in a row of every kind, with 10 rewards each and no waiting in between', () async {
      for (final k in RewardedKind.values) {
        var rewards = 0;
        for (var i = 0; i < 10; i++) {
          expect(ads.rewardedStatusFor(k), RewardedStatus.ready, reason: '${k.name} before view $i');
          if (await ads.showRewarded(k)) rewards++;
        }
        expect(rewards, 10, reason: k.name);
      }
      expect(ads.rewardedShown, 10 * RewardedKind.values.length);
      expect(clock.pendingTimers, 0, reason: 'no gap timer');
    });

    test('a view right after a forced ad or another optional view is not held back (it is the forced ad that waits)', () async {
      final f = FakeAdService(clock: clock, forcedAds: true);
      f.forcedHooks = AdForcedHooks(prompt: () async => true, onRewarded: () {});
      expect(await f.showRewarded(RewardedKind.freeCoins), isTrue);
      expect(f.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(await f.showRewarded(RewardedKind.freeCoins), isTrue);
      f.dispose();
    });

    test('while one view is on screen the next button shows loading, then ready again at once', () async {
      final gate = Completer<void>();
      ads.gate = gate.future;
      final first = ads.showRewarded(RewardedKind.incomeBoost);
      await clock.settle();
      expect(ads.rewardedStatusFor(RewardedKind.incomeBoost), RewardedStatus.loading);
      gate.complete();
      expect(await first, isTrue);
      await clock.settle();
      expect(ads.rewardedStatusFor(RewardedKind.incomeBoost), RewardedStatus.ready);
    });

    test('lowMoney: never during a disaster (the offer does not apply), back right after; emergencyHelp still works', () async {
      ads.setDisasterActive(true);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.unavailable);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isFalse);
      expect(await ads.showRewarded(RewardedKind.emergencyHelp), isTrue);
      ads.setDisasterActive(false);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isTrue);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isTrue);
    });

    test('the first-session grace window still wins over everything', () async {
      final grace = FakeAdService(inGrace: true, clock: clock);
      for (final k in RewardedKind.values) {
        expect(grace.rewardedStatusFor(k), RewardedStatus.grace, reason: k.name);
      }
      grace.dispose();
    });
  });

  group('legacy entry points (old UI call sites keep compiling)', () {
    test('FakeAdService keeps its flags and fields; the old offers never show an ad and answer false', () async {
      final ads = FakeAdService(available: true, grantsReward: true, inGrace: false, off: false);
      ads.gate = null;
      expect(
        await ads.maybeOfferRewardedInterstitial(
          prompt: () async => true,
          secondsSinceLastTap: 99,
          dialogOpen: false,
        ),
        isFalse,
      );
      expect(await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: false), isFalse);
      expect(ads.offers, 1);
      expect(ads.interstitialsShown, 0);
      expect(ads.rewardedShown, 0);
      expect(ads.rewardedKinds, isEmpty);
      expect(ads.privacyOptionsRequired, isFalse);
      await ads.showPrivacyOptions();
      await ads.init();
      ads.dispose();
    });

    test('a legacy call is a natural moment: a due forced ad starts through the scheduler, not through the return value', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      addTearDown(ads.dispose);
      ads.forcedHooks = AdForcedHooks(prompt: () async => true, onRewarded: () {});
      ads.onActivePlaySeconds(AdsConfig.forcedAdIntervalSec.toDouble()); // 10 min of active play: due, but no moment yet
      await clock.settle();
      expect(ads.interstitialsShown, 0);
      expect(await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: false), isFalse);
      await clock.settle();
      expect(ads.interstitialsShown, 1);
    });

    test('a legacy call with a dialog open or a fresh tap starts nothing', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      addTearDown(ads.dispose);
      ads.onActivePlaySeconds(AdsConfig.forcedAdIntervalSec.toDouble());
      await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: true);
      await ads.maybeShowInterstitial(secondsSinceLastTap: 1, dialogOpen: false);
      await clock.settle();
      expect(ads.interstitialsShown, 0);
    });

    test('the SDK-free surface is importable from ad_service.dart: AdService, RewardedKind, RewardedStatus, AdCounters', () {
      final AdService ads = FakeAdService();
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(ads.counters, isA<AdCounters>());
      expect(AdMoment.values, [
        AdMoment.questClaim,
        AdMoment.upgrade,
        AdMoment.stageChange,
        AdMoment.offlineReturn,
        AdMoment.disasterEnd,
        AdMoment.dialogClosed,
      ]);
      ads.dispose();
    });
  });

  test('a never-ending ad does not leave anything half-written and is released after the app returns', () async {
    final clock = FakeAdClock();
    final ads = FakeAdService(clock: clock)..gate = Completer<void>().future; // never ends
    unawaited(ads.showRewarded(RewardedKind.halfPriceUpgrade));
    await clock.settle();
    expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
    ads.onAppPaused();
    await clock.advance(const Duration(seconds: 3));
    ads.onAppResumed();
    await clock.advance(const Duration(seconds: 8));
    expect(ads.fullScreenAdActive, isFalse);
    ads.dispose();
  });
}
