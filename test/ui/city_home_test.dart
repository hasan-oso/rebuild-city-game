import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/art/icon_art.dart';
import 'package:omranha/ui/widgets.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/ad_coins_button.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/ui/build_menu.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/guide.dart';
import 'package:omranha/ui/bottom_bar.dart' show RedDot;
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/land_dialog.dart';
import 'package:omranha/ui/milestone_banner.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

/// The Mayor Campaign inside the real HomeScreen: the main City button, the HUD chip, the hub / build menu / parcel
/// sheet / land flows driven the way the map drives them, event reactions and the citizen voice.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);
  setUp(resetCameraHintForTest);

  final en = lookupAppLocalizations(const Locale('en'));

  /// The village (stage 1) home screen with the first-minute hint over and 1e12 coins; the parcels' positions come from
  /// the stage's `city.json`.
  Future<(HomeScreenState, GameEngine)> pumpHome(
    WidgetTester t, {
    Locale locale = const Locale('en'),
    Size size = const Size(360, 800),
    int built = 0,
    double coins = 1e12,
  }) async {
    await setScreen(t, size.width, size.height, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.25);
    final points = await loadParcelPoints(t, stages: [1]);
    final engine = newEngine(seed: 5);
    for (var i = 0; i < built; i++) {
      engine.s.levels[i] = 60;
    }
    engine.s.stats.collected = 5;
    engine.s.coins = coins;
    await t.pumpWidget(
      wrapHome(
        newApp(engine: engine),
        locale: locale,
        assets: assets,
        atlas: atlas,
        points: points,
      ),
    );
    await t.pump();
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine);
  }

  Future<void> settle(WidgetTester t, [double s = 1.0]) async {
    await t.pump(const Duration(milliseconds: 16));
    await pumpSeconds(t, s);
  }

  Future<void> closeAll(WidgetTester t) => t.pumpWidget(const SizedBox());

  /// Lets a dialog / sheet slide in.
  Future<void> shown(WidgetTester t) async {
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
  }

  /// Lets a closing dialog / sheet leave the tree.
  Future<void> leave(WidgetTester t) async {
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 100));
  }

  final cityButton = find.byKey(const ValueKey('city-button'));

  group('main bar and top row', () {
    final barKeys = [
      'build-button',
      'city-button',
      'council-button',
      'shop-button',
    ];

    testWidgets(
      'the bar has the four buttons (build, city, council, shop) side by side; share lives in the settings',
      (t) async {
        await pumpHome(t);
        final rs = [
          for (final k in barKeys) t.getRect(find.byKey(ValueKey(k))),
        ];
        for (var i = 0; i < rs.length; i++) {
          expect(rs[i].width, greaterThanOrEqualTo(48));
          expect(rs[i].height, greaterThanOrEqualTo(48));
          expect(rs[i].height, lessThanOrEqualTo(64));
          if (i > 0) {
            expect(
              rs[i - 1].right,
              lessThanOrEqualTo(rs[i].left + 0.5),
              reason: 'in order, no overlap',
            );
          }
        }
        expect(
          find.byKey(const ValueKey('income-x2')),
          findsNothing,
          reason: 'the giant x2 button is gone from the bar',
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is GameIconView && w.icon == GameIcon.hall,
          ),
          findsOneWidget,
        );
        expect(
          find.byTooltip(en.shareButtonTooltip),
          findsNothing,
          reason: 'no share button in the bar',
        );
        await t.tap(find.byTooltip(en.settingsTooltip));
        await t.pump(const Duration(milliseconds: 400));
        expect(find.byType(SettingsDialog), findsOneWidget);
        expect(
          find.byKey(const ValueKey('settings-share')),
          findsOneWidget,
          reason: 'share lives in the settings now',
        );
        expect(t.takeException(), isNull);
        await closeAll(t);
      },
    );

    testWidgets(
      'at most one red dot on the bar: problems first, and it is small (<= 12 dp)',
      (t) async {
        final (_, engine) = await pumpHome(t);
        final dots = find.byType(RedDot);
        expect(engine.cityAlerts, 0);
        expect(spawnForced(engine, 'garbage'), isTrue);
        expect(spawnForced(engine, 'outbreak'), isTrue);
        engine.s.coins = 1e15;
        await t.pump(const Duration(milliseconds: 200));
        expect(
          dots.evaluate().length,
          lessThanOrEqualTo(1),
          reason: 'only the most important alert gets a dot',
        );
        expect(dots, findsOneWidget);
        expect(t.getSize(dots).width, lessThanOrEqualTo(12));
        final city = t.getRect(find.byKey(const ValueKey('city-button')));
        expect(
          t.getRect(dots).center.dx,
          inInclusiveRange(city.left, city.right),
          reason: 'the city problems win: the dot sits on the city button',
        );
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'a tap on the city button or on the satisfaction face opens the City Hub and does not move the map',
      (t) async {
        final (home, _) = await pumpHome(t);
        expect(find.byType(CityHub), findsNothing);
        await t.tap(find.byKey(const ValueKey('city-button')));
        await shown(t);
        expect(find.byType(CityHub), findsOneWidget);
        expect(t.widget<CityHub>(find.byType(CityHub)).tab, HubTab.status);
        expect(home.camera.camera, StageCamera.fit);
        await t.tap(find.byKey(const ValueKey('hub-close')));
        await leave(t);
        expect(find.byType(CityHub), findsNothing);
        await t.tap(find.byKey(const ValueKey('hud-face')));
        await shown(t);
        expect(
          find.byType(CityHub),
          findsOneWidget,
          reason: 'the face opens the hub too',
        );
        // trophies and the chronicle moved into the hub
        expect(find.byKey(const ValueKey('hub-trophies')), findsOneWidget);
        expect(find.byKey(const ValueKey('hub-chronicle')), findsOneWidget);
        await closeAll(t);
      },
    );

    testWidgets(
      'RTL (Arabic): the bar mirrors (build on the right), the hub opens with Arabic texts',
      (t) async {
        await pumpHome(t, locale: const Locale('ar'));
        final ar = lookupAppLocalizations(const Locale('ar'));
        final build = t.getRect(find.byKey(const ValueKey('build-button')));
        final shop = t.getRect(find.byKey(const ValueKey('shop-button')));
        expect(
          build.center.dx,
          greaterThan(shop.center.dx),
          reason: 'first item = rightmost in RTL',
        );
        await t.tap(find.byKey(const ValueKey('city-button')));
        await shown(t);
        expect(find.text(ar.mayorTitle), findsOneWidget);
        expect(find.text(ar.hubTabOverview), findsOneWidget);
        expect(t.takeException(), isNull);
        await closeAll(t);
      },
    );

    for (final (w, h) in [...kSizes, (320.0, 568.0)]) {
      for (final loc in kLocales) {
        testWidgets(
          'the bar fits and does not overlap (${w.toInt()}x${h.toInt()} $loc)',
          (t) async {
            final (_, engine) = await pumpHome(
              t,
              locale: Locale(loc),
              size: Size(w, h),
            );
            spawnForced(engine, 'garbage');
            spawnForced(engine, 'outbreak');
            await t.pump(const Duration(milliseconds: 200));
            expect(t.takeException(), isNull);
            final rs = [
              for (final k in barKeys) t.getRect(find.byKey(ValueKey(k))),
            ];
            for (var i = 0; i < rs.length; i++) {
              expect(rs[i].left, greaterThanOrEqualTo(0));
              expect(rs[i].right, lessThanOrEqualTo(w + 1));
              expect(rs[i].bottom, lessThanOrEqualTo(h));
              for (var j = i + 1; j < rs.length; j++) {
                expect(rs[i].overlaps(rs[j]), isFalse);
              }
            }
            await closeAll(t);
          },
        );
      }
    }
  });

  group('the one ad offer', () {
    testWidgets(
      'the main screen shows at most one ad button, and the hub has none of its own',
      (t) async {
        final (home, _) = await pumpHome(t);
        int adButtons() =>
            find
                .byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey &&
                      (w.key as ValueKey).value.toString().startsWith('offer-'),
                )
                .evaluate()
                .length +
            find.byType(AdCoinsChip).evaluate().length;
        expect(adButtons(), lessThanOrEqualTo(1));
        home.openHub();
        await shown(t);
        expect(find.byKey(const ValueKey('hub-ad-slot')), findsNothing);
        expect(t.takeException(), isNull);
        await closeAll(t);
      },
    );
  });

  group('Show me and the map entry points', () {
    testWidgets(
      '"Show me" on a build advice: the hub closes, the camera moves to the parcel, the build menu opens with the type picked',
      (t) async {
        final (home, engine) = await pumpHome(t);
        final advice = engine.advice.first;
        expect(advice.kind, 'build');
        final before = home.camera.camera;
        await t.tap(cityButton);
        await shown(t);
        await t.ensureVisible(find.byKey(const ValueKey('advice-show-0')));
        await t.tap(find.byKey(const ValueKey('advice-show-0')));
        await leave(t);
        await settle(t, 0.8);
        expect(find.byType(CityHub), findsNothing);
        expect(find.byType(BuildMenu), findsOneWidget);
        final menu = t.widget<BuildMenu>(find.byType(BuildMenu));
        expect(menu.preselect, advice.type);
        expect(menu.parcel, advice.parcel);
        expect(menu.parcel, engine.suggestParcel(advice.type!));
        expect(
          home.camera.camera,
          isNot(before),
          reason: 'the camera moved to the suggested parcel',
        );
        expect(
          find.byKey(ValueKey('build-detail-${advice.type}')),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await closeAll(t);
      },
    );

    testWidgets(
      'the camera keeps the parcel in the free area above the sheet; cancelling brings the old view back',
      (t) async {
        final (home, engine) = await pumpHome(t);
        final before = home.camera.camera;
        final parcel = engine.suggestParcel('house')!;
        home.openBuildMenu(parcel, preselectType: 'house');
        await shown(t);
        await settle(t, 0.8);
        expect(find.byType(BuildMenu), findsOneWidget);
        final moved = home.camera.camera;
        expect(moved, isNot(before));
        final inset = home.mapInsets(sheetHeight: buildSheetHeight(800));
        expect(
          inset.bottom,
          greaterThan(buildSheetHeight(800)),
          reason: 'the sheet covers the bottom bar',
        );
        // close without building
        await t.tap(find.byKey(const ValueKey('sheet-close')));
        await leave(t);
        await settle(t, 0.8);
        expect(find.byType(BuildMenu), findsNothing);
        expect(engine.parcels[parcel].state, ParcelState.empty);
        expect(home.camera.camera.zoom, closeTo(before.zoom, 0.02));
        await closeAll(t);
      },
    );

    testWidgets(
      'building from the menu starts the construction, shows the toast and leaves the camera on the site',
      (t) async {
        final (home, engine) = await pumpHome(t);
        final parcel = engine.suggestParcel('house')!;
        final coins = engine.s.coins;
        home.openBuildMenu(parcel);
        await shown(t);
        await t.tap(find.byKey(const ValueKey('build-confirm')));
        await t.pump(const Duration(milliseconds: 100));
        expect(engine.parcels[parcel].state, ParcelState.building);
        expect(engine.s.coins, lessThan(coins));
        expect(
          find.text(en.toastBuildStarted(en.bld_house_name)),
          findsOneWidget,
        );
        await leave(t);
        await settle(t, 0.8);
        expect(find.byType(BuildMenu), findsNothing);
        expect(
          home.camera.camera,
          isNot(StageCamera.fit),
          reason: 'the player watches the construction',
        );
        await pumpSeconds(t, 3);
        expect(
          find.text(en.toastBuildStarted(en.bld_house_name)),
          findsNothing,
          reason: 'the toast goes away by itself',
        );
        await closeAll(t);
      },
    );

    testWidgets(
      'openBuildMenu on a busy / built parcel opens the parcel sheet; openParcelSheet on an empty one the build menu',
      (t) async {
        final (home, engine) = await pumpHome(t);
        engine.startBuild(0, 'house');
        home.openBuildMenu(0);
        await shown(t);
        expect(find.byType(ParcelSheet), findsOneWidget);
        expect(find.byType(BuildMenu), findsNothing);
        await t.tap(find.byKey(const ValueKey('sheet-close')));
        await leave(t);
        home.openParcelSheet(3);
        await shown(t);
        expect(find.byType(BuildMenu), findsOneWidget);
        expect(find.byType(ParcelSheet), findsNothing);
        await t.tap(find.byKey(const ValueKey('sheet-close')));
        await leave(t);
        // out of range: ignored
        home.openBuildMenu(99);
        home.openParcelSheet(-1);
        await t.pump(const Duration(milliseconds: 400));
        expect(find.byType(BuildMenu), findsNothing);
        expect(find.byType(ParcelSheet), findsNothing);
        await closeAll(t);
      },
    );

    testWidgets(
      'a parcel of a district you have not bought opens the Land dialog on that district',
      (t) async {
        final (home, engine) = await pumpHome(t);
        final parcel = engine.parcels.firstWhere((p) => !p.districtOwned);
        home.openBuildMenu(parcel.index);
        await shown(t);
        expect(find.byType(LandDialog), findsOneWidget);
        expect(
          t.widget<LandDialog>(find.byType(LandDialog)).district,
          parcel.district,
        );
        expect(find.byType(BuildMenu), findsNothing);
        await closeAll(t);
      },
    );

    testWidgets(
      'openLand: the camera looks at the for-sale board and returns; buying shows the new district',
      (t) async {
        final (home, engine) = await pumpHome(t);
        unlockEverything(engine);
        final before = home.camera.camera;
        home.openLand(districtId: 'east');
        await shown(t);
        await settle(t, 0.6);
        expect(find.byType(LandDialog), findsOneWidget);
        expect(home.camera.camera, isNot(before));
        await t.ensureVisible(find.byKey(const ValueKey('buy-district-east')));
        await t.tap(find.byKey(const ValueKey('buy-district-east')));
        await t.pump(const Duration(milliseconds: 400));
        expect(
          engine.districts.firstWhere((d) => d.id == 'east').owned,
          isTrue,
        );
        expect(
          find.text(en.bannerDistrict(en.district_east)),
          findsWidgets,
          reason: 'the banner announces it',
        );
        await t.tap(find.text(en.close));
        await leave(t);
        await settle(t, 0.8);
        expect(find.byType(LandDialog), findsNothing);
        expect(
          home.camera.camera,
          isNot(before),
          reason: 'the new district is in view',
        );
        expect(t.takeException(), isNull);
        await closeAll(t);
      },
    );

    testWidgets(
      'openProblem: the hub opens on the Status tab with that problem highlighted',
      (t) async {
        final (home, engine) = await pumpHome(t);
        spawnForced(engine, 'garbage');
        final p = engine.problems.single;
        home.openProblem(p.id);
        await shown(t);
        await settle(t, 0.5);
        expect(find.byType(CityHub), findsOneWidget);
        expect(t.widget<CityHub>(find.byType(CityHub)).focusProblem, p.id);
        expect(find.byKey(ValueKey('solve-${p.id}')), findsOneWidget);
        await closeAll(t);
      },
    );

    testWidgets(
      'openHub(tab) opens that tab; a second open while it is up is ignored',
      (t) async {
        final (home, _) = await pumpHome(t);
        home.openHub(tab: HubTab.indicators);
        await shown(t);
        expect(
          find.byKey(const ValueKey('indicator-happiness')),
          findsOneWidget,
        );
        home.openHub();
        await shown(t);
        expect(find.byType(CityHub), findsOneWidget);
        await closeAll(t);
      },
    );

    testWidgets(
      'no free parcel for the advisor\'s building: a toast says so; with land to buy the Land dialog opens',
      (t) async {
        final (home, engine) = await pumpHome(t);
        for (var i = 0; i < 6; i++) {
          standBuilding(engine, i, 'house', 1, refresh: false);
        }
        engine.s.questsClaimed =
            4; // the school is open: the education row exists
        engine.refreshCity();
        expect(engine.suggestParcel('house'), isNull);
        home.openHub(tab: HubTab.needs);
        await shown(t);
        await t.ensureVisible(find.byKey(const ValueKey('need-education')));
        await t.tap(find.byKey(const ValueKey('need-education')));
        await leave(t);
        expect(find.text(en.hubNoFreeParcel), findsOneWidget);
        expect(find.byType(BuildMenu), findsNothing);
        expect(
          find.byType(LandDialog),
          findsNothing,
          reason: 'no district is open to buy yet',
        );
        await pumpSeconds(t, 3);
        unlockEverything(engine);
        home.openHub(tab: HubTab.needs);
        await shown(t);
        await t.ensureVisible(find.byKey(const ValueKey('need-education')));
        await t.tap(find.byKey(const ValueKey('need-education')));
        await leave(t);
        await settle(t, 0.4);
        expect(find.byType(LandDialog), findsOneWidget);
        await closeAll(t);
      },
    );

    testWidgets(
      'an upgrade request from the hub opens the parcel sheet of that building',
      (t) async {
        final (home, engine) = await pumpHome(t);
        for (var i = 0; i < 6; i++) {
          standBuilding(engine, i, 'house', 1, refresh: false);
        }
        engine.refreshCity();
        home.openHub(tab: HubTab.needs);
        await shown(t);
        await t.ensureVisible(
          find.byKey(const ValueKey('need-action-housing')),
        );
        await t.tap(find.byKey(const ValueKey('need-action-housing')));
        await leave(t);
        await settle(t, 0.4);
        expect(find.byType(ParcelSheet), findsOneWidget);
        expect(t.widget<ParcelSheet>(find.byType(ParcelSheet)).parcel, 0);
        expect(find.text(en.upgradeToLevel(2)), findsOneWidget);
        await closeAll(t);
      },
    );

    testWidgets(
      'the hub never opens over another dialog and the map cannot open sheets while one is up',
      (t) async {
        final (home, _) = await pumpHome(t);
        await t.tap(find.byTooltip(en.settingsTooltip));
        await t.pump(const Duration(milliseconds: 400));
        home.openHub();
        home.openBuildMenu(0);
        home.openLand();
        await shown(t);
        expect(find.byType(CityHub), findsNothing);
        expect(find.byType(BuildMenu), findsNothing);
        expect(find.byType(LandDialog), findsNothing);
        await closeAll(t);
      },
    );
  });

  group('reactions to city events', () {
    testWidgets(
      'a finished building: banner with its name (upgrade: its level), one at a time, gone by itself',
      (t) async {
        final (_, engine) = await pumpHome(t);
        engine.pinSatisfaction(
          engine.satisfaction,
        ); // no star / mood banner from the satisfaction rising meanwhile
        expect(engine.startBuild(0, 'house'), isTrue);
        engine.tick(30); // 10 s of construction, then done
        await t.pump(const Duration(milliseconds: 400));
        expect(engine.parcels[0].state, ParcelState.built);
        expect(find.text(en.bannerBuilt(en.bld_house_name)), findsWidgets);
        expect(find.byType(MilestoneBanner), findsOneWidget);
        await pumpSeconds(t, 3);
        expect(find.byType(MilestoneBanner), findsNothing);
        expect(engine.startUpgrade(0), isTrue);
        expect(
          find.text(en.toastUpgradeStarted(en.bld_house_name, 2)),
          findsNothing,
        );
        await t.pump(const Duration(milliseconds: 200));
        expect(
          find.text(en.toastUpgradeStarted(en.bld_house_name, 2)),
          findsOneWidget,
        );
        engine.tick(60);
        await t.pump(const Duration(milliseconds: 400));
        expect(
          find.text(en.bannerUpgraded(en.bld_house_name, 2)),
          findsWidgets,
        );
        await pumpSeconds(t, 3);
        await closeAll(t);
      },
    );

    testWidgets(
      'a mood that drops: an alert banner with the new verdict; a mood that rises: a normal banner',
      (t) async {
        final (_, engine) = await pumpHome(t);
        engine.pinSatisfaction(
          64,
        ); // content (the satisfaction itself moves with inertia; tested apart)
        await t.pump(const Duration(milliseconds: 400));
        await pumpSeconds(t, 4);
        final mood = engine.mood;
        expect(mood, 3);
        engine.pinSatisfaction(54); // the people grumble
        await t.pump(const Duration(milliseconds: 400));
        expect(
          engine.mood,
          lessThan(mood),
          reason: 'high rent drops the mood one step',
        );
        final banner = find.byType(MilestoneBanner);
        expect(banner, findsOneWidget);
        expect(t.widget<MilestoneBanner>(banner).info.alert, isTrue);
        expect(find.text(moodText(en, engine.mood)), findsWidgets);
        await pumpSeconds(t, 3);
        expect(banner, findsNothing);
        engine.pinSatisfaction(64); // the town is content again
        await t.pump(const Duration(milliseconds: 400));
        expect(engine.mood, mood);
        // (a star-rating banner may come first: banners show one at a time)
        var seen = false;
        for (var i = 0; i < 80 && !seen; i++) {
          seen = find.text(moodText(en, mood)).evaluate().isNotEmpty;
          if (!seen) await t.pump(const Duration(milliseconds: 100));
        }
        expect(seen, isTrue);
        expect(t.widget<MilestoneBanner>(banner).info.alert, isFalse);
        await pumpSeconds(t, 3);
        await closeAll(t);
      },
    );

    testWidgets(
      'an underfunded budget: an alert banner and the red badge; funded again: a calm banner',
      (t) async {
        final (_, engine) = await pumpHome(t);
        unlockEverything(engine);
        for (var i = 0; i < engine.lanes; i++) {
          engine.s.levels[i] = 20;
        }
        engine.s.city.population = 40;
        for (var i = 0; i < 2; i++) {
          standBuilding(engine, i, 'house', 1, refresh: false);
        }
        for (var i = 2; i < 6; i++) {
          standBuilding(
            engine,
            i,
            ['school', 'clinic', 'waste', 'park'][i - 2],
            1,
            refresh: false,
          );
        }
        engine.refreshCity();
        expect(
          engine.budgetPerSecond,
          lessThan(0),
          reason: 'upkeep above the rent',
        );
        engine.s.coins = 0;
        for (var i = 0; i < 70 && !engine.underfunded; i++) {
          engine.s.pending[0] = 0;
          engine.tick(1);
          engine.s.coins = 0;
        }
        expect(engine.underfunded, isTrue);
        // banners queue up one at a time (the 70 s of ticks raised several): wait for this one
        var seen = false;
        for (var i = 0; i < 100 && !seen; i++) {
          await t.pump(const Duration(milliseconds: 100));
          seen = find.text(en.bannerUnderfunded).evaluate().isNotEmpty;
        }
        expect(seen, isTrue, reason: 'the underfunded banner shows');
        expect(
          t.widget<MilestoneBanner>(find.byType(MilestoneBanner)).info.alert,
          isTrue,
        );
        expect(
          find.byType(RedDot),
          findsOneWidget,
          reason: 'the alert puts the one red dot on the bar',
        );
        await pumpSeconds(t, 3);
        // rent policy "high" fills the budget again
        engine.s.city.population = 80;
        engine.setRentPolicy(RentPolicy.high);
        engine.tick(1);
        await t.pump(const Duration(milliseconds: 400));
        if (!engine.underfunded) {
          expect(find.text(en.bannerFunded), findsWidgets);
        }
        await pumpSeconds(t, 3);
        await closeAll(t);
      },
    );
  });

  group('guide tips for the new flow', () {
    test(
      'the scheduler rotates through the city tips too; no tip text mentions removed things',
      () {
        final s = GuideTipScheduler(count: 9);
        final seen = <int>[];
        var now = 100.0;
        for (var i = 0; i < 9; i++) {
          final tip = s.update(now: now, idle: 99, busy: false);
          expect(tip, isNotNull);
          seen.add(tip!);
          s.dismiss();
          now += 200;
        }
        expect(seen, [0, 1, 2, 3, 4, 5, 6, 7, 8]);
        for (final loc in kLocales) {
          final l = lookupAppLocalizations(Locale(loc));
          for (var i = 6; i < 9; i++) {
            final text = guideTipText(l, 1, i);
            expect(text.trim(), isNotEmpty);
            expect(text, guideCityTip(l, i - 6));
          }
        }
        expect(
          guideTipText(en, 0, 6).toLowerCase(),
          isNot(contains('project')),
        );
      },
    );
  });
}
