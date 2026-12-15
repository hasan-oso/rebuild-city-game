import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/quests.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';

/// Every text the Mayor Campaign UI shows is an ARB key with a lookup in texts.dart, in all three languages.
void main() {
  final cities = [
    for (var n = 1; n <= 3; n++) json.decode(File('assets/config/city$n.json').readAsStringSync()) as Map<String, dynamic>,
  ];
  const locales = ['en', 'ar', 'tr'];

  void filled(String loc, String what, String t) {
    expect(t.trim(), isNotEmpty, reason: '$loc $what');
    expect(t.contains('{'), isFalse, reason: '$loc $what "$t" has an unfilled placeholder');
  }

  test('every building, need, district, mood, problem line resolves in en, ar and tr', () {
    for (final loc in locales) {
      final l = lookupAppLocalizations(Locale(loc));
      for (final c in cities) {
        for (final b in c['buildings'] as List) {
          final id = b['id'] as String;
          expect(buildingTypeName(l, id), isNot(id), reason: '$loc bld_${id}_name');
          expect(buildingTypeDesc(l, id), isNot(id), reason: '$loc bld_${id}_desc');
          expect(buildingTypeName(l, 'bld_${id}_name'), buildingTypeName(l, id));
        }
        for (final kind in ((c['problems'] as Map)['kinds'] as Map).keys) {
          for (final key in ['prob_${kind}_name', 'prob_${kind}_desc']) {
            expect(probText(l, key), isNot(key), reason: '$loc $key');
            expect(probText(l, key).trim(), isNotEmpty);
          }
        }
      }
      for (final n in CityNeed.all) {
        expect(needName(l, n), isNot(n), reason: '$loc need_$n');
      }
      for (final z in CityZone.all) {
        expect(zoneName(l, z), isNot(z), reason: '$loc zone_$z');
      }
      for (final d in [kCoreDistrict, ...kDistricts]) {
        expect(districtName(l, d), isNot(d), reason: '$loc district_$d');
      }
      final moods = {for (var m = 0; m < 5; m++) moodText(l, m)};
      expect(moods.length, 5, reason: '$loc five different mood verdicts');
      for (final m in moods) {
        filled(loc, 'mood', m);
      }
      for (final p in RentPolicy.values) {
        expect(rentPolicyName(l, p).trim(), isNotEmpty, reason: '$loc ${p.name}');
      }
    }
  });

  test('every advice sentence is filled (no placeholder left) in en, ar and tr', () {
    const keys = [
      'advice_build_1', 'advice_build_2', 'advice_build_3', 'advice_build_4', 'advice_build_5', 'advice_build_6', //
      'advice_need_power', 'advice_need_water', 'advice_need_safety', 'advice_need_fire',
      'advice_upgrade_1', 'advice_upgrade_2', 'advice_district_1', 'advice_district_2',
      'advice_problem_1', 'advice_problem_2', 'advice_problem_3', 'advice_problem_4', 'advice_problem_5',
      'advice_policy_1', 'advice_policy_2', 'advice_policy_3',
    ];
    for (final loc in locales) {
      final l = lookupAppLocalizations(Locale(loc));
      for (final k in keys) {
        final a = AdviceView(kind: 'build', type: 'school', district: 'east', urgency: 0.5, textKey: k, args: const {'count': 12, 'pct': 40, 'level': 3});
        final t = adviceText(l, a);
        expect(t, isNot(k), reason: '$loc $k');
        filled(loc, k, t);
      }
      expect(adviceText(l, const AdviceView(kind: 'build', urgency: 0, textKey: 'nope')), 'nope', reason: 'unknown keys pass through');
    }
  });

  test('every goal / scenario step of every stage has a text (build, level, population, satisfaction, coverage, district)', () {
    for (final loc in locales) {
      final l = lookupAppLocalizations(Locale(loc));
      for (var stage = 0; stage < 3; stage++) {
        final e = newEngine();
        if (stage > 0) e.startStage(stage);
        for (final d in e.stageQuests) {
          final t = questTitle(l, e.cfg, d, stage);
          filled(loc, 'stage $stage ${d.type.name}', t);
          expect(questIcon(d.type), isNotNull);
        }
        for (final g in e.finalGoals) {
          filled(loc, 'final goal ${g.textKey}', g.goal == null ? l.questFinal(e.cap) : goalText(l, g.goal!));
        }
      }
    }
    // the six city quest types all map to a text
    for (final t in QuestType.values) {
      expect(questIcon(t), isNotNull);
    }
  });

  test('the hub, build menu, land, budget and event texts exist in every language and format (placeholders filled)', () {
    for (final loc in locales) {
      final x = lookupAppLocalizations(Locale(loc));
      final all = <String>[
        x.mayorTitle,
        x.hubTabStatus,
        x.hubTabBuildings,
        x.hubTabLand,
        x.hubTabPolicy,
        x.hubTabGoals,
        x.hubSatisfaction,
        x.hubSatisfactionPct(61),
        x.hubResidents(120, 130),
        x.hubDevelopTitle,
        x.hubShowMe,
        x.hubNothingToDo,
        x.hubNeedsTitle,
        x.hubServed(35, 64),
        x.hubNoFreeParcel,
        x.hubBuilt(3),
        x.hubFreeParcels(4),
        x.bldServes(35),
        x.bldUpkeepPerSec('0.5'),
        x.bldCapacityLabel,
        x.bldBudgetPerSec('+0.2'),
        x.buildHereTitle,
        x.buildSizeS,
        x.buildSizeL,
        x.buildNoTypes,
        x.upgradeToLevel(2),
        x.parcelBuilding,
        x.parcelUpgrading(3),
        x.landIntro,
        x.landParcels(3),
        x.landBuy,
        x.landOwned,
        x.lock_quests(4),
        x.budgetTitle,
        x.budgetBalance('-0.3'),
        x.budgetDeficitNote,
        x.budgetSurplusNote,
        x.budgetUnderfunded,
        x.goalsStepsTitle,
        x.goalsFinalTitle,
        x.goalsCurrent,
        x.toastBuildStarted('School'),
        x.toastUpgradeStarted('School', 2),
        x.bannerBuilt('School'),
        x.bannerUpgraded('School', 2),
        x.bannerDistrict('East'),
        x.bannerUnderfunded,
        x.bannerFunded,
        x.guideTipCity1,
        x.guideTipCity2,
        x.guideTipCity3,
        x.cityStarsLabel(3),
        x.cityIncomeMult('1.12'),
        x.cityProblemsTitle,
        x.citySolve,
        x.cityFixedBy('X'),
        x.cityRentPerSec('1.5'),
        x.cityRentPolicy,
        x.cityPolicyEffect('0.6', '+8'),
        x.cityThanks,
        x.cityBannerProblem('P'),
        x.cityBannerPopulation(150),
        x.cityBannerStars(4),
      ];
      for (final t in all) {
        filled(loc, 'text', t);
      }
      for (var i = 0; i < 9; i++) {
        filled(loc, 'tip $i', guideTipText(x, 0, i));
        expect(guideTipText(x, 2, i), isNotEmpty);
      }
    }
    expect(lookupAppLocalizations(const Locale('en')).cityIncomeMult('1.12'), 'Income ×1.12');
  });

  test('no UI text goes through toUpperCase (Turkish dotted / dotless i)', () {
    for (final f in [
      'city_hub', 'city_widgets', 'build_menu', 'land_dialog', 'hud', 'main_hud', 'disaster_banner', 'home_screen', 'milestone_banner', 'texts',
    ]) {
      expect(File('lib/ui/$f.dart').readAsStringSync().contains('.toUpperCase('), isFalse, reason: f);
    }
    expect(File('lib/stage/city_layer.dart').readAsStringSync().contains('.toUpperCase('), isFalse);
  });

  test('no gameplay number lives in the city UI: prices, times and capacities come from the engine views', () {
    // the UI files may format numbers but never hold the economy (no building price / time table in Dart)
    for (final f in ['city_hub', 'build_menu', 'land_dialog']) {
      final s = File('lib/ui/$f.dart').readAsStringSync();
      expect(RegExp(r"costMinutes|buildSeconds|minCost").hasMatch(s), isFalse, reason: f);
    }
  });
}
