import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// R9 perf: frame cost of the largest city (stage 3, every parcel built, three districts) with the look layer on vs off.
/// The numbers are printed (`R9PERF`) for docs/perf.md; the test only guards against a gross regression.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  testWidgets('look layer frame cost on the largest city', (t) async {
    await setScreen(t, 360, 640, dpr: 3);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 1.0);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    final engine = newEngine(seed: 11);
    await t.pumpWidget(wrapHome(newApp(engine: engine), assets: assets, atlas: atlas, points: points));
    await t.pump();
    engine.startStage(2);
    engine.s.city.districts.addAll(['east', 'west']);
    final cfg = engine.cityCfg!;
    for (var i = 0; i < cfg.parcels.length; i++) {
      final types = engine.typesForParcel(i);
      if (types.isNotEmpty) {
        engine.s.city.parcels[i]
          ..type = types.first.id
          ..level = 3
          ..state = ParcelState.built;
      }
    }
    engine.s.city.sat = 88.0;
    engine.refreshCity();
    engine.s.coins = 1e7;
    await pumpSeconds(t, 1.0);
    expect(t.state<HomeScreenState>(find.byType(HomeScreen)), isNotNull);

    Future<double> msPerFrame(bool on) async {
      MapLook.enabled = on;
      final sw = Stopwatch()..start();
      for (var i = 0; i < 90; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      sw.stop();
      return sw.elapsedMicroseconds / 1000 / 90;
    }

    await msPerFrame(true); // warm up
    var on = 0.0, off = 0.0;
    for (var r = 0; r < 3; r++) {
      off += await msPerFrame(false);
      on += await msPerFrame(true);
    }
    MapLook.enabled = true;
    on /= 3;
    off /= 3;
    debugPrint('R9PERF ms/frame (pump incl. build+layout+paint, test host): look off ${off.toStringAsFixed(2)}, look on ${on.toStringAsFixed(2)}');
    expect(on, lessThan(off * 1.5 + 2.0), reason: 'the look layer must stay cheap');
  });
}
