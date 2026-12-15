import 'dart:math' as math;
import 'dart:ui';

import '../art/palette.dart';

/// Flat colours the world fades to beyond the four edges of the baked frame (`scene.json` -> `extend`, computed from
/// `bg.webp` by `tools/edge_colors.py`).
class WorldEdges {
  const WorldEdges({required this.top, required this.bottom, required this.left, required this.right});

  /// Used by a scene.json that has no `extend` key: the grass colour on every side.
  static const WorldEdges fallback = WorldEdges(top: Pal.hillNear, bottom: Pal.hillNear, left: Pal.hillNear, right: Pal.hillNear);

  final Color top;
  final Color bottom;
  final Color left;
  final Color right;

  /// `{"top": [r, g, b], ...}`; a missing or broken side falls back, never throws.
  factory WorldEdges.fromJson(Object? j) {
    if (j is! Map) return fallback;
    Color side(String k, Color or) {
      final v = j[k];
      if (v is List && v.length >= 3 && v.take(3).every((e) => e is num)) {
        int c(int i) => (v[i] as num).round().clamp(0, 255);
        return Color.fromARGB(255, c(0), c(1), c(2));
      }
      return or;
    }

    return WorldEdges(
      top: side('top', fallback.top),
      bottom: side('bottom', fallback.bottom),
      left: side('left', fallback.left),
      right: side('right', fallback.right),
    );
  }

  @override
  bool operator ==(Object other) => other is WorldEdges && other.top == top && other.bottom == bottom && other.left == left && other.right == right;

  @override
  int get hashCode => Object.hash(top, bottom, left, right);
}

/// The four edges of the frame.
enum WorldSide { top, bottom, left, right }

/// One piece of the world outside the frame: the tile `(kx, ky)` of the mirrored tiling of the frame (tile `(0, 0)` is
/// the frame; every step across a frame edge flips that axis, so the picture is continuous over every edge and any
/// distance works: a triangle wave). [dst] is the part of the tile to paint, in frame px.
class MirrorTile {
  const MirrorTile(this.kx, this.ky, this.dst, this.frame);

  final int kx;
  final int ky;
  final Rect dst;
  final Size frame;

  bool get flipX => kx.isOdd;
  bool get flipY => ky.isOdd;

  static double _toSrc(double v, int k, double size) => k.isOdd ? (k + 1) * size - v : v - k * size;
  static double _fromSrc(double v, int k, double size) => k.isOdd ? (k + 1) * size - v : v + k * size;

  /// The part of the frame this piece shows (frame px).
  Rect get src {
    final x0 = _toSrc(dst.left, kx, frame.width), x1 = _toSrc(dst.right, kx, frame.width);
    final y0 = _toSrc(dst.top, ky, frame.height), y1 = _toSrc(dst.bottom, ky, frame.height);
    return Rect.fromLTRB(math.min(x0, x1), math.min(y0, y1), math.max(x0, x1), math.max(y0, y1));
  }

  /// Where the frame region [r] (frame px) appears in this tile (frame px).
  Rect fromSource(Rect r) {
    final x0 = _fromSrc(r.left, kx, frame.width), x1 = _fromSrc(r.right, kx, frame.width);
    final y0 = _fromSrc(r.top, ky, frame.height), y1 = _fromSrc(r.bottom, ky, frame.height);
    return Rect.fromLTRB(math.min(x0, x1), math.min(y0, y1), math.max(x0, x1), math.max(y0, y1));
  }
}

/// A decoded picture that belongs to the frame (the wild ground or the developed layer of an owned district): the
/// mirrored tiles show the same pictures again, flipped, so nothing is decoded twice. [rect] = frame px.
class MirrorSource {
  const MirrorSource(this.image, this.rect, [this.alpha = 1.0]);
  final Image image;
  final Rect rect;
  final double alpha;
}

/// The world beyond the baked frame: mirrored copies of the frame (bg + the developed layers) overlaid with a soft
/// gradient that fades to the edge colour of that side; corners blend the two sides. Pure geometry here, painting in
/// [paintWorldExtension].
abstract final class WorldExtension {
  /// Frame px over which the mirrored copy fades to the flat edge colour.
  static const double fadePx = 480;

  /// Mirror (triangle wave) of coordinate [x] into `0..size`: the frame coordinate that is shown at [x] outside it.
  static double mirror(double x, double size) {
    final p = size * 2;
    var m = x % p;
    if (m < 0) m += p;
    return m <= size ? m : p - m;
  }

  /// Opacity (0..1) of the edge-colour overlay at distance [d] frame px outside the frame: 0 at the edge (the mirrored
  /// picture is untouched, so there is no seam), 1 from [fade] on. Smoothstep of `t^0.75`: it leaves the edge a little
  /// faster than a plain smoothstep, so the mirrored buildings do not stay readable for long.
  static double fadeAlpha(double d, {double fade = fadePx}) {
    final t = (d / fade).clamp(0.0, 1.0).toDouble();
    final u = math.pow(t, 0.75).toDouble();
    return u * u * (3 - 2 * u);
  }

  /// [r] (logical px) shrunk to the physical pixel grid of a canvas that scales by [dpr]: every pixel inside the result
  /// is fully covered by [r]. Clipping the frame pictures to it WITHOUT anti-aliasing leaves no half-covered edge
  /// pixel, so the pictures stacked on the frame edge (ground + developed layer) cannot blend with what is beneath.
  static Rect snapInward(Rect r, double dpr) {
    final k = dpr <= 0 ? 1.0 : dpr;
    return Rect.fromLTRB((r.left * k).ceilToDouble() / k, (r.top * k).ceilToDouble() / k, (r.right * k).floorToDouble() / k, (r.bottom * k).floorToDouble() / k);
  }

  /// Device pixels per logical pixel of [canvas] (1 for a plain recording canvas).
  static double deviceScale(Canvas canvas) {
    final m = canvas.getTransform();
    final k = math.sqrt(m[0] * m[0] + m[1] * m[1]);
    return k.isFinite && k > 0.01 ? k : 1.0;
  }

  /// The mirrored tiles that must be painted so that every point of [visible] (frame px) within [fade] px of the frame
  /// shows a mirrored picture. Points further out are flat edge colour (the bands, see [bands]).
  static List<MirrorTile> tiles(Size frame, Rect visible, {double fade = fadePx}) {
    final need = visible.intersect((Offset.zero & frame).inflate(fade));
    if (need.width <= 0 || need.height <= 0) return const [];
    final out = <MirrorTile>[];
    final kx0 = (need.left / frame.width).floor(), kx1 = (need.right / frame.width).ceil() - 1;
    final ky0 = (need.top / frame.height).floor(), ky1 = (need.bottom / frame.height).ceil() - 1;
    for (var ky = ky0; ky <= ky1; ky++) {
      for (var kx = kx0; kx <= kx1; kx++) {
        if (kx == 0 && ky == 0) continue;
        final tile = Rect.fromLTWH(kx * frame.width, ky * frame.height, frame.width, frame.height);
        final d = tile.intersect(need);
        if (d.width <= 0 || d.height <= 0) continue;
        out.add(MirrorTile(kx, ky, d, frame));
      }
    }
    return out;
  }

  /// The four overlay bands (frame px) that cover everything of [visible] outside the frame: top and bottom span the
  /// full visible width, left and right the full visible height (they are painted last, so a corner blends the colour
  /// of its two sides: the nearer to the left / right edge, the more it takes that side's colour).
  static List<(WorldSide, Rect)> bands(Size frame, Rect visible) => [
        if (visible.top < 0) (WorldSide.top, Rect.fromLTRB(visible.left, visible.top, visible.right, 0)),
        if (visible.bottom > frame.height) (WorldSide.bottom, Rect.fromLTRB(visible.left, frame.height, visible.right, visible.bottom)),
        if (visible.left < 0) (WorldSide.left, Rect.fromLTRB(visible.left, visible.top, 0, visible.bottom)),
        if (visible.right > frame.width) (WorldSide.right, Rect.fromLTRB(frame.width, visible.top, visible.right, visible.bottom)),
      ];

  /// Whether [visible] needs the extension at all.
  static bool needed(Size frame, Rect visible) => visible.left < 0 || visible.top < 0 || visible.right > frame.width || visible.bottom > frame.height;
}

/// Screen pixels the mirrored pieces grow over their neighbours (so no hairline of an anti-aliased seam shows).
const double _overlap = 1.5;

Shader _fadeShader(Offset from, Offset to, Color c) {
  // [WorldExtension.fadeAlpha] sampled in 16 steps: transparent at the frame edge, the flat colour from `to` on
  // (clamped beyond)
  const n = 16;
  final colors = <Color>[], stops = <double>[];
  for (var i = 0; i <= n; i++) {
    final t = i / n;
    colors.add(c.withValues(alpha: WorldExtension.fadeAlpha(t, fade: 1)));
    stops.add(t);
  }
  return Gradient.linear(from, to, colors, stops, TileMode.clamp);
}

/// Paints the world outside the frame for the viewport that shows [visible] (frame px; frame (0, 0) is at screen
/// [origin], [ws] dp per frame px). Call BEFORE the frame itself (the pieces grow [_overlap] px under its edge, the
/// frame is then drawn clipped to [WorldExtension.snapInward] of its rect): nothing is painted inside the frame
/// proper. Pass [visible] a few px larger than the viewport so no border sliver of the frame edge can show the
/// background. [sources] = the pictures of the frame (the wild ground first, then the developed layers back to
/// front). Returns the number of draw calls it issued.
int paintWorldExtension(
  Canvas canvas, {
  required Size frame,
  required Rect visible,
  required Offset origin,
  required double ws,
  required WorldEdges edges,
  required List<MirrorSource> sources,
}) {
  if (!WorldExtension.needed(frame, visible)) return 0;
  var calls = 0;
  Rect screen(Rect f) => Rect.fromLTWH(origin.dx + f.left * ws, origin.dy + f.top * ws, f.width * ws, f.height * ws);
  Offset pt(double x, double y) => Offset(origin.dx + x * ws, origin.dy + y * ws);

  // 1) mirrored copies of the frame (only where the fade has not reached the flat colour yet)
  for (final tile in WorldExtension.tiles(frame, visible)) {
    final region = tile.src;
    for (final s in sources) {
      if (s.alpha <= 0) continue;
      final i = region.intersect(s.rect);
      if (i.width <= 0 || i.height <= 0) continue;
      final dst = screen(tile.fromSource(i)).inflate(_overlap);
      final kx = s.image.width / s.rect.width, ky = s.image.height / s.rect.height;
      final srcPx = Rect.fromLTRB((i.left - s.rect.left) * kx, (i.top - s.rect.top) * ky, (i.right - s.rect.left) * kx, (i.bottom - s.rect.top) * ky);
      // no anti-aliasing: a half-covered edge pixel of the ground, stacked under a half-covered edge pixel of a developed
      // layer, would let the ground tint the seam; the pieces overlap by [_overlap] px instead
      final paint = Paint()
        ..filterQuality = FilterQuality.high
        ..isAntiAlias = false;
      if (s.alpha < 1) paint.color = Color.fromRGBO(255, 255, 255, s.alpha.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(dst.center.dx, dst.center.dy);
      if (tile.flipX || tile.flipY) canvas.scale(tile.flipX ? -1.0 : 1.0, tile.flipY ? -1.0 : 1.0);
      canvas.drawImageRect(s.image, srcPx, Rect.fromCenter(center: Offset.zero, width: dst.width, height: dst.height), paint);
      canvas.restore();
      calls++;
    }
  }

  // 2) the edge colours fade in over them (and carry on as flat colour to the end of the viewport)
  final f = WorldExtension.fadePx;
  final w = frame.width, h = frame.height;
  for (final (side, b) in WorldExtension.bands(frame, visible)) {
    final shader = switch (side) {
      WorldSide.top => _fadeShader(pt(0, 0), pt(0, -f), edges.top),
      WorldSide.bottom => _fadeShader(pt(0, h), pt(0, h + f), edges.bottom),
      WorldSide.left => _fadeShader(pt(0, 0), pt(-f, 0), edges.left),
      WorldSide.right => _fadeShader(pt(w, 0), pt(w + f, 0), edges.right),
    };
    canvas.drawRect(screen(b), Paint()..shader = shader);
    calls++;
  }
  return calls;
}
