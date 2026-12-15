// The play layer of the map (REWORK_PLAN 3.3 / 3.2 / 3.5): incident markers with a timer ring, the crews' trucks driving
// on the map, the marks of the finale preparation, the residents of the city and the neighbour with a "!" who has a
// request. Everything is drawn from shapes. A `part` of stage_view.dart.
part of 'stage_view.dart';

/// Things the home screen tells the map about the play layer (pick mode of the finale preparation).
class PlayUi {
  /// The preparation option waiting for a parcel (`barrier | generator`), null when no pick is going on.
  final ValueNotifier<String?> pick = ValueNotifier(null);
  void dispose() => pick.dispose();
}

extension PlayGeometry on StageGeometry {
  /// Diameter of an incident marker at `u = 1` (the timer ring is drawn around it).
  static const double incidentDiameter = 44;

  /// Marker of an incident on parcel [p]: over the middle of the building.
  Rect incidentMarker(ParcelInfo p) {
    final r = rect(p.rect);
    final d = incidentDiameter * u;
    return Rect.fromCenter(center: Offset(r.center.dx, r.center.dy - 6 * u), width: d, height: d);
  }

  /// The resident with a request stands at the right front of the pad of [p].
  Offset residentFoot(ParcelInfo p) => pt(p.anchor + const Offset(110, 36));

  Rect residentRect(ParcelInfo p) {
    final f = residentFoot(p);
    return Rect.fromLTRB(f.dx - 22 * u, f.dy - 78 * u, f.dx + 22 * u, f.dy + 6 * u);
  }
}

extension _PlayWorld on _WorldPainter {
  void _playMarkers(double t) {
    final city = assets.city;
    if (city.isEmpty) return;
    final cs = engine.crews;
    final pick = state.widget.playUi?.pick.value;
    final d = engine.disaster.active;

    // parcels the player may pick for a barrier / generator
    if (pick != null) {
      final pulse = 0.5 + 0.5 * math.sin(t * 6);
      for (final p in city.parcels) {
        if (p.index >= engine.s.city.parcels.length || engine.s.city.parcels[p.index].level <= 0) continue;
        final r = geo.parcelTapRect(p);
        _c.drawRRect(
          RRect.fromRectAndRadius(r.inflate(2 + 2 * pulse), const Radius.circular(14)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..color = emergencyColor(pick).withValues(alpha: 0.55 + 0.4 * pulse),
        );
      }
    }
    // the guided start: a gold ring and a bobbing arrow on the plot the step is about (not on an incident or a resident,
    // those carry their own marker)
    final gp = engine.guideParcel;
    final gpi = gp < 0 || engine.guideStep == 3 || engine.guideStep == 4 ? null : city.parcel(gp);
    if (gpi != null) {
      final pulse = 0.5 + 0.5 * math.sin(t * 5);
      final r = geo.parcelTapRect(gpi);
      _c.drawRRect(
        RRect.fromRectAndRadius(r.inflate(3 + 3 * pulse), const Radius.circular(16)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Pal.gold.withValues(alpha: 0.6 + 0.4 * pulse),
      );
      _beginUi(Offset(r.center.dx, r.top - 6 * geo.u - 6 * pulse));
      final arrow = Path()
        ..moveTo(-11, -14)
        ..lineTo(11, -14)
        ..lineTo(0, 2)
        ..close();
      _c.drawPath(arrow, Paint()..color = Pal.ink);
      _c.drawPath(arrow.shift(const Offset(0, -1.5)), Paint()..color = Pal.gold);
      _c.restore();
    }
    // what the preparation protects (a small badge on the parcel)
    if (d != null && d.played) {
      for (final e in d.picks.entries) {
        final at = e.value;
        if (at == null) continue;
        final p = city.parcel(at);
        if (p == null) continue;
        final r = geo.incidentMarker(p);
        _beginUi(Offset(r.center.dx + 20 * geo.u, r.bottom - 4 * geo.u));
        paintEmergencyBadge(_c, 26, e.key, ring: false);
        _c.restore();
      }
    }
    if (cs == null) return;

    // trucks
    for (final c in cs.crews) {
      if (c.idle) continue;
      final from = city.parcel(c.station), to = city.parcel(c.lastParcel);
      if (to == null) continue;
      final a = (from ?? to).anchor, b = to.anchor;
      final k = switch (c.phase) {
        CrewPhase.going => 1 - c.left / math.max(0.01, c.total),
        CrewPhase.working => 1.0,
        CrewPhase.returning => c.left / math.max(0.01, c.total),
        CrewPhase.idle => 0.0,
      };
      final at = Offset.lerp(a, b, k.clamp(0.0, 1.0))! + const Offset(0, 24);
      final bob = c.phase == CrewPhase.working ? 0.0 : math.sin(t * 14) * 1.2;
      _beginUi(geo.pt(at).translate(0, bob));
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 11), width: 30, height: 8), Paint()..color = const Color(0x33000000));
      paintEmergencyBadge(_c, 28, c.kind, ring: false);
      _c.restore();
      if (c.phase == CrewPhase.working) {
        // a short work ring above the truck
        _beginUi(geo.pt(at).translate(0, -22 * geo.u));
        _c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 8), -math.pi / 2, 2 * math.pi * (1 - c.left / math.max(0.01, c.total)), false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = const Color(0xFF263238));
        _c.restore();
      }
    }

    // incidents
    for (final inc in cs.incidents) {
      final p = city.parcel(inc.parcel);
      if (p == null) continue;
      final r = geo.incidentMarker(p);
      final k = state._cityFx.problemBorn.putIfAbsent('inc${inc.id}', () => t);
      final pop = Curves.easeOutBack.transform(((t - k) / 0.35).clamp(0.0, 1.0));
      final urgent = inc.left < 10 && !inc.taken;
      final pulse = urgent ? 0.5 + 0.5 * math.sin(t * 10) : 0.0;
      _beginUi(r.center);
      _c.scale(math.max(0.05, pop * (1 + 0.08 * pulse)));
      paintEmergencyBadge(_c, PlayGeometry.incidentDiameter - 6, inc.kind, ratio: inc.left / math.max(1.0, inc.deadline), dim: false);
      if (inc.taken) {
        _c.drawCircle(const Offset(0, 0), 19, Paint()..color = const Color(0x66FFFFFF));
        paintEmergencyBadge(_c, 18, inc.crew!.kind, ring: false);
      }
      _c.restore();
    }

    // the neighbour with a request
    final rp = engine.pendingRequest == null ? -1 : engine.requestParcel;
    final rpi = rp < 0 ? null : city.parcel(rp);
    if (rpi != null) {
      final foot = geo.residentFoot(rpi);
      final hop = (math.sin(t * 5)).abs() * 5;
      _beginUi(foot);
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 2), width: 26, height: 8), Paint()..color = const Color(0x33000000));
      _c.translate(0, -hop);
      _resident(const Color(0xFF8E5BD6));
      // the "!" bubble
      _c.translate(0, -62);
      _c.drawCircle(const Offset(0, 1.5), 15, Paint()..color = const Color(0x33000000));
      _c.drawCircle(Offset.zero, 15, Paint()..color = const Color(0xFFFFFFFF));
      _c.drawCircle(
          Offset.zero,
          15,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Pal.crossRed);
      final red = Paint()..color = Pal.crossRed;
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -2.5), width: 5, height: 13), const Radius.circular(2.5)), red);
      _c.drawCircle(const Offset(0, 8), 2.8, red);
      _c.restore();
    }
  }

  /// A little cartoon resident: legs, body, head, in unit space with the feet at the origin (about 40 dp tall).
  void _resident(Color shirt) {
    final skin = Paint()..color = const Color(0xFFF2C79C);
    _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -12, 5, 12), const Radius.circular(2)), Paint()..color = const Color(0xFF37474F));
    _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(1, -12, 5, 12), const Radius.circular(2)), Paint()..color = const Color(0xFF37474F));
    _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -30, 18, 20), const Radius.circular(6)), Paint()..color = shirt);
    _c.drawCircle(const Offset(0, -38), 8.5, skin);
    _c.drawArc(Rect.fromCircle(center: const Offset(0, -39), radius: 8.8), math.pi, math.pi, true, Paint()..color = const Color(0xFF5D4037));
  }
}

extension _PlayTaps on _StageViewState {
  /// Tap on an incident marker: sends the best free crew. A tap on a taken one does nothing but is still its own.
  bool _tapIncident(StageGeometry g, Offset p) {
    final cs = engine.crews;
    if (cs == null) return false;
    final city = assets.city;
    Incident? best;
    var bestD = double.infinity;
    for (final inc in cs.incidents) {
      final pc = city.parcel(inc.parcel);
      if (pc == null) continue;
      final r = StageGeometry.hit(g.incidentMarker(pc)).inflate(4);
      if (!r.contains(p)) continue;
      final d = (r.center - p).distance;
      if (d < bestD) {
        best = inc;
        bestD = d;
      }
    }
    if (best == null) return false;
    widget.onIncidentTap?.call(best.id);
    return true;
  }

  /// Tap on the neighbour who has a request.
  bool _tapResident(StageGeometry g, Offset p) {
    if (engine.pendingRequest == null) return false;
    final rp = engine.requestParcel;
    final pc = rp < 0 ? null : assets.city.parcel(rp);
    if (pc == null) return false;
    final r = StageGeometry.hit(g.residentRect(pc)).inflate(4);
    if (!r.contains(p)) return false;
    widget.onResidentTap?.call();
    return true;
  }
}
