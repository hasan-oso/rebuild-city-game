import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Icons drawn in code for the three Mayor-board tabs that used to share one star.
enum HubTabGlyph { region, challenges, landmarks, calendar, rank }

class HubTabIcon extends StatelessWidget {
  const HubTabIcon(this.glyph, {super.key, this.size = 24});
  final HubTabGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: HubTabIconPainter(glyph)));
}

class HubTabIconPainter extends CustomPainter {
  const HubTabIconPainter(this.glyph);
  final HubTabGlyph glyph;

  static const _ink = Color(0xFF3B2A1A);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    Offset p(double x, double y) => Offset(x * u, y * u);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * u
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    Paint fill(Color c) => Paint()..color = c;
    void shape(Path path, Color c) {
      canvas.drawPath(path, fill(c));
      canvas.drawPath(path, stroke);
    }

    switch (glyph) {
      case HubTabGlyph.region:
        // folded map with a pin
        final map = Path()
          ..moveTo(2 * u, 6 * u)
          ..lineTo(8 * u, 4 * u)
          ..lineTo(16 * u, 6.5 * u)
          ..lineTo(22 * u, 4.5 * u)
          ..lineTo(22 * u, 19 * u)
          ..lineTo(16 * u, 21 * u)
          ..lineTo(8 * u, 18.5 * u)
          ..lineTo(2 * u, 20.5 * u)
          ..close();
        shape(map, const Color(0xFFF3E3B0));
        canvas.drawLine(p(8, 4), p(8, 18.5), stroke..strokeWidth = 1.2 * u);
        canvas.drawLine(p(16, 6.5), p(16, 21), stroke);
        stroke.strokeWidth = 1.8 * u;
        final pin = Path()
          ..moveTo(12 * u, 17 * u)
          ..cubicTo(7.5 * u, 11.5 * u, 8 * u, 5 * u, 12 * u, 5 * u)
          ..cubicTo(16 * u, 5 * u, 16.5 * u, 11.5 * u, 12 * u, 17 * u)
          ..close();
        shape(pin, const Color(0xFFE5483B));
        canvas.drawCircle(p(12, 9.8), 1.7 * u, fill(Colors.white));
      case HubTabGlyph.challenges:
        // target with an arrow
        canvas.drawCircle(p(11, 13), 9 * u, fill(Colors.white));
        canvas.drawCircle(p(11, 13), 9 * u, stroke);
        canvas.drawCircle(p(11, 13), 5.8 * u, fill(const Color(0xFFE5483B)));
        canvas.drawCircle(p(11, 13), 5.8 * u, stroke..strokeWidth = 1.2 * u);
        canvas.drawCircle(p(11, 13), 2.6 * u, fill(Colors.white));
        canvas.drawCircle(p(11, 13), 2.6 * u, stroke);
        stroke.strokeWidth = 1.8 * u;
        canvas.drawLine(p(11, 13), p(20.5, 3.5), stroke);
        final fletch = Path()
          ..moveTo(17.5 * u, 3 * u)
          ..lineTo(21 * u, 3 * u)
          ..lineTo(21 * u, 6.5 * u);
        canvas.drawPath(fletch, stroke);
      case HubTabGlyph.landmarks:
        // monument: pediment, columns, base
        final roof = Path()
          ..moveTo(2 * u, 9 * u)
          ..lineTo(12 * u, 2.5 * u)
          ..lineTo(22 * u, 9 * u)
          ..close();
        shape(roof, const Color(0xFFFFB300));
        for (final x in [5.0, 10.0, 15.0]) {
          shape(Path()..addRect(Rect.fromLTWH(x * u, 10.5 * u, 4 * u, 8 * u)), const Color(0xFFF3E3B0));
        }
        shape(Path()..addRect(Rect.fromLTWH(2 * u, 18.5 * u, 20 * u, 3.5 * u)), const Color(0xFFC9B58A));
      case HubTabGlyph.calendar:
        // a page of a calendar: red header with two rings, a grid of days with a tick
        shape(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3 * u, 5 * u, 18 * u, 16 * u), Radius.circular(2.5 * u))), Colors.white);
        shape(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3 * u, 5 * u, 18 * u, 5 * u), Radius.circular(2.5 * u))), const Color(0xFFE5483B));
        canvas.drawLine(p(8, 3), p(8, 7), stroke);
        canvas.drawLine(p(16, 3), p(16, 7), stroke);
        for (final x in [7.0, 12.0, 17.0]) {
          canvas.drawCircle(p(x, 14), 1.1 * u, fill(_ink));
        }
        final tick = Path()
          ..moveTo(8.5 * u, 18 * u)
          ..lineTo(11 * u, 19.6 * u)
          ..lineTo(16 * u, 16.8 * u);
        canvas.drawPath(tick, stroke..color = const Color(0xFF2F8A47));
        stroke.color = _ink;
      case HubTabGlyph.rank:
        // a medal on a ribbon
        final ribbon = Path()
          ..moveTo(7 * u, 2.5 * u)
          ..lineTo(12 * u, 11 * u)
          ..lineTo(17 * u, 2.5 * u)
          ..lineTo(14.2 * u, 2.5 * u)
          ..lineTo(12 * u, 6.5 * u)
          ..lineTo(9.8 * u, 2.5 * u)
          ..close();
        shape(ribbon, const Color(0xFF4A78C2));
        canvas.drawCircle(p(12, 15), 6.5 * u, fill(const Color(0xFFFFC107)));
        canvas.drawCircle(p(12, 15), 6.5 * u, stroke);
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final r = (i.isEven ? 3.4 : 1.5) * u;
          final a = -1.5708 + i * 0.6283;
          final pt = Offset(12 * u + r * math.cos(a), 15 * u + r * math.sin(a));
          i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        canvas.drawPath(star, fill(Colors.white));
    }
  }

  @override
  bool shouldRepaint(covariant HubTabIconPainter o) => o.glyph != glyph;
}
