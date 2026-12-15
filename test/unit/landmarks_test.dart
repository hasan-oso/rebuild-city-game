import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/landmarks.dart';

void main() {
  final cfg = LandmarkConfig.fromString(File('assets/config/landmarks.json').readAsStringSync());

  test('config: >= 15 landmarks, 3..5 stages, rising costs, unique halo and unique aura', () {
    expect(cfg.landmarks.length, greaterThanOrEqualTo(15));
    final halos = <String>{};
    final auras = <String>{};
    for (final d in cfg.landmarks.values) {
      expect(d.stageCount, inInclusiveRange(3, 5));
      expect(halos.add(d.halo), isTrue, reason: 'halo of ${d.id}');
      final keys = d.effects.keys.toList()..sort();
      expect(auras.add('${keys.join('+')}:${d.effects.values.join(',')}'), isTrue, reason: 'aura of ${d.id}');
      for (var i = 1; i < d.stageCount; i++) {
        expect(d.stages[i].coinHours, greaterThan(d.stages[i - 1].coinHours));
        expect(d.stages[i].workSeconds, greaterThan(d.stages[i - 1].workSeconds));
      }
      expect(d.stages.last.coinHours, greaterThanOrEqualTo(2));
    }
  });

  test('maxing every landmark respects every cap and the cap list matches real keys', () {
    final s = LandmarkState();
    for (final d in cfg.landmarks.values) {
      s.projects[d.id] = LandmarkProject()..stagesDone = d.stageCount;
    }
    expect(s.completeCount(cfg), cfg.landmarks.length);
    for (final e in cfg.effectCaps.entries) {
      expect(s.effect(cfg, e.key), lessThanOrEqualTo(e.value));
    }
    expect(s.effect(cfg, 'income_pct'), 10);
    expect(s.effect(cfg, 'does_not_exist'), 0);
  });

  test('status and start rules: locked by stars, one stage at a time, max parallel', () {
    final s = LandmarkState();
    final first = cfg.landmarks.values.first; // unlockStars 0
    expect(s.status(cfg, first.id, earnedStars: 0), LandmarkStatus.available);
    final hard = cfg.landmarks.values.firstWhere((d) => d.unlockStars >= 10);
    expect(s.status(cfg, hard.id, earnedStars: 0), LandmarkStatus.locked);
    expect(s.start(cfg, hard.id, earnedStars: 0), StartCheck.locked);
    expect(s.start(cfg, 'nope', earnedStars: 99), StartCheck.unknown);
    expect(s.start(cfg, first.id, earnedStars: 0), StartCheck.ok);
    expect(s.status(cfg, first.id, earnedStars: 0), LandmarkStatus.building);
    expect(s.start(cfg, first.id, earnedStars: 0), StartCheck.alreadyBuilding);
    final second = cfg.landmarks.values.elementAt(1);
    expect(s.start(cfg, second.id, earnedStars: 99), StartCheck.ok);
    final third = cfg.landmarks.values.elementAt(2);
    expect(s.start(cfg, third.id, earnedStars: 99), StartCheck.tooManyBuilding);
    expect(s.buildingCount, 2);
  });

  test('a landmark goes through all its stages: price, build time, bonus per finished stage', () {
    final s = LandmarkState();
    final d = cfg.landmarks.values.first;
    final key = d.effects.keys.first;
    double prevPrice = 0;
    for (var stage = 1; stage <= d.stageCount; stage++) {
      final q = s.quote(cfg, d.id)!;
      expect(q.coinHours, d.stages[stage - 1].coinHours);
      expect(q.coinHours, greaterThan(prevPrice));
      prevPrice = q.coinHours;
      expect(s.start(cfg, d.id, earnedStars: 0), StartCheck.ok);
      // not finished a second early, finished at the end
      expect(s.tick(cfg, d.stages[stage - 1].workSeconds - 1.0), isEmpty);
      expect(s.effect(cfg, key), closeTo(d.effects[key]! * (stage - 1), 1e-9));
      final done = s.tick(cfg, 1.5);
      expect(done.length, 1);
      expect(done.first.stage, stage);
      expect(done.first.complete, stage == d.stageCount);
      expect(s.effect(cfg, key), closeTo(d.effects[key]! * stage, 1e-9));
    }
    expect(s.status(cfg, d.id, earnedStars: 0), LandmarkStatus.complete);
    expect(s.quote(cfg, d.id), isNull);
    expect(s.start(cfg, d.id, earnedStars: 0), StartCheck.complete);
  });

  test('discount lowers the quote and is clamped; speed up costs gems per started minute', () {
    final s = LandmarkState();
    final d = cfg.landmarks.values.first;
    final full = s.quote(cfg, d.id)!;
    final disc = s.quote(cfg, d.id, discountPct: 10)!;
    expect(disc.coinHours, closeTo(full.coinHours * 0.9, 0.01));
    expect(s.quote(cfg, d.id, discountPct: 999)!.coinHours, closeTo(full.coinHours * 0.5, 0.01));
    expect(s.speedUpCost(cfg, d.id), isNull);
    s.start(cfg, d.id, earnedStars: 0); // 300 s
    expect(s.speedUpCost(cfg, d.id), 5);
    s.tick(cfg, 241); // 59 s left
    expect(s.speedUpCost(cfg, d.id), 1);
    final fin = s.finishNow(cfg, d.id)!;
    expect(fin.stage, 1);
    expect(s.stagesDone(d.id), 1);
    expect(s.finishNow(cfg, d.id), isNull);
    expect(s.tick(cfg, 0), isEmpty);
  });

  test('save round trip, unknown ids dropped, stage counts clamped', () {
    final s = LandmarkState();
    final d = cfg.landmarks.values.first;
    s.start(cfg, d.id, earnedStars: 0);
    s.tick(cfg, 100);
    s.projects['ghost'] = LandmarkProject()..stagesDone = 2;
    final j = json.decode(json.encode(s.toJson())) as Map<String, dynamic>;
    final back = LandmarkState.fromJson(j);
    expect(back.projects[d.id]!.building, isTrue);
    expect(back.projects[d.id]!.remainingSec, closeTo(200, 1e-9));
    back.projects[d.id]!.stagesDone = 99;
    back.sanitize(cfg);
    expect(back.projects.containsKey('ghost'), isFalse);
    expect(back.stagesDone(d.id), d.stageCount);
    expect(back.projects[d.id]!.building, isFalse);
    expect(LandmarkState.fromJson(null).projects, isEmpty);
  });
}
