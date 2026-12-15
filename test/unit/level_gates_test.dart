// Stage 1 lane levels wait for finished city buildings (stage1.json `levelGates`): the village sets the pace.
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'unit_support.dart';

void main() {
  final cfg = loadCfg(gates: true);
  final st = cfg.stage(0);

  test('every stage has ascending gates that never ask for more buildings than the city has lots', () {
    for (var i = 0; i < 3; i++) {
      final s = cfg.stage(i);
      expect(s.levelGates, isNotEmpty, reason: 'stage ${i + 1}');
      var last = 0;
      for (final e in (s.levelGates.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
        expect(e.value, greaterThanOrEqualTo(last), reason: 'stage ${i + 1} level ${e.key}');
        last = e.value;
        expect(e.key, inInclusiveRange(2, s.cap));
        expect(e.value, lessThanOrEqualTo(cfg.city(i)!.parcels.length));
      }
    }
  });

  test('a village without buildings stops every lane below the first gated level; buildings open the next levels', () {
    final e = makeEngine(cfg, coins: 1e60, flatCity: false);
    final first = (st.levelGates.keys.toList()..sort()).first;
    expect(e.laneLimit, first - 1);
    while (e.s.levels[0] < e.laneLimit) {
      expect(e.buy(0, BuyMode.one), isTrue);
    }
    final q = e.quote(0, BuyMode.one);
    expect(q.gated, isTrue);
    expect(q.gateNeed, st.gateFor(first));
    expect(e.buy(0, BuyMode.one), isFalse, reason: 'refused while the village is too small');
    expect(e.s.levels[0], first - 1);
    // finish the buildings the gate asks for
    e.s.questsClaimed = 99;
    e.s.city.districts.addAll(['east', 'west', 'north', 'south']);
    for (var i = 0; i < st.gateFor(first); i++) {
      expect(place(e, 'house') >= 0 || place(e, 'school') >= 0 || place(e, 'park') >= 0, isTrue);
    }
    e.refreshCity();
    expect(e.cityBuildingCount, greaterThanOrEqualTo(st.gateFor(first)));
    expect(e.laneLimit, greaterThanOrEqualTo(first));
    expect(e.buy(0, BuyMode.one), isTrue);
  });
}
