import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/art/palette.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/design.dart';

import '../helpers.dart';

/// The design system: WCAG AA contrast of every text-on-fill pair, 48 dp touch targets and no overflow of the standard
/// components in ar / en / tr at the small phone sizes and text scales 1.0 / 1.3.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  group('contrast (WCAG AA, 4.5:1 for text)', () {
    final pairs = <String, (Color, Color)>{
      'text on surface': (Ds.textPrimary, Ds.surface),
      'text on raised card': (Ds.textPrimary, Ds.surfaceRaised),
      'secondary text on surface': (Ds.textSecondary, Ds.surface),
      'secondary text on raised card': (Ds.textSecondary, Ds.surfaceRaised),
      'secondary text on sunken': (Ds.textSecondary, Ds.surfaceSunken),
      'white on primary': (Colors.white, Ds.primary),
      'white on secondary': (Colors.white, Ds.secondary),
      'white on danger': (Colors.white, Ds.danger),
      'white on disabled': (Colors.white, Ds.disabled),
      'white on night': (Colors.white, Ds.night),
      'white on purple (bottom bar)': (Colors.white, Pal.purple),
      'ink on gift': (Ds.textPrimary, Ds.gift),
      'white on ad tag': (Colors.white, Ds.adTag),
      'money on surface': (Ds.money, Ds.surface),
      'money on raised card': (Ds.money, Ds.surfaceRaised),
      'gems on surface': (Ds.gems, Ds.surface),
      'warning on surface': (Ds.warning, Ds.surface),
      'danger text on surface': (Ds.dangerText, Ds.surface),
      'danger text on raised card': (Ds.dangerText, Ds.surfaceRaised),
    };
    pairs.forEach((name, p) {
      test(name, () => expect(contrastRatio(p.$1, p.$2), greaterThanOrEqualTo(4.5), reason: name));
    });
  });

  test('sheets animate in and out within 250 ms', () {
    expect(Ds.sheetIn, lessThanOrEqualTo(const Duration(milliseconds: 250)));
    expect(Ds.sheetOut, lessThanOrEqualTo(const Duration(milliseconds: 250)));
  });

  const locales = [Locale('en'), Locale('ar'), Locale('tr')];
  const sizes = <(double, double)>[(320, 568), (360, 640), (412, 915)];

  for (final locale in locales) {
    for (final (w, h) in sizes) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${locale.languageCode} ${w.toInt()}x${h.toInt()} x$scale: components fit, targets >= 48 dp', (t) async {
          await setScreen(t, w, h, dpr: 2);
          final l = lookupAppLocalizations(locale);
          await t.pumpWidget(MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildAppTheme(),
            builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    height: 300,
                    child: SheetFrame(
                      title: l.settingsTitle,
                      trailing: const DsChip('12'),
                      child: Column(children: [
                        DsButton(key: const ValueKey('b-primary'), label: l.claim, onTap: () {}),
                        const SizedBox(height: 8),
                        DsButton(key: const ValueKey('b-secondary'), label: l.close, kind: DsButtonKind.secondary, onTap: () {}),
                        const SizedBox(height: 8),
                        GiftButton(key: const ValueKey('b-gift'), label: l.shopWheelSpin, reward: '+12.5K', onTap: () {}),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final c in ['', 'ar', 'tr', 'en']) DsChoiceChip(label: c.isEmpty ? l.languageAuto : c, selected: c == 'ar', onTap: () {}),
                  ]),
                  DsSwitchRow(key: const ValueKey('b-switch'), label: l.sound, value: true, onChanged: (_) {}),
                  const SizedBox(height: 8),
                  DsCard(child: Row(children: [const Expanded(child: DsProgressBar(value: 0.4, label: '40%')), const SizedBox(width: 8), PriceTag(cost: 12500), const SizedBox(width: 8), const DsBadge('3')])),
                ]),
              ),
            ),
          ));
          await t.pump();
          expect(t.takeException(), isNull);
          for (final k in ['b-primary', 'b-secondary', 'b-gift', 'b-switch']) {
            final s = t.getSize(find.byKey(ValueKey(k)));
            expect(s.height, greaterThanOrEqualTo(48), reason: k);
          }
          final close = t.getSize(find.byKey(const ValueKey('sheet-close')));
          expect(close.width, greaterThanOrEqualTo(48));
          expect(close.height, greaterThanOrEqualTo(48));
          for (final chip in t.widgetList(find.byType(DsChoiceChip)).toList().asMap().keys) {
            final s = t.getSize(find.byType(DsChoiceChip).at(chip));
            expect(s.height, greaterThanOrEqualTo(48));
          }
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
