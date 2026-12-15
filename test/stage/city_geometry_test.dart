import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show FlutterError, debugPrint;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

import '../helpers.dart';

/// Mayor Campaign overlays on the map (schema v2 city.json): parcels, their for-sale signs, construction sites, problem
/// markers and the district boards never meet a money bubble (and its tail), an upgrade arrow, a price pill or a
/// gold-coin spot, at every size and zoom, and their tap rectangles never overlap each other or an income plot; StageAssets
/// copes with a missing / old / broken city.json and loads the district layers lazily within the memory budget.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EdgeInsets insetsFor(Size s, double inset) {
    final m = HudMetrics.forHeight(s.height);
    return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
  }

  final sizes = <(String, Size, EdgeInsets)>[
    ('360x640', const Size(360, 640), insetsFor(const Size(360, 640), 24)),
    ('360x800', const Size(360, 800), insetsFor(const Size(360, 800), 24)),
    ('411x891', const Size(411, 891), insetsFor(const Size(411, 891), 28)),
    ('600x960', const Size(600, 960), insetsFor(const Size(600, 960), 24)),
  ];

  /// The geometry as StageView builds it: bounds of the owned districts, gold spots picked once at the fit camera
  /// away from every bubble, marker, sign and board.
  StageGeometry geometry(StageAssets a, Size size, EdgeInsets ins, {Set<String> owned = const {}}) {
    final g = StageGeometry(view: size, scene: a.scene, insets: ins, bounds: StageGeometry.boundsFor(a.scene, a.city, owned));
    g.pickGoldSpots([
      for (var l = 0; l < a.scene.plots.length; l++) StageGeometry.hit(g.bubbleRect(l, 64)),
      ...g.markerRects(a.city),
    ]);
    return g;
  }

  /// Wedge of lane [l]'s bubble down to its roof (the lowest roof of the three forms is the longest tail).
  Rect tail(StageGeometry g, StageAssets a, int l) {
    final b = g.bubbleRect(l, 56);
    var roof = g.pt(a.scene.plots[l].anchor).dy - 220 * g.ws;
    for (var f = 1; f <= 3; f++) {
      final layer = a.building(l, f);
      if (layer != null) roof = roof > g.roofY(layer.rect, l) ? roof : g.roofY(layer.rect, l);
    }
    return Rect.fromLTRB(b.center.dx - 9 * g.u - 1, b.bottom, b.center.dx + 9 * g.u + 1, (roof - 2) > b.bottom + 10 ? roof - 2 : b.bottom + 10);
  }

  StageCamera zoomed(StageGeometry g, Size size, double zoom) =>
      zoom == 1.0 ? StageCamera.fit : g.layout.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), zoom);

  testWidgets('lane problem markers: clear of bubbles, tails, arrows, price pills and gold spots (3 stages x 4 sizes x 3 zooms)', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    for (final stage in [1, 2, 3]) {
      final a = assets[stage - 1]!;
      final lanes = a.scene.plots.length;
      for (final (name, size, ins) in sizes) {
        final g = geometry(a, size, ins);
        for (final zoom in const [1.0, 1.3, 2.0]) {
          g.applyCamera(zoomed(g, size, zoom));
          final why = 'stage $stage @ $name zoom $zoom';
          for (var lane = 0; lane < lanes; lane++) {
            final m = g.problemMarkerLane(lane);
            expect(m.width, closeTo(CityGeometry.markerDiameter * g.u, 1e-9), reason: why);
            if (zoom == 1.0) {
              expect(m.left, greaterThanOrEqualTo(0), reason: '$why marker $lane inside the screen');
              expect(m.right, lessThanOrEqualTo(size.width), reason: '$why marker $lane inside the screen');
            }
            // the badge sits on the front of its own building's pad
            expect(m.center.dy, greaterThan(g.pt(a.scene.plots[lane].anchor).dy), reason: '$why marker $lane below the anchor');
            for (var l = 0; l < lanes; l++) {
              expect(g.bubbleRect(l, 56).overlaps(m), isFalse, reason: '$why marker $lane vs bubble $l');
              expect(tail(g, a, l).overlaps(m), isFalse, reason: '$why marker $lane vs bubble tail $l');
              expect(g.arrowRect(l).overlaps(m), isFalse, reason: '$why marker $lane vs arrow $l');
              if (l != lane) expect(g.priceRect(l).overlaps(m), isFalse, reason: '$why marker $lane vs price pill $l');
              // two markers (up to 3 problems at once) never touch each other either
              if (l != lane) expect(m.overlaps(g.problemMarkerLane(l)), isFalse, reason: '$why markers $lane/$l');
            }
            if (zoom == 1.0) {
              for (var k = 0; k < 4; k++) {
                final gold = Rect.fromCenter(center: g.goldCenter(k), width: 72 * g.u, height: 72 * g.u);
                expect(gold.overlaps(m), isFalse, reason: '$why marker $lane vs gold spot $k');
              }
            }
          }
        }
        // the gold spots are still four different places (the roads are crowded at 360 dp, the markers add to it)
        final spots = [for (var k = 0; k < 4; k++) g.goldCenter(k)];
        var minD = double.infinity;
        for (var i = 0; i < 4; i++) {
          for (var j = i + 1; j < 4; j++) {
            minD = math.min(minD, (spots[i] - spots[j]).distance);
          }
        }
        expect(minD, greaterThan(5), reason: 'stage $stage @ $name gold spots apart (min distance $minD)');
      }
    }
  });

  testWidgets('parcels: counts, art inside the frame, tap rects >= 44 dp and never on each other or an income plot', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    const counts = {1: 18, 2: 24, 3: 28};
    const larges = {1: 0, 2: 1, 3: 3};
    for (final stage in [1, 2, 3]) {
      final a = assets[stage - 1]!;
      final city = a.city;
      final frame = Offset.zero & a.scene.frame;
      expect(city.parcels.length, counts[stage], reason: 'parcels of stage $stage');
      expect(city.parcels.where((p) => p.isLarge).length, larges[stage]);
      expect([for (final p in city.parcels) p.index], [for (var i = 0; i < city.parcels.length; i++) i], reason: 'indices 0..n-1');
      expect(city.districts.map((d) => d.id).toList(), ['core', 'north', 'west', 'east', 'south']);
      expect(city.districts.first.isCore, isTrue);
      expect(city.districts.where((d) => d.isCore).length, 1);
      for (final p in city.parcels) {
        expect(city.district(p.district), isNotNull, reason: 'parcel ${p.index} district ${p.district}');
        expect(frame.contains(p.anchor) && frame.contains(p.rect.topLeft) && frame.contains(p.rect.bottomRight), isTrue, reason: 'parcel ${p.index} inside the frame');
        expect(p.rect.contains(p.anchor), isTrue, reason: 'parcel ${p.index} rect holds its anchor');
        // the plot layers (rubble and the three forms) never reach a parcel's tap rect
        for (var lane = 0; lane < a.scene.plots.length; lane++) {
          for (final l in [a.rubble(lane), for (var f = 1; f <= 3; f++) a.building(lane, f)]) {
            if (l != null) expect(l.rect.overlaps(p.rect), isFalse, reason: 'stage $stage parcel ${p.index} vs plot $lane layer');
          }
        }
      }
      for (final d in city.districts.where((d) => !d.isCore)) {
        expect(frame.contains(d.signAnchor), isTrue, reason: 'board of ${d.id} inside the frame');
        expect(d.layer, isNotNull);
        expect(city.layerSpecs[d.layer], isNotNull, reason: '${d.id} layer file listed');
        expect(city.parcelsOf(d.id), isNotEmpty);
      }
      for (final (name, size, ins) in sizes) {
        final g = geometry(a, size, ins);
        for (final zoom in [1.0, 1.3, 2.0, g.layout.minZoom]) {
          g.applyCamera(zoomed(g, size, zoom));
          final why = 'stage $stage @ $name zoom ${zoom.toStringAsFixed(2)}';
          final rects = {for (final p in city.parcels) p.index: g.parcelTapRect(p)};
          for (final p in city.parcels) {
            final r = rects[p.index]!;
            expect(r.width, greaterThanOrEqualTo(44 - 1e-9), reason: '$why parcel ${p.index} width');
            expect(r.height, greaterThanOrEqualTo(44 - 1e-9), reason: '$why parcel ${p.index} height');
            expect(r.contains(g.pt(p.anchor)), isTrue, reason: '$why parcel ${p.index} holds its anchor');
            for (final q in city.parcels) {
              if (q.index > p.index) expect(r.overlaps(rects[q.index]!), isFalse, reason: '$why parcels ${p.index}/${q.index}');
            }
            for (var l = 0; l < a.scene.plots.length; l++) {
              expect(r.overlaps(StageGeometry.hit(g.bubbleRect(l, 64))), isFalse, reason: '$why parcel ${p.index} vs bubble $l');
              expect(r.overlaps(tail(g, a, l)), isFalse, reason: '$why parcel ${p.index} vs bubble tail $l');
              expect(r.overlaps(g.arrowRect(l)), isFalse, reason: '$why parcel ${p.index} vs arrow $l');
              expect(r.overlaps(g.priceRect(l)), isFalse, reason: '$why parcel ${p.index} vs price pill $l');
              expect(r.overlaps(g.problemMarkerLane(l)), isFalse, reason: '$why parcel ${p.index} vs lane marker $l');
            }
          }
        }
      }
    }
  });

  testWidgets('signs and boards: the sign stands on its pad, boards are >= 44 dp targets clear of everything (3 stages x 4 sizes x zooms)', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    for (final stage in [1, 2, 3]) {
      final a = assets[stage - 1]!;
      final city = a.city;
      final boards = city.districts.where((d) => !d.isCore).toList();
      for (final (name, size, ins) in sizes) {
        final g = geometry(a, size, ins);
        for (final zoom in [1.0, 1.3, 2.0, g.layout.minZoom]) {
          g.applyCamera(zoomed(g, size, zoom));
          final why = 'stage $stage @ $name zoom ${zoom.toStringAsFixed(2)}';
          expect(g.signScale, greaterThanOrEqualTo(g.ws - 1e-12), reason: 'a sign is never smaller than the world around it');
          expect(g.signScale, lessThanOrEqualTo(g.ws * 2.2 + 1e-9));
          if (zoom == 1.0) {
            // readable at 360 dp: the sign board is at least ~35 dp across
            expect(g.parcelSignRect(city.parcels.first).width, greaterThanOrEqualTo(35), reason: why);
          }
          for (final p in city.parcels) {
            final s = g.parcelSignRect(p);
            final r = g.parcelTapRect(p);
            expect(s.bottom, closeTo(g.pt(p.anchor).dy + CityGeometry.parcelSignArt.bottom * g.signScale, 1e-9));
            expect((s.center.dx - g.pt(p.anchor).dx).abs(), lessThan(s.width / 2), reason: '$why sign ${p.index} over its anchor');
            expect(r.left <= s.center.dx && s.center.dx <= r.right, isTrue, reason: '$why sign ${p.index} inside its tap rect (x)');
            // a sign never covers a money bubble, an arrow or a price pill
            for (var l = 0; l < a.scene.plots.length; l++) {
              expect(s.overlaps(StageGeometry.hit(g.bubbleRect(l, 64))), isFalse, reason: '$why sign ${p.index} vs bubble $l');
              expect(s.overlaps(g.arrowRect(l)), isFalse, reason: '$why sign ${p.index} vs arrow $l');
              expect(s.overlaps(g.priceRect(l)), isFalse, reason: '$why sign ${p.index} vs price $l');
            }
          }
          for (final d in boards) {
            final r = g.landSignTapRect(d);
            expect(r.width, greaterThanOrEqualTo(44 - 1e-9), reason: '$why board ${d.id}');
            expect(r.height, greaterThanOrEqualTo(44 - 1e-9), reason: '$why board ${d.id}');
            expect(r.contains(g.pt(d.signAnchor).translate(0, -10)), isTrue, reason: '$why board ${d.id} holds its foot');
            for (final o in boards) {
              if (o.id != d.id) expect(r.overlaps(g.landSignTapRect(o)), isFalse, reason: '$why boards ${d.id}/${o.id}');
            }
            // (the parcels of the board's own district are not tappable while the board stands)
            for (final p in city.parcels.where((p) => p.district != d.id)) {
              expect(r.overlaps(g.parcelTapRect(p)), isFalse, reason: '$why board ${d.id} vs parcel ${p.index}');
            }
            for (var l = 0; l < a.scene.plots.length; l++) {
              expect(r.overlaps(StageGeometry.hit(g.bubbleRect(l, 64))), isFalse, reason: '$why board ${d.id} vs bubble $l');
              expect(r.overlaps(g.problemMarkerLane(l)), isFalse, reason: '$why board ${d.id} vs lane marker $l');
            }
          }
        }
      }
    }
  });

  testWidgets('parcel problem markers: inside their tap rect, clear of bubbles, tails, arrows, pills, lane markers and each other', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    for (final stage in [1, 2, 3]) {
      final a = assets[stage - 1]!;
      final city = a.city;
      for (final (name, size, ins) in sizes) {
        final g = geometry(a, size, ins);
        for (final zoom in const [1.0, 1.3, 2.0]) {
          g.applyCamera(zoomed(g, size, zoom));
          final why = 'stage $stage @ $name zoom $zoom';
          for (final p in city.parcels) {
            final m = g.problemMarkerParcel(p);
            expect(m.width, closeTo(CityGeometry.markerDiameter * g.u, 1e-9), reason: why);
            expect(g.problemMarker('parcel', p.index, city), m);
            // the badge is on its own parcel (its centre is inside the parcel's tap rect) and its tap area wins over the parcel's
            expect(g.parcelTapRect(p).contains(m.center), isTrue, reason: '$why marker of parcel ${p.index} on its parcel');
            for (var l = 0; l < a.scene.plots.length; l++) {
              final pulse = m.inflate(CityGeometry.ringPulse);
              expect(g.bubbleRect(l, 56).overlaps(pulse), isFalse, reason: '$why marker ${p.index} vs bubble $l');
              expect(tail(g, a, l).overlaps(pulse), isFalse, reason: '$why marker ${p.index} vs bubble tail $l');
              expect(g.arrowRect(l).overlaps(pulse), isFalse, reason: '$why marker ${p.index} vs arrow $l');
              expect(g.priceRect(l).overlaps(pulse), isFalse, reason: '$why marker ${p.index} vs price $l');
              expect(g.problemMarkerLane(l).overlaps(m), isFalse, reason: '$why marker ${p.index} vs lane marker $l');
            }
            for (final q in city.parcels) {
              if (q.index > p.index) expect(m.overlaps(g.problemMarkerParcel(q)), isFalse, reason: '$why markers ${p.index}/${q.index}');
            }
          }
        }
        // gold coins keep away from every marker, sign and board (the same rule as the lane markers)
        g.applyCamera(StageCamera.fit);
        for (var k = 0; k < 4; k++) {
          final gold = Rect.fromCenter(center: g.goldCenter(k), width: 72, height: 72);
          for (final r in g.markerRects(city)) {
            expect(gold.overlaps(r), isFalse, reason: 'stage $stage @ $name gold spot $k vs $r');
          }
        }
        expect(g.markerRects(city).length, a.scene.plots.length + 2 * city.parcels.length + 4);
      }
    }
  });

  testWidgets('problemMarker: lane anchors use the pad, parcel anchors need the city art (null without it)', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [3], scale: 0.25);
    final a = assets[2]!;
    final g = geometry(a, const Size(360, 800), insetsFor(const Size(360, 800), 24));
    expect(g.problemMarker('lane', 1, a.city), g.problemMarkerLane(1));
    expect(g.problemMarker('lane', 99, a.city), isNull);
    expect(g.problemMarker('lane', -1, a.city), isNull);
    expect(g.problemMarker('parcel', 0, CityArt.empty), isNull, reason: 'no art, no marker');
    expect(g.problemMarker('parcel', 99, a.city), isNull);
    expect(g.problemMarkerFrame('parcel', 0, CityArt.empty), isNull);
    final f = g.problemMarkerFrame('lane', 2, a.city)!;
    expect(f, a.scene.plots[2].anchor + CityGeometry.laneMarkerOffset);
    expect((g.pt(f) - g.problemMarkerLane(2).center).distance, lessThan(1e-9));
    final p = a.city.parcels[5];
    expect(g.problemMarker('parcel', 5, a.city), g.problemMarkerParcel(p));
    final pf = g.problemMarkerFrame('parcel', 5, a.city)!;
    expect(p.rect.contains(pf), isTrue, reason: 'the frame point of a parcel marker is inside its rect');
  });

  group('StageAssets, city.json and the lazy district layers', () {
    testWidgets('a stage without city.json loads: no parcels, no districts, no crash', (t) async {
      late StageAssets a;
      await t.runAsync(() async {
        a = await StageAssets.load(1, bundle: _HideCityBundle(rootBundle), scale: 0.25);
      });
      expect(a.city.isEmpty, isTrue);
      expect(a.city.parcel(0), isNull);
      expect(a.loadedDistricts, isEmpty);
      expect(await t.runAsync(() => a.ensureDistrict('north')), isNull);
      expect(a.building(0, 1), isNotNull, reason: 'the regular layers are untouched');
      a.dispose();
    });

    testWidgets('an old (v1: houses / civic), a broken or an unreadable city.json gives no city art, never an exception', (t) async {
      final old = json.encode({
        'version': 1,
        'houses': [
          {'i': 0, 'anchor': [100, 200], 'rect': [0, 0, 100, 100], 'layers': ['h0_e']},
        ],
        'civic': [],
        'layers': [],
      });
      for (final text in ['{not json', old, '[]', '{"version":2,"districts":"x","parcels":5}', '']) {
        late StageAssets a;
        await t.runAsync(() async {
          a = await StageAssets.load(1, bundle: _FixedCityBundle(rootBundle, text), scale: 0.25);
        });
        expect(a.city.parcels, isEmpty, reason: text);
        expect(a.building(0, 1), isNotNull);
        a.dispose();
      }
    });

    test('entries that do not parse are skipped, the rest of the file is kept', () {
      final c = CityArt.fromJson({
        'version': 2,
        'districts': [
          {'id': 'core', 'layer': null, 'anchor': [1, 2], 'rect': [0, 0, 10, 10], 'signAnchor': [1, 2]},
          {'id': 'north', 'layer': 'd_north', 'anchor': [3, 4], 'rect': [0, 0, 20, 20], 'signAnchor': [5, 6]},
          {'id': 'bad'},
          7,
        ],
        'parcels': [
          {'i': 1, 'size': 'L', 'district': 'north', 'anchor': [10, 20], 'rect': [0, 0, 50, 60]},
          {'i': 0, 'size': 'S', 'district': 'core', 'anchor': [1, 2], 'rect': [0, 0, 5, 6]},
          {'i': 2, 'size': 'XL', 'anchor': [1, 2], 'rect': [0, 0, 5, 6]},
          {'i': 'x'},
        ],
        'layers': [
          {'name': 'd_north', 'file': 'd_north.webp', 'x': 0, 'y': 5, 'w': 300, 'h': 200},
          {'name': 'broken'},
        ],
      });
      expect(c.districts.map((d) => d.id), ['core', 'north']);
      expect(c.district('core')!.isCore, isTrue);
      expect(c.district('north')!.signAnchor, const Offset(5, 6));
      expect(c.parcels.map((p) => p.index), [0, 1], reason: 'sorted by index, the bad ones dropped');
      expect(c.parcel(1)!.isLarge, isTrue);
      expect(c.parcel(5), isNull);
      expect(c.parcelsOf('north').single.index, 1);
      expect(c.parcelBox('north'), const Rect.fromLTWH(0, 0, 50, 60));
      expect(c.parcelBox('west'), isNull);
      expect(c.layerSpecs.keys, ['d_north']);
      expect(c.layerSpecs['d_north']!.rect, const Rect.fromLTWH(0, 5, 300, 200));
    });

    test('decode scale: the caller\'s wish, the texture limit and the byte budget, whichever is smallest', () {
      const frame = Size(2400, 4500);
      // a phone asking for ~1.0: the 4096 px texture limit wins (4096 / 4500)
      expect(StageMemory.scaleFor(requested: 1.0, frame: frame, plotPixels: 2e6, districtPixels: 8e6), closeTo(4096 / 4500, 1e-9));
      // a small request is kept
      expect(StageMemory.scaleFor(requested: 0.5, frame: frame, plotPixels: 2e6, districtPixels: 8e6), 0.5);
      expect(StageMemory.scaleFor(requested: 0.01, frame: frame, plotPixels: 2e6, districtPixels: 8e6), 0.25);
      // a huge set of layers: the budget wins and the total fits
      const plots = 30e6, districts = 60e6;
      final k = StageMemory.scaleFor(requested: 1.0, frame: frame, plotPixels: plots, districtPixels: districts);
      expect(k, lessThan(4096 / 4500));
      expect((frame.width * frame.height + plots + districts) * k * k * 4, lessThanOrEqualTo(StageMemory.budgetBytes * 1.001));
      // the shipped stages at the largest wish
      for (final stage in [1, 2, 3]) {
        final city = CityArt.fromJson(json.decode(File('assets/stages/stage$stage/city.json').readAsStringSync()) as Map<String, dynamic>);
        final layers = (json.decode(File('assets/stages/stage$stage/layers.json').readAsStringSync())['layers'] as List).cast<Map<String, dynamic>>();
        final plotPx = layers.fold<double>(0, (s, m) => s + (m['w'] as num) * (m['h'] as num));
        final distPx = city.layerSpecs.values.fold<double>(0, (s, l) => s + l.rect.width * l.rect.height);
        final k = StageMemory.scaleFor(requested: 1.0, frame: frame, plotPixels: plotPx, districtPixels: distPx);
        expect(k, greaterThan(0.85), reason: 'stage $stage stays sharp');
        expect((frame.width * frame.height + plotPx + distPx) * k * k * 4, lessThanOrEqualTo(StageMemory.budgetBytes * 1.001), reason: 'stage $stage everything loaded');
      }
    });

    testWidgets('real files of every stage: only the wild frame and the plot layers load at once, district layers on demand, within the budget', (t) async {
      for (final stage in [1, 2, 3]) {
        final j = json.decode(File('assets/stages/stage$stage/city.json').readAsStringSync()) as Map<String, dynamic>;
        late StageAssets a;
        await t.runAsync(() async {
          a = await StageAssets.load(stage, scale: 1.0); // what a 3x phone asks for
        });
        expect(a.city.parcels.length, (j['parcels'] as List).length);
        expect(a.city.districts.length, (j['districts'] as List).length);
        expect(a.decodeScale, lessThanOrEqualTo(4096 / 4500 + 1e-9), reason: 'no decoded picture is taller than 4096 px');
        expect(a.bg.height, lessThanOrEqualTo(4096));
        expect(a.bg.width, closeTo(2400 * a.decodeScale, 1));
        expect(a.loadedDistricts, isEmpty, reason: 'no district layer is decoded before the district is bought');
        final atStart = a.decodedBytes;
        expect(atStart, lessThan(StageMemory.budgetBytes * 0.62), reason: 'stage $stage: wild frame + plot layers');
        // the core never has a layer
        expect(await t.runAsync(() => a.ensureDistrict('core')), isNull);
        expect(a.loadedDistricts, isEmpty);
        // buying north: only its layer is decoded (once, however often it is asked)
        var revisions = 0;
        a.districtRevision.addListener(() => revisions++);
        final both = (await t.runAsync(() => Future.wait([a.ensureDistrict('north'), a.ensureDistrict('north')])))!;
        expect(both[0], isNotNull);
        expect(identical(both[0], both[1]), isTrue, reason: 'one decode for two asks');
        expect(a.loadedDistricts.toList(), ['north']);
        expect(a.districtLayer('north')!.rect, a.city.layerSpecs['d_north']!.rect);
        expect(a.districtLayer('west'), isNull);
        expect(revisions, 1);
        expect(a.decodedBytes, greaterThan(atStart));
        expect(await t.runAsync(() => a.ensureDistrict('north')), same(both[0]), reason: 'already loaded: the same picture, no new decode');
        expect(revisions, 1);
        expect(await t.runAsync(() => a.ensureDistrict('nowhere')), isNull);
        // every district bought: bg + plot layers + all four layers stay in the memory budget
        for (final id in ['west', 'east', 'south']) {
          await t.runAsync(() => a.ensureDistrict(id));
        }
        expect(a.loadedDistricts.toSet(), {'north', 'west', 'east', 'south'});
        debugPrint('MEMORY stage $stage: decode scale ${a.decodeScale.toStringAsFixed(3)}, at start ${(atStart / 1048576).toStringAsFixed(1)} MB, all districts ${(a.decodedBytes / 1048576).toStringAsFixed(1)} MB');
        expect(a.decodedBytes, lessThanOrEqualTo(StageMemory.budgetBytes), reason: 'stage $stage everything owned: ${a.decodedBytes / 1048576} MB');
        // eviction (memory tests / tools) frees the layer and it can be loaded again
        a.evictDistrict('south');
        expect(a.districtLoaded('south'), isFalse);
        expect(await t.runAsync(() => a.ensureDistrict('south')), isNotNull);
        a.dispose();
      }
    });

    testWidgets('a layer that finishes after dispose is dropped, never kept or notified', (t) async {
      late StageAssets a;
      await t.runAsync(() async {
        a = await StageAssets.load(1, scale: 0.25);
      });
      final f = a.ensureDistrict('east');
      a.dispose();
      expect(await t.runAsync(() => f), isNull);
      expect(a.loadedDistricts, isEmpty);
    });

    testWidgets('a missing layer file is skipped once and not retried, other districts still load', (t) async {
      late StageAssets a;
      await t.runAsync(() async {
        a = await StageAssets.load(1, bundle: _MissingFileBundle(rootBundle, 'd_west.webp'), scale: 0.25);
      });
      expect(await t.runAsync(() => a.ensureDistrict('west')), isNull);
      expect(a.districtLoaded('west'), isFalse);
      expect(await t.runAsync(() => a.ensureDistrict('east')), isNotNull);
      a.dispose();
    });
  });
}

/// The asset bundle without the stage's city.json (an older stage folder).
class _HideCityBundle extends CachingAssetBundle {
  _HideCityBundle(this.inner);
  final AssetBundle inner;

  @override
  Future<ByteData> load(String key) {
    if (key.endsWith('/city.json')) throw FlutterError('no such asset: $key');
    return inner.load(key);
  }
}

/// A bundle whose city.json is [text].
class _FixedCityBundle extends CachingAssetBundle {
  _FixedCityBundle(this.inner, this.text);
  final AssetBundle inner;
  final String text;

  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('/city.json')) return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
    return inner.load(key);
  }
}

/// A bundle that lacks one picture file.
class _MissingFileBundle extends CachingAssetBundle {
  _MissingFileBundle(this.inner, this.file);
  final AssetBundle inner;
  final String file;

  @override
  Future<ByteData> load(String key) {
    if (key.endsWith('/$file')) throw FlutterError('no such asset: $key');
    return inner.load(key);
  }
}
