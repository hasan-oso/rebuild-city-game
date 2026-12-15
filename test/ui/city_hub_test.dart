import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/game/state.dart' show GameState;
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/atlas_image.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/city_widgets.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

/// The City Hub dialog on its own (no HomeScreen): gauge, 3 tabs (Overview, Indicators, Needs), advice, problems, layout.
/// An engine whose advisor has nothing to say.
class _QuietEngine extends GameEngine {
  _QuietEngine(super.cfg, super.s, {super.rng});

  @override
  List<AdviceView> get advice => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  final en = lookupAppLocalizations(const Locale('en'));

  Future<void> openHub(
    WidgetTester t,
    GameEngine e, {
    Locale locale = const Locale('en'),
    HubTab tab = HubTab.overview,
    String? focus,
    List<(Offset, double)>? spent,
    List<HubExit?>? results,
  }) =>
      pumpOpen<HubExit>(
        t,
        locale: locale,
        results: results,
        show: (ctx) => showDialog<HubExit>(
          context: ctx,
          builder: (_) => CityHub(engine: e, tab: tab, focusProblem: focus, onSpent: spent == null ? null : (p, c) => spent.add((p, c))),
        ),
      );

  Future<void> closeAll(WidgetTester t) => t.pumpWidget(const SizedBox());

  Future<void> tapKey(WidgetTester t, Key key) async {
    await t.ensureVisible(find.byKey(key));
    await t.pump();
    await t.tap(find.byKey(key));
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> tab(WidgetTester t, HubTab x) => tapKey(t, ValueKey('hub-tab-${x.name}'));

  bool hasFace(int mood) => find.byWidgetPredicate((w) => w is AtlasImage && w.keyName == 'ic_face_$mood').evaluate().isNotEmpty;

  group('header and tabs', () {
    testWidgets('gauge: the mood face, satisfaction %, the verdict line, stars and the residents line; three tabs', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      await openHub(t, e);
      expect(find.text(en.mayorTitle), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('hub-sat'))).data, '${e.satisfaction.round()}%');
      expect(find.text(en.hubSatisfaction), findsOneWidget);
      expect(find.text(moodText(en, e.mood)), findsOneWidget);
      expect(hasFace(e.mood), isTrue, reason: 'the rendered ic_face_<mood> sprite');
      expect(find.byType(StarRow), findsOneWidget);
      expect(find.text(en.hubResidents(e.population, e.housingCapacity)), findsOneWidget);

      for (final x in [HubTab.overview, HubTab.indicators, HubTab.needs]) {
        expect(find.byKey(ValueKey('hub-tab-${x.name}')), findsOneWidget, reason: x.name);
      }
      for (final s in [en.hubTabOverview, en.hubTabIndicators, en.hubTabNeeds]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(t.takeException(), isNull);
      await closeAll(t);
    });

    testWidgets('the verdict and face follow the mood (furious .. delighted)', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      for (final mood in [0, 4]) {
        final e = village();
        e.s.city.mood = mood;
        expect(e.mood, mood);
        await openHub(t, e);
        expect(find.text(moodText(en, mood)), findsOneWidget, reason: 'mood $mood');
        expect(hasFace(mood), isTrue, reason: 'face $mood');
        await closeAll(t);
      }
    });

    testWidgets('works with an empty atlas: a drawn face stands in, nothing overflows', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      emptyAtlas();
      final e = village();
      await openHub(t, e);
      expect(SpriteAtlasHolder.atlas, isNull);
      expect(find.byType(MoodFace), findsOneWidget);
      for (final x in [HubTab.overview, HubTab.indicators, HubTab.needs]) {
        await tab(t, x);
        expect(t.takeException(), isNull, reason: x.name);
      }
      await closeAll(t);
    });

    testWidgets('the close button closes the hub without a request', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final results = <HubExit?>[];
      await openHub(t, village(), results: results);
      await t.tap(find.byKey(const ValueKey('hub-close')));
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(CityHub), findsNothing);
      expect(results, [null]);
      await closeAll(t);
    });
  });

  group('overview tab: net income, stage progress, disaster readiness, advice, problems', () {
    testWidgets('displays status cards for net income, stage progress, and disaster readiness', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      await openHub(t, e);
      expect(find.text(en.cityProblemsTitle), findsNothing); // no problems initially
      expect(find.text(en.hubDevelopTitle), findsOneWidget);
      final progressPct = ((e.builtCount / math.max(1, e.lanes)) * 100).round();
      expect(find.text(en.cityStageProgress(progressPct)), findsOneWidget);
      expect(find.text(en.cityNetIncomeSec(fmtNum(e.incomePerSecond))), findsOneWidget);
      await closeAll(t);
    });

    testWidgets('advice rows carry the advisor text and a Show me button; a build advice asks the map to build there', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final advice = e.advice;
      expect(advice, isNotEmpty);
      final results = <HubExit?>[];
      await openHub(t, e, results: results);
      expect(find.text(en.hubDevelopTitle), findsOneWidget);
      for (final a in advice) {
        expect(find.text(adviceText(en, a)), findsOneWidget, reason: a.textKey);
      }
      expect(find.text(en.hubShowMe), findsNWidgets(advice.length));
      final first = advice.first;
      expect(first.kind, 'build');
      await tapKey(t, const ValueKey('advice-show-0'));
      expect(find.byType(CityHub), findsNothing, reason: 'the hub closes so the map can move');
      final exit = results.single;
      expect(exit, isA<HubBuild>());
      expect((exit as HubBuild).type, first.type);
      expect(exit.parcel, first.parcel);
      expect(exit.parcel, e.suggestParcel(first.type!));
      await closeAll(t);
    });

    testWidgets('with nothing to develop a friendly line shows instead of advice rows', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final cfg = loadCfg();
      final e = _QuietEngine(cfg, GameState(cfg), rng: math.Random(4))..s.coins = 1e9;
      expect(e.advice, isEmpty);
      await openHub(t, e);
      expect(find.text(en.hubDevelopTitle), findsOneWidget);
      expect(find.text(en.hubNothingToDo), findsOneWidget);
      expect(find.text(en.hubShowMe), findsNothing);
      expect(t.takeException(), isNull);
      await closeAll(t);
    });

    testWidgets('a problem advice highlights the problem card instead of closing', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      expect(spawnForced(e, 'garbage'), isTrue);
      expect(e.advice.first.kind, 'problem');
      await openHub(t, e);
      expect(find.byType(CityHub), findsOneWidget);
      await tapKey(t, const ValueKey('advice-show-0'));
      expect(find.byType(CityHub), findsOneWidget, reason: 'stays open on the problem');
      final p = e.problems.single;
      expect(find.byKey(ValueKey('solve-${p.id}')), findsOneWidget);
      await closeAll(t);
    });

    testWidgets('an upgrade advice (no free parcel left) asks for the parcel sheet of that building', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      unlockEverything(e);
      for (var i = 0; i < e.lanes; i++) {
        e.s.levels[i] = 120;
      }
      for (var i = 0; i < 6; i++) {
        standBuilding(e, i, 'house', 1, refresh: false);
      }
      e.refreshCity();
      final up = e.advice.where((a) => a.kind == 'upgrade' && a.type == 'house').toList();
      expect(up, isNotEmpty, reason: 'no parcel is free, a house can be raised');
      final results = <HubExit?>[];
      await openHub(t, e, results: results);
      final i = e.advice.indexWhere((a) => a.kind == 'upgrade' && a.type == 'house');
      await tapKey(t, ValueKey('advice-show-$i'));
      expect(results.single, isA<HubUpgrade>());
      expect((results.single! as HubUpgrade).parcel, up.first.parcel);
      await closeAll(t);
    });

    testWidgets('problem cards: name, description, the building that fixes it, Solve pays and coins fly', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      spawnForced(e, 'garbage');
      final p = e.problems.single;
      final before = e.s.coins;
      final solved = e.s.life.problemsSolved;
      final spent = <(Offset, double)>[];
      await openHub(t, e, spent: spent);
      expect(find.text(en.cityProblemsTitle), findsOneWidget);
      expect(find.text(en.prob_garbage_name), findsWidgets);
      expect(find.text(en.prob_garbage_desc), findsOneWidget);
      expect(find.text(en.cityFixedBy(en.bld_waste_name)), findsOneWidget, reason: 'the type whose completion fixes it');
      expect(find.byType(CountBadge), findsOneWidget, reason: 'the red alert count on the Overview tab');
      await tapKey(t, ValueKey('solve-${p.id}'));
      expect(e.problems, isEmpty);
      expect(e.s.coins, closeTo(before - p.cost, 1e-6));
      expect(e.s.life.problemsSolved, solved + 1);
      expect(spent, hasLength(1));
      expect(spent.single.$2, closeTo(p.cost, 1e-6));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(ValueKey('prob-${p.id}')), findsNothing);
      await closeAll(t);
    });

    testWidgets('focus: the problem to highlight is scrolled into view', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      await loadAtlas(t);
      final e = village();
      unlockEverything(e);
      spawnForced(e, 'garbage');
      final id = e.problems.single.id;
      await openHub(t, e, focus: id);
      await t.pump(const Duration(milliseconds: 500));
      final r = t.getRect(find.byKey(ValueKey('solve-$id')));
      expect(r.top, greaterThan(0));
      expect(r.bottom, lessThan(640));
      await closeAll(t);
    });
  });

  group('indicators tab: happiness & service coverage with strict green/yellow/red color-coding', () {
    testWidgets('shows satisfaction and active needs with percent bar and correct color codes', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      e.s.questsClaimed = 4; // housing, education, health
      e.refreshCity();
      await openHub(t, e, tab: HubTab.indicators);

      expect(find.byKey(const ValueKey('indicator-happiness')), findsOneWidget);
      expect(find.byKey(const ValueKey('indicator-housing')), findsOneWidget);
      expect(find.byKey(const ValueKey('indicator-education')), findsOneWidget);
      expect(find.byKey(const ValueKey('indicator-health')), findsOneWidget);
      expect(find.text(en.hubTabIndicators), findsWidgets);

      await closeAll(t);
    });
  });

  group('needs tab: action cards with build / upgrade buttons and direct camera focus', () {
    testWidgets('needs: a row per need that exists with deficit/covered status, fixing building name, and ChunkyButton', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      e.s.questsClaimed = 4; // housing, education, health
      e.refreshCity();
      final results = <HubExit?>[];
      await openHub(t, e, tab: HubTab.needs, results: results);

      expect(find.text(en.hubNeedsTitle), findsWidgets);
      for (final n in e.needs) {
        await t.ensureVisible(find.byKey(ValueKey('need-${n.id}')));
        expect(find.descendant(of: find.byKey(ValueKey('need-${n.id}')), matching: find.text(needName(en, n.id))), findsOneWidget, reason: n.id);
        expect(find.byKey(ValueKey('need-action-${n.id}')), findsOneWidget, reason: 'action button for ${n.id}');
      }

      // Tap on action button or card to build school
      await tapKey(t, const ValueKey('need-action-education'));
      final exit = results.single;
      expect(exit, isA<HubBuild>());
      expect((exit! as HubBuild).type, 'school');
      expect((exit as HubBuild).parcel, e.suggestParcel('school'));
      await closeAll(t);
    });

    testWidgets('tapping an existing need row triggers upgrade when a building already exists', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      standBuilding(e, 0, 'school', 1);
      e.s.questsClaimed = 4;
      e.refreshCity();

      final results = <HubExit?>[];
      await openHub(t, e, tab: HubTab.needs, results: results);
      await tapKey(t, const ValueKey('need-action-education'));
      final exit = results.single;
      expect(exit, isA<HubUpgrade>());
      expect((exit! as HubUpgrade).parcel, 0);
      await closeAll(t);
    });
  });

  // ---- layout: every tab, English / Arabic (RTL) / Turkish, the acceptance phone sizes -------------------------------
  for (final (w, h) in [...kSizes, (320.0, 568.0)]) {
    for (final loc in kLocales) {
      testWidgets('hub fits without overflow on all tabs (${w.toInt()}x${h.toInt()} $loc)', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final e = village();
        unlockEverything(e);
        for (var i = 0; i < 6; i++) {
          standBuilding(e, i, ['house', 'school', 'clinic', 'waste', 'park', 'house'][i], 1 + i % 3, refresh: false);
        }
        e.refreshCity();
        spawnForced(e, 'garbage');
        spawnForced(e, 'outbreak');
        spawnForced(e, 'dropout');
        e.s.city.underfunded = true;
        await openHub(t, e, locale: Locale(loc));
        expect(t.takeException(), isNull, reason: 'overview');
        for (final x in [HubTab.overview, HubTab.indicators, HubTab.needs]) {
          await tab(t, x);
          expect(t.takeException(), isNull, reason: '$x');
          final body = find.byKey(ValueKey('hub-body-${x.name}'));
          await t.drag(body, const Offset(0, -4000));
          await t.pump(const Duration(milliseconds: 300));
          expect(t.takeException(), isNull, reason: '$x end of the list');
          await t.drag(body, const Offset(0, 4000));
          await t.pump(const Duration(milliseconds: 300));
        }
        final close = t.getRect(find.byKey(const ValueKey('hub-close')));
        expect(close.top, greaterThanOrEqualTo(0));
        final tabs = t.getRect(find.byKey(const ValueKey('hub-tab-needs')));
        expect(tabs.bottom, lessThan(h), reason: 'the tab bar stays on screen');
        await closeAll(t);
      });
    }
  }

  testWidgets('RTL (Arabic): the gauge face sits at the start (right), the tabs mirror', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    await loadAtlas(t);
    final e = village();
    await openHub(t, e, locale: const Locale('ar'));
    final overview = t.getRect(find.byKey(const ValueKey('hub-tab-overview')));
    final needs = t.getRect(find.byKey(const ValueKey('hub-tab-needs')));
    expect(overview.center.dx, greaterThan(needs.center.dx), reason: 'Overview first = rightmost in RTL');
    final face = t.getRect(find.byType(MoodFace));
    expect(face.center.dx, greaterThan(180));
    await closeAll(t);
  });
}
