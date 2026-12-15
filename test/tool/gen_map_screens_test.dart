import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';

/// Renders the MAP (Mayor Campaign worlds) of the whole screen at pixelRatio 3 (1080 x 2400 physical px) with the real
/// Cairo font and the real baked stage assets into docs/screenshots (never compares pixels).
/// Run: flutter test test/tool/gen_map_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> shot(
    WidgetTester t, {
    required String name,
    required int stage,
    double w = 360,
    double h = 800,
    void Function(GameEngine e)? setup,
    Future<void> Function(WidgetTester t, GameEngine e, HomeScreenState home, StageAssets a)? after,
  }) async {
    debugPrint('SHOT $name');
    await setScreen(t, w, h, dpr: 3);
    final (assets, atlas) = await loadStageAssets(t, stages: [1, 2, 3], scale: 1.0);
    final points = await loadParcelPoints(t, stages: [1, 2, 3]);
    final key = GlobalKey();
    final engine = newEngine(seed: 7);
    final app = newApp(engine: engine);
    await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, assets: assets, atlas: atlas, points: points)));
    await t.pump();
    engine.startStage(stage);
    // income buildings stand at some levels (set directly: no milestone banners cover the picture)
    for (var lane = 0; lane < engine.lanes; lane++) {
      engine.s.levels[lane] = lane == 0 ? 14 : (lane % 2 == 1 ? 9 : (lane == engine.lanes - 1 ? 6 : 0));
      engine.s.pending[lane] = engine.s.levels[lane] > 0 ? 3 + lane * 2.0 : 0;
    }
    engine.s.stats.collected = 20; // the first-minute "tap to collect" hint is over
    setup?.call(engine);
    engine.s.coins = 1e6;
    await pumpSeconds(t, 1);
    final home = t.state<HomeScreenState>(find.byType(HomeScreen));
    // the developed layers of the bought districts decode in real async time
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3000)));
    await pumpSeconds(t, 28); // the city settles, the banners of its mood and milestones come and go
    if (after != null) await after(t, engine, home, assets[stage]!);
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await t.pumpWidget(const SizedBox());
  }

  /// Buys [districts] and stands a mixed set of finished buildings (every type, levels 1..3, universities on the
  /// large parcels) on the owned parcels, leaving every [gap]-th one empty (its for-sale sign).
  void grow(GameEngine e, List<String> districts, {int gap = 4}) {
    e.s.questsClaimed = 99;
    e.s.coins = 1e30;
    e.refreshCity();
    for (final d in districts) {
      expect(e.buyDistrict(d), isTrue, reason: d);
    }
    final cfg = e.cityCfg!;
    const kinds = ['house', 'school', 'clinic', 'waste', 'park', 'house', 'house'];
    var n = 0;
    for (var i = 0; i < cfg.parcels.length; i++) {
      final pc = cfg.parcels[i];
      if (!e.s.city.owns(pc.district)) continue;
      n++;
      if (n % gap == 0) continue;
      final large = pc.size == 'L';
      final type = large ? (cfg.type('university') != null ? 'university' : 'park') : kinds[n % kinds.length];
      final t = cfg.type(type)!;
      e.s.city.parcels[i]
        ..type = type
        ..level = 1 + (n * 7) % t.maxLevel
        ..state = ParcelState.built
        ..progress = 0;
    }
    e.s.city.population = 900;
    e.refreshCity();
  }

  /// The first empty parcel of an owned district (frame order), optionally of [district].
  int emptyParcel(GameEngine e, {String? district}) {
    final cfg = e.cityCfg!;
    for (var i = 0; i < cfg.parcels.length; i++) {
      if (e.s.city.parcels[i].state == ParcelState.empty && e.s.city.owns(cfg.parcels[i].district) && (district == null || cfg.parcels[i].district == district)) {
        return i;
      }
    }
    throw StateError('no empty parcel');
  }

  testWidgets('map: a fresh village (core only, signs on the empty parcels, boards of the wild districts)', (t) async {
    await shot(t, name: 'map_core', stage: 0, after: (t, e, home, a) async {
      // the default view of the stage, then a look to the left where the west board stands (inside the camera bounds)
      final g = home.stageGeometry!;
      expect(home.camera.camera, StageCamera.fit);
      // the top-left corner the camera allows: the north board (under the HUD cards at the default view) and the west board show
      home.camera.jumpTo(g.layout.focus(const Offset(880, 1800), const Offset(180, 450), 1.0));
      await pumpSeconds(t, 0.5);
    });
  });

  testWidgets('map: the default view of a fresh village', (t) async {
    await shot(t, name: 'map_start', stage: 0, after: (t, e, home, a) async {
      expect(home.camera.camera, StageCamera.fit);
    });
  });

  testWidgets('map: a grown city (stage 3, districts bought, mixed buildings, a construction site, a problem marker)', (t) async {
    await shot(t, name: 'map_grown', stage: 2, setup: (e) {
      grow(e, ['north', 'east']);
      expect(e.spawnProblem('outbreak', scripted: true), isTrue);
    }, after: (t, e, home, a) async {
      final cfg = e.cityCfg!;
      // a standing building of the core is raised one level: its site shows (it keeps working: no mood banner)
      final site = [for (var i = 0; i < cfg.parcels.length; i++) i].firstWhere((i) => cfg.parcels[i].district == 'core' && e.s.city.parcels[i].state == ParcelState.built);
      e.s.city.parcels[site]
        ..state = ParcelState.upgrading
        ..progress = 0.3;
      final g = home.stageGeometry!;
      final pr = e.s.city.problems.first;
      final marker = g.problemMarkerFrame(pr.anchorType, pr.anchor, a.city)!;
      final mid = (a.city.parcel(site)!.anchor + marker) / 2;
      home.camera.jumpTo(g.layout.focus(mid, const Offset(180, 500), 0.85));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
    });
  });

  testWidgets('map: zoomed out over the whole city (every district owned)', (t) async {
    await shot(t, name: 'map_zoomed_out', stage: 2, setup: (e) => grow(e, ['north', 'east', 'south', 'west'], gap: 5), after: (t, e, home, a) async {
      final g = home.stageGeometry!;
      home.camera.jumpTo(StageCamera(zoom: g.layout.minZoom));
      await pumpSeconds(t, 0.4);
      home.camera.jumpTo(g.layout.focus(g.scene.playCenter, Offset(180, (g.insets.top + 800 - g.insets.bottom) / 2), g.layout.minZoom));
      await pumpSeconds(t, 0.4);
    });
  });

  testWidgets('map: a construction site close up, and the pop of a finished building', (t) async {
    await shot(t, name: 'map_site', stage: 2, setup: (e) => grow(e, ['north']), after: (t, e, home, a) async {
      final p = emptyParcel(e, district: 'core');
      e.s.city.parcels[p]
        ..type = 'clinic'
        ..level = 1
        ..state = ParcelState.building
        ..progress = 0.4;
      final g = home.stageGeometry!;
      final at = a.city.parcel(p)!;
      home.camera.jumpTo(g.layout.focus(at.anchor.translate(0, -140), const Offset(180, 420), 1.8));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
    });
    await shot(t, name: 'map_pop', stage: 2, setup: (e) => grow(e, ['north']), after: (t, e, home, a) async {
      e.s.coins = 1e30;
      final cfg = e.cityCfg!;
      int? p;
      for (var i = 0; i < cfg.parcels.length && p == null; i++) {
        if (e.s.city.parcels[i].state != ParcelState.empty || !e.s.city.owns(cfg.parcels[i].district)) continue;
        for (final t in cfg.buildings) {
          if (p == null && e.startBuild(i, t.id)) p = i;
        }
      }
      expect(p, isNotNull);
      final g = home.stageGeometry!;
      final at = a.city.parcel(p!)!;
      home.camera.jumpTo(g.layout.focus(at.anchor.translate(0, -140), const Offset(180, 420), 1.8));
      await pumpSeconds(t, 2.15); // the site ends, the building pops
    });
  });
}
