import 'dart:ui' show Offset;

import '../game/city.dart';
import '../game/engine.dart';
import '../game/quests.dart';

/// Where the map camera should look when the player taps a quest card, an alert banner / toast, or when a system
/// (the P3 disasters) asks for attention. `HomeScreenState.focusTarget` turns it into a camera move.
sealed class FocusTarget {
  const FocusTarget();
}

/// A point of the stage frame (px), e.g. a plot focus or a parcel anchor.
class FocusPoint extends FocusTarget {
  const FocusPoint(this.frame);
  final Offset frame;
}

/// An income plot (lane index of the stage).
class FocusLane extends FocusTarget {
  const FocusLane(this.lane);
  final int lane;
}

/// A city parcel (index of `assets/stages/stageN/city.json`).
class FocusParcel extends FocusTarget {
  const FocusParcel(this.index);
  final int index;
}

/// A district: its "for sale" sign, or its centre when it is already bought.
class FocusDistrict extends FocusTarget {
  const FocusDistrict(this.id);
  final String id;
}

/// A city problem (parcel or lane it is anchored to).
class FocusProblem extends FocusTarget {
  const FocusProblem(this.id);
  final String id;
}

/// What a quest card points at, null when the quest has no place on the map (coins, gold, combo, collect, VIP,
/// automation, total earned, and city quests of a stage without a city).
///
/// - upgrade: the plot; final: the first plot below the stage cap;
/// - build / level / population: the first free parcel the building fits ([GameEngine.suggestParcel]), else the
///   first building of that type that can still grow, else the sign of a district for sale;
/// - coverage / satisfaction (need quests): the same for the building that serves the need (satisfaction: the
///   worst served need), else the first owned parcel;
/// - district: that district's sign.
FocusTarget? questFocusTarget(GameEngine e, QuestDef d) {
  final g = d.goal;
  switch (d.type) {
    case QuestType.upgrade:
      return d.lane >= 0 && d.lane < e.lanes ? FocusLane(d.lane) : null;
    case QuestType.finalStage:
      final st = e.cfg.stage(e.stage);
      for (var i = 0; i < e.s.levels.length; i++) {
        if (e.s.levels[i] < st.capOf(i)) return FocusLane(i);
      }
      return null;
    case QuestType.build:
    case QuestType.level:
      if (g == null || !e.hasCity) return null;
      return _typeTarget(e, [g.building], minLevel: d.type == QuestType.level ? g.level : 0);
    case QuestType.population:
      if (!e.hasCity) return null;
      return _typeTarget(e, [for (final b in e.cityCfg!.buildings) if (b.isHouse) b.id]);
    case QuestType.coverage:
      if (g == null || !e.hasCity) return null;
      return _needTarget(e, g.need);
    case QuestType.satisfaction:
      if (!e.hasCity) return null;
      NeedView? worst;
      for (final n in e.needs) {
        if (n.id == CityNeed.housing) continue;
        if (worst == null || n.coverage < worst.coverage) worst = n;
      }
      return worst == null ? null : _needTarget(e, worst.id);
    case QuestType.district:
      return g == null || !e.hasCity ? null : FocusDistrict(g.district);
    default:
      return null;
  }
}

FocusTarget? _needTarget(GameEngine e, String need) {
  final types = [for (final b in e.cityCfg!.buildings) if (b.need == need) b.id];
  final t = _typeTarget(e, types);
  if (t != null) return t;
  for (final p in e.parcels) {
    if (p.districtOwned) return FocusParcel(p.index);
  }
  return null;
}

/// Free parcel for the first of [types] that fits somewhere; else a standing building of those types that is below
/// [minLevel] (or below its max level when 0); else the sign of the first district that is for sale.
FocusTarget? _typeTarget(GameEngine e, List<String> types, {int minLevel = 0}) {
  for (final t in types) {
    final free = e.suggestParcel(t);
    if (free != null) return FocusParcel(free);
  }
  for (final p in e.parcels) {
    if (p.type == null || !types.contains(p.type) || !p.districtOwned) continue;
    final limit = minLevel > 0 ? minLevel : p.maxLevel;
    if (p.level < limit) return FocusParcel(p.index);
  }
  for (final d in e.districts) {
    if (d.unlocked && !d.owned) return FocusDistrict(d.id);
  }
  return null;
}
