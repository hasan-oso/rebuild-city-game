import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';

/// A painted monument for a landmark: a plaza with a glowing halo and a building that rises with every finished stage.
/// Drawn in code (no new sprites): the shape varies by landmark, the halo colour is the landmark's own.
class LandmarkEmblem extends StatelessWidget {
  const LandmarkEmblem({super.key, required this.id, required this.halo, required this.stagesDone, required this.stages, this.building = false, this.size = 64});
  final String id;
  final Color halo;
  final int stagesDone;
  final int stages;
  final bool building;
  final double size;

  /// `RRGGBB` of landmarks.json to a colour.
  static Color haloColor(String hex) => Color(0xFF000000 | (int.tryParse(hex, radix: 16) ?? 0xF2C94C));

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _EmblemPainter(id, halo, stagesDone, stages, building)),
      );
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter(this.id, this.halo, this.done, this.stages, this.building);
  final String id;
  final Color halo;
  final int done, stages;
  final bool building;

  int get _shape => id.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0xFFFF) % 6;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ground = h * 0.86;
    final frac = stages == 0 ? 0.0 : (done / stages).clamp(0.0, 1.0);
    // halo: only once something stands
    if (done > 0) {
      canvas.drawCircle(
        Offset(w / 2, h * 0.5),
        w * 0.46,
        Paint()..shader = RadialGradient(colors: [halo.withValues(alpha: 0.55), halo.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(w / 2, h * 0.5), radius: w * 0.46)),
      );
    }
    // plaza
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, ground), width: w * 0.9, height: h * 0.16), Paint()..color = Pal.pavement);
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, ground), width: w * 0.9, height: h * 0.16), Paint()..color = Pal.curb..style = PaintingStyle.stroke..strokeWidth = 1.5);
    final line = Paint()..color = Pal.ink..style = PaintingStyle.stroke..strokeWidth = 2..strokeJoin = StrokeJoin.round;
    final stone = Paint()..color = done == 0 ? const Color(0xFFD9D4C8) : Pal.plaster;
    final roof = Paint()..color = done == 0 ? const Color(0xFFBDB8AE) : halo;
    // scaffold marks while building or not finished
    final bodyH = (h * 0.62) * (0.25 + 0.75 * frac);
    final bw = w * 0.34;
    final x = w / 2;
    final top = ground - bodyH;
    switch (_shape) {
      case 0: // tower with a pointed roof
        final body = Rect.fromLTRB(x - bw / 2, top, x + bw / 2, ground);
        canvas.drawRect(body, stone);
        canvas.drawRect(body, line);
        final r = Path()..moveTo(x - bw * 0.65, top)..lineTo(x, top - h * 0.18)..lineTo(x + bw * 0.65, top)..close();
        canvas.drawPath(r, roof);
        canvas.drawPath(r, line);
      case 1: // dome hall
        final body = Rect.fromLTRB(x - bw * 0.9, ground - bodyH * 0.55, x + bw * 0.9, ground);
        canvas.drawRect(body, stone);
        canvas.drawRect(body, line);
        final dome = Rect.fromCenter(center: Offset(x, body.top), width: bw * 1.5, height: bodyH * 0.8);
        canvas.drawArc(dome, math.pi, math.pi, true, roof);
        canvas.drawArc(dome, math.pi, math.pi, true, line);
      case 2: // arch
        final l = Rect.fromLTRB(x - bw, top, x - bw * 0.45, ground);
        final r = Rect.fromLTRB(x + bw * 0.45, top, x + bw, ground);
        canvas.drawRect(l, stone);
        canvas.drawRect(r, stone);
        canvas.drawRect(l, line);
        canvas.drawRect(r, line);
        final arc = Rect.fromLTRB(x - bw, top - bodyH * 0.18, x + bw, top + bodyH * 0.3);
        canvas.drawArc(arc, math.pi, math.pi, false, Paint()..color = halo..style = PaintingStyle.stroke..strokeWidth = 7);
        canvas.drawArc(arc, math.pi, math.pi, false, line);
      case 3: // spire with a ring
        canvas.drawRect(Rect.fromLTRB(x - bw * 0.25, top, x + bw * 0.25, ground), stone);
        canvas.drawRect(Rect.fromLTRB(x - bw * 0.25, top, x + bw * 0.25, ground), line);
        canvas.drawCircle(Offset(x, top), bw * 0.4, Paint()..color = halo..style = PaintingStyle.stroke..strokeWidth = 4);
        canvas.drawCircle(Offset(x, top), bw * 0.4, line..strokeWidth = 1.5);
      case 4: // wide hall with columns
        final body = Rect.fromLTRB(x - bw * 1.1, ground - bodyH * 0.6, x + bw * 1.1, ground);
        canvas.drawRect(body, stone);
        canvas.drawRect(body, line);
        for (var i = 0; i < 4; i++) {
          final cx = body.left + body.width * (0.15 + 0.23 * i);
          canvas.drawLine(Offset(cx, body.top + 3), Offset(cx, ground - 2), Paint()..color = Pal.curb..strokeWidth = 3);
        }
        final r = Path()..moveTo(body.left - 3, body.top)..lineTo(x, body.top - h * 0.14)..lineTo(body.right + 3, body.top)..close();
        canvas.drawPath(r, roof);
        canvas.drawPath(r, line);
      default: // stacked terraces
        for (var i = 0; i < 3; i++) {
          final sw = bw * (1.9 - i * 0.55);
          final sh = bodyH / 3;
          final y = ground - sh * (i + 1);
          if (y < ground - bodyH - 1) continue;
          final b = Rect.fromLTRB(x - sw / 2, y, x + sw / 2, y + sh);
          canvas.drawRect(b, i == 2 ? roof : stone);
          canvas.drawRect(b, line);
        }
    }
    if (building) {
      // a small crane hook: construction in progress
      final p = Paint()..color = Pal.danger..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(w * 0.84, ground), Offset(w * 0.84, h * 0.18), p);
      canvas.drawLine(Offset(w * 0.84, h * 0.18), Offset(w * 0.56, h * 0.18), p);
      canvas.drawLine(Offset(w * 0.6, h * 0.18), Offset(w * 0.6, h * 0.3), p);
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter o) => o.done != done || o.stages != stages || o.building != building || o.id != id || o.halo != halo;
}
