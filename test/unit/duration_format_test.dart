import 'package:flutter_test/flutter_test.dart';
import 'dart:ui' show Locale;
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/texts.dart';

String f(String lang, int s) => fmtDurationL(lookupAppLocalizations(Locale(lang)), s).replaceAll('\u00A0', ' ');

void main() {
  test('english: abbreviations, zero minutes omitted', () {
    expect(f('en', 7200), '2h');
    expect(f('en', 7500), '2h 5m');
    expect(f('en', 330), '5m 30s');
    expect(f('en', 300), '5m');
    expect(f('en', 42), '42s');
  });
  test('turkish: sa / dk / sn', () {
    expect(f('tr', 7200), '2 sa');
    expect(f('tr', 7500), '2 sa 5 dk');
    expect(f('tr', 330), '5 dk 30 sn');
    expect(f('tr', 42), '42 sn');
  });
  test('arabic: dual and plural forms, no Latin letters', () {
    expect(f('ar', 3600), 'ساعة');
    expect(f('ar', 7200), 'ساعتان');
    expect(f('ar', 7500), 'ساعتان و5 دقائق');
    expect(f('ar', 3600 + 60), 'ساعة ودقيقة');
    expect(f('ar', 3 * 3600 + 120), '3 ساعات ودقيقتان');
    expect(f('ar', 12 * 3600 + 11 * 60), '12 ساعة و11 دقيقة');
    expect(f('ar', 90), 'دقيقة و30 ثانية');
    expect(f('ar', 5), '5 ثوان');
    expect(RegExp(r'[A-Za-z]').hasMatch(f('ar', 7500)), isFalse);
  });
  test('no breakable spaces inside a duration', () {
    final l = lookupAppLocalizations(const Locale('ar'));
    expect(fmtDurationL(l, 7500).contains(' '), isFalse);
  });
}
