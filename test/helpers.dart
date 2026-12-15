import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/app.dart' show resolveLocale;
import 'package:omranha/app_controller.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/parcel_points.dart';

EconomyConfig loadCfg({bool graph = true, bool gates = false}) => loadCfgImpl(graph: graph, gates: gates);

/// The shipped config. With [graph] false the cities lose their neighbour graph (a city without adjacency); with
/// [gates] false (the default) the stage-1 lane-level gates are removed: the UI tests describe screens, not the
/// "build more in the village" gate (that one has its own test).
EconomyConfig loadCfgImpl({bool graph = true, bool gates = false}) {
  const dir = 'assets/config';
  String rd(String n) => File('$dir/$n').readAsStringSync();
  String strip(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    m.remove('neighbors');
    return json.encode(m);
  }
  String noGates(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    m.remove('levelGates');
    return json.encode(m);
  }
  final eco = rd('economy.json');
  final n = (json.decode(eco) as Map<String, dynamic>)['stageCount'] as int;
  return EconomyConfig.fromJsonStrings(
    eco,
    [for (var i = 1; i <= n; i++) gates ? rd('stage$i.json') : noGates(rd('stage$i.json'))],
    story: rd('story.json'),
    achievements: rd('achievements.json'),
    cities: [for (var i = 1; i <= n; i++) graph ? rd('city$i.json') : strip(rd('city$i.json'))],
    managers: rd('managers.json'),
    council: rd('council.json'),
    region: rd('region.json'),
    adjacency: rd('adjacency.json'),
    requests: rd('requests.json'),
    challenges: rd('challenges.json'),
    landmarks: rd('landmarks.json'),
    newTerm: rd('new_term.json'),
  );
}


GameEngine newEngine({int seed = 1, GameState? state, EconomyConfig? cfg, bool graph = true}) {
  final c = cfg ?? loadCfg(graph: graph);
  return GameEngine(c, state ?? GameState(c), rng: math.Random(seed));
}

AppController newApp({GameEngine? engine, AdService? ads}) {
  final e = engine ?? newEngine();
  return AppController(
    engine: e,
    ads: ads ?? FakeAdService(),
    save: GameSave(e.cfg, MemorySaveStore()),
  );
}

/// Makes real Cairo glyphs available in widget tests (default test font is a box font).
Future<void> loadCairo() async {
  final loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo-Variable.ttf'));
  await loader.load();
}

Widget wrapHome(AppController app,
        {Locale? locale,
        Map<int, StageAssets>? assets,
        SpriteAtlas? atlas,
        Map<int, ParcelPoints>? points,
        bool enableStory = false}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveLocale,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
      home: HomeScreen(
        app: app,
        runStartup: false,
        enableAudio: false,
        preloadedAssets: assets,
        preloadedAtlas: atlas,
        preloadedPoints: points,
        enableStory: enableStory,
      ),
    );

Future<void> setScreen(WidgetTester t, double w, double h, {double dpr = 1}) async {
  t.view.physicalSize = Size(w * dpr, h * dpr);
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

/// Pumps [seconds] of game time in 50 ms frames.
Future<void> pumpSeconds(WidgetTester t, double seconds) async {
  final steps = (seconds / 0.05).round();
  for (var i = 0; i < steps; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Loads the real baked stage assets + customers (needs real async, so call inside testWidgets).
Future<(Map<int, StageAssets>, SpriteAtlas)> loadStageAssets(WidgetTester t, {List<int> stages = const [1], double scale = 0.75}) async {
  final out = <int, StageAssets>{};
  late SpriteAtlas atlas;
  await t.runAsync(() async {
    for (final s in stages) {
      out[s - 1] = await StageAssets.load(s, scale: scale);
    }
    atlas = await SpriteAtlas.load(scale: scale);
  });
  return (out, atlas);
}

/// Parcel / district positions of the stages' `city.json` (v2 art only; older files give no points), stage index -> points.
Future<Map<int, ParcelPoints>> loadParcelPoints(WidgetTester t, {List<int> stages = const [1]}) async {
  final out = <int, ParcelPoints>{};
  await t.runAsync(() async {
    for (final s in stages) {
      out[s - 1] = await ParcelPoints.load(s);
    }
  });
  return out;
}
