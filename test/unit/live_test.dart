import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/live.dart';

import 'unit_support.dart';

/// REWORK_PLAN 3.5: the living city stays inside the budget (<= 40 moving things with the crews, <= 150 particles) and is
/// deterministic.
class _Facts implements LiveFacts {
  _Facts(this.n, {this.pop = 400});
  final int n;
  double pop;
  @override
  int get parcelCount => n;
  @override
  bool isBuilt(int p) => p >= 0 && p < n;
  @override
  String? typeOf(int p) => p % 3 == 0 ? 'park' : (p % 3 == 1 ? 'house' : 'shop');
  @override
  List<int> neighborsOf(int p) => [for (final q in [p - 1, p + 1, p + 3]) if (q >= 0 && q < n) q];
  @override
  double get population => pop;
  @override
  double get satisfaction => 60;
  @override
  bool get raining => false;
}

void main() {
  final cfg = loadCfg();
  final live = cfg.play!.live;

  test('the config stays inside the plan budget', () {
    expect(live.maxMoving + cfg.play!.maxCrews, lessThanOrEqualTo(40));
    expect(live.maxParticles, lessThanOrEqualTo(150));
    expect(live.dayCycleSeconds, closeTo(360, 1), reason: 'about 6 minutes');
  });

  test('walkers and vehicles follow the city and never pass the caps, even for a huge population', () {
    final c = LiveCity(live);
    final f = _Facts(18, pop: 1e6);
    for (var t = 0.0; t < 120; t += 0.1) {
      c.update(t, f);
      expect(c.moving, lessThanOrEqualTo(live.maxMoving));
    }
    expect(c.walkers.length, live.maxWalkers);
    expect(c.vehicles.length, live.maxVehicles);
    f.pop = 0;
    c.update(121, f);
    expect(c.walkers, isEmpty, reason: 'nobody lives here');
    expect(LiveCity(live).walkerTarget(24), 2);
  });

  test('residents only walk over finished buildings and linger at parks and shops', () {
    final c = LiveCity(live);
    final f = _Facts(18, pop: 300);
    var lingered = 0;
    for (var t = 0.0; t < 200; t += 0.1) {
      c.update(t, f);
      for (final w in c.walkers) {
        expect(f.isBuilt(w.from) && f.isBuilt(w.to), isTrue);
        expect(w.k, inInclusiveRange(0, 1));
        if (w.linger > 0) {
          lingered++;
          expect(['park', 'shop'], contains(f.typeOf(w.from)));
        }
      }
    }
    expect(lingered, greaterThan(0));
  });

  test('same seed, same city', () {
    List<(int, int, double)> run() {
      final c = LiveCity(live, seed: 3);
      final f = _Facts(18);
      for (var t = 0.0; t < 60; t += 0.1) {
        c.update(t, f);
      }
      return [for (final w in c.walkers) (w.from, w.to, double.parse(w.k.toStringAsFixed(6)))];
    }

    expect(run(), run());
  });

  test('the night: a day, a short dusk, a night, a dawn; the mood follows satisfaction', () {
    final c = LiveCity(live);
    final cycle = live.dayCycleSeconds;
    expect(c.night(0), 0);
    var maxN = 0.0, nights = 0;
    for (var t = 0.0; t < cycle; t += 1) {
      final n = c.night(t);
      expect(n, inInclusiveRange(0, 1));
      if (n > maxN) maxN = n;
      if (n >= 1) nights++;
    }
    expect(maxN, 1);
    expect(nights, greaterThan(cycle * 0.15));
    expect(c.night(0.0), c.night(cycle), reason: 'it repeats');
    expect(c.mood(live.happyAbove), 1);
    expect(c.mood(live.sadBelow - 1), -1);
    expect(c.mood(60), 0);
  });
}
