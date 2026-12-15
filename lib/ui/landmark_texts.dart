import '../l10n/gen/app_localizations.dart';

/// Names and aura lines of the landmarks (ARB keys cannot be looked up by name).
String landmarkName(AppLocalizations l, String id) => switch (id) {
      'town_clock_tower' => l.landmark_town_clock_tower_name,
      'grand_fountain' => l.landmark_grand_fountain_name,
      'lighthouse' => l.landmark_lighthouse_name,
      'old_library' => l.landmark_old_library_name,
      'botanical_garden' => l.landmark_botanical_garden_name,
      'observatory' => l.landmark_observatory_name,
      'central_station' => l.landmark_central_station_name,
      'science_museum' => l.landmark_science_museum_name,
      'sky_bridge' => l.landmark_sky_bridge_name,
      'solar_tower' => l.landmark_solar_tower_name,
      'harbor_monument' => l.landmark_harbor_monument_name,
      'wind_garden' => l.landmark_wind_garden_name,
      'grand_market_hall' => l.landmark_grand_market_hall_name,
      'mayors_hall' => l.landmark_mayors_hall_name,
      'star_plaza' => l.landmark_star_plaza_name,
      'eternal_arch' => l.landmark_eternal_arch_name,
      _ => id,
    };

String landmarkAura(AppLocalizations l, String id) => switch (id) {
      'town_clock_tower' => l.landmark_town_clock_tower_aura,
      'grand_fountain' => l.landmark_grand_fountain_aura,
      'lighthouse' => l.landmark_lighthouse_aura,
      'old_library' => l.landmark_old_library_aura,
      'botanical_garden' => l.landmark_botanical_garden_aura,
      'observatory' => l.landmark_observatory_aura,
      'central_station' => l.landmark_central_station_aura,
      'science_museum' => l.landmark_science_museum_aura,
      'sky_bridge' => l.landmark_sky_bridge_aura,
      'solar_tower' => l.landmark_solar_tower_aura,
      'harbor_monument' => l.landmark_harbor_monument_aura,
      'wind_garden' => l.landmark_wind_garden_aura,
      'grand_market_hall' => l.landmark_grand_market_hall_aura,
      'mayors_hall' => l.landmark_mayors_hall_aura,
      'star_plaza' => l.landmark_star_plaza_aura,
      'eternal_arch' => l.landmark_eternal_arch_aura,
      _ => '',
    };
