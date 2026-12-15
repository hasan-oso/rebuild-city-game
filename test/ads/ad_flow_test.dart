import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart';

/// Awaits [future] on the fake clock: time jumps from timer to timer until it completes.
class Probe<T> {
  Probe(this.clock, Future<T> future) {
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

  /// Runs the clock until the future completed or [limit] of fake time passed. Returns [done].
  Future<bool> drive({Duration limit = const Duration(minutes: 10)}) async {
    final until = clock.elapsed + limit;
    await clock.settle();
    while (!done && clock.elapsed <= until) {
      if (!await clock.step()) break;
    }
    await clock.settle();
    return done;
  }
}

void main() {
  late FakeAdClock clock;
  late List<String> logs;
  late AdCoordinator coord;

  setUp(() {
    clock = FakeAdClock();
    logs = <String>[];
    coord = AdCoordinator(clock: clock, log: logs.add);
  });

  tearDown(() async {
    // nothing may be left running
    coord.close();
    await clock.settle();
    expect(clock.pendingTimers, 0);
  });

  Future<AdOutcome> run(AdKind kind, void Function(AdRun r) script) =>
      coord.present(kind, tag: 't', show: (r) => script(r));

  group('AdRun state machine', () {
    test('earned then dismissed: showing -> rewarded -> dismissed, pays once, released at the dismiss', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.showing);
      expect(coord.busy, isTrue);
      r.shown();
      r.earned();
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.rewarded);
      expect(coord.busy, isTrue);
      r.dismissed();
      expect(await p.drive(), isTrue);
      expect(p.value!.earned, isTrue);
      expect(p.value!.shown, isTrue);
      expect(p.value!.end, AdEnd.dismissed);
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.dismissed);
      expect(coord.busy, isFalse);
      expect(coord.fullScreenActive, isFalse);
    });

    test('a repeated earned callback counts once, late callbacks after the end change nothing', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r
        ..earned()
        ..earned()
        ..earned()
        ..dismissed()
        ..dismissed()
        ..earned();
      expect(await p.drive(), isTrue);
      expect(p.value!.earned, isTrue);
      expect(p.value!.earnedSignals, 3, reason: 'the late one after the end is not even counted');
      expect(logs.where((l) => l.contains('late')), isNotEmpty);
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.dismissed);
    });

    test('dismissed without a reward pays nothing', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.dismissed();
      expect(await p.drive(), isTrue);
      expect(p.value!.earned, isFalse);
      expect(p.value!.shown, isTrue);
    });

    test('failed to show: failed phase, nothing paid, not counted as shown', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.interstitial, (x) => r = x));
      r.failedToShow('no fill');
      expect(await p.drive(), isTrue);
      expect(p.value!.end, AdEnd.failedToShow);
      expect(p.value!.shown, isFalse);
      expect(p.value!.earned, isFalse);
      expect(coord.flow(AdKind.interstitial).phase, AdPhase.failed);
    });

    test('a failure after the reward still pays', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.earned();
      r.failedToShow('late error');
      expect(await p.drive(), isTrue);
      expect(p.value!.earned, isTrue);
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.dismissed);
    });

    test('lost dismiss: released 8 s after the app resumed, an earned reward is kept', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.shown();
      coord.appPaused();
      await clock.advance(const Duration(seconds: 20));
      r.earned();
      await clock.advance(const Duration(seconds: 5)); // t = 25 s, still on screen
      expect(p.done, isFalse);
      coord.appResumed();
      await clock.advance(const Duration(seconds: 7, milliseconds: 900));
      expect(p.done, isFalse, reason: 'not before 8 s');
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(seconds: 33));
      expect(p.value!.earned, isTrue);
      expect(p.value!.end, AdEnd.resumeTimeout);
      expect(coord.busy, isFalse);
    });

    test('lost dismiss and no reward: released 8 s after the resume, nothing paid', () async {
      final p = Probe(clock, run(AdKind.rewarded, (_) {}));
      coord.appPaused();
      await clock.advance(const Duration(seconds: 12));
      coord.appResumed();
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(seconds: 20));
      expect(p.value!.earned, isFalse);
      expect(p.value!.shown, isTrue, reason: 'the app left, so an ad was on screen');
      expect(coord.flow(AdKind.rewarded).phase, AdPhase.dismissed);
    });

    test('a resume right after the start without a pause is stale and ignored', () async {
      final p = Probe(clock, run(AdKind.rewarded, (_) {}));
      await clock.advance(const Duration(milliseconds: 500));
      coord.appResumed();
      await clock.advance(const Duration(seconds: 30));
      expect(p.done, isFalse, reason: 'the ad is still playing');
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(minutes: 3));
      expect(p.value!.end, AdEnd.hardTimeout);
    });

    test('a new pause cancels the safety timeout (the player left again)', () async {
      final p = Probe(clock, run(AdKind.rewarded, (_) {}));
      coord.appPaused();
      await clock.advance(const Duration(seconds: 5));
      coord.appResumed();
      await clock.advance(const Duration(seconds: 4));
      coord.appPaused();
      await clock.advance(const Duration(seconds: 60));
      expect(p.done, isFalse);
      coord.appResumed();
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(seconds: 5 + 4 + 60 + 8));
    });

    test('no callback and no resume ever: the 3 minute hard cap releases it', () async {
      final p = Probe(clock, run(AdKind.interstitial, (_) {}));
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(minutes: 3));
      expect(p.value!.end, AdEnd.hardTimeout);
      expect(p.value!.shown, isFalse);
      expect(coord.flow(AdKind.interstitial).phase, AdPhase.failed);
    });

    test('earned and then silence: the hard cap releases it and the reward is kept', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.earned();
      expect(await p.drive(), isTrue);
      expect(p.at, const Duration(minutes: 3));
      expect(p.value!.earned, isTrue);
    });

    test('show throwing (sync or async) ends the run as failed', () async {
      final a = Probe(clock, run(AdKind.rewarded, (_) => throw StateError('boom')));
      expect(await a.drive(), isTrue);
      expect(a.at, Duration.zero);
      expect(a.value!.end, AdEnd.failedToShow);

      final b = Probe(clock, coord.present(AdKind.rewarded, show: (_) async => throw StateError('async boom')));
      expect(await b.drive(), isTrue);
      expect(b.value!.end, AdEnd.failedToShow);
      expect(coord.busy, isFalse);
    });

    test('a presentation started while another is open closes the old one first', () async {
      late AdRun first;
      final a = Probe(clock, run(AdKind.rewarded, (x) => first = x));
      final b = Probe(clock, run(AdKind.rewarded, (_) {}));
      await clock.settle();
      expect(a.done, isTrue);
      expect(a.value!.end, AdEnd.aborted);
      expect(first.isDone, isTrue);
      expect(coord.flow(AdKind.rewarded).busy, isTrue);
      coord.appPaused();
      coord.appResumed();
      expect(await b.drive(), isTrue);
    });

    test('closing the coordinator releases whatever awaits an ad', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.earned();
      coord.close();
      expect(await p.drive(), isTrue);
      expect(p.value!.earned, isTrue);
      expect(p.value!.end, AdEnd.aborted);
    });

    test('every transition is logged', () async {
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      r.earned();
      r.dismissed();
      await p.drive();
      final text = logs.join('\n');
      expect(text, contains('idle -> showing'));
      expect(text, contains('showing -> rewarded'));
      expect(text, contains('rewarded -> dismissed'));
    });
  });

  group('AdCoordinator', () {
    test('hold marks busy and always releases, even when the body throws', () async {
      expect(coord.busy, isFalse);
      final f = coord.hold<void>(() async {
        expect(coord.busy, isTrue);
        throw StateError('x');
      });
      await expectLater(f, throwsStateError);
      expect(coord.busy, isFalse);
    });

    test('an unanswered pre-screen counts as declined after the cap', () async {
      final p = Probe(clock, coord.askPrompt(() => Completer<bool>().future)); // the dialog never answers
      await clock.advance(const Duration(minutes: 9, seconds: 59));
      expect(p.done, isFalse, reason: 'the player has ten minutes to decide');
      await clock.advance(const Duration(seconds: 1));
      expect(p.done, isTrue);
      expect(p.value, isFalse);
    });

    test('an answered pre-screen passes its answer; an error is a no', () async {
      expect(await coord.askPrompt(() async => true), isTrue);
      expect(await coord.askPrompt(() async => false), isFalse);
      expect(await coord.askPrompt(() async => throw StateError('dialog gone')), isFalse);
      await clock.settle();
    });

    test('loading is reported as the phase while nothing is on screen', () async {
      final f = coord.flow(AdKind.rewarded);
      expect(f.phase, AdPhase.idle);
      f.markLoading(true);
      expect(f.phase, AdPhase.loading);
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      expect(f.phase, AdPhase.showing, reason: 'on screen wins over a preload of the next ad');
      r.dismissed();
      await p.drive();
      expect(f.phase, AdPhase.loading);
      f.markLoading(false);
      expect(f.phase, AdPhase.dismissed);
    });

    test('absenceWasAd: true while an ad is open or just ended, false for a long real absence', () async {
      final since = clock.now();
      expect(coord.absenceWasAd(since), isFalse, reason: 'no ad yet');
      late AdRun r;
      final p = Probe(clock, run(AdKind.rewarded, (x) => r = x));
      await clock.advance(const Duration(seconds: 40));
      expect(coord.absenceWasAd(since), isTrue, reason: 'still on screen');
      r.dismissed();
      await p.drive();
      expect(coord.absenceWasAd(since), isTrue, reason: 'ended a moment ago');
      await clock.advance(const Duration(minutes: 5));
      expect(coord.absenceWasAd(since), isFalse, reason: 'the player stayed away long after the ad');
      expect(coord.absenceWasAd(clock.now()), isFalse, reason: 'the ad ended before this absence began');
    });

    test('absenceWasAd: an ad stuck open for the whole hard cap does not hide an hour away', () async {
      final since = clock.now();
      final p = Probe(clock, run(AdKind.rewarded, (_) {}));
      await p.drive(); // hard cap at 3 min
      await clock.advance(const Duration(minutes: 57));
      expect(coord.absenceWasAd(since), isFalse);
    });
  });

  group('guardAdFuture', () {
    test('passes the answer through, turns errors (sync, async) into false, and cancels its timer', () async {
      expect(await guardAdFuture(() async => true), isTrue);
      expect(await guardAdFuture(() async => false), isFalse);
      expect(await guardAdFuture(() async => throw StateError('sdk')), isFalse);
      expect(await guardAdFuture(() => throw StateError('sync')), isFalse);
      expect(await guardAdFuture(() => Future<bool>.error(StateError('late'))), isFalse);
    });

    test('a future that never answers is released with false after the limit', () async {
      final never = Completer<bool>();
      final started = DateTime.now();
      final r = await guardAdFuture(() => never.future, limit: const Duration(milliseconds: 40));
      expect(r, isFalse);
      expect(DateTime.now().difference(started), greaterThanOrEqualTo(const Duration(milliseconds: 30)));
    });
  });
}
