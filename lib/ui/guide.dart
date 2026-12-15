import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'story_ui.dart';

/// The line of the guided start (REWORK_PLAN 4.5) for the current step, or null when the guide is over.
String? guideStepText(AppLocalizations l, GameEngine engine) {
  if (!engine.guideActive) return null;
  return switch (engine.guideStep) {
    0 => l.tapToCollect,
    1 => l.guideBuild,
    2 => l.guidePark,
    3 => l.guideRequest,
    4 => l.guideFire,
    _ => l.guideGoal,
  };
}

/// First-minute hint (collect money, VIP) or null once the player has learned it.
String? guideHint(AppLocalizations l, GameEngine engine) {
  final s = engine.s;
  if (engine.customers.any((c) => c.vip && !c.served) && s.stats.vipServed == 0) return l.vipHint;
  if (s.stats.collected < 2 && List.generate(engine.lanes, engine.pending).any((p) => p > 0)) return l.tapToCollect;
  return null;
}

/// Decides when the stage guide pops up with a short tip: at most once per [every] game seconds, only
/// after [firstAt] seconds of play and only while the player has been idle for [idleFor] seconds with
/// nothing else on screen. Pure logic (the home screen feeds it the facts), unit-tested.
class GuideTipScheduler {
  GuideTipScheduler({this.firstAt = 60, this.every = 180, this.idleFor = 10, this.showFor = 9, this.count = 6, int start = 0})
      : _index = start,
        _next = firstAt;

  /// Number of tips to rotate through (the six idle tips, plus the three about the city when the stage has one).
  final int count;
  final double firstAt;
  final double every;
  final double idleFor;
  final double showFor;
  int _index;
  double _next;
  double _hideAt = 0;
  bool _visible = false;

  bool get visible => _visible;

  /// Hides the tip (the player tapped it).
  void dismiss() => _visible = false;

  /// Call about once per second. Returns the tip index (0..count-1) to show now, else null. When the visible
  /// window ends, or something else needs the screen, [visible] turns false.
  int? update({required double now, required double idle, required bool busy}) {
    if (_visible) {
      if (now >= _hideAt || busy) _visible = false;
      return null;
    }
    if (busy || now < _next || idle < idleFor) return null;
    _visible = true;
    _hideAt = now + showFor;
    _next = now + every;
    return _index++ % count;
  }
}

/// One step of the guided start: the guide's bubble and, beside it, a 48 dp "Skip" button (the whole start is skippable).
class GuideStepBar extends StatelessWidget {
  const GuideStepBar({super.key, required this.speaker, required this.text, required this.onSkip});
  final String speaker;
  final String text;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: IgnorePointer(child: GuideBubble(key: ValueKey('guide-$text'), speaker: speaker, text: text))),
      const SizedBox(width: 6),
      GestureDetector(
        key: const ValueKey('guide-skip'),
        behavior: HitTestBehavior.opaque,
        onTap: onSkip,
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(16)),
          child: Text(l.guideSkip, maxLines: 1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
        ),
      ),
    ]);
  }
}

/// Speech bubble with the stage guide's portrait: the first-minute hints and the rare tips.
/// [onTap] null = purely visual (taps fall through to the world).
class GuideBubble extends StatelessWidget {
  const GuideBubble({super.key, required this.speaker, required this.text, this.onTap});
  final String speaker;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final bubble = Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      PortraitFrame(speaker: speaker, size: 58, lively: true),
      const SizedBox(width: 10),
      Expanded(
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            constraints: const BoxConstraints(minHeight: 50),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Pal.ink, width: 2.5),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3))],
            ),
            child: Text(text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.22)),
          ),
          PositionedDirectional(
            start: -9,
            bottom: 12,
            child: CustomPaint(size: const Size(12, 20), painter: _TailPainter(rtl: rtl)),
          ),
        ]),
      ),
    ]);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.85 + 0.15 * v, alignment: rtl ? Alignment.bottomRight : Alignment.bottomLeft, child: child),
      ),
      child: onTap == null ? bubble : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: bubble),
    );
  }
}

/// Little wedge pointing from the speech bubble to the portrait on the start side. Painted above the
/// bubble's border so it opens the outline there.
class _TailPainter extends CustomPainter {
  _TailPainter({required this.rtl});
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    double x(double v) => rtl ? w - v : v;
    final fill = Path()
      ..moveTo(x(w), 0)
      ..lineTo(x(0.5), h * 0.52)
      ..lineTo(x(w), h)
      ..close();
    canvas.drawPath(fill, Paint()..color = Colors.white);
    final edge = Path()
      ..moveTo(x(w), 1)
      ..lineTo(x(0.5), h * 0.52)
      ..lineTo(x(w), h - 1);
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.butt
        ..color = Pal.ink,
    );
  }

  @override
  bool shouldRepaint(covariant _TailPainter old) => old.rtl != rtl;
}
