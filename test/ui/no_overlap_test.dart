import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/disaster_banner.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/slots.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';
import 'overlap_support.dart';

/// REWORK_PLAN 4.1: the main screen in every state x 4 sizes x 3 languages has no overlapping tappable elements, every
/// tap target >= 48 dp, every text >= 12 sp and not cut with "...", and >= 72 % of the screen is free of HUD slots.
/// R0 recorded this test FAILING on the old screen (overlaps, 9-11 sp text, no slots). R1 turns the guard on.
bool guardOff = false;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const sizes = <(String, double, double)>[
    ('320x568', 320, 568),
    ('360x640', 360, 640),
    ('412x915', 412, 915),
    ('tablet 800x1280', 800, 1280),
  ];
  const langs = ['en', 'ar', 'tr'];

  void midCity(GameEngine e) {
    e.s.city.districts.addAll(['east']);
    final cfg = e.cityCfg!;
    for (var i = 0; i < cfg.parcels.length; i++) {
      final p = cfg.parcels[i];
      if ((p.district == 'core' || p.district == 'east') && i % 4 == 0) {
        final types = e.typesForParcel(i);
        if (types.isNotEmpty) {
          e.s.city.parcels[i]
            ..type = types.first.id
            ..level = 2
            ..state = ParcelState.built;
        }
      }
    }
    e.refreshCity();
  }

  final states = <String, void Function(GameEngine e, HomeScreenState? home)>{
    'start': (e, h) {},
    'mid': (e, h) {
      for (var lane = 0; lane < e.lanes; lane++) {
        e.s.levels[lane] = lane == 0 ? 12 : 4;
        e.s.pending[lane] = 3.0 + lane;
      }
      midCity(e);
    },
    'emergency': (e, h) {
      midCity(e);
      e.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 1.0, prepDuration: 1.0);
    },
    'placement': (e, h) {
      midCity(e);
    },
    // R4 item 5a: the building sheet with its manager / auto-collect row, with and without a neighbour's request chip
    'sheet': (e, h) {
      for (var lane = 0; lane < e.lanes; lane++) {
        e.s.levels[lane] = lane == 0 ? 12 : 4;
      }
      midCity(e);
    },
    'sheetRequest': (e, h) {
      for (var lane = 0; lane < e.lanes; lane++) {
        e.s.levels[lane] = lane == 0 ? 12 : 4;
      }
      midCity(e);
      e.s.reqPending = 'bakery_queue';
    },
    'cityEnd': (e, h) {
      midCity(e);
      for (var i = 0; i < e.cityCfg!.parcels.length; i++) {
        final types = e.typesForParcel(i);
        if (types.isNotEmpty) {
          e.s.city.parcels[i]
            ..type = types.first.id
            ..level = 3
            ..state = ParcelState.built;
        }
      }
      e.s.city.sat = 88;
      e.refreshCity();
    },
  };

  for (final (sname, w, h) in sizes) {
    for (final lang in langs) {
      testWidgets('no overlap, big targets, readable text: $sname $lang', skip: guardOff, (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.5);
        final points = await loadParcelPoints(t, stages: [1]);
        final problems = <String>[];
        for (final st in states.entries) {
          final engine = newEngine(seed: 7);
          final app = newApp(engine: engine);
          await t.pumpWidget(wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points));
          await t.pump();
          engine.startStage(0);
          st.value(engine, null);
          engine.s.coins = 5e5;
          await pumpSeconds(t, 1.0);
          final home = t.state<HomeScreenState>(find.byType(HomeScreen));
          if (st.key == 'placement') {
            final type = engine.buildingTypes.firstWhere((x) => x.unlocked && x.freeParcels > 0).id;
            home.placement.startBuild(type);
            await pumpSeconds(t, 0.5);
          }
          if (st.key == 'sheet' || st.key == 'sheetRequest') {
            home.sheetLane.value = 0;
            await pumpSeconds(t, 0.6);
            expect(find.byType(UpgradeSheet), findsOneWidget);
            expect(find.byKey(const ValueKey('sheet-manager-assign-0')), findsOneWidget);
          }
          if (st.key == 'emergency') {
            home.disasterBanner.value = const DisasterInfo(
              id: 'dis_flood',
              kind: DisasterType.flood,
              phase: 'preparation',
              secondsRemaining: 45,
              target: FocusPoint(Offset(180, 400)),
              canOfferHelp: true,
            );
            await pumpSeconds(t, 0.5);
          }
          final screen = Size(w, h);
          final hits = collectTappables(t, screen);
          for (final x in overlaps(hits)) {
            problems.add('[${st.key}] overlap: $x');
          }
          for (final x in tooSmall(hits)) {
            problems.add('[${st.key}] small target: $x');
          }
          for (final x in textProblems(t)) {
            problems.add('[${st.key}] text: $x');
          }
          // painted map elements (money bubbles, upgrade dots) must stay clear of every HUD slot and show <= 3 bubbles
          final geo = home.geoOut.value;
          if (geo == null) problems.add('[${st.key}] no map geometry: the map did not build');
          if (geo != null) {
            final layout = SlotLayout(screen, EdgeInsets.zero);
            final hud = [for (final sl in [HudSlot.top, HudSlot.goal, HudSlot.offer, HudSlot.bottom]) layout.rect(sl)];
            var shown = 0;
            for (var lane = 0; lane < engine.lanes; lane++) {
              if (!engine.isBuilt(lane) || engine.pending(lane) <= 0) continue;
              final r = geo.bubbleRect(lane, 60);
              shown++;
              if (shown > 3) break;
              for (final h in hud) {
                if (r.overlaps(h)) problems.add('[${st.key}] bubble of lane $lane overlaps HUD slot $h');
              }
            }
          }
          if (st.key == 'placement') {
            if (find.byKey(const ValueKey('goal-chip')).evaluate().isNotEmpty) problems.add('[placement] goal chip still visible');
            if (find.byKey(const ValueKey('placement-confirm')).evaluate().isEmpty) problems.add('[placement] no confirm button');
          }
          final share = coveredShare(t, screen);
          if (share <= 0 || share > SlotSpec.maxCoveredShare) {
            problems.add('[${st.key}] HUD slots cover ${(share * 100).toStringAsFixed(1)} % (must be 0 < x <= 28 %)');
          }
          expect(t.takeException(), isNull, reason: 'exception in ${st.key}');
          await t.pumpWidget(const SizedBox());
        }
        expect(problems, isEmpty, reason: problems.take(25).join('\n'));
      });
    }
  }
}
