import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../stage/stage_assets.dart';
import 'fx.dart';

class _Fly {
  _Fly(this.from, this.to, this.born, this.delay, this.bend, this.scale, this.icon);
  final Offset from;
  final Offset to;
  final double born;
  final double delay;
  final double bend;
  final double scale;
  final String icon;
}

/// Small coins that fly from a collected bubble to the coin counter (<= 0.5 s). A coin that finds the shared
/// [FxBudget] full is not drawn; nothing re-triggers a flight.
class FlyCoins implements MoneyFxSource {
  FlyCoins({FxBudget? budget}) : budget = budget ?? FxBudget() {
    this.budget.register(this);
  }

  final FxBudget budget;
  final List<_Fly> _flies = [];
  final math.Random _rng = math.Random(5);
  static const double duration = 0.42;

  /// Owner diag 2026-10-25: callers pass the coin AMOUNT as `count` (944 640 coins = an hours-long stream, 103 M = ANR).
  static const int maxFlies = 1;

  /// Flying coins not yet pruned.
  int get flying => _flies.length;

  /// Coins that finished their flight (each counted once, when it is pruned): the counter's arrival.
  int arrived = 0;

  /// Collects within this many engine seconds of each other make a streak: the coin grows a little (max +30 %).
  static const double streakWindow = 1.2;
  double _lastAdd = -100;
  int _streak = 0;

  @override
  int liveMoneyFx(double now) => _flies.where((f) => now - f.born - f.delay <= duration).length;

  /// [icon] is an atlas key: `ui_coin` (default) or `ui_star` for a star that flies to its counter.
  void add(Offset from, Offset to, int count, double now, {String icon = 'ui_coin'}) {
    if (budget.reduceMotion) return;
    _streak = now - _lastAdd <= streakWindow ? _streak + 1 : 0;
    _lastAdd = now;
    final scale = 1 + 0.06 * math.min(5, _streak);
    final n = math.min(count < 0 ? 0 : (count > maxFlies ? maxFlies : count), budget.free(now));
    for (var i = 0; i < n; i++) {
      _flies.add(_Fly(
        from + Offset((_rng.nextDouble() - 0.5) * 36, (_rng.nextDouble() - 0.5) * 20),
        to,
        now,
        i * 0.035,
        (_rng.nextDouble() - 0.5) * 140,
        scale,
        icon,
      ));
    }
  }

  /// Where and when the last flights arrived (a ring opens there, 0.3 s): no particles, one ring per flight.
  final List<({Offset at, double t})> _rings = [];

  void prune(double now) {
    final before = _flies.length;
    for (final f in _flies) {
      if (now - f.born - f.delay > duration) {
        _rings.add((at: f.to, t: f.born + f.delay + duration));
        if (_rings.length > 4) _rings.removeAt(0);
      }
    }
    _flies.removeWhere((f) => now - f.born - f.delay > duration);
    arrived += before - _flies.length;
    _rings.removeWhere((r) => now - r.t > ringSeconds);
  }

  static const double ringSeconds = 0.3;

  /// Arrival rings alive (tests).
  int get rings => _rings.length;
}

class FlyCoinsPainter extends CustomPainter {
  FlyCoinsPainter(this.fly, this.atlas, this.clock, Listenable repaint) : super(repaint: repaint);
  final FlyCoins fly;
  final SpriteAtlas atlas;
  final double Function() clock;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock();
    fly.prune(now);
    for (final f in fly._flies) {
      final e = atlas[f.icon];
      final t = (now - f.born - f.delay) / FlyCoins.duration;
      if (t < 0 || t > 1) continue;
      final k = Curves.easeInCubic.transform(t);
      final ctrl = Offset.lerp(f.from, f.to, 0.4)!.translate(f.bend, -60);
      final a = Offset.lerp(f.from, ctrl, k)!;
      final b = Offset.lerp(ctrl, f.to, k)!;
      final p = Offset.lerp(a, b, k)!;
      final s = (26.0 - 8 * k) * f.scale;
      final alpha = t > 0.85 ? (1 - (t - 0.85) / 0.15) : 1.0;
      if (e != null) {
        canvas.drawImageRect(
          e.image,
          Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()),
          Rect.fromCenter(center: p, width: s, height: s),
          Paint()
            ..filterQuality = FilterQuality.high
            ..color = Color.fromRGBO(255, 255, 255, alpha),
        );
      } else {
        canvas.save();
        canvas.translate(p.dx - s / 2, p.dy - s / 2);
        paintGameIcon(canvas, Size(s, s), f.icon == 'ui_star' ? GameIcon.trophy : GameIcon.coin);
        canvas.restore();
      }
    }
    for (final r in fly._rings) {
      final k = ((now - r.t) / FlyCoins.ringSeconds).clamp(0.0, 1.0);
      canvas.drawCircle(
        r.at,
        10 + 22 * Curves.easeOut.transform(k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Color.fromRGBO(255, 214, 90, 0.8 * (1 - k)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant FlyCoinsPainter old) => true;
}
