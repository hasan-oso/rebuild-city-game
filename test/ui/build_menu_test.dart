import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/atlas_image.dart';
import 'package:omranha/ui/build_menu.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/city_widgets.dart';
import 'package:omranha/ui/land_dialog.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

/// The build menu, the parcel sheet (upgrade / construction) and the Land dialog on their own.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  final en = lookupAppLocalizations(const Locale('en'));

  Future<void> openMenu(
    WidgetTester t,
    GameEngine e,
    int parcel, {
    String? preselect,
    Locale locale = const Locale('en'),
    List<(Offset, double)>? spent,
  }) =>
      pumpOpen<void>(
        t,
        locale: locale,
        show: (ctx) => showCitySheet<void>(
          ctx,
          builder: (_) => BuildMenu(engine: e, parcel: parcel, preselect: preselect, onSpent: spent == null ? null : (p, c) => spent.add((p, c))),
        ),
      );

  Future<void> openParcel(
    WidgetTester t,
    GameEngine e,
    int parcel, {
    Locale locale = const Locale('en'),
    List<(Offset, double)>? spent,
  }) =>
      pumpOpen<void>(
        t,
        locale: locale,
        show: (ctx) => showCitySheet<void>(
          ctx,
          builder: (_) => ParcelSheet(engine: e, parcel: parcel, onSpent: spent == null ? null : (p, c) => spent.add((p, c))),
        ),
      );

  Future<void> openLand(WidgetTester t, GameEngine e, {String? district, Locale locale = const Locale('en'), List<(Offset, double)>? spent}) =>
      pumpOpen<void>(
        t,
        locale: locale,
        show: (ctx) => showDialog<void>(
          context: ctx,
          builder: (_) => LandDialog(engine: e, district: district, onSpent: spent == null ? null : (p, c) => spent.add((p, c))),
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

  /// First parcel of the village (stage 1) whose zone fits [type]; the district it is in is owned.
  int parcelFor(GameEngine e, String type) {
    final c = e.cityCfg!;
    final i = c.parcels.indexWhere((p) => c.type(type)!.fitsParcel(p));
    e.s.city.districts.add(c.parcels[i].district);
    e.refreshCity();
    return i;
  }

  AtlasImage atlasImage(WidgetTester t, String key) => t.widget<AtlasImage>(find.byWidgetPredicate((w) => w is AtlasImage && w.keyName == key).first);

  group('build menu', () {
    testWidgets('cards for every type of the parcel zone: icon, name, price; locked ones are greyed with a lock; nothing else', (t) async {
      await setScreen(t, 600, 960, dpr: 2);
      await loadAtlas(t);
      final e = village();
      // a housing parcel offers the house only
      await openMenu(t, e, 0);
      expect(find.text(en.buildHereTitle), findsOneWidget);
      expect(find.text(en.buildSizeS), findsOneWidget);
      expect([for (final tv in e.typesForParcel(0)) tv.id], ['house']);
      for (final tv in e.buildingTypes) {
        expect(find.text(buildingTypeName(en, tv.id)), tv.id == 'house' ? findsWidgets : findsNothing, reason: tv.id);
      }
      expect(atlasImage(t, 'b_house_1').grey, isFalse);
      expect(find.text(fmtNum(e.buildingTypes.first.cost)), findsWidgets);
      await closeAll(t);
      // a care parcel offers the school and the clinic (locked at the start), a utility parcel the utilities
      final care = parcelFor(e, 'school');
      await openMenu(t, e, care);
      expect(find.text(en.bld_school_name), findsWidgets);
      expect(find.text(en.bld_clinic_name), findsWidgets);
      expect(find.text(en.bld_house_name), findsNothing);
      expect(find.text(en.bld_waste_name), findsNothing);
      expect(atlasImage(t, 'b_school_1').grey, isTrue, reason: 'locked at the start');
      expect(atlasImage(t, 'b_clinic_1').grey, isTrue, reason: 'locked at the start');
      await closeAll(t);
      final util = parcelFor(e, 'waste');
      await openMenu(t, e, util);
      for (final id in ['waste', 'park', 'power', 'water']) {
        expect(find.text(buildingTypeName(en, id)), findsWidgets, reason: id);
        expect(atlasImage(t, 'b_${e.cityCfg!.type(id)!.spriteBase}_1').grey, isTrue, reason: '$id is locked at the start');
      }
      expect(find.text(en.bld_school_name), findsNothing);
      expect(t.takeException(), isNull);
      await closeAll(t);
    });

    testWidgets('on a narrow phone the card row scrolls sideways to the last card', (t) async {
      await setScreen(t, 320, 568, dpr: 2);
      await loadAtlas(t);
      final e = village();
      e.startStage(2); // the city: six utility types on a utility parcel
      final util = e.parcels.firstWhere((p) => p.zone == CityZone.utility && p.districtOwned).index;
      await openMenu(t, e, util);
      expect(find.text(en.bld_firestation_name), findsNothing, reason: 'off screen');
      await t.drag(find.byType(ListView).first, const Offset(-1500, 0));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(en.bld_firestation_name), findsWidgets);
      expect(t.takeException(), isNull);
      await closeAll(t);
    });

    testWidgets('the picked card shows description, time, capacity and the what-if; confirm starts the construction and pays', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final house = e.buildingTypes.firstWhere((x) => x.id == 'house');
      final preview = e.previewBuild('house', 0)!;
      final coins = e.s.coins;
      final spent = <(Offset, double)>[];
      final started = <BuildStarted>[];
      final sub = e.events.listen((ev) {
        if (ev is BuildStarted) started.add(ev);
      });
      await openMenu(t, e, 0, spent: spent);
      expect(find.text(buildingTypeDesc(en, 'house')), findsOneWidget);
      expect(find.text(en.bldServes(house.levels.first.capacity.round())), findsOneWidget);
      expect(find.byIcon(Icons.timer), findsNothing);
      // what-if: the housing coverage and the satisfaction go "before -> after"
      expect(find.byKey(const ValueKey('build-effects')), findsOneWidget);
      expect(find.byType(FromTo), findsWidgets);
      expect(find.text('${(preview.coverageAfter.clamp(0.0, 1.0) * 100).round()}%'), findsWidgets);
      expect(find.text(en.hubSatisfaction), findsOneWidget);
      expect(find.text(fmtNum(house.cost)), findsWidgets);
      await tapKey(t, const ValueKey('build-confirm'));
      await t.pump(Duration.zero);
      expect(e.parcels[0].state, ParcelState.building);
      expect(e.parcels[0].type, 'house');
      expect(e.s.coins, closeTo(coins - house.cost, 1e-6));
      expect(spent, hasLength(1));
      expect(spent.single.$2, closeTo(house.cost, 1e-6));
      expect(started.single.type, 'house');
      expect(started.single.parcel, 0);
      expect(find.byType(BuildMenu), findsNothing, reason: 'the menu closes after the confirm');
      sub.cancel();
      expect(t.takeException(), isNull);
      await closeAll(t);
    });

    testWidgets('a locked card names the scenario reason and its confirm does nothing; unlocked ones are all there', (t) async {
      await setScreen(t, 600, 960, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final school = e.buildingTypes.firstWhere((x) => x.id == 'clinic'); // the picked card has no card key: tap the other one
      expect(school.unlocked, isFalse);
      final coins = e.s.coins;
      final care = parcelFor(e, 'school');
      await openMenu(t, e, care);
      await t.tap(find.byKey(const ValueKey('type-card-clinic')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('build-lock')), findsOneWidget);
      expect(find.text(en.lock_quests(school.lockQuests)), findsWidgets);
      expect(find.byKey(const ValueKey('build-effects')), findsNothing, reason: 'no what-if for a locked type');
      await t.tap(find.byKey(const ValueKey('build-confirm')));
      await t.pump(const Duration(milliseconds: 300));
      expect(e.parcels[care].state, ParcelState.empty);
      expect(e.s.coins, coins);
      expect(find.byType(BuildMenu), findsOneWidget, reason: 'still open');
      await closeAll(t);

      unlockEverything(e);
      await openMenu(t, e, care);
      for (final id in ['school', 'clinic']) {
        expect(atlasImage(t, 'b_${id}_1').grey, isFalse, reason: id);
      }
      await closeAll(t);
      await openMenu(t, e, parcelFor(e, 'waste'));
      for (final id in ['waste', 'park', 'power', 'water']) {
        expect(atlasImage(t, 'b_${e.cityCfg!.type(id)!.spriteBase}_1').grey, isFalse, reason: id);
      }
      await closeAll(t);
    });

    testWidgets('preselect picks that type (the advisor\'s Show me)', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      unlockEverything(e);
      final care = parcelFor(e, 'clinic');
      await openMenu(t, e, care, preselect: 'clinic');
      expect(find.byKey(const ValueKey('build-detail-clinic')), findsOneWidget);
      expect(find.text(buildingTypeDesc(en, 'clinic')), findsOneWidget);
      final p = e.previewBuild('clinic', care)!;
      expect(find.text('${(p.coverageBefore.clamp(0.0, 1.0) * 100).round()}%'), findsWidgets);
      expect(find.text('${(p.coverageAfter.clamp(0.0, 1.0) * 100).round()}%'), findsWidgets);
      expect(find.text(needName(en, 'health')), findsOneWidget);
      await tapKey(t, const ValueKey('build-confirm'));
      expect(e.parcels[care].type, 'clinic');
      expect(e.parcels[care].state, ParcelState.building);
      await closeAll(t);
    });

    testWidgets('too few coins: the button is grey, tapping changes nothing, no message and the engine reports the cost', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village(coins: 5);
      final cannot = <CannotAfford>[];
      final sub = e.events.listen((ev) {
        if (ev is CannotAfford) cannot.add(ev);
      });
      await openMenu(t, e, 0);
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('build-confirm'))).enabled, isFalse);
      await t.tap(find.byKey(const ValueKey('build-confirm')));
      await t.pump(const Duration(milliseconds: 300));
      expect(e.parcels[0].state, ParcelState.empty);
      expect(e.s.coins, 5);
      expect(cannot, hasLength(1));
      expect(cannot.single.cost, greaterThan(5), reason: 'the strip needs the price to say how much is missing');
      expect(cannot.single.retry, isNotNull);
      expect(find.byType(BuildMenu), findsOneWidget);
      sub.cancel();
      await closeAll(t);
    });

    testWidgets('the same sheet stays right when the coins arrive while it is open', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village(coins: 5);
      await openMenu(t, e, 0);
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('build-confirm'))).enabled, isFalse);
      e.s.coins = 1e6;
      await t.pump(const Duration(milliseconds: 400));
      expect(t.widget<ChunkyButton>(find.byKey(const ValueKey('build-confirm'))).enabled, isTrue);
      await closeAll(t);
    });

    testWidgets('a large parcel offers only what fits it (the city: the university), a small one does not', (t) async {
      await setScreen(t, 411, 891, dpr: 2);
      await loadAtlas(t);
      final e = village();
      e.startStage(2);
      e.s.coins = 1e12;
      unlockEverything(e);
      final big = e.parcels.firstWhere((p) => p.size == 'L').index;
      final small = e.parcels.firstWhere((p) => p.size == 'S' && p.districtOwned).index;
      await openMenu(t, e, big);
      expect(find.text(en.buildSizeL), findsOneWidget);
      expect(find.text(en.bld_university_name), findsWidgets);
      expect(find.text(en.bld_house_name), findsNothing);
      await closeAll(t);
      await openMenu(t, e, small);
      expect(find.text(en.buildSizeS), findsOneWidget);
      expect(find.text(en.bld_university_name), findsNothing);
      expect(find.text(en.bld_house_name), findsWidgets);
      await closeAll(t);
    });

    testWidgets('works with an empty atlas (flat icons stand in) and RTL mirrors the card row', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      emptyAtlas();
      final e = village();
      await openMenu(t, e, parcelFor(e, 'school'), locale: const Locale('ar'));
      expect(t.takeException(), isNull);
      final house = t.getRect(find.byKey(const ValueKey('type-card-clinic')));
      expect(house.center.dx, lessThan(360));
      await closeAll(t);
    });
  });

  group('parcel sheet', () {
    testWidgets('a building going up: a short status and the ring, no time, no speed-up, no price; it flips to the finished building by itself', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final finished = <BuildFinished>[];
      final sub = e.events.listen((ev) {
        if (ev is BuildFinished) finished.add(ev);
      });
      expect(e.startBuild(0, 'house'), isTrue);
      expect(e.parcels[0].state, ParcelState.building);
      await openParcel(t, e, 0);
      expect(find.text(buildingTypeName(en, 'house')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('parcel-status'))).data, en.parcelBuilding);
      expect(find.byKey(const ValueKey('parcel-progress')), findsOneWidget);
      expect(find.byType(ProgressRing), findsOneWidget);
      // the owner's rule: the player never waits, so nothing offers to shorten a wait
      expect(find.byKey(const ValueKey('speed-up')), findsNothing);
      expect(find.byKey(const ValueKey('parcel-left')), findsNothing);
      expect(find.byKey(const ValueKey('upgrade-confirm')), findsNothing);
      e.tick(30);
      await t.pump(const Duration(milliseconds: 400));
      expect(e.parcels[0].state, ParcelState.built);
      expect(finished.single.type, 'house');
      expect(t.widget<Text>(find.byKey(const ValueKey('parcel-status'))).data, en.levelLabel(1, 3));
      expect(find.text(en.upgradeToLevel(2)), findsOneWidget);
      sub.cancel();
      await closeAll(t);
    });

    testWidgets('a finished building: level, next level cost / time / capacity / what-if; Upgrade pays and starts it', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      standBuilding(e, 2, 'house', 1);
      final house = e.buildingTypes.firstWhere((x) => x.id == 'house');
      final pv = e.parcels[2];
      expect(pv.canUpgrade, isTrue);
      final coins = e.s.coins;
      final spent = <(Offset, double)>[];
      await openParcel(t, e, 2, spent: spent);
      expect(t.widget<Text>(find.byKey(const ValueKey('parcel-status'))).data, en.levelLabel(1, 3));
      expect(find.text(en.upgradeToLevel(2)), findsOneWidget);
      expect(find.text('${house.levels[0].capacity.round()}'), findsOneWidget);
      expect(find.text('${house.levels[1].capacity.round()}'), findsAtLeastNWidgets(1)); // 22 also shows in the effects row
      expect(find.byKey(const ValueKey('build-effects')), findsOneWidget);
      expect(find.text(fmtNum(pv.upgradeCost)), findsOneWidget);
      await tapKey(t, const ValueKey('upgrade-confirm'));
      expect(e.parcels[2].state, ParcelState.upgrading, reason: 'a cosmetic construction site');
      expect(e.parcels[2].level, 2, reason: 'the new level works at once');
      expect(e.s.coins, closeTo(coins - pv.upgradeCost, 1e-6));
      expect(spent.single.$2, closeTo(pv.upgradeCost, 1e-6));
      expect(t.widget<Text>(find.byKey(const ValueKey('parcel-status'))).data, en.parcelUpgrading(2));
      expect(find.byKey(const ValueKey('parcel-progress')), findsOneWidget);
      await closeAll(t);
    });

    testWidgets('the top level shows the Max badge and no upgrade button', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      standBuilding(e, 0, 'house', 3);
      await openParcel(t, e, 0);
      expect(find.byKey(const ValueKey('parcel-max')), findsOneWidget);
      expect(find.text(en.maxLevel), findsOneWidget);
      expect(find.byKey(const ValueKey('upgrade-confirm')), findsNothing);
      await closeAll(t);
    });

    testWidgets('upgrade with too few coins changes nothing', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      standBuilding(e, 0, 'house', 1);
      e.s.coins = 1;
      await openParcel(t, e, 0);
      await t.tap(find.byKey(const ValueKey('upgrade-confirm')));
      await t.pump(const Duration(milliseconds: 300));
      expect(e.parcels[0].state, ParcelState.built);
      expect(e.s.coins, 1);
      await closeAll(t);
    });
  });

  group('land dialog', () {
    testWidgets('lists the districts with parcels and price; Buy pays, the district is owned and coins fly; unaffordable stays', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      unlockEverything(e);
      final spent = <(Offset, double)>[];
      await openLand(t, e, district: 'north', spent: spent);
      expect(find.text(en.hubTabLand), findsOneWidget);
      for (final d in e.districts) {
        await t.ensureVisible(find.text(districtName(en, d.id)));
        expect(find.text(districtName(en, d.id)), findsOneWidget);
      }
      final d = e.districts.firstWhere((x) => x.id == 'north');
      final coins = e.s.coins;
      await t.ensureVisible(find.byKey(const ValueKey('buy-district-north')));
      await t.tap(find.byKey(const ValueKey('buy-district-north')));
      await t.pump(const Duration(milliseconds: 500));
      expect(e.districts.firstWhere((x) => x.id == 'north').owned, isTrue);
      expect(e.s.coins, closeTo(coins - d.cost, 1e-6));
      expect(spent.single.$2, closeTo(d.cost, 1e-6));
      expect(find.byKey(const ValueKey('buy-district-north')), findsNothing);
      await closeAll(t);

      final poor = village(coins: 3);
      unlockEverything(poor);
      await openLand(t, poor);
      await t.ensureVisible(find.byKey(const ValueKey('buy-district-east')));
      await t.tap(find.byKey(const ValueKey('buy-district-east')));
      await t.pump(const Duration(milliseconds: 300));
      expect(poor.districts.firstWhere((x) => x.id == 'east').owned, isFalse);
      expect(poor.s.coins, 3);
      await closeAll(t);
    });

    testWidgets('a locked district shows the scenario reason instead of a price button', (t) async {
      await setScreen(t, 360, 800, dpr: 2);
      await loadAtlas(t);
      final e = village();
      final east = e.districts.firstWhere((x) => x.id == 'east');
      expect(east.unlocked, isFalse);
      await openLand(t, e);
      await t.ensureVisible(find.text(districtName(en, 'east')));
      expect(find.text(en.lock_quests(east.lockQuests)), findsWidgets);
      expect(find.byKey(const ValueKey('buy-district-east')), findsNothing);
      await closeAll(t);
    });
  });

  // ---- layout: the three screens in en / ar / tr at the acceptance phone sizes ---------------------------------------
  for (final (w, h) in [...kSizes, (320.0, 568.0)]) {
    for (final loc in kLocales) {
      testWidgets('build menu, parcel sheet and land fit without overflow (${w.toInt()}x${h.toInt()} $loc)', (t) async {
          await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final e = village();
        unlockEverything(e);
        final util = parcelFor(e, 'waste');
        final care = parcelFor(e, 'school');
        final care2 = e.cityCfg!.parcels.indexWhere((p) => p.zone == CityZone.care && p != e.cityCfg!.parcels[care]);
        standBuilding(e, care, 'school', 1);
        e.startBuild(care2, 'clinic');
        // build menu with a long list picked on the last (a long description and what-if)
        await openMenu(t, e, util, locale: Locale(loc), preselect: 'waste');
        expect(t.takeException(), isNull, reason: 'build menu');
        await t.drag(find.byKey(const ValueKey('build-detail-waste')), const Offset(0, -2000));
        await t.pump(const Duration(milliseconds: 200));
        expect(t.takeException(), isNull, reason: 'build menu detail end');
        final confirm = t.getRect(find.byKey(const ValueKey('build-confirm')));
        expect(confirm.bottom, lessThanOrEqualTo(h), reason: 'the confirm button stays on screen');
        expect(confirm.height, greaterThanOrEqualTo(48));
        await closeAll(t);
        await openParcel(t, e, care, locale: Locale(loc));
        expect(t.takeException(), isNull, reason: 'upgrade sheet');
        await closeAll(t);
        await openParcel(t, e, care2, locale: Locale(loc));
        expect(t.takeException(), isNull, reason: 'construction sheet');
        expect(t.getRect(find.byKey(const ValueKey('parcel-progress'))).bottom, lessThanOrEqualTo(h));
        await closeAll(t);
        await openLand(t, e, locale: Locale(loc), district: 'south');
        expect(t.takeException(), isNull, reason: 'land');
        await closeAll(t);
      });
    }
  }
}
