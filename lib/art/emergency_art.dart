// Small cartoon glyphs of the emergency system (incidents, crews, preparation options), drawn from shapes so they
// need no image and no icon font. Everything is drawn in a unit square scaled to [size].
import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// Colour of an incident kind / crew kind (`fire | leak | blackout | sickness`, `fire | repair | medical | general`).
Color emergencyColor(String kind) => switch (kind) {
      'fire' => const Color(0xFFE8501E),
      'leak' || 'repair' => const Color(0xFF2E8BE6),
      'blackout' => const Color(0xFFF2B81C),
      'sickness' || 'medical' => const Color(0xFF3DAA5C),
      'barrier' => const Color(0xFF8D6E63),
      'generator' => const Color(0xFFF2B81C),
      'crew' || 'general' => const Color(0xFF7E57C2),
      'shelter' => const Color(0xFF26A69A),
      _ => const Color(0xFF9E9E9E),
    };

/// Draws the glyph of [kind] centred in [size] with [color] on top of nothing (the caller draws the badge).
void paintEmergencyGlyph(Canvas c, Size size, String kind, {Color color = const Color(0xFFFFFFFF)}) {
  final w = size.width, h = size.height;
  Offset p(double x, double y) => Offset(x * w, y * h);
  final fill = Paint()..color = color;
  switch (kind) {
    case 'fire':
      final path = Path()
        ..moveTo(.5 * w, .06 * h)
        ..cubicTo(.88 * w, .38 * h, .86 * w, .62 * h, .72 * w, .8 * h)
        ..cubicTo(.62 * w, .93 * h, .38 * w, .93 * h, .28 * w, .8 * h)
        ..cubicTo(.14 * w, .62 * h, .24 * w, .44 * h, .4 * w, .28 * h)
        ..cubicTo(.42 * w, .44 * h, .5 * w, .46 * h, .5 * w, .06 * h)
        ..close();
      c.drawPath(path, fill);
    case 'leak':
      final path = Path()
        ..moveTo(.5 * w, .08 * h)
        ..cubicTo(.8 * w, .45 * h, .84 * w, .62 * h, .74 * w, .77 * h)
        ..cubicTo(.64 * w, .92 * h, .36 * w, .92 * h, .26 * w, .77 * h)
        ..cubicTo(.16 * w, .62 * h, .2 * w, .45 * h, .5 * w, .08 * h)
        ..close();
      c.drawPath(path, fill);
    case 'blackout':
      final path = Path()
        ..moveTo(p(.6, .04).dx, p(.6, .04).dy)
        ..lineTo(p(.24, .56).dx, p(.24, .56).dy)
        ..lineTo(p(.47, .56).dx, p(.47, .56).dy)
        ..lineTo(p(.38, .96).dx, p(.38, .96).dy)
        ..lineTo(p(.78, .38).dx, p(.78, .38).dy)
        ..lineTo(p(.54, .38).dx, p(.54, .38).dy)
        ..close();
      c.drawPath(path, fill);
    case 'sickness':
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(.4 * w, .12 * h, .2 * w, .76 * h), Radius.circular(.07 * w)), fill);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(.12 * w, .4 * h, .76 * w, .2 * h), Radius.circular(.07 * w)), fill);
    case 'barrier':
      for (final r in [Rect.fromLTWH(.08 * w, .6 * h, .38 * w, .26 * h), Rect.fromLTWH(.54 * w, .6 * h, .38 * w, .26 * h), Rect.fromLTWH(.3 * w, .32 * h, .4 * w, .26 * h)]) {
        c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(.12 * w)), fill);
      }
    case 'generator':
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(.1 * w, .22 * h, .8 * w, .62 * h), Radius.circular(.1 * w)), fill);
      final bolt = Path()
        ..moveTo(.54 * w, .28 * h)
        ..lineTo(.34 * w, .56 * h)
        ..lineTo(.48 * w, .56 * h)
        ..lineTo(.42 * w, .8 * h)
        ..lineTo(.68 * w, .5 * h)
        ..lineTo(.54 * w, .5 * h)
        ..close();
      c.drawPath(bolt, Paint()..color = const Color(0xFF5A4300));
    case 'shelter':
      final roof = Path()
        ..moveTo(.5 * w, .1 * h)
        ..lineTo(.94 * w, .5 * h)
        ..lineTo(.06 * w, .5 * h)
        ..close();
      c.drawPath(roof, fill);
      c.drawRect(Rect.fromLTWH(.18 * w, .5 * h, .64 * w, .38 * h), fill);
    default:
      // a crew: a little truck
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(.04 * w, .3 * h, .56 * w, .4 * h), Radius.circular(.06 * w)), fill);
      final cab = Path()
        ..moveTo(.62 * w, .4 * h)
        ..lineTo(.8 * w, .4 * h)
        ..lineTo(.96 * w, .56 * h)
        ..lineTo(.96 * w, .7 * h)
        ..lineTo(.62 * w, .7 * h)
        ..close();
      c.drawPath(cab, fill);
      final wheel = Paint()..color = const Color(0xFF263238);
      c.drawCircle(p(.26, .74), .11 * w, wheel);
      c.drawCircle(p(.78, .74), .11 * w, wheel);
  }
}

/// A round badge (white ring, coloured disc) with the glyph of [kind] in it, [ratio] 0..1 = the arc of a timer ring
/// around it (1 = full), [dim] greys it out (a crew on its way).
void paintEmergencyBadge(Canvas c, double diameter, String kind, {double ratio = 1, bool dim = false, bool ring = true}) {
  final r = diameter / 2;
  final col = dim ? const Color(0xFF90A4AE) : emergencyColor(kind);
  c.drawCircle(Offset(0, 2), r, Paint()..color = const Color(0x33000000));
  c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFFFFFFFF));
  c.drawCircle(Offset.zero, r - 3, Paint()..color = col);
  c.save();
  final g = (r - 3) * 1.25;
  c.translate(-g / 2, -g / 2);
  paintEmergencyGlyph(c, Size(g, g), kind);
  c.restore();
  if (ring) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: r + 2.5);
    c.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * ratio.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = ratio < 0.3 ? const Color(0xFFD32F2F) : const Color(0xFF263238),
    );
  }
}

/// Paints [paintEmergencyBadge] into a widget-sized canvas (used by the HUD pieces).
class EmergencyBadgePainter extends CustomPainter {
  const EmergencyBadgePainter(this.kind, {this.ratio = 1, this.dim = false, this.ring = true});
  final String kind;
  final double ratio;
  final bool dim, ring;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    paintEmergencyBadge(canvas, math.min(size.width, size.height) - (ring ? 6 : 0), kind, ratio: ratio, dim: dim, ring: ring);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EmergencyBadgePainter o) => o.kind != kind || o.ratio != ratio || o.dim != dim || o.ring != ring;
}

