import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/city.dart' show kSpriteBase;
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'design.dart';
import 'widgets.dart';

// Shared pieces of the city dialogs (hub, build menu, parcel sheet, land): the same chunky look as the trophies.

/// Ring colour of the mood 0 (furious) .. 4 (delighted).
const List<Color> kMoodColors = [
  Color(0xFFE53935),
  Color(0xFFF4813A),
  Color(0xFFF2B134),
  Color(0xFF8BC34A),
  Color(0xFF2FAF5F),
];

Color moodColor(int mood) => kMoodColors[mood.clamp(0, 4)];

/// Atlas key of a mood face.
String moodSprite(int mood) => 'ic_face_${mood.clamp(0, 4)}';

/// Atlas key of a building level sprite (`b_<type>_<level>`).
String buildingSprite(String type, int level) => 'b_${kSpriteBase[type] ?? type}_${math.max(1, level)}';

/// A small flat face drawn only while the atlas is empty (the rendered `ic_face_N` replaces it).
class _FaceGlyph extends StatelessWidget {
  const _FaceGlyph(this.mood, this.size);
  final int mood;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _FacePainter(mood)));
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.mood);
  final int mood;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    canvas.drawCircle(c, r * 0.92, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(
        c,
        r * 0.92,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.1
          ..color = Pal.ink);
    final eye = Paint()..color = Pal.ink;
    canvas.drawCircle(c + Offset(-r * 0.32, -r * 0.2), r * 0.1, eye);
    canvas.drawCircle(c + Offset(r * 0.32, -r * 0.2), r * 0.1, eye);
    final mouth = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.12
      ..color = Pal.ink;
    // curve height by mood: -1 (frown) .. +1 (smile)
    final k = (mood.clamp(0, 4) - 2) / 2;
    final y = c.dy + r * 0.38;
    final path = Path()
      ..moveTo(c.dx - r * 0.36, y)
      ..quadraticBezierTo(c.dx, y + r * 0.6 * k, c.dx + r * 0.36, y);
    canvas.drawPath(path, mouth);
  }

  @override
  bool shouldRepaint(covariant _FacePainter old) => old.mood != mood;
}

/// The rendered mood face (`ic_face_<mood>`), or a drawn glyph while the atlas is not available.
class MoodFace extends StatelessWidget {
  const MoodFace(this.mood, {super.key, this.size = 48});
  final int mood;
  final double size;

  @override
  Widget build(BuildContext context) => AtlasImage(moodSprite(mood), size: size, fallbackWidget: _FaceGlyph(mood, size));
}

/// Five stars, [stars] of them lit.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 24});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.cityStarsLabel(stars),
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 5; i++)
            Opacity(
              opacity: i < stars ? 1 : 0.35,
              child: AtlasImage('ui_star', size: size, grey: i >= stars, fallback: GameIcon.star),
            ),
        ]),
      ),
    );
  }
}

/// Small red round count badge (alerts on the city button / the HUD chip / a tab).
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Ds.danger,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Text('$count', style: DsText.button.copyWith(fontSize: 12)),
      );
}

/// White rounded card (rows of the hub, build cards...). [focused] = gold highlight, [tint] a soft status colour.
class HubCard extends StatelessWidget {
  const HubCard({super.key, required this.child, this.color = Colors.white, this.border, this.focused = false, this.padding = const EdgeInsets.all(8)});
  final Widget child;
  final Color color;
  final Color? border;
  final bool focused;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: focused ? const Color(0xFFFFF3C4) : color,
          borderRadius: BorderRadius.circular(Ds.rMd),
          border: Border.all(color: focused ? Pal.gold : (border ?? Ds.hairline), width: focused ? 2.6 : Ds.strokeThin),
          boxShadow: Ds.shadowCard,
        ),
        child: child,
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.sprite, this.fallback});
  final String text;
  final String? sprite;
  final GameIcon? fallback;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
        child: Row(children: [
          if (sprite != null) ...[AtlasImage(sprite!, size: 28, fallback: fallback), const SizedBox(width: 6)],
          Expanded(
            child: Text(text, style: DsText.heading),
          ),
        ]),
      );
}

/// Dark rounded bar with a coloured fill and the label inside (same look as the trophies' progress bars).
/// [value] is 0..100; the colour follows it (green / amber / red).
class PercentBar extends StatelessWidget {
  const PercentBar({super.key, required this.value, required this.label, this.height = 20, this.colors});
  final double value;
  final String label;
  final double height;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final v = value.isFinite ? (value / 100).clamp(0.0, 1.0) : 0.0;
    final cols = colors ??
        (value >= 60
            ? const [Color(0xFF8BE04E), Color(0xFF3FBF3F)]
            : (value >= 35 ? const [Color(0xFFFFD54F), Color(0xFFF9A825)] : const [Color(0xFFFF8A65), Color(0xFFE53935)]));
    return Container(
      height: height,
      decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(height / 2)),
      child: Stack(alignment: Alignment.center, children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: v == 0 ? 0.0001 : v,
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(height / 2), gradient: LinearGradient(colors: cols)),
            ),
          ),
        ),
        if (label.isNotEmpty) FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(label, size: math.min(12, height * 0.6))),
      ]),
    );
  }
}

/// Action button with its price (build, upgrade, solve, buy). Grey while the coins are missing (still tappable: the
/// engine plays the "not enough coins" cue). [onTap] gets the button's context (the coin flight starts from it).
class CostButton extends StatelessWidget {
  const CostButton({
    super.key,
    required this.label,
    required this.cost,
    required this.canAfford,
    required this.onTap,
    this.width = 104,
    this.height = 54,
    this.color = Ds.primary,
  });
  final String label;
  final double cost;
  final bool canAfford;
  final void Function(BuildContext ctx) onTap;
  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: Builder(
          builder: (ctx) => ChunkyButton(
            onTap: () => onTap(ctx),
            color: color,
            enabled: canAfford,
            radius: Ds.rMd,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(fontSize: 14))),
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const GameIconView(GameIcon.coin, size: 16),
                const SizedBox(width: 2),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtNum(cost), style: const TextStyle(fontSize: 13)))),
              ]),
            ]),
          ),
        ),
      );
}

class DoneBadge extends StatelessWidget {
  const DoneBadge({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Ds.primary, border: Border.all(color: Pal.ink, width: Ds.strokeThick)),
        child: Center(child: GameIconView(GameIcon.check, size: size * 0.65, tint: Colors.white)),
      );
}

/// Small rounded stat chip: optional icon + text (build time, capacity, upkeep...).
class StatChip extends StatelessWidget {
  const StatChip(this.text, {super.key, this.icon, this.color = Ds.textPrimary, this.background = Ds.surfaceSunken});
  final String text;
  final GameIcon? icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Ds.s8, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Ds.rMd), border: Border.all(color: Ds.hairline, width: Ds.strokeThin)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[GameIconView(icon!, size: 14, tint: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: DsText.label.copyWith(fontSize: 12, color: color))),
        ]),
      );
}

/// A "before -> after" pair; the arrow points the way the text reads (mirrored in RTL).
class FromTo extends StatelessWidget {
  const FromTo({super.key, required this.from, required this.to, this.better, this.fontSize = 14});
  final String from;
  final String to;

  /// null = neutral, true = green, false = red.
  final bool? better;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = better == null ? Ds.textPrimary : (better! ? Ds.money : Ds.dangerText);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(from, style: DsText.number.copyWith(fontSize: fontSize, fontWeight: FontWeight.w800, color: Ds.textSecondary)),
      const SizedBox(width: 4),
      Directionality.of(context) == TextDirection.rtl
          ? Transform.flip(flipX: true, child: _Arrow(color: c, size: fontSize))
          : _Arrow(color: c, size: fontSize),
      const SizedBox(width: 4),
      Text(to, style: DsText.number.copyWith(fontSize: fontSize, color: c)),
    ]);
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _ArrowPainter(color)));
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s.width * 0.14;
    final y = s.height / 2;
    canvas.drawLine(Offset(s.width * 0.08, y), Offset(s.width * 0.92, y), p);
    canvas.drawLine(Offset(s.width * 0.92, y), Offset(s.width * 0.62, y - s.height * 0.26), p);
    canvas.drawLine(Offset(s.width * 0.92, y), Offset(s.width * 0.62, y + s.height * 0.26), p);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => old.color != color;
}

/// Circular progress ring with a centre child (construction progress).
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 84, this.child});
  final double value;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _RingPainter(value.clamp(0.0, 1.0)), child: Center(child: child)),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * 0.13;
    final rect = Offset.zero & s;
    final r = rect.deflate(w / 2 + 1);
    canvas.drawCircle(r.center, r.width / 2, Paint()..color = Pal.ink.withValues(alpha: 0.85));
    canvas.drawArc(
      r.deflate(w * 0.3),
      -math.pi / 2,
      math.pi * 2 * v,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w
        ..color = Pal.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v;
}

/// Number of coins to fly for a payment of [cost] (3..9).
int spendCoins(double cost) => (3 + math.log(math.max(1, cost)) / math.ln10).round().clamp(3, 9);

/// Signed small amount: `+1.5`, `-0.25`, `0`.
String fmtSigned(double v) {
  if (v.abs() < 0.005) return '0';
  return v > 0 ? '+${fmtRate(v)}' : '-${fmtRate(-v)}';
}

/// Centre of the render box of [ctx] on screen (where a coin flight starts), or null when it is not laid out.
Offset? screenCenterOf(BuildContext ctx) {
  final box = ctx.findRenderObject() as RenderBox?;
  if (box == null || !box.attached) return null;
  return box.localToGlobal(box.size.center(Offset.zero));
}
