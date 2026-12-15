// The Mayor Campaign on the map: parcels (for-sale signs, construction sites, buildings), the "for sale" boards of the
// districts that are not bought, problem markers, rent coins, thank-you floaters.
// A `part` of stage_view.dart (it shares the painters' private helpers). Everything is drawn with drawImage of the
// rendered sprites (no vector buildings); the only vector drawing is a marker's badge / ring and the hammer badge of a site.
part of 'stage_view.dart';

/// Screen rectangles of the city overlays under one [StageGeometry] (tested in test/stage/city_geometry_test.dart).
/// Offsets from an anchor scale with `ws` (the baked world), a marker's own size with `u` (like bubbles and badges).
extension CityGeometry on StageGeometry {
  /// Diameter of a problem marker at `u = 1` (the pulsing ring is drawn on top of this, `ringPulse` dp beyond it).
  static const double markerDiameter = 40;
  static const double ringPulse = 5;

  /// Where a lane marker sits, in frame px from the plot's ground centre: on the front of the building's own pad (so it
  /// reads as that building's), clear of the upgrade arrow and of the money bubbles of the plots in the same column
  /// (they float in a window of `384 * ws - 48 * u` dp between the plots), and off the roads the gold coins use.
  static const Offset laneMarkerOffset = Offset(136, 80);

  /// A parcel / board is never a smaller target than this (dp).
  static const double minTarget = 44;

  /// The part of the sign pictures that counts (parcel sign: its board and post; land board: the central part of
  /// the billboard, clear of the neighbouring parcels of the core), relative to their foot (the sprite anchor), in sprite px.
  static const Rect parcelSignArt = Rect.fromLTRB(-40, -108, 44, 8);
  static const Rect landSignArt = Rect.fromLTRB(-70, -140, 70, 12);

  /// Draw scale (frame px -> dp) of the parcel sign / the land board. A sign is a marker, not scenery: where the
  /// world scale would make it smaller than a readable board (zoomed out, 360 dp wide) it is drawn up to 2.2x larger (the big district board 1.6x).
  double get signScale => math.max(ws, math.min(0.42, ws * 2.2));
  double get landSignScale => math.max(ws, math.min(0.34, ws * 1.6));

  Rect _marker(Offset center) => Rect.fromCenter(center: center, width: markerDiameter * u, height: markerDiameter * u);

  static Rect _around(Offset foot, Rect art, double k) =>
      Rect.fromLTRB(foot.dx + art.left * k, foot.dy + art.top * k, foot.dx + art.right * k, foot.dy + art.bottom * k);

  static Rect _atLeast(Rect r) =>
      Rect.fromCenter(center: r.center, width: math.max(minTarget, r.width), height: math.max(minTarget, r.height));

  /// Tap rectangle of parcel [p] on the screen: the art's rect (central 80 % of the pad, from the tallest sprite down
  /// to the pad front), at least 44 x 44 dp.
  Rect parcelTapRect(ParcelInfo p) => _atLeast(rect(p.rect));

  /// The for-sale sign picture of an empty parcel.
  Rect parcelSignRect(ParcelInfo p) => _around(pt(p.anchor), parcelSignArt, signScale);

  /// Zone plate of an empty parcel: a round badge of [zoneBadgeDiameter] x `u` dp on top of the for-sale sign
  /// (above the sign picture, so it never covers the sign nor its post; clear of the money bubbles).
  static const double zoneBadgeDiameter = 34;

  Rect zoneBadgeRect(ParcelInfo p) {
    final foot = pt(p.anchor);
    final d = zoneBadgeDiameter * u;
    return Rect.fromCenter(center: Offset(foot.dx, foot.dy + parcelSignArt.top * signScale - d / 2 - 1), width: d, height: d);
  }

  /// Tap rectangle of the badge (>= 48 dp): the plate sits above the sign (partly over the pad's tap rectangle); a tap on it opens the same menu.
  Rect zoneBadgeTapRect(ParcelInfo p) {
    final r = zoneBadgeRect(p);
    return Rect.fromCenter(center: r.center, width: math.max(48.0, r.width), height: math.max(48.0, r.height));
  }

  /// The "for sale" board of a district that is not bought: picture and tap rectangle (>= 44 dp).
  Rect landSignRect(DistrictInfo d) => _around(pt(d.signAnchor), landSignArt, landSignScale);
  Rect landSignTapRect(DistrictInfo d) => _atLeast(landSignRect(d));

  /// Problem marker of an income building.
  Rect problemMarkerLane(int lane) => _marker(pt(scene.plots[lane].anchor) + laneMarkerOffset * ws);

  /// Problem marker of a parcel: at the top of its tap rectangle (over the roof of whatever stands there).
  Rect problemMarkerParcel(ParcelInfo p) {
    final r = rect(p.rect);
    return _marker(Offset(r.center.dx, r.top + (markerDiameter / 2 + ringPulse + 2) * u));
  }

  /// Marker of a problem anchored to [anchorType] (`lane` | `parcel`) [anchor]; null when there is nothing to anchor to.
  Rect? problemMarker(String anchorType, int anchor, CityArt city) {
    if (anchorType == 'lane') return anchor >= 0 && anchor < scene.plots.length ? problemMarkerLane(anchor) : null;
    final p = city.parcel(anchor);
    return p == null ? null : problemMarkerParcel(p);
  }

  /// Marker centre as a frame point (for effects stored in frame space).
  Offset? problemMarkerFrame(String anchorType, int anchor, CityArt city) {
    if (anchorType == 'lane') {
      return anchor >= 0 && anchor < scene.plots.length ? scene.plots[anchor].anchor + laneMarkerOffset : null;
    }
    final p = city.parcel(anchor);
    return p == null ? null : Offset(p.rect.center.dx, p.rect.top + 110);
  }

  /// Everything a gold coin must keep away from (picked once per layout at the fit camera): every marker a problem
  /// could ever use (grown by the pulse), the for-sale signs and the district boards.
  List<Rect> markerRects(CityArt city) => [
        for (var l = 0; l < scene.plots.length; l++) problemMarkerLane(l).inflate(ringPulse),
        for (final p in city.parcels) ...[problemMarkerParcel(p).inflate(ringPulse), parcelSignRect(p)],
        for (final d in city.districts)
          if (!d.isCore) landSignRect(d),
      ];
}

/// The zone (`housing | care | utility`) of the zone badge [parcel] shows on the map, or null when it shows none:
/// only an EMPTY parcel has one (a site or a building replaces it), and a problem marker takes its place like the sign's.
String? zoneBadgeOf(GameEngine engine, int parcel) {
  final cfg = engine.cityCfg;
  final city = engine.s.city;
  if (cfg == null || parcel < 0 || parcel >= cfg.parcels.length || parcel >= city.parcels.length) return null;
  if (city.parcels[parcel].state != ParcelState.empty) return null;
  for (final p in city.problems) {
    if (p.anchorType == 'parcel' && p.anchor == parcel) return null;
  }
  return cfg.parcels[parcel].zone;
}

/// Animation clocks of the city layer (engine seconds) and the last painted marker positions.
class CityFx {
  static const double popSeconds = 0.6;
  static const double markerPopSeconds = 0.35;

  /// When the building of a parcel was finished (pop + glow).
  final Map<int, double> parcelPop = {};

  /// When a NEW building starts dropping in (it lands [dropSeconds] later, where the squash [parcelPop] begins).
  final Map<int, double> parcelDrop = {};

  /// Upgrade shine sweep start, and the level badge pop (start, level, milestone) of a parcel.
  final Map<int, double> parcelShine = {};
  final Map<int, ({double born, int level, bool milestone})> levelBadge = {};

  /// A neighbour of a new building that gains from it pulses once (start time).
  final Map<int, double> adjPulse = {};

  /// Effects that wait for a moment (the dust of a landing): run by the stage when the engine clock reaches [at].
  final List<({double at, void Function(double now) run})> later = [];

  void runDue(double now) {
    if (later.isEmpty) return;
    final due = [for (final j in later) if (j.at <= now) j];
    if (due.isEmpty) return;
    later.removeWhere((j) => j.at <= now);
    for (final j in due) {
      j.run(now);
    }
  }

  static const double dropSeconds = 0.4;
  static const double shineSeconds = 0.6;
  static const double badgeSeconds = 1.1;
  static const double pulseSeconds = 0.8;
  final Map<String, double> problemBorn = {};

  /// When each landmark's stage last finished (pop + flash on the map), the one that finished last, and the last sprite
  /// drawn (kept while the next one decodes, so the monument never blinks out).
  final Map<String, double> landmarkPop = {};
  String? lastLandmark;
  SpriteEntry? landmarkLast;

  /// Marker centre (frame px) of every problem seen by the painter, kept after it is gone for the thank-you floater.
  final Map<String, Offset> problemFrame = {};

  /// 0..1 progress of a pop that started at [start], or 0 when idle.
  static double progress(double? start, double now, double seconds) {
    if (start == null) return 0;
    final t = (now - start) / seconds;
    return t > 0 && t < 1 ? t : 0;
  }
}

extension _CityWorld on _WorldPainter {
  CityFx get _cityFx => state._cityFx;

  /// Painter-sorted items of the city layer: the parcels of the owned districts and the boards of the others.
  void _cityItems(List<_Item> items) {
    _cityFx.runDue(engine.time); // the dust / numbers of a landing wait for the engine clock (every frame passes here)
    final city = assets.city;
    if (city.isEmpty) return;
    final scene = assets.scene;
    final owned = engine.s.city;
    final vis = geo.visibleFrame;
    for (final p in city.parcels) {
      if (p.index >= owned.parcels.length || !owned.owns(p.district) || !vis.overlaps(p.rect.inflate(90))) continue;
      items.add(_Item(scene.depthAtY(p.anchor.dy) + 0.005, () => _parcel(p, engine.time), 2));
    }
    for (final d in city.districts) {
      if (d.isCore || owned.owns(d.id) || !vis.overlaps(Rect.fromCenter(center: d.signAnchor, width: 480, height: 480))) continue;
      items.add(_Item(scene.depthAtY(d.signAnchor.dy) + 0.005, () => _landSign(d), 2));
    }
    // the landmark on the city's reserved spot (see test/tool/gen_landmark_spots_test.dart): nothing until one is started
    final spot = LandmarkArt.instance.spot(scene.stage);
    final feat = spot == null ? null : FeaturedLandmark.pick(engine, prefer: _cityFx.lastLandmark);
    if (spot != null && feat != null) {
      final k = spot.scale;
      if (vis.overlaps(Rect.fromLTRB(spot.anchor.dx - 400 * k, spot.anchor.dy - 900 * k, spot.anchor.dx + 400 * k, spot.anchor.dy + 220 * k))) {
        items.add(_Item(scene.depthAtY(spot.anchor.dy) + 0.005, () => _landmark(spot, feat, engine.time), 2));
      }
    }
  }

  /// The landmark: the sprite of its finished stages (foundation with scaffold and crane, partly built with scaffold, finished
  /// with gold-rimmed plaza); a stage that just finished pops, flashes and sparkles.
  void _landmark(LandmarkSpot spot, FeaturedLandmark f, double t) {
    final art = LandmarkArt.instance;
    var e = art.peek(f.id, f.sprite);
    if (e == null) {
      art.load(f.id, f.sprite);
      e = _cityFx.landmarkLast;
      if (e == null) return;
    } else {
      _cityFx.landmarkLast = e;
    }
    final foot = geo.pt(spot.anchor);
    final k = spot.scale * geo.ws;
    final pop = CityFx.progress(_cityFx.landmarkPop[f.id], t, CityFx.popSeconds + 0.4);
    final sq = pop > 0 ? math.sin(pop * math.pi) : 0.0;
    final sx = 1 + 0.06 * sq * (pop < 0.5 ? 1 : -0.6);
    final sy = 1 - 0.08 * sq * (pop < 0.5 ? 1 : -0.7);
    final dst = Rect.fromLTWH(foot.dx - e.anchorX * k, foot.dy - e.anchorY * k, e.width * k, e.height * k);
    final src = Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble());
    _c.save();
    _c.translate(foot.dx, foot.dy);
    _c.scale(sx, sy);
    _c.translate(-foot.dx, -foot.dy);
    _c.drawImageRect(e.image, src, dst, _imagePaint);
    _c.restore();
    if (pop > 0) {
      _glow(foot.translate(0, -60 * k), spot.scale * 2.6, 1 - pop);
      // a few sparkles (a handful of images, never particles)
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + t * 2;
        final c = foot.translate(math.cos(a) * 150 * k, -260 * k + math.sin(a) * 70 * k);
        _beginUi(c);
        _spark(Offset.zero, 22, t, i * 1.7);
        _c.restore();
      }
    }
  }

  /// One sprite at [foot] (its anchor), drawn at [k] dp per sprite px, optionally squashed around the foot.
  bool _sprite(String key, Offset foot, double k, {double sx = 1, double sy = 1, double alpha = 1}) {
    final e = atlas[key];
    if (e == null) return false;
    final dst = Rect.fromLTWH(foot.dx - e.anchorX * k, foot.dy - e.anchorY * k, e.width * k, e.height * k);
    final src = Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble());
    final paint = alpha >= 1
        ? _imagePaint
        : (Paint()
          ..filterQuality = FilterQuality.high
          ..isAntiAlias = true
          ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)));
    if (sx == 1 && sy == 1) {
      _c.drawImageRect(e.image, src, dst, paint);
      return true;
    }
    _c.save();
    _c.translate(foot.dx, foot.dy);
    _c.scale(sx, sy);
    _c.translate(-foot.dx, -foot.dy);
    _c.drawImageRect(e.image, src, dst, paint);
    _c.restore();
    return true;
  }

  bool _parcelHasMarker(int parcel) {
    for (final p in engine.s.city.problems) {
      if (p.anchorType == 'parcel' && p.anchor == parcel) return true;
    }
    return false;
  }

  void _parcel(ParcelInfo p, double t) {
    final slot = engine.s.city.parcels[p.index];
    final foot = geo.pt(p.anchor);
    switch (slot.state) {
      case ParcelState.empty:
        // a problem marker takes the sign's place (the marker stays tappable above the pad)
        if (!_parcelHasMarker(p.index)) {
          _sprite('parcel_sign', foot, geo.signScale);
          final zone = zoneBadgeOf(engine, p.index);
          if (zone != null) paintZoneBadge(_c, geo.zoneBadgeRect(p).center, CityGeometry.zoneBadgeDiameter * geo.u, zone);
        }
      case ParcelState.building || ParcelState.upgrading:
        _site(p, slot, foot, t);
      case ParcelState.built:
        _building(p, slot, foot, t);
    }
  }

  void _landSign(DistrictInfo d) => _sprite('land_sign', geo.pt(d.signAnchor), geo.landSignScale);

  void _building(ParcelInfo p, ParcelSlot slot, Offset foot, double t) {
    final type = slot.type;
    if (type == null) return;
    var lv = slot.level.clamp(1, engine.cityCfg?.type(type)?.maxLevel ?? 3);
    final art = engine.cityCfg?.type(type)?.spriteBase ?? type;
    while (lv > 1 && !atlas.has('b_${art}_$lv')) {
      lv--;
    }
    final pop = CityFx.progress(_cityFx.parcelPop[p.index], t, CityFx.popSeconds);
    final sq = pop > 0 ? math.sin(pop * math.pi) : 0.0;
    var sx = 1 + 0.07 * sq * (pop < 0.5 ? 1 : -0.6);
    var sy = 1 - 0.1 * sq * (pop < 0.5 ? 1 : -0.7);
    // a new building falls onto its pad (it lands where the squash starts), a neighbour that gains pulses once
    final drop = CityFx.progress(_cityFx.parcelDrop[p.index], t, CityFx.dropSeconds);
    final dropped = drop > 0 ? foot.translate(0, -math.pow(1 - drop, 2) * 120 * geo.ws * (p.isLarge ? 1.4 : 1.0)) : foot;
    final ap = CityFx.progress(_cityFx.adjPulse[p.index], t, CityFx.pulseSeconds);
    if (ap > 0) {
      final k = math.sin(ap * math.pi);
      sx += 0.05 * k;
      sy += 0.05 * k;
      _adjRing(foot, p.isLarge ? 1.6 : 1.0, ap);
    }
    final key = 'b_${art}_$lv';
    _lookDecor(p, foot, _growth);
    _lookShadow(foot, p.isLarge);
    if (!_sprite(key, dropped, geo.ws, sx: sx, sy: sy)) return;
    if (pop > 0) _glow(foot, p.isLarge ? 1.7 : 1.0, 1 - pop);
    _lookPips(p, foot, lv, engine.cityCfg?.type(type)?.maxLevel ?? 3);
    final sh = CityFx.progress(_cityFx.parcelShine[p.index], t, CityFx.shineSeconds);
    if (sh > 0) _shine(key, foot, geo.ws, sx, sy, sh);
    final badge = _cityFx.levelBadge[p.index];
    if (badge != null) {
      final bp = CityFx.progress(badge.born, t, CityFx.badgeSeconds);
      if (bp > 0) _levelBadge(key, foot, bp, badge.level, badge.milestone);
    }
  }

  /// A green ring that opens on the pad of a neighbour that gains from a new building (one shot).
  void _adjRing(Offset foot, double size, double k) {
    final r = (60 + 70 * Curves.easeOut.transform(k)) * geo.ws * size * 2;
    _c.drawOval(
      Rect.fromCenter(center: foot.translate(0, 8 * geo.ws), width: r * 2, height: r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * geo.u
        ..color = const Color(0xFF3DDC84).withValues(alpha: 0.85 * (1 - k)),
    );
  }

  /// A white diagonal band sweeps over the building: the sprite is drawn again, tinted white where it is opaque
  /// (srcATop keeps its shape), inside a moving parallelogram clip. No offscreen layer.
  void _shine(String key, Offset foot, double k, double sx, double sy, double sweep) {
    final e = atlas[key];
    if (e == null) return;
    final w = e.width * k, h = e.height * k;
    final left = foot.dx - e.anchorX * k, top = foot.dy - e.anchorY * k;
    final x = left - w * 0.3 + (w * 1.6) * Curves.easeInOut.transform(sweep);
    final bw = w * 0.22, skew = h * 0.35;
    final band = Path()
      ..moveTo(x, top + h)
      ..lineTo(x + skew, top)
      ..lineTo(x + skew + bw, top)
      ..lineTo(x + bw, top + h)
      ..close();
    _c.save();
    _c.translate(foot.dx, foot.dy);
    _c.scale(sx, sy);
    _c.translate(-foot.dx, -foot.dy);
    _c.clipPath(band);
    _c.drawImageRect(
      e.image,
      Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()),
      Rect.fromLTWH(left, top, w, h),
      Paint()
        ..filterQuality = FilterQuality.high
        ..colorFilter = const ColorFilter.mode(Color(0xCCFFFFFF), BlendMode.srcATop),
    );
    _c.restore();
  }

  /// The new level pops over the roof (elastic), bigger and golden for a milestone level, then fades.
  void _levelBadge(String key, Offset foot, double bp, int level, bool milestone) {
    final e = atlas[key];
    final top = (e?.anchorY ?? 160.0) * geo.ws;
    final c = foot.translate(0, -top - 18 * geo.u);
    final pop = Curves.elasticOut.transform((bp / 0.3).clamp(0.0, 1.0));
    final fade = bp > 0.75 ? 1 - (bp - 0.75) / 0.25 : 1.0;
    final rad = milestone ? 22.0 : 15.0;
    _beginUi(c.translate(0, -(milestone ? 10 : 0) * geo.u * bp));
    _c.scale(math.max(0.01, pop) * (milestone ? 1.25 : 1.0));
    final a = fade.clamp(0.0, 1.0);
    _c.drawCircle(const Offset(0, 2), rad + 1, Paint()..color = Colors.black.withValues(alpha: 0.25 * a));
    _c.drawCircle(Offset.zero, rad, Paint()..color = (milestone ? Pal.gold : Pal.teal).withValues(alpha: a));
    _c.drawCircle(
      Offset.zero,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Pal.ink.withValues(alpha: a),
    );
    final tp = _text('$level', milestone ? 22 : 16, Colors.white.withValues(alpha: (a * 6).round() / 6));
    tp.paint(_c, Offset(-tp.width / 2, -tp.height / 2));
    _c.restore();
  }

  /// A soft warm flash around a just finished building (additive, so it only brightens).
  void _glow(Offset foot, double size, double strength) {
    final r = 230 * geo.ws * size;
    final c = foot.translate(0, -70 * geo.ws * size);
    final a = (0.5 * Curves.easeOut.transform(strength.clamp(0.0, 1.0))).clamp(0.0, 1.0);
    final rect = Rect.fromCenter(center: c, width: r * 2, height: r * 1.5);
    _c.drawOval(
      rect,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(colors: [const Color(0xFFFFD27A).withValues(alpha: a), const Color(0x00FFD27A)]).createShader(rect),
    );
  }

  /// The construction site shown for a moment after a purchase: the scaffolding sprite works (a small shudder), dust
  /// puffs rise from its base and a hammer badge swings over it. Nothing to wait for or tap: the building already works.
  void _site(ParcelInfo p, ParcelSlot slot, Offset foot, double t) {
    final k = geo.ws;
    final e = atlas[p.isLarge ? 'site_L' : 'site_S'];
    final shudder = math.sin(t * 17 + p.index);
    if (!_sprite(p.isLarge ? 'site_L' : 'site_S', foot, k, sx: 1 - 0.006 * shudder, sy: 1 + 0.012 * shudder)) return;
    final f = k / 0.25;
    // dust: three puffs per cycle on the pad, rising and fading
    for (var i = 0; i < 3; i++) {
      final sm = atlas['amb_smoke_$i'];
      if (sm == null) continue;
      final ph = (t * 1.5 + i / 3.0 + p.index * 0.13) % 1.0;
      final spread = p.isLarge ? 1.9 : 1.0;
      final pos = foot + Offset(((i - 1) * 78 + math.sin(ph * 4 + i) * 10) * k * spread, (6 - ph * 64) * k * spread);
      _drawAmb(sm, pos, (30 + 44 * ph) * f * spread, alpha: 0.7 * (1 - ph) * math.min(1.0, ph / 0.15));
    }
    // hammer badge over the scaffolding (unit space around its centre, like every world-anchored badge)
    final top = e == null ? 190.0 : e.anchorY;
    final c = foot.translate(0, -(top * k) - 12 * geo.u);
    final swing = math.sin(t * 13 + p.index) * 0.5;
    _beginUi(c);
    _c.drawCircle(const Offset(0, 2), 19, Paint()..color = Colors.black26);
    _c.drawCircle(Offset.zero, 18, Paint()..color = Pal.orange);
    _c.drawCircle(
      Offset.zero,
      18,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Pal.ink,
    );
    _c.rotate(swing);
    _c.translate(-12, -12);
    paintGameIcon(_c, const Size(24, 24), GameIcon.build, tint: Colors.white);
    _c.restore();
  }

  /// Round white badge with the problem's sprite and a pulsing red ring, above the world (unit space around the centre).
  void _problemMarkers(double t) {
    final city = assets.city;
    for (final p in engine.s.city.problems) {
      final c = geo.problemMarkerFrame(p.anchorType, p.anchor, city);
      if (c == null) continue;
      if (p.anchorType == 'lane' && p.anchor >= state._lanes) continue;
      _cityFx.problemFrame[p.id] = c;
      final r = geo.problemMarker(p.anchorType, p.anchor, city);
      if (r == null) continue;
      final born = _cityFx.problemBorn.putIfAbsent(p.id, () => -10);
      final k = ((t - born) / CityFx.markerPopSeconds).clamp(0.0, 1.0);
      final pop = k >= 1 ? 1.0 : Curves.easeOutBack.transform(k);
      final pulse = 0.5 + 0.5 * math.sin(t * 5 + p.anchor);
      const rad = CityGeometry.markerDiameter / 2;
      _beginUi(r.center);
      if (pop != 1) _c.scale(pop.clamp(0.01, 1.4));
      _c.drawCircle(const Offset(0, 2), rad + 1, Paint()..color = Colors.black26);
      _c.drawCircle(
        Offset.zero,
        rad + 2 + CityGeometry.ringPulse * pulse,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Pal.crossRed.withValues(alpha: 0.9 - 0.5 * pulse),
      );
      _c.drawCircle(Offset.zero, rad, Paint()..color = Colors.white);
      _c.drawCircle(
        Offset.zero,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Pal.crossRed,
      );
      final e = atlas['pb_${p.kind}'];
      if (e != null) {
        const s = rad * 1.5;
        _c.drawImageRect(
          e.image,
          Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()),
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          _imagePaint,
        );
      } else {
        // sprite not loaded yet: an exclamation mark drawn from shapes
        final paint = Paint()..color = Pal.crossRed;
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -3.5), width: 5, height: 13), const Radius.circular(2.5)), paint);
        _c.drawCircle(const Offset(0, 9), 2.8, paint);
      }
      _c.restore();
    }
  }
}

extension _CityTaps on _StageViewState {
  /// Tap on the landmark on the reserved spot: opens the Landmarks tab. Only while the landmark is drawn.
  bool _tapLandmark(StageGeometry g, Offset p) {
    final spot = LandmarkArt.instance.spot(assets.scene.stage);
    if (spot == null || FeaturedLandmark.pick(engine, prefer: _cityFx.lastLandmark) == null) return false;
    if (!LandmarkFootprint.tapRect(g, spot).contains(p)) return false;
    widget.onLandmarkTap?.call();
    return widget.onLandmarkTap != null;
  }

  /// Tap on a problem marker: opens the City hub on that problem. Markers sit above the buildings.
  bool _tapProblemMarker(StageGeometry g, Offset p) {
    final city = assets.city;
    ProblemState? best;
    var bestD = double.infinity;
    for (final pr in engine.s.city.problems) {
      if (pr.anchorType == 'lane' && pr.anchor >= _lanes) continue;
      final r = g.problemMarker(pr.anchorType, pr.anchor, city);
      if (r == null || !StageGeometry.hit(r).contains(p)) continue;
      final d = (r.center - p).distance;
      if (d < bestD) {
        best = pr;
        bestD = d;
      }
    }
    if (best == null) return false;
    widget.onProblemTap?.call(best.id);
    return true;
  }

  /// Tap on a parcel of an owned district (empty pad, site or building) or on the "for sale" board of a district that
  /// is not bought yet: the nearest tap rectangle (by its centre) that holds the point.
  bool _tapParcelOrSign(StageGeometry g, Offset p) {
    final city = assets.city;
    if (city.isEmpty) return false;
    final owned = engine.s.city;
    ParcelInfo? parcel;
    DistrictInfo? board;
    var bestD = double.infinity;
    for (final pc in city.parcels) {
      if (pc.index >= owned.parcels.length || !owned.owns(pc.district)) continue;
      final r = g.parcelTapRect(pc);
      if (r.contains(p)) {
        final d = (r.center - p).distance;
        if (d < bestD) {
          parcel = pc;
          board = null;
          bestD = d;
        }
      }
      // the zone plate of an empty parcel opens the same menu
      if (zoneBadgeOf(engine, pc.index) != null) {
        final b = g.zoneBadgeTapRect(pc);
        if (b.contains(p)) {
          final d = (b.center - p).distance;
          if (d < bestD) {
            parcel = pc;
            board = null;
            bestD = d;
          }
        }
      }
    }
    for (final d in city.districts) {
      if (d.isCore || owned.owns(d.id)) continue;
      final r = g.landSignTapRect(d);
      if (!r.contains(p)) continue;
      final dist = (r.center - p).distance;
      if (dist < bestD) {
        board = d;
        parcel = null;
        bestD = dist;
      }
    }
    if (parcel != null) {
      widget.onParcelTap?.call(parcel.index);
      return true;
    }
    if (board != null) {
      widget.onDistrictTap?.call(board.id);
      return true;
    }
    return false;
  }
}
