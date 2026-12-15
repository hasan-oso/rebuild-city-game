import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/game/state.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/ad_coins_button.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/widgets.dart';
import '../helpers.dart';

// Self-contained on purpose (no test/helpers.dart): it must keep running while the home screen
// and stage files are being edited.

const _button = Key('coins-button');
const _chip = Key('coins-chip');

/// An engine that is not in its first session (the engine's own first-session delay is off).
GameEngine _engine({int sessions = 5}) {
  final cfg = loadCfg();
  final e = GameEngine(cfg, GameState(cfg), rng: math.Random(3));
  e.s.sessions = sessions;
  return e;
}

Future<void> _loadCairo() async {
  final loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo-Variable.ttf'));
  await loader.load();
}

Future<void> _setScreen(WidgetTester t, double w, double h, {double dpr = 1}) async {
  t.view.physicalSize = Size(w * dpr, h * dpr);
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Widget _host(Widget child, {Locale locale = const Locale('en'), double width = 360}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
      home: Scaffold(
        body: Align(
          alignment: AlignmentDirectional.topStart,
          child: Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: width, child: child)),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadCairo();
    SfxPlayer.instance.enabled = false;
  });

  late GameEngine engine;
  late FakeAdService ads;
  late List<(Offset, double)> claims;
  var runs = 0;

  Future<bool> runAd() async {
    runs++;
    return ads.showRewarded(RewardedKind.freeCoins);
  }

  AdCoinsButton button({Future<bool> Function()? run}) => AdCoinsButton(
        key: _button,
        engine: engine,
        ads: ads,
        runAd: run ?? runAd,
        onClaimed: (from, amount) => claims.add((from, amount)),
      );

  AdCoinsChip chip() => AdCoinsChip(
        key: _chip,
        engine: engine,
        ads: ads,
        runAd: runAd,
        onClaimed: (from, amount) => claims.add((from, amount)),
      );

  setUp(() {
    engine = _engine();
    ads = FakeAdService();
    claims = [];
    runs = 0;
  });

  String amountText() => fmtNum(engine.adCoinsAmount);

  ChunkyButton chunky(WidgetTester t) => t.widget<ChunkyButton>(find.byType(ChunkyButton));

  group('AdCoinsButton states', () {
    testWidgets('ready: amount, label and AD badge, enabled', (t) async {
      await t.pumpWidget(_host(button()));
      expect(find.text('+${amountText()}'), findsWidgets); // outline + fill layers of OutlinedText
      expect(find.text('Free coins'), findsWidgets);
      expect(find.byType(AdBadge), findsOneWidget);
      expect(chunky(t).enabled, isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('no cooldown any more (owner order 2026-12-12): never a countdown, ready again right after a view', (t) async {
      await t.pumpWidget(_host(button()));
      expect(find.textContaining('Next in'), findsNothing);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byType(ChunkyButton));
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        expect(chunky(t).enabled, isTrue, reason: 'view $i');
        expect(find.textContaining('Next in'), findsNothing);
      }
      expect(engine.s.life.adCoins, 3);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('minute 0: first session has no delay for rewarded ads (directive 4)', (t) async {
      final first = _engine(sessions: 0); // first session
      await t.pumpWidget(_host(AdCoinsButton(engine: first, ads: ads, runAd: runAd)));
      expect(find.text('Free coins'), findsWidgets);
      expect(chunky(t).enabled, isTrue);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('grace window: nothing is drawn, then it appears when the window closes', (t) async {
      ads.inGrace = true;
      await t.pumpWidget(_host(button()));
      expect(find.byType(ChunkyButton), findsNothing);
      expect(find.byType(AdBadge), findsNothing);
      expect(find.text('+${amountText()}'), findsNothing);

      ads.inGrace = false;
      ads.refresh();
      await t.pump();
      expect(find.byType(ChunkyButton), findsOneWidget);
      expect(chunky(t).enabled, isTrue);
    });

    testWidgets('no inventory: disabled with a short text, tap does nothing, enables when an ad arrives', (t) async {
      ads.available = false;
      await t.pumpWidget(_host(button()));
      expect(find.text('Ad loading...'), findsWidgets);
      expect(chunky(t).enabled, isFalse);
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(runs, 0);

      ads.available = true;
      ads.refresh();
      await t.pump();
      expect(find.text('Free coins'), findsWidgets);
      expect(chunky(t).enabled, isTrue);
    });

    testWidgets('ads that cannot run at all (consent refused): hidden', (t) async {
      ads.off = true;
      await t.pumpWidget(_host(button()));
      expect(find.byType(ChunkyButton), findsNothing);
    });

  });

  group('AdCoinsButton tap flow', () {
    testWidgets('success grants the coins exactly once and reports once', (t) async {
      await t.pumpWidget(_host(button()));
      final events = <GameEvent>[];
      final sub = engine.events.listen(events.add);
      addTearDown(sub.cancel);
      final coinsBefore = engine.s.coins;
      final amount = engine.adCoinsAmount;

      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(runs, 1);
      expect(ads.rewardedKinds, [RewardedKind.freeCoins]);
      expect(engine.s.coins, closeTo(coinsBefore + amount, 1e-6));
      expect(claims, hasLength(1));
      expect(claims.single.$2, amount);
      expect(claims.single.$1, isNot(Offset.zero));
      expect(events.whereType<AdCoinsClaimed>(), hasLength(1));
      expect(engine.s.life.adCoins, 1);

      // no cooldown: a second tap is a second view, paid again
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(runs, 2);
      expect(claims, hasLength(2));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a double tap while the ad is playing runs one ad and grants once', (t) async {
      ads.gate = Future<void>.delayed(const Duration(seconds: 2));
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      // while the ad plays the button is disabled ("loading")
      expect(find.text('Ad loading...'), findsWidgets);
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(runs, 1);

      await t.pump(const Duration(seconds: 3));
      expect(ads.rewardedShown, 1);
      expect(claims, hasLength(1));
      expect(engine.s.life.adCoins, 1);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('failure (ad closed early) grants nothing and the button is usable again', (t) async {
      ads.grantsReward = false;
      final coins0 = engine.s.coins;
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(runs, 1);
      expect(engine.s.coins, coins0);
      expect(claims, isEmpty);
      expect(engine.s.life.adCoins, 0);
      expect(find.text('Free coins'), findsWidgets);
      expect(chunky(t).enabled, isTrue);
    });

    testWidgets('an ad flow that throws grants nothing and does not crash', (t) async {
      final coins0 = engine.s.coins;
      await t.pumpWidget(_host(button(run: () async => throw StateError('sdk'))));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull);
      expect(engine.s.coins, coins0);
      expect(claims, isEmpty);
      expect(chunky(t).enabled, isTrue);
    });

    testWidgets('the reward is still paid when the widget leaves the tree during the ad', (t) async {
      ads.gate = Future<void>.delayed(const Duration(seconds: 1));
      await t.pumpWidget(_host(button()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
      expect(engine.s.life.adCoins, 1);
      expect(claims, hasLength(1));
    });

    testWidgets('no callback needed: coins are granted without onClaimed', (t) async {
      await t.pumpWidget(_host(AdCoinsButton(engine: engine, ads: ads, runAd: runAd)));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(engine.s.life.adCoins, 1);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('AdCoinsChip', () {
    testWidgets('ready: round chip with AD badge, tap grants once', (t) async {
      await t.pumpWidget(_host(Align(alignment: AlignmentDirectional.centerStart, child: chip())));
      expect(find.byType(AdBadge), findsOneWidget);
      expect(t.getSize(find.byKey(_chip)), const Size(40, 40));
      expect(chunky(t).enabled, isTrue);
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(runs, 1);
      expect(claims, hasLength(1));
      expect(engine.s.life.adCoins, 1);
      expect(chunky(t).enabled, isTrue, reason: 'no cooldown');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('tooltip: amount when ready, loading text without an ad', (t) async {
      await t.pumpWidget(_host(chip()));
      expect(chunky(t).tooltip, 'Watch a short ad for ${amountText()} free coins');

      ads.available = false;
      ads.refresh();
      await t.pump(const Duration(seconds: 1));
      expect(chunky(t).tooltip, 'Ad loading...');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('hidden in the grace window, disabled while the ad loads', (t) async {
      ads.inGrace = true;
      await t.pumpWidget(_host(chip()));
      expect(find.byType(ChunkyButton), findsNothing);
      ads.inGrace = false;
      ads.available = false;
      ads.refresh();
      await t.pump();
      expect(chunky(t).enabled, isFalse);
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      expect(runs, 0);
    });

    testWidgets('failure grants nothing', (t) async {
      ads.grantsReward = false;
      final coins0 = engine.s.coins;
      await t.pumpWidget(_host(chip()));
      await t.tap(find.byType(ChunkyButton));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(engine.s.coins, coins0);
      expect(claims, isEmpty);
    });
  });

  group('layout', () {
    const locales = [Locale('en'), Locale('ar'), Locale('tr')];
    const sizes = [(360.0, 640.0), (320.0, 568.0)];

    for (final locale in locales) {
      for (final (w, h) in sizes) {
        testWidgets('${locale.languageCode} ${w.toInt()}x${h.toInt()}: every state fits, in a narrow slot too', (t) async {
          await _setScreen(t, w, h, dpr: 2);
          final states = <(String, void Function())>[
            ('ready', () {}),
            ('loading', () => ads.available = false),
          ];
          for (final (name, apply) in states) {
            engine = _engine();
            ads = FakeAdService();
            apply();
            for (final slot in [w - 24, 150.0, 96.0]) {
              await t.pumpWidget(_host(
                Row(children: [Expanded(child: button()), const SizedBox(width: 8), chip()]),
                locale: locale,
                width: slot,
              ));
              await t.pump();
              expect(t.takeException(), isNull, reason: '${locale.languageCode} $name slot $slot');
              final r = t.getRect(find.byKey(_button));
              expect(r.left, greaterThanOrEqualTo(0));
              expect(r.right, lessThanOrEqualTo(w), reason: 'button inside the screen');
              expect(t.getRect(find.byKey(_chip)).right, lessThanOrEqualTo(w + 0.5));
              expect(t.getRect(find.byKey(_chip)).left, greaterThanOrEqualTo(-0.5));
            }
            await t.pumpWidget(const SizedBox());
          }
        });
      }
    }

    testWidgets('RTL mirrors: the AD badge flips from the right to the left end of the button', (t) async {
      Future<(Rect, Rect)> rects(Locale locale) async {
        await t.pumpWidget(_host(button(), locale: locale, width: 200));
        await t.pump();
        return (t.getRect(find.byType(ChunkyButton)), t.getRect(find.byType(AdBadge)));
      }

      final (btnLtr, badgeLtr) = await rects(const Locale('en'));
      expect(badgeLtr.center.dx, greaterThan(btnLtr.center.dx), reason: 'LTR: badge on the right');

      final (btnRtl, badgeRtl) = await rects(const Locale('ar'));
      expect(badgeRtl.center.dx, lessThan(btnRtl.center.dx), reason: 'RTL: badge on the left');
    });

    testWidgets('Arabic texts: label and amount come from the ARB', (t) async {
      await t.pumpWidget(_host(button(), locale: const Locale('ar')));
      expect(find.text('+${amountText()}'), findsWidgets);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Turkish texts', (t) async {
      await t.pumpWidget(_host(button(), locale: const Locale('tr')));
      expect(find.text('Bedava para'), findsWidgets);
      expect(find.text('REKLAM'), findsOneWidget);
    });
  });

  group('adCoinsPhase', () {
    test('hiding wins over everything', () {
      for (final s in [RewardedStatus.grace, RewardedStatus.unavailable]) {
        for (final busy in [true, false]) {
          expect(adCoinsPhase(ads: s, busy: busy), AdCoinsPhase.hidden);
        }
      }
    });

    test('busy, loading, ready in that order (no cooling phase any more)', () {
      expect(adCoinsPhase(ads: RewardedStatus.ready, busy: true), AdCoinsPhase.loading);
      expect(adCoinsPhase(ads: RewardedStatus.loading, busy: false), AdCoinsPhase.loading);
      expect(adCoinsPhase(ads: RewardedStatus.ready, busy: false), AdCoinsPhase.ready);
    });
  });
}
