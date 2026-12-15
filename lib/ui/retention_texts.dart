import '../l10n/gen/app_localizations.dart';

// Lookup of the R8 retention strings by config id (the ARB getters are generated per key; the ids come from
// assets/config/mayor_achievements.json and city_visitors.json). A test checks that every id has a case.

/// Name of mayor achievement [id].
String mayorAchName(AppLocalizations l, String id) {
  switch (id) {
    case 'builder':
      return l.mayorAch_builder_name;
    case 'upgrader':
      return l.mayorAch_upgrader_name;
    case 'bubbles':
      return l.mayorAch_bubbles_name;
    case 'flawless':
      return l.mayorAch_flawless_name;
    case 'survivor':
      return l.mayorAch_survivor_name;
    case 'founder':
      return l.mayorAch_founder_name;
    case 'landmarks':
      return l.mayorAch_landmarks_name;
    case 'habit':
      return l.mayorAch_habit_name;
    case 'challenger':
      return l.mayorAch_challenger_name;
    case 'weekly':
      return l.mayorAch_weekly_name;
    case 'neighbours':
      return l.mayorAch_neighbours_name;
    case 'reelected':
      return l.mayorAch_reelected_name;
    case 'happytown':
      return l.mayorAch_happytown_name;
    case 'crowd':
      return l.mayorAch_crowd_name;
    case 'stars':
      return l.mayorAch_stars_name;
    case 'council':
      return l.mayorAch_council_name;
    case 'host':
      return l.mayorAch_host_name;
    case 'goldrush':
      return l.mayorAch_goldrush_name;
    case 'combo':
      return l.mayorAch_combo_name;
    case 'dedicated':
      return l.mayorAch_dedicated_name;
    case 'regular':
      return l.mayorAch_regular_name;
    case 'neverMiss':
      return l.mayorAch_neverMiss_name;
    case 'keeper':
      return l.mayorAch_keeper_name;
    case 'welcome':
      return l.mayorAch_welcome_name;
    case 'solver':
      return l.mayorAch_solver_name;
    case 'districts':
      return l.mayorAch_districts_name;
    case 'decorator':
      return l.mayorAch_decorator_name;
    case 'beloved':
      return l.mayorAch_beloved_name;
    case 'homes':
      return l.mayorAch_homes_name;
    case 'money':
      return l.mayorAch_money_name;
    case 'stone':
      return l.mayorAch_stone_name;
    case 'responder':
      return l.mayorAch_responder_name;
    default:
      return id;
  }
}

/// Description of achievement [id] with its [target] number already formatted.
String mayorAchDesc(AppLocalizations l, String id, String target) {
  switch (id) {
    case 'builder':
      return l.mayorAch_builder_desc(target);
    case 'upgrader':
      return l.mayorAch_upgrader_desc(target);
    case 'bubbles':
      return l.mayorAch_bubbles_desc(target);
    case 'flawless':
      return l.mayorAch_flawless_desc(target);
    case 'survivor':
      return l.mayorAch_survivor_desc(target);
    case 'founder':
      return l.mayorAch_founder_desc(target);
    case 'landmarks':
      return l.mayorAch_landmarks_desc(target);
    case 'habit':
      return l.mayorAch_habit_desc(target);
    case 'challenger':
      return l.mayorAch_challenger_desc(target);
    case 'weekly':
      return l.mayorAch_weekly_desc(target);
    case 'neighbours':
      return l.mayorAch_neighbours_desc(target);
    case 'reelected':
      return l.mayorAch_reelected_desc(target);
    case 'happytown':
      return l.mayorAch_happytown_desc(target);
    case 'crowd':
      return l.mayorAch_crowd_desc(target);
    case 'stars':
      return l.mayorAch_stars_desc(target);
    case 'council':
      return l.mayorAch_council_desc(target);
    case 'host':
      return l.mayorAch_host_desc(target);
    case 'goldrush':
      return l.mayorAch_goldrush_desc(target);
    case 'combo':
      return l.mayorAch_combo_desc(target);
    case 'dedicated':
      return l.mayorAch_dedicated_desc(target);
    case 'regular':
      return l.mayorAch_regular_desc(target);
    case 'neverMiss':
      return l.mayorAch_neverMiss_desc(target);
    case 'keeper':
      return l.mayorAch_keeper_desc(target);
    case 'welcome':
      return l.mayorAch_welcome_desc(target);
    case 'solver':
      return l.mayorAch_solver_desc(target);
    case 'districts':
      return l.mayorAch_districts_desc(target);
    case 'decorator':
      return l.mayorAch_decorator_desc(target);
    case 'beloved':
      return l.mayorAch_beloved_desc(target);
    case 'homes':
      return l.mayorAch_homes_desc(target);
    case 'money':
      return l.mayorAch_money_desc(target);
    case 'stone':
      return l.mayorAch_stone_desc(target);
    case 'responder':
      return l.mayorAch_responder_desc(target);
    default:
      return id;
  }
}

/// Name of mayor rank [id].
String mayorRankName(AppLocalizations l, String id) {
  switch (id) {
    case 'newcomer':
      return l.mayorRank_newcomer;
    case 'volunteer':
      return l.mayorRank_volunteer;
    case 'clerk':
      return l.mayorRank_clerk;
    case 'councillor':
      return l.mayorRank_councillor;
    case 'planner':
      return l.mayorRank_planner;
    case 'builder':
      return l.mayorRank_builder;
    case 'steward':
      return l.mayorRank_steward;
    case 'treasurer':
      return l.mayorRank_treasurer;
    case 'deputy':
      return l.mayorRank_deputy;
    case 'mayor':
      return l.mayorRank_mayor;
    case 'seniormayor':
      return l.mayorRank_seniormayor;
    case 'governor':
      return l.mayorRank_governor;
    case 'grandmayor':
      return l.mayorRank_grandmayor;
    case 'legend':
      return l.mayorRank_legend;
    default:
      return id;
  }
}

/// Name of the visitor kind [id].
String visitorName(AppLocalizations l, String id) {
  switch (id) {
    case 'inspector':
      return l.visitor_inspector_name;
    case 'tourists':
      return l.visitor_tourists_name;
    case 'foodtruck':
      return l.visitor_foodtruck_name;
    case 'schooltrip':
      return l.visitor_schooltrip_name;
    case 'band':
      return l.visitor_band_name;
    case 'filmcrew':
      return l.visitor_filmcrew_name;
    case 'gardenclub':
      return l.visitor_gardenclub_name;
    case 'cyclists':
      return l.visitor_cyclists_name;
    case 'balloons':
      return l.visitor_balloons_name;
    default:
      return id;
  }
}

/// The little story line of visitor kind [id].
String visitorText(AppLocalizations l, String id) {
  switch (id) {
    case 'inspector':
      return l.visitor_inspector_text;
    case 'tourists':
      return l.visitor_tourists_text;
    case 'foodtruck':
      return l.visitor_foodtruck_text;
    case 'schooltrip':
      return l.visitor_schooltrip_text;
    case 'band':
      return l.visitor_band_text;
    case 'filmcrew':
      return l.visitor_filmcrew_text;
    case 'gardenclub':
      return l.visitor_gardenclub_text;
    case 'cyclists':
      return l.visitor_cyclists_text;
    case 'balloons':
      return l.visitor_balloons_text;
    default:
      return id;
  }
}
