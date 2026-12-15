// The living city (REWORK_PLAN 3.5): residents walking from building to building (they gather at parks and shops, carry
// umbrellas in the rain, cheer after a rescue), buses and trucks on the roads, a short night with lit windows, smoke from
// the workshops, balloons over the parks of a happy city and rubbish in a neglected one. Everything is drawn from shapes
// and capped by `play.live` in economy.json. A `part` of stage_view.dart.
part of 'stage_view.dart';

/// What the living city reads from the engine.
class _EngineLiveFacts implements LiveFacts {
  _EngineLiveFacts(this.engine);
  final GameEngine engine;

  CrewCityView get _v => engine.crewViewForTest;

  @override
  int get parcelCount => engine.s.city.parcels.length;
  @override
  bool isBuilt(int parcel) => parcel >= 0 && parcel < parcelCount && engine.s.city.parcels[parcel].state == ParcelState.built;
  @override
  String? typeOf(int parcel) => parcel >= 0 && parcel < parcelCount ? engine.s.city.parcels[parcel].type : null;
  @override
  List<int> neighborsOf(int parcel) => _v.neighborsOf(parcel);
  @override
  double get population => engine.population.toDouble();
  @override
  double get satisfaction => engine.satisfaction;
  @override
  bool get raining {
    final d = engine.disaster.active;
    return d != null && (d.type == 'flood' || d.type == 'storm') && d.phase.name != 'warning';
  }
}

extension _LiveWorld on _WorldPainter {
  static const List<Color> _shirts = [Color(0xFFE57373), Color(0xFF64B5F6), Color(0xFFFFB74D), Color(0xFF81C784), Color(0xFFBA68C8), Color(0xFF4DB6AC)];

  void _live(double t, Size size) {
    final play = engine.cfg.play;
    final city = assets.city;
    if (play == null || city.isEmpty || !engine.hasCity) return;
    final live = state._live ??= LiveCity(play.live);
    final facts = state._liveFacts ??= _EngineLiveFacts(engine);
    live.update(t, facts);
    final cfg = play.live;
    final vis = geo.visibleFrame;
    final night = live.night(t);
    final mood = live.mood(engine.satisfaction);
    final u = geo.u;
    var particles = 0;

    Offset foot(int i) {
      final p = city.parcel(i);
      return p == null ? Offset.zero : p.anchor + const Offset(110, 36);
    }

    // vehicles
    for (final v in live.vehicles) {
      final a = city.parcel(v.from), b = city.parcel(v.to);
      if (a == null || b == null) continue;
      final at = Offset.lerp(a.anchor, b.anchor, v.k)! + const Offset(0, 40);
      if (!vis.contains(at)) continue;
      _beginUi(geo.pt(at));
      final dir = (b.anchor.dx - a.anchor.dx) >= 0 ? 1.0 : -1.0;
      _c.scale(dir, 1);
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 8), width: 38, height: 8), Paint()..color = const Color(0x33000000));
      final body = v.kind == 'bus' ? const Color(0xFFFFC107) : const Color(0xFF607D8B);
      _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -12, 34, 18), const Radius.circular(5)), Paint()..color = body);
      _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -9, 20, 7), const Radius.circular(2)), Paint()..color = const Color(0xFFB3E5FC));
      _c.drawCircle(const Offset(-9, 6), 3.6, Paint()..color = const Color(0xFF263238));
      _c.drawCircle(const Offset(9, 6), 3.6, Paint()..color = const Color(0xFF263238));
      if (night > 0.3) _c.drawCircle(const Offset(17, -2), 3, Paint()..color = const Color(0xFFFFF59D));
      _c.restore();
    }

    // residents
    for (final w in live.walkers) {
      final a = foot(w.from), b = foot(w.to);
      final at = Offset.lerp(a, b, Curves.easeInOut.transform(w.k.clamp(0.0, 1.0)))!;
      if (!vis.contains(at)) continue;
      final walking = w.linger <= 0;
      final hop = w.cheer > 0 ? (math.sin(t * 14 + w.shirt)).abs() * 7 : (walking ? (math.sin(t * 9 + w.shirt * 1.7)).abs() * 2.2 : 0.0);
      _beginUi(geo.pt(at));
      _c.scale(0.62);
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 2), width: 24, height: 7), Paint()..color = const Color(0x2A000000));
      _c.translate(0, -hop);
      _resident(_shirts[w.shirt]);
      if (facts.raining) {
        _c.drawArc(Rect.fromCenter(center: const Offset(0, -52), width: 40, height: 28), math.pi, math.pi, true, Paint()..color = const Color(0xFFEF5350));
        _c.drawLine(const Offset(0, -52), const Offset(0, -34), Paint()..color = const Color(0xFF5D4037)..strokeWidth = 2);
      }
      if (w.cheer > 0) {
        _c.drawCircle(const Offset(0, -56), 5, Paint()..color = Pal.gold);
      }
      _c.restore();
    }

    // smoke over the workshops
    final smokers = <ParcelInfo>[];
    for (final p in city.parcels) {
      if (p.index < engine.s.city.parcels.length && engine.s.city.parcels[p.index].state == ParcelState.built && cfg.smokeTypes.contains(engine.s.city.parcels[p.index].type)) {
        smokers.add(p);
      }
    }
    final perStack = math.max(1, cfg.maxSmoke ~/ math.max(1, smokers.length));
    for (final p in smokers) {
      final r = geo.parcelTapRect(p);
      if (!r.inflate(60).overlaps(Offset.zero & size)) continue;
      for (var i = 0; i < math.min(3, perStack) && particles < cfg.maxParticles; i++, particles++) {
        final ph = (t * 0.45 + i / 3 + p.index * 0.37) % 1.0;
        _c.drawCircle(Offset(r.center.dx + math.sin(ph * 6 + i) * 6 * u + 8 * u, r.top + 6 * u - ph * 44 * u), (5 + 9 * ph) * u,
            Paint()..color = const Color(0xFF90A4AE).withValues(alpha: 0.55 * (1 - ph)));
      }
    }

    // the night, then the lit windows
    if (night > 0.02) {
      _c.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0A1646).withValues(alpha: 0.42 * night));
      for (final p in city.parcels) {
        if (p.index >= engine.s.city.parcels.length || engine.s.city.parcels[p.index].state != ParcelState.built) continue;
        final r = geo.parcelTapRect(p);
        if (!r.overlaps(Offset.zero & size)) continue;
        final lamps = mood < 0 ? 1 : 3;
        for (var i = 0; i < lamps; i++) {
          final c = Offset(r.left + r.width * (0.3 + 0.2 * i), r.top + r.height * (0.38 + 0.14 * (i % 2)));
          _c.drawCircle(c, 9 * u, Paint()..color = const Color(0xFFFFD66B).withValues(alpha: 0.22 * night));
          _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 5 * u, height: 6.5 * u), Radius.circular(1.4 * u)),
              Paint()..color = const Color(0xFFFFE082).withValues(alpha: 0.95 * night));
        }
      }
    }

    // a happy city: balloons over the parks; a neglected one: rubbish bags
    if (mood > 0) {
      var made = 0;
      for (final p in city.parcels) {
        if (p.index >= engine.s.city.parcels.length || engine.s.city.parcels[p.index].state != ParcelState.built || engine.s.city.parcels[p.index].type != 'park') continue;
        final r = geo.parcelTapRect(p);
        for (var i = 0; i < 2 && made < cfg.maxBalloons && particles < cfg.maxParticles; i++, made++, particles++) {
          final c = Offset(r.center.dx + (i == 0 ? -18 : 20) * u, r.center.dy - (26 + 8 * math.sin(t * 1.3 + i * 2 + p.index)) * u);
          _c.drawLine(c, c.translate(0, 18 * u), Paint()..color = const Color(0xAA37474F)..strokeWidth = 1.2);
          _c.drawOval(Rect.fromCenter(center: c, width: 13 * u, height: 16 * u), Paint()..color = _shirts[(p.index + i) % _shirts.length]);
        }
      }
    } else if (mood < 0) {
      var made = 0;
      for (final p in city.parcels) {
        if (p.index >= engine.s.city.parcels.length || engine.s.city.parcels[p.index].state != ParcelState.built) continue;
        if (made >= cfg.maxTrash || particles >= cfg.maxParticles) break;
        final r = geo.parcelTapRect(p);
        final c = Offset(r.right - 10 * u, r.bottom - 4 * u);
        _c.drawOval(Rect.fromCenter(center: c, width: 13 * u, height: 10 * u), Paint()..color = const Color(0xFF37474F));
        _c.drawCircle(c.translate(0, -6 * u), 2.4 * u, Paint()..color = const Color(0xFF263238));
        made++;
        particles++;
      }
    }
  }
}
