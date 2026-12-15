import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/crews.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/moment_builders.dart';
import 'package:omranha/ui/moments.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';

import '../helpers.dart';

/// Store kit: raw game screens (the real main screen and its real sheets) at 1080x1920 for the three store languages.
/// Writes docs/store/_raw/LANG/NN_name.png; tools/store_compose.py adds the caption band and writes docs/store/screens.
/// Run: flutter test test/tool/store_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> save(WidgetTester t, GlobalKey key, String lang, String name) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/store/_raw/$lang/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }

  /// A lived-in village: nine buildings in the three districts, money, two crews' worth of services.
  GameEngine richVillage() {
    final engine = newEngine(seed: 7, cfg: EconomyConfig.loadFile());
    engine.s.stats.collected = 40;
    engine.s.coins = 5e6;
    engine.s.levels[0] = 12;
    engine.s.levels[1] = 6;
    engine.pinSatisfaction(72.0);
    engine.s.city.districts.addAll(['east', 'north']);
    for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'school'), (3, 'house'), (4, 'clinic'), (5, 'house'), (6, 'shop'), (7, 'shelter'), (8, 'park')]) {
      if (i >= engine.s.city.parcels.length) break;
      engine.s.city.parcels[i]
        ..type = ty
        ..level = 3
        ..state = ParcelState.built;
    }
    engine.s.playSeconds = 2400;
    engine.refreshCity();
    engine.skipGuide();
    return engine;
  }

  for (final lang in ['en', 'ar', 'tr']) {
    testWidgets('store screens $lang', (t) async {
      await setScreen(t, 360, 640, dpr: 3);
      final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
      final points = await loadParcelPoints(t, stages: [1]);
      final key = GlobalKey();

      Future<GameEngine> boot(GameEngine engine) async {
        final app = newApp(engine: engine, ads: FakeAdService(off: true));
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 2);
        return engine;
      }

      Future<void> closeAll() async {
        t.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
        await pumpSeconds(t, 0.5);
      }

      // 01 build next to each other: the placement preview with the green/red numbers
      {
        final engine = richVillage();
        engine.s.coins = 1e9;
        engine.s.questsClaimed = 30;
        final home = (await boot(engine), t.state<HomeScreenState>(find.byType(HomeScreen))).$2;
        await pumpSeconds(t, 10);
        await t.tap(find.byKey(const ValueKey('build-button')));
        await pumpSeconds(t, 1.0);
        await t.tap(find.byKey(const ValueKey('palette-park')));
        await pumpSeconds(t, 0.8);
        final pv = engine.placementPreviews('park');
        if (pv.isNotEmpty) {
          final best = pv.entries.reduce((a, b) => a.value.score >= b.value.score ? a : b).key;
          home.focusTarget(FocusParcel(best));
          await pumpSeconds(t, 1.5);
          home.placement.select(best);
        }
        await pumpSeconds(t, 0.6);
        await save(t, key, lang, '01_adjacency');
        await t.pumpWidget(const SizedBox());
      }

      // 02 a citizen asks: the decision card with both effects written
      {
        final engine = richVillage();
        await boot(engine);
        engine.s.reqPending = 'bakery_queue';
        engine.pinSatisfaction(null);
        await pumpSeconds(t, 1);
        await t.tap(find.byKey(const ValueKey('request-chip')));
        await pumpSeconds(t, 1);
        await save(t, key, lang, '02_request');
        await t.pumpWidget(const SizedBox());
      }

      // 03 the emergency with its star rating: crews are sent by hand, the result shows the stars
      {
        final engine = richVillage();
        await boot(engine);
        await pumpSeconds(t, 2);
        expect(engine.startFinale(), isTrue);
        await pumpSeconds(t, 1.5);
        engine.choosePrep('crew');
        engine.choosePrep('barrier', parcel: 4);
        await pumpSeconds(t, 1.5);
        engine.finaleReady();
        await pumpSeconds(t, 3);
        var shotWave = false;
        var sinceGoing = 0;
        for (var i = 0; i < 400 && engine.disaster.active != null; i++) {
          for (final x in engine.crews!.incidents.where((x) => !x.taken)) {
            engine.dispatchCrew(x.id);
          }
          final going = engine.crews!.crews.any((c) => c.phase == CrewPhase.going);
          if (going && !shotWave) {
            sinceGoing++;
            if (sinceGoing == 3) {
              await save(t, key, lang, '03_emergency');
              shotWave = true;
              break;
            }
          }
          // the crews of a well served city arrive in time: speed the trucks up (after the wave shot) so that the finale is won
          if (shotWave || !going) {
            for (final c in engine.crews!.crews) {
              if (c.phase == CrewPhase.going || c.phase == CrewPhase.working) c.left = c.left < 1.2 ? c.left : 1.2;
            }
          }
          await pumpSeconds(t, 0.5);
        }
        await t.pumpWidget(const SizedBox());
      }

      // 04 a city is finished: the big celebration moment (stars, chest, what comes next)
      {
        final engine = richVillage();
        engine.s.newTerm.bankedStars = 6;
        engine.s.newTerm.termSeconds = 5400;
        engine.s.life.maxPopulation = 140;
        engine.s.reqAnswered = 7;
        await boot(engine);
        final ctx = t.element(find.byType(HomeScreen));
        showBigMoment(ctx, cityMoment(AppLocalizations.of(ctx), engine, 0, last: false));
        await pumpSeconds(t, 4);
        await save(t, key, lang, '04_city_done');
        await closeAll();
        await t.pumpWidget(const SizedBox());
      }

      // 05 daily challenges (Goals section)
      {
        final engine = richVillage();
        final now = DateTime.now();
        engine.refreshChallenges(now);
        engine.s.challenges.daily = [
          // equal numbers on purpose: the Arabic progress text "a / b" shows mirrored in the game (reported to the owner)
          DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))
            ..progress = 20
            ..claimed = true,
          DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 3,
          DailyChallenge(templateId: 'good_adjacency', target: 2, reward: const Reward('gems', 3))
            ..progress = 2
            ..claimed = true,
        ];
        await boot(engine);
        await t.tap(find.byKey(const ValueKey('city-button')));
        await pumpSeconds(t, 0.6);
        await t.tap(find.byKey(const ValueKey('hub-sec-goals')));
        await t.pump(const Duration(milliseconds: 300));
        if (find.byKey(const ValueKey('hub-tab-challenges')).evaluate().isNotEmpty) await t.tap(find.byKey(const ValueKey('hub-tab-challenges')));
        await pumpSeconds(t, 0.8);
        await save(t, key, lang, '05_challenges');
        await t.pumpWidget(const SizedBox());
      }

      // 06 the daily calendar (Goals section)
      {
        final engine = richVillage();
        final now = DateTime.now();
        for (var d = 3; d >= 1; d--) {
          engine.claimCalendar(now.subtract(Duration(days: d)));
        }
        engine.noteDay(now);
        await boot(engine);
        await t.tap(find.byKey(const ValueKey('city-button')));
        await pumpSeconds(t, 0.6);
        await t.tap(find.byKey(const ValueKey('hub-sec-goals')));
        await t.pump(const Duration(milliseconds: 300));
        if (find.byKey(const ValueKey('hub-tab-calendar')).evaluate().isNotEmpty) await t.tap(find.byKey(const ValueKey('hub-tab-calendar')));
        await pumpSeconds(t, 0.8);
        await save(t, key, lang, '06_calendar');
        await t.pumpWidget(const SizedBox());
      }

      // 07 the council
      {
        final engine = richVillage();
        await boot(engine);
        for (final id in ['village', 'town', 'city']) {
          engine.s.region.records[id] = engine.s.region.recordOf(id)
            ..finished = true
            ..goals = true;
        }
        engine.s.council.granted['cr_damage_1'] = 2;
        engine.buyCouncil('eco_income_1');
        await pumpSeconds(t, 1);
        await t.tap(find.byKey(const ValueKey('council-button')));
        await pumpSeconds(t, 0.8);
        await save(t, key, lang, '07_council');
        await t.pumpWidget(const SizedBox());
      }

      // 08 landmarks (the ad button of a running build is hidden by the fake service: the store images show no ads)
      {
        final engine = richVillage();
        engine.s.newTerm.bankedStars = 6;
        engine.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3;
        final long = engine.cfg.landmarksCfg!.landmarks['old_library']!;
        final k = long.stages.indexWhere((x) => x.workSeconds >= engine.cfg.landmarksCfg!.adMinStageSeconds);
        engine.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
        engine.s.gems = 500;
        engine.s.coins = 1e9;
        engine.startLandmark('old_library');
        await boot(engine);
        await t.tap(find.byKey(const ValueKey('city-button')));
        await pumpSeconds(t, 0.6);
        await t.tap(find.byKey(const ValueKey('hub-sec-collection')));
        await t.pump(const Duration(milliseconds: 300));
        if (find.byKey(const ValueKey('hub-tab-landmarks')).evaluate().isNotEmpty) await t.tap(find.byKey(const ValueKey('hub-tab-landmarks')));
        await pumpSeconds(t, 0.6);
        await save(t, key, lang, '08_landmarks');
        await t.pumpWidget(const SizedBox());
      }
      expect(t.takeException(), isNull);
    });
  }

  // Caption images: the text is shaped by Flutter with the real Cairo font (Arabic joins, Turkish letters), outlined for the band.
  testWidgets('store captions', (t) async {
    final data = jsonDecode(File('docs/store/captions.json').readAsStringSync()) as Map<String, dynamic>;
    const navy = Color(0xFF2A2350);
    final key = GlobalKey();

    Future<void> render(String lang, String text, String name, {required double start, required Color fill, required double maxW, required int maxLines}) async {
      final dir = lang == 'ar' ? TextDirection.rtl : TextDirection.ltr;
      var size = start;
      TextStyle style(double sz, {Paint? fg}) => TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, fontSize: sz, height: 1.25, foreground: fg, color: fg == null ? fill : null);
      TextPainter tp;
      while (true) {
        tp = TextPainter(text: TextSpan(text: text, style: style(size)), textDirection: dir, textAlign: TextAlign.center, maxLines: maxLines)..layout(maxWidth: maxW);
        if (!tp.didExceedMaxLines) break;
        size -= 2;
      }
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = size / 7
        ..color = navy;
      final h = tp.height + size / 4;
      await setScreen(t, maxW + 40, h + 40, dpr: 1);
      await t.pumpWidget(Directionality(
        textDirection: dir,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: maxW + 40,
              height: h + 40,
              child: Center(
                child: SizedBox(
                  width: maxW,
                  child: Stack(children: [
                    Text(text, textAlign: TextAlign.center, maxLines: maxLines, style: style(size, fg: stroke)),
                    Text(text, textAlign: TextAlign.center, maxLines: maxLines, style: style(size)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pump();
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File('docs/store/_raw/$lang/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!);
    }

    for (final lang in ['en', 'ar', 'tr']) {
      final caps = (data['captions'][lang] as List).cast<String>();
      for (var i = 0; i < caps.length; i++) {
        await render(lang, caps[i], 'cap_${(i + 1).toString().padLeft(2, '0')}', start: 100, fill: Colors.white, maxW: 940, maxLines: 2);
      }
      await render(lang, data['tagline'][lang] as String, 'feat_tag', start: 40, fill: const Color(0xFFF7C948), maxW: 520, maxLines: 1);
      await render(lang, data['featureSub'][lang] as String, 'feat_sub', start: 28, fill: Colors.white, maxW: 520, maxLines: 1);
    }
  });
}
