import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart' show FakeAdClock;
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

void main() {
  group('AdsConfig', () {
    test('default builds use Google TEST units, the store build (LIVE_ADS) the owner units', () {
      final prefix = AdsConfig.live ? 'ca-app-pub-0000000000000000/' : 'ca-app-pub-3940256099942544/';
      for (final id in [
        AdsConfig.rewardedId,
        AdsConfig.rewardedInterstitialId,
        AdsConfig.interstitialId,
        AdsConfig.freeCoinsId,
      ]) {
        expect(id, startsWith(prefix));
      }
      expect(AdsConfig.androidAppId, startsWith('ca-app-pub-0000000000000000~'));
      if (!AdsConfig.live) {
        expect(AdsConfig.freeCoinsId, AdsConfig.rewardedId, reason: 'test build shares the test rewarded unit');
      }
    });
  });

  group('UMP test switches', () {
    test('are off unless a test build asks for them (never in the store build)', () {
      expect(AdsConfig.umpDebugEea, isFalse);
      expect(AdsConfig.umpTestDevice, isEmpty);
    });
  });

  group('rewarded kinds', () {
    // lowMoney / halfPriceUpgrade have their own limits (test/ads/ad_limits_test.dart); emergencyHelp has none.
    const userKinds = [RewardedKind.lowMoney, RewardedKind.halfPriceUpgrade, RewardedKind.emergencyHelp, RewardedKind.autoCollect, RewardedKind.freeUpgradeAll];

    test('lowMoney, halfPriceUpgrade, emergencyHelp and autoCollect exist next to the old kinds', () {
      expect(RewardedKind.values, containsAll(<RewardedKind>[...userKinds, RewardedKind.freeCoins]));
      expect(RewardedKind.values, hasLength(13), reason: 'update when a rewarded kind is added or removed');
    });

    test('only freeCoins has its own unit (unit 2); every other kind uses the shared rewarded unit', () {
      for (final k in RewardedKind.values) {
        expect(k.usesFreeCoinsUnit, k == RewardedKind.freeCoins, reason: k.name);
        expect(k.unitId, k == RewardedKind.freeCoins ? AdsConfig.freeCoinsId : AdsConfig.rewardedId, reason: k.name);
      }
      for (final k in userKinds) {
        expect(k.unitId, AdsConfig.rewardedId, reason: k.name);
      }
    });

    test('user-initiated like freeCoins: ready, paid once, recorded, and never held back by forced-ad pacing', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(forcedAds: true, clock: clock);
      // a forced ad was just due and is waiting for a moment: the rewarded kinds do not care
      ads.onPlayTick(400, secondsSinceLastTap: 0, dialogOpen: true);
      for (final k in userKinds) {
        expect(ads.rewardedStatusFor(k), RewardedStatus.ready, reason: k.name);
        expect(await ads.showRewarded(k), isTrue, reason: k.name);
      }
      expect(ads.rewardedKinds, userKinds);
    });

    test('hidden in the first-session grace window, loading without an ad, unavailable when ads cannot run', () async {
      for (final k in userKinds) {
        expect(FakeAdService(inGrace: true).rewardedStatusFor(k), RewardedStatus.grace, reason: k.name);
        expect(await FakeAdService(inGrace: true).showRewarded(k), isFalse, reason: k.name);
        expect(FakeAdService(available: false).rewardedStatusFor(k), RewardedStatus.loading, reason: k.name);
        expect(FakeAdService(off: true).rewardedStatusFor(k), RewardedStatus.unavailable, reason: k.name);
      }
    });

    test('a closed ad earns nothing, another request while one plays is refused', () async {
      final closed = FakeAdService(grantsReward: false);
      expect(await closed.showRewarded(RewardedKind.emergencyHelp), isFalse);
      final ads = FakeAdService();
      ads.gate = Completer<void>().future;
      unawaited(ads.showRewarded(RewardedKind.lowMoney));
      expect(ads.rewardedStatusFor(RewardedKind.emergencyHelp), RewardedStatus.loading);
      expect(await ads.showRewarded(RewardedKind.emergencyHelp), isFalse);
      ads.dispose();
    });
  });

  group('FakeAdService', () {
    test('grants the free-coins reward and records the kind', () async {
      final ads = FakeAdService();
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.freeCoins), isTrue);
      expect(ads.rewardedShown, 1);
      expect(ads.rewardedKinds, [RewardedKind.freeCoins]);
    });

    test('a closed ad earns nothing', () async {
      final ads = FakeAdService(grantsReward: false);
      expect(await ads.showRewarded(RewardedKind.freeCoins), isFalse);
    });

    test('grace hides it and refuses to show', () async {
      final ads = FakeAdService(inGrace: true);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.grace);
      expect(ads.rewardedAvailable, isFalse);
      expect(await ads.showRewarded(RewardedKind.freeCoins), isFalse);
      expect(ads.rewardedShown, 0);
    });

    test('no inventory = loading, ads off = unavailable', () async {
      expect(FakeAdService(available: false).rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.loading);
      expect(FakeAdService(off: true).rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.unavailable);
      expect(await FakeAdService(available: false).showRewarded(RewardedKind.freeCoins), isFalse);
    });

    test('a second request while an ad is playing is refused', () async {
      final ads = FakeAdService();
      final gate = Future<void>.delayed(const Duration(milliseconds: 10));
      ads.gate = gate;
      final first = ads.showRewarded(RewardedKind.freeCoins);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.loading);
      expect(await ads.showRewarded(RewardedKind.freeCoins), isFalse);
      expect(await first, isTrue);
      expect(ads.rewardedShown, 1);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready, reason: 'no cooldown: ready again at once');
    });

    test('a rewarded ad resets the forced-ad counter but starts no forced ad by itself', () async {
      final ads = FakeAdService(forcedAds: true);
      ads.onPlayTick(200, secondsSinceLastTap: 99, dialogOpen: false);
      await ads.showRewarded(RewardedKind.freeCoins);
      expect(ads.scheduler.activeSeconds, 0);
      expect(ads.interstitialsShown, 0);
      expect(ads.rewardedInterstitialsShown, 0);
    });
  });
}
