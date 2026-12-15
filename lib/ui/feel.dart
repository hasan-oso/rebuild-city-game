// Game feel (plan 8, round R8): haptics, count-up numbers, delta flashes. Code-only, no assets, no per-frame allocation
// beyond what a one-shot AnimationController needs. Every effect has a reduce-motion path (the platform's
// `disableAnimations`): values change instantly and nothing flies.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'moments.dart';

/// True when the phone asks for no animations (Android "remove animations").
bool reduceMotionOf(BuildContext context) => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

enum HapticKind { light, medium, heavy }

/// Vibration feedback through Flutter's built-in [HapticFeedback] (no permission). One saved switch, default on.
class Haptics {
  Haptics._();

  static const String prefsKey = 'feel.haptics';

  /// The switch (the settings toggle writes it through [setEnabled]).
  static bool enabled = true;

  /// Tests: sees every vibration that would be played (also when the switch is off it is NOT called).
  static void Function(HapticKind kind)? debugSink;

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      enabled = p.getBool(prefsKey) ?? true;
    } catch (_) {}
  }

  static Future<void> setEnabled(bool on) async {
    enabled = on;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(prefsKey, on);
    } catch (_) {}
  }

  static void _fire(HapticKind k) {
    if (!enabled) return;
    debugSink?.call(k);
    try {
      switch (k) {
        case HapticKind.light:
          HapticFeedback.lightImpact();
        case HapticKind.medium:
          HapticFeedback.mediumImpact();
        case HapticKind.heavy:
          HapticFeedback.heavyImpact();
      }
    } catch (_) {}
  }

  /// A bubble / rent collected.
  static void collect() => _fire(HapticKind.light);

  /// A building finished.
  static void built() => _fire(HapticKind.medium);

  /// A reward claimed.
  static void reward() => _fire(HapticKind.medium);

  /// A disaster hits.
  static void impact() => _fire(HapticKind.heavy);
}

/// A number that counts up (or down) to its new value, bounces a little on a gain and can tint on a change.
/// [builder] gets the value to show now, the bounce scale is applied around the result. With reduce motion the value
/// is shown at once. One-shot controllers only: `pumpAndSettle` always ends.
class AnimatedCount extends StatefulWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.builder,
    this.duration,
    this.bounce = true,
    this.minFraction = 0.02,
    this.gain = const Color(0xFF7CE08A),
    this.loss = const Color(0xFFFF6B6B),
  });

  final double value;
  final Widget Function(BuildContext context, double shown, Color? tint) builder;
  /// The roll-up time; null = the SMALL celebration length of moments.json (300 ms).
  final Duration? duration;
  final bool bounce;

  /// A change smaller than this share of the value only counts up (no bounce, no tint): a steady trickle of income
  /// must not make the counter jump all the time. 0 = every change counts.
  final double minFraction;

  /// Tints handed to [builder] while a change fades out (null tint = none).
  final Color gain, loss;

  @override
  State<AnimatedCount> createState() => _AnimatedCountState();
}

class _AnimatedCountState extends State<AnimatedCount> with TickerProviderStateMixin {
  late final AnimationController _count = AnimationController(vsync: this, duration: widget.duration ?? Duration(milliseconds: Moments.cfg.countMs));
  late final AnimationController _pop = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.countMs));
  late double _from;
  late double _to;
  double _dir = 0;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.value;
  }

  double get _shown => _count.isAnimating ? _from + (_to - _from) * Curves.easeOutCubic.transform(_count.value) : _to;

  @override
  void didUpdateWidget(AnimatedCount old) {
    super.didUpdateWidget(old);
    if (widget.value == _to) return;
    final shownNow = _shown;
    final delta = widget.value - _to;
    final big = delta.abs() >= math.max(0.5, widget.minFraction * math.max(1.0, _to.abs()));
    _to = widget.value;
    if (reduceMotionOf(context)) {
      _from = _to;
      _count.value = 0;
      _count.stop();
      return;
    }
    _from = shownNow;
    _count.forward(from: 0);
    if (big) {
      _dir = delta > 0 ? 1 : -1;
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _count.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_count, _pop]),
      builder: (context, _) {
        final p = _pop.isAnimating ? _pop.value : 1.0;
        final k = math.sin(p * math.pi);
        final tint = _pop.isAnimating && _dir != 0 ? (_dir > 0 ? widget.gain : widget.loss).withValues(alpha: 1 - p) : null;
        final child = widget.builder(context, _shown, tint);
        if (!widget.bounce || _dir <= 0 || !_pop.isAnimating) return child;
        return Transform.scale(scale: 1 + 0.14 * k, alignment: AlignmentDirectional.centerStart, child: child);
      },
    );
  }
}

/// A soft ring behind [child] that flashes green on a rise of [value] and red on a fall (rounded values), for the
/// satisfaction face. Nothing happens on the first build or with reduce motion.
class DeltaFlash extends StatefulWidget {
  const DeltaFlash({super.key, required this.value, required this.child, this.size = 44});
  final double value;
  final Widget child;
  final double size;

  @override
  State<DeltaFlash> createState() => _DeltaFlashState();
}

class _DeltaFlashState extends State<DeltaFlash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late int _last;
  double _dir = 0;

  @override
  void initState() {
    super.initState();
    _last = widget.value.round();
  }

  @override
  void didUpdateWidget(DeltaFlash old) {
    super.didUpdateWidget(old);
    final r = widget.value.round();
    if (r == _last) return;
    _dir = r > _last ? 1 : -1;
    _last = r;
    if (!reduceMotionOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              if (!_c.isAnimating || _dir == 0) return const SizedBox.shrink();
              final col = _dir > 0 ? const Color(0xFF3DDC84) : const Color(0xFFFF4D4D);
              return CustomPaint(
                key: const ValueKey('delta-flash'),
                painter: DeltaRingPainter(col, _c.value),
              );
            },
          ),
        ),
      ),
      widget.child,
    ]);
  }
}

/// The flash ring of [DeltaFlash] (public so a test can read its colour).
class DeltaRingPainter extends CustomPainter {
  DeltaRingPainter(this.color, this.t);
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * (0.7 + 0.45 * Curves.easeOut.transform(t));
    final a = (1 - t) * 0.6;
    canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: a * 0.45));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: a),
    );
  }

  @override
  bool shouldRepaint(covariant DeltaRingPainter old) => old.t != t || old.color != color;
}
