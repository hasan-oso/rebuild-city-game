import '../game/new_term.dart';
import '../l10n/gen/app_localizations.dart';

/// A percent for running text (Arabic text lays "+10%" out as "%10+", so inline numbers carry no sign) ...
String pctText(String n) => '$n%';

/// ... and the signed form for a chip that stands alone.
String signedPct(String n) => '+$n%';

/// Names and descriptions of the new-term charter conditions (strings in the ARB files, percent from new_term.json).
String charterName(AppLocalizations l, String id) => switch (id) {
      'scarce_water' => l.charter_scarce_water_name,
      'fewer_plots' => l.charter_fewer_plots_name,
      'more_incidents' => l.charter_more_incidents_name,
      'stormy_season' => l.charter_stormy_season_name,
      'pricey_materials' => l.charter_pricey_materials_name,
      'slow_economy' => l.charter_slow_economy_name,
      'picky_residents' => l.charter_picky_residents_name,
      'power_shortage' => l.charter_power_shortage_name,
      'tight_budget' => l.charter_tight_budget_name,
      'slow_crews' => l.charter_slow_crews_name,
      'grumpy_city' => l.charter_grumpy_city_name,
      'no_helpers' => l.charter_no_helpers_name,
      'short_warning' => l.charter_short_warning_name,
      'costly_upkeep' => l.charter_costly_upkeep_name,
      _ => id,
    };

/// The percent a condition names, from its config (fewer_plots shows the land price it causes).
String charterPct(NewTermConfig cfg, CharterCondition c) {
  var v = c.effects.values.isEmpty ? 0.0 : c.effects.values.first.abs();
  if (c.effects.containsKey('free_plots_pct')) v *= cfg.landCostFactor;
  return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

String charterDesc(AppLocalizations l, NewTermConfig cfg, CharterCondition c) {
  final p = charterPct(cfg, c);
  return switch (c.id) {
    'scarce_water' => l.charter_scarce_water_desc(p),
    'fewer_plots' => l.charter_fewer_plots_desc(p),
    'more_incidents' => l.charter_more_incidents_desc(p),
    'stormy_season' => l.charter_stormy_season_desc(p),
    'pricey_materials' => l.charter_pricey_materials_desc(p),
    'slow_economy' => l.charter_slow_economy_desc(p),
    'picky_residents' => l.charter_picky_residents_desc(p),
    'power_shortage' => l.charter_power_shortage_desc(p),
    'tight_budget' => l.charter_tight_budget_desc(p),
    'slow_crews' => l.charter_slow_crews_desc(p),
    'grumpy_city' => l.charter_grumpy_city_desc(p),
    'no_helpers' => l.charter_no_helpers_desc(p),
    'short_warning' => l.charter_short_warning_desc(p),
    'costly_upkeep' => l.charter_costly_upkeep_desc(p),
    _ => c.id,
  };
}
