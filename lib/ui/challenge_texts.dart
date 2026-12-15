import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';

/// Texts of the daily / weekly challenges (ARB keys cannot be looked up by name, so a switch per family).

String dailyChallengeText(AppLocalizations l, String id, int n) {
  switch (id) {
    case 'collect_bubbles':
      return l.challengeDaily_collect_bubbles(n);
    case 'play_minutes':
      return l.challengeDaily_play_minutes(n);
    case 'finish_quests':
      return l.challengeDaily_finish_quests(n);
    case 'upgrade_buildings':
      return l.challengeDaily_upgrade_buildings(n);
    case 'place_buildings':
      return l.challengeDaily_place_buildings(n);
    case 'good_adjacency':
      return l.challengeDaily_good_adjacency(n);
    case 'move_buildings':
      return l.challengeDaily_move_buildings(n);
    case 'answer_requests':
      return l.challengeDaily_answer_requests(n);
    case 'reach_satisfaction':
      return l.challengeDaily_reach_satisfaction(n);
    case 'happy_streak':
      return l.challengeDaily_happy_streak(n);
    case 'fix_incidents':
      return l.challengeDaily_fix_incidents(n);
    case 'dispatch_crews':
      return l.challengeDaily_dispatch_crews(n);
    case 'clear_alerts':
      return l.challengeDaily_clear_alerts(n);
    case 'earn_coin_hours':
      return l.challengeDaily_earn_coin_hours(n);
    case 'build_services':
      return l.challengeDaily_build_services(n);
  }
  return id;
}

String weeklyChallengeName(AppLocalizations l, String id) {
  switch (id) {
    case 'small_village':
      return l.challengeWeekly_small_village;
    case 'no_factories':
      return l.challengeWeekly_no_factories;
    case 'tight_budget':
      return l.challengeWeekly_tight_budget;
    case 'rainy_week':
      return l.challengeWeekly_rainy_week;
    case 'services_first':
      return l.challengeWeekly_services_first;
    case 'neighbors_matter':
      return l.challengeWeekly_neighbors_matter;
    case 'hill_town':
      return l.challengeWeekly_hill_town;
    case 'market_town':
      return l.challengeWeekly_market_town;
  }
  return id;
}

String sprintGoalText(AppLocalizations l, String metric, double target) {
  final n = fmtNum(target.ceil());
  switch (metric) {
    case 'population':
      return l.challengeSprintGoal_population(n);
    case 'happiness':
      return l.challengeSprintGoal_happiness(n);
    case 'income_per_sec':
      return l.challengeSprintGoal_income_per_sec(n);
    case 'service_coverage_pct':
      return l.challengeSprintGoal_service_coverage_pct(n);
    case 'good_adjacency_count':
      return l.challengeSprintGoal_good_adjacency_count(n);
  }
  return metric;
}

String decorName(AppLocalizations l, String id) {
  switch (id) {
    case 'oak_grove':
      return l.decor_oak_grove_name;
    case 'rose_garden':
      return l.decor_rose_garden_name;
    case 'lantern_row':
      return l.decor_lantern_row_name;
    case 'pond':
      return l.decor_pond_name;
    case 'clock_post':
      return l.decor_clock_post_name;
    case 'kite_flags':
      return l.decor_kite_flags_name;
    case 'bandstand':
      return l.decor_bandstand_name;
    case 'bench_set':
      return l.decor_bench_set_name;
    case 'tree_pack':
      return l.decor_tree_pack_name;
    case 'fountain':
      return l.decor_fountain_name;
    case 'flag_pack':
      return l.decor_flag_pack_name;
    case 'garden_arch':
      return l.decor_garden_arch_name;
    case 'golden_statue':
      return l.decor_golden_statue_name;
  }
  return id;
}

String rewardText(AppLocalizations l, String kind, int amount, {String decor = ''}) {
  switch (kind) {
    case 'gems':
      return l.challengeRewardGems(amount);
    case 'coin_hours':
      return l.challengeRewardCoinHours(amount);
    default:
      return l.challengeRewardDecor(decorName(l, decor));
  }
}

String clockText(double seconds) {
  final s = seconds.ceil().clamp(0, 99 * 60);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
