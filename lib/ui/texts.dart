import '../art/icon_art.dart';
import '../game/config.dart';
import '../game/city.dart' show AdviceView, CityGoal, GoalType, RentPolicy;
import '../game/format.dart';
import '../game/ids.dart';
import '../game/quests.dart';
import '../l10n/gen/app_localizations.dart';

String buildingName(AppLocalizations l, BuildingId id) => switch (id) {
      BuildingId.bakery => l.buildingBakery,
      BuildingId.market => l.buildingMarket,
      BuildingId.well => l.buildingWell,
      BuildingId.school => l.buildingSchool,
      BuildingId.hospital => l.buildingHospital,
      BuildingId.library => l.buildingLibrary,
      BuildingId.bank => l.buildingBank,
      BuildingId.hotel => l.buildingHotel,
      BuildingId.mall => l.buildingMall,
      BuildingId.factory => l.buildingFactory,
      BuildingId.stadium => l.buildingStadium,
      BuildingId.tower => l.buildingTower,
    };

String stageName(AppLocalizations l, int stage) => switch (stage) {
      0 => l.stageName1,
      1 => l.stageName2,
      _ => l.stageName3,
    };

String upgradeName(AppLocalizations l, String key) => key;

String questTitle(AppLocalizations l, EconomyConfig cfg, QuestDef d, int stage) {
  switch (d.type) {
    case QuestType.upgrade:
      final name = buildingName(l, cfg.stages[stage].buildings[d.building].id);
      return d.target <= 1 ? l.questBuild(name) : l.questUpgrade(name, d.target.round());
    case QuestType.collect:
      return l.questCollect(d.target.round());
    case QuestType.vip:
      return l.questVip(d.target.round());
    case QuestType.total:
      return l.questTotal(fmtNum(d.target));
    case QuestType.gold:
      return l.questGold(d.target.round());
    case QuestType.combo:
      return l.questCombo(d.target.round());
    case QuestType.build:
    case QuestType.population:
    case QuestType.satisfaction:
    case QuestType.coverage:
    case QuestType.district:
    case QuestType.level:
      final g = d.goal;
      return g == null ? '' : goalText(l, g);
    case QuestType.finalStage:
      final st = cfg.stages[stage];
      return {for (var i = 0; i < st.lanes; i++) st.capOf(i)}.length > 1 ? l.questFinalTop : l.questFinal(st.cap);
  }
}

/// Text of a city goal (scenario step or final objective): `quest_<type>`.
String goalText(AppLocalizations l, CityGoal g) => switch (g.type) {
      GoalType.build => l.quest_build(buildingTypeName(l, g.building), g.count),
      GoalType.level => l.quest_level(buildingTypeName(l, g.building), g.level),
      GoalType.population => l.quest_population(g.count),
      GoalType.satisfaction => l.quest_satisfaction(g.min.round(), g.seconds.round()),
      GoalType.coverage => l.quest_coverage(needName(l, g.need), g.min.round()),
      GoalType.district => l.quest_district(districtName(l, g.district)),
      GoalType.disasterDamage => l.quest_disasterDamage(g.min),
      _ => '',
    };

GameIcon questIcon(QuestType t) => switch (t) {
      QuestType.upgrade => GameIcon.upgrade,
      QuestType.collect => GameIcon.coin,
      QuestType.vip => GameIcon.crown,
      QuestType.total => GameIcon.star,
      QuestType.gold => GameIcon.goldCoin,
      QuestType.combo => GameIcon.speed,
      QuestType.build => GameIcon.build,
      QuestType.population => GameIcon.manager,
      QuestType.satisfaction => GameIcon.star,
      QuestType.coverage => GameIcon.shield,
      QuestType.district => GameIcon.fit,
      QuestType.level => GameIcon.upgrade,
      QuestType.finalStage => GameIcon.trophy,
    };

/// Story texts: beat titles / pages are named by ARB key in assets/config/story.json.
/// (Generated from the keys of story.json; the test in test/ui/story_ui_test.dart checks every key resolves.)
String storyText(AppLocalizations l, String key) => switch (key) {
      'storyT_intro' => l.storyT_intro,
      'story_intro_1' => l.story_intro_1,
      'story_intro_2' => l.story_intro_2,
      'storyT_intro_later' => l.storyT_intro_later,
      'story_intro_later_1' => l.story_intro_later_1,
      'story_intro_later_2' => l.story_intro_later_2,
      'storyT_s1_start' => l.storyT_s1_start,
      'story_s1_start_1' => l.story_s1_start_1,
      'storyT_s1_market' => l.storyT_s1_market,
      'story_s1_market_1' => l.story_s1_market_1,
      'storyT_s1_hub' => l.storyT_s1_hub,
      'story_s1_hub_1' => l.story_s1_hub_1,
      'story_s1_hub_2' => l.story_s1_hub_2,
      'storyT_s1_homes' => l.storyT_s1_homes,
      'story_s1_homes_1' => l.story_s1_homes_1,
      'story_s1_homes_2' => l.story_s1_homes_2,
      'storyT_s1_sick' => l.storyT_s1_sick,
      'story_s1_sick_1' => l.story_s1_sick_1,
      'storyT_s1_clinic' => l.storyT_s1_clinic,
      'story_s1_clinic_1' => l.story_s1_clinic_1,
      'story_s1_clinic_2' => l.story_s1_clinic_2,
      'storyT_first_gold' => l.storyT_first_gold,
      'story_first_gold_1' => l.story_first_gold_1,
      'storyT_first_auto' => l.storyT_first_auto,
      'story_first_auto_1' => l.story_first_auto_1,
      'story_first_auto_2' => l.story_first_auto_2,
      'storyT_s1_oven' => l.storyT_s1_oven,
      'story_s1_oven_1' => l.story_s1_oven_1,
      'storyT_s1_q3' => l.storyT_s1_q3,
      'story_s1_q3_1' => l.story_s1_q3_1,
      'story_s1_q3_2' => l.story_s1_q3_2,
      'storyT_s1_school' => l.storyT_s1_school,
      'story_s1_school_1' => l.story_s1_school_1,
      'storyT_first_vip' => l.storyT_first_vip,
      'story_first_vip_1' => l.story_first_vip_1,
      'storyT_combo_4' => l.storyT_combo_4,
      'story_combo_4_1' => l.story_combo_4_1,
      'storyT_s1_land' => l.storyT_s1_land,
      'story_s1_land_1' => l.story_s1_land_1,
      'storyT_s1_well' => l.storyT_s1_well,
      'story_s1_well_1' => l.story_s1_well_1,
      'story_s1_well_2' => l.story_s1_well_2,
      'storyT_s1_people' => l.storyT_s1_people,
      'story_s1_people_1' => l.story_s1_people_1,
      'storyT_s1_happy' => l.storyT_s1_happy,
      'story_s1_happy_1' => l.story_s1_happy_1,
      'storyT_s1_ready' => l.storyT_s1_ready,
      'story_s1_ready_1' => l.story_s1_ready_1,
      'story_s1_ready_2' => l.story_s1_ready_2,
      'story_s1_ready_3' => l.story_s1_ready_3,
      'storyT_s2_start' => l.storyT_s2_start,
      'story_s2_start_1' => l.story_s2_start_1,
      'story_s2_start_2' => l.story_s2_start_2,
      'storyT_s2_hospital' => l.storyT_s2_hospital,
      'story_s2_hospital_1' => l.story_s2_hospital_1,
      'storyT_s2_classes' => l.storyT_s2_classes,
      'story_s2_classes_1' => l.story_s2_classes_1,
      'storyT_s2_school' => l.storyT_s2_school,
      'story_s2_school_1' => l.story_s2_school_1,
      'storyT_s2_library' => l.storyT_s2_library,
      'story_s2_library_1' => l.story_s2_library_1,
      'story_s2_library_2' => l.story_s2_library_2,
      'storyT_s2_q6' => l.storyT_s2_q6,
      'story_s2_q6_1' => l.story_s2_q6_1,
      'story_s2_q6_2' => l.story_s2_q6_2,
      'storyT_s2_land' => l.storyT_s2_land,
      'story_s2_land_1' => l.story_s2_land_1,
      'storyT_s2_waste' => l.storyT_s2_waste,
      'story_s2_waste_1' => l.story_s2_waste_1,
      'storyT_s2_blackout' => l.storyT_s2_blackout,
      'story_s2_blackout_1' => l.story_s2_blackout_1,
      'story_s2_blackout_2' => l.story_s2_blackout_2,
      'storyT_s2_budget' => l.storyT_s2_budget,
      'story_s2_budget_1' => l.story_s2_budget_1,
      'story_s2_budget_2' => l.story_s2_budget_2,
      'storyT_s2_bank' => l.storyT_s2_bank,
      'story_s2_bank_1' => l.story_s2_bank_1,
      'storyT_s2_stars' => l.storyT_s2_stars,
      'story_s2_stars_1' => l.story_s2_stars_1,
      'storyT_s2_ready' => l.storyT_s2_ready,
      'story_s2_ready_1' => l.story_s2_ready_1,
      'story_s2_ready_2' => l.story_s2_ready_2,
      'story_s2_ready_3' => l.story_s2_ready_3,
      'storyT_s3_start' => l.storyT_s3_start,
      'story_s3_start_1' => l.story_s3_start_1,
      'story_s3_start_2' => l.story_s3_start_2,
      'storyT_s3_mall' => l.storyT_s3_mall,
      'story_s3_mall_1' => l.story_s3_mall_1,
      'storyT_s3_factory' => l.storyT_s3_factory,
      'story_s3_factory_1' => l.story_s3_factory_1,
      'storyT_s3_university' => l.storyT_s3_university,
      'story_s3_university_1' => l.story_s3_university_1,
      'story_s3_university_2' => l.story_s3_university_2,
      'storyT_s3_land' => l.storyT_s3_land,
      'story_s3_land_1' => l.story_s3_land_1,
      'storyT_s3_stadium' => l.storyT_s3_stadium,
      'story_s3_stadium_1' => l.story_s3_stadium_1,
      'storyT_s3_parks' => l.storyT_s3_parks,
      'story_s3_parks_1' => l.story_s3_parks_1,
      'storyT_s3_tower' => l.storyT_s3_tower,
      'story_s3_tower_1' => l.story_s3_tower_1,
      'story_s3_tower_2' => l.story_s3_tower_2,
      'storyT_s3_people' => l.storyT_s3_people,
      'story_s3_people_1' => l.story_s3_people_1,
      'storyT_s3_q9' => l.storyT_s3_q9,
      'story_s3_q9_1' => l.story_s3_q9_1,
      'story_s3_q9_2' => l.story_s3_q9_2,
      'storyT_s3_goal' => l.storyT_s3_goal,
      'story_s3_goal_1' => l.story_s3_goal_1,
      'storyT_s3_stars' => l.storyT_s3_stars,
      'story_s3_stars_1' => l.story_s3_stars_1,
      'story_s3_stars_2' => l.story_s3_stars_2,
      'storyT_s3_ready' => l.storyT_s3_ready,
      'story_s3_ready_1' => l.story_s3_ready_1,
      'story_s3_ready_2' => l.story_s3_ready_2,
      'storyT_finale' => l.storyT_finale,
      'story_finale_1' => l.story_finale_1,
      'story_finale_2' => l.story_finale_2,
      'story_finale_3' => l.story_finale_3,
      _ => key,
    };

/// Achievement names / descriptions are named by ARB key in assets/config/achievements.json.
String achText(AppLocalizations l, String key) => switch (key) {
      'achName_collect50' => l.achName_collect50,
      'achDesc_collect50' => l.achDesc_collect50,
      'achName_collect500' => l.achName_collect500,
      'achDesc_collect500' => l.achDesc_collect500,
      'achName_collect5000' => l.achName_collect5000,
      'achDesc_collect5000' => l.achDesc_collect5000,
      'achName_vip3' => l.achName_vip3,
      'achDesc_vip3' => l.achDesc_vip3,
      'achName_vip25' => l.achName_vip25,
      'achDesc_vip25' => l.achDesc_vip25,
      'achName_gold5' => l.achName_gold5,
      'achDesc_gold5' => l.achDesc_gold5,
      'achName_gold30' => l.achName_gold30,
      'achDesc_gold30' => l.achDesc_gold30,
      'achName_combo4' => l.achName_combo4,
      'achDesc_combo4' => l.achDesc_combo4,
      'achName_combo8' => l.achName_combo8,
      'achDesc_combo8' => l.achDesc_combo8,
      'achName_stage1' => l.achName_stage1,
      'achDesc_stage1' => l.achDesc_stage1,
      'achName_stage2' => l.achName_stage2,
      'achDesc_stage2' => l.achDesc_stage2,
      'achName_stage3' => l.achName_stage3,
      'achDesc_stage3' => l.achDesc_stage3,
      'achName_build12' => l.achName_build12,
      'achDesc_build12' => l.achDesc_build12,
      'achName_upgrade100' => l.achName_upgrade100,
      'achDesc_upgrade100' => l.achDesc_upgrade100,
      'achName_upgrade1000' => l.achName_upgrade1000,
      'achDesc_upgrade1000' => l.achDesc_upgrade1000,
      'achName_days3' => l.achName_days3,
      'achDesc_days3' => l.achDesc_days3,
      'achName_days7' => l.achName_days7,
      'achDesc_days7' => l.achDesc_days7,
      'achName_houses5' => l.achName_houses5,
      'achDesc_houses5' => l.achDesc_houses5,
      'achName_houses30' => l.achName_houses30,
      'achDesc_houses30' => l.achDesc_houses30,
      'achName_solve5' => l.achName_solve5,
      'achDesc_solve5' => l.achDesc_solve5,
      'achName_solve40' => l.achName_solve40,
      'achDesc_solve40' => l.achDesc_solve40,
      'achName_pop300' => l.achName_pop300,
      'achDesc_pop300' => l.achDesc_pop300,
      'achName_stars5' => l.achName_stars5,
      'achDesc_stars5' => l.achDesc_stars5,
      'achName_city10' => l.achName_city10,
      'achDesc_city10' => l.achDesc_city10,
      'achName_city60' => l.achName_city60,
      'achDesc_city60' => l.achDesc_city60,
      'achName_land1' => l.achName_land1,
      'achDesc_land1' => l.achDesc_land1,
      'achName_land8' => l.achName_land8,
      'achDesc_land8' => l.achDesc_land8,
      'achName_happy80' => l.achName_happy80,
      'achDesc_happy80' => l.achDesc_happy80,
      'achName_happy95' => l.achName_happy95,
      'achDesc_happy95' => l.achDesc_happy95,
      'achName_ads10' => l.achName_ads10,
      'achDesc_ads10' => l.achDesc_ads10,
      _ => key,
    };

/// Guide tips of [stage] (0-based), [i] in 0..5 (rotating, shown rarely when the player is idle).
String guideTipText(AppLocalizations l, int stage, int i) {
  if (i >= 6) return guideCityTip(l, i - 6);
  return _guideIdleTip(l, stage, i);
}

/// The three tips about the city flow (button, construction time, service capacity); tip indexes 6..8.
String guideCityTip(AppLocalizations l, int i) => switch (i % 3) {
      0 => l.guideTipCity1,
      1 => l.guideTipCity2,
      _ => l.guideTipCity3,
    };

String _guideIdleTip(AppLocalizations l, int stage, int i) => switch ((stage.clamp(0, 2), i % 6)) {
      (0, 0) => l.guideTip1_1,
      (0, 1) => l.guideTip1_2,
      (0, 2) => l.guideTip1_3,
      (0, 3) => l.guideTip1_4,
      (0, 4) => l.guideTip1_5,
      (0, 5) => l.guideTip1_6,
      (1, 0) => l.guideTip2_1,
      (1, 1) => l.guideTip2_2,
      (1, 2) => l.guideTip2_3,
      (1, 3) => l.guideTip2_4,
      (1, 4) => l.guideTip2_5,
      (1, 5) => l.guideTip2_6,
      (2, 0) => l.guideTip3_1,
      (2, 1) => l.guideTip3_2,
      (2, 2) => l.guideTip3_3,
      (2, 3) => l.guideTip3_4,
      (2, 4) => l.guideTip3_5,
      (2, 5) => l.guideTip3_6,
      _ => '',
    };

/// City problem names / descriptions (`prob_<kind>_name|desc`).
String probText(AppLocalizations l, String key) => switch (key) {
      'prob_housing_name' => l.prob_housing_name,
      'prob_housing_desc' => l.prob_housing_desc,
      'prob_garbage_name' => l.prob_garbage_name,
      'prob_garbage_desc' => l.prob_garbage_desc,
      'prob_outbreak_name' => l.prob_outbreak_name,
      'prob_outbreak_desc' => l.prob_outbreak_desc,
      'prob_dropout_name' => l.prob_dropout_name,
      'prob_dropout_desc' => l.prob_dropout_desc,
      'prob_blackout_name' => l.prob_blackout_name,
      'prob_blackout_desc' => l.prob_blackout_desc,
      _ => key,
    };

/// Name of a city need (`housing|education|health|clean|parks`): `need_<id>`.
String needName(AppLocalizations l, String id) => switch (id) {
      'housing' => l.need_housing,
      'education' => l.need_education,
      'health' => l.need_health,
      'clean' => l.need_clean,
      'parks' => l.need_parks,
      'power' => l.need_power,
      'water' => l.need_water,
      'safety' => l.need_safety,
      'fire' => l.need_fire,
      'trade' => l.need_trade,
      _ => id,
    };

/// Name of a parcel zone (`housing|care|utility`): `zone_<id>`.
String zoneName(AppLocalizations l, String id) => switch (id) {
      'housing' => l.zone_housing,
      'care' => l.zone_care,
      'utility' => l.zone_utility,
      'commerce' => l.zone_commerce,
      _ => id,
    };

/// Name / description of a city building type (`bld_<id>_name|desc`; [key] may also be an id: `house`).
String buildingTypeName(AppLocalizations l, String id) => switch (id) {
      'house' || 'bld_house_name' => l.bld_house_name,
      'school' || 'bld_school_name' => l.bld_school_name,
      'clinic' || 'bld_clinic_name' => l.bld_clinic_name,
      'waste' || 'bld_waste_name' => l.bld_waste_name,
      'park' || 'bld_park_name' => l.bld_park_name,
      'university' || 'bld_university_name' => l.bld_university_name,
      'power' || 'bld_power_name' => l.bld_power_name,
      'water' || 'bld_water_name' => l.bld_water_name,
      'police' || 'bld_police_name' => l.bld_police_name,
      'firestation' || 'bld_firestation_name' => l.bld_firestation_name,
      'shelter' || 'bld_shelter_name' => l.bld_shelter_name,
      'shop' || 'bld_shop_name' => l.bld_shop_name,
      'workshop' || 'bld_workshop_name' => l.bld_workshop_name,
      _ => id,
    };

String buildingTypeDesc(AppLocalizations l, String id) => switch (id) {
      'house' || 'bld_house_desc' => l.bld_house_desc,
      'school' || 'bld_school_desc' => l.bld_school_desc,
      'clinic' || 'bld_clinic_desc' => l.bld_clinic_desc,
      'waste' || 'bld_waste_desc' => l.bld_waste_desc,
      'park' || 'bld_park_desc' => l.bld_park_desc,
      'university' || 'bld_university_desc' => l.bld_university_desc,
      'power' || 'bld_power_desc' => l.bld_power_desc,
      'water' || 'bld_water_desc' => l.bld_water_desc,
      'police' || 'bld_police_desc' => l.bld_police_desc,
      'firestation' || 'bld_firestation_desc' => l.bld_firestation_desc,
      'shelter' || 'bld_shelter_desc' => l.bld_shelter_desc,
      'shop' || 'bld_shop_desc' => l.bld_shop_desc,
      'workshop' || 'bld_workshop_desc' => l.bld_workshop_desc,
      _ => id,
    };

/// Name of a district (`core|north|south|east|west`): `district_<id>`.
String districtName(AppLocalizations l, String id) => switch (id) {
      'core' => l.district_core,
      'north' => l.district_north,
      'south' => l.district_south,
      'east' => l.district_east,
      'west' => l.district_west,
      _ => id,
    };

/// One-line verdict of the residents' mood 0 (furious) .. 4 (delighted): `mood_<n>`.
String moodText(AppLocalizations l, int mood) => switch (mood) {
      0 => l.mood_0,
      1 => l.mood_1,
      2 => l.mood_2,
      3 => l.mood_3,
      _ => l.mood_4,
    };

/// The advisor's sentence: `advice_<kind>_<n>` filled from [AdviceView.args], the building (of `type`) and the district.
String adviceText(AppLocalizations l, AdviceView a) {
  final building = a.type == null ? '' : buildingTypeName(l, a.type!);
  final district = a.district == null ? '' : districtName(l, a.district!);
  int n(String k) => a.args[k] ?? 0;
  return switch (a.textKey) {
    'advice_build_1' => l.advice_build_1(n('count')),
    'advice_build_2' => l.advice_build_2(n('pct'), building),
    'advice_build_3' => l.advice_build_3(n('pct'), building),
    'advice_build_4' => l.advice_build_4(n('pct'), building),
    'advice_build_5' => l.advice_build_5(n('pct'), building),
    'advice_build_6' => l.advice_build_6(building),
    'advice_need_power' => l.advice_need_power(n('pct'), building),
    'advice_need_water' => l.advice_need_water(n('pct'), building),
    'advice_need_safety' => l.advice_need_safety(n('pct'), building),
    'advice_need_fire' => l.advice_need_fire(n('pct'), building),
    'advice_upgrade_1' => l.advice_upgrade_1(building),
    'advice_upgrade_2' => l.advice_upgrade_2(building, n('level')),
    'advice_district_1' => l.advice_district_1(building, district),
    'advice_district_2' => l.advice_district_2(district),
    'advice_problem_1' => l.advice_problem_1,
    'advice_problem_2' => l.advice_problem_2,
    'advice_problem_3' => l.advice_problem_3,
    'advice_problem_4' => l.advice_problem_4,
    'advice_problem_5' => l.advice_problem_5,
    'advice_policy_1' => l.advice_policy_1,
    'advice_policy_2' => l.advice_policy_2,
    'advice_policy_3' => l.advice_policy_3,
    _ => a.textKey,
  };
}

/// Name of a rent policy (`cheap|fair|high`).
String rentPolicyName(AppLocalizations l, RentPolicy p) => switch (p) {
      RentPolicy.cheap => l.rentCheap,
      RentPolicy.fair => l.rentFair,
      RentPolicy.high => l.rentHigh,
    };

/// Localized name of a disaster (flood, storm, fire, incident).
String disasterName(AppLocalizations l, String kind) => switch (kind.toLowerCase()) {
      'flood' => l.disaster_flood_name,
      'storm' => l.disaster_storm_name,
      'fire' => l.disaster_fire_name,
      'incident' => l.disaster_incident_name,
      _ => kind,
    };

/// Localized warning message for a disaster.
String disasterWarning(AppLocalizations l, String kind) => switch (kind.toLowerCase()) {
      'flood' => l.disaster_warning_flood,
      'storm' => l.disaster_warning_storm,
      'fire' => l.disaster_warning_fire,
      'incident' => l.disaster_warning_incident,
      _ => kind,
    };

/// Localized disaster phase name (warning, preparation, impact, recovery).
String disasterPhaseName(AppLocalizations l, String phase) => phase.startsWith('incident:') ? incidentName(l, phase.substring(9)) : switch (phase.toLowerCase()) {
      'warning' => l.disaster_phase_warning,
      'preparation' || 'prep' => l.disaster_phase_preparation,
      'impact' => l.disaster_phase_impact,
      'incident' => l.disaster_phase_incident,
      'recovery' => l.disaster_phase_recovery,
      _ => phase,
    };


/// Localized name of an incident kind (`fire | leak | blackout | sickness`).
String incidentName(AppLocalizations l, String kind) => switch (kind) {
      'fire' => l.incident_fire,
      'leak' => l.incident_leak,
      'blackout' => l.incident_blackout,
      'sickness' => l.incident_sickness,
      _ => kind,
    };

/// Localized name of a crew kind (`general | fire | repair | medical`).
String crewName(AppLocalizations l, String kind) => switch (kind) {
      'fire' => l.crew_fire,
      'repair' => l.crew_repair,
      'medical' => l.crew_medical,
      _ => l.crew_general,
    };

/// Name / one-line effect of a finale preparation option.
String finaleOptionName(AppLocalizations l, String o) => switch (o) {
      'barrier' => l.finaleOptBarrier,
      'generator' => l.finaleOptGenerator,
      'crew' => l.finaleOptCrew,
      _ => l.finaleOptShelter,
    };

String finaleOptionDesc(AppLocalizations l, String o) => switch (o) {
      'barrier' => l.finaleDescBarrier,
      'generator' => l.finaleDescGenerator,
      'crew' => l.finaleDescCrew,
      _ => l.finaleDescShelter,
    };

/// Mapping of manager IDs to display names in English/Arabic/Turkish
String localizedManagerName(AppLocalizations l, String id) {
  return switch (id) {
    'baker' => l.localeName.startsWith('ar')
        ? 'الخباز'
        : (l.localeName.startsWith('tr') ? 'Fırıncı' : 'The Baker'),
    'merchant' => l.localeName.startsWith('ar')
        ? 'التاجر'
        : (l.localeName.startsWith('tr') ? 'Tüccar' : 'The Merchant'),
    'chef' => l.localeName.startsWith('ar')
        ? 'الطاهي'
        : (l.localeName.startsWith('tr') ? 'Aşçı' : 'The Chef'),
    'pharmacist' => l.localeName.startsWith('ar')
        ? 'الصيدلاني'
        : (l.localeName.startsWith('tr') ? 'Eczacı' : 'The Pharmacist'),
    'foreman' => l.localeName.startsWith('ar')
        ? 'المشرف الصناعي'
        : (l.localeName.startsWith('tr') ? 'Ustabaşı' : 'The Foreman'),
    'power_engineer' => l.localeName.startsWith('ar')
        ? 'مهندس الطاقة'
        : (l.localeName.startsWith('tr') ? 'Enerji Mühendisi' : 'The Power Engineer'),
    'plumber' => l.localeName.startsWith('ar')
        ? 'السبّاك'
        : (l.localeName.startsWith('tr') ? 'Tesisatçı' : 'The Plumber'),
    'sanitation_officer' => l.localeName.startsWith('ar')
        ? 'مسؤول النظافة'
        : (l.localeName.startsWith('tr') ? 'Temizlik Görevlisi' : 'The Sanitation Officer'),
    'teacher' => l.localeName.startsWith('ar')
        ? 'المعلّم'
        : (l.localeName.startsWith('tr') ? 'Öğretmen' : 'The Teacher'),
    'doctor' => l.localeName.startsWith('ar')
        ? 'الطبيب'
        : (l.localeName.startsWith('tr') ? 'Doktor' : 'The Doctor'),
    'police_chief' => l.localeName.startsWith('ar')
        ? 'قائد الشرطة'
        : (l.localeName.startsWith('tr') ? 'Emniyet Müdürü' : 'The Police Chief'),
    'fire_fighter' => l.localeName.startsWith('ar')
        ? 'رجل الإطفاء'
        : (l.localeName.startsWith('tr') ? 'İtfaiyeci' : 'The Firefighter'),
    'transport_manager' => l.localeName.startsWith('ar')
        ? 'مدير النقل'
        : (l.localeName.startsWith('tr') ? 'Ulaşım Müdürü' : 'The Transport Manager'),
    'archaeologist' => l.localeName.startsWith('ar')
        ? 'عالمة الآثار'
        : (l.localeName.startsWith('tr') ? 'Arkeolog' : 'The Archaeologist'),
    'hotel_manager' => l.localeName.startsWith('ar')
        ? 'مدير الفندق'
        : (l.localeName.startsWith('tr') ? 'Otel Müdürü' : 'The Hotel Manager'),
    'park_keeper' => l.localeName.startsWith('ar')
        ? 'حارس الحدائق'
        : (l.localeName.startsWith('tr') ? 'Park Bekçisi' : 'The Park Keeper'),
    _ => id,
  };
}

/// Localized duration ("2h 5m", "ساعتان و5 دقائق", "2 sa 5 dk"): hours + minutes (zero minutes omitted),
/// minutes + seconds, or seconds. Parts are joined with no-break spaces so the duration never wraps mid-way.
String fmtDurationL(AppLocalizations l, int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String join(String a, String b) => l.durJoin(a, b);
  final String text;
  if (h > 0) {
    text = m > 0 ? join(l.durHours(h), l.durMinutes(m)) : l.durHours(h);
  } else if (m > 0) {
    text = s > 0 ? join(l.durMinutes(m), l.durSeconds(s)) : l.durMinutes(m);
  } else {
    text = l.durSeconds(s);
  }
  return text.replaceAll(' ', '\u00A0');
}
