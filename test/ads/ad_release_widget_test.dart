import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_flow.dart' show AdClock;
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/config/ads_config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/state.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/ad_coins_button.dart';
import 'package:omranha/ui/ad_coins_host.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/dialogs.dart';

import '../helpers.dart';

// Widget-level proof of the freeze fix: whatever the ad does (or does not do), the free-coins button and
// the home screen are released, and the reward is paid once if it was earned.

GameEngine _engine() {
  final cfg = loadCfg();
  final e = GameEngine(cfg, GameState(cfg), rng: math.Random(3));
  e.s.sessions = 5; // not the first session: the engine's own first-session delay is off
  return e;
}

Widget _host(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
      home: Scaffold(body: Align(alignment: Alignment.topLeft, child: SizedBox(width: 300, child: child))),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo-Variable.ttf'));
    await loader.load();
    SfxPlayer.instance.enabled = false;
  });

  late GameEngine engine;
  late FakeAdService ads;
  late List<double> claims;

  AdCoinsButton button({AdCoinsRunAd? run}) => AdCoinsButton(
        engine: engine,
        ads: ads,
        runAd: run ?? () => ads.showRewarded(RewardedKind.freeCoins),
        onClaimed: (from, amount) => claims.add(amount),
      );

  ChunkyButton chunky(WidgetTester t) => t.widget<ChunkyButton>(find.byType(ChunkyButton));

  setUp(() {
    engine = _engine();
    ads = FakeAdService();
    claims = <double>[];
  });

  group('AdCoinsButton is always released', () {
    testWidgets('earned, dismiss callback lost, app resumes: coins paid once after 8 s, button usable again', (t) async {
      ads.queue(AdScript.earnedLostDismiss(watch: const Duration(seconds: 2), back: const Duration(seconds: 1)));
      final coins0 = engine.s.coins;
      final amount = engine.adCoinsAmount;
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isFalse);
      expect(find.text('Ad loading...'), findsWidgets);

      await t.pump(const Duration(seconds: 2)); // earned
      expect(claims, isEmpty, reason: 'paid when the flow ends, not before');
      await t.pump(const Duration(seconds: 1)); // the app is back, no dismiss callback
      await t.pump(const Duration(seconds: 7));
      expect(claims, isEmpty, reason: 'not before the 8 s are over');
      await t.pump(const Duration(seconds: 1, milliseconds: 100));

      expect(claims, [amount]);
      expect(engine.s.coins, closeTo(coins0 + amount, 1e-6));
      expect(engine.s.life.adCoins, 1);
      expect(ads.fullScreenAdActive, isFalse);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready, reason: 'no cooldown after a paid ad');
      expect(find.textContaining('Next in'), findsNothing);
      expect(chunky(t).enabled, isTrue);

      // late callbacks never pay again
      await t.pump(const Duration(minutes: 4));
      expect(claims, hasLength(1));
      expect(engine.s.life.adCoins, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('an ad that never calls back plus a lifecycle resume releases the button, nothing paid', (t) async {
      ads.gate = Completer<void>().future; // the ad never reports anything
      final coins0 = engine.s.coins;
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isFalse);

      await t.pump(const Duration(seconds: 15));
      expect(chunky(t).enabled, isFalse, reason: 'still waiting: no resume yet');
      ads.onAppPaused();
      await t.pump(const Duration(seconds: 20));
      ads.onAppResumed();
      await t.pump(const Duration(seconds: 7));
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(seconds: 1, milliseconds: 100));

      expect(chunky(t).enabled, isTrue);
      expect(claims, isEmpty);
      expect(engine.s.coins, coins0);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      ads.gate = null;
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('no resume and no callback at all: released by the 3 minute hard cap', (t) async {
      ads.queue(AdScript.silent());
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(minutes: 2, seconds: 59));
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(seconds: 2));
      expect(chunky(t).enabled, isTrue);
      expect(claims, isEmpty);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('failedToShow and dismissed-without-reward release it at once and pay nothing', (t) async {
      ads.queue(AdScript.failedToShow());
      ads.queue(AdScript.dismissedOnly(watch: const Duration(seconds: 3)));
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isTrue);
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(seconds: 3));
      expect(chunky(t).enabled, isTrue);
      expect(claims, isEmpty);
      expect(engine.s.life.adCoins, 0);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('repeated earned and dismissed callbacks pay once', (t) async {
      ads.queue(AdScript.repeated());
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(seconds: 10));
      expect(claims, hasLength(1));
      expect(engine.s.life.adCoins, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('UI guard: even a runAd that never completes cannot keep the button disabled', (t) async {
      await t.pumpWidget(_host(button(run: () => Completer<bool>().future)));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(seconds: AdsConfig.adUiGuardSec - 1));
      expect(chunky(t).enabled, isFalse);
      await t.pump(const Duration(seconds: 2));
      expect(chunky(t).enabled, isTrue);
      expect(claims, isEmpty);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('HomeScreen lifecycle around an ad', () {
    testWidgets('resuming from an ad feeds the flow and does not open the offline dialog; a real absence still does',
        (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.5);
      final clock = _OffsetClock();
      final homeAds = FakeAdService(clock: clock);
      final app = newApp(engine: newEngine(seed: 5), ads: homeAds);
      final e = app.engine;
      e.s.sessions = 5;
      await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas));
      await t.pump();

      // 1. the reward arrived, the dismiss callback is lost; only the real lifecycle tells the flow the app is back
      homeAds.queue(AdScript.earnedOnly(watch: const Duration(seconds: 2)));
      var earned = false;
      var finished = false;
      unawaited(AdCoinsHost.runAd!().then((v) {
        earned = v;
        finished = true;
      }));
      await t.pump();
      expect(homeAds.fullScreenAdActive, isTrue);
      final pausesBefore = homeAds.pauses;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(homeAds.pauses, pausesBefore + 1, reason: 'HomeScreen forwards the pause');
      e.s.lastSavedMs = DateTime.now().millisecondsSinceEpoch - 300 * 1000; // looks like 5 minutes away
      await t.pump(const Duration(seconds: 3));
      final resumesBefore = homeAds.resumes;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(homeAds.resumes, resumesBefore + 1, reason: 'HomeScreen forwards the resume');
      expect(find.byType(OfflineDialog), findsNothing, reason: 'the time away was the ad, not an offline period');
      expect(e.s.lastSavedMs, greaterThan(DateTime.now().millisecondsSinceEpoch - 5000));

      await t.pump(const Duration(seconds: 7));
      expect(finished, isFalse, reason: 'not before 8 s after the resume');
      await t.pump(const Duration(seconds: 1, milliseconds: 100));
      expect(finished, isTrue, reason: 'released by the resume timeout, not the 3 minute cap');
      expect(earned, isTrue, reason: 'earned before the lost dismiss: still paid by the caller');
      expect(homeAds.fullScreenAdActive, isFalse);

      // 2. a real absence with no ad: the offline dialog appears as before
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock.offset += const Duration(seconds: 40); // the ad ended long enough ago
      e.s.lastSavedMs = DateTime.now().millisecondsSinceEpoch - 600 * 1000;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(OfflineDialog), findsOneWidget);

      await t.pumpWidget(const SizedBox());
    });
  });
}

/// Real wall clock with an adjustable shift (the test binding does not move DateTime.now()); timers are the
/// test zone's, so `pump` advances them.
class _OffsetClock extends AdClock {
  Duration offset = Duration.zero;

  @override
  DateTime now() => DateTime.now().add(offset);

  @override
  Timer schedule(Duration after, void Function() callback) => Timer(after, callback);
}
