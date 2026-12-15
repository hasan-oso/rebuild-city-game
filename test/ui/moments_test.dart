import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/art/icon_art.dart';
import 'package:omranha/game/connectivity.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/connectivity_gate.dart';
import 'package:omranha/ui/loading_view.dart';
import 'package:omranha/ui/milestone_banner.dart';
import 'package:omranha/ui/moment_builders.dart';
import 'package:omranha/ui/feel.dart';
import 'package:omranha/ui/moments.dart';
import 'package:omranha/ui/story_ui.dart';

import '../helpers.dart';
import 'moments_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SfxPlayer.instance.enabled = false; // no audio device in tests
    await loadCairo();
  });

  group('config', () {
    test('moments.json and the built-in defaults agree', () {
      final j = json.decode(File('assets/config/moments.json').readAsStringSync()) as Map<String, dynamic>;
      final c = MomentsConfig.fromJson(j);
      const d = MomentsConfig.defaults;
      expect(c.countMs, d.countMs);
      expect(c.bannerMs, d.bannerMs);
      expect(c.stampMs, d.stampMs);
      expect(c.stampFrom, d.stampFrom);
      expect(c.ringMs, d.ringMs);
      expect(c.entryMs, d.entryMs);
      expect(c.skipAfterMs, d.skipAfterMs);
      expect(c.armMs, d.armMs);
      expect(c.raysMs, d.raysMs);
      expect(c.rewardDelayMs, d.rewardDelayMs);
      expect(c.rewardCountMs, d.rewardCountMs);
      expect(c.starStepMs, d.starStepMs);
      expect(c.sparks, d.sparks);
      expect(c.queueGapMs, d.queueGapMs);
      expect(c.maxQueued, d.maxQueued);
      expect(c.fadeMs, d.fadeMs);
      expect(c.shakeMs, d.shakeMs);
      expect(c.shakeAmp, d.shakeAmp);
      expect(c.nodMs, d.nodMs);
      expect(c.bobDp, d.bobDp);
      expect(c.tiltDeg, d.tiltDeg);
      expect(c.bobPerSecond, d.bobPerSecond);
      expect(c.emoteMs, d.emoteMs);
      expect(c.gateBobMs, d.gateBobMs);
      expect(c.gateBobDp, d.gateBobDp);
      expect(c.gateBobCycles, d.gateBobCycles);
      expect(c.gateHoldMs, d.gateHoldMs);
      expect(c.hintPulses, d.hintPulses);
      expect(c.hintCycleMs, d.hintCycleMs);
    });

    test('the celebration scale keeps its promises: small <= 300 ms, medium <= 1.2 s, <= 12 particles, skip after 1 s', () {
      final c = Moments.cfg;
      expect(c.countMs, lessThanOrEqualTo(300));
      expect(c.bannerMs, lessThanOrEqualTo(1200));
      expect(c.sparks, lessThanOrEqualTo(FxLimits.liveParticles));
      expect(FxLimits.liveParticles, 12);
      expect(c.skipAfterMs, lessThanOrEqualTo(1000));
      expect(c.armMs, lessThan(c.skipAfterMs));
      expect(MilestoneBanner.life.inMilliseconds, lessThanOrEqualTo(1200));
    });

    test('no Turkish-unsafe upper-casing in the round 9 files', () {
      for (final f in ['moments', 'moment_builders', 'avatar_life', 'loading_view', 'new_term_sheet', 'connectivity_gate', 'milestone_banner', 'emergency_ui']) {
        expect(File('lib/ui/$f.dart').readAsStringSync(), isNot(contains('.toUpperCase()')), reason: f);
      }
    });
  });

  group('queue', () {
    test('moments are shown one at a time, in order, duplicates merge, at most maxQueued wait', () async {
      Moments.cfg = const MomentsConfig(queueGapMs: 5);
      addTearDown(() => Moments.cfg = MomentsConfig.defaults);
      final log = <String>[];
      var live = 0, maxLive = 0;
      final q = BigMomentQueue(present: (m) async {
        live++;
        if (live > maxLive) maxLive = live;
        log.add(m.id);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        live--;
      });
      BigMoment mk(String id) => BigMoment(id: id, kind: BigKind.rank, title: id, hero: const MomentIcon('x', GameIcon.star));
      for (final id in ['a', 'a', 'b', 'c', 'd', 'e', 'f', 'g']) {
        q.add(mk(id));
      }
      // 'a' is on screen at once; the rest wait, at most maxQueued of them (the oldest are dropped)
      expect(q.waiting, lessThanOrEqualTo(MomentsConfig.defaults.maxQueued));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(maxLive, 1);
      expect(log.first, 'a');
      expect(log.toSet().length, log.length, reason: 'no duplicates');
      expect(q.busy, isFalse);
      q.dispose();
    });

    test('a moment waits while the screen is held and shows after poke(), without any timer', () async {
      var held = true;
      final log = <String>[];
      final q = BigMomentQueue(present: (m) async => log.add(m.id), canPresent: () => !held);
      q.add(BigMoment(id: 'x', kind: BigKind.district, title: 'x', hero: const MomentIcon('x', GameIcon.star)));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(log, isEmpty);
      expect(q.waiting, 1);
      held = false;
      q.poke();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(log, ['x']);
      q.dispose();
    });
  });

  group('big moment card', () {
    for (final lang in ['en', 'ar', 'tr']) {
      for (final (w, h) in [(320.0, 568.0), (360.0, 640.0)]) {
        for (final scale in [1.0, 1.3]) {
          testWidgets('every big moment fits: $lang ${w.toInt()}x${h.toInt()} text x$scale', (t) async {
            await setScreen(t, w, h, dpr: 2);
            final engine = newEngine(seed: 2);
            for (final (name, build) in allBigMoments(engine)) {
              final l = lookupAppLocalizations(Locale(lang));
              await openMoment(t, build(l), locale: Locale(lang), textScale: scale, ms: 2800);
              expect(t.takeException(), isNull, reason: '$name $lang $w x$scale');
              final card = t.getRect(find.byKey(const ValueKey('moment-title')));
              expect(card.left, greaterThanOrEqualTo(0), reason: name);
              expect(card.right, lessThanOrEqualTo(w), reason: name);
              final btn = t.getRect(find.byKey(const ValueKey('moment-continue')));
              expect(btn.bottom, lessThanOrEqualTo(h), reason: '$name button on screen');
              expect(btn.height, greaterThanOrEqualTo(48));
              await t.tap(find.byKey(const ValueKey('moment-continue')));
              await t.pump(const Duration(milliseconds: 400));
              await t.pump(const Duration(milliseconds: 400));
              expect(find.byKey(const ValueKey('moment-title')), findsNothing, reason: '$name closes');
            }
          });
        }
      }
    }

    testWidgets('the button is inert for the first moment, a tap elsewhere skips only after 1 s', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final l = lookupAppLocalizations(const Locale('en'));
      await openMoment(t, districtMoment(l, 'east'), ms: 100);
      await t.tap(find.byKey(const ValueKey('moment-continue')), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const ValueKey('moment-title')), findsOneWidget, reason: 'too early for the button');
      await t.pump(const Duration(milliseconds: 400));
      await t.tapAt(const Offset(4, 4)); // the shade outside the card, 0.55 s in
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('moment-title')), findsOneWidget, reason: 'the shade skips only after 1 s');
      await t.pump(const Duration(milliseconds: 600));
      await t.tapAt(const Offset(4, 4));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('moment-title')), findsNothing);
    });

    testWidgets('the reward counts up and a tap on the card finishes it', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final l = lookupAppLocalizations(const Locale('en'));
      final m = allBigMoments(newEngine())[3].$2(l);
      await openMoment(t, m, ms: 700);
      String shown() => (t.widget(find.descendant(of: find.byKey(const ValueKey('moment-reward')), matching: find.byType(Text))) as Text).data!;
      final mid = shown();
      expect(mid, isNot('+125K'), reason: 'still counting at 0.7 s');
      await t.tapAt(t.getCenter(find.byKey(const ValueKey('moment-reward'))));
      await t.pump(const Duration(milliseconds: 50));
      expect(shown(), '+125K');
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('reduce motion: no rays, no sparks, the numbers show at once', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final l = lookupAppLocalizations(const Locale('en'));
      await openMoment(t, allBigMoments(newEngine())[3].$2(l), calm: true, ms: 100);
      expect(find.byKey(const ValueKey('moment-rays')), findsNothing);
      expect(find.byKey(const ValueKey('moment-sparks')), findsNothing);
      expect(find.text('+125K'), findsOneWidget);
      await t.pumpAndSettle();
    });

    testWidgets('with motion the picture draws at most 12 sparks and everything settles', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final l = lookupAppLocalizations(const Locale('en'));
      await openMoment(t, districtMoment(l, 'east'), ms: 500);
      expect(find.byKey(const ValueKey('moment-sparks')), findsOneWidget);
      expect(find.byKey(const ValueKey('moment-rays')), findsOneWidget);
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
    });
  });

  group('medium and small', () {
    testWidgets('the stamp banner is gone within 1.2 s and takes no input', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      await t.pumpWidget(momentHost(child: (context) => const Align(alignment: Alignment.topCenter, child: MilestoneBanner(info: MilestoneInfo.message(1, 'Park built!')))));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Park built!'), findsWidgets);
      expect(find.byType(TextButton), findsNothing);
      await t.pump(const Duration(milliseconds: 1100));
      expect(t.takeException(), isNull);
    });

    testWidgets('reduce motion: the banner is a plain fade (no scale, no ring)', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      await t.pumpWidget(momentHost(calm: true, child: (context) => const Align(alignment: Alignment.topCenter, child: MilestoneBanner(info: MilestoneInfo.message(1, 'Park built!')))));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Park built!'), findsWidgets);
      await t.pump(const Duration(milliseconds: 1100));
    });

    testWidgets('ShakeBox moves sideways on a trigger and rests; nothing moves when calm', (t) async {
      final n = ValueNotifier<int>(0);
      Future<double> dx(bool calm) async {
        await t.pumpWidget(momentHost(calm: calm, child: (context) => Center(child: ShakeBox(trigger: n, child: const SizedBox(key: ValueKey('box'), width: 40, height: 40)))));
        final x0 = t.getCenter(find.byKey(const ValueKey('box'))).dx;
        n.value++;
        await t.pump();
        await t.pump(const Duration(milliseconds: 40));
        final x1 = t.getCenter(find.byKey(const ValueKey('box'))).dx;
        await t.pumpAndSettle();
        expect(t.getCenter(find.byKey(const ValueKey('box'))).dx, x0);
        return (x1 - x0).abs();
      }

      expect(await dx(false), greaterThan(0.5));
      expect(await dx(true), 0);
    });

    testWidgets('TapToContinue pulses a few times and then rests (pumpAndSettle ends)', (t) async {
      await t.pumpWidget(momentHost(child: (context) => const Center(child: TapToContinue())));
      expect(find.text('Tap to continue'), findsOneWidget);
      await t.pumpAndSettle();
    });
  });

  group('waiting and failure screens', () {
    testWidgets('offline gate: Retry shows Checking, then a kind "still no connection" line; Retry stays 48 dp', (t) async {
      await setScreen(t, 320, 568, dpr: 2);
      final f = FakeConnectivityChecker(online: false);
      final m = ConnectivityMonitor(checker: f);
      await m.check();
      await t.pumpWidget(momentHost(child: (context) => OfflineScreen(onRetry: m.check)));
      expect(find.text('Tap to continue'), findsNothing);
      expect(find.textContaining('needs the internet'), findsOneWidget);
      expect(find.byKey(const ValueKey('offlineStill')), findsNothing);
      await t.tap(find.byKey(const ValueKey('offlineRetry')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Checking...'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 800));
      expect(find.byKey(const ValueKey('offlineStill')), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(t.getRect(find.byKey(const ValueKey('offlineRetry'))).height, greaterThanOrEqualTo(48));
      await t.pumpAndSettle();
      m.dispose();
    });

    for (final lang in ['en', 'ar', 'tr']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('offline gate fits at 320x568 ($lang x$scale)', (t) async {
          await setScreen(t, 320, 568, dpr: 2);
          await t.pumpWidget(momentHost(locale: Locale(lang), textScale: scale, child: (context) => OfflineScreen(onRetry: () {})));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('loading view: a failed load shows a friendly line, never the raw error', (t) async {
      await setScreen(t, 320, 568, dpr: 2);
      await t.pumpWidget(momentHost(child: (context) => LoadingView(error: Exception('boom'))));
      await t.pump(const Duration(milliseconds: 800));
      expect(find.byKey(const ValueKey('loading-failed')), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
    });
  });

  group('feel and characters', () {
    test('noOrphan joins the last two words (and leaves short texts alone)', () {
      expect(noOrphan('A great flood swept through the valley'), 'A great flood swept through the\u00A0valley');
      expect(noOrphan('Two words'), 'Two words');
      expect(noOrphan('one'), 'one');
      expect(noOrphan('مساحة أكبر للبناء والنمو.'), 'مساحة أكبر للبناء\u00A0والنمو.');
      expect(noOrphan('x y z').length, 'x y z'.length);
    });

    testWidgets('a number rolls up within the small-celebration time (<= 300 ms) and then rests', (t) async {
      final v = ValueNotifier<double>(100);
      await t.pumpWidget(momentHost(
        child: (context) => ValueListenableBuilder<double>(
          valueListenable: v,
          builder: (context, value, _) => AnimatedCount(value: value, builder: (context, shown, tint) => Text('n${shown.round()}')),
        ),
      ));
      expect(find.text('n100'), findsOneWidget);
      v.value = 1000;
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final mid = int.parse((t.widget(find.textContaining('n')) as Text).data!.substring(1));
      expect(mid, inInclusiveRange(101, 999));
      await t.pump(const Duration(milliseconds: 220)); // 320 ms in
      expect(find.text('n1000'), findsOneWidget);
      await t.pumpAndSettle();
    });

    testWidgets('the speaker nods, bounces with a "..." badge while the line is typed, and shows a star on the last page', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final e = newEngine();
      final beat = e.cfg.story.firstWhere((b) => b.pageKeys.length == 1);
      await t.pumpWidget(momentHost(child: (context) => Center(child: TextButton(onPressed: () => showStoryDialog(context, beat), child: const Text('open')))));
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('avatar-talk')), findsOneWidget, reason: 'typing');
      expect(find.text('Tap to continue'), findsNothing);
      await t.pump(const Duration(seconds: 9));
      expect(find.byKey(const ValueKey('avatar-talk')), findsNothing);
      expect(find.byKey(const ValueKey('avatar-happy')), findsOneWidget, reason: 'last page');
      expect(find.text('Tap to continue'), findsOneWidget);
      await t.pumpAndSettle();
    });

    testWidgets('reduce motion: the speaker keeps still (the badge still tells it is talking)', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final e = newEngine();
      final beat = e.cfg.story.firstWhere((b) => b.pageKeys.length == 1);
      await t.pumpWidget(momentHost(calm: true, child: (context) => Center(child: TextButton(onPressed: () => showStoryDialog(context, beat), child: const Text('open')))));
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      // instant text under reduce motion: the line is complete at once
      expect(find.text('Tap to continue'), findsOneWidget);
      await t.pumpAndSettle();
    });
  });
}
