import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/texts.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/parcel_points.dart';

import '../helpers.dart';
import 'city_ui_support.dart' show spawnForced;

/// Tapping a quest card, an alert banner or a toast moves the map camera to what it is about; the claim button keeps
/// claiming; `focusTarget` is the hook for other systems (disasters).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);
  setUp(resetCameraHintForTest);

  Future<(HomeScreenState, GameEngine, ParcelPoints)> pumpHome(WidgetTester t, {Locale locale = const Locale('en'), int built = 0}) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.25);
    final points = await loadParcelPoints(t, stages: [1]);
    final engine = newEngine(seed: 5);
    for (var i = 0; i < built; i++) {
      engine.s.levels[i] = 60;
    }
    engine.s.stats.collected = 5;
    engine.s.coins = 1e12;
    await t.pumpWidget(wrapHome(newApp(engine: engine), locale: locale, assets: assets, atlas: atlas, points: points));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine, points[0]!);
  }

  Future<void> settle(WidgetTester t, [double s = 1.0]) async {
    await t.pump(const Duration(milliseconds: 16));
    await pumpSeconds(t, s);
  }

  final chip = find.byKey(const ValueKey('goal-chip'));

  String questTitleOf(GameEngine e, int slot) =>
      questTitle(lookupAppLocalizations(const Locale('en')), e.cfg, e.questView(slot)!.def, e.stage);

  /// Shows the goal of [slot] on the one goal chip (a swipe moves to the next goal).
  Future<void> showGoal(WidgetTester t, GameEngine engine, int slot) async {
    for (var i = 0; i < 3; i++) {
      final title = t.widgetList<Text>(find.descendant(of: chip, matching: find.byType(Text))).map((x) => x.data).join('|');
      final want = questTitleOf(engine, slot);
      if (title.contains(want)) return;
      await t.fling(chip, const Offset(-200, 0), 800);
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  group('goal chip', () {
    testWidgets('one chip only (no three cards); a tap on a plot goal moves the camera to the plot, above the bottom bar', (t) async {
      final (home, engine, _) = await pumpHome(t);
      expect(chip, findsOneWidget);
      expect(find.byKey(const ValueKey('quest-card-0')), findsNothing);
      expect(t.getSize(chip).height, lessThanOrEqualTo(48));
      expect(engine.questView(0)!.def.type, QuestType.upgrade);
      expect(home.camera.camera, StageCamera.fit);
      await t.tap(chip);
      await settle(t);
      expect(home.camera.camera, isNot(StageCamera.fit), reason: 'the camera moved');
      final at = home.stageGeometry!.pt(home.stageGeometry!.scene.plotFocus(engine.questView(0)!.def.lane));
      final inset = home.mapInsets();
      expect(at.dy, inInclusiveRange(inset.top - 1, 800 - inset.bottom + 1));
      expect(at.dx, inInclusiveRange(0, 360));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a swipe shows the next goal; a build goal moves the camera to the first free parcel that fits', (t) async {
      final (home, engine, points) = await pumpHome(t);
      await showGoal(t, engine, 1);
      final v = engine.questView(1)!;
      expect(v.def.type, QuestType.build);
      final parcel = engine.suggestParcel(v.def.goal!.building)!;
      await t.tap(chip);
      await settle(t);
      expect(home.camera.camera, isNot(StageCamera.fit));
      final at = home.stageGeometry!.pt(points.parcel(parcel)!);
      final inset = home.mapInsets();
      expect(at.dy, inInclusiveRange(inset.top - 1, 800 - inset.bottom + 1));
      expect(at.dx, inInclusiveRange(0, 360));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a goal with no place on the map (collect) leaves the camera alone', (t) async {
      final (home, engine, _) = await pumpHome(t);
      await showGoal(t, engine, 2);
      expect(engine.questView(2)!.def.type, QuestType.collect);
      await t.tap(chip);
      await settle(t);
      expect(home.camera.camera, StageCamera.fit);
      expect(home.focusQuest(2), isFalse);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a finished goal opens the small claim popup: claim pays once, double needs an ad', (t) async {
      final (home, engine, _) = await pumpHome(t, built: 1);
      await t.pump(const Duration(milliseconds: 200));
      expect(engine.questView(0)!.done, isTrue);
      await t.tap(chip);
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('goal-claim')), findsOneWidget);
      expect(engine.s.questsClaimed, 0, reason: 'opening the popup never claims');
      expect(home.camera.camera, StageCamera.fit, reason: 'and does not move the camera');
      await t.tap(find.byKey(const ValueKey('goal-claim')));
      await settle(t, 0.5);
      expect(engine.s.questsClaimed, 1);
      expect(find.byKey(const ValueKey('goal-claim')), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('banners, toasts and the focus hook', () {
    testWidgets('a tap on a problem banner moves the camera to the problem', (t) async {
      final (home, engine, _) = await pumpHome(t);
      expect(spawnForced(engine, 'garbage'), isTrue);
      await t.pump(const Duration(milliseconds: 300));
      final banner = find.byKey(const ValueKey('banner-focus'));
      expect(banner, findsOneWidget);
      expect(home.camera.camera, StageCamera.fit);
      await t.tap(banner);
      await settle(t);
      expect(home.camera.camera, isNot(StageCamera.fit));
      await pumpSeconds(t, 3);
      expect(find.byKey(const ValueKey('banner-focus')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('the "build started" toast is a 48 dp button that moves the camera to the site', (t) async {
      final (home, engine, _) = await pumpHome(t);
      final parcel = engine.suggestParcel('house')!;
      expect(engine.startBuild(parcel, 'house'), isTrue);
      await t.pump(const Duration(milliseconds: 100));
      final toast = find.byKey(const ValueKey('toast-focus'));
      expect(toast, findsOneWidget);
      expect(t.getSize(toast).height, greaterThanOrEqualTo(48));
      expect(home.camera.camera, StageCamera.fit);
      await t.tap(toast);
      await settle(t);
      expect(home.camera.camera, isNot(StageCamera.fit));
      await pumpSeconds(t, 2);
      expect(find.byKey(const ValueKey('toast-focus')), findsNothing, reason: 'the toast goes away by itself');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('focusTarget takes a FocusTarget or a frame point and says whether there was a place to look at', (t) async {
      final (home, engine, points) = await pumpHome(t);
      final scene = home.stageGeometry!.scene;
      expect(home.focusTarget(const FocusParcel(0)), isTrue);
      await settle(t);
      final a = home.camera.camera;
      expect(a, isNot(StageCamera.fit));
      expect(home.focusTarget(FocusLane(1)), isTrue);
      await settle(t);
      expect(home.camera.camera, isNot(a));
      expect(home.focusTarget(scene.plotFocus(2)), isTrue, reason: 'a bare Offset is a frame point');
      expect(home.focusTarget(FocusPoint(points.parcel(1)!)), isTrue);
      expect(home.focusTarget(const FocusParcel(999)), isFalse);
      expect(home.focusTarget(const FocusLane(99)), isFalse);
      expect(home.focusTarget(const FocusProblem('nope')), isFalse);
      expect(home.focusTarget(null), isFalse);
      // an open upgrade sheet is closed, and closing it does not pull the camera back
      home.sheetLane.value = 0;
      await settle(t);
      expect(home.focusTarget(const FocusParcel(2)), isTrue);
      expect(home.sheetLane.value, isNull);
      await settle(t);
      final at = home.stageGeometry!.pt(points.parcel(2)!);
      final inset = home.mapInsets();
      expect(at.dy, inInclusiveRange(inset.top - 1, 800 - inset.bottom + 1));
      expect(engine.hasCity, isTrue);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('questFocusTarget', () {
    test('quest types map to a plot, a parcel, a district sign or nothing', () {
      final e = newEngine(seed: 5);
      FocusTarget? of(QuestDef d) => questFocusTarget(e, d);
      expect((of(const QuestDef(QuestType.upgrade, 3, building: 1)) as FocusLane).lane, 1);
      expect(of(const QuestDef(QuestType.upgrade, 3, building: 9)), isNull, reason: 'a lane the stage does not have');
      for (final t in [QuestType.collect, QuestType.gold, QuestType.vip, QuestType.combo, QuestType.total]) {
        expect(of(QuestDef(t, 5)), isNull, reason: '$t has no place');
      }
      final build = of(const QuestDef(QuestType.build, 1, goal: CityGoal(GoalType.build, building: 'house', count: 1)));
      expect((build as FocusParcel).index, e.suggestParcel('house'));
      final need = of(const QuestDef(QuestType.coverage, 50, goal: CityGoal(GoalType.coverage, need: 'education', min: 50)));
      expect(need, isA<FocusParcel>(), reason: 'a need quest looks at a parcel for its service');
      final district = of(const QuestDef(QuestType.district, 1, goal: CityGoal(GoalType.district, district: 'north')));
      expect((district as FocusDistrict).id, 'north');
      final fin = of(const QuestDef(QuestType.finalStage, 0));
      expect(fin, isA<FocusLane>(), reason: 'the first plot below the cap');
    });
  });
}
