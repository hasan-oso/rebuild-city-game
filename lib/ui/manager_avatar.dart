import 'package:flutter/material.dart';

import '../art/palette.dart';
import 'avatar_life.dart';

/// Skin tones (index = avatar.skin, 6 of them) and outfit colours (index = avatar.color, 7 of them).
const List<Color> kSkinTones = [
  Color(0xFFFFDDBF),
  Color(0xFFF5C9A0),
  Color(0xFFE3A978),
  Color(0xFFC98B5B),
  Color(0xFF9A6240),
  Color(0xFF6B4226),
];

const List<Color> kOutfitColors = [
  Color(0xFFF0523D),
  Color(0xFF3B82F6),
  Color(0xFF16C2B0),
  Color(0xFFFFC93C),
  Color(0xFF8B5CF6),
  Color(0xFFFF6FA8),
  Color(0xFFFF9A2E),
];

const List<Color> _hairColors = [
  Color(0xFF2B2140),
  Color(0xFF5A3825),
  Color(0xFF8B4A1E),
  Color(0xFF1B1B1B),
  Color(0xFFB0651F),
  Color(0xFF7B7B86),
];

const Color _white = Color(0xFFFFFFFF);
const Color _cream = Color(0xFFFFF6E5);

class AvatarSpec {
  const AvatarSpec({
    required this.head,
    required this.hair,
    required this.hat,
    required this.outfit,
    required this.skin,
    required this.gender,
    required this.color,
  });

  final String head;
  final String hair;
  final String hat;
  final String outfit;
  final int skin;
  final String gender;
  final int color;

  factory AvatarSpec.fromJson(Map<String, dynamic> j) => AvatarSpec(
        head: j['head']?.toString() ?? 'round',
        hair: j['hair']?.toString() ?? 'short',
        hat: j['hat']?.toString() ?? 'none',
        outfit: j['outfit']?.toString() ?? 'suit',
        skin: (j['skin'] as num?)?.toInt() ?? 0,
        gender: j['gender']?.toString() ?? 'm',
        color: (j['color'] as num?)?.toInt() ?? 0,
      );
}

/// A round vector portrait of a manager.
class ManagerAvatar extends StatelessWidget {
  const ManagerAvatar({
    super.key,
    required this.spec,
    this.size = 56,
    this.found = true,
    this.lively = false,
  });

  final AvatarSpec? spec;
  final double size;
  final bool found;

  /// Round 9: the portrait gives one small nod when it appears (a manager being picked or seated), then rests.
  final bool lively;

  @override
  Widget build(BuildContext context) {
    final pic = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _AvatarPainter(found ? spec : null)),
    );
    return lively && found ? AvatarLife(badge: false, child: pic) : pic;
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.spec);

  final AvatarSpec? spec;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w / 2, w / 2);
    final clip = Path()..addOval(Rect.fromCircle(center: c, radius: w / 2));
    final spec = this.spec;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..color = spec == null ? const Color(0xFFB0B7C6) : Pal.ink;

    if (spec == null) {
      _shadow(canvas, size, clip, outline);
      return;
    }

    final outfit = kOutfitColors[spec.color % kOutfitColors.length];
    final skin = kSkinTones[spec.skin % kSkinTones.length];
    final hair = _hairColors[(spec.skin + spec.hair.length) % _hairColors.length];

    canvas.save();
    canvas.clipPath(clip);
    // Backdrop
    canvas.drawRect(Offset.zero & size, Paint()..color = Color.lerp(outfit, _cream, 0.72)!);

    // Hair behind head
    final behind = Paint()..color = hair;
    switch (spec.hair) {
      case 'long':
      case 'wavy':
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, w * 0.22, w * 0.52, w * 0.5), Radius.circular(w * 0.2)),
          behind,
        );
      case 'ponytail':
        canvas.drawOval(Rect.fromLTWH(w * 0.66, w * 0.36, w * 0.2, w * 0.32), behind);
      case 'bun':
        canvas.drawCircle(Offset(w * 0.5, w * 0.13), w * 0.11, behind);
    }

    // Body / Outfit
    final body = Path()
      ..moveTo(w * 0.1, w * 1.02)
      ..quadraticBezierTo(w * 0.12, w * 0.7, w * 0.5, w * 0.68)
      ..quadraticBezierTo(w * 0.88, w * 0.7, w * 0.9, w * 1.02)
      ..close();
    canvas.drawPath(body, Paint()..color = outfit);

    switch (spec.outfit) {
      case 'apron':
      case 'lab_coat':
      case 'scrubs':
        final bib = Path()
          ..moveTo(w * 0.3, w * 1.02)
          ..lineTo(w * 0.34, w * 0.74)
          ..lineTo(w * 0.66, w * 0.74)
          ..lineTo(w * 0.7, w * 1.02)
          ..close();
        canvas.drawPath(bib, Paint()..color = spec.outfit == 'scrubs' ? const Color(0xFF9FE3DB) : _white);
      case 'suit':
      case 'blazer':
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.42, w * 0.7)
            ..lineTo(w * 0.5, w * 0.86)
            ..lineTo(w * 0.58, w * 0.7)
            ..close(),
          Paint()..color = _white,
        );
        canvas.drawRect(Rect.fromLTWH(w * 0.485, w * 0.76, w * 0.03, w * 0.2), Paint()..color = Pal.red);
      case 'overalls':
        canvas.drawRect(Rect.fromLTWH(w * 0.3, w * 0.72, w * 0.06, w * 0.3), Paint()..color = Pal.purpleDark);
        canvas.drawRect(Rect.fromLTWH(w * 0.64, w * 0.72, w * 0.06, w * 0.3), Paint()..color = Pal.purpleDark);
      case 'vest':
      case 'uniform':
      case 'jacket':
        canvas.drawRect(Rect.fromLTWH(w * 0.485, w * 0.72, w * 0.03, w * 0.3), Paint()..color = Pal.ink);
    }

    // Neck and head
    canvas.drawRect(Rect.fromLTWH(w * 0.44, w * 0.58, w * 0.12, w * 0.14), Paint()..color = skin);
    final headRect = switch (spec.head) {
      'oval' => Rect.fromLTWH(w * 0.29, w * 0.22, w * 0.42, w * 0.48),
      'square' => Rect.fromLTWH(w * 0.28, w * 0.24, w * 0.44, w * 0.44),
      _ => Rect.fromLTWH(w * 0.28, w * 0.23, w * 0.44, w * 0.45),
    };
    final headRRect = switch (spec.head) {
      'oval' => RRect.fromRectAndRadius(headRect, Radius.circular(w * 0.21)),
      'square' => RRect.fromRectAndRadius(headRect, Radius.circular(w * 0.09)),
      _ => RRect.fromRectAndRadius(headRect, Radius.circular(w * 0.16)),
    };
    canvas.drawRRect(headRRect, Paint()..color = skin);

    // Face features: eyes, smile, blush
    final eyesY = headRect.top + headRect.height * 0.48;
    canvas.drawCircle(Offset(w * 0.42, eyesY), w * 0.032, Paint()..color = Pal.ink);
    canvas.drawCircle(Offset(w * 0.58, eyesY), w * 0.032, Paint()..color = Pal.ink);
    // Eye shine
    canvas.drawCircle(Offset(w * 0.41, eyesY - w * 0.01), w * 0.01, Paint()..color = _white);
    canvas.drawCircle(Offset(w * 0.57, eyesY - w * 0.01), w * 0.01, Paint()..color = _white);

    // Smile
    final smile = Path()
      ..moveTo(w * 0.44, eyesY + w * 0.1)
      ..quadraticBezierTo(w * 0.5, eyesY + w * 0.16, w * 0.56, eyesY + w * 0.1);
    canvas.drawPath(
      smile,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round
        ..color = Pal.ink,
    );

    // Blush
    final blush = Paint()..color = const Color(0x33FF6F7D);
    canvas.drawCircle(Offset(w * 0.36, eyesY + w * 0.06), w * 0.04, blush);
    canvas.drawCircle(Offset(w * 0.64, eyesY + w * 0.06), w * 0.04, blush);

    // Hair on top
    final top = Paint()..color = hair;
    final capRect = Rect.fromLTWH(headRect.left - w * 0.02, headRect.top - w * 0.04, headRect.width + w * 0.04, headRect.height * 0.45);
    switch (spec.hair) {
      case 'short':
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            capRect,
            topLeft: Radius.circular(w * 0.18),
            topRight: Radius.circular(w * 0.18),
            bottomLeft: Radius.circular(w * 0.04),
            bottomRight: Radius.circular(w * 0.04),
          ),
          top,
        );
      case 'wavy':
      case 'long':
      case 'ponytail':
      case 'bun':
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            capRect,
            topLeft: Radius.circular(w * 0.18),
            topRight: Radius.circular(w * 0.18),
            bottomLeft: Radius.circular(w * 0.04),
            bottomRight: Radius.circular(w * 0.04),
          ),
          top,
        );
      case 'curly':
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(headRect.left + headRect.width * (i / 4), headRect.top + w * 0.02), w * 0.075, top);
        }
      case 'buzz':
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            capRect.deflate(w * 0.015),
            topLeft: Radius.circular(w * 0.16),
            topRight: Radius.circular(w * 0.16),
          ),
          top,
        );
      case 'bald':
        break;
    }

    _hat(canvas, w, spec.hat, headRect, outfit);
    canvas.restore();
    canvas.drawCircle(c, w / 2 - outline.strokeWidth / 2, outline);
  }

  void _hat(Canvas canvas, double w, String hat, Rect head, Color outfit) {
    final top = head.top;
    switch (hat) {
      case 'chef':
        final p = Paint()..color = _white;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(head.left, top - w * 0.1, head.width, w * 0.1), Radius.circular(w * 0.03)), p);
        canvas.drawCircle(Offset(head.center.dx - w * 0.1, top - w * 0.12), w * 0.09, p);
        canvas.drawCircle(Offset(head.center.dx + w * 0.1, top - w * 0.12), w * 0.09, p);
        canvas.drawCircle(Offset(head.center.dx, top - w * 0.17), w * 0.1, p);
      case 'cap':
        final p = Paint()..color = outfit;
        canvas.drawArc(Rect.fromLTWH(head.left, top - w * 0.1, head.width, w * 0.26), 3.14159, 3.14159, true, p);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(head.center.dx, top + w * 0.02, head.width * 0.75, w * 0.04), Radius.circular(w * 0.02)), p);
      case 'hardhat':
        final p = Paint()..color = Pal.gold;
        canvas.drawArc(Rect.fromLTWH(head.left - w * 0.01, top - w * 0.12, head.width + w * 0.02, w * 0.3), 3.14159, 3.14159, true, p);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(head.left - w * 0.05, top + w * 0.02, head.width + w * 0.1, w * 0.04), Radius.circular(w * 0.02)), p);
      case 'helmet':
        final p = Paint()..color = const Color(0xFF475569);
        canvas.drawArc(Rect.fromLTWH(head.left - w * 0.02, top - w * 0.12, head.width + w * 0.04, w * 0.32), 3.14159, 3.14159, true, p);
        canvas.drawRect(Rect.fromLTWH(head.center.dx - w * 0.02, top - w * 0.1, w * 0.04, w * 0.1), Paint()..color = const Color(0xFFCBD5E1));
      case 'beret':
        final p = Paint()..color = outfit;
        canvas.drawOval(Rect.fromLTWH(head.left - w * 0.03, top - w * 0.08, head.width + w * 0.1, w * 0.14), p);
        canvas.drawCircle(Offset(head.center.dx + w * 0.02, top - w * 0.09), w * 0.02, p);
      case 'visor':
        final p = Paint()..color = outfit;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(head.left - w * 0.01, top + w * 0.02, head.width + w * 0.02, w * 0.05), Radius.circular(w * 0.02)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(head.left - w * 0.05, top + w * 0.05, head.width + w * 0.1, w * 0.03), Radius.circular(w * 0.015)), p);
      case 'straw':
        final p = Paint()..color = const Color(0xFFF2D27A);
        canvas.drawOval(Rect.fromLTWH(head.left - w * 0.12, top - w * 0.02, head.width + w * 0.24, w * 0.12), p);
        canvas.drawArc(Rect.fromLTWH(head.left + w * 0.02, top - w * 0.1, head.width - w * 0.04, w * 0.22), 3.14159, 3.14159, true, p);
        canvas.drawRect(Rect.fromLTWH(head.left + w * 0.02, top + w * 0.01, head.width - w * 0.04, w * 0.03), Paint()..color = outfit);
      case 'headset':
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.035
          ..color = Pal.ink;
        canvas.drawArc(Rect.fromLTWH(head.left - w * 0.02, top - w * 0.04, head.width + w * 0.04, head.height * 0.9), 3.3, 2.6, false, p);
        canvas.drawCircle(Offset(head.left - w * 0.01, head.center.dy), w * 0.04, Paint()..color = Pal.ink);
        canvas.drawCircle(Offset(head.right + w * 0.01, head.center.dy), w * 0.04, Paint()..color = Pal.ink);
    }
  }

  void _shadow(Canvas canvas, Size size, Path clip, Paint outline) {
    final w = size.width;
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFD7DBE6));
    final dark = Paint()..color = const Color(0xFF8D95AA);
    final body = Path()
      ..moveTo(w * 0.1, w * 1.02)
      ..quadraticBezierTo(w * 0.12, w * 0.7, w * 0.5, w * 0.68)
      ..quadraticBezierTo(w * 0.88, w * 0.7, w * 0.9, w * 1.02)
      ..close();
    canvas.drawPath(body, dark);
    canvas.drawCircle(Offset(w * 0.5, w * 0.4), w * 0.2, dark);
    // Question mark
    final qp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    qp.paint(canvas, Offset((w - qp.width) / 2, (w - qp.height) / 2));
    canvas.restore();
    canvas.drawCircle(Offset(w / 2, w / 2), w / 2 - outline.strokeWidth / 2, outline);
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.spec != spec;
}
