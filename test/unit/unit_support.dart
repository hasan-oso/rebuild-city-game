// Shared helpers for the pure-logic unit tests. Not a test file itself.
// Rule: never hard-code balance numbers here; derive them from EconomyConfig / Economy.
// No UI imports on purpose: these tests must compile while the UI is being rewritten.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/game/state.dart';

EconomyConfig loadCfg({bool graph = true, bool gates = false, bool tables = false}) => loadCfgImpl(graph: graph, gates: gates, tables: tables);

/// The shipped config; with [graph] false the cities lose their neighbour graph, i.e. the rules of a city without
/// adjacency (strict zones, global service coverage) that the old unit tests describe.
EconomyConfig loadCfgImpl({bool graph = true, bool gates = false, bool tables = false}) {
  // [tables] false: the R8 lane tables of stage 1 (finer late steps, assets/config/stage1.json `costs`/`incomes`, city1.json `laneOldLevels`)
  // are removed, so the lanes follow the published formulas (baseCost * growth^level, income = base * level * milestones, 10 levels)
  // that the old unit tests describe. The tables have their own test (r8_lane_tables_test.dart).
  // [gates] false: the lane-level gates of stage 1 (levels wait for finished city buildings) are removed, because
  // the old unit tests describe the lane mechanics alone. The gates have their own test (level_gates_test.dart).
  const dir = 'assets/config';
  String rd(String n) => File('$dir/$n').readAsStringSync();
  String strip(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    m.remove('neighbors');
    return json.encode(m);
  }
  String noGates(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    m.remove('levelGates');
    return json.encode(m);
  }
  String noTables(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    final mig = m['migration'] as Map<String, dynamic>?;
    final maps = mig?['levelMaps'] as List?;
    if (maps == null) return c;
    for (final b in m['buildings'] as List) {
      (b as Map<String, dynamic>).remove('costs');
      b.remove('incomes');
    }
    for (final q in m['quests'] as List) {
      if ((q as Map<String, dynamic>)['type'] == 'upgrade') {
        final lane = (q['lane'] as num).toInt(), lv = (q['level'] as num).toInt();
        q['level'] = (maps[lane] as List).lastIndexWhere((x) => (x as num) <= lv);
      }
    }
    m['cap'] = (maps[0] as List).length - 1;
    mig!.remove('levelMaps');
    return json.encode(m);
  }
  String noLaneMap(String c) {
    final m = json.decode(c) as Map<String, dynamic>;
    m.remove('laneOldLevels');
    return json.encode(m);
  }
  final eco = rd('economy.json');
  final n = (json.decode(eco) as Map<String, dynamic>)['stageCount'] as int;
  return EconomyConfig.fromJsonStrings(
    eco,
    [for (var i = 1; i <= n; i++) () { final s = tables ? rd('stage$i.json') : noTables(rd('stage$i.json')); return gates ? s : noGates(s); }()],
    story: rd('story.json'),
    achievements: rd('achievements.json'),
    cities: [for (var i = 1; i <= n; i++) () { final c = tables ? rd('city$i.json') : noLaneMap(rd('city$i.json')); return graph ? c : strip(c); }()],
    managers: rd('managers.json'),
    council: rd('council.json'),
    region: rd('region.json'),
    adjacency: rd('adjacency.json'),
    requests: rd('requests.json'),
    challenges: rd('challenges.json'),
    landmarks: rd('landmarks.json'),
    newTerm: rd('new_term.json'),
  );
}


/// Relative-tolerance matcher for floating point money values.
Matcher near(num expected, [double rel = 1e-9]) => closeTo(expected, expected.abs() * rel + 1e-9);

/// Seeded engine at the start of [stage]; disposed automatically at the end of the test.
GameEngine makeEngine(
  EconomyConfig cfg, {
  int seed = 1,
  int stage = 0,
  double? coins,
  GameState? state,
  void Function(GameState s)? setup,

  /// The shown satisfaction starts at the 60 of a new city and then moves with inertia, so the income multiplier
  /// drifts. Income / automation tests want a constant one: [flatCity] pins it where it starts (city tests: false).
  bool flatCity = true,
  dynamic ads,
}) {
  final s = state ?? GameState(cfg, stage: stage);
  if (coins != null) s.coins = coins;
  setup?.call(s);
  final e = GameEngine(cfg, s, rng: math.Random(seed), ads: ads);
  addTearDown(e.dispose);
  if (flatCity && e.hasCity) e.pinSatisfaction(s.city.sat >= 0 ? s.city.sat : e.cityCfg!.startSatisfaction);
  return e;
}

/// Records every event the engine emits (synchronous stream).
List<GameEvent> record(GameEngine e) {
  final out = <GameEvent>[];
  final sub = e.events.listen(out.add);
  addTearDown(sub.cancel);
  return out;
}

/// Advances game time in small fixed steps.
void tickFor(GameEngine e, double seconds, {double dt = 0.1, void Function()? each}) {
  var left = seconds;
  while (left > 1e-9) {
    final d = math.min(dt, left);
    e.tick(d);
    left -= d;
    each?.call();
  }
}

/// Makes every lane of the stage's state built at [level] (default 1 = just built).
void buildAll(GameState s, [int level = 1]) {
  for (var b = 0; b < s.levels.length; b++) {
    s.levels[b] = level;
  }
}

/// Visible (non-null) quest slot indexes.
List<int> visibleSlots(GameEngine e) => [
      for (var i = 0; i < kQuestSlots; i++)
        if (e.s.slots[i] != null) i,
    ];

/// Mutates the state so that the quest in [v] is complete (without claiming it).
void satisfy(GameEngine e, QuestView v) {
  final s = e.s;
  final d = v.def;
  final slot = s.slots[v.slot]!;
  switch (d.type) {
    case QuestType.upgrade:
      s.levels[d.building] = math.max(s.levels[d.building], d.target.round());
    case QuestType.collect:
      s.stats.collected += d.target.ceil();
    case QuestType.vip:
      s.stats.vipServed += d.target.ceil();
    case QuestType.gold:
      s.stats.goldCollected += d.target.ceil();
    case QuestType.combo:
      slot.best = math.max(slot.best, d.target.ceil());
    case QuestType.total:
      s.totalEarned = math.max(s.totalEarned, d.target);
    case QuestType.build ||
          QuestType.population ||
          QuestType.satisfaction ||
          QuestType.coverage ||
          QuestType.district ||
          QuestType.level:
      forceGoal(e, d.goal!);
    case QuestType.finalStage:
      for (var b = 0; b < s.levels.length; b++) {
        s.levels[b] = e.cap;
      }
      for (final g in e.rules.finalGoals) {
        forceGoal(e, g);
      }
      // The finale disaster is over (its leftover satisfaction penalty would break the held satisfaction goal).
      if (e.disaster.hasActiveDisaster) e.disaster.active = null;
      makeContent(e);
      for (final g in e.rules.finalGoals) {
        if (g.type == GoalType.satisfaction) s.city.held[g.min] = g.seconds + 1.0;
      }
      e.disaster.stageClimacticResolved = true;
  }
}

// ---- city helpers (tests force the city state directly, then call refreshCity) ----

/// Puts a finished [type] at [level] on a free parcel (buying every district if the owned ones are full).
/// Returns the parcel, or -1 when no parcel fits.
int place(GameEngine e, String type, [int level = 1]) {
  final c = e.cityCfg!;
  final t = c.type(type)!;
  final city = e.s.city;
  int find(bool owned) {
    // A lot of the type's own zone first; then, in a city tested WITHOUT its neighbour graph (strict zones, e.g. town 2
    // whose utility caps exceed its utility lots), any free lot of a size that fits.
    for (final strict in c.softZones ? [true] : [true, false]) {
      for (var i = 0; i < city.parcels.length; i++) {
        final pc = c.parcels[i];
        if (city.parcels[i].state != ParcelState.empty) continue;
        if (strict ? !t.fitsParcel(pc) : !t.fitsSize(pc)) continue;
        if (owned && !city.owns(pc.district)) continue;
        return i;
      }
    }
    return -1;
  }

  var i = find(true);
  if (i < 0) {
    city.districts.addAll([for (final d in c.districts) d.id]);
    i = find(true);
  }
  if (i < 0) return -1;
  city.parcels[i]
    ..type = type
    ..level = level.clamp(1, t.maxLevel)
    ..state = ParcelState.built
    ..progress = 0;
  e.refreshCity();
  return i;
}

/// Adds max-level houses until the housing capacity reaches [capacity].
void fillHouses(GameEngine e, double capacity) {
  e.refreshCity();
  final house = e.cityCfg!.servingTypes(CityNeed.housing).first;
  for (var guard = 0; guard < 60 && e.housingCapacity < capacity; guard++) {
    if (place(e, house.id, house.maxLevel) < 0) break;
  }
  // A zone has few parcels: raise the houses that stand before giving up.
  for (final p in e.s.city.parcels) {
    if (e.housingCapacity >= capacity) break;
    if (p.type == house.id && p.level > 0) p.level = house.maxLevel;
    e.refreshCity();
  }
}

/// Adds max-level buildings serving [need] until its coverage reaches [ratio].
void cover(GameEngine e, String need, double ratio) {
  e.refreshCity();
  final t = e.cityCfg!.servingTypes(need).firstOrNull;
  // A need no building serves yet (or at all in this stage) does not exist: nothing to cover.
  double cov() => e.needs.where((n) => n.id == need).firstOrNull?.coverage ?? double.infinity;
  if (t == null) return;
  for (var guard = 0; guard < 60 && cov() < ratio; guard++) {
    if (place(e, t.id, t.maxLevel) < 0) break;
  }
}

/// A content city: homes for everybody who wants to live here, every service covered, indicators settled at 100,
/// no problems, fair rent.
void makeContent(GameEngine e) {
  if (e.cityCfg == null) return;
  final city = e.s.city;
  e.refreshCity();
  fillHouses(e, e.populationDemand + 1.0);
  for (final n in CityNeed.services) {
    cover(e, n, 1.0);
  }
  city.problems.clear();
  city.policy = RentPolicy.fair;
  for (var i = 0; i < city.ind.length; i++) {
    city.ind[i] = 100;
  }
  // The shown satisfaction is already at what the content city calls for (no pin, no rise to wait for).
  e.pinSatisfaction(null);
  e.refreshCity();
  city.sat = e.satisfactionTarget;
  e.refreshCity();
}

/// Settles the shown satisfaction at its target (tests that read it right after forcing the city state).
void settleSatisfaction(GameEngine e) {
  e.pinSatisfaction(null);
  e.s.city.sat = e.satisfactionTarget;
  e.refreshCity();
}

/// Forces the city so that [g] is met.
void forceGoal(GameEngine e, CityGoal g) {
  final city = e.s.city;
  if (e.cityCfg == null) return;
  switch (g.type) {
    case GoalType.build:
      for (var guard = 0; guard < 40 && city.countOf(g.building) < g.count; guard++) {
        if (place(e, g.building) < 0) break;
      }
    case GoalType.level:
      if (city.maxLevelOf(g.building) < g.level) {
        final i = city.parcels.indexWhere((p) => p.type == g.building);
        if (i >= 0) {
          city.parcels[i]
            ..level = g.level
            ..state = ParcelState.built
            ..progress = 0;
        } else {
          place(e, g.building, g.level);
        }
      }
    case GoalType.population:
      fillHouses(e, g.count.toDouble());
      if (city.population < g.count) city.population = g.count.toDouble();
    case GoalType.satisfaction:
      makeContent(e);
      city.held[g.min] = g.seconds + 1.0;
    case GoalType.coverage:
      cover(e, g.need, g.min / 100);
      // P2: the types are capped per stage, so a crowded city cannot always be covered by building more: fewer
      // people (need = population x share) cover the same buildings better.
      for (var guard = 0; guard < 60 && e.cityCfg!.servingTypes(g.need).isNotEmpty; guard++) {
        e.refreshCity();
        final n = e.needs.where((v) => v.id == g.need).firstOrNull;
        if (n == null || n.coverage >= g.min / 100) break;
        city.population = math.max(1.0, city.population * 0.85);
      }
    case GoalType.district:
      city.districts.add(g.district);
    case GoalType.surviveDisaster:
      e.disaster.disastersSurvived = math.max(e.disaster.disastersSurvived, g.count);
    case GoalType.disasterDamage:
      e.disaster.disastersSurvived = math.max(e.disaster.disastersSurvived, 1);
      e.disaster.lastDisasterDamage = g.min.toDouble();
  }
  e.refreshCity();
}

/// Satisfies and claims every normal quest of the current stage, asserting the slot rules on the way.
/// Returns the quest indexes in the order they were claimed.
List<int> claimAllNormal(GameEngine e) {
  final normal = e.stageQuests.length - 1;
  final claimedIdx = <int>[];
  for (var guard = 0; guard < 200 && e.s.questsClaimed < normal; guard++) {
    final vis = visibleSlots(e);
    expect(vis, isNotEmpty, reason: 'a normal quest must always be available');
    expect(vis.length, lessThanOrEqualTo(kQuestSlots));
    for (final i in vis) {
      expect(e.stageQuests[e.s.slots[i]!.index].isFinal, isFalse,
          reason: 'final quest must stay hidden until all normal quests are claimed');
    }
    expect(e.finalQuestLocked, isTrue);
    final slot = vis.first;
    final idx = e.s.slots[slot]!.index;
    satisfy(e, e.questView(slot)!);
    final v = e.questView(slot)!;
    expect(v.done, isTrue, reason: 'quest $idx ${e.stageQuests[idx].type} ${e.stageQuests[idx].goal?.type} ${e.stageQuests[idx].goal?.building} ${[for (final p in e.s.city.parcels) '${p.type}${p.level}']}');
    expect(e.claimQuest(slot), v.reward);
    claimedIdx.add(idx);
  }
  expect(e.s.questsClaimed, normal);
  return claimedIdx;
}

/// Plays the current stage to the "Next stage" button: all normal quests, then the final quest.
/// Leaves `stageReady` true; the caller decides when to call advanceStage().
void completeStage(GameEngine e) {
  claimAllNormal(e);
  final vis = visibleSlots(e);
  expect(vis, hasLength(1));
  final v = e.questView(vis.single)!;
  expect(v.def.isFinal, isTrue);
  satisfy(e, v);
  expect(e.questView(vis.single)!.done, isTrue);
  e.tick(0.5); // the engine notices the finished final quest
  expect(e.stageReady, isTrue);
}

void expectSameQuests(List<QuestDef> a, List<QuestDef> b) {
  expect(a.length, b.length);
  for (var i = 0; i < a.length; i++) {
    expect(a[i].type, b[i].type, reason: 'quest $i type');
    expect(a[i].target, b[i].target, reason: 'quest $i target');
    expect(a[i].building, b[i].building, reason: 'quest $i building');
  }
}

/// A customer parked on a lane (for VIP tests); it does not move noticeably.
Customer parkedCustomer(int id, int lane, {bool vip = false}) => Customer(id, lane, 0, vip, 1, 0.0001, 0.5);
