import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';
import 'design.dart';
import 'feel.dart';

Color shade(Color c, double f) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness * f).clamp(0.0, 1.0)).toColor();
}

/// Thick-outlined, glossy, bottom-bevelled button (the game's one button style).
/// Always tappable when [onTap] is set; [enabled] only changes the look.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = Ds.secondary,
    this.enabled = true,
    this.radius = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.width,
    this.height,
    this.tooltip,
    this.disabledReason,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final bool enabled;
  final double radius;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final String? tooltip;

  /// Short text shown for a moment when a disabled button is tapped (it also shakes, with or without a reason).
  final String? disabledReason;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  final GlobalKey<TooltipState> _reasonTip = GlobalKey<TooltipState>();

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  bool get _disabled => !widget.enabled || widget.onTap == null;

  /// A tap on a disabled button: a small shake and, where the screen has one, the reason in words.
  void _refuse() {
    if (!reduceMotionOf(context)) _shake.forward(from: 0);
    if (widget.disabledReason != null) _reasonTip.currentState?.ensureTooltipVisible();
  }

  void _tap() {
    widget.onTap?.call();
    if (_disabled) _refuse();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.enabled ? widget.color : Ds.disabled;
    final r = BorderRadius.circular(widget.radius);
    // pressed: the button sinks (scale + its bevel / shadow shrinks); disabled taps shake it sideways
    final inner = AnimatedScale(
      scale: _down ? 0.94 : 1,
      duration: const Duration(milliseconds: 70),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: shade(base, 0.62),
          borderRadius: r,
          border: Border.all(color: Pal.ink, width: 2.5),
          boxShadow: _down || _disabled ? null : const [BoxShadow(color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 2))],
        ),
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          padding: widget.padding,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(math.max(2, widget.radius - 3)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [shade(base, 1.12), base],
            ),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, height: 1.05),
            child: widget.child,
          ),
        ),
      ),
    );
    final body = AnimatedBuilder(
      animation: _shake,
      child: inner,
      builder: (context, c) => _shake.isAnimating
          ? Transform.translate(offset: Offset(math.sin(_shake.value * math.pi * 4) * 5 * (1 - _shake.value), 0), child: c)
          : c!,
    );
    final tap = Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: (widget.onTap != null || _disabled) ? _tap : null, child: body),
    );
    if (widget.disabledReason != null) {
      return Tooltip(
        key: _reasonTip,
        message: widget.disabledReason!,
        triggerMode: TooltipTriggerMode.manual,
        showDuration: const Duration(milliseconds: 1600),
        child: tap,
      );
    }
    return widget.tooltip == null ? tap : Tooltip(message: widget.tooltip!, child: tap);
  }
}

/// Rounded cream card with a dark outline (task cards, sheets).
class ChunkyPanel extends StatelessWidget {
  const ChunkyPanel({
    super.key,
    required this.child,
    this.color = Ds.surface,
    this.radius = Ds.rMd,
    this.padding = const EdgeInsets.all(Ds.s8),
    this.borderColor = Pal.ink,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsets padding;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor, width: 2.5),
          boxShadow: Ds.shadowFloat,
        ),
        child: child,
      );
}

/// White text with a dark outline (readable over the world).
class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    this.size = 16,
    this.color = Colors.white,
    this.outline = Pal.ink,
    this.maxLines = 1,
    this.textAlign,
  });

  final String text;
  final double size;
  final Color color;
  final Color outline;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontSize: size, fontWeight: FontWeight.w900, height: 1.1);
    return Stack(children: [
      ExcludeSemantics(
        child: Text(text,
            maxLines: maxLines,
            textAlign: textAlign,
            overflow: TextOverflow.ellipsis,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.28
                ..strokeJoin = StrokeJoin.round
                ..color = outline,
            )),
      ),
      Text(text, maxLines: maxLines, textAlign: textAlign, overflow: TextOverflow.ellipsis, style: base.copyWith(color: color)),
    ]);
  }
}

/// Reward chest drawn in code (end of the stage bar). [glow] 0..1 pulses when claimable.
class ChestIcon extends StatelessWidget {
  const ChestIcon({super.key, this.size = 36, this.glow = 0, this.open = false});
  final double size;
  final double glow;
  final bool open;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _ChestPainter(glow, open)),
      );
}

class _ChestPainter extends CustomPainter {
  _ChestPainter(this.glow, this.open);
  final double glow;
  final bool open;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    if (glow > 0) {
      canvas.drawCircle(Offset(w / 2, h / 2), w * (0.55 + 0.1 * glow), Paint()..color = Pal.gold.withValues(alpha: 0.35 * glow + 0.15));
    }
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.1, h * 0.42, w * 0.8, h * 0.46), Radius.circular(w * 0.08));
    final lid = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.08, open ? h * 0.12 : h * 0.22, w * 0.84, h * 0.28),
      topLeft: Radius.circular(w * 0.28),
      topRight: Radius.circular(w * 0.28),
      bottomLeft: Radius.circular(w * 0.04),
      bottomRight: Radius.circular(w * 0.04),
    );
    final wood = Paint()..color = Pal.wood;
    final woodL = Paint()..color = Pal.woodLight;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..color = Pal.ink;
    canvas.drawRRect(body, wood);
    canvas.drawRRect(lid, woodL);
    canvas.drawRRect(body, edge);
    canvas.drawRRect(lid, edge);
    final band = Paint()..color = Pal.gold;
    canvas.drawRect(Rect.fromLTWH(w * 0.44, h * 0.22, w * 0.12, h * 0.66), band);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w / 2, h * 0.5), width: w * 0.2, height: h * 0.18), Radius.circular(w * 0.04)),
      Paint()..color = Pal.goldDark,
    );
  }

  @override
  bool shouldRepaint(covariant _ChestPainter old) => old.glow != glow || old.open != open;
}
