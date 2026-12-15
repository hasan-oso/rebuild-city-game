import 'dart:ui';

import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_view.dart';

/// Every screen rectangle (dp, at [g]'s camera) a landmark must stay clear of: bubbles and their tails, arrows, price pills,
/// markers, plots and their buildings, parcel taps, zone badges and signs, district boards, gold spots and the walking roads.
/// Shared by the spot generator (test/tool) and the no-overlap tests.
(List<Rect>, List<String>) landmarkObstacles(StageGeometry g, StageAssets a) {
  final o = <Rect>[];
  final lb = <String>[];
  void add(String w, Rect r) {
    o.add(r);
    lb.add(w);
  }

  for (var l = 0; l < a.scene.plots.length; l++) {
    add('bubble', StageGeometry.hit(g.bubbleRect(l, 64)));
    final b = g.bubbleRect(l, 56);
    final pt = g.pt(a.scene.plots[l].anchor);
    add(
      'tail',
      Rect.fromLTRB(
        b.center.dx - 10 * g.u,
        b.bottom,
        b.center.dx + 10 * g.u,
        pt.dy - 200 * g.ws,
      ),
    );
    add('arrow', g.arrowRect(l));
    add('price', g.priceRect(l));
    add('lanemarker', g.problemMarkerLane(l).inflate(CityGeometry.ringPulse));
    add(
      'plot',
      Rect.fromCenter(
        center: pt.translate(0, -10 * g.ws),
        width: 420 * g.ws,
        height: 210 * g.ws,
      ),
    );
    for (var f = 1; f <= 3; f++) {
      final ly = a.building(l, f);
      if (ly != null) add('layer', g.rect(ly.rect));
    }
  }
  for (final p in a.city.parcels) {
    add('parcel', g.parcelTapRect(p));
    add('badge', g.zoneBadgeTapRect(p));
    add('pmarker', g.problemMarkerParcel(p).inflate(CityGeometry.ringPulse));
    add('sign', g.parcelSignRect(p));
  }
  for (final d in a.city.districts) {
    if (!d.isCore) add('board', g.landSignTapRect(d));
  }
  for (var k = 0; k < 4; k++) {
    add(
      'gold',
      Rect.fromCenter(
        center: g.goldCenter(k),
        width: 72 * g.u,
        height: 72 * g.u,
      ),
    );
  }
  for (final p in a.scene.paths) {
    for (var x = -0.06; x <= 1.06; x += 0.05) {
      add(
        'road',
        Rect.fromCenter(
          center: g.pt(p.at(x)).translate(0, -40 * g.ws),
          width: 170 * g.ws,
          height: 110 * g.ws,
        ),
      );
    }
  }
  return (o, lb);
}
