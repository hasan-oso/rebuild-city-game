/// The weekly challenge in the form the wiring guide allows without a second engine (R6 decision): a 10-minute
/// SPRINT in the player's own city. The week's template picks the goal metric; the target is a gain over the value at
/// the start (rules in `challenges.json` `sprint`), the time limit and the star times come from the template.
/// Time counts play seconds only. Pure data, the engine measures the metric and ticks it.
class SprintRule {
  const SprintRule({required this.mode, required this.value});

  /// `gainPct` (start x (1 + value/100)) or `gainAbs` (start + value), the target never above [cap].
  final String mode;
  final double value;

  static const double cap = 100;

  factory SprintRule.fromJson(Map<String, dynamic> j) =>
      SprintRule(mode: (j['mode'] as String?) ?? 'gainPct', value: ((j['value'] ?? 10) as num).toDouble());

  double targetFor(String metric, double start) {
    final raw = mode == 'gainAbs' ? start + value : start * (1 + value / 100);
    final floor = start + (metric == 'income_per_sec' || metric == 'population' ? 1e-9 : 1);
    var t = raw < floor ? floor : raw;
    if ((metric == 'happiness' || metric == 'service_coverage_pct') && t > cap) t = cap;
    return t;
  }
}

class WeeklySprint {
  WeeklySprint({
    required this.week,
    required this.metric,
    required this.start,
    required this.target,
    required this.limitSeconds,
  });

  final int week;
  final String metric;
  final double start;
  final double target;
  final int limitSeconds;
  double elapsed = 0;

  /// Set when the sprint ended: won (with the seconds) or lost on time.
  bool? won;

  bool get running => won == null;

  Map<String, dynamic> toJson() => {
        'w': week,
        'm': metric,
        's': start,
        't': target,
        'l': limitSeconds,
        'e': elapsed,
        if (won != null) 'x': won,
      };

  static WeeklySprint? fromJson(Map<String, dynamic>? j) {
    if (j == null || j['m'] is! String) return null;
    final s = WeeklySprint(
      week: ((j['w'] ?? 0) as num).toInt(),
      metric: j['m'] as String,
      start: ((j['s'] ?? 0) as num).toDouble(),
      target: ((j['t'] ?? 0) as num).toDouble(),
      limitSeconds: ((j['l'] ?? 600) as num).toInt(),
    );
    s.elapsed = ((j['e'] ?? 0) as num).toDouble();
    s.won = j['x'] is bool ? j['x'] as bool : null;
    return s;
  }
}
