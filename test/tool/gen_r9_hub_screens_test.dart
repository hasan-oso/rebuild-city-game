import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// R9: every page of the Mayor hub (the sections and their sub-pages) in Arabic and English at 320x568 and 360x640.
/// Writes docs/screenshots/r9_hub_NAME_LANG_WxH.png (set the prefix with `--dart-define=R9_PREFIX=r9_hub_before_`).
/// Run: flutter test test/tool/gen_r9_hub_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const prefix = String.fromEnvironment('R9_PREFIX', defaultValue: 'r9_hub_');
  final today = DateTime(2026, 12, 11, 9);
  final cfg = EconomyConfig.loadFile();

  Future<void> save(WidgetTester t, GlobalKey key, String name) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/screenshots/$prefix$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }

  /// A mid-game city with something to claim in every section.
  GameEngine rich() {
    final e = newEngine(seed: 4, cfg: cfg);
    e.s.coins = 1e9;
    e.tick(0.1);
    e.refreshChallenges(today);
    e.s.challenges.daily = [
      DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))..progress = 20,
      DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 1,
      DailyChallenge(templateId: 'good_adjacency', target: 2, reward: const Reward('gems', 3)),
    ];
    e.s.decor.add('pond');
    e.s.newTerm.bankedStars = 6;
    e.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3;
    final long = e.cfg.landmarksCfg!.landmarks['old_library']!;
    final k = long.stages.indexWhere((x) => x.workSeconds >= e.cfg.landmarksCfg!.adMinStageSeconds);
    e.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
    e.s.gems = 500;
    e.startLandmark('old_library');
    for (var d = 3; d >= 1; d--) {
      e.claimCalendar(today.subtract(Duration(days: d + 1)));
    }
    e.noteDay(today);
    e.s.life.buildingsBuilt = 60;
    e.s.life.collected = 400;
    e.s.life.upgrades = 30;
    e.tick(1.2);
    e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
    return e;
  }

  const tabs = [
    HubTab.overview,
    HubTab.indicators,
    HubTab.needs,
    HubTab.challenges,
    HubTab.calendar,
    HubTab.landmarks,
    HubTab.rank,
    HubTab.region,
  ];

  for (final lang in ['ar', 'en', 'tr']) {
    for (final (w, h) in [(320.0, 568.0), (360.0, 640.0)]) {
      if (lang == 'tr' && w != 320.0) continue;
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r9 hub screens $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final key = GlobalKey();
        for (final tab in tabs) {
          if (lang == 'tr' && tab != HubTab.overview && tab != HubTab.challenges && tab != HubTab.calendar) continue;
          final e = rich();
          await t.pumpWidget(RepaintBoundary(
            key: key,
            child: hostApp(
              locale: Locale(lang),
              opener: (context) => TextButton(
                onPressed: () => showDialog<HubExit>(
                    context: context,
                    builder: (_) => CityHub(engine: e, tab: tab, ads: FakeAdService(), runAd: (_) async => true, clock: () => today)),
                child: const Text('open'),
              ),
            ),
          ));
          await t.tap(find.text('open'));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
          await save(t, key, '${tab.name}_$tag');
          await t.pumpWidget(const SizedBox());
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
