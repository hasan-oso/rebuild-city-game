import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';

class Floater {
  Floater(this.pos, this.text, this.color, this.born, {this.size = 16, this.life = 0.9, this.sideInset = 2});
  final Offset pos;
  final String text;
  final Color color;
  final double born;
  final double size;
  final double life;

  /// Least distance (dp) kept from the left / right screen edge (adjacency labels keep clear of the offer button and bubbles).
  final double sideInset;
}

/// A thing that draws live money effects (floating numbers, sparks, flying coins) and can count them.
abstract interface class MoneyFxSource {
  /// Effects of this source that are still alive at engine time [now].
  int liveMoneyFx(double now);
}

/// The one budget every money effect draws from: at most [maxLive] are alive at any moment, whatever the sources
/// (floaters, sparks, flying coins) and however often the game asks. An effect that does not fit is dropped (a spark
/// burst is trimmed to what is left); nothing is queued, so no effect ever comes back later. A late phone must not
/// draw hundreds of coins after a big collect (owner diag 2026-10-25: an ANR from the coin stream).
class FxBudget {
  /// The hard limit of live money-effect particles.
  static const int maxLive = 12;

  /// Slots that sparks (decoration) leave free for numbers and coins (the information).
  static const int sparkReserve = 3;

  /// The phone asked for no animations: no flying coins, sparks or dust (numbers and floaters stay, they are information).
  bool reduceMotion = false;

  final List<MoneyFxSource> _sources = [];

  void register(MoneyFxSource s) {
    if (!_sources.contains(s)) _sources.add(s);
  }

  /// Money effects alive at [now] over every registered source.
  int live(double now) {
    var n = 0;
    for (final s in _sources) {
      n += s.liveMoneyFx(now);
    }
    return n;
  }

  /// How many more effects fit at [now], keeping [reserve] slots for more important ones.
  int free(double now, {int reserve = 0}) => math.max(0, maxLive - reserve - live(now));
}

class _Particle {
  _Particle(this.pos, this.vel, this.color, this.born, this.life, this.radius,
      {this.grow = 0, this.gravity = 140, this.start = Offset.zero, this.money = true});
  final double grow;

  /// A money spark (counts against the [FxBudget]); dust puffs are not money.
  final bool money;
  final double gravity;

  /// Anchor (see [FxPainter]); [start] is a dp offset from it at birth.
  final Offset pos;
  final Offset start;
  final Offset vel;
  final Color color;
  final double born;
  final double life;
  final double radius;
}

/// Short-lived visual effects owned by the scene: floating numbers, sparkle bursts,
/// per-slot coin pop-in times and per-lane building pop times. All times are in engine seconds.
class FxState implements MoneyFxSource {
  FxState(int lanes, int slots, {FxBudget? budget})
      : budget = budget ?? FxBudget(),
        spawnAt = List.generate(lanes, (_) => List.filled(slots, -10.0)),
        popStart = List.filled(lanes, -10.0) {
    this.budget.register(this);
    floaters = _CappedFloaters(this.budget);
  }

  /// Shared with the flying coins: floaters + sparks + coins alive never exceed [FxBudget.maxLive].
  final FxBudget budget;
  final List<List<double>> spawnAt;
  final List<double> popStart;

  /// Floating numbers. `floaters.add` drops the number when the [budget] is full (the stage adds them directly).
  late final List<Floater> floaters;
  final List<_Particle> _particles = [];
  final math.Random _rng = math.Random(7);

  /// Dust puffs are cosmetic, not money: their own small cap (two puffs).
  static const int maxDust = 18;

  /// Sparks alive (after the last [prune]).
  int get sparkCount => _particles.where((p) => p.money).length;

  @override
  int liveMoneyFx(double now) {
    var n = 0;
    for (final f in floaters) {
      if (now - f.born <= f.life) n++;
    }
    for (final p in _particles) {
      if (p.money && now - p.born <= p.life) n++;
    }
    return n;
  }

  /// A burst of sparks: [count] is a wish; only what the budget leaves (keeping room for numbers and coins) appears.
  void burst(Offset center, double now, {int count = 10, List<Color>? colors, double power = 1}) {
    if (budget.reduceMotion) return;
    final cols = colors ?? const [Pal.gold, Pal.white, Pal.orange];
    final n = math.min(count, budget.free(now, reserve: FxBudget.sparkReserve));
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final sp = (40 + _rng.nextDouble() * 70) * power;
      _particles.add(_Particle(
        center,
        Offset(math.cos(a) * sp, math.sin(a) * sp - 30),
        cols[_rng.nextInt(cols.length)],
        now,
        0.55 + _rng.nextDouble() * 0.35,
        2 + _rng.nextDouble() * 2.5,
      ));
    }
  }

  /// Soft dust puff after a build/upgrade: expanding, fading cream blobs around [center].
  void dust(Offset center, double now, {double spread = 40}) {
    if (budget.reduceMotion) return;
    final live = _particles.where((p) => !p.money && now - p.born <= p.life).length;
    if (live + 9 > maxDust) return;
    for (var i = 0; i < 9; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final sp = spread * (0.5 + _rng.nextDouble() * 0.8);
      _particles.add(_Particle(
        center,
        Offset(math.cos(a) * sp, math.sin(a) * sp * 0.45 - 6),
        const Color(0xFFEADFCB),
        now,
        0.5 + _rng.nextDouble() * 0.3,
        5 + _rng.nextDouble() * 4,
        grow: 14,
        gravity: -10,
        start: Offset(math.cos(a) * spread * 0.25, math.sin(a) * spread * 0.12),
        money: false,
      ));
    }
  }

  void prune(double now) {
    floaters.removeWhere((f) => now - f.born > f.life);
    _particles.removeWhere((p) => now - p.born > p.life);
  }

  /// 0..1 progress of the building pop animation, or 0 when idle.
  double popProgress(int lane, double now) {
    final t = (now - popStart[lane]) / 0.55;
    return t > 0 && t < 1 ? t : 0;
  }

  /// Scale for a freshly spawned coin (ease-out-back over 0.3 s).
  double coinScale(int lane, int slot, double now) {
    final t = ((now - spawnAt[lane][slot]) / 0.3).clamp(0.0, 1.0);
    if (t >= 1) return 1;
    const c1 = 1.70158;
    const c3 = c1 + 1;
    final x = t - 1;
    return 1 + c3 * x * x * x + c1 * x * x;
  }
}

/// The floating numbers of [FxState]: `add` is refused (the number is dropped) when [FxBudget] has no free slot at
/// the number's birth time, and the list cannot grow in any other way.
class _CappedFloaters extends ListBase<Floater> {
  _CappedFloaters(this._budget);
  final FxBudget _budget;
  final List<Floater> _items = [];

  @override
  int get length => _items.length;

  @override
  set length(int n) {
    if (n > _items.length) throw UnsupportedError('floaters grow only through add()');
    _items.length = n;
  }

  @override
  Floater operator [](int i) => _items[i];

  @override
  void operator []=(int i, Floater f) => _items[i] = f;

  @override
  void add(Floater f) {
    if (_budget.free(f.born) > 0) _items.add(f);
  }

  @override
  void addAll(Iterable<Floater> all) => all.forEach(add);

  @override
  void insert(int index, Floater f) {
    if (index != _items.length) throw UnsupportedError('floaters grow only at the end');
    add(f);
  }

  @override
  void insertAll(int index, Iterable<Floater> all) {
    if (index != _items.length) throw UnsupportedError('floaters grow only at the end');
    addAll(all);
  }

  @override
  void removeWhere(bool Function(Floater) test) => _items.removeWhere(test);
}

/// Draws the effects. Positions handed to [FxState] are anchors in the space [project] maps to the screen (the
/// stage passes frame px and its camera, so floaters and sparks stay on the world while the map pans / zooms);
/// velocities, gravity, radii and font sizes stay in dp. Without [project] anchors are screen points.
class FxPainter extends CustomPainter {
  FxPainter(this.fx, this.clock, Listenable repaint, {this.project}) : super(repaint: repaint);
  final FxState fx;
  final double Function() clock;
  final Offset Function(Offset anchor)? project;

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock();
    fx.prune(now);
    final map = project;
    for (final p in fx._particles) {
      final t = (now - p.born);
      final k = t / p.life;
      final anchor = map != null ? map(p.pos) : p.pos;
      final pos = anchor + p.start + Offset(p.vel.dx * t, p.vel.dy * t + p.gravity * t * t);
      final r = p.grow > 0 ? p.radius + p.grow * k : p.radius * (1 - k * 0.6);
      canvas.drawCircle(pos, r, Paint()..color = p.color.withValues(alpha: p.grow > 0 ? (0.65 * (1 - k)).clamp(0, 1) : (1 - k).clamp(0, 1)));
    }
    for (final f in fx.floaters) {
      final k = ((now - f.born) / f.life).clamp(0.0, 1.0);
      final alpha = k < 0.7 ? 1.0 : (1 - (k - 0.7) / 0.3);
      final offset = Offset(0, -34 * Curves.easeOut.transform(k));
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: f.size,
            fontWeight: FontWeight.w800,
            color: f.color.withValues(alpha: alpha),
            shadows: [Shadow(color: Colors.black.withValues(alpha: 0.35 * alpha), blurRadius: 3, offset: const Offset(0, 1))],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final at = (map != null ? map(f.pos) : f.pos) + offset - Offset(tp.width / 2, tp.height / 2);
      tp.paint(canvas, Offset(at.dx.clamp(f.sideInset, math.max(f.sideInset, size.width - tp.width - f.sideInset)), at.dy.clamp(0, size.height - tp.height)));
    }
  }

  @override
  bool shouldRepaint(covariant FxPainter old) => true;
}
