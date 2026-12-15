import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/guide.dart';
import 'package:omranha/ui/milestone_banner.dart';
import 'package:omranha/ui/story_ui.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';

Finder get _typing => find.descendant(
      of: find.byType(StoryDialog),
      matching: find.byWidgetPredicate((w) => w is Text && w.textSpan != null),
    );

/// Trophies and the chronicle live in the city screen now: open it, then the wanted one.
Future<void> openFromHub(WidgetTester t, String key) async {
  await t.tap(find.byKey(const ValueKey('city-button')));
  await t.pump(const Duration(milliseconds: 500));
  await t.tap(find.byKey(ValueKey(key)));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  group('texts', () {
    test('every story / achievement key resolves in en, ar and tr', () {
      final story = json.decode(File('assets/config/story.json').readAsStringSync()) as Map<String, dynamic>;
      final ach = json.decode(File('assets/config/achievements.json').readAsStringSync()) as Map<String, dynamic>;
      for (final loc in const ['en', 'ar', 'tr']) {
        final l = lookupAppLocalizations(Locale(loc));
        for (final b in story['beats'] as List) {
          final keys = [b['titleKey'] as String, ...(b['pageKeys'] as List).cast<String>()];
          for (final k in keys) {
            final v = storyText(l, k);
            expect(v, isNot(k), reason: '$loc $k');
            expect(v.trim(), isNotEmpty);
            if (k.startsWith('story_')) expect(v.length, lessThanOrEqualTo(180), reason: '$loc $k is long');
          }
        }
        for (final a in ach['achievements'] as List) {
          expect(achText(l, a['nameKey'] as String), isNot(a['nameKey']), reason: '$loc ${a['nameKey']}');
          expect(achText(l, a['descKey'] as String), isNot(a['descKey']), reason: '$loc ${a['descKey']}');
        }
        for (var st = 0; st < 3; st++) {
          for (var i = 0; i < 6; i++) {
            expect(guideTipText(l, st, i), isNotEmpty);
          }
        }
      }
    });

    test('chronicle stages: narrator beats join the stage of the last stage beat before them', () {
      final e = newEngine();
      final st = storyStages(e.cfg.story);
      expect(st.length, e.cfg.story.length);
      expect(st.first, 0);
      expect(st.last, 2);
      for (var i = 1; i < st.length; i++) {
        expect(st[i] >= st[i - 1], isTrue);
      }
    });
  });

  group('guide tips', () {
    test('scheduler: not before 60 s, idle >= 10 s, nothing busy, at most every 180 s, rotates', () {
      final s = GuideTipScheduler(start: 4);
      expect(s.update(now: 30, idle: 99, busy: false), isNull, reason: 'too early');
      expect(s.update(now: 61, idle: 3, busy: false), isNull, reason: 'player is tapping');
      expect(s.update(now: 61, idle: 20, busy: true), isNull, reason: 'something else on screen');
      expect(s.update(now: 62, idle: 20, busy: false), 4);
      expect(s.visible, isTrue);
      expect(s.update(now: 65, idle: 30, busy: false), isNull);
      expect(s.update(now: 72, idle: 40, busy: false), isNull);
      expect(s.visible, isFalse, reason: 'hides after 9 s');
      expect(s.update(now: 200, idle: 99, busy: false), isNull, reason: 'less than 180 s since the last tip');
      expect(s.update(now: 243, idle: 99, busy: false), 5);
      s.dismiss();
      expect(s.visible, isFalse);
      expect(s.update(now: 430, idle: 99, busy: false), 0, reason: 'wraps around after 6 tips');
    });
  });

  testWidgets('story queue: pages, Continue marks the beat seen, the next beat follows (never two at once)', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final engine = newEngine(seed: 3);
    final app = newApp(engine: engine);
    final l = lookupAppLocalizations(const Locale('en'));
    await t.pumpWidget(wrapHome(app, locale: const Locale('en'), assets: assets, atlas: atlas, enableStory: true));
    await t.pump();
    expect(find.byType(StoryDialog), findsNothing, reason: 'the first beat waits a moment');
    await pumpSeconds(t, 1.3);
    expect(find.byType(StoryDialog), findsOneWidget);
    expect(find.text(l.storyT_intro), findsOneWidget);
    expect(_typing, findsOneWidget, reason: 'typewriter still running');
    expect(find.text(l.storyNext), findsOneWidget);

    // tap = finish the line, tap again = next page
    await t.tapAt(const Offset(180, 300));
    await t.pump();
    expect(_typing, findsNothing);
    await t.tapAt(const Offset(180, 300));
    await t.pump();
    expect(_typing, findsOneWidget, reason: 'page 2 starts typing');
    // the intro is two pages: page 2 is the last, so the button already says Continue
    expect(find.text(l.storyContinue), findsOneWidget);
    expect(engine.s.storySeen, isEmpty);
    await t.tap(find.text(l.storyContinue));
    await pumpSeconds(t, 0.5);
    expect(engine.s.storySeen, contains('intro'));
    expect(find.byType(StoryDialog), findsNothing);

    // the Elder's welcome follows
    await pumpSeconds(t, 1.5);
    expect(find.byType(StoryDialog), findsOneWidget);
    expect(find.text(l.storyT_s1_start), findsOneWidget);
    expect(find.text(l.speakerElder), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('chronicle: counts chapters, shows ??? for locked ones, tap replays a read chapter', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final engine = newEngine(seed: 3);
    final app = newApp(engine: engine);
    final l = lookupAppLocalizations(const Locale('en'));
    engine.markStorySeen('s1_start');
    await t.pumpWidget(wrapHome(app, locale: const Locale('en'), assets: assets, atlas: atlas));
    await t.pump();
    await openFromHub(t, 'hub-chronicle');
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text(l.chronicleCount(1, engine.storyTotal)), findsOneWidget);
    expect(find.text(l.chronicleLocked), findsWidgets);
    expect(find.text(l.storyT_s1_start), findsOneWidget);

    await t.tap(find.text(l.storyT_s1_start));
    await pumpSeconds(t, 0.8);
    expect(find.byType(StoryDialog), findsOneWidget);
    await t.tapAt(const Offset(180, 200));
    await t.pump();
    // the welcome is one page now: the button is already Continue
    await t.tap(find.text(l.storyContinue));
    await pumpSeconds(t, 0.6);
    expect(find.byType(StoryDialog), findsNothing);
    expect(find.text(l.chronicleCount(1, engine.storyTotal)), findsOneWidget, reason: 'the book is still open');
    expect(engine.chronicle.length, 1, reason: 'a replay adds nothing');
    await t.tap(find.text(l.close));
    await pumpSeconds(t, 0.5);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('trophies: finished trophy shows a badge, Claim pays the reward once and flies coins', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final engine = newEngine(seed: 3);
    final app = newApp(engine: engine);
    final l = lookupAppLocalizations(const Locale('en'));
    await t.pumpWidget(wrapHome(app, locale: const Locale('en'), assets: assets, atlas: atlas));
    await t.pump();
    engine.s.life.collected = 60; // "Collect 50" is done
    await pumpSeconds(t, 0.3);
    expect(engine.achievementsClaimable, 1);
    await openFromHub(t, 'hub-trophies');
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text(l.trophiesTitle), findsOneWidget);
    expect(find.text(l.trophyClaim), findsOneWidget);
    final before = engine.s.coins;
    await t.tap(find.text(l.trophyClaim));
    await t.pump(const Duration(milliseconds: 100));
    expect(engine.s.claimedAchievements, contains('collect50'));
    expect(engine.s.coins, greaterThan(before));
    expect(find.text(l.trophyClaim), findsNothing);
    expect(engine.achievementsClaimable, 0);
    await pumpSeconds(t, 2); // the coin layer removes itself
    await t.tap(find.text(l.close));
    await pumpSeconds(t, 0.5);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('milestone banner: pops up on MilestoneReached, one at a time, then goes away', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final engine = newEngine(seed: 3);
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app, locale: const Locale('en'), assets: assets, atlas: atlas));
    await t.pump();
    engine.s.coins = 1e30;
    engine.buy(0, BuyMode.max); // carries the bakery across the income milestones of stage 1
    await t.pump(const Duration(milliseconds: 400));
    // banners show one at a time, in the order they were raised (city banners, e.g. a mood change, share the queue)
    final seen = <String>[];
    for (var i = 0; i < 160; i++) {
      expect(find.byType(MilestoneBanner).evaluate().length, lessThanOrEqualTo(1), reason: 'never two at once');
      for (final level in [10, 20]) {
        if (find.textContaining('Bakery level $level').evaluate().isNotEmpty && !seen.contains('$level')) seen.add('$level');
      }
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(seen.first, '10', reason: 'the first income milestone shows first');
    expect(seen, anyOf(equals(['10']), equals(['10', '20'])), reason: 'in order (a long queue keeps only the newest banners, city banners share it)');
    await pumpSeconds(t, 12);
    expect(find.byType(MilestoneBanner), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  const sizes = <(double, double)>[(360, 640), (360, 800), (411, 891), (600, 960)];
  for (final (w, h) in sizes) {
    for (final loc in const ['en', 'ar']) {
      testWidgets('story card, trophies and chronicle fit without overflow (${w.toInt()}x${h.toInt()} $loc)', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.5);
        final engine = newEngine(seed: 3);
        engine.s.life.collected = 60;
        final app = newApp(engine: engine);
        final l = lookupAppLocalizations(Locale(loc));
        await t.pumpWidget(wrapHome(app, locale: Locale(loc), assets: assets, atlas: atlas, enableStory: true));
        await t.pump();
        await pumpSeconds(t, 1.5);
        expect(find.byType(StoryDialog), findsOneWidget);
        expect(t.takeException(), isNull, reason: 'story card typing');
        // read both opening beats (the second follows ~1 s after the first)
        for (var i = 0; i < 14; i++) {
          if (find.byType(StoryDialog).evaluate().isEmpty) {
            if (engine.nextStory() == null) break;
            await pumpSeconds(t, 1);
            continue;
          }
          await pumpSeconds(t, 5);
          expect(t.takeException(), isNull, reason: 'story card page $i');
          final cont = find.text(l.storyContinue);
          await t.tap(cont.evaluate().isNotEmpty ? cont : find.text(l.storyNext));
          await pumpSeconds(t, 0.6);
        }
        expect(engine.nextStory(), isNull);
        await pumpSeconds(t, 2);
        engine.s.storySeen.addAll(engine.cfg.story.map((b) => b.id)); // nothing more pops up
        await openFromHub(t, 'hub-trophies');
        await pumpSeconds(t, 0.6);
        expect(t.takeException(), isNull, reason: 'trophies');
        await t.tap(find.text(l.close));
        await pumpSeconds(t, 0.4);
        await openFromHub(t, 'hub-chronicle');
        await pumpSeconds(t, 0.6);
        expect(t.takeException(), isNull, reason: 'chronicle');
        await t.tap(find.text(l.close));
        await pumpSeconds(t, 0.4);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
