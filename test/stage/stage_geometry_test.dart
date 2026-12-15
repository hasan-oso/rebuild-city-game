import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/hud.dart';

SceneInfo _scene(int s) => SceneInfo.fromJson(json.decode(File('assets/stages/stage$s/scene.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  EdgeInsets insetsFor(Size s, double inset) {
    final m = HudMetrics.forHeight(s.height);
    return EdgeInsets.only(top: inset + m.topHeight + 2, bottom: inset + m.bottomBar + 4);
  }

  final sizes = <(String, Size, EdgeInsets)>[
    ('360x640', const Size(360, 640), insetsFor(const Size(360, 640), 24)),
    ('411x891', const Size(411, 891), insetsFor(const Size(411, 891), 28)),
    ('600x960', const Size(600, 960), insetsFor(const Size(600, 960), 24)),
    ('360x800', const Size(360, 800), insetsFor(const Size(360, 800), 24)),
  ];

  for (final stage in [1, 2, 3]) {
    for (final (name, size, ins) in sizes) {
      test('stage $stage @ $name: plots inside the play area, bubbles/badges disjoint, targets >= 56dp', () {
        final scene = _scene(stage);
        final ti = ins.top, bi = ins.bottom;
        final g = StageGeometry(view: size, scene: scene, insets: ins);
        g.pickGoldSpots([for (var l = 0; l < scene.plots.length; l++) StageGeometry.hit(g.bubbleRect(l, 64))]);
        final lanes = scene.plots.length;
        expect(lanes, stage + 2);
        final all = <(String, Rect)>[];
        for (var lane = 0; lane < lanes; lane++) {
          final anchor = g.pt(scene.plots[lane].anchor);
          expect(anchor.dx - 256 * g.s, greaterThanOrEqualTo(-1), reason: 'plot $lane left edge visible');
          expect(anchor.dx + 256 * g.s, lessThanOrEqualTo(size.width + 1), reason: 'plot $lane right edge visible');
          expect(g.plotBottom(lane), lessThanOrEqualTo(size.height - bi + 40), reason: 'plot $lane clear of the bar');
          final b = g.bubbleRect(lane, 56);
          expect(b.top, greaterThanOrEqualTo(size.height < 700 ? ti - 40 : ti - 16), reason: 'bubble $lane clear of the HUD');
          final bh = StageGeometry.hit(b);
          expect(bh.width, greaterThanOrEqualTo(56));
          expect(bh.height, greaterThanOrEqualTo(56));
          all.add(('bubble$lane', bh.deflate(0.5)));
          all.add(('arrow$lane', g.arrowRect(lane)));
          all.add(('price$lane', g.priceRect(lane)));
        }
        for (var i = 0; i < all.length; i++) {
          for (var j = i + 1; j < all.length; j++) {
            final a = all[i].$1, b = all[j].$1;
            final sameLane = a.replaceAll(RegExp(r'[a-z]'), '') == b.replaceAll(RegExp(r'[a-z]'), '');
            // an unbuilt plot shows its price pill instead of bubble/badge, so same-lane pairs never coexist
            if (sameLane && (a.startsWith('price') || b.startsWith('price'))) continue;
            // two arrows / two prices of different lanes can coexist, so they are checked too
            expect(all[i].$2.overlaps(all[j].$2), isFalse, reason: '$a overlaps $b at $name stage $stage');
          }
        }
        // arrow badge sits at the front-bottom corner: below the plot anchor, never above the building
        for (var lane = 0; lane < lanes; lane++) {
          expect(g.arrowRect(lane).center.dy, greaterThan(g.pt(scene.plots[lane].anchor).dy));
        }
        // gold spots are away from every building bubble
        for (final spotRaw in List.generate(scene.goldSpots.length, (i) => i)) {
          final c = g.goldCenter(spotRaw);
          for (var lane = 0; lane < lanes; lane++) {
            final bh = StageGeometry.hit(g.bubbleRect(lane, 56));
            expect(Rect.fromCenter(center: c, width: 72, height: 72).overlaps(bh), isFalse, reason: 'gold spot $spotRaw near bubble $lane');
          }
        }
      });
    }
  }
}
