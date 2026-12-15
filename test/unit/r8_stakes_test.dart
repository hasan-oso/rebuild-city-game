// R8: the choices of city 1 are worth something (scenario.stakes) and none of them is free money.
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/requests.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg(tables: true);

  test('city 1 has stakes in its scenario, the other cities none', () {
    final s = cfg.city(0)!.scenario;
    expect(s.stake('request'), greaterThan(1));
    expect(s.stake('finale'), greaterThan(1));
    expect(s.stake('incident'), greaterThanOrEqualTo(1));
    expect(cfg.city(1)!.scenario.stakes, isEmpty);
    expect(cfg.city(2)!.scenario.stakes, isEmpty);
  });

  test('no request has a choice that is better than the other in every respect', () {
    final rq = cfg.requests!;
    List<double> vec(RequestChoice c) {
      final v = [0.0, 0.0, 0.0, 0.0];
      for (final e in c.effects) {
        switch (e.k) {
          case 'c':
            v[0] += e.value;
          case 'g':
            v[1] += e.value;
          case 'b':
            v[2] += e.value;
          case 'm':
            v[3] += e.value * e.sec;
        }
      }
      return v;
    }

    final bad = <String>[];
    for (final c in rq.cards) {
      final a = vec(c.choices[0]), b = vec(c.choices[1]);
      bool dom(List<double> x, List<double> y) {
        var strict = false;
        for (var i = 0; i < 4; i++) {
          if (x[i] < y[i]) return false;
          if (x[i] > y[i]) strict = true;
        }
        return strict;
      }

      if (dom(a, b) || dom(b, a)) bad.add(c.id);
    }
    expect(bad, isEmpty);
  });
}
