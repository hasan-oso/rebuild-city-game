import 'dart:math' as math;
import 'dart:ui';

import 'palette.dart';

/// Every icon the UI needs, drawn in code (no text glyphs, no images).
enum GameIcon {
  coin,
  goldCoin,
  crown,
  settings,
  share,
  star,
  lock,
  check,
  accountant,
  manager,
  quest,
  gift,
  speed,
  range,
  trophy,
  soundOn,
  soundOff,
  globe,
  close,
  build,
  upgrade,
  adBadge,
  clock,
  shield,
  fit,
  house,
  cross,
  bolt,
  hall,
  gem,
  card,
}

/// Colour of a parcel zone (`housing | care | utility`): warm orange, teal, amber. White glyphs read on all three.
Color zoneColor(String zone) => switch (zone) {
      'housing' => const Color(0xFFE8833A),
      'care' => Pal.teal,
      'commerce' => const Color(0xFF7B5CD6),
      _ => const Color(0xFFD99A00),
    };

/// Glyph of a parcel zone: a house, a cross, a bolt.
GameIcon zoneGlyph(String zone) => switch (zone) {
      'housing' => GameIcon.house,
      'care' => GameIcon.cross,
      'commerce' => GameIcon.coin,
      _ => GameIcon.bolt,
    };

/// A round zone plate (coloured disc, ink rim, white glyph) of [diameter] centred on [center].
void paintZoneBadge(Canvas canvas, Offset center, double diameter, String zone) {
  final r = diameter / 2;
  canvas.drawCircle(center + Offset(0, r * 0.08), r, Paint()..color = const Color(0x42000000));
  canvas.drawCircle(center, r, Paint()..color = zoneColor(zone));
  canvas.drawCircle(
    center,
    r - r * 0.06,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..color = Pal.ink,
  );
  final g = diameter * 0.62;
  canvas.save();
  canvas.translate(center.dx - g / 2, center.dy - g / 2);
  paintGameIcon(canvas, Size(g, g), zoneGlyph(zone), tint: const Color(0xFFFFFFFF));
  canvas.restore();
}

/// Paints [icon] centred in the largest square that fits [size].
///
/// [time] (seconds) animates `coin` / `goldCoin` (subtle bob + twinkle).
/// [tint] colours the monochrome glyphs (default [Pal.ink]); `coin` and
/// `goldCoin` always use their own colours.
void paintGameIcon(
  Canvas canvas,
  Size size,
  GameIcon icon, {
  double time = 0,
  Color? tint,
}) {
  final s = math.min(size.width, size.height);
  if (s <= 0) return;
  canvas.save();
  canvas.translate((size.width - s) / 2, (size.height - s) / 2);
  canvas.scale(s, s);
  final t = tint ?? Pal.ink;
  switch (icon) {
    case GameIcon.coin:
      _coin(canvas, time);
    case GameIcon.goldCoin:
      _goldCoin(canvas, time);
    case GameIcon.crown:
      _crown(canvas, t);
    case GameIcon.settings:
      _gear(canvas, t);
    case GameIcon.share:
      _share(canvas, t);
    case GameIcon.star:
      _starIcon(canvas, t);
    case GameIcon.lock:
      _lock(canvas, t);
    case GameIcon.check:
      _check(canvas, t);
    case GameIcon.accountant:
      _calculator(canvas, t);
    case GameIcon.manager:
      _manager(canvas, t);
    case GameIcon.quest:
      _scroll(canvas, t);
    case GameIcon.gift:
      _gift(canvas, t);
    case GameIcon.speed:
      _bolt(canvas, t);
    case GameIcon.range:
      _target(canvas, t);
    case GameIcon.trophy:
      _trophy(canvas, t);
    case GameIcon.soundOn:
      _speaker(canvas, t, on: true);
    case GameIcon.soundOff:
      _speaker(canvas, t, on: false);
    case GameIcon.globe:
      _globe(canvas, t);
    case GameIcon.close:
      _close(canvas, t);
    case GameIcon.build:
      _hammer(canvas, t);
    case GameIcon.upgrade:
      _upArrow(canvas, t);
    case GameIcon.adBadge:
      _adBadge(canvas, t);
    case GameIcon.clock:
      _clock(canvas, t);
    case GameIcon.shield:
      _shield(canvas, t);
    case GameIcon.fit:
      _fitMap(canvas, t);
    case GameIcon.house:
      _house(canvas, t);
    case GameIcon.cross:
      _cross(canvas, t);
    case GameIcon.bolt:
      _bolt(canvas, t);
    case GameIcon.hall:
      _hall(canvas, t);
    case GameIcon.gem:
      _gem(canvas, t);
    case GameIcon.card:
      _card(canvas, t);
  }
  canvas.restore();
}

// ---------------------------------------------------------------------------
// helpers

Paint _fill(Color c) => Paint()
  ..color = c
  ..isAntiAlias = true;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

Color _shade(Color c, double t) => Color.lerp(c, const Color(0xFF000000), t)!;
Color _tint(Color c, double t) => Color.lerp(c, const Color(0xFFFFFFFF), t)!;
Color _alpha(Color c, double f) => c.withValues(alpha: c.a * f);

/// Filled shape with softly rounded corners.
void _softFill(Canvas c, Path p, Color col, [double round = 0.035]) {
  c.drawPath(p, _fill(col));
  c.drawPath(p, _stroke(col, round));
}

Path _poly(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

Path _starPath(Offset o, double r, double inner, {int points = 5, double rot = -math.pi / 2}) {
  final p = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = rot + i * math.pi / points;
    final rr = i.isEven ? r : r * inner;
    final pt = Offset(o.dx + math.cos(a) * rr, o.dy + math.sin(a) * rr);
    if (i == 0) {
      p.moveTo(pt.dx, pt.dy);
    } else {
      p.lineTo(pt.dx, pt.dy);
    }
  }
  return p..close();
}

void _sparkle(Canvas c, Offset o, double r, Color col) {
  if (r <= 0.002) return;
  final p = _starPath(o, r, 0.26, points: 4);
  c.drawPath(p, _fill(col));
  c.drawPath(p, _stroke(col, r * 0.14));
}

// ---------------------------------------------------------------------------
// money

const _noteGreen = Pal.cash;
const _noteDark = Pal.cashDark;

void _coin(Canvas c, double time) {
  final bob = math.sin(time * 3.0) * 0.03;
  c.save();
  c.translate(0, bob - 0.02);

  // Soft ground shadow that breathes with the bob.
  c.drawOval(
    Rect.fromCenter(center: const Offset(0.5, 0.955 - 0.02), width: 0.62 - bob * 2, height: 0.05),
    _fill(const Color(0x22000000)),
  );

  // Banknote (slightly tilted).
  c.save();
  c.translate(0.45, 0.45);
  c.rotate(-0.16);
  final outer = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 0.84, height: 0.52), const Radius.circular(0.07));
  c.drawRRect(outer.shift(const Offset(0.0, 0.025)), _fill(_shade(_noteDark, 0.25)));
  c.drawRRect(outer, _fill(_noteDark));
  final inner = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 0.76, height: 0.44), const Radius.circular(0.05));
  c.drawRRect(inner, _fill(_noteGreen));
  // Decorative frame + corner dots.
  c.drawRRect(
    RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 0.66, height: 0.34), const Radius.circular(0.035)),
    _stroke(_tint(_noteGreen, 0.38), 0.014),
  );
  for (final dx in [-0.27, 0.27]) {
    for (final dy in [-0.1, 0.1]) {
      c.drawCircle(Offset(dx, dy), 0.026, _fill(_tint(_noteGreen, 0.45)));
    }
  }
  // Centre medallion.
  c.drawCircle(Offset.zero, 0.15, _fill(_tint(_noteGreen, 0.3)));
  c.drawCircle(Offset.zero, 0.15, _stroke(_noteDark, 0.02));
  c.drawCircle(Offset.zero, 0.08, _stroke(_noteDark, 0.02));
  // Gloss.
  final gloss = Path()
    ..moveTo(-0.38, -0.2)
    ..lineTo(-0.06, -0.2)
    ..lineTo(-0.3, 0.2)
    ..lineTo(-0.38, 0.2)
    ..close();
  c.save();
  c.clipRRect(inner);
  c.drawPath(gloss, _fill(const Color(0x33FFFFFF)));
  c.restore();
  c.restore();

  // Gold coin on top, lower right.
  _goldDisc(c, const Offset(0.66, 0.66), 0.25, withShadow: true);
  c.restore();
}

/// Shiny gold coin: rim, face, ring, embossed star, glossy highlight.
void _goldDisc(Canvas c, Offset o, double r, {bool withShadow = false}) {
  if (withShadow) {
    c.drawCircle(o + Offset(0.012, 0.028), r, _fill(const Color(0x40000000)));
  }
  c.drawCircle(o, r, _fill(Pal.goldDark));
  c.drawCircle(o, r * 0.93, _fill(Pal.gold));
  // Face a touch lighter than the rim, with a ring.
  c.drawCircle(o, r * 0.74, _fill(_tint(Pal.gold, 0.2)));
  c.drawCircle(o, r * 0.74, _stroke(Pal.goldDark, r * 0.07));
  // Embossed star: dark offset below, bright on top.
  final sp = _starPath(o, r * 0.46, 0.46);
  c.drawPath(sp.shift(Offset(r * 0.03, r * 0.05)), _fill(_shade(Pal.goldDark, 0.1)));
  c.drawPath(sp, _fill(const Color(0xFFFFF0A0)));
  c.drawPath(sp, _stroke(const Color(0xFFFFF0A0), r * 0.06));
  // Glossy highlight along the upper-left of the rim.
  c.drawArc(Rect.fromCircle(center: o, radius: r * 0.84), math.pi * 1.08, math.pi * 0.42, false,
      _stroke(const Color(0xCCFFFFFF), r * 0.1));
  c.drawCircle(o + Offset(-r * 0.62, -r * 0.5), r * 0.06, _fill(const Color(0xCCFFFFFF)));
}

void _goldCoin(Canvas c, double time) {
  final bob = math.sin(time * 3.0) * 0.03;
  c.save();
  c.translate(0, bob);
  const o = Offset(0.5, 0.5);
  // Glow.
  final glow = Gradient.radial(
    o,
    0.5,
    const [Color(0x66FFD54F), Color(0x22FFD54F), Color(0x00FFD54F)],
    const [0.0, 0.7, 1.0],
  );
  c.drawCircle(o, 0.5, Paint()..shader = glow);
  _goldDisc(c, o, 0.31);
  // Twinkling sparkle ring.
  const n = 6;
  for (var i = 0; i < n; i++) {
    final a = -math.pi / 2 + i * 2 * math.pi / n + math.pi / 6;
    final tw = 0.5 + 0.5 * math.sin(time * 4.0 + i * 1.7);
    final r = 0.018 + 0.052 * tw;
    final pos = Offset(o.dx + math.cos(a) * 0.405, o.dy + math.sin(a) * 0.405);
    // Gold star with a white core: readable on light and dark panels.
    _sparkle(c, pos, r, i.isEven ? Pal.gold : const Color(0xFFFFD54F));
    _sparkle(c, pos, r * 0.55, Pal.white);
  }
  c.restore();
}

// ---------------------------------------------------------------------------
// monochrome glyphs

void _crown(Canvas c, Color t) {
  final body = _poly(const [
    Offset(0.11, 0.7),
    Offset(0.14, 0.3),
    Offset(0.33, 0.5),
    Offset(0.5, 0.2),
    Offset(0.67, 0.5),
    Offset(0.86, 0.3),
    Offset(0.89, 0.7),
  ]);
  _softFill(c, body, t, 0.05);
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.11, 0.76, 0.89, 0.87), const Radius.circular(0.04)),
      _fill(t));
  for (final o in const [Offset(0.14, 0.26), Offset(0.5, 0.15), Offset(0.86, 0.26)]) {
    c.drawCircle(o, 0.05, _fill(t));
  }
}

void _gear(Canvas c, Color t) {
  const o = Offset(0.5, 0.5);
  const ro = 0.43;
  const ri = 0.33;
  final p = Path()..fillType = PathFillType.evenOdd;
  const teeth = 8;
  for (var i = 0; i < teeth; i++) {
    final th = i * 2 * math.pi / teeth;
    final pts = [
      Offset(o.dx + math.cos(th - 0.32) * ri, o.dy + math.sin(th - 0.32) * ri),
      Offset(o.dx + math.cos(th - 0.2) * ro, o.dy + math.sin(th - 0.2) * ro),
      Offset(o.dx + math.cos(th + 0.2) * ro, o.dy + math.sin(th + 0.2) * ro),
      Offset(o.dx + math.cos(th + 0.32) * ri, o.dy + math.sin(th + 0.32) * ri),
    ];
    if (i == 0) {
      p.moveTo(pts[0].dx, pts[0].dy);
    } else {
      p.lineTo(pts[0].dx, pts[0].dy);
    }
    p.lineTo(pts[1].dx, pts[1].dy);
    p.lineTo(pts[2].dx, pts[2].dy);
    p.lineTo(pts[3].dx, pts[3].dy);
  }
  p.close();
  p.addOval(Rect.fromCircle(center: o, radius: 0.14));
  _softFill(c, p, t, 0.03);
}

void _share(Canvas c, Color t) {
  const a = Offset(0.78, 0.2);
  const b = Offset(0.22, 0.5);
  const d = Offset(0.78, 0.8);
  final line = _stroke(t, 0.07);
  c.drawLine(a, b, line);
  c.drawLine(b, d, line);
  for (final o in const [a, b, d]) {
    c.drawCircle(o, 0.14, _fill(t));
  }
}

void _starIcon(Canvas c, Color t) {
  _softFill(c, _starPath(const Offset(0.5, 0.54), 0.45, 0.42), t, 0.06);
}

void _lock(Canvas c, Color t) {
  // Shackle.
  final shackle = Path()
    ..moveTo(0.32, 0.5)
    ..lineTo(0.32, 0.34)
    ..arcTo(Rect.fromCircle(center: const Offset(0.5, 0.34), radius: 0.18), math.pi, math.pi, false)
    ..lineTo(0.68, 0.5);
  c.drawPath(shackle, _stroke(t, 0.09));
  // Body with keyhole cut-out.
  final body = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTRB(0.17, 0.44, 0.83, 0.91), const Radius.circular(0.1)));
  const kc = Offset(0.5, 0.63);
  const kr = 0.075;
  const a1 = math.pi / 2 + 0.6;
  body
    ..moveTo(kc.dx + math.cos(a1) * kr, kc.dy + math.sin(a1) * kr)
    ..arcTo(Rect.fromCircle(center: kc, radius: kr), a1, 2 * math.pi - 1.2, false)
    ..lineTo(0.565, 0.8)
    ..lineTo(0.435, 0.8)
    ..close();
  c.drawPath(body, _fill(t));
}

void _check(Canvas c, Color t) {
  final p = Path()
    ..moveTo(0.16, 0.54)
    ..lineTo(0.4, 0.78)
    ..lineTo(0.85, 0.24);
  c.drawPath(p, _stroke(t, 0.15));
}

void _calculator(Canvas c, Color t) {
  final p = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTRB(0.17, 0.06, 0.83, 0.94), const Radius.circular(0.1)))
    ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTRB(0.27, 0.16, 0.73, 0.36), const Radius.circular(0.04)));
  const xs = [0.27, 0.43, 0.59];
  const ys = [0.47, 0.6, 0.73];
  for (final y in ys) {
    for (final x in xs) {
      p.addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 0.14, 0.1), const Radius.circular(0.03)));
    }
  }
  c.drawPath(p, _fill(t));
}

void _manager(Canvas c, Color t) {
  c.drawCircle(const Offset(0.5, 0.28), 0.18, _fill(t));
  final body = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(0.1, 0.93)
    ..lineTo(0.1, 0.8)
    ..cubicTo(0.1, 0.62, 0.26, 0.53, 0.5, 0.53)
    ..cubicTo(0.74, 0.53, 0.9, 0.62, 0.9, 0.8)
    ..lineTo(0.9, 0.93)
    ..close();
  // Necktie cut-out.
  body
    ..moveTo(0.46, 0.55)
    ..lineTo(0.54, 0.55)
    ..lineTo(0.525, 0.62)
    ..lineTo(0.565, 0.84)
    ..lineTo(0.5, 0.9)
    ..lineTo(0.435, 0.84)
    ..lineTo(0.475, 0.62)
    ..close();
  c.drawPath(body, _fill(t));
}

void _scroll(Canvas c, Color t) {
  // Paper (lighter tone) with rolled ends and text-like lines.
  c.drawRect(const Rect.fromLTRB(0.2, 0.16, 0.8, 0.84), _fill(_alpha(t, 0.2)));
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.12, 0.09, 0.88, 0.25), const Radius.circular(0.08)),
      _fill(t));
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.12, 0.75, 0.88, 0.91), const Radius.circular(0.08)),
      _fill(t));
  final line = _stroke(t, 0.055);
  c.drawLine(const Offset(0.32, 0.38), const Offset(0.68, 0.38), line);
  c.drawLine(const Offset(0.32, 0.5), const Offset(0.68, 0.5), line);
  c.drawLine(const Offset(0.32, 0.62), const Offset(0.55, 0.62), line);
}

void _gift(Canvas c, Color t) {
  // Two halves leave a ribbon-shaped gap in the middle.
  for (final left in [true, false]) {
    final x0 = left ? 0.1 : 0.55;
    final x1 = left ? 0.45 : 0.9;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x0, 0.33, x1, 0.5), const Radius.circular(0.04)),
        _fill(t));
    final bx0 = left ? 0.15 : 0.55;
    final bx1 = left ? 0.45 : 0.85;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(bx0, 0.54, bx1, 0.92), const Radius.circular(0.04)),
        _fill(t));
  }
  // Bow loops.
  for (final sgn in [-1.0, 1.0]) {
    c.save();
    c.translate(0.5 + sgn * 0.16, 0.21);
    c.rotate(sgn * 0.5);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 0.27, height: 0.17), _stroke(t, 0.06));
    c.restore();
  }
  c.drawCircle(const Offset(0.5, 0.25), 0.055, _fill(t));
}

void _bolt(Canvas c, Color t) {
  final p = _poly(const [
    Offset(0.6, 0.06),
    Offset(0.2, 0.56),
    Offset(0.45, 0.56),
    Offset(0.36, 0.94),
    Offset(0.8, 0.4),
    Offset(0.55, 0.4),
  ]);
  _softFill(c, p, t, 0.05);
}

void _house(Canvas c, Color t) {
  final roof = _poly(const [Offset(0.5, 0.08), Offset(0.95, 0.5), Offset(0.05, 0.5)]);
  _softFill(c, roof, t, 0.05);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(0.17, 0.47, 0.83, 0.92), const Radius.circular(0.04)), _fill(t));
  // door cut-out in the background colour is not known here: a lighter slot keeps it a monochrome glyph
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(0.42, 0.62, 0.58, 0.92), const Radius.circular(0.03)), _fill(_alpha(const Color(0xFF000000), 0.28)));
}

void _cross(Canvas c, Color t) {
  final p = Path()
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(0.38, 0.1, 0.62, 0.9), const Radius.circular(0.05)))
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(0.1, 0.38, 0.9, 0.62), const Radius.circular(0.05)));
  c.drawPath(p, _fill(t));
}

void _target(Canvas c, Color t) {
  const o = Offset(0.5, 0.5);
  c.drawCircle(o, 0.27, _stroke(t, 0.065));
  c.drawCircle(o, 0.095, _fill(t));
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    c.drawLine(
      Offset(o.dx + math.cos(a) * 0.36, o.dy + math.sin(a) * 0.36),
      Offset(o.dx + math.cos(a) * 0.46, o.dy + math.sin(a) * 0.46),
      _stroke(t, 0.065),
    );
  }
}

void _trophy(Canvas c, Color t) {
  // Handles.
  for (final sgn in [-1.0, 1.0]) {
    final cx = 0.5;
    final h = Path()
      ..moveTo(cx + sgn * 0.23, 0.2)
      ..cubicTo(cx + sgn * 0.5, 0.16, cx + sgn * 0.46, 0.5, cx + sgn * 0.2, 0.48);
    c.drawPath(h, _stroke(t, 0.06));
  }
  // Cup with star cut-out.
  final cup = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(0.25, 0.1)
    ..lineTo(0.75, 0.1)
    ..lineTo(0.75, 0.38)
    ..quadraticBezierTo(0.75, 0.62, 0.5, 0.64)
    ..quadraticBezierTo(0.25, 0.62, 0.25, 0.38)
    ..close()
    ..addPath(_starPath(const Offset(0.5, 0.35), 0.12, 0.45), Offset.zero);
  c.drawPath(cup, _fill(t));
  c.drawRect(const Rect.fromLTRB(0.44, 0.62, 0.56, 0.77), _fill(t));
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.27, 0.77, 0.73, 0.91), const Radius.circular(0.04)),
      _fill(t));
}

void _speaker(Canvas c, Color t, {required bool on}) {
  final body = _poly(const [
    Offset(0.1, 0.38),
    Offset(0.27, 0.38),
    Offset(0.5, 0.17),
    Offset(0.5, 0.83),
    Offset(0.27, 0.62),
    Offset(0.1, 0.62),
  ]);
  _softFill(c, body, t, 0.04);
  if (on) {
    const o = Offset(0.5, 0.5);
    c.drawArc(Rect.fromCircle(center: o, radius: 0.2), -0.75, 1.5, false, _stroke(t, 0.07));
    c.drawArc(Rect.fromCircle(center: o, radius: 0.34), -0.75, 1.5, false, _stroke(t, 0.07));
  } else {
    final x = _stroke(t, 0.075);
    c.drawLine(const Offset(0.66, 0.36), const Offset(0.9, 0.64), x);
    c.drawLine(const Offset(0.9, 0.36), const Offset(0.66, 0.64), x);
  }
}

void _globe(Canvas c, Color t) {
  const o = Offset(0.5, 0.5);
  final line = _stroke(t, 0.055);
  c.drawCircle(o, 0.39, _stroke(t, 0.065));
  c.drawOval(Rect.fromCenter(center: o, width: 0.36, height: 0.78), line);
  c.drawLine(const Offset(0.11, 0.5), const Offset(0.89, 0.5), line);
  c.drawLine(const Offset(0.5, 0.11), const Offset(0.5, 0.89), line);
  c.drawLine(const Offset(0.19, 0.3), const Offset(0.81, 0.3), line);
  c.drawLine(const Offset(0.19, 0.7), const Offset(0.81, 0.7), line);
}

/// "Show the whole map": four corner brackets around a small diamond (the isometric plot).
void _fitMap(Canvas c, Color t) {
  final b = _stroke(t, 0.11);
  const lo = 0.14, hi = 0.86, len = 0.24;
  for (final sx in const [-1.0, 1.0]) {
    for (final sy in const [-1.0, 1.0]) {
      final x = sx < 0 ? lo : hi, y = sy < 0 ? lo : hi;
      c.drawLine(Offset(x, y), Offset(x - sx * len, y), b);
      c.drawLine(Offset(x, y), Offset(x, y - sy * len), b);
    }
  }
  _softFill(c, _poly(const [Offset(0.5, 0.36), Offset(0.66, 0.5), Offset(0.5, 0.64), Offset(0.34, 0.5)]), t, 0.04);
}

void _close(Canvas c, Color t) {
  final x = _stroke(t, 0.13);
  c.drawLine(const Offset(0.2, 0.2), const Offset(0.8, 0.8), x);
  c.drawLine(const Offset(0.8, 0.2), const Offset(0.2, 0.8), x);
}

void _hammer(Canvas c, Color t) {
  c.save();
  c.translate(0.5, 0.5);
  c.rotate(math.pi / 4);
  c.translate(-0.5, -0.5);
  // Handle (lighter tone) then head.
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.43, 0.25, 0.57, 0.93), const Radius.circular(0.05)),
      _fill(_alpha(t, 0.75)));
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.2, 0.1, 0.8, 0.33), const Radius.circular(0.06)),
      _fill(t));
  c.restore();
}

void _upArrow(Canvas c, Color t) {
  final p = _poly(const [
    Offset(0.5, 0.07),
    Offset(0.87, 0.46),
    Offset(0.65, 0.46),
    Offset(0.65, 0.68),
    Offset(0.35, 0.68),
    Offset(0.35, 0.46),
    Offset(0.13, 0.46),
  ]);
  _softFill(c, p, t, 0.04);
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.22, 0.79, 0.78, 0.92), const Radius.circular(0.05)),
      _fill(t));
}

void _adBadge(Canvas c, Color t) {
  c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(0.09, 0.17, 0.91, 0.8), const Radius.circular(0.14)),
      _stroke(t, 0.075));
  final play = _poly(const [Offset(0.41, 0.34), Offset(0.41, 0.63), Offset(0.67, 0.485)]);
  _softFill(c, play, t, 0.04);
  c.drawLine(const Offset(0.32, 0.92), const Offset(0.68, 0.92), _stroke(t, 0.06));
}

void _clock(Canvas c, Color t) {
  const o = Offset(0.5, 0.5);
  c.drawCircle(o, 0.39, _stroke(t, 0.075));
  final hand = _stroke(t, 0.07);
  c.drawLine(o, const Offset(0.5, 0.25), hand);
  c.drawLine(o, const Offset(0.69, 0.6), hand);
  c.drawCircle(o, 0.055, _fill(t));
}

void _shield(Canvas c, Color t) {
  final p = Path()
    ..moveTo(0.5, 0.07)
    ..cubicTo(0.62, 0.17, 0.76, 0.2, 0.87, 0.2)
    ..lineTo(0.87, 0.5)
    ..cubicTo(0.87, 0.72, 0.68, 0.86, 0.5, 0.94)
    ..cubicTo(0.32, 0.86, 0.13, 0.72, 0.13, 0.5)
    ..lineTo(0.13, 0.2)
    ..cubicTo(0.24, 0.2, 0.38, 0.17, 0.5, 0.07)
    ..close();
  _softFill(c, p, _alpha(t, 0.65), 0.03);
  c.save();
  c.clipRect(const Rect.fromLTRB(0, 0, 0.5, 1));
  _softFill(c, p, t, 0.03);
  c.restore();
}

void _hall(Canvas c, Color t) {
  // Triangular roof / pediment
  final pediment = _poly(const [
    Offset(0.5, 0.10),
    Offset(0.92, 0.35),
    Offset(0.08, 0.35),
  ]);
  _softFill(c, pediment, t, 0.04);
  // Entablature bar under pediment
  c.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTRB(0.10, 0.35, 0.90, 0.42), const Radius.circular(0.02)),
    _fill(t),
  );
  // 4 classical pillars/columns
  for (final x in [0.15, 0.38, 0.58, 0.81]) {
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, 0.44, 0.08, 0.38), const Radius.circular(0.02)),
      _fill(t),
    );
  }
  // Base platform
  c.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTRB(0.06, 0.83, 0.94, 0.92), const Radius.circular(0.03)),
    _fill(t),
  );
}

void _gem(Canvas c, Color t) {
  // Brilliant diamond contour (0..1)
  final body = _poly(const [
    Offset(0.24, 0.30),
    Offset(0.76, 0.30),
    Offset(0.92, 0.48),
    Offset(0.50, 0.88),
    Offset(0.08, 0.48),
  ]);
  _softFill(c, body, t, 0.03);

  // Facet strokes
  final fStroke = _stroke(const Color(0xAAFFFFFF), 0.025);
  c.drawLine(const Offset(0.36, 0.48), const Offset(0.64, 0.48), fStroke);
  c.drawLine(const Offset(0.24, 0.30), const Offset(0.36, 0.48), fStroke);
  c.drawLine(const Offset(0.76, 0.30), const Offset(0.64, 0.48), fStroke);
  c.drawLine(const Offset(0.08, 0.48), const Offset(0.36, 0.48), fStroke);
  c.drawLine(const Offset(0.92, 0.48), const Offset(0.64, 0.48), fStroke);
  c.drawLine(const Offset(0.36, 0.48), const Offset(0.50, 0.88), fStroke);
  c.drawLine(const Offset(0.64, 0.48), const Offset(0.50, 0.88), fStroke);

  // Top highlight facet
  final hFacet = _poly(const [
    Offset(0.36, 0.32),
    Offset(0.50, 0.32),
    Offset(0.44, 0.46),
  ]);
  c.drawPath(hFacet, _fill(const Color(0xCCFFFFFF)));
}

void _card(Canvas c, Color t) {
  final cardRect = RRect.fromRectAndRadius(
    const Rect.fromLTRB(0.22, 0.16, 0.78, 0.84),
    const Radius.circular(0.08),
  );
  _softFill(c, Path()..addRRect(cardRect), t, 0.03);
  c.drawRRect(cardRect, _stroke(const Color(0xDDFFFFFF), 0.03));

  // Inner portrait frame & silhouette
  c.drawCircle(const Offset(0.50, 0.42), 0.14, _fill(const Color(0x44FFFFFF)));
  c.drawCircle(const Offset(0.50, 0.38), 0.07, _fill(const Color(0xEEFFFFFF)));
  final shoulders = Path()
    ..moveTo(0.38, 0.52)
    ..quadraticBezierTo(0.50, 0.46, 0.62, 0.52)
    ..lineTo(0.62, 0.55)
    ..lineTo(0.38, 0.55)
    ..close();
  c.drawPath(shoulders, _fill(const Color(0xEEFFFFFF)));
}
