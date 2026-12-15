/// Compact, locale-independent number formatting for coin amounts (K, M, B, T, Qa, Qi).
const _suffixes = ['', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx'];

String fmtNum(num value) {
  var v = value.toDouble();
  if (v.isNaN || v.isInfinite) return '0';
  if (v < 0) return '-${fmtNum(-v)}';
  if (v < 1000) {
    return v < 10 && v != v.roundToDouble() ? v.toStringAsFixed(1) : v.floor().toString();
  }
  var i = 0;
  while (v >= 1000 && i < _suffixes.length - 1) {
    v /= 1000;
    i++;
  }
  final digits = v >= 100 ? 0 : (v >= 10 ? 1 : 2);
  var s = v.toStringAsFixed(digits);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return '$s${_suffixes[i]}';
}

String fmtDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m ${s}s';
  return '${s}s';
}

/// Small per-second amounts (rent): two decimals below 1, otherwise like [fmtNum].
String fmtRate(num value) {
  final v = value.toDouble();
  if (v.isNaN || v.isInfinite || v <= 0) return '0';
  if (v >= 1) return fmtNum(v);
  return v >= 0.01 ? v.toStringAsFixed(2) : '<0.01';
}

/// "+12.5K" for any UI language: the sign and the number are isolated as one left-to-right run, so in Arabic (RTL) the
/// plus stays in front of the number instead of jumping behind it.
String fmtPlus(String formatted) => '\u2066+$formatted\u2069';

/// A multiplier as text from config: 2 -> "2", 1.5 -> "1.5", 1.3 -> "1.3".
String fmtMult(double m) => m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
