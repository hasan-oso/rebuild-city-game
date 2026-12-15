// Shared reward value of the R8 retention modules (mayor calendar, mayor achievements, city visitors).
// Pure data: no clock, no randomness. The ENGINE converts it: coins = RetReward.coins (minutes of the CURRENT income),
// gems -> gem wallet, stars -> `NewTermState.bankedStars` (the one star pool).

num _num(Object? v, [num d = 0]) => v is num && v.isFinite ? v : d;

/// Tolerant int read used by the R8 modules (null, string, NaN or negative give [d] or 0).
int retInt(Object? v, [int d = 0]) => _num(v, d).toInt();

/// Tolerant double read.
double retDouble(Object? v, [double d = 0]) => _num(v, d).toDouble();

class RetReward {
  const RetReward({this.coinMinutes = 0, this.gems = 0, this.stars = 0});

  factory RetReward.fromJson(Object? j) {
    if (j is! Map) return const RetReward();
    return RetReward(
      coinMinutes: retDouble(j['m']).clamp(0, 1e6).toDouble(),
      gems: retInt(j['g']).clamp(0, 1000000),
      stars: retInt(j['s']).clamp(0, 1000000),
    );
  }

  /// Minutes of nominal income per second x 60 (the engine passes the income, see [coins]).
  final double coinMinutes;
  final int gems;

  /// Council stars (the engine adds them to the banked star pool).
  final int stars;

  bool get isEmpty => coinMinutes <= 0 && gems <= 0 && stars <= 0;

  RetReward operator +(RetReward o) =>
      RetReward(coinMinutes: coinMinutes + o.coinMinutes, gems: gems + o.gems, stars: stars + o.stars);

  /// The "doubled by an optional ad" reward: coins and gems x2, stars never.
  RetReward doubled() => RetReward(coinMinutes: coinMinutes * 2, gems: gems * 2, stars: stars);

  /// Coins for a nominal income per second. [minCoins] keeps the reward visible when income is tiny. Never negative,
  /// never NaN.
  double coins(double incomePerSec, {double minCoins = 0}) {
    if (coinMinutes <= 0) return 0;
    final inc = incomePerSec.isFinite && incomePerSec > 0 ? incomePerSec : 0.0;
    final v = coinMinutes * 60 * inc;
    return v < minCoins ? minCoins : v;
  }

  Map<String, dynamic> toJson() => {
        if (coinMinutes > 0) 'm': coinMinutes,
        if (gems > 0) 'g': gems,
        if (stars > 0) 's': stars,
      };

  @override
  bool operator ==(Object other) =>
      other is RetReward && other.coinMinutes == coinMinutes && other.gems == gems && other.stars == stars;
  @override
  int get hashCode => Object.hash(coinMinutes, gems, stars);
  @override
  String toString() => 'RetReward(${coinMinutes}min, ${gems}g, ${stars}s)';
}

/// Reads `{"coinMinutes":..,"gems":..,"stars":..}` (config form, long keys).
RetReward retRewardFromConfig(Object? j) {
  if (j is! Map) return const RetReward();
  return RetReward(
    coinMinutes: retDouble(j['coinMinutes']).clamp(0, 1e6).toDouble(),
    gems: retInt(j['gems']).clamp(0, 1000000),
    stars: retInt(j['stars']).clamp(0, 1000000),
  );
}
