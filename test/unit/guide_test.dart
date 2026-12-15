import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// REWORK_PLAN 4.5: the guided start (6 steps), skippable, only for a brand-new game.
void main() {
  final cfg = loadCfg();

  GameEngine guided() {
    final s = GameState(cfg)..guide = 0;
    s.coins = 1e12;
    return makeEngine(cfg, state: s, flatCity: false);
  }

  test('a brand-new game starts the guide, an old save or a plain state never does', () async {
    final fresh = await GameSave(cfg, MemorySaveStore()).load();
    expect(fresh.guide, 0);
    expect(GameState(cfg).guide, 6);
    final old = GameState.fromJson(cfg, (json.decode(json.encode(GameState(cfg).toJson())) as Map<String, dynamic>)..remove('gd'));
    expect(old.guide, 6, reason: 'a published save has no guide field: it is done');
  });

  test('six steps: collect, house, park beside it, neighbour, fire, first goal; the park is buildable only for step 2', () {
    final e = guided();
    expect(e.guideActive, isTrue);
    expect(e.guideStep, 0);
    e.s.stats.collected = 1;
    tickFor(e, 0.5);
    expect(e.guideStep, 1);
    tickFor(e, 0.5);
    final plot = e.guideParcel;
    expect(plot, greaterThanOrEqualTo(0));
    expect(e.startBuild(plot, 'park'), isFalse, reason: 'the park is locked before step 2');
    expect(e.startBuild(plot, 'house'), isTrue);
    tickFor(e, 3);
    expect(e.guideStep, 2);
    tickFor(e, 0.5);
    final park = e.guideParcel;
    expect(e.crewViewForTest.neighborsOf(plot), contains(park), reason: 'the park plot touches the house');
    expect(e.startBuild(park, 'park'), isTrue);
    tickFor(e, 3);
    expect(e.guideStep, 3);
    tickFor(e, 0.5);
    expect(e.pendingRequest, isNotNull, reason: 'the first neighbour comes at once');
    expect(e.guideParcel, e.requestParcel);
    expect(e.answerRequest(0) || e.answerRequest(1), isTrue);
    tickFor(e, 0.5);
    expect(e.guideStep, 4);
    tickFor(e, 2);
    expect(e.crews!.incidents, hasLength(1));
    expect(e.crews!.incidents.first.kind, 'fire');
    expect(e.dispatchCrew(e.crews!.incidents.first.id), isTrue);
    tickFor(e, 40);
    expect(e.guideStep, 5);
    e.s.questsClaimed++;
    tickFor(e, 0.5);
    expect(e.guideActive, isFalse);
    expect(e.s.guide, 6);
  });

  test('skip ends it at once and nothing of it comes back', () {
    final e = guided();
    e.skipGuide();
    expect(e.guideActive, isFalse);
    expect(e.guideParcel, -1);
    tickFor(e, 30);
    expect(e.pendingRequest, isNull);
    expect(e.crews!.incidents, isEmpty);
    final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
    expect(back.guide, 6);
  });

  test('the step survives a save', () {
    final e = guided();
    e.s.stats.collected = 1;
    tickFor(e, 1);
    final back = GameState.fromJson(cfg, json.decode(json.encode(e.s.toJson())) as Map<String, dynamic>);
    expect(back.guide, 1);
  });
}
