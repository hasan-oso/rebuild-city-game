import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart' show WheelSlot;
import 'chunky.dart';
import 'widgets.dart';

enum PrizeKind { coins, gems, boost }

PrizeKind prizeKindOf(WheelSlot s) {
  if (s.coinsIncomeSec > 0) return PrizeKind.coins;
  if (s.gems > 0) return PrizeKind.gems;
  return PrizeKind.boost;
}

({Color face, Color band}) prizeColors(PrizeKind k) => switch (k) {
      PrizeKind.coins => (face: const Color(0xFFFFC93C), band: const Color(0xFFE0A100)),
      PrizeKind.gems => (face: const Color(0xFF38BDF8), band: const Color(0xFF0284C7)),
      PrizeKind.boost => (face: const Color(0xFF4ADE80), band: const Color(0xFF16A34A)),
    };

double sectorCenter(int index, int count) => count <= 0 ? 0 : index * 2 * math.pi / count;

double restAngleOf(int index, int count) =>
    count <= 0 ? 0 : (2 * math.pi - sectorCenter(index, count)) % (2 * math.pi);

class WheelPainter extends CustomPainter {
  WheelPainter(this.slots, {this.studs = true});

  final List<WheelSlot> slots;
  final bool studs;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);
    final n = slots.isEmpty ? 8 : slots.length;
    final sweep = 2 * math.pi / n;
    final rim = r * 0.07;
    final face = Rect.fromCircle(center: c, radius: r - rim);
    final bandRect = Rect.fromCircle(center: c, radius: (r - rim) * 0.86);

    // Dark rim and cream ring
    canvas.drawCircle(c, r, Paint()..color = Pal.ink);
    canvas.drawCircle(c, r - rim * 0.5, Paint()..color = Pal.cream);

    for (var i = 0; i < n; i++) {
      final kind = slots.isEmpty ? PrizeKind.values[i % PrizeKind.values.length] : prizeKindOf(slots[i]);
      final colors = prizeColors(kind);
      final start = -math.pi / 2 + i * sweep - sweep / 2;
      canvas.drawArc(face, start, sweep, true, Paint()..color = colors.band);
      canvas.drawArc(bandRect, start, sweep, true, Paint()..color = colors.face);
    }

    // Dividers
    final divider = Paint()
      ..color = Pal.cream
      ..strokeWidth = math.max(2, r * 0.02)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * sweep - sweep / 2;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * (r - rim), divider);
    }
    canvas.drawCircle(
      c,
      r - rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Pal.ink
        ..strokeWidth = math.max(1.5, r * 0.015),
    );

    if (studs) {
      for (var i = 0; i < n; i++) {
        final a = -math.pi / 2 + i * sweep - sweep / 2;
        final p = c + Offset(math.cos(a), math.sin(a)) * (r - rim * 0.5);
        canvas.drawCircle(p, rim * 0.35, Paint()..color = Pal.gold);
        canvas.drawCircle(p, rim * 0.18, Paint()..color = Pal.goldLight);
      }
    }

    // Center Hub
    final hub = r * 0.18;
    canvas.drawCircle(c, hub + 2, Paint()..color = Pal.ink);
    canvas.drawCircle(c, hub, Paint()..color = Pal.gold);
    canvas.drawCircle(c, hub * 0.55, Paint()..color = Pal.goldLight);
  }

  @override
  bool shouldRepaint(WheelPainter old) => old.studs != studs || !_same(old.slots, slots);

  static bool _same(List<WheelSlot> a, List<WheelSlot> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }
}

class WheelPointer extends StatelessWidget {
  const WheelPointer({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * 1.15), painter: _PointerPainter());
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.1, h * 0.08)
      ..lineTo(w * 0.9, h * 0.08)
      ..lineTo(w * 0.5, h * 0.96)
      ..close();
    canvas.drawPath(path, Paint()..color = Pal.red);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 3
        ..color = Pal.ink,
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.32), w * 0.12, Paint()..color = Pal.goldLight);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}

class WheelGlyph extends StatelessWidget {
  const WheelGlyph({super.key, this.size = 44, this.slots = const <WheelSlot>[]});

  final double size;
  final List<WheelSlot> slots;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: WheelPainter(slots, studs: false));
}

class WheelDisc extends StatelessWidget {
  const WheelDisc({
    super.key,
    required this.slots,
    required this.size,
    this.angle = 0,
  });

  final List<WheelSlot> slots;
  final double size;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final n = slots.length;
    final r = size / 2;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: WheelPainter(slots))),
          for (var i = 0; i < n; i++)
            Positioned.fill(
              child: Transform.rotate(
                angle: sectorCenter(i, n),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(top: r * 0.22),
                    child: Transform.rotate(
                      angle: -(sectorCenter(i, n) + angle),
                      child: _WheelSlotPrize(slot: slots[i], scale: size / 280),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WheelSlotPrize extends StatelessWidget {
  const _WheelSlotPrize({required this.slot, required this.scale});

  final WheelSlot slot;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final iconSize = 28 * scale;
    final kind = prizeKindOf(slot);

    switch (kind) {
      case PrizeKind.coins:
        final count = slot.coinsIncomeSec >= 2700 ? '45m' : (slot.coinsIncomeSec >= 900 ? '15m' : '5m');
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameIconView(GameIcon.coin, size: iconSize),
            OutlinedText(count, size: 11 * scale),
          ],
        );
      case PrizeKind.gems:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameIconView(GameIcon.gem, size: iconSize, tint: const Color(0xFF38BDF8)),
            OutlinedText('+${slot.gems}', size: 11 * scale),
          ],
        );
      case PrizeKind.boost:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameIconView(GameIcon.clock, size: iconSize, tint: Pal.goldLight),
            OutlinedText('×2', size: 11 * scale),
          ],
        );
    }
  }
}
