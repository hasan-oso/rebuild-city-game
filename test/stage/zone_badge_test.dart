import 'package:flutter/widgets.dart' show EdgeInsets, Offset, Rect, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/art/icon_art.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/stage/stage_camera.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// Zone badges of the empty parcels on the map (P2): one per empty parcel only, 28-40 dp, clear of the sign, of each
/// other and of the neighbouring parcels, with the real city art and city{N}.json of the three stages.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EdgeInsets insetsFor(Size s, double inset) {
    final m = HudMetrics.forHeight(s.height);
    return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
  }

  final sizes = <(String, Size, EdgeInsets)>[
    ('320x568', const Size(320, 568), insetsFor(const Size(320, 568), 24)),
    ('360x640', const Size(360, 640), insetsFor(const Size(360, 640), 24)),
    ('411x891', const Size(411, 891), insetsFor(const Size(411, 891), 28)),
  ];

  double area(Rect r) => r.isEmpty ? 0 : r.width * r.height;

  testWidgets('badge: 28-40 dp, one per parcel, clear of its sign and of every other badge, <= 15 % over a neighbour', (t) async {
    final (assets, _) = await loadStageAssets(t, stages: [1, 2, 3], scale: 0.25);
    for (final stage in [1, 2, 3]) {
      final a = assets[stage - 1]!;
      final city = a.city;
      final e = village();
      e.startStage(stage - 1);
      expect(e.cityCfg!.parcels.length, city.parcels.length, reason: 'stage $stage: config and art agree on the parcels');
      for (final (name, size, ins) in sizes) {
        final g = StageGeometry(view: size, scene: a.scene, insets: ins, bounds: StageGeometry.boundsFor(a.scene, city, const {}));
        for (final zoom in [1.0, 1.3, 2.0, g.layout.minZoom]) {
          g.applyCamera(zoom == 1.0 ? StageCamera.fit : g.layout.zoomAround(StageCamera.fit, Offset(size.width / 2, size.height / 2), zoom));
          final why = 'stage $stage @ $name zoom ${zoom.toStringAsFixed(2)}';
          final d = CityGeometry.zoneBadgeDiameter * g.u;
          expect(d / g.u, inInclusiveRange(28, 40), reason: '$why diameter at u = 1');
          for (final p in city.parcels) {
            final b = g.zoneBadgeRect(p);
            expect(b.width, closeTo(d, 1e-9), reason: why);
            expect(b.overlaps(g.parcelSignRect(p)), isFalse, reason: '$why badge ${p.index} vs its sign');
            // the plate hangs on the pad: close to its own parcel (a tap on it opens that parcel's menu)
            expect(g.parcelTapRect(p).inflate(d).contains(b.center), isTrue, reason: '$why badge ${p.index} near its own parcel');
            final tap = g.zoneBadgeTapRect(p);
            expect(tap.width, greaterThanOrEqualTo(48 - 1e-9), reason: why);
            expect(tap.height, greaterThanOrEqualTo(48 - 1e-9), reason: why);
            expect(tap.contains(b.center), isTrue);
            for (final q in city.parcels) {
              if (q.index == p.index) continue;
              if (q.index > p.index) expect(b.overlaps(g.zoneBadgeRect(q)), isFalse, reason: '$why badges ${p.index}/${q.index}');
              final covered = area(b.intersect(g.parcelTapRect(q))) / area(b);
              expect(covered, lessThanOrEqualTo(0.15), reason: '$why badge ${p.index} covers ${(covered * 100).round()} % of parcel ${q.index}');
              // nor a neighbour's sign
              expect(b.overlaps(g.parcelSignRect(q)), isFalse, reason: '$why badge ${p.index} vs sign ${q.index}');
            }
            for (var l = 0; l < a.scene.plots.length; l++) {
              expect(b.overlaps(StageGeometry.hit(g.bubbleRect(l, 64))), isFalse, reason: '$why badge ${p.index} vs bubble $l');
              expect(b.overlaps(g.arrowRect(l)), isFalse, reason: '$why badge ${p.index} vs arrow $l');
              expect(b.overlaps(g.priceRect(l)), isFalse, reason: '$why badge ${p.index} vs price $l');
              expect(b.overlaps(g.problemMarkerLane(l)), isFalse, reason: '$why badge ${p.index} vs lane marker $l');
            }
          }
        }
      }
    }
  });

  testWidgets('zoneBadgeOf: only empty parcels, one zone each, none on a site / a building / under a problem marker', (t) async {
    for (final stage in [1, 2, 3]) {
      final e = village();
      e.startStage(stage - 1);
      unlockEverything(e);
      final cfg = e.cityCfg!;
      final n = cfg.parcels.length;
      for (var i = 0; i < n; i++) {
        expect(zoneBadgeOf(e, i), cfg.parcels[i].zone, reason: 'stage $stage parcel $i empty');
        expect(CityZone.all, contains(zoneBadgeOf(e, i)));
      }
      expect(zoneBadgeOf(e, -1), isNull);
      expect(zoneBadgeOf(e, n), isNull);
      // the free first building of the stage and a site: no badge there
      final built = [for (var i = 0; i < n; i++) if (e.s.city.parcels[i].state != ParcelState.empty) i];
      for (final i in built) {
        expect(zoneBadgeOf(e, i), isNull, reason: 'parcel $i has a building');
      }
      final free = [for (var i = 0; i < n; i++) if (e.s.city.parcels[i].state == ParcelState.empty) i];
      expect(free.length + built.length, n);
      final badges = [for (var i = 0; i < n; i++) if (zoneBadgeOf(e, i) != null) i];
      expect(badges, free, reason: 'exactly the empty parcels');
      // a building on the first free parcel (site state too) removes its badge
      final i = free.first;
      e.s.city.parcels[i]
        ..type = cfg.typesOfZone(cfg.parcels[i].zone).first.id
        ..level = 1
        ..state = ParcelState.building;
      expect(zoneBadgeOf(e, i), isNull, reason: 'a construction site');
      e.s.city.parcels[i].state = ParcelState.built;
      expect(zoneBadgeOf(e, i), isNull, reason: 'a building');
      // a problem on the second free parcel: the marker takes the place of the sign and the badge
      expect(spawnForced(e, ProblemKind.garbage), isTrue);
      final marked = [for (final p in e.s.city.problems) if (p.anchorType == 'parcel') p.anchor];
      for (final m in marked) {
        expect(zoneBadgeOf(e, m), isNull, reason: 'parcel $m has a problem marker');
      }
    }
  });

  test('zone plate: a colour and a distinct glyph per zone, no hammer', () {
    final colors = {for (final z in CityZone.all) zoneColor(z)};
    final glyphs = {for (final z in CityZone.all) zoneGlyph(z)};
    expect(colors.length, CityZone.all.length);
    expect(glyphs.length, CityZone.all.length);
    expect(glyphs, isNot(contains(GameIcon.build)));
  });
}
