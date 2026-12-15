import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'dart:typed_data';

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart' show ByteData, CachingAssetBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/stage/landmark_spot.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

import '../stage/landmark_obstacles.dart';


/// Generator (R8): finds, per city map, the reserved spot of the landmark (assets/config/landmark_spots.json).
/// The spot is the biggest sprite scale at which a landmark's footprint (pad diamond + body column, the same rectangles
/// the map draws and taps) clears every parcel tap rect, plot, bubble, arrow, price pill, marker, gold spot, district board and
/// walking road of the city at the fit camera of five phone sizes (so the same frame point is clear on all of them),
/// nearest to the play centre inside the core. A city with no such place gets no entry and shows no landmark on its map.
/// Run: flutter test test/tool/gen_landmark_spots_test.dart
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final b = await File(key).readAsBytes();
    return ByteData.sublistView(Uint8List.fromList(b));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EdgeInsets insetsFor(Size s, double inset) {
    final m = HudMetrics.forHeight(s.height);
    return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
  }

  final sizes = <Size, EdgeInsets>{
    const Size(360, 640): insetsFor(const Size(360, 640), 24),
    const Size(320, 568): insetsFor(const Size(320, 568), 24),
    const Size(360, 800): insetsFor(const Size(360, 800), 24),
    const Size(411, 891): insetsFor(const Size(411, 891), 28),
    const Size(600, 960): insetsFor(const Size(600, 960), 24),
  };

  testWidgets('landmark spots', (t) async {
    final stages = <int>[for (var s = 1; s <= 5; s++) if (File('assets/stages/stage$s/city.json').existsSync()) s];
    // read from disk so a stage the pubspec does not list yet (cities 4 / 5 before they are wired) is found too
    final assets = <int, StageAssets>{};
    await t.runAsync(() async {
      for (final s in stages) {
        assets[s - 1] = await StageAssets.load(s, bundle: _DiskBundle(), scale: 0.25);
      }
    });
    final out = <String, dynamic>{};
    for (final stage in stages) {
      final a = assets[stage - 1]!;
      final core = a.scene.coreRect;
      // per size: geometry + obstacles in dp
      final geos = <StageGeometry>[];
      final obs = <List<Rect>>[];
      final lab = <List<String>>[];
      for (final e in sizes.entries) {
        final g = StageGeometry(view: e.key, scene: a.scene, insets: e.value, bounds: StageGeometry.boundsFor(a.scene, a.city, const <String>{}));
        g.pickGoldSpots([
          for (var l = 0; l < a.scene.plots.length; l++) StageGeometry.hit(g.bubbleRect(l, 64)),
          ...g.markerRects(a.city),
        ]);
        final (o, lb) = landmarkObstacles(g, a);
        geos.add(g);
        obs.add(o);
        lab.add(lb);
      }
      Map<String, dynamic>? best;
      for (final fs in const [0.7, 0.62, 0.55, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25]) {
        final cands = <(double, Offset)>[];
        for (var y = core.top + 300; y < core.bottom - 100; y += 24) {
          for (var x = core.left + 200; x < core.right - 200; x += 24) {
            final anchor = Offset(x, y);
            var ok = true;
            for (var i = 0; i < geos.length && ok; i++) {
              final g = geos[i];
              final spot = LandmarkSpot(anchor, fs);
              final r = LandmarkFootprint.bounds(g, spot).inflate(3);
              final ins = sizes.values.elementAt(i);
              if (i < 2 && (r.left < 2 || r.right > g.view.width - 2 || r.top < ins.top || r.bottom > g.view.height - ins.bottom)) {
                ok = false;
                break;
              }
              for (final o in obs[i]) {
                if (LandmarkFootprint.hits(g, spot, o.inflate(3))) {
                  ok = false;
                  break;
                }
              }
            }
            if (ok) cands.add(((anchor - a.scene.playCenter).distanceSquared, anchor));
          }
        }
        if (cands.isNotEmpty) {
          cands.sort((p, q) => p.$1.compareTo(q.$1));
          best = {'anchor': [cands.first.$2.dx.round(), cands.first.$2.dy.round()], 'scale': fs};
          break;
        }
      }
      if (best == null) {
        // ignore: avoid_print
        print('stage $stage: NO clear place (left out)');
      } else {
        out['stage$stage'] = best;
        // ignore: avoid_print
        print('stage $stage: $best');
      }
    }
    File('assets/config/landmark_spots.json').writeAsStringSync('${const JsonEncoder.withIndent(' ').convert({'version': 1, 'spots': out})}\n');
  });
}
