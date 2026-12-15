import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart';
import 'package:omranha/ads/ad_scheduler.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

/// Fake-service stress of the plan 8.2 event-break flow: 500 breaks with random scripts (every callback sequence the
/// flow knows), random skips, load failures and disasters. Never stuck, the reward exactly once and only when earned,
/// nothing shown when there is no ad / a disaster / a skip, and it always ends at the time the state machine says.
void main() {
  for (final seed in [11, 20261212]) {
    test('event-break stress, seed $seed: 500 cycles', () async {
      final rng = math.Random(seed);
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true)..playedSeconds = () => 1e6;
      var rewards = 0, cards = 0;
      var skip = false;
      ads.forcedHooks = AdForcedHooks(
        prompt: () async => true,
        onRewarded: () {},
        breakPrompt: () async {
          cards++;
          return !skip;
        },
        onBreakRewarded: () => rewards++,
      );
      var shown = 0, paid = 0, expectedPaid = 0, skipped = 0, dropped = 0;
      for (var i = 0; i < 500; i++) {
        final label = 'cycle $i';
        skip = rng.nextInt(6) == 0;
        final noAd = !skip && rng.nextInt(10) == 0;
        final disaster = !skip && !noAd && rng.nextInt(12) == 0;
        final script = AdScript.random(rng);
        if (noAd) ads.forcedLoaded[ForcedKind.rewardedInterstitial] = false;
        if (disaster) ads.setDisasterActive(true);
        final queuedHere = !skip && !noAd && !disaster;
        if (queuedHere) ads.queue(script);
        final cardsBefore = cards, rewardsBefore = rewards, shownBefore = ads.rewardedInterstitialsShown;

        await clock.advance(const Duration(seconds: AdsConfig.eventBreakSeparationSec + 10));
        ads.onPlayTick(AdsConfig.eventBreakMinGapSec + 10.0, secondsSinceLastTap: 99, dialogOpen: false);
        ads.onEventBreak(EventBreak.values[rng.nextInt(EventBreak.values.length)]);
        final start = clock.elapsed;
        ads.onPlayTick(0.05, secondsSinceLastTap: 99, dialogOpen: false);
        await clock.settle();
        var guard = 0;
        while ((ads.adFlowBusy || ads.fullScreenAdActive) && guard++ < 50) {
          if (!await clock.step()) break;
        }
        final took = clock.elapsed - start;
        expect(ads.adFlowBusy, isFalse, reason: '$label: stuck');
        expect(ads.fullScreenAdActive, isFalse, reason: label);
        final shownNow = ads.rewardedInterstitialsShown - shownBefore;
        final granted = rewards - rewardsBefore;
        if (noAd) {
          expect(cards, cardsBefore, reason: '$label: no card without an ad');
          expect(shownNow + granted, 0, reason: label);
          dropped++;
        } else if (disaster) {
          expect(cards, cardsBefore, reason: '$label: no card during a disaster');
          expect(shownNow + granted, 0, reason: label);
          ads.setDisasterActive(false);
          dropped++;
        } else if (skip) {
          expect(cards, cardsBefore + 1, reason: label);
          expect(shownNow + granted, 0, reason: '$label: a skip is free');
          expect(took, Duration.zero, reason: label);
          skipped++;
        } else if (script.shows) {
          expect(shownNow, 1, reason: '$label ${script.name}');
          expect(took, script.releaseAt, reason: '$label ${script.name}');
          expect(granted, script.earns ? 1 : 0, reason: '$label ${script.name}: reward exactly once, only when earned');
          shown++;
          if (script.earns) expectedPaid++;
          paid += granted;
        } else {
          expect(granted, 0, reason: '$label ${script.name}: nothing earned');
          ads.scripts.remove(script);
        }
        ads.forcedLoaded[ForcedKind.rewardedInterstitial] = true;
      }
      expect(paid, expectedPaid);
      expect(shown, greaterThan(250));
      expect(clock.pendingTimers, 0, reason: 'no timer left behind');
      // ignore: avoid_print
      print('event-break stress seed $seed: shown $shown, paid $paid, skipped $skipped, dropped $dropped');
    });
  }
}
