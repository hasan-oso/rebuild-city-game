import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ui/fly_coins.dart';
import 'package:omranha/ui/fx.dart';

/// Money effects (floating numbers, sparks, flying coins) share one budget: never more than 12 alive, and they all die
/// by themselves (nothing re-triggers an effect).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const max = FxBudget.maxLive;
  const dt = 1 / 60;

  int alive(FxState fx, FlyCoins fly) => fx.floaters.length + fx.sparkCount + fly.flying;

  /// One game frame at [now]: spawn [n] effects of every kind, then what the painters do (prune).
  void frame(FxState fx, FlyCoins fly, double now, int n) {
    for (var i = 0; i < n; i++) {
      switch (i % 4) {
        case 0:
          fx.floaters.add(Floater(const Offset(100, 100), '+$i', Colors.white, now, life: 1.0 + (i % 3) * 0.3));
        case 1:
          fx.burst(const Offset(120, 90), now, count: 18, power: 1.4);
        case 2:
          fly.add(const Offset(100, 100), const Offset(40, 20), 944640, now); // the amount of coins as the count (the old bug)
        case 3:
          fx.dust(const Offset(80, 120), now);
      }
    }
    fx.prune(now);
    fly.prune(now);
  }

  test('200 effects in one frame: at most 12 money effects are alive', () {
    final budget = FxBudget();
    final fx = FxState(5, 5, budget: budget);
    final fly = FlyCoins(budget: budget);
    for (var i = 0; i < 200; i++) {
      fx.floaters.add(Floater(const Offset(10, 10), '+1', Colors.white, 5.0));
    }
    expect(fx.floaters.length, max, reason: 'the 13th and later numbers are dropped');
    fx.burst(const Offset(10, 10), 5.0, count: 18);
    fly.add(const Offset(0, 0), const Offset(5, 5), 100, 5.0);
    fx.prune(5.0);
    expect(alive(fx, fly), max, reason: 'a full budget takes no sparks and no coins');
    expect(budget.live(5.0), max);
    // a little later the numbers are gone and the budget is free again
    expect(budget.live(5.0 + 2.0), 0);
    fx.prune(7.0);
    fx.burst(const Offset(10, 10), 7.0, count: 18);
    expect(fx.sparkCount, max - FxBudget.sparkReserve, reason: 'sparks keep room for numbers and coins');
    fx.floaters.add(Floater(const Offset(10, 10), '+1', Colors.white, 7.0));
    fly.add(const Offset(0, 0), const Offset(5, 5), 1, 7.0);
    fx.prune(7.0);
    expect(alive(fx, fly), max - FxBudget.sparkReserve + 2);
  });

  test('the floater list cannot grow around the budget', () {
    final fx = FxState(5, 5);
    for (var i = 0; i < 40; i++) {
      fx.floaters.add(Floater(const Offset(1, 1), '+1', Colors.white, 1.0));
    }
    expect(fx.floaters.length, max);
    expect(() => fx.floaters.length = 20, throwsUnsupportedError);
    expect(() => fx.floaters.insert(0, Floater(const Offset(1, 1), 'x', Colors.white, 1.0)), throwsUnsupportedError);
    fx.floaters.addAll([for (var i = 0; i < 50; i++) Floater(const Offset(1, 1), 'y', Colors.white, 1.0)]);
    expect(fx.floaters.length, max);
    fx.floaters.clear();
    expect(fx.floaters, isEmpty);
  });

  test('200 effects spread over 200 frames (and a 20-per-frame storm): <= 12 alive at every frame', () {
    for (final perFrame in [1, 3, 20]) {
      final budget = FxBudget();
      final fx = FxState(5, 5, budget: budget);
      final fly = FlyCoins(budget: budget);
      var peak = 0;
      var now = 0.0;
      for (var f = 0; f < 200; f++) {
        now += dt;
        frame(fx, fly, now, perFrame);
        final n = alive(fx, fly);
        peak = n > peak ? n : peak;
        expect(n, lessThanOrEqualTo(max), reason: 'frame $f ($perFrame per frame)');
        expect(budget.live(now), lessThanOrEqualTo(max));
      }
      expect(peak, greaterThan(0));
      // nothing spawns any more: everything dies by itself and nothing comes back
      for (var f = 0; f < 240; f++) {
        now += dt;
        fx.prune(now);
        fly.prune(now);
      }
      expect(alive(fx, fly), 0, reason: 'no repeating money effect ($perFrame per frame)');
      expect(budget.live(now), 0);
    }
  });

  testWidgets('through the painter: 200 effects over 200 painted frames, <= 12 alive at every frame, then silence', (t) async {
    final fx = FxState(5, 5);
    final fly = FlyCoins(budget: fx.budget);
    final repaint = ValueNotifier<int>(0);
    var now = 0.0;
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: 300, height: 300, child: CustomPaint(painter: FxPainter(fx, () => now, repaint))),
    ));
    for (var f = 0; f < 200; f++) {
      now += dt;
      for (var i = 0; i < 2; i++) {
        fx.floaters.add(Floater(const Offset(150, 150), '+${f * 2 + i}', Colors.white, now, life: 1.3));
      }
      fx.burst(const Offset(150, 150), now, count: 18);
      fly.add(const Offset(10, 10), const Offset(100, 100), 12, now);
      repaint.value++;
      await t.pump(const Duration(milliseconds: 16));
      fly.prune(now);
      expect(alive(fx, fly), lessThanOrEqualTo(max), reason: 'frame $f');
      expect(fx.budget.live(now), lessThanOrEqualTo(max));
    }
    expect(alive(fx, fly), greaterThan(0));
    for (var f = 0; f < 120; f++) {
      now += dt;
      repaint.value++;
      await t.pump(const Duration(milliseconds: 16));
      fly.prune(now);
    }
    expect(alive(fx, fly), 0);
    expect(t.takeException(), isNull);
  });
}
