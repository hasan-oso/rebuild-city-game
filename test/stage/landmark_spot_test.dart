import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/stage/landmark_spot.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

import '../helpers.dart';
import 'landmark_obstacles.dart';

/// R8: the reserved landmark spot of each city map never meets a lot, road, bubble, marker or the HUD, and the featured
/// landmark rule. A city whose map has no clean place has no entry (the landmark is simply not drawn there).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EdgeInsets insetsFor(Size s, double inset) {
    final m = HudMetrics.forHeight(s.height);
    return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
  }

  final sizes = <(String, Size, EdgeInsets)>[
    ('360x640', const Size(360, 640), insetsFor(const Size(360, 640), 24)),
    ('320x568', const Size(320, 568), insetsFor(const Size(320, 568), 24)),
    ('360x800', const Size(360, 800), insetsFor(const Size(360, 800), 24)),
    ('411x891', const Size(411, 891), insetsFor(const Size(411, 891), 28)),
    ('600x960', const Size(600, 960), insetsFor(const Size(600, 960), 24)),
  ];

  Map<int, LandmarkSpot> spots() {
    final j = jsonDecode(File('assets/config/landmark_spots.json').readAsStringSync()) as Map<String, dynamic>;
    final out = <int, LandmarkSpot>{};
    for (final e in (j['spots'] as Map<String, dynamic>).entries) {
      final m = e.value as Map<String, dynamic>;
      final a = m['anchor'] as List;
      out[int.parse(e.key.substring('stage'.length))] = LandmarkSpot(Offset((a[0] as num).toDouble(), (a[1] as num).toDouble()), (m['scale'] as num).toDouble());
    }
    return out;
  }

  test('the spots file names cities that exist, with a sane scale', () {
    final s = spots();
    expect(s, isNotEmpty);
    for (final e in s.entries) {
      expect(File('assets/stages/stage${e.key}/city.json').existsSync(), isTrue, reason: 'stage ${e.key}');
      expect(e.value.scale, inInclusiveRange(0.25, 0.7));
    }
  });

  testWidgets('the landmark footprint clears every lot, road, bubble, marker and board, and the HUD (every city with a spot, 5 phones)', (t) async {
    final s = spots();
    final (assets, _) = await loadStageAssets(t, stages: s.keys.toList(), scale: 0.25);
    for (final e in s.entries) {
      final a = assets[e.key - 1]!;
      expect(a.scene.coreRect.contains(e.value.anchor), isTrue, reason: 'stage ${e.key}: inside the core of the city');
      for (final (name, size, ins) in sizes) {
        final g = StageGeometry(view: size, scene: a.scene, insets: ins, bounds: StageGeometry.boundsFor(a.scene, a.city, const <String>{}));
        g.pickGoldSpots([
          for (var l = 0; l < a.scene.plots.length; l++) StageGeometry.hit(g.bubbleRect(l, 64)),
          ...g.markerRects(a.city),
        ]);
        final (obs, labels) = landmarkObstacles(g, a);
        for (var i = 0; i < obs.length; i++) {
          expect(LandmarkFootprint.hits(g, e.value, obs[i]), isFalse, reason: 'stage ${e.key} $name: ${labels[i]} ${obs[i]}');
        }
        if (name == '360x640' || name == '320x568') {
          final b = LandmarkFootprint.bounds(g, e.value);
          expect(b.left, greaterThanOrEqualTo(0), reason: 'stage ${e.key} $name left');
          expect(b.right, lessThanOrEqualTo(size.width), reason: 'stage ${e.key} $name right');
          expect(b.top, greaterThanOrEqualTo(ins.top), reason: 'stage ${e.key} $name under the HUD card');
          expect(b.bottom, lessThanOrEqualTo(size.height - ins.bottom), reason: 'stage ${e.key} $name over the bottom bar');
          // a finger can hit it: at least 44 dp
          final tr = LandmarkFootprint.tapRect(g, e.value);
          expect(tr.width, greaterThanOrEqualTo(44));
          expect(tr.height, greaterThanOrEqualTo(44));
        }
      }
    }
  });

  testWidgets('the sprites a spot needs exist: manifest lists every landmark at every stage and they decode', (t) async {
    await t.runAsync(() async {
      final art = LandmarkArt.instance;
      art.bundle = null;
      await art.ensureManifest();
    });
    final art = LandmarkArt.instance;
    final e = newEngine(seed: 3);
    for (final d in e.landmarkDefs) {
      for (var k = 0; k <= d.stageCount; k++) {
        expect(art.has(d.id, k), isTrue, reason: '${d.id} sprite $k');
      }
      expect(art.extent(d.id), isNotNull, reason: d.id);
    }
    final loaded = await t.runAsync(() => art.load('town_clock_tower', 3));
    expect(loaded, isNotNull);
    expect(loaded!.width, greaterThan(100));
    expect(rootBundle, isNotNull);
  });

  test('featured landmark: the one under construction, else the last finished, else none', () {
    final e = newEngine(seed: 3);
    e.s.newTerm.bankedStars = 6;
    e.s.gems = 500;
    e.s.coins = 1e30;
    expect(FeaturedLandmark.pick(e), isNull, reason: 'nothing started: no landmark on the map');
    e.s.landmarks.projects['town_clock_tower'] = LandmarkProject()..stagesDone = 3;
    final f = FeaturedLandmark.pick(e)!;
    expect(f.id, 'town_clock_tower');
    expect(f.building, isFalse);
    expect(f.sprite, 3);
    e.s.landmarks.projects['grand_fountain'] = LandmarkProject()..stagesDone = 1;
    expect(FeaturedLandmark.pick(e, prefer: 'town_clock_tower')!.id, 'town_clock_tower', reason: 'the one that just finished stays');
    e.startLandmark('grand_fountain');
    final g = FeaturedLandmark.pick(e, prefer: 'town_clock_tower')!;
    expect(g.id, 'grand_fountain', reason: 'a running build always shows');
    expect(g.building, isTrue);
    expect(g.sprite, 1);
  });
}
