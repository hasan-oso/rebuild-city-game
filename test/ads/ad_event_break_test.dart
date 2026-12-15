import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart';
import 'package:omranha/ads/ad_scheduler.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

/// Plan 8.2: the automatic rewarded interstitial between main events, the grace gate, and its independence from the
/// timed scheduler (which keeps its own counter, interval and rules).
class Rig {
  Rig({this.played = 0, AdSchedulerTiming timing = const AdSchedulerTiming()}) {
    ads = FakeAdService(clock: clock, forcedAds: true, schedulerTiming: timing)..playedSeconds = () => played;
    ads.forcedHooks = AdForcedHooks(
      prompt: () async => true,
      onRewarded: () => timedRewards++,
      breakPrompt: () async {
        cards++;
        return !skip;
      },
      onBreakRewarded: () => rewards++,
    );
  }

  final FakeAdClock clock = FakeAdClock();
  late final FakeAdService ads;
  double played;
  int cards = 0, rewards = 0, timedRewards = 0;
  bool skip = false, dialog = false;
  double tap = 99;

  Future<void> play(double seconds) async {
    for (var i = 0; i < seconds.round(); i++) {
      await clock.advance(const Duration(seconds: 1));
      tap += 1;
      played += 1;
      ads.onPlayTick(1, secondsSinceLastTap: tap, dialogOpen: dialog);
      await clock.settle();
    }
  }

  Future<void> breakNow([EventBreak e = EventBreak.mainQuest]) async {
    tap = 0;
    ads.onEventBreak(e);
    await play(AdsConfig.minSecondsSinceTap + 1);
  }
}

void main() {
  const grace = AdsConfig.firstSessionNoAdsSec;

  group('grace gate', () {
    test('adsVisible is false for the first 300 s of play and every status is grace; then true', () async {
      final r = Rig();
      expect(r.ads.adsVisible, isFalse);
      for (final k in RewardedKind.values) {
        expect(r.ads.rewardedStatusFor(k), RewardedStatus.grace, reason: k.name);
        expect(await r.ads.showRewarded(k), isFalse, reason: k.name);
      }
      r.played = grace - 1.0;
      expect(r.ads.adsVisible, isFalse);
      r.played = grace.toDouble();
      expect(r.ads.adsVisible, isTrue);
      expect(r.ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
    });

    test('the grace survives a restart: it depends on the saved play seconds, not on the session', () {
      final first = Rig(played: 200);
      expect(first.ads.adsVisible, isFalse);
      final reopened = Rig(played: 200); // a new service, the same save
      expect(reopened.ads.adsVisible, isFalse);
      expect(Rig(played: 5000).ads.adsVisible, isTrue, reason: 'a migrated player who played longer has no grace');
    });

    test('listeners hear when the gate opens', () async {
      final r = Rig(played: grace - 2.0);
      var calls = 0;
      r.ads.addListener(() => calls++);
      await r.play(1);
      expect(calls, 0);
      await r.play(2);
      expect(r.ads.adsVisible, isTrue);
      expect(calls, greaterThan(0));
    });

    test('no event break and no forced ad during the grace', () async {
      final r = Rig(played: 10);
      await r.breakNow();
      expect(r.cards, 0);
      expect(r.ads.rewardedInterstitialsShown, 0);
    });
  });

  group('event break', () {
    test('after the grace a break shows the card, then the ad, and pays exactly once', () async {
      final r = Rig(played: grace + 1.0);
      await r.breakNow(EventBreak.districtUnlock);
      expect(r.cards, 1);
      expect(r.ads.rewardedInterstitialsShown, 1);
      expect(r.rewards, 1);
      await r.play(30);
      expect(r.rewards, 1);
    });

    test('skip: no ad, no reward, and it counts as offered (the gap starts)', () async {
      final r = Rig(played: grace + 1.0)..skip = true;
      await r.breakNow();
      expect(r.cards, 1);
      expect(r.ads.rewardedInterstitialsShown, 0);
      expect(r.rewards, 0);
      expect(r.ads.scheduler.breaksSkipped, 1);
      r.skip = false;
      await r.play(AdsConfig.minSecondsSinceTap + 61.0);
      await r.breakNow();
      expect(r.cards, 1, reason: 'inside the min gap: dropped for that break');
    });

    test('an ad that earned nothing pays nothing', () async {
      final r = Rig(played: grace + 1.0);
      r.ads.queue(AdScript.dismissedOnly());
      await r.breakNow();
      expect(r.ads.rewardedInterstitialsShown, 1);
      expect(r.rewards, 0);
    });

    test('no ad loaded: nothing happens at all (no card, no wait), and the event is gone', () async {
      final r = Rig(played: grace + 1.0);
      r.ads.forcedLoaded[ForcedKind.rewardedInterstitial] = false;
      await r.breakNow();
      expect(r.cards, 0);
      expect(r.ads.adFlowBusy, isFalse);
      r.ads.forcedLoaded[ForcedKind.rewardedInterstitial] = true;
      await r.play(10);
      expect(r.cards, 0, reason: 'dropped, not retried later');
    });

    test('min gap between two event breaks: the second is dropped at its break, a later one after the gap works', () async {
      final r = Rig(played: grace + 1.0);
      await r.breakNow();
      expect(r.rewards, 1);
      await r.play(AdsConfig.eventBreakMinGapSec - 10.0);
      await r.breakNow();
      expect(r.rewards, 1);
      await r.play(AdsConfig.eventBreakMinGapSec + 0.0);
      await r.breakNow();
      expect(r.rewards, 2);
    });

    test('never while a disaster is active, a dialog is open, or right after a tap', () async {
      final r = Rig(played: grace + 1.0);
      r.ads.setDisasterActive(true);
      await r.breakNow();
      expect(r.cards, 0);
      r.ads.setDisasterActive(false);
      r.dialog = true;
      r.tap = 0;
      r.ads.onEventBreak(EventBreak.mainQuest);
      await r.play(10);
      expect(r.cards, 0);
      r.dialog = false;
      r.tap = 0;
      r.ads.onEventBreak(EventBreak.mainQuest);
      await r.play(1);
      expect(r.cards, 0, reason: 'a tap one second ago');
      await r.play(4);
      expect(r.cards, 1);
    });

    test('never right after another full-screen ad: dropped inside the 300 s separation', () async {
      final r = Rig(played: grace + 1.0);
      expect(await r.ads.showRewarded(RewardedKind.freeCoins), isTrue);
      await r.breakNow();
      expect(r.cards, 0);
      expect(r.ads.rewardedInterstitialsShown, 0);
    });

    test('the timed scheduler is untouched: an event break neither resets nor consumes its counter; the scheduled ad is only delayed', () async {
      final r = Rig(played: grace + 1.0);
      await r.play(AdsConfig.forcedAdIntervalSec - 20.0);
      final before = r.ads.scheduler.activeSeconds;
      await r.breakNow();
      expect(r.rewards, 1);
      expect(r.ads.scheduler.activeSeconds, greaterThan(before), reason: 'the counter kept counting');
      await r.play(30);
      expect(r.ads.scheduler.due, isTrue);
      expect(r.ads.interstitialsShown, 0, reason: 'delayed by the 300 s separation, not cancelled');
      await r.play(AdsConfig.fullScreenGapSec + 5.0);
      r.tap = 0;
      r.ads.onNaturalMoment(AdMoment.questClaim);
      await r.play(5);
      expect(r.ads.interstitialsShown, 1);
    });
  });
}
