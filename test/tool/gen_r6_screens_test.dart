import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/connectivity.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/connectivity_gate.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/new_term_sheet.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// Rework R6: the internet gate, challenges, landmarks, the new-term summary and every rewarded-ad offer that R6 added
/// or reshaped. en + ar, 360x640 and 320x568. Writes docs/screenshots/r6_NAME_LANG_WxH.png.
/// Run: flutter test test/tool/gen_r6_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> save(WidgetTester t, GlobalKey key, String name) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }

  GameEngine challengesEngine() {
    final e = village();
    e.refreshChallenges(DateTime(2026, 12, 11, 9));
    e.s.challenges.daily = [
      DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))..progress = 20,
      DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 1,
      DailyChallenge(templateId: 'good_adjacency', target: 2, reward: const Reward('gems', 3)),
    ];
    e.s.decor.add('pond');
    return e;
  }

  GameEngine landmarksEngine() {
    final e = village();
    e.s.newTerm.bankedStars = 6;
    e.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3;
    final long = e.cfg.landmarksCfg!.landmarks['old_library']!;
    final k = long.stages.indexWhere((x) => x.workSeconds >= e.cfg.landmarksCfg!.adMinStageSeconds);
    e.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
    e.s.gems = 500;
    e.startLandmark('old_library');
    return e;
  }

  GameEngine doneEngine() {
    final e = village();
    final cs = e.cfg.regionCfg.cities;
    for (var i = 0; i < e.cfg.stageCount && i < cs.length; i++) {
      e.s.region.records[cs[i].id] = e.s.region.recordOf(cs[i].id)
        ..finished = true
        ..goals = true;
    }
    return e;
  }

  GameEngine replayEngine() {
    final e = village();
    e.disaster.stageClimacticResolved = true;
    e.s.finaleStars[0] = 2;
    return e;
  }

  for (final lang in ['en', 'ar']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r6 screens $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final key = GlobalKey();
        final ads = FakeAdService();
        Future<void> open(Future<void> Function(BuildContext) show) async {
          await t.pumpWidget(RepaintBoundary(
            key: key,
            child: hostApp(
              locale: Locale(lang),
              opener: (context) => TextButton(onPressed: () => show(context), child: const Text('open')),
            ),
          ));
          await t.tap(find.text('open'));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }

        Future<void> hub(GameEngine e, HubTab tab) => open((ctx) async {
              await showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: tab, ads: ads, runAd: (_) async => true));
            });

        // 1. the internet gate (offline at launch)
        final fake = FakeConnectivityChecker(online: false);
        final mon = ConnectivityMonitor(checker: fake, clock: DateTime.now);
        await mon.check();
        await t.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
            home: ConnectivityGate(monitor: mon, child: const Scaffold(body: SizedBox())),
          ),
        ));
        await t.pump(const Duration(milliseconds: 300));
        await save(t, key, 'r6_gate_$tag');
        mon.dispose();
        await t.pumpWidget(const SizedBox());

        // 2. challenges (a finished one with the doubling ad written before it) and the decor spots
        await hub(challengesEngine(), HubTab.challenges);
        await save(t, key, 'r6_challenges_$tag');
        await t.pumpWidget(const SizedBox());

        // 3. landmarks (a long stage running: the speed-up ad)
        await hub(landmarksEngine(), HubTab.landmarks);
        await save(t, key, 'r6_landmarks_$tag');
        await t.pumpWidget(const SizedBox());

        // 4. new term: the region card, the summary, the charter picker
        final done = doneEngine();
        await hub(done, HubTab.region);
        await save(t, key, 'r6_region_newterm_$tag');
        await t.pumpWidget(const SizedBox());
        await open((ctx) async {
          await NewTermSheet.show(ctx, done);
        });
        await save(t, key, 'r6_newterm_summary_$tag');
        await t.ensureVisible(find.byKey(const ValueKey('charter-slow_economy')));
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.byKey(const ValueKey('charter-slow_economy')));
        await t.pump(const Duration(milliseconds: 300));
        await save(t, key, 'r6_newterm_charter_$tag');
        await t.pumpWidget(const SizedBox());

        // 5. rewarded offers: offline double (exact amount), finale retry bonus
        await open((ctx) async {
          await showDialog<void>(
            context: ctx,
            builder: (_) => const OfflineDialog(amount: 1234567, seconds: 7200, adAvailable: true, gemsCost: 5, gemsAvailable: true),
          );
        });
        await save(t, key, 'r6_ad_offline_$tag');
        await t.pumpWidget(const SizedBox());
        await hub(replayEngine(), HubTab.overview);
        await t.drag(find.byKey(const ValueKey('hub-body-overview')), const Offset(0, -150));
        await t.pump(const Duration(milliseconds: 300));
        await save(t, key, 'r6_ad_retry_$tag');
        await t.pumpWidget(const SizedBox());
        expect(t.takeException(), isNull);
      });
    }
  }
}
