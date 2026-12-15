import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/game/state.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/story_ui.dart';
import 'package:omranha/ui/texts.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';

/// Round 8, "first minute": quiet locked lots instead of absurd price pills, at most 3 story pages before the first
/// tap (with a visible skip), and a building sheet that leads with the action and says when it becomes affordable.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const sizes = <(String, double, double)>[('320x568', 320, 568), ('360x640', 360, 640)];

  Future<dynamic> pumpFresh(WidgetTester t, GameEngine engine, Locale locale, double w, double h,
      {bool story = false, GlobalKey? key}) async {
    await setScreen(t, w, h, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.5);
    final points = await loadParcelPoints(t, stages: [1]);
    final app = newApp(engine: engine);
    final home = wrapHome(app, locale: locale, assets: assets, atlas: atlas, points: points, enableStory: story);
    await t.pumpWidget(key == null ? home : RepaintBoundary(key: key, child: home));
    await t.pump();
  }

  group('price pills', () {
    test('the reach rule is read from first_minute.json', () {
      final c = loadCfg().firstMinute;
      expect(c.pillReachFactor, 20);
      expect(c.reachable(1000, 160, 0), isTrue);
      expect(c.reachable(27e6, 160, 2), isFalse);
      expect(c.reachable(27e6, 160, 1e6), isTrue, reason: 'a rich income brings far lots into reach');
    });

    for (final (sname, w, h) in sizes) {
      for (final lang in const ['en', 'ar', 'tr']) {
        testWidgets('(a)(b) fresh game $sname $lang: no out-of-reach pill, it appears once affordable', (t) async {
          final engine = newEngine(seed: 7);
          await pumpFresh(t, engine, Locale(lang), w, h);
          await pumpSeconds(t, 1);
          final view = t.state(find.byType(StageView)) as dynamic;
          final fm = engine.cfg.firstMinute;
          var unbuilt = 0;
          var offered = 0;
          for (var lane = 0; lane < engine.lanes; lane++) {
            if (engine.isBuilt(lane)) continue;
            unbuilt++;
            final cost = engine.eco.upgradeCost(engine.stageCfg, lane, 0);
            final shows = view.pillReachable(lane) as bool;
            final far = cost > engine.s.coins * fm.pillReachFactor + engine.incomePerSecond * fm.pillIncomeSeconds;
            expect(shows, !far, reason: 'lane $lane costs ${cost.round()}');
            if (shows) offered++;
            if (cost > engine.s.coins * 20) expect(shows, isFalse, reason: 'lane $lane is out of reach on a fresh game');
          }
          expect(unbuilt, greaterThan(0));
          expect(offered, lessThan(unbuilt), reason: 'a fresh game offers no far-away lot');

          // the wallet grows: every lot is offered now
          engine.s.coins = 1e30;
          await pumpSeconds(t, 1);
          for (var lane = 0; lane < engine.lanes; lane++) {
            if (!engine.isBuilt(lane)) expect(view.pillReachable(lane), isTrue, reason: 'lane $lane after the wallet grew');
          }
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('story', () {
    test('(c) at most 3 pages stand between a new player and the first tap; the rest comes later', () {
      final e = newEngine(seed: 3);
      var pages = 0;
      final first = <String>[];
      while (e.nextStory() != null) {
        final b = e.nextStory()!;
        first.add(b.id);
        pages += b.pageKeys.length;
        e.markStorySeen(b.id);
      }
      expect(first, ['intro', 's1_start']);
      expect(pages, lessThanOrEqualTo(3));
      // the pages that moved out arrive at a natural beat (the fourth claimed goal), once
      e.s.questsClaimed = 4;
      e.evaluateStory();
      final later = <String>[];
      while (e.nextStory() != null) {
        later.add(e.nextStory()!.id);
        e.markStorySeen(later.last);
      }
      expect(later, contains('intro_later'));
    });

    test('a returning player is never shown the new-player intro pages again', () {
      final cfg = loadCfg();
      final s = GameState(cfg);
      s.storySeen.addAll(['intro', 's1_start']);
      s.questsClaimed = 9;
      final e = GameEngine(cfg, s);
      e.evaluateStory();
      expect(e.nextStory()?.id, isNot('intro_later'));
      expect(e.chronicle.map((b) => b.id), isNot(contains('intro_later')));
    });

    for (final lang in const ['en', 'ar', 'tr']) {
      testWidgets('(c) $lang 320x568: the intro has a visible skip that leaves the beat', (t) async {
        final engine = newEngine(seed: 3);
        await pumpFresh(t, engine, Locale(lang), 320, 568, story: true);
        await pumpSeconds(t, 1.5);
        expect(find.byType(StoryDialog), findsOneWidget);
        expect(find.byKey(const ValueKey('story-skip')), findsOneWidget);
        final skip = t.getSize(find.byKey(const ValueKey('story-skip')));
        expect(skip.height, greaterThanOrEqualTo(48));
        await t.tap(find.byKey(const ValueKey('story-skip')));
        await pumpSeconds(t, 0.6);
        expect(engine.s.storySeen, contains('intro'));
        // the stage welcome follows: one page, no skip needed, Continue ends it
        await pumpSeconds(t, 1.5);
        expect(find.byType(StoryDialog), findsOneWidget);
        expect(find.byKey(const ValueKey('story-skip')), findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  });

  group('building sheet', () {
    for (final lang in const ['en', 'ar', 'tr']) {
      testWidgets('(d) $lang 320x568: the action comes first and says when it is affordable', (t) async {
        await setScreen(t, 320, 568, dpr: 2);
        final (assets, _) = await loadStageAssets(t, stages: [1], scale: 0.25);
        final engine = newEngine(seed: 5);
        final l = lookupAppLocalizations(Locale(lang));
        engine.s.coins = 0;
        await t.pumpWidget(MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: UpgradeSheet(engine: engine, assets: assets[0]!, lane: 0, onClose: () {}, ads: FakeAdService()),
            ),
          ),
        ));
        await t.pump();
        final q = engine.quote(0, BuyMode.one);
        expect(q.canAfford, isFalse);
        final secs = ((q.cost - engine.s.coins) / engine.incomePerSecond).ceil();
        final wait = find.text(l.sheetAffordableIn(fmtDurationL(l, secs)));
        expect(wait, findsOneWidget);
        final button = find.textContaining(l.upgradeButton);
        expect(button, findsOneWidget);
        expect(t.getTopLeft(button).dy, lessThan(t.getTopLeft(wait).dy), reason: 'the action is above the facts');
        expect(t.getSize(find.ancestor(of: button, matching: find.byType(ChunkyButton)).first).height, greaterThanOrEqualTo(48));
        // affordable: the line goes away
        engine.s.coins = q.cost * 2;
        engine.tick(0.1);
        await t.pump(const Duration(milliseconds: 200));
        expect(find.textContaining(l.sheetAffordableIn('')), findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  });

  testWidgets('screenshots: the first minute, r8_first_*', (t) async {
    for (final (sname, w, h) in sizes) {
      for (final lang in const ['en', 'ar']) {
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        await pumpFresh(t, engine, Locale(lang), w, h, story: true, key: key);

        Future<void> shot(int sec) async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final bytes = await t.runAsync(() async {
            final img = await boundary.toImage(pixelRatio: 2);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            return data!.buffer.asUint8List();
          });
          File('docs/screenshots/r8_first_${lang}_${sname}_${sec}s.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!);
        }

        await pumpSeconds(t, 1.5);
        await shot(0); // the intro card
        // a player taps through the story: skip, then Continue
        if (find.byKey(const ValueKey('story-skip')).evaluate().isNotEmpty) {
          await t.tap(find.byKey(const ValueKey('story-skip')));
          await pumpSeconds(t, 2);
        }
        for (var i = 0; i < 3 && find.byType(StoryDialog).evaluate().isNotEmpty; i++) {
          await pumpSeconds(t, 0.5);
          await t.tapAt(Offset(w / 2, h - 60));
          await pumpSeconds(t, 0.5);
          if (find.byType(StoryDialog).evaluate().isEmpty) break;
          await t.tap(find.byType(ChunkyButton).last);
          await pumpSeconds(t, 1.5);
        }
        await pumpSeconds(t, 10 - 1.5 - 4);
        await shot(10);
        await pumpSeconds(t, 20);
        await shot(30);
        await pumpSeconds(t, 30);
        await shot(60);
        await t.pumpWidget(const SizedBox());
      }
    }
  });
}
