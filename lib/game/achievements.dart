// Lifetime achievements (assets/config/achievements.json). Pure data + parsing.

/// Lifetime counters an achievement can watch (names of `GameState.life` fields).
const Set<String> kAchievementStats = {
  'collected',
  'vipServed',
  'goldCollected',
  'upgrades',
  'automationBuys',
  'bestCombo',
  'stagesCompleted',
  'buildingsBuilt',
  'daysPlayed',
  'housesBuilt',
  'problemsSolved',
  'maxPopulation',
  'maxStars',
  'cityBuilt',
  'districtsBought',
  'maxSatisfaction',
  'adCoins',
};

/// Icons the UI can draw for an achievement.
const Set<String> kAchievementIcons = {'trophy', 'medal', 'star', 'book', 'gift'};

class AchievementDef {
  AchievementDef(Map<String, dynamic> j)
      : id = j['id'] as String,
        nameKey = j['nameKey'] as String,
        descKey = j['descKey'] as String,
        icon = j['icon'] as String,
        stat = j['stat'] as String,
        target = (j['target'] as num).toInt(),
        rewardMinutes = (j['rewardMinutes'] as num?)?.toDouble() ?? 0.0,
        rewardCoins = j.containsKey('rewardCoins') ? (j['rewardCoins'] as num).toDouble() : 0.0,
        rewardGems = j.containsKey('rewardGems') ? (j['rewardGems'] as num).toInt() : 0,
        tier = j['tier'] as String? ?? 'bronze' {
    if (!kAchievementStats.contains(stat)) throw FormatException('achievement $id: unknown stat "$stat"');
    if (!kAchievementIcons.contains(icon)) throw FormatException('achievement $id: unknown icon "$icon"');
    if (target < 1) throw FormatException('achievement $id: target must be >= 1');
  }

  final String id;
  final String nameKey;
  final String descKey;
  final String icon;

  /// Name of the `GameState.life` counter this achievement watches.
  final String stat;
  final int target;

  /// Legacy field kept for compatibility.
  final double rewardMinutes;

  /// Fixed coin reward.
  final double rewardCoins;

  /// Gems rewarded (1 to 3).
  final int rewardGems;

  /// Tier: bronze, silver, gold.
  final String tier;
}

/// An achievement as the UI shows it. [progress] is capped at [target].
class AchievementView {
  const AchievementView({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.icon,
    required this.progress,
    required this.target,
    required this.done,
    required this.claimed,
    required this.reward,
    this.rewardGems = 0,
    this.tier = 'bronze',
  });

  final String id;
  final String nameKey;
  final String descKey;
  final String icon;
  final int progress;
  final int target;

  /// Target reached (the reward can be claimed unless [claimed]).
  final bool done;
  final bool claimed;

  /// Fixed coins paid upon claim.
  final double reward;
  final int rewardGems;
  final String tier;

  double get fraction => target <= 0 ? 1 : (progress / target).clamp(0.0, 1.0);
}

/// Parses achievements.json (`{"achievements": [...]}`): ids must be unique.
List<AchievementDef> parseAchievements(Map<String, dynamic> j) {
  final list = [for (final a in j['achievements'] as List) AchievementDef(a as Map<String, dynamic>)];
  final ids = <String>{};
  for (final a in list) {
    if (!ids.add(a.id)) throw FormatException('duplicate achievement id ${a.id}');
  }
  return list;
}
