import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/app.dart' show resolveLocale;
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/ui/atlas_image.dart';

import '../helpers.dart';

/// Loads the rendered sprite atlas (small scale) and hands it to the dialogs (they find it through [SpriteAtlasHolder]).
Future<SpriteAtlas> loadAtlas(WidgetTester t) async {
  final (_, a) = await loadStageAssets(t, stages: const [], scale: 0.25);
  SpriteAtlasHolder.atlas = a;
  return a;
}

/// Makes dialogs behave as if the atlas had not loaded yet (the flat fallbacks are drawn).
void emptyAtlas() => SpriteAtlasHolder.atlas = null;

Widget hostApp({required Widget Function(BuildContext context) opener, Locale locale = const Locale('en')}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveLocale,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
      home: Scaffold(body: Builder(builder: (context) => Center(child: opener(context)))),
    );

/// Pumps a bare app with an "open" button that shows [show]'s dialog / sheet, taps it and lets it settle.
/// The value the dialog pops with is appended to [results].
Future<void> pumpOpen<T>(
  WidgetTester t, {
  required Future<T?> Function(BuildContext context) show,
  List<T?>? results,
  Locale locale = const Locale('en'),
}) async {
  await t.pumpWidget(hostApp(
    locale: locale,
    opener: (context) => TextButton(
      onPressed: () async {
        final r = await show(context);
        results?.add(r);
      },
      child: const Text('open'),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

/// A village with plenty of coins (nothing built yet): the one free parcel set is the core's six.
GameEngine village({double coins = 1e9, int seed = 4}) {
  // the old per-parcel menu tests describe strict zones: a city without a neighbour graph (city 1 soft zones: test/unit/adjacency_test.dart)
  final e = newEngine(seed: seed, graph: false);
  e.s.coins = coins;
  e.tick(0.1);
  return e;
}

/// Puts a finished [type] at [level] on [parcel] directly in the state (no cost, no construction) and refreshes the city.
void standBuilding(GameEngine e, int parcel, String type, int level, {bool refresh = true}) {
  e.s.city.parcels[parcel]
    ..type = type
    ..level = level
    ..state = ParcelState.built
    ..progress = 0;
  if (refresh) e.refreshCity();
}

/// Opens every district and every building type of the scenario (claimed quests far ahead).
void unlockEverything(GameEngine e) {
  e.s.questsClaimed = 99;
  e.disaster.firstDisasterTriggered = true; // the story finale is not what these tests are about
  e.refreshCity();
}

/// Letters of every language the dialogs must fit in.
const List<String> kLocales = ['en', 'ar', 'tr'];

/// The phone sizes of the acceptance list.
const List<(double, double)> kSizes = [(360, 640), (360, 800), (411, 891), (600, 960)];

/// Puts a problem on the map whatever the story step. A problem can only exist once the building that fixes it is
/// open, so this opens exactly that step (claimed quests) and switches the scenario's scripted events off (they would
/// add other problems at that step).
bool spawnForced(GameEngine e, String kind, {bool scripted = false}) {
  final c = e.cityCfg!;
  final fix = c.kind(kind)?.fixedBy;
  final need = fix == null ? 0 : c.scenario.typeUnlock(fix);
  if (e.s.questsClaimed < need) e.s.questsClaimed = need;
  for (var i = 0; i < c.scenario.events.length; i++) {
    e.s.city.eventsDone.add(i);
  }
  e.refreshCity();
  return e.spawnProblem(kind, scripted: scripted);
}

/// The shown satisfaction jumps to what the indicators call for (it normally follows with inertia).
void settleSatisfaction(GameEngine e) {
  e.pinSatisfaction(null);
  e.s.city.sat = e.satisfactionTarget;
  e.refreshCity();
}
