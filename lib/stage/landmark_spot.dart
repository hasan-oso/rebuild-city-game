import 'dart:math' as math;
import 'dart:ui';

import '../game/engine.dart';
import '../game/landmarks.dart';
import 'landmark_art.dart';
import 'stage_view.dart';

/// Which landmark the map shows (one reserved spot per city): the one under construction (most stages done first, then the
/// shortest wait), else the one that finished last in this session ([prefer]), else the one with the most finished stages
/// (a later one in the config wins a tie). Null while nothing has been started.
class FeaturedLandmark {
  const FeaturedLandmark(this.id, this.stagesDone, this.stages, this.building);
  final String id;
  final int stagesDone;
  final int stages;
  final bool building;

  /// The sprite index to draw: k finished stages (the sprite itself carries the scaffold while k < stages).
  int get sprite => stagesDone.clamp(0, stages);

  static FeaturedLandmark? pick(GameEngine e, {String? prefer}) {
    if (!e.landmarksEnabled) return null;
    FeaturedLandmark? best;
    double bestWait = double.infinity;
    for (final d in e.landmarkDefs) {
      final st = e.landmarkStatus(d.id);
      final done = e.landmarkStagesDone(d.id);
      if (st != LandmarkStatus.building) continue;
      final wait = e.landmarkRemaining(d.id);
      if (best == null || done > best.stagesDone || (done == best.stagesDone && wait < bestWait)) {
        best = FeaturedLandmark(d.id, done, d.stageCount, true);
        bestWait = wait;
      }
    }
    if (best != null) return best;
    if (prefer != null) {
      for (final d in e.landmarkDefs) {
        if (d.id == prefer && e.landmarkStagesDone(d.id) > 0) return FeaturedLandmark(d.id, e.landmarkStagesDone(d.id), d.stageCount, false);
      }
    }
    for (final d in e.landmarkDefs) {
      final done = e.landmarkStagesDone(d.id);
      if (done > 0 && (best == null || done >= best.stagesDone)) best = FeaturedLandmark(d.id, done, d.stageCount, false);
    }
    return best;
  }
}

/// The ground and body a landmark occupies on the map, in sprite px around its anchor (the L pad diamond and a body column);
/// the spot finder and the tests use the same shape, so "clear of everything" means what the player sees.
class LandmarkFootprint {
  static const double padHalfW = 385, padHalfH = 200, bodyHalfW = 170, bodyUp = 560;

  /// Screen bounding box of the pad and the body of a landmark standing at [spot] under [g]'s camera.
  static Rect bounds(StageGeometry g, LandmarkSpot s) {
    final a = g.pt(s.anchor);
    final k = s.scale * g.ws;
    return Rect.fromLTRB(a.dx - padHalfW * k, a.dy - bodyUp * k, a.dx + padHalfW * k, a.dy + padHalfH * k);
  }

  /// True when the pad diamond or the body column overlaps screen rectangle [r].
  static bool hits(StageGeometry g, LandmarkSpot s, Rect r) {
    final a = g.pt(s.anchor);
    final k = s.scale * g.ws;
    final body = Rect.fromLTRB(a.dx - bodyHalfW * k, a.dy - bodyUp * k, a.dx + bodyHalfW * k, a.dy);
    if (body.overlaps(r)) return true;
    final dx = r.left > a.dx ? r.left - a.dx : (r.right < a.dx ? a.dx - r.right : 0.0);
    final dy = r.top > a.dy ? r.top - a.dy : (r.bottom < a.dy ? a.dy - r.bottom : 0.0);
    return dx / (padHalfW * k) + dy / (padHalfH * k) < 1;
  }

  /// Tap target: the footprint, at least 44 x 44 dp.
  static Rect tapRect(StageGeometry g, LandmarkSpot s) {
    final b = bounds(g, s);
    return Rect.fromCenter(center: b.center, width: math.max(44.0, b.width), height: math.max(44.0, b.height));
  }
}
