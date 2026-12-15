import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../game/connectivity.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'feel.dart';
import 'moments.dart';

/// Puts the "no internet" screen over everything while [ConnectivityMonitor.blocked]. At launch without a connection
/// the game below is not even built; during play it stays alive but its tickers are muted (the game is paused) until
/// the connection is back. Re-checks on app resume and by the monitor's own timer.
class ConnectivityGate extends StatefulWidget {
  const ConnectivityGate({super.key, required this.monitor, required this.child});
  final ConnectivityMonitor monitor;
  final Widget child;

  @override
  State<ConnectivityGate> createState() => _ConnectivityGateState();
}

class _ConnectivityGateState extends State<ConnectivityGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.monitor.start();
  }

  @override
  void didUpdateWidget(ConnectivityGate old) {
    super.didUpdateWidget(old);
    if (old.monitor != widget.monitor) {
      old.monitor.stop();
      widget.monitor.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.monitor.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.monitor.onResume();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.monitor,
      builder: (context, _) {
        final m = widget.monitor;
        final blocked = m.blocked;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (m.hasBeenOnline)
              TickerMode(
                enabled: !blocked,
                child: ExcludeSemantics(excluding: blocked, child: widget.child),
              ),
            if (!m.hasBeenOnline && !blocked) const ColoredBox(color: Pal.cream),
            if (blocked) OfflineScreen(onRetry: m.check),
          ],
        );
      },
    );
  }
}

/// The one friendly screen: a drawing that bobs a few times, one clear sentence, a hint about what to check, and a 48 dp
/// Retry button that shows "Checking..." while it asks. A retry that finds no connection says so kindly (and the monitor
/// keeps trying by itself). Nothing here loops forever; the game never opens without a connection.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key, required this.onRetry});
  final FutureOr<void> Function() onRetry;

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> with TickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.gateBobMs * Moments.cfg.gateBobCycles));
  late final AnimationController _hold = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.gateHoldMs));
  bool _checking = false;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bob.isAnimating && _bob.value == 0 && !reduceMotionOf(context)) _bob.forward();
  }

  @override
  void dispose() {
    _bob.dispose();
    _hold.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    if (_checking) return;
    setState(() => _checking = true);
    // the answer comes fast; keep "Checking..." long enough to be read (a ticker, so leaving the screen cancels it)
    final hold = _hold.forward(from: 0).orCancel.catchError((_) {});
    try {
      await widget.onRetry();
    } catch (_) {}
    await hold;
    if (mounted) {
      setState(() {
        _checking = false;
        _tried = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = Moments.cfg;
    return Material(
      key: const ValueKey('offlineGate'),
      color: Pal.cream,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _bob,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, reduceMotionOf(context) ? 0 : -c.gateBobDp * math.sin(_bob.value * c.gateBobCycles * math.pi).abs()),
                      child: child,
                    ),
                    child: SizedBox(width: 150, height: 110, child: CustomPaint(painter: _NoSignalPainter())),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l.offlineGateText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Pal.ink, fontSize: 18, fontWeight: FontWeight.w800, height: 1.3),
                ),
                const SizedBox(height: 8),
                Text(
                  l.offlineGateHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Pal.inkSoft, fontSize: 14, fontWeight: FontWeight.w700, height: 1.35),
                ),
                const SizedBox(height: 22),
                Semantics(
                  button: true,
                  label: l.offlineGateRetry,
                  excludeSemantics: true,
                  child: ChunkyButton(
                    key: const ValueKey('offlineRetry'),
                    onTap: _retry,
                    width: 200,
                    height: 52,
                    child: _checking
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
                            const SizedBox(width: 10),
                            Flexible(child: Text(l.offlineGateChecking, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white))),
                          ])
                        : Text(l.offlineGateRetry, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: Center(
                    child: _tried && !_checking
                        ? Text(l.offlineGateStill, key: const ValueKey('offlineStill'), textAlign: TextAlign.center, style: const TextStyle(color: Pal.inkSoft, fontSize: 13, fontWeight: FontWeight.w700))
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A sleepy cloud (one clean outline) with wifi arcs that are not lit yet: "waiting for a connection". No slash over the
/// face, nothing alarming.
class _NoSignalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final line = Paint()
      ..color = Pal.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    Path cloudAt(double dx, double dy) => Path.combine(
          PathOperation.union,
          Path.combine(
            PathOperation.union,
            Path()..addOval(Rect.fromCircle(center: Offset(w * 0.30 + dx, h * 0.66 + dy), radius: h * 0.24)),
            Path()..addOval(Rect.fromCircle(center: Offset(w * 0.50 + dx, h * 0.50 + dy), radius: h * 0.32)),
          ),
          Path.combine(
            PathOperation.union,
            Path()..addOval(Rect.fromCircle(center: Offset(w * 0.72 + dx, h * 0.66 + dy), radius: h * 0.22)),
            Path()..addRRect(RRect.fromLTRBR(w * 0.2 + dx, h * 0.62 + dy, w * 0.84 + dx, h * 0.90 + dy, Radius.circular(h * 0.14))),
          ),
        );
    canvas.drawPath(cloudAt(2, 5), Paint()..color = Pal.skyTop.withValues(alpha: 0.35));
    final cloud = cloudAt(0, 0);
    canvas.drawPath(cloud, Paint()..color = const Color(0xFFEAF6FF));
    canvas.drawPath(cloud, line);
    // sleepy face: two closed eyes and a small calm mouth
    final face = Paint()
      ..color = Pal.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final cx in [0.40, 0.60]) {
      canvas.drawArc(Rect.fromCenter(center: Offset(w * cx, h * 0.62), width: w * 0.09, height: h * 0.09), 0.2, 2.7, false, face);
    }
    canvas.drawArc(Rect.fromCenter(center: Offset(w * 0.50, h * 0.74), width: w * 0.10, height: h * 0.08), 0.3, 2.5, false, face..strokeWidth = 2.5);
    // wifi arcs (not lit), up and to the side of the cloud, with the one dot in the warm colour
    final arc = Paint()
      ..color = Pal.locked
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final c = Offset(w * 0.86, h * 0.30);
    for (var k = 1; k <= 3; k++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: 7.0 * k + 2), -math.pi * 0.85, math.pi * 0.7, false, arc);
    }
    canvas.drawCircle(c, 3.6, Paint()..color = Pal.orange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
