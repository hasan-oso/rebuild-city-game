import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/disaster_banner.dart';
import 'package:omranha/ui/emergency_ui.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// REWORK_PLAN 3.3 on the real screen: an incident marker on the map, a tap sends a crew; the played finale with its
/// preparation tray, the waves and the result.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<(HomeScreenState, GameEngine, dynamic)> pumpHome(WidgetTester t, {double w = 360, double h = 640}) async {
    await setScreen(t, w, h, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.5);
    final points = await loadParcelPoints(t, stages: [1]);
    final engine = newEngine(seed: 7);
    engine.s.stats.collected = 5;
    engine.pinSatisfaction(60.0);
    for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'school'), (3, 'house'), (4, 'clinic'), (5, 'house'), (6, 'shop')]) {
      engine.s.city.parcels[i]
        ..type = ty
        ..level = 1
        ..state = ParcelState.built;
    }
    engine.refreshCity();
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas, points: points));
    await t.pump();
    await pumpSeconds(t, 2);
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine, assets);
  }

  testWidgets('an incident shows in the strip and on the map; tapping its marker sends the crew', (t) async {
    final (home, engine, assets) = await pumpHome(t);
    expect(find.byType(DisasterBanner), findsNothing);
    final inc = engine.spawnIncident(kind: 'fire', parcel: 0)!;
    await pumpSeconds(t, 1.5);
    expect(find.byType(DisasterBanner), findsOneWidget);
    expect(find.byKey(const ValueKey('crew-chip-general')), findsOneWidget);
    home.focusTarget(const FocusParcel(0));
    await pumpSeconds(t, 2);
    final g = home.stageGeometry!;
    final pc = assets[0].city.parcel(0)!;
    final at = g.incidentMarker(pc).center;
    final idle = engine.crews!.idleCrews.length;
    await t.tapAt(at);
    await t.pump();
    expect(engine.crews!.idleCrews.length, idle - 1, reason: 'a crew left');
    expect(inc.taken, isTrue);
    await pumpSeconds(t, 45);
    expect(engine.crews!.incidents, isEmpty);
    await pumpSeconds(t, 2);
    expect(find.byType(DisasterBanner), findsNothing, reason: 'nothing to do: the strip is gone');
    expect(t.takeException(), isNull);
  });

  testWidgets('finale: tray with four options, a barrier needs a building, ready starts the waves, the result shows stars', (t) async {
    final (home, engine, assets) = await pumpHome(t);
    expect(engine.startFinale(), isTrue);
    await pumpSeconds(t, 1.5);
    expect(find.byKey(const ValueKey('finale-ready')), findsOneWidget);
    for (final o in ['barrier', 'generator', 'crew', 'shelter']) {
      expect(find.byKey(ValueKey('finale-opt-$o')), findsOneWidget);
    }
    await t.tap(find.byKey(const ValueKey('finale-opt-crew')));
    await t.pump();
    expect(engine.disaster.active!.picks.containsKey('crew'), isTrue);
    await t.tap(find.byKey(const ValueKey('finale-opt-barrier')));
    await t.pump();
    expect(home.playUi.pick.value, 'barrier');
    home.focusTarget(const FocusParcel(0));
    await pumpSeconds(t, 2);
    final g = home.stageGeometry!;
    await t.tapAt(g.parcelTapRect(assets[0].city.parcel(0)!).center);
    await t.pump();
    expect(engine.disaster.active!.picks['barrier'], 0);
    expect(home.playUi.pick.value, isNull);
    await t.tap(find.byKey(const ValueKey('finale-ready')));
    await pumpSeconds(t, 1.5);
    expect(engine.disaster.active!.phase, DisasterPhase.impact);
    expect(find.byKey(const ValueKey('finale-ready')), findsNothing);
    // play the waves: send a crew to whatever runs out first
    for (var i = 0; i < 100; i++) {
      await pumpSeconds(t, 1);
      final open = engine.crews!.incidents.where((x) => !x.taken).toList()..sort((a, b) => a.left.compareTo(b.left));
      if (open.isNotEmpty && engine.crews!.idleCrews.isNotEmpty) engine.dispatchCrew(open.first.id);
      if (engine.disaster.active?.phase == DisasterPhase.recovery) break;
    }
    await pumpSeconds(t, 1);
    expect(engine.disaster.active?.stars ?? 1, inInclusiveRange(1, 3));
    engine.s.coins = 1e13;
    engine.repairAllDisasters();
    await pumpSeconds(t, 1);
    expect(find.byKey(const ValueKey('finale-result-ok')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('finale-result-ok')));
    await pumpSeconds(t, 1);
    expect(find.byKey(const ValueKey('finale-result-ok')), findsNothing);
    expect(t.takeException(), isNull);
    // keep the unused import honest
    expect(emergencyInfo, isNotNull);
  });
}
