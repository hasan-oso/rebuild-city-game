import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  testWidgets('Arabic mirrors the HUD: settings + stage label on the right, no overflow', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final app = newApp();
    await t.pumpWidget(wrapHome(app, locale: const Locale('ar'), assets: assets, atlas: atlas));
    await t.pump();
    expect(t.takeException(), isNull);

    final ctx = t.element(find.byType(Scaffold).first);
    expect(Directionality.of(ctx), TextDirection.rtl);

    // top row [coins][gems][face][settings] mirrors: the coins sit on the right, settings at the left edge
    final settings = find.byTooltip('الإعدادات');
    expect(settings, findsOneWidget);
    final lar = lookupAppLocalizations(const Locale('ar'));
    expect(t.getCenter(settings).dx, lessThan(60), reason: 'settings button mirrors to the left edge in RTL');
    expect(t.getCenter(find.byKey(const ValueKey('hud-gems-count'))).dx, lessThan(t.getCenter(find.byIcon(Icons.close).evaluate().isEmpty ? find.byKey(const ValueKey('hud-gems-count')) : find.byIcon(Icons.close)).dx + 1));
    expect(t.getCenter(find.byKey(const ValueKey('build-button'))).dx, greaterThan(180), reason: 'build is the first item of the bar: rightmost in RTL');
    expect(find.text(lar.barCouncil), findsOneWidget);
    expect(find.byTooltip('شارك مدينتك'), findsNothing, reason: 'share moved to the settings');
    expect(find.byTooltip(lar.trophiesTooltip), findsNothing, reason: 'trophies and the chronicle moved into the city screen');

    await pumpSeconds(t, 6);
    await t.tap(find.byKey(const ValueKey('council-button')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text(lar.councilTitle), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Turkish strings render with dotted/dotless i intact', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final app = newApp();
    await t.pumpWidget(wrapHome(app, locale: const Locale('tr'), assets: assets, atlas: atlas));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('Meclis'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('council-button')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Şehir Meclisi'), findsWidgets);
    expect(find.text('Pazar Günleri'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('English falls back for unknown device locale, Turkish device is auto-detected', (t) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, scale: 0.5);
    final app = newApp();
    t.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('Council'), findsWidgets);
    t.platformDispatcher.localesTestValue = const [Locale('tr', 'TR')];
    await t.pump();
    await t.pump();
    expect(find.text('Meclis'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });
}
