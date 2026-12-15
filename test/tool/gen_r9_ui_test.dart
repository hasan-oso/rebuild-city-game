import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/app.dart' show resolveLocale;
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/build_menu.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/low_money.dart';
import 'package:omranha/ui/shop_dialog.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// Round 9 visual language screenshots: main screen start/mid, build menu, building sheet (affordable and not),
/// shop, settings, low-money strip. en + ar, 360x640 and 320x568. Writes docs/screenshots/r9_ui_*.png.
/// Run: flutter test test/tool/gen_r9_ui_test.dart --timeout 20m
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadCairo();
    SfxPlayer.instance.enabled = false;
  });

  Future<void> save(WidgetTester t, GlobalKey key, String name) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2);
      return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }

  Widget shell(Locale locale, GlobalKey key, Widget Function(BuildContext) opener) => RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: resolveLocale,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
          home: Scaffold(
            backgroundColor: const Color(0xFF8FBF7A),
            body: Builder(builder: (c) => Align(alignment: Alignment.bottomCenter, child: opener(c))),
          ),
        ),
      );

  for (final lang in ['en', 'ar', 'tr']) {
    for (final (w, h) in [(360.0, 640.0), (320.0, 568.0)]) {
      if (lang == 'tr' && w > 320) continue;
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      final locale = Locale(lang);

      testWidgets('r9 main $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.75);
        final points = await loadParcelPoints(t, stages: [1]);
        final key = GlobalKey();
        final engine = newEngine(seed: 7);
        final app = newApp(engine: engine);
        await t.pumpWidget(RepaintBoundary(key: key, child: wrapHome(app, locale: locale, assets: assets, atlas: atlas, points: points)));
        await t.pump();
        await pumpSeconds(t, 2);
        await save(t, key, 'r9_ui_main_start_$tag');
        engine.s.coins = 5e5;
        engine.s.levels[0] = 12;
        engine.s.levels[1] = 3;
        engine.s.city.districts.addAll(['east']);
        for (final (i, ty) in [(0, 'house'), (1, 'house'), (2, 'school'), (3, 'house')]) {
          engine.s.city.parcels[i]
            ..type = ty
            ..level = 1
            ..state = ParcelState.built;
        }
        engine.refreshCity();
        await pumpSeconds(t, 20);
        await save(t, key, 'r9_ui_main_mid_$tag');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });

      testWidgets('r9 sheets $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final (assets, _) = await loadStageAssets(t, stages: [1], scale: 0.5);

        // build menu
        var key = GlobalKey();
        var e = village();
        unlockEverything(e);
        await t.pumpWidget(shell(locale, key, (c) => BuildMenu(engine: e, parcel: 0)));
        await pumpSeconds(t, 0.5);
        await save(t, key, 'r9_ui_build_menu_$tag');
        await t.pumpWidget(const SizedBox());

        // building sheet affordable / not
        for (final (name, coins) in [('afford', 1e9), ('poor', 0.0)]) {
          key = GlobalKey();
          e = newEngine(seed: 3);
          e.s.levels[0] = 5;
          e.s.coins = coins;
          await t.pumpWidget(shell(locale, key,
              (c) => Padding(padding: const EdgeInsets.only(bottom: 8), child: UpgradeSheet(engine: e, assets: assets[0]!, lane: 0, onClose: () {}, ads: FakeAdService()))));
          await pumpSeconds(t, 0.5);
          await save(t, key, 'r9_ui_building_${name}_$tag');
          await t.pumpWidget(const SizedBox());
        }

        // shop
        key = GlobalKey();
        e = village();
        e.s.gems = 120;
        await t.pumpWidget(shell(locale, key, (c) => SizedBox(height: h, child: ShopDialog(engine: e, ads: FakeAdService()))));
        await pumpSeconds(t, 0.5);
        await save(t, key, 'r9_ui_shop_$tag');
        await t.pumpWidget(const SizedBox());

        // settings
        key = GlobalKey();
        final app = newApp(engine: village());
        await t.pumpWidget(shell(locale, key, (c) => SizedBox(height: h, child: SettingsDialog(app: app, onShare: () {}))));
        await pumpSeconds(t, 0.5);
        await save(t, key, 'r9_ui_settings_$tag');
        await t.pumpWidget(const SizedBox());

        // low-money strip
        key = GlobalKey();
        e = newEngine(seed: 3);
        e.s.levels[0] = 150;
        final ads = FakeAdService();
        final lm = LowMoneyController(engine: e, ads: ads, runAd: () => ads.showRewarded(RewardedKind.lowMoney));
        lm.show(2500, () => true);
        await t.pumpWidget(shell(locale, key, (c) => Padding(padding: const EdgeInsets.all(10), child: LowMoneySlot(controller: lm))));
        await pumpSeconds(t, 0.5);
        await save(t, key, 'r9_ui_low_money_$tag');
        await t.pumpWidget(const SizedBox());
        lm.dispose();
        ads.dispose();
        expect(t.takeException(), isNull);
      });
    }
  }
}
