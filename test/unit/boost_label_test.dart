import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/format.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';

import 'unit_support.dart';

/// Audit 2026-12-12 (item 6): the boost button text must say what the reward really is, built from config.
void main() {
  final cfg = loadCfg();

  test('fmtMult: whole numbers without decimals, others as written', () {
    expect(fmtMult(2), '2');
    expect(fmtMult(1.5), '1.5');
    expect(fmtMult(1.3), '1.3');
    expect(fmtMult(1.25), '1.25');
  });

  test('the label and the tooltip carry the config multiplier of every city, never a hardcoded x2', () {
    for (final lang in ['en', 'ar', 'tr']) {
      final l = lookupAppLocalizations(Locale(lang));
      for (final st in [0, 1, 2]) {
        final e = makeEngine(cfg, stage: st);
        final m = fmtMult(e.boostOfferMult);
        expect(l.adDouble(m), contains(m), reason: '$lang stage ${st + 1}');
        expect(l.boostTooltip(m, '${e.boostOfferMinutes}'), allOf(contains(m), contains('${e.boostOfferMinutes}')));
        // the reward the engine pays is the multiplier the button shows
        e.s.boostLeft = 10;
        expect(e.boostMult, closeTo(e.boostOfferMult, 1e-9), reason: 'stage ${st + 1}');
      }
    }
  });

  test('the stages really differ from a flat x2 (so a hardcoded x2 would have been wrong)', () {
    final mults = [for (final st in [0, 1, 2]) makeEngine(cfg, stage: st).boostOfferMult];
    expect(mults.any((m) => m != 2), isTrue);
  });
}
