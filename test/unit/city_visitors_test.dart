import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city_visitors.dart';

void main() {
  final cfg = VisitorConfig.fromString(File('assets/config/city_visitors.json').readAsStringSync());
  const seed = 4242;

  /// Plays active seconds [from]..[to]; returns the arrivals as (second, kind).
  List<(int, String)> play(VisitorState s, int from, int to, {int day = 1, bool Function(int)? emergency, int sd = seed}) {
    final out = <(int, String)>[];
    for (var t = from; t <= to; t++) {
      final r = s.tick(cfg, playSec: t, seed: sd, day: day, emergency: emergency?.call(t) ?? false);
      if (r.spawned != null) out.add((t, r.spawned!.kindId));
    }
    return out;
  }

  test('config: >= 8 kinds, two options each, at most one ad option, every option has an effect', () {
    expect(cfg.kinds.length, greaterThanOrEqualTo(8));
    for (final k in cfg.kinds) {
      expect(k.options.length, 2);
      expect(k.options.where((o) => o.adDouble).length, lessThanOrEqualTo(1), reason: k.id);
      for (final o in k.options) {
        expect(o.coinMinutes + o.gems + o.stars + o.satisfaction + o.boostSeconds, greaterThan(0), reason: k.id);
        expect(['coins', 'boost', 'satisfaction', 'gems', 'stars'], contains(o.primary));
      }
    }
    expect(cfg.kinds.where((k) => k.options.any((o) => o.adDouble)).length, greaterThanOrEqualTo(8));
    expect(cfg.intervalMinSec, lessThan(cfg.intervalMaxSec));
  });

  test('first visitor after the first delay, then seeded intervals; same seed same list, other seed differs', () {
    final a = play(VisitorState(), 0, 4000);
    final b = play(VisitorState(), 0, 4000);
    expect(a, b);
    expect(a.first.$1, cfg.firstAfterSec);
    for (var i = 1; i < a.length; i++) {
      final gap = a[i].$1 - a[i - 1].$1;
      expect(gap, greaterThanOrEqualTo(cfg.expireSec + cfg.intervalMinSec));
      expect(gap, lessThanOrEqualTo(cfg.expireSec + cfg.intervalMaxSec + 1));
    }
    final c = play(VisitorState(), 0, 4000, sd: 7);
    expect(c == a, isFalse);
  });

  test('kinds vary: all kinds appear over a long run, never the same kind twice in a row', () {
    final s = VisitorState();
    final seen = <String>[];
    var t = 0;
    while (seen.length < 300) {
      final r = s.tick(cfg, playSec: t++, seed: seed, day: t ~/ 86400);
      if (r.spawned != null) {
        seen.add(r.spawned!.kindId);
        s.dismiss(cfg, playSec: t, seed: seed);
      }
    }
    expect(seen.toSet().length, cfg.kinds.length);
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i], isNot(seen[i - 1]));
    }
  });

  test('at most one waiting; it expires harmlessly and is counted as missed', () {
    final s = VisitorState();
    expect(play(s, 0, cfg.firstAfterSec).length, 1);
    expect(s.waiting, isNotNull);
    expect(play(s, cfg.firstAfterSec + 1, cfg.firstAfterSec + cfg.expireSec - 1), isEmpty);
    expect(s.waiting, isNotNull);
    final r = s.tick(cfg, playSec: cfg.firstAfterSec + cfg.expireSec, seed: seed, day: 1);
    expect(r.expired, isTrue);
    expect(s.waiting, isNull);
    expect(s.missed, 1);
    expect(s.helped, 0);
  });

  test('never during an emergency: postponed, then comes within the emergency delay after it ends', () {
    final s = VisitorState();
    final arr = play(s, 0, 3000, emergency: (t) => t >= 100 && t < 1000);
    expect(arr, isNotEmpty);
    for (final a in arr) {
      expect(a.$1 < 100 || a.$1 >= 1000, isTrue, reason: 'arrival at ${a.$1}');
    }
    expect(arr.first.$1, greaterThanOrEqualTo(1000));
    expect(arr.first.$1, lessThanOrEqualTo(1000 + cfg.afterEmergencyDelaySec));
  });

  test('a visitor waiting when an emergency starts just expires and nobody new comes', () {
    final s = VisitorState();
    play(s, 0, cfg.firstAfterSec);
    expect(s.waiting, isNotNull);
    final r = s.tick(cfg, playSec: cfg.firstAfterSec + cfg.expireSec + 5, seed: seed, day: 1, emergency: true);
    expect(r.expired, isTrue);
    expect(r.spawned, isNull);
  });

  test('choose: pays the option, one at a time, schedules the next, counts helped', () {
    final s = VisitorState();
    play(s, 0, cfg.firstAfterSec);
    final kind = cfg.kind(s.waiting!.kindId)!;
    final t = cfg.firstAfterSec + 10;
    expect(s.choose(cfg, 5, playSec: t, seed: seed), isNull);
    expect(s.choose(cfg, -1, playSec: t, seed: seed), isNull);
    final o = s.choose(cfg, 0, playSec: t, seed: seed)!;
    expect(o.kindId, kind.id);
    expect(o.doubled, isFalse);
    expect(o.reward.coinMinutes, kind.options[0].coinMinutes);
    expect(o.reward.gems, kind.options[0].gems);
    expect(o.satisfaction, kind.options[0].satisfaction);
    expect(s.waiting, isNull);
    expect(s.helped, 1);
    expect(s.choose(cfg, 0, playSec: t, seed: seed), isNull, reason: 'nobody waits');
    expect(s.nextAtSec, greaterThanOrEqualTo(t + cfg.intervalMinSec));
  });

  test('ad doubling: only on the flagged option; coins, gems, satisfaction, boost time double; stars do not', () {
    for (final k in cfg.kinds) {
      for (var i = 0; i < 2; i++) {
        final s = VisitorState()
          ..nextAtSec = 0
          ..waiting = VisitorOffer(kindId: k.id, startedSec: 0, expiresSec: 100);
        final o = s.choose(cfg, i, playSec: 5, seed: seed, adDoubled: true)!;
        final def = k.options[i];
        expect(o.doubled, def.adDouble);
        final f = def.adDouble ? 2 : 1;
        expect(o.reward.coinMinutes, def.coinMinutes * f);
        expect(o.reward.gems, def.gems * f);
        expect(o.satisfaction, def.satisfaction * f);
        expect(o.boostSeconds, def.boostSeconds * f);
        expect(o.boostMult, def.boostMult);
        expect(s.doubledCount, def.adDouble ? 1 : 0);
      }
    }
    const withStars = VisitorOptionDef(stars: 2, adDouble: true);
    final c = VisitorConfig.fromJson({
      'kinds': [
        {
          'id': 's',
          'options': [
            {'stars': 2, 'adDouble': true},
            {'gems': 1},
          ],
        },
      ],
    });
    expect(withStars.primary, 'stars');
    final s = VisitorState()..waiting = const VisitorOffer(kindId: 's', startedSec: 0, expiresSec: 100);
    expect(s.choose(c, 0, playSec: 1, seed: 1, adDoubled: true)!.reward.stars, 2);
  });

  test('choosing after the end expires the visitor instead of paying', () {
    final s = VisitorState();
    play(s, 0, cfg.firstAfterSec);
    final late = s.waiting!.expiresSec;
    expect(s.choose(cfg, 0, playSec: late, seed: seed), isNull);
    expect(s.waiting, isNull);
    expect(s.missed, 1);
  });

  test('dismiss leaves nothing behind', () {
    final s = VisitorState();
    s.dismiss(cfg, playSec: 3, seed: seed);
    expect(s.missed, 0);
    play(s, 0, cfg.firstAfterSec);
    s.dismiss(cfg, playSec: cfg.firstAfterSec + 1, seed: seed);
    expect(s.waiting, isNull);
    expect(s.missed, 1);
    expect(s.helped, 0);
  });

  test('daily cap; a new day resets it', () {
    final small = VisitorConfig.fromJson({
      'dailyCap': 2,
      'firstAfterSec': 10,
      'intervalMinSec': 20,
      'intervalMaxSec': 20,
      'expireSec': 15,
      'kinds': [
        for (final id in ['a', 'b'])
          {
            'id': id,
            'options': [
              {'gems': 1},
              {'gems': 2},
            ],
          },
      ],
    });
    final s = VisitorState();
    var n = 0;
    for (var t = 0; t < 2000; t++) {
      if (s.tick(small, playSec: t, seed: 1, day: 5).spawned != null) {
        n++;
        s.dismiss(small, playSec: t, seed: 1);
      }
    }
    expect(n, 2);
    for (var t = 2000; t < 4000; t++) {
      if (s.tick(small, playSec: t, seed: 1, day: 6).spawned != null) {
        n++;
        s.dismiss(small, playSec: t, seed: 1);
      }
    }
    expect(n, 4);
  });

  test('play counter moved backwards (restored save): no backlog, no stuck schedule', () {
    final s = VisitorState();
    play(s, 0, cfg.firstAfterSec + 30);
    expect(s.waiting, isNotNull);
    final r = s.tick(cfg, playSec: 50, seed: seed, day: 1);
    expect(r.spawned, isNull);
    expect(s.waiting!.expiresSec, lessThanOrEqualTo(50 + cfg.expireSec));
    final after = play(s, 51, 51 + cfg.expireSec + cfg.intervalMaxSec * 2);
    expect(after, isNotEmpty, reason: 'a visitor still arrives after the counter went back');
  });

  test('long absence (play seconds jump): exactly one visitor, no catch-up', () {
    final s = VisitorState();
    play(s, 0, 10);
    final r1 = s.tick(cfg, playSec: 10 * 86400, seed: seed, day: 11);
    expect(r1.spawned, isNotNull);
    final r2 = s.tick(cfg, playSec: 10 * 86400 + 1, seed: seed, day: 11);
    expect(r2.spawned, isNull);
    expect(s.todayCount, 1);
  });

  test('save round trip keeps the waiting visitor and the schedule; garbage loads as empty', () {
    final s = VisitorState();
    play(s, 0, cfg.firstAfterSec + 5);
    s.helped = 3;
    final back = VisitorState.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(back.toJson(), s.toJson());
    expect(back.waiting!.kindId, s.waiting!.kindId);
    final a = play(s, cfg.firstAfterSec + 6, 6000);
    final b = play(back, cfg.firstAfterSec + 6, 6000);
    expect(b, a);
    for (final bad in [
      null,
      4,
      'x',
      <String, dynamic>{},
      {'w': 'oops', 'n': 'z', 'c': -5, 'dc': double.nan},
    ]) {
      final x = VisitorState.fromJson(bad);
      expect(x.waiting, isNull);
      expect(x.spawnCount, greaterThanOrEqualTo(0));
      x.tick(cfg, playSec: 1, seed: seed, day: 1);
    }
    final odd = VisitorState.fromJson({
      'w': {'k': 'gone', 's': 0, 'e': 999},
    });
    expect(odd.choose(cfg, 0, playSec: 1, seed: seed), isNull);
  });

  test('expected rate: a 20 minute session answered quickly brings 2..5 visitors', () {
    final s = VisitorState();
    var n = 0;
    for (var t = 0; t <= 1200; t++) {
      final r = s.tick(cfg, playSec: t, seed: seed, day: 1);
      if (r.spawned != null) {
        n++;
        s.choose(cfg, 0, playSec: t + 1, seed: seed);
      }
    }
    expect(n, inInclusiveRange(2, 5));
  });

  test('config is strict about empty kinds and skips bad kinds', () {
    expect(() => VisitorConfig.fromJson({'kinds': []}), throwsFormatException);
    final c = VisitorConfig.fromJson({
      'kinds': [
        {
          'id': 'one',
          'options': [
            {'gems': 1},
          ],
        },
        {
          'id': 'two',
          'options': [
            {'gems': 1},
            {'stars': 1},
          ],
        },
      ],
    });
    expect(c.kinds.length, 1);
    expect(c.kinds.first.options[1].primary, 'stars');
  });
}
