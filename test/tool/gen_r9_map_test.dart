import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// P4 Golden Snapshots per stage: start, mid, disaster, end (12 total).
/// Renders full screen at pixelRatio 3 with real Cairo font into docs/screenshots/goldens/.
/// Inspects that no blank/void regions exist and colors are vivid.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> shot(
    WidgetTester t, {
    required String name,
    required int stage,
    double w = 360,
    double h = 640,
    void Function(GameEngine e)? setup,
    Future<void> Function(WidgetTester t, GameEngine e, HomeScreenState home, StageAssets a)? after,
  }) async {
    debugPrint('GOLDEN $name');
    await setScreen(t, w, h, dpr: 3);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 1.0);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    final key = GlobalKey();
    final engine = newEngine(seed: 11);
    final app = newApp(engine: engine);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: wrapHome(app, assets: assets, atlas: atlas, points: points),
    ));
    await t.pump();

    engine.startStage(stage);
    for (var lane = 0; lane < engine.lanes; lane++) {
      engine.s.levels[lane] = lane == 0 ? 12 : (lane % 2 == 1 ? 8 : 4);
      engine.s.pending[lane] = 3.0 + lane * 2.0;
    }
    engine.s.stats.collected = 20;

    setup?.call(engine);
    engine.s.coins = 1e7;
    await pumpSeconds(t, 1.0);

    final home = t.state<HomeScreenState>(find.byType(HomeScreen));
    if (after != null) {
      await after(t, engine, home, assets[stage]!);
    } else {
      await pumpSeconds(t, 0.5);
    }

    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final raw = byteData!.buffer.asUint8List();

      // Check for blank/void regions: ensure screen has no transparent void pixels
      int transparentCount = 0;
      int solidCount = 0;
      double totalBrightness = 0;
      for (int i = 0; i < raw.length; i += 4) {
        final a = raw[i + 3];
        if (a < 10) {
          transparentCount++;
        } else {
          solidCount++;
          final r = raw[i];
          final g = raw[i + 1];
          final b = raw[i + 2];
          totalBrightness += (0.299 * r + 0.587 * g + 0.114 * b);
        }
      }
      expect(transparentCount, 0, reason: 'No transparent void pixels should exist in golden $name');
      final avgBrightness = solidCount > 0 ? totalBrightness / solidCount : 0.0;
      expect(avgBrightness, greaterThan(30.0), reason: 'Screen should not be pitch black in golden $name');

      final pngData = await img.toByteData(format: ui.ImageByteFormat.png);
      return pngData!.buffer.asUint8List();
    });

    final dir = Directory('docs/screenshots');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('docs/screenshots/r9_map_$name.png').writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  void setupMid(GameEngine e, List<String> districts) {
    e.s.city.districts.addAll(districts);
    final cfg = e.cityCfg!;
    for (var i = 0; i < cfg.parcels.length; i++) {
      final p = cfg.parcels[i];
      if (p.district == 'core' || districts.contains(p.district)) {
        if (i % 2 == 0) {
          final types = e.typesForParcel(i);
          if (types.isNotEmpty) {
            e.s.city.parcels[i]
              ..type = types.first.id
              ..level = 2
              ..state = ParcelState.built;
          }
        }
      }
    }
    e.refreshCity();
  }

  void setupEnd(GameEngine e, List<String> districts) {
    e.s.city.districts.addAll(districts);
    final cfg = e.cityCfg!;
    for (var i = 0; i < cfg.parcels.length; i++) {
      final types = e.typesForParcel(i);
      if (types.isNotEmpty) {
        e.s.city.parcels[i]
          ..type = types.first.id
          ..level = 3
          ..state = ParcelState.built;
      }
    }
    e.s.city.sat = 88.0;
    e.refreshCity();
  }

  group('R9 map shots', () {
    final tag = Platform.environment['R9_TAG'] ?? 'before';
    for (var st = 0; st < 3; st++) {
      final dist = ['east', 'west'];
      testWidgets('c${st + 1}_start', (t) async {
        await shot(t, name: '${tag}_c${st + 1}_start', stage: st);
      });
      testWidgets('c${st + 1}_mid', (t) async {
        await shot(t, name: '${tag}_c${st + 1}_mid', stage: st, setup: (e) => setupMid(e, ['east']));
      });
      testWidgets('c${st + 1}_end', (t) async {
        await shot(t, name: '${tag}_c${st + 1}_end', stage: st, setup: (e) => setupEnd(e, dist));
      });
    }
    testWidgets('small_end', (t) async {
      await shot(t, name: '${tag}_c1_end_320x568', stage: 0, w: 320, h: 568, setup: (e) => setupEnd(e, ['east', 'west']));
    });
  });
}
