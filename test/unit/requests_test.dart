import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/requests.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// Citizen requests (REWORK_PLAN 3.2): content, balance, picking, pacing, effects, chains, save.
void main() {
  final cfg = loadCfg();
  final rq = cfg.requests!;

  test('at least 25 cards, two choices each, every text in all three ARB files', () {
    expect(rq.cards.length, greaterThanOrEqualTo(25));
    for (final lang in ['en', 'ar', 'tr']) {
      final arb = json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
      for (final c in rq.cards) {
        for (final k in ['text', 'a', 'b']) {
          expect(arb['req_${c.id}_$k'], isA<String>(), reason: '$lang req_${c.id}_$k');
          expect((arb['req_${c.id}_$k'] as String).trim(), isNotEmpty);
        }
      }
    }
    final chains = rq.cards.where((c) => c.isChain).length;
    expect(chains, greaterThanOrEqualTo(2));
  });

  test('both choices of a card are worth about the same (no good / bad answer)', () {
    for (final c in rq.cards) {
      final a = rq.valueOf(c.choices[0]), b = rq.valueOf(c.choices[1]);
      final gap = (a - b).abs() / math.max(a.abs(), b.abs());
      expect(gap, lessThanOrEqualTo(rq.maxGap + 1e-9), reason: c.id);
    }
  });

  test('no card is repeated before every eligible card was seen; chain cards only after their answer', () {
    final rng = math.Random(3);
    final seen = <String>{};
    final city = (playSeconds: 5000.0, countOf: (String t) => 1, needPercent: (String n) => 10.0);
    final eligible = rq.cards.where((c) => !c.isChain).length;
    for (var i = 0; i < eligible; i++) {
      final c = RequestPicker.pick(rq, city, seen, {}, rng)!;
      expect(c.isChain, isFalse);
      expect(seen.add(c.id), isTrue, reason: 'repeat before exhausting');
    }
    final due = {'school_trip_thanks': 100.0};
    expect(RequestPicker.pick(rq, (playSeconds: 50.0, countOf: city.countOf, needPercent: city.needPercent), {}, due, rng)?.isChain, isNot(true));
    expect(RequestPicker.pick(rq, city, seen, due, rng)!.id, 'school_trip_thanks');
  });

  test('conditions: a card needing a building never shows without it; a low-indicator card needs the low value', () {
    final rng = math.Random(1);
    for (var i = 0; i < 200; i++) {
      final c = RequestPicker.pick(rq, (playSeconds: 5000.0, countOf: (t) => t == 'shop' ? 1 : 0, needPercent: (n) => 100.0), {}, {}, rng)!;
      expect(c.types.every((t) => t == 'shop'), isTrue, reason: c.id);
      expect(c.lowNeed, isNull);
    }
  });

  test('engine: first card after firstAfterSeconds, cadence 90-150 s, answer applies effects and clears', () {
    final e = makeEngine(cfg, seed: 4);
    e.s.coins = 1e12;
    e.s.levels[0] = 20;
    var shown = <double>[];
    var t = 0.0;
    while (t < 1500 && shown.length < 4) {
      e.tick(1);
      t += 1;
      if (e.pendingRequest != null) {
        shown.add(e.s.playSeconds);
        expect(e.answerRequest(0) || e.answerRequest(1), isTrue);
        expect(e.pendingRequest, isNull);
      }
    }
    expect(shown.length, greaterThanOrEqualTo(3));
    expect(shown.first, greaterThanOrEqualTo(rq.firstAfterSeconds));
    for (var i = 1; i < shown.length; i++) {
      final gap = shown[i] - shown[i - 1];
      expect(gap, inInclusiveRange(rq.minSeconds - 1, rq.maxSeconds + 1.5 + rq.followUpDelaySeconds));
    }
    expect(e.s.reqAnswered, shown.length);
  });

  test('answer: coin cost is taken, a cost the player cannot pay blocks that choice, boost raises income, bump is capped', () {
    final e = makeEngine(cfg, seed: 2);
    e.s.levels[0] = 20;
    final card = rq.byId('park_bench')!;
    e.s.reqPending = card.id;
    e.s.coins = 0;
    expect(e.canAnswerRequest(0), isFalse);
    expect(e.canAnswerRequest(1), isTrue);
    e.s.coins = 1e12;
    final before = e.s.coins;
    expect(e.answerRequest(0), isTrue);
    expect(e.s.coins, lessThan(before));
    e.s.reqPending = 'night_market';
    final base = e.incomePerIcon(0);
    expect(e.answerRequest(0), isTrue);
    expect(e.incomePerIcon(0), greaterThan(base * 1.3));
    e.tick(rq.byId('night_market')!.choices[0].effects.first.sec + 1);
    expect(e.incomePerIcon(0), near(base));
  });

  test('chain: an answer with a followUp schedules the next card; state survives a save', () {
    final e = makeEngine(cfg, seed: 2);
    e.s.coins = 1e12;
    e.s.levels[0] = 20;
    e.s.reqPending = 'school_trip';
    expect(e.answerRequest(0), isTrue);
    expect(e.s.reqDue.containsKey('school_trip_thanks'), isTrue);
    final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
    expect(back.reqDue, e.s.reqDue);
    expect(back.reqSeen, e.s.reqSeen);
    expect(back.reqAnswered, 1);
  });
}
