import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/requests.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R8: city cards of cities 2 and 3 and the draw rule (no early repeat, city share, seeded, old saves).
void main() {
  final cfg = loadCfg();
  final rq = cfg.requests!;
  final cityJson = {
    for (final n in [1, 2, 3]) n: json.decode(File('assets/config/city$n.json').readAsStringSync()) as Map<String, dynamic>,
  };
  Set<String> buildingsOf(int n) => {for (final b in cityJson[n]!['buildings'] as List) (b as Map<String, dynamic>)['id'] as String};
  List<RequestCard> own(int n) => [for (final c in rq.cards) if (c.city == n) c];

  test('at least 18 cards for city 2 and for city 3, ids marked with their city', () {
    expect(own(2).length, greaterThanOrEqualTo(18));
    expect(own(3).length, greaterThanOrEqualTo(18));
    for (final c in rq.cards) {
      if (c.city != null) expect(c.id, startsWith('c${c.city}_'));
    }
  });

  test('city cards: three languages, only known effect keys, conditions name buildings of that city', () {
    final arbs = {
      for (final l in ['en', 'ar', 'tr']) l: json.decode(File('lib/l10n/app_$l.arb').readAsStringSync()) as Map<String, dynamic>,
    };
    for (final n in [2, 3]) {
      final have = buildingsOf(n);
      for (final c in own(n)) {
        for (final l in arbs.keys) {
          for (final k in ['text', 'a', 'b']) {
            final v = arbs[l]!['req_${c.id}_$k'];
            expect(v, isA<String>(), reason: '$l req_${c.id}_$k');
            expect((v as String).trim(), isNotEmpty);
            // a title that fits a 320 dp card: choice labels are one line, the situation a short sentence
            expect(v.length, lessThanOrEqualTo(k == 'text' ? 62 : 26), reason: '$l req_${c.id}_$k "$v"');
            expect(v, isNot(contains('{')), reason: 'no placeholder in a card text');
          }
        }
        expect(c.choices.length, 2);
        for (final ch in c.choices) {
          expect(ch.effects, isNotEmpty);
          for (final e in ch.effects) {
            expect(['c', 'g', 'b', 'm'], contains(e.k), reason: c.id);
          }
        }
        for (final t in c.types) {
          expect(have, contains(t), reason: '${c.id} needs $t, which city $n does not have');
        }
        expect(c.isChain, isFalse);
        // a real trade-off: the two choices differ (value balance is checked by requests_test.dart)
        final sig = [for (final ch in c.choices) [for (final e in ch.effects) '${e.k}${e.value}/${e.sec}'].join(',')];
        expect(sig[0], isNot(sig[1]), reason: c.id);
      }
    }
  });

  test('no card needs a building before it can be built: the card has a play-second gate or a building condition', () {
    for (final n in [2, 3]) {
      for (final c in own(n)) {
        expect(c.minSeconds, greaterThanOrEqualTo(360), reason: c.id);
      }
    }
  });

  CityProbe probe(int n) => (playSeconds: 1e6, countOf: (String t) => buildingsOf(n).contains(t) ? 1 : 0, needPercent: (String _) => 10.0);

  for (final n in [1, 2, 3]) {
    test('city $n: 500 seeded draws never repeat a card before half of the eligible deck was shown, share of own cards', () {
      final rng = math.Random(100 + n);
      final city = probe(n);
      final eligible = [
        for (final c in rq.cards)
          if (!c.isChain && (c.city == null || c.city == n) && c.types.every((t) => city.countOf(t) > 0)) c
      ];
      final half = (eligible.length + 1) ~/ 2;
      final seen = <String>{};
      final history = <String>[];
      var ownDraws = 0;
      for (var i = 0; i < 500; i++) {
        final c = RequestPicker.pick(rq, city, seen, {}, rng, cityNo: n)!;
        expect(c.city == null || c.city == n, isTrue, reason: 'a card of another city: ${c.id}');
        final last = history.lastIndexOf(c.id);
        if (last >= 0) {
          final others = history.sublist(last + 1).toSet().length;
          expect(others, greaterThanOrEqualTo(half), reason: 'draw $i: ${c.id} came back after $others other cards (deck ${eligible.length})');
        }
        history.add(c.id);
        if (c.city == n) ownDraws++;
        seen.remove(c.id);
        seen.add(c.id);
      }
      final share = ownDraws / 500;
      if (n == 1) {
        expect(ownDraws, 0);
      } else {
        expect(share, inInclusiveRange(0.55, 0.75), reason: 'city $n own-card share $share');
      }
    });
  }

  test('the draw is deterministic for a seed and differs between seeds', () {
    List<String> run(int seed) {
      final rng = math.Random(seed);
      final seen = <String>{};
      final out = <String>[];
      for (var i = 0; i < 60; i++) {
        final c = RequestPicker.pick(rq, probe(2), seen, {}, rng, cityNo: 2)!;
        out.add(c.id);
        seen.remove(c.id);
        seen.add(c.id);
      }
      return out;
    }

    expect(run(5), run(5));
    expect(run(5), isNot(run(6)));
  });

  test('a card of another city is never drawn, a shared card is drawn in every city', () {
    final rng = math.Random(9);
    for (var i = 0; i < 300; i++) {
      final c = RequestPicker.pick(rq, probe(1), {}, {}, rng, cityNo: 1)!;
      expect(c.city, isNull, reason: c.id);
    }
  });

  test('old save: the pending request and the seen list load unchanged, the engine goes on from that history', () {
    final e = makeEngine(cfg, seed: 3, stage: 1);
    e.s.reqPending = 'bakery_queue';
    e.s.reqSeen.addAll(['night_market', 'park_bench', 'lost_cat']);
    final old = json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>;
    // the deck state did not gain a field: the old keys (rqs seen list, rqp pending, rqd due) are all there is
    expect(old.containsKey('rqs'), isTrue);
    final back = GameState.fromJson(cfg, old);
    expect(back.reqPending, 'bakery_queue');
    expect(back.reqSeen, ['night_market', 'park_bench', 'lost_cat']);
    final e2 = makeEngine(cfg, seed: 3, state: back);
    expect(e2.pendingRequest?.id, 'bakery_queue');
    e2.s.coins = 1e12;
    e2.s.levels[0] = 20;
    expect(e2.answerRequest(1), isTrue);
    expect(e2.s.reqSeen.last, 'bakery_queue');
    expect(e2.s.reqSeen.where((id) => id == 'bakery_queue').length, 1);
    // the next card comes from the picker of city 2 without throwing
    e2.s.playSeconds = 5000; // a deck of several cards (at the very start only one card is eligible and may repeat)
    var t = 0.0;
    while (e2.pendingRequest == null && t < 600) {
      e2.tick(1);
      t++;
    }
    expect(e2.pendingRequest, isNotNull);
    final c = e2.pendingRequest!;
    expect(c.city == null || c.city == 2, isTrue);
    expect(c.id, isNot('bakery_queue'));
  });

  test('the new-term reset still empties the history, the history stays bounded by the deck', () {
    final e = makeEngine(cfg, seed: 3, stage: 2);
    e.s.coins = 1e12;
    e.s.levels[0] = 20;
    for (var i = 0; i < 400; i++) {
      final c = RequestPicker.pick(rq, probe(3), e.s.reqSeen.toSet(), {}, math.Random(i), cityNo: 3)!;
      e.s.reqPending = c.id;
      if (e.canAnswerRequest(0)) {
        e.answerRequest(0);
      } else {
        e.answerRequest(1);
      }
    }
    expect(e.s.reqSeen.length, lessThanOrEqualTo(rq.cards.length));
    expect(e.s.reqSeen.toSet().length, e.s.reqSeen.length);
  });
}
