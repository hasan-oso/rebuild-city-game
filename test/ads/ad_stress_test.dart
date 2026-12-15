import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart';
import 'package:omranha/ads/ad_scheduler.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';

/// Awaits a future on the fake clock and remembers when (fake time) and with what it completed.
class _Probe<T> {
  _Probe(this.clock, Future<T> future) {
    future.then((v) {
      done = true;
      value = v;
      at = clock.elapsed;
    });
  }

  final FakeAdClock clock;
  bool done = false;
  T? value;
  Duration? at;

  Future<void> drive(Duration limit) async {
    final until = clock.elapsed + limit;
    await clock.settle();
    while (!done && clock.elapsed <= until) {
      if (!await clock.step()) break;
    }
    await clock.settle();
  }
}

/// The latest signal of [s] that lets the UI be released early (a dismiss / failure / resume) at or before [end].
Duration _lastReleasingSignal(AdScript s, Duration end) {
  var last = Duration.zero;
  for (final step in s.steps) {
    final releasing = step.signal == AdSignal.dismissed || step.signal == AdSignal.failedToShow || step.signal == AdSignal.resume;
    if (releasing && step.at <= end && step.at > last) last = step.at;
  }
  return last;
}

const _resumeLimit = Duration(seconds: 8);
const _hardCap = Duration(minutes: 3);

/// A job in the mixed run: one rewarded ad of a kind (the player pressed a button) or the next forced slot.
class _Job {
  const _Job.rewarded(this.kind) : forced = false;
  const _Job.forced()
      : kind = null,
        forced = true;
  final RewardedKind? kind;
  final bool forced;
}

void main() {
  for (final seed in <int>[20261025, 7]) {
    test('stress, seed $seed: 500 cycles per ad kind, rewarded and forced mixed in random order, never freeze', () async {
      final rng = math.Random(seed);
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);

      // The pre-screen the "player" answers (a fresh coin flip per slot) and the reward it grants.
      var accept = true;
      var rewardCalls = 0;
      var prompts = 0;
      ads.forcedHooks = AdForcedHooks(
        prompt: () async {
          prompts++;
          return accept;
        },
        onRewarded: () => rewardCalls++,
      );

      // 500 rewarded ads for every RewardedKind, plus enough forced slots to show >= 500 of each forced kind.
      final jobs = <_Job>[
        for (final k in RewardedKind.values)
          for (var i = 0; i < 500; i++) _Job.rewarded(k),
        for (var i = 0; i < 2800; i++) const _Job.forced(),
      ]..shuffle(rng);

      final seen = <String, int>{};
      var paid = 0; // what the UI grants for rewarded buttons: once per true answer
      var expectedPaid = 0;
      var rewardedShown = 0;
      var preShowFailures = 0;
      var capReleases = 0;
      var interstitialsShown = 0;
      var rewardedInterstitialsShown = 0;
      var expectedForcedRewards = 0;
      var declines = 0;
      var postponed = 0;
      var disasterBlocked = 0; // forced slots that a disaster held back
      var disasterRefusals = 0; // lowMoney buttons a disaster hid
      final cycles = <RewardedKind, int>{};
      final shownByKind = <RewardedKind, int>{};

      for (var i = 0; i < jobs.length; i++) {
        final job = jobs[i];
        final label = 'cycle $i ${job.forced ? 'forced' : job.kind!.name}';

        if (!job.forced) {
          final rk = job.kind!;
          cycles.update(rk, (n) => n + 1, ifAbsent: () => 1);
          // No cooldown and no cap on optional ads (owner order 2026-12-12): the next cycle starts at once, no time passes;
          // only a lowMoney button during a disaster must be hidden and refused.
          if (rk == RewardedKind.lowMoney && rng.nextInt(10) == 0) {
            ads.setDisasterActive(true);
            expect(ads.rewardedStatusFor(rk), RewardedStatus.unavailable, reason: label);
            final before = ads.rewardedShown;
            expect(await ads.showRewarded(rk), isFalse, reason: label);
            expect(ads.rewardedShown, before, reason: label);
            ads.setDisasterActive(false);
            disasterRefusals++;
            continue;
          }
          expect(ads.rewardedStatusFor(rk), isNot(RewardedStatus.unavailable), reason: '$label: limits left open');
          // No ad loaded: silent, nothing paid, never stuck.
          if (rng.nextInt(10) == 0) {
            ads.available = false;
            expect(ads.rewardedStatusFor(rk), RewardedStatus.loading, reason: label);
            expect(await ads.showRewarded(rk), isFalse, reason: label);
            ads.available = true;
            preShowFailures++;
            continue;
          }
          final script = AdScript.random(rng);
          seen.update(script.name, (n) => n + 1, ifAbsent: () => 1);
          ads.queue(script);
          final start = clock.elapsed;
          final probe = _Probe<bool>(clock, ads.showRewarded(rk));
          await clock.settle();
          if (script.releaseAt > Duration.zero && !script.throwsOnShow) {
            // While the ad is up no button is ready: disabled ("loading"), or hidden when its daily maximum is used up.
            expect(ads.fullScreenAdActive, isTrue, reason: '$label ${script.name}: on screen');
            expect(ads.rewardedStatusFor(RewardedKind.freeCoins), isNot(RewardedStatus.ready), reason: '$label ${script.name}');
          }
          await probe.drive(const Duration(minutes: 4));

          // 1. It never freezes: the future completed, exactly when the state machine says.
          expect(probe.done, isTrue, reason: '$label ${script.name}: future never completed');
          final took = probe.at! - start;
          expect(took, script.releaseAt, reason: '$label ${script.name}: released at the wrong time');
          // 2. Released within 8 s of the last signal that can release it (3 min only when none will ever come).
          if (script.waitsForCap) {
            expect(took, lessThanOrEqualTo(_hardCap), reason: label);
            capReleases++;
          } else {
            expect(took - _lastReleasingSignal(script, took), lessThanOrEqualTo(_resumeLimit), reason: '$label ${script.name}');
          }
          // 3. Reward: exactly once when earned, never otherwise (a repeated callback does not pay twice).
          expect(probe.value, script.earns, reason: '$label ${script.name}: reward');
          if (probe.value!) paid++;
          if (script.earns) expectedPaid++;
          final out = ads.lastOutcome!;
          expect(out.earned, script.earns, reason: label);
          if (script.name == 'repeated callbacks') expect(out.earnedSignals, greaterThan(1), reason: label);
          if (out.shown) {
            rewardedShown++;
            shownByKind.update(rk, (n) => n + 1, ifAbsent: () => 1);
          }
        } else {
          // ---- a forced slot: the interval is over, a natural moment happens, the player is idle ----
          final kind = ads.scheduler.nextKind;
          final loadFails = rng.nextInt(10) == 0;
          final disaster = !loadFails && rng.nextInt(12) == 0;
          accept = rng.nextInt(5) != 0;
          final script = AdScript.random(rng, reward: kind == ForcedKind.rewardedInterstitial);
          final promptsBefore = prompts;
          if (disaster) ads.setDisasterActive(true);
          if (loadFails) {
            ads.forcedLoaded[kind] = false;
          } else if (!disaster) {
            ads.queue(script);
            seen.update(script.name, (n) => n + 1, ifAbsent: () => 1);
          }
          final shownBefore = ads.interstitialsShown + ads.rewardedInterstitialsShown;
          final rewardsBefore = rewardCalls;
          final declinesBefore = ads.scheduler.declinesInRow;

          await clock.advance(const Duration(seconds: AdsConfig.fullScreenGapSec + 10)); // past the 300 s gap of whatever ran before
          ads.onPlayTick(AdsConfig.forcedAdIntervalSec.toDouble(), secondsSinceLastTap: 99, dialogOpen: false); // 10 min of active play: due
          expect(ads.scheduler.due, isTrue, reason: label);
          ads.onNaturalMoment(const [AdMoment.questClaim, AdMoment.upgrade, AdMoment.stageChange, AdMoment.offlineReturn][rng.nextInt(4)]);
          final start = clock.elapsed;
          ads.onPlayTick(0.05, secondsSinceLastTap: 99, dialogOpen: false); // the tick that starts it
          await clock.settle();
          var guard = 0;
          while ((ads.adFlowBusy || ads.fullScreenAdActive) && guard++ < 50) {
            if (!await clock.step()) break;
          }
          final took = clock.elapsed - start;
          ads.forcedLoaded[kind] = true;

          // never frozen, never stuck
          expect(ads.adFlowBusy, isFalse, reason: '$label ${kind.name}: busy after the flow');
          expect(ads.fullScreenAdActive, isFalse, reason: label);
          // the buttons are usable again once the pacing limits (gaps, daily maximums) have run out
          await clock.advance(const Duration(days: 1));
          expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready, reason: label);

          final shownNow = ads.interstitialsShown + ads.rewardedInterstitialsShown - shownBefore;
          if (disaster) {
            // no forced ad (and no pre-screen) while a disaster is active; the ad stays due
            expect(shownNow, 0, reason: '$label: disaster blocks forced ads');
            expect(prompts, promptsBefore, reason: '$label: no pre-screen during a disaster');
            expect(took, Duration.zero, reason: label);
            expect(ads.scheduler.due, isTrue, reason: '$label: still due after the disaster');
            ads.setDisasterActive(false);
            disasterBlocked++;
          } else if (loadFails) {
            expect(shownNow, 0, reason: '$label: postponed, nothing shown');
            expect(took, Duration.zero, reason: label);
            expect(ads.scheduler.due, isTrue, reason: label);
            postponed++;
          } else if (kind == ForcedKind.rewardedInterstitial && !accept) {
            expect(shownNow, 0, reason: '$label: declined');
            expect(took, Duration.zero, reason: '$label: the decline is instant');
            expect(ads.scheduler.declinesInRow, declinesBefore + 1, reason: label);
            expect(ads.scheduler.due, isFalse, reason: '$label: a declined pre-screen counts as offered');
            // the script was queued but never used: take it back so it cannot leak into the next ad
            ads.scripts.remove(script);
            declines++;
          } else if (script.shows) {
            expect(shownNow, 1, reason: '$label ${script.name}: shown');
            expect(took, script.releaseAt, reason: '$label ${script.name}: released at the wrong time');
            if (script.waitsForCap) {
              capReleases++;
            } else {
              expect(took - _lastReleasingSignal(script, took), lessThanOrEqualTo(_resumeLimit), reason: '$label ${script.name}');
            }
            expect(ads.scheduler.due, isFalse, reason: label);
            if (kind == ForcedKind.interstitial) {
              interstitialsShown++;
            } else {
              rewardedInterstitialsShown++;
              final granted = rewardCalls - rewardsBefore;
              expect(granted, script.earns ? 1 : 0, reason: '$label ${script.name}: forced reward exactly once');
              if (script.earns) expectedForcedRewards++;
            }
          } else {
            expect(shownNow, 0, reason: '$label ${script.name}: not shown');
            expect(took, script.releaseAt, reason: '$label ${script.name}: released at the wrong time');
            expect(ads.scheduler.due, isTrue, reason: '$label: postponed, still due');
            expect(rewardCalls, rewardsBefore, reason: label);
            postponed++;
          }
        }

        // Late callbacks of this ad (scripted after its end) change nothing, and nothing stays busy.
        final outcomeBefore = ads.lastOutcome;
        while (clock.pendingTimers > 0) {
          if (!await clock.step()) break;
        }
        await clock.settle();
        expect(ads.fullScreenAdActive, isFalse, reason: '$label: stuck showing');
        expect(ads.coordinator.busy, isFalse, reason: '$label: stuck busy');
        expect(ads.lastOutcome, same(outcomeBefore), reason: '$label: a late callback started or changed a run');
        for (final k in AdKind.values) {
          expect(ads.flowFor(k).phase, isNot(anyOf(AdPhase.showing, AdPhase.rewarded)), reason: '$label: $k');
        }
        await clock.advance(Duration(milliseconds: rng.nextInt(2000)));
      }

      expect(paid, expectedPaid, reason: 'rewarded buttons paid exactly once per earned');
      expect(rewardCalls, expectedForcedRewards, reason: 'forced rewards granted exactly once per earned');
      expect(paid, greaterThan(500));
      expect(rewardedShown, greaterThan(1000));
      expect(interstitialsShown, greaterThanOrEqualTo(500), reason: 'plain interstitials shown');
      expect(rewardedInterstitialsShown, greaterThanOrEqualTo(500), reason: 'rewarded interstitials shown');
      expect(declines, greaterThan(50));
      expect(disasterBlocked, greaterThan(100), reason: 'forced slots held back by a disaster');
      expect(disasterRefusals, greaterThan(20), reason: 'lowMoney buttons hidden by a disaster');
      for (final k in RewardedKind.values) {
        expect(cycles[k], 500, reason: '500 cycles of ${k.name}');
        expect(shownByKind[k] ?? 0, greaterThan(200), reason: 'ads of ${k.name} actually shown');
      }
      expect(postponed, greaterThan(100));
      expect(preShowFailures, greaterThan(100));
      expect(capReleases, greaterThan(50), reason: 'the hard-cap scripts were exercised');
      expect(ads.interstitialsShown, interstitialsShown);
      expect(ads.rewardedInterstitialsShown, rewardedInterstitialsShown);
      expect(
        seen.keys,
        containsAll(<String>[
          'earned+dismissed',
          'dismissed only',
          'failedToShow',
          'silent',
          'no callbacks, pause+resume',
          'earned, dismiss lost',
          'earned, nothing else',
          'repeated callbacks',
          'pause+resume mid-ad',
          'stale resume',
          'show throws',
        ]),
      );
      expect(clock.pendingTimers, 0);
    });
  }

  test('rewarded path: a gate that never opens plus a resume releases the UI (no reward)', () async {
    final clock = FakeAdClock();
    final ads = FakeAdService(clock: clock)..gate = Completer<void>().future; // the ad never ends
    final p = _Probe<bool>(clock, ads.showRewarded(RewardedKind.freeCoins));
    await clock.settle();
    expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.loading);
    await clock.advance(const Duration(seconds: 10));
    ads.onAppPaused();
    await clock.advance(const Duration(seconds: 5));
    ads.onAppResumed();
    await clock.advance(const Duration(seconds: 7));
    expect(p.done, isFalse);
    await clock.advance(const Duration(seconds: 1));
    expect(p.done, isTrue);
    expect(p.value, isFalse);
    expect(p.at, const Duration(seconds: 10 + 5 + 8));
    expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
    ads.gate = null;
  });

  test('every RewardedKind goes through the same flow and is recorded', () async {
    final clock = FakeAdClock();
    final ads = FakeAdService(clock: clock);
    for (final k in RewardedKind.values) {
      final p = _Probe<bool>(clock, ads.showRewarded(k));
      await p.drive(const Duration(seconds: 30));
      expect(p.value, isTrue, reason: k.name);
    }
    expect(ads.rewardedKinds, RewardedKind.values);
    expect(ads.logs.where((l) => l.contains('idle -> showing')), hasLength(RewardedKind.values.length));
  });
}
