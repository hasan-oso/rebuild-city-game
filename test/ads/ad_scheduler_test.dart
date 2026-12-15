import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart';
import 'package:omranha/ads/ad_scheduler.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

/// Drives a FakeAdService with forced ads ON on a fake clock: play time and wall time are separate, exactly
/// like the home screen (ticks only while the game runs; the wall clock also runs while it is paused).
class Sim {
  Sim({bool grace = false, AdSchedulerTiming timing = const AdSchedulerTiming()}) {
    ads = FakeAdService(clock: clock, forcedAds: true, inGrace: grace, schedulerTiming: timing);
    ads.forcedHooks = AdForcedHooks(
      prompt: () async {
        prompts++;
        final c = promptAnswer;
        return c == null ? accept : await c.future;
      },
      onRewarded: () => rewards++,
    );
  }

  final FakeAdClock clock = FakeAdClock();
  late final FakeAdService ads;
  int prompts = 0;
  int rewards = 0;
  bool accept = true;
  Completer<bool>? promptAnswer;
  double tap = 99;
  bool dialog = false;

  int get interstitials => ads.interstitialsShown;
  int get rewardedInterstitials => ads.rewardedInterstitialsShown;
  int get shown => interstitials + rewardedInterstitials;

  /// [seconds] of active play in [step] second frames (wall clock and tap gap move with it).
  Future<void> play(double seconds, {double step = 1}) async {
    var left = seconds;
    while (left > 1e-9) {
      final dt = left < step ? left : step;
      left -= dt;
      await clock.advance(Duration(microseconds: (dt * 1e6).round()));
      tap += dt;
      ads.onPlayTick(dt, secondsSinceLastTap: tap, dialogOpen: dialog);
      await clock.settle();
    }
  }

  /// The app is paused or closed: the wall clock runs, play time does not.
  Future<void> away(Duration d) => clock.advance(d);

  void tapNow() => tap = 0;

  void moment([AdMoment m = AdMoment.questClaim]) => ads.onNaturalMoment(m);

  /// Play until the 10 min counter is over (one second before, then one second more).
  Future<void> playToDue() async {
    await play(ads.scheduler.timing.interval.inSeconds - ads.scheduler.activeSeconds - 1, step: 20);
    expect(ads.scheduler.due, isFalse);
    await play(1);
    expect(ads.scheduler.due, isTrue);
  }

  /// A quest claim and the three seconds after the tap: the ad (if allowed) starts on the last tick.
  Future<void> claimMoment() async {
    tapNow();
    moment();
    await play(3);
  }
}

void main() {
  group('alternation and the 10 minute counter', () {
    test('plain interstitial, rewarded interstitial (pre-screen first), then plain again', () async {
      final s = Sim();
      await s.play(160, step: 20);
      s.moment();
      await s.play(2);
      expect(s.shown, 0, reason: 'not due before 4 min of play, even with a moment');

      await s.playToDue();
      expect(s.shown, 0, reason: 'due, but no moment yet');
      await s.claimMoment();
      expect((s.interstitials, s.rewardedInterstitials), (1, 0));
      expect(s.prompts, 0, reason: 'a plain interstitial has no pre-screen');
      expect(s.ads.lastOutcome!.kind, AdKind.interstitial);

      await s.playToDue();
      await s.claimMoment();
      expect((s.interstitials, s.rewardedInterstitials), (1, 1));
      expect(s.prompts, 1);
      expect(s.rewards, 1, reason: 'the accepted rewarded interstitial pays once');
      expect(s.ads.lastOutcome!.kind, AdKind.rewardedInterstitial);

      await s.playToDue();
      await s.claimMoment();
      expect((s.interstitials, s.rewardedInterstitials), (2, 1));
      expect(s.ads.adFlowBusy, isFalse);
    });

    test('a rewarded interstitial closed early (no reward) pays nothing and still counts as shown', () async {
      final s = Sim();
      s.ads.queue(AdScript.dismissedOnly()); // the interstitial
      s.ads.queue(AdScript.dismissedOnly(watch: const Duration(seconds: 2))); // the rewarded interstitial
      await s.playToDue();
      await s.claimMoment();
      await s.playToDue();
      await s.claimMoment();
      await s.play(2);
      expect(s.rewardedInterstitials, 1);
      expect(s.rewards, 0);
      expect(s.ads.scheduler.activeSeconds, lessThan(10), reason: 'the counter restarted after the shown ad');
    });
  });

  group('natural moments', () {
    test('due but no moment: it keeps waiting, even for many minutes, and never forces', () async {
      final s = Sim();
      await s.playToDue();
      await s.play(600, step: 5);
      expect(s.shown, 0);
      expect(s.ads.scheduler.due, isTrue);
      s.moment(AdMoment.stageChange);
      s.tapNow();
      await s.play(3);
      expect(s.shown, 1, reason: 'the next natural moment shows it');
    });

    test('every moment kind works', () async {
      // disasterEnd is not a break for an ad (it starts the quiet minute, tested below)
      for (final m in AdMoment.values.where((m) => m != AdMoment.disasterEnd)) {
        final s = Sim();
        await s.playToDue();
        s.tapNow();
        s.moment(m);
        await s.play(3);
        expect(s.shown, 1, reason: m.name);
      }
    });

    test('a moment that is not fresh any more (player kept tapping for 16 s) shows nothing; the next one does', () async {
      final s = Sim();
      await s.playToDue();
      s.moment();
      for (var i = 0; i < 62; i++) {
        s.tapNow();
        await s.play(1);
      }
      expect(s.shown, 0);
      await s.play(3);
      expect(s.shown, 0, reason: 'the moment is stale: waiting for the next one');
      await s.claimMoment();
      expect(s.shown, 1);
    });

    test('never within 3 s of the last tap', () async {
      final s = Sim();
      await s.playToDue();
      s.tapNow();
      s.moment();
      await s.play(2.75, step: 0.25);
      expect(s.shown, 0);
      await s.play(0.25, step: 0.25);
      expect(s.shown, 1);
    });

    test('a moment right after a quest claim waits out the claim tap', () async {
      final s = Sim();
      await s.playToDue();
      s.tapNow();
      s.moment(AdMoment.questClaim);
      await s.play(1);
      expect(s.shown, 0);
      await s.play(2);
      expect(s.shown, 1);
    });

    test('never with a dialog open (the moment waits while it is open, within its window)', () async {
      final s = Sim();
      await s.playToDue();
      s.dialog = true;
      s.moment();
      await s.play(10);
      expect(s.shown, 0);
      s.dialog = false;
      await s.play(1);
      expect(s.shown, 1, reason: 'the dialog closed inside the 15 s window');
    });
  });

  group('first session and other ads', () {
    test('first-session grace: nothing while it lasts, then the next moment shows it', () async {
      final s = Sim(grace: true);
      await s.playToDue();
      await s.claimMoment();
      expect(s.shown, 0);
      s.ads.inGrace = false;
      await s.claimMoment();
      expect(s.shown, 1);
    });

    test('the real 4 minute grace (policy clock) keeps the first ad out of the first 4 minutes', () async {
      // interval 60 s so the ad is due long before the grace ends
      final clock = FakeAdClock();
      var graceLeft = 240.0;
      final scheduler = AdScheduler(
        clock: clock,
        timing: const AdSchedulerTiming(interval: Duration(seconds: 60)),
        inGrace: () => graceLeft > 0,
      );
      scheduler.tick(61);
      scheduler.moment(AdMoment.upgrade);
      expect(scheduler.due, isTrue);
      expect(scheduler.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false), isNull);
      graceLeft = 0;
      expect(scheduler.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false), ForcedKind.interstitial);
    });

    test('300 s after ANY full-screen ad (scheduler level)', () async {
      final clock = FakeAdClock();
      final scheduler = AdScheduler(clock: clock);
      scheduler.tick(AdsConfig.forcedAdIntervalSec + 1.0);
      scheduler.moment(AdMoment.upgrade);
      bool allowed() => scheduler.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false) != null;
      expect(allowed(), isTrue);
      scheduler.fullScreenEnded();
      expect(allowed(), isFalse);
      await clock.advance(const Duration(seconds: AdsConfig.fullScreenGapSec - 1));
      expect(allowed(), isFalse);
      await clock.advance(const Duration(seconds: 1));
      expect(allowed(), isTrue);
    });

    test('90 s gap at service level: a due ad right after another full-screen ad waits for a later moment', () async {
      final s = Sim(timing: const AdSchedulerTiming(interval: Duration(seconds: 60), fullScreenGap: Duration(seconds: 90)));
      await s.play(61, step: 20);
      await s.claimMoment();
      expect(s.shown, 1);
      await s.play(61, step: 20); // due again, 61 s after the first ad ended (-3 s of the claim play)
      await s.claimMoment();
      expect(s.shown, 1, reason: 'still inside the 90 s gap');
      await s.play(40, step: 20);
      await s.claimMoment();
      expect(s.shown, 2, reason: 'gap over, fresh moment');
    });

    test('an ad that is on screen blocks it (a rewarded ad the player chose is still playing)', () async {
      final s = Sim();
      await s.playToDue();
      s.ads.gate = Completer<void>().future;
      unawaited(s.ads.showRewarded(RewardedKind.incomeBoost));
      await s.clock.settle();
      expect(s.ads.fullScreenAdActive, isTrue);
      await s.claimMoment();
      expect(s.shown, 0);
      s.ads.gate = null;
      s.ads.onAppPaused();
      s.ads.onAppResumed();
      await s.clock.advance(const Duration(seconds: 9));
      expect(s.ads.fullScreenAdActive, isFalse);
    });
  });

  group('rewarded ads chosen by the player reset the counter', () {
    for (final kind in RewardedKind.values) {
      test('${kind.name}: counter back to zero, nothing due, the 300 s gap starts', () async {
        final s = Sim();
        await s.play(290, step: 10);
        expect(await s.ads.showRewarded(kind), isTrue);
        expect(s.ads.scheduler.activeSeconds, 0);
        await s.play(30, step: 10);
        await s.claimMoment();
        expect(s.shown, 0, reason: '30 s after the reset it is far from due');
        await s.playToDue();
        await s.claimMoment();
        expect(s.shown, 1);
      });
    }

    test('chosen while the forced ad is already due: the due ad is cancelled', () async {
      final s = Sim();
      await s.playToDue();
      expect(await s.ads.showRewarded(RewardedKind.freeCoins), isTrue);
      expect(s.ads.scheduler.due, isFalse);
      await s.claimMoment();
      expect(s.shown, 0);
    });

    test('a rewarded ad that failed to show does not reset anything', () async {
      final s = Sim();
      await s.play(200, step: 20);
      s.ads.queue(AdScript.failedToShow());
      expect(await s.ads.showRewarded(RewardedKind.freeCoins), isFalse);
      expect(s.ads.scheduler.activeSeconds, closeTo(200, 1));
    });

    test('closed early (no reward) still counts as a full-screen ad shown: counter reset', () async {
      final s = Sim();
      await s.play(200, step: 20);
      s.ads.queue(AdScript.dismissedOnly());
      expect(await s.ads.showRewarded(RewardedKind.questDouble), isFalse);
      expect(s.ads.scheduler.activeSeconds, 0);
    });
  });

  group('rewarded interstitial pre-screen', () {
    Future<Sim> atRewardedSlot({bool accept = true}) async {
      final s = Sim()..accept = accept;
      await s.playToDue();
      await s.claimMoment(); // the plain interstitial
      expect(s.interstitials, 1);
      await s.playToDue();
      return s;
    }

    test('waits for the player: no ad behind it, no auto-dismiss, busy while open, "Watch" starts the ad', () async {
      final s = await atRewardedSlot();
      s.promptAnswer = Completer<bool>();
      await s.claimMoment();
      expect(s.prompts, 1);
      expect(s.ads.adFlowBusy, isTrue);
      expect(s.ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.loading);
      await s.play(120, step: 10); // the player takes two minutes to read
      expect(s.ads.adFlowBusy, isTrue);
      expect(s.ads.fullScreenAdActive, isFalse);
      expect(s.rewardedInterstitials, 0);
      expect(s.prompts, 1, reason: 'not asked again while open');

      s.promptAnswer!.complete(true);
      await s.clock.settle();
      expect(s.rewardedInterstitials, 1);
      expect(s.rewards, 1);
      expect(s.ads.adFlowBusy, isFalse);
    });

    test('"No thanks": no ad, play goes on, it counts as offered (counter restarts)', () async {
      final s = await atRewardedSlot(accept: false);
      await s.claimMoment();
      expect(s.prompts, 1);
      expect(s.rewardedInterstitials, 0);
      expect(s.ads.adFlowBusy, isFalse);
      expect(s.ads.scheduler.due, isFalse);
      expect(s.ads.scheduler.activeSeconds, lessThan(10));
      expect(s.ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(await s.ads.showRewarded(RewardedKind.freeCoins), isTrue, reason: 'declining never blocks play');
    });

    test('declined twice in a row: the next rewarded-interstitial slot is a plain interstitial', () async {
      final s = Sim()..accept = false;
      final shownKinds = <AdKind>[];
      Future<void> slot() async {
        await s.playToDue();
        final before = s.shown;
        await s.claimMoment();
        if (s.shown > before) shownKinds.add(s.ads.lastOutcome!.kind);
      }

      await slot(); // 0: interstitial
      await slot(); // 1: pre-screen, declined (1)
      expect(s.prompts, 1);
      await slot(); // 2: interstitial
      await slot(); // 3: pre-screen, declined (2)
      expect(s.prompts, 2);
      expect(s.ads.scheduler.declinesInRow, 2);
      await slot(); // 4: interstitial
      expect(s.ads.scheduler.nextKind, ForcedKind.interstitial, reason: 'the rewarded slot is replaced');
      await slot(); // 5: replaced by a plain interstitial: no third pre-screen
      expect(s.prompts, 2);
      expect(s.ads.scheduler.declinesInRow, 0, reason: 'the streak starts over');
      expect(shownKinds, everyElement(AdKind.interstitial));
      expect(shownKinds, hasLength(4));
      await slot(); // 6: interstitial
      await slot(); // 7: a rewarded interstitial is offered again
      expect(s.prompts, 3);
    });

    test('an accepted one ends the decline streak', () async {
      final s = Sim()..accept = false;
      for (var i = 0; i < 2; i++) {
        await s.playToDue();
        await s.claimMoment(); // interstitial
        await s.playToDue();
        s.accept = i == 1;
        await s.claimMoment(); // pre-screen
      }
      expect(s.ads.scheduler.declinesInRow, 0);
      expect(s.rewards, 1);
    });

    test('a pre-screen nobody answers for 10 minutes counts as declined and releases everything', () async {
      final s = await atRewardedSlot();
      s.promptAnswer = Completer<bool>();
      await s.claimMoment();
      expect(s.ads.adFlowBusy, isTrue);
      await s.away(const Duration(minutes: 10));
      expect(s.ads.adFlowBusy, isFalse);
      expect(s.ads.scheduler.declinesInRow, 1);
      expect(s.rewardedInterstitials, 0);
    });

    test('no pre-screen handler (screen gone): postponed, nothing shown, nothing stuck', () async {
      final s = await atRewardedSlot();
      s.ads.forcedHooks = null;
      await s.claimMoment();
      expect(s.shown, 1);
      expect(s.ads.adFlowBusy, isFalse);
    });
  });

  group('load failures', () {
    test('a due ad whose ad is not loaded is postponed by 60 s of play, silently', () async {
      final s = Sim();
      s.ads.forcedLoaded[ForcedKind.interstitial] = false;
      await s.playToDue();
      await s.claimMoment();
      expect(s.shown, 0);
      expect(s.ads.scheduler.due, isTrue, reason: 'still due');
      expect(s.ads.adFlowBusy, isFalse);

      s.ads.forcedLoaded[ForcedKind.interstitial] = true; // the preload finished
      await s.play(20, step: 5);
      await s.claimMoment(); // ~23 s after the failure
      expect(s.shown, 0, reason: 'postponed for 60 s');
      await s.play(40, step: 5);
      await s.claimMoment(); // > 60 s
      expect(s.shown, 1);
    });

    test('an ad that fails to show postpones it the same way (and uses no slot)', () async {
      final s = Sim();
      s.ads.queue(AdScript.failedToShow());
      await s.playToDue();
      await s.claimMoment();
      expect(s.shown, 0);
      expect(s.ads.scheduler.nextKind, ForcedKind.interstitial);
      await s.play(61, step: 10);
      await s.claimMoment();
      expect(s.interstitials, 1);
    });

    test('a rewarded interstitial that is not loaded asks nothing: no pre-screen for an ad that cannot play', () async {
      final s = Sim();
      await s.playToDue();
      await s.claimMoment();
      s.ads.forcedLoaded[ForcedKind.rewardedInterstitial] = false;
      await s.playToDue();
      await s.claimMoment();
      expect(s.prompts, 0);
      expect(s.shown, 1);
    });
  });

  group('active play time only', () {
    test('paused or closed time does not count towards the 10 minutes', () async {
      final s = Sim();
      final iv = AdsConfig.forcedAdIntervalSec;
      await s.play(iv - 40, step: 20);
      await s.away(const Duration(hours: 3));
      expect(s.ads.scheduler.activeSeconds, closeTo(iv - 40, 0.01));
      await s.play(38, step: 20);
      expect(s.ads.scheduler.due, isFalse);
      await s.play(3);
      expect(s.ads.scheduler.due, isTrue);
    });
  });

  group('hook API for a screen that does not track the tap gap (onTap / setDialogOpen / onActivePlaySeconds)', () {
    test('the service tracks the tap gap and the dialog flag itself', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      for (var i = 0; i < AdsConfig.forcedAdIntervalSec ~/ 10; i++) {
        ads.onActivePlaySeconds(10); // one full interval
      }
      expect(ads.scheduler.due, isTrue);
      ads.onNaturalMoment(AdMoment.upgrade);

      ads.onTap();
      ads.onActivePlaySeconds(2.5);
      await clock.settle();
      expect(ads.interstitialsShown, 0, reason: '2.5 s after the tap');
      ads.setDialogOpen(true);
      ads.onActivePlaySeconds(1);
      await clock.settle();
      expect(ads.interstitialsShown, 0, reason: 'a dialog is open');
      ads.setDialogOpen(false);
      ads.onActivePlaySeconds(0.1);
      await clock.settle();
      expect(ads.interstitialsShown, 1);
      expect(ads.scheduler.activeSeconds, lessThan(5));
    });

    test('a tap right before the check pushes the ad back by another 3 s', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      ads.onActivePlaySeconds(AdsConfig.forcedAdIntervalSec.toDouble());
      ads.onNaturalMoment(AdMoment.questClaim);
      ads.onTap();
      ads.onActivePlaySeconds(2);
      ads.onTap(); // the player is still tapping
      ads.onActivePlaySeconds(2);
      await clock.settle();
      expect(ads.interstitialsShown, 0);
      ads.onActivePlaySeconds(1);
      await clock.settle();
      expect(ads.interstitialsShown, 1);
    });

    test('plain FakeAdService (forced ads off) ignores all hook calls', () {
      final ads = FakeAdService();
      ads.onTap();
      ads.setDialogOpen(true);
      ads.onActivePlaySeconds(1000);
      ads.onNaturalMoment(AdMoment.upgrade);
      expect(ads.scheduler.playSeconds, 0);
    });
  });

  group('disaster: no forced ad while a disaster is active', () {
    test('a due ad with a fresh moment and an idle player still waits; the disasterEnd moment releases it', () async {
      final s = Sim();
      await s.playToDue();
      s.ads.setDisasterActive(true);
      expect(s.ads.disasterActive, isTrue);
      await s.claimMoment(); // would start right now without a disaster
      expect(s.shown, 0);
      await s.play(120, step: 5);
      s.moment(AdMoment.upgrade);
      await s.play(10);
      expect(s.shown, 0, reason: 'a disaster blocks both formats however many moments come');
      expect(s.ads.scheduler.due, isTrue, reason: 'still due, never dropped');

      s.ads.setDisasterActive(false);
      s.tapNow();
      s.moment(AdMoment.disasterEnd);
      await s.play(3);
      expect(s.shown, 0, reason: 'the end of an emergency starts a quiet minute (plan 3.3), it is not a break for an ad');
      await s.play(AdsConfig.afterEmergencyQuietSec.toDouble(), step: 5);
      await s.claimMoment();
      expect(s.shown, 1, reason: 'after the quiet minute the next natural moment shows the due ad');
    });

    test('it blocks the rewarded interstitial too, and nothing is paid', () async {
      final s = Sim();
      await s.playToDue();
      await s.claimMoment(); // slot 0: the plain interstitial
      await s.playToDue(); // slot 1: rewarded interstitial
      s.ads.setDisasterActive(true);
      await s.claimMoment();
      expect((s.prompts, s.rewardedInterstitials, s.rewards), (0, 0, 0), reason: 'no pre-screen either');
      s.ads.setDisasterActive(false);
      await s.claimMoment();
      expect((s.prompts, s.rewardedInterstitials, s.rewards), (1, 1, 1));
    });

    test('a disaster that starts while the pre-screen is open: an accepted ad is not shown, nothing paid, postponed', () async {
      final s = Sim();
      await s.playToDue();
      await s.claimMoment();
      await s.playToDue();
      s.promptAnswer = Completer<bool>();
      await s.claimMoment();
      expect(s.prompts, 1);
      expect(s.ads.adFlowBusy, isTrue, reason: 'the pre-screen is open');

      s.ads.setDisasterActive(true);
      s.promptAnswer!.complete(true); // the player pressed "Watch ad" just as the disaster began
      await s.clock.settle();
      expect((s.rewardedInterstitials, s.rewards), (0, 0));
      expect(s.ads.adFlowBusy, isFalse, reason: 'released');
      expect(s.ads.scheduler.due, isTrue);
      expect(s.ads.scheduler.declinesInRow, 0, reason: 'not a decline');

      await s.play(60, step: 5); // the 60 s postponement
      s.ads.setDisasterActive(false);
      await s.claimMoment();
      expect((s.rewardedInterstitials, s.rewards), (1, 1));
    });

    test('rewarded buttons the player chooses are not forced ads: emergencyHelp works during a disaster', () async {
      final s = Sim();
      s.ads.setDisasterActive(true);
      expect(await s.ads.showRewarded(RewardedKind.emergencyHelp), isTrue);
      await s.clock.advance(const Duration(seconds: 46)); // the 45 s gap between two rewarded ads
      expect(await s.ads.showRewarded(RewardedKind.freeCoins), isTrue);
    });

    test('pure scheduler: check is null with disasterActive, whatever else is true', () {
      final sch = AdScheduler();
      sch.tick(AdsConfig.forcedAdIntervalSec + 1.0);
      sch.moment(AdMoment.upgrade);
      expect(sch.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false, disasterActive: true), isNull);
      expect(sch.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false), ForcedKind.interstitial);
    });

    test('the flag defaults to false, the setter is idempotent and notifies once per change', () {
      final ads = FakeAdService();
      var notes = 0;
      ads.addListener(() => notes++);
      expect(ads.disasterActive, isFalse);
      ads.setDisasterActive(false);
      expect(notes, 0);
      ads.setDisasterActive(true);
      ads.setDisasterActive(true);
      expect(notes, 1);
      ads.setDisasterActive(false);
      expect((ads.disasterActive, notes), (false, 2));
      ads.dispose();
    });
  });

  group('defaults', () {
    test('forced ads are off in a plain FakeAdService: ticks and moments are ignored', () async {
      final ads = FakeAdService();
      ads.onPlayTick(1000, secondsSinceLastTap: 99, dialogOpen: false);
      ads.onNaturalMoment(AdMoment.questClaim);
      ads.onPlayTick(1, secondsSinceLastTap: 99, dialogOpen: false);
      expect(ads.interstitialsShown + ads.rewardedInterstitialsShown, 0);
      expect(ads.scheduler.due, isFalse);
    });

    test('scheduler numbers come from AdsConfig: 10 min, 300 s, 3 s, 2 declines', () {
      const t = AdSchedulerTiming();
      expect(t.interval, const Duration(minutes: 10));
      expect(t.afterEmergencyQuiet, const Duration(seconds: 60));
      expect(t.fullScreenGap, const Duration(seconds: 300));
      expect(t.tapGap, const Duration(seconds: 3));
      expect(t.postpone, const Duration(seconds: 60));
      expect(t.declinesBeforePlain, 2);
    });
  });

  group('AdScheduler (pure)', () {
    test('tick ignores zero, negative, NaN and infinite steps', () {
      final s = AdScheduler();
      s.tick(0);
      s.tick(-5);
      s.tick(double.nan);
      s.tick(double.infinity);
      expect(s.playSeconds, 0);
      s.tick(1.5);
      expect(s.playSeconds, 1.5);
    });

    test('the counter stops at the interval while the ad waits; due stays true', () {
      final s = AdScheduler();
      s.tick(AdsConfig.forcedAdIntervalSec - 0.1);
      expect(s.due, isFalse);
      s.tick(0.2);
      expect(s.due, isTrue);
      s.tick(1000);
      expect(s.activeSeconds, AdsConfig.forcedAdIntervalSec);
    });

    test('NaN tap gap is refused', () {
      final s = AdScheduler();
      s.tick(AdsConfig.forcedAdIntervalSec + 1.0);
      s.moment(AdMoment.upgrade);
      expect(s.check(secondsSinceLastTap: double.nan, dialogOpen: false, adBusy: false), isNull);
      expect(s.check(secondsSinceLastTap: 3, dialogOpen: false, adBusy: false), ForcedKind.interstitial);
    });

    test('a clock moved back does not block ads for the whole shift', () {
      final clock = _ManualClock(DateTime.utc(2026, 1, 1, 12));
      final s = AdScheduler(clock: clock);
      s.tick(AdsConfig.forcedAdIntervalSec + 1.0);
      s.moment(AdMoment.upgrade);
      bool allowed() => s.check(secondsSinceLastTap: 99, dialogOpen: false, adBusy: false) != null;
      s.fullScreenEnded();
      clock.now_ = clock.now_.subtract(const Duration(hours: 5));
      expect(allowed(), isFalse); // the stamp lies in the future: restarted from now
      clock.now_ = clock.now_.add(const Duration(seconds: AdsConfig.fullScreenGapSec));
      expect(allowed(), isTrue);
    });

    test('slots alternate and the decline rule is exactly "twice in a row"', () {
      final s = AdScheduler();
      expect(s.nextKind, ForcedKind.interstitial);
      s.forcedShown(ForcedKind.interstitial);
      expect(s.nextKind, ForcedKind.rewardedInterstitial);
      s.declined();
      expect(s.nextKind, ForcedKind.interstitial);
      s.forcedShown(ForcedKind.interstitial);
      expect(s.nextKind, ForcedKind.rewardedInterstitial);
      s.declined();
      s.forcedShown(ForcedKind.interstitial);
      expect(s.slotKind, ForcedKind.rewardedInterstitial);
      expect(s.nextKind, ForcedKind.interstitial);
      s.forcedShown(ForcedKind.interstitial);
      expect(s.declinesInRow, 0);
      expect(s.slotKind, ForcedKind.interstitial);
    });
  });
}

/// A clock the test can set to any time (including backwards); it never fires timers.
class _ManualClock extends AdClock {
  _ManualClock(this.now_);
  DateTime now_;

  @override
  DateTime now() => now_;

  @override
  Timer schedule(Duration after, void Function() callback) => Timer(after, callback);
}
