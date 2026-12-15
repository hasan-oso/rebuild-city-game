// R9 map look: the procedural layer that makes the baked world feel alive and grow with the city. Pure presentation
// (reads the engine, never changes it, nothing is saved): soft ground shadows, mottled ground, drifting cloud shadows,
// level pips on a pad, flowers and bushes that spread as the city does well, and a warm / dull wash over the ground.
// Numbers: assets/config/map_look.json (defaults here match it, so a missing file changes nothing). A `part` of stage_view.dart.
part of 'stage_view.dart';

/// Numbers of `assets/config/map_look.json`; [instance] holds the defaults until [load] replaces them.
class MapLook {
  MapLook._(this.j);
  final Map<String, dynamic> j;

  @visibleForTesting
  factory MapLook.fromJson(Map<String, dynamic> j) = MapLook._;

  static MapLook instance = MapLook._(const {});
  static bool _loading = false;

  /// Switch of the whole look layer (tests compare frame cost with and without it).
  @visibleForTesting
  static bool enabled = true;

  /// Reads the config once (silently keeps the defaults when the file is missing or broken).
  static Future<void> load([AssetBundle? bundle]) async {
    if (_loading) return;
    _loading = true;
    try {
      final raw = await (bundle ?? rootBundle).loadString('assets/config/map_look.json');
      final m = jsonDecode(raw);
      if (m is Map<String, dynamic>) instance = MapLook._(m);
    } catch (_) {}
  }

  double _n(String group, String key, double def) {
    final g = j[group];
    final v = g is Map ? g[key] : null;
    return v is num ? v.toDouble() : def;
  }

  late final double shadowAlpha = _n('shadow', 'alpha', 0.34);
  late final double shadowW = _n('shadow', 'width', 250);
  late final double shadowH = _n('shadow', 'height', 90);
  late final double shadowLarge = _n('shadow', 'largeMul', 1.75);
  late final double shadowDy = _n('shadow', 'dy', 6);
  late final int pipMax = _n('pips', 'max', 5).round();
  late final double pipR = _n('pips', 'radiusDp', 3.6);
  late final double pipGap = _n('pips', 'gapDp', 8.5);
  late final double pipDy = _n('pips', 'dy', 52);
  late final double pipDyLarge = _n('pips', 'largeDy', 70);
  late final double groundCell = _n('ground', 'cell', 340);
  late final double groundLight = _n('ground', 'alphaLight', 0.22);
  late final double groundDark = _n('ground', 'alphaDark', 0.17);
  late final double groundMinR = _n('ground', 'minR', 150);
  late final double groundMaxR = _n('ground', 'maxR', 330);
  late final double groundSquash = _n('ground', 'squash', 0.62);
  late final int cloudCount = _n('clouds', 'count', 3).round();
  late final double cloudAlpha = _n('clouds', 'alpha', 0.17);
  late final double cloudSpeed = _n('clouds', 'speed', 14);
  late final double cloudR = _n('clouds', 'radius', 340);
  late final double cloudSquash = _n('clouds', 'squash', 0.55);
  late final int decorMax = _n('decor', 'maxPerParcel', 5).round();
  late final double decorSatFrom = _n('decor', 'satFrom', 35);
  late final double decorSatTo = _n('decor', 'satTo', 95);
  late final double decorBuiltShare = _n('decor', 'builtShare', 0.5);
  late final double decorX = _n('decor', 'spreadX', 150);
  late final double decorY = _n('decor', 'spreadY', 44);
  static const Rect _unit = Rect.fromLTWH(-1, -1, 2, 2);

  static Paint _blobPaint(Color c, double alpha, {double mid = 0.0}) => Paint()
    ..shader = RadialGradient(
      colors: [c.withValues(alpha: alpha), c.withValues(alpha: 0)],
      stops: [mid, 1.0],
    ).createShader(_unit);

  /// Unit-circle gradient paints (alpha baked in; the canvas scale turns them into ellipses): built once per config.
  late final Paint shadowPaint = _blobPaint(const Color(0xFF1B2A1B), shadowAlpha, mid: 0.3);
  late final Paint lightPaint = _blobPaint(const Color(0xFFFFF6B0), groundLight);
  late final Paint darkPaint = _blobPaint(const Color(0xFF0E4A1E), groundDark);
  // the towns (stages 2, 3) stand on stone: neutral patches instead of grass ones
  late final Paint urbanLightPaint = _blobPaint(const Color(0xFFFFFFFF), groundLight * 0.8);
  late final Paint urbanDarkPaint = _blobPaint(const Color(0xFF37474F), groundDark * 0.8);
  late final Paint cloudPaint = _blobPaint(const Color(0xFF1C2B4A), cloudAlpha);

  late final double warmAlpha = _n('mood', 'warmAlpha', 0.08);
  late final double dullAlpha = _n('mood', 'dullAlpha', 0.10);
  late final double warmFrom = _n('mood', 'warmFrom', 62);
  late final double dullBelow = _n('mood', 'dullBelow', 42);
}

/// Shared plain paints of the look layer (mutated colour only, never re-created in a frame).
class _LookPaints {
  static final Paint fill = Paint()..isAntiAlias = true;
  static final Paint wash = Paint();
  static final Paint plate = Paint()..color = const Color(0x8C1F2A33);
  static final Paint pipFill = Paint()..color = const Color(0xFFFFC93C);
  static final Paint pipOff = Paint()..color = const Color(0x66263238);
  static final Paint pipRim = Paint()
    ..color = const Color(0xFF3E2A12)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9;
  static const List<Color> petals = [Color(0xFFFF8A80), Color(0xFFFFF176), Color(0xFFF48FB1), Color(0xFFFFFFFF), Color(0xFFCE93D8), Color(0xFFFFB74D)];
  static const List<Color> leaves = [Color(0xFF43A047), Color(0xFF66BB6A), Color(0xFF2E7D32)];
}

extension _MapLookPaint on _WorldPainter {
  MapLook get _look => MapLook.instance;

  static double _h(int a, [int b = 0, int c = 0]) {
    var x = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791);
    x = (x ^ (x >> 13)) * 1274126177;
    x = x ^ (x >> 16);
    return (x & 0xFFFFFF) / 0x1000000;
  }

  /// A blob (unit-circle gradient scaled to an ellipse) at a screen point.
  void _blob(Paint p, Offset centre, double rx, double ry) {
    _c.save();
    _c.translate(centre.dx, centre.dy);
    _c.scale(rx, ry);
    _c.drawCircle(Offset.zero, 1, p);
    _c.restore();
  }

  /// Ground mottling (light / dark patches, one per cell of a frame-px grid, seeded by the cell) under everything,
  /// and the drifting cloud shadows; both are skipped under reduced motion only for the drift.
  void _lookGround(Size size, double t) {
    if (!MapLook.enabled) return;
    final lk = _look;
    final vis = geo.visibleFrame;
    final cell = lk.groundCell;
    final x0 = (vis.left / cell).floor() - 1, x1 = (vis.right / cell).ceil() + 1;
    final y0 = (vis.top / cell).floor() - 1, y1 = (vis.bottom / cell).ceil() + 1;
    final ws = geo.ws;
    for (var cy = y0; cy <= y1; cy++) {
      for (var cx = x0; cx <= x1; cx++) {
        final h1 = _h(cx, cy, 1), h2 = _h(cx, cy, 2), h3 = _h(cx, cy, 3), h4 = _h(cx, cy, 4);
        final c = geo.pt(Offset((cx + h1) * cell, (cy + h2) * cell));
        final r = (lk.groundMinR + (lk.groundMaxR - lk.groundMinR) * h3) * ws;
        final lightPatch = h4 > 0.45;
        final urban = geo.scene.stage > 1;
        _blob(lightPatch ? (urban ? lk.urbanLightPaint : lk.lightPaint) : (urban ? lk.urbanDarkPaint : lk.darkPaint), c, r, r * lk.groundSquash);
      }
    }
    if (lk.cloudCount > 0 && lk.cloudAlpha > 0) {
      final span = size.width + 2 * lk.cloudR * ws;
      for (var i = 0; i < lk.cloudCount; i++) {
        final ph = _h(i, 7, 9);
        final x = ((t * lk.cloudSpeed * ws + ph * span) % span) - lk.cloudR * ws;
        final y = size.height * (0.18 + 0.64 * _h(i, 3, 5)) + math.sin(t * 0.05 + i) * 20 * ws;
        _blob(lk.cloudPaint, Offset(x, y), lk.cloudR * ws * (0.8 + 0.5 * ph), lk.cloudR * ws * lk.cloudSquash * (0.8 + 0.4 * ph));
      }
    }
  }

  /// 0..1: how well the city does (satisfaction, 0 below `satFrom`, 1 at `satTo`), blended with how much of the
  /// owned land is built.
  double _lookGrowth() {
    final lk = _look;
    final sat = ((engine.satisfaction - lk.decorSatFrom) / math.max(1.0, lk.decorSatTo - lk.decorSatFrom)).clamp(0.0, 1.0);
    final ps = engine.s.city.parcels;
    var built = 0;
    for (final p in ps) {
      if (p.state == ParcelState.built) built++;
    }
    final share = ps.isEmpty ? 0.0 : (built / ps.length).clamp(0.0, 1.0);
    return sat * (1 - lk.decorBuiltShare) + share * lk.decorBuiltShare;
  }

  /// Soft contact shadow under a building or site (drawn before its sprite).
  void _lookShadow(Offset foot, bool large) {
    if (!MapLook.enabled) return;
    final lk = _look;
    final m = large ? lk.shadowLarge : 1.0;
    _blob(lk.shadowPaint, foot.translate(0, lk.shadowDy * geo.ws), lk.shadowW * m * geo.ws / 2, lk.shadowH * m * geo.ws / 2);
  }

  /// Flowers and bushes on the grass around a pad of an owned parcel. Which ones exist is fixed by the parcel's index
  /// (seeded), how many are shown by the city's progress, so the city only ever gains them as it improves.
  void _lookDecor(ParcelInfo p, Offset foot, double growth) {
    if (!MapLook.enabled) return;
    final lk = _look;
    final n = (growth * lk.decorMax + 0.001).floor();
    if (n <= 0) return;
    final ws = geo.ws;
    final side = p.isLarge ? 1.55 : 1.0;
    for (var i = 0; i < n; i++) {
      final h1 = _h(p.index, i, 11), h2 = _h(p.index, i, 12), h3 = _h(p.index, i, 13);
      // ring around the pad: left / right of it, a little in front
      final dir = (i.isEven ? -1.0 : 1.0);
      final dx = dir * (150 + (lk.decorX - 100) * h1) * side;
      final dy = (10 + lk.decorY * h2) * side;
      final c = foot.translate(dx * ws, dy * ws);
      if (h3 > (geo.scene.stage > 1 ? 0.3 : 0.55)) {
        // a small round bush
        final r = (20 + 12 * h1) * ws;
        _LookPaints.fill.color = const Color(0x33000000);
        _c.drawOval(Rect.fromCenter(center: c.translate(0, r * 0.7), width: r * 2.4, height: r * 0.9), _LookPaints.fill);
        _LookPaints.fill.color = _LookPaints.leaves[(i + p.index) % 3];
        _c.drawCircle(c, r, _LookPaints.fill);
        _LookPaints.fill.color = const Color(0x40FFFFFF);
        _c.drawCircle(c.translate(-r * 0.3, -r * 0.35), r * 0.45, _LookPaints.fill);
      } else {
        // a flower tuft: leaf + three petals
        final r = (9 + 4 * h1) * ws;
        _LookPaints.fill.color = _LookPaints.leaves[(i + 1) % 3];
        _c.drawOval(Rect.fromCenter(center: c.translate(0, r * 0.8), width: r * 4.4, height: r * 1.6), _LookPaints.fill);
        final col = _LookPaints.petals[(p.index * 3 + i) % _LookPaints.petals.length];
        _LookPaints.fill.color = col;
        _c.drawCircle(c.translate(-r * 1.1, 0), r, _LookPaints.fill);
        _c.drawCircle(c.translate(r * 1.1, -r * 0.3), r, _LookPaints.fill);
        _c.drawCircle(c.translate(0, -r * 0.9), r, _LookPaints.fill);
      }
    }
  }

  /// Level pips on the front rim of a built pad (the building level at a glance), clear of the money bubble (above the roof).
  void _lookPips(ParcelInfo p, Offset foot, int level, int maxLevel) {
    if (!MapLook.enabled) return;
    final lk = _look;
    final shown = math.min(lk.pipMax, math.max(level, maxLevel));
    if (level <= 0 || shown <= 0) return;
    final c = foot.translate(0, (p.isLarge ? lk.pipDyLarge : lk.pipDy) * geo.ws);
    final u = geo.u;
    final gap = lk.pipGap * u;
    final w = gap * (shown - 1);
    final plate = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w + 2 * (lk.pipR * u + 3.5 * u), height: 2 * (lk.pipR * u + 2.5 * u)), Radius.circular(lk.pipR * u + 3 * u));
    _c.drawRRect(plate, _LookPaints.plate);
    for (var i = 0; i < shown; i++) {
      final at = Offset(c.dx - w / 2 + gap * i, c.dy);
      _c.drawCircle(at, lk.pipR * u, i < level ? _LookPaints.pipFill : _LookPaints.pipOff);
      _c.drawCircle(at, lk.pipR * u, _LookPaints.pipRim);
    }
  }

  /// A faint warm wash over a happy city, a faint grey one over an unhappy city (the palette follows the mood).
  void _lookWash(Size size) {
    if (!MapLook.enabled) return;
    final lk = _look;
    final sat = engine.satisfaction;
    if (sat >= lk.warmFrom) {
      final k = ((sat - lk.warmFrom) / math.max(1.0, 100 - lk.warmFrom)).clamp(0.0, 1.0);
      _LookPaints.wash.color = const Color(0xFFFFE9A8).withValues(alpha: lk.warmAlpha * k);
      _LookPaints.wash.blendMode = BlendMode.softLight;
    } else if (sat < lk.dullBelow) {
      final k = ((lk.dullBelow - sat) / math.max(1.0, lk.dullBelow)).clamp(0.0, 1.0);
      _LookPaints.wash.color = const Color(0xFF455A64).withValues(alpha: lk.dullAlpha * k);
      _LookPaints.wash.blendMode = BlendMode.srcOver;
    } else {
      return;
    }
    _c.drawRect(Offset.zero & size, _LookPaints.wash);
  }
}
