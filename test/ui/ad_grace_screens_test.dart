import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/config/ads_config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/dialogs.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/main_hud.dart';
import 'package:omranha/ui/widgets.dart';

import '../helpers.dart';

/// Plan 8.2: during a new player's first 5 minutes of active play NO ad widget exists on any screen; after them the
/// same screens show their ads. One finder for "an ad widget": the AD badge, a plain "AD" label, and the known ad keys.
int adWidgets(WidgetTester t) {
  var n = t.widgetList(find.byType(AdBadge)).length + t.widgetList(find.text('AD')).length;
  for (final k in const [
    'half-price',
    'goal-double',
    'offline-double-button',
    'shop-wheel-open-button',
    'shop-ad-gems-tile',
    'shop-ad-coins-tile',
    'build-free-upgrade-watch-button',
    'low-money-strip',
    'ad-coins-button',
  ]) {
    n += t.widgetList(find.byKey(ValueKey(k))).length;
  }
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<(HomeScreenState, GameEngine, FakeAdService)> pumpHome(WidgetTester t, {required double played}) async {
    await setScreen(t, 360, 800, dpr: 2);
    final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.25);
    final engine = newEngine(seed: 5);
    engine.s.sessions = 5;
    engine.s.stats.collected = 5;
    engine.s.levels[0] = 1;
    engine.s.levels[2] = 1;
    engine.s.coins = 0; // short of money: the low-money strip and the half-price offer have a reason to exist
    final ads = FakeAdService()..playedSeconds = () => played;
    final app = newApp(engine: engine, ads: ads);
    await t.pumpWidget(wrapHome(app, assets: assets, atlas: atlas));
    await t.pump();
    await pumpSeconds(t, 1);
    return (t.state<HomeScreenState>(find.byType(HomeScreen)), engine, ads);
  }

  /// Walks the screens and returns the ad widget count of each.
  Future<Map<String, int>> walk(WidgetTester t, {required double played}) async {
    final out = <String, int>{};
    final (home, engine, ads) = await pumpHome(t, played: played);
    out['main'] = adWidgets(t);

    home.sheetLane.value = 2;
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    out['building sheet'] = adWidgets(t);
    home.sheetLane.value = null;
    await t.pump(const Duration(milliseconds: 500));

    await t.tap(find.byKey(const ValueKey('shop-button')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    out['shop'] = adWidgets(t);
    await t.tap(find.byKey(const ValueKey('shop-close-button')));
    await t.pump(const Duration(milliseconds: 500));

    for (final tab in [HubTab.overview, HubTab.challenges, HubTab.landmarks]) {
      home.openHub(tab: tab);
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      out['hub ${tab.name}'] = adWidgets(t);
      await t.tap(find.byKey(const ValueKey('hub-close')));
      await t.pump(const Duration(milliseconds: 500));
    }

    // the welcome-back dialog, exactly as the home screen builds it
    final navigator = home.context;
    showDialog<dynamic>(
      context: navigator,
      builder: (_) => OfflineDialog(amount: 1234, seconds: 7200, adAvailable: ads.rewardedAvailable, gemsCost: 5, gemsAvailable: true),
    );
    await t.pump(const Duration(milliseconds: 500));
    out['welcome back'] = adWidgets(t);
    await t.tap(find.byKey(const ValueKey('offline-collect-button')));
    await t.pump(const Duration(milliseconds: 500));

    // the quest claim popup (double with an ad) and the emergency offer slot
    showDialog<int>(
      context: navigator,
      builder: (_) => GoalClaimDialog(reward: 100, canDouble: ads.rewardedStatusFor(RewardedKind.questDouble) == RewardedStatus.ready),
    );
    await t.pump(const Duration(milliseconds: 500));
    out['goal claim'] = adWidgets(t);
    Navigator.of(navigator, rootNavigator: true).pop();
    await t.pump(const Duration(milliseconds: 500));

    engine.spawnIncident(kind: 'fire', parcel: 0);
    await pumpSeconds(t, 1.5);
    out['emergency'] = adWidgets(t);
    await t.pumpWidget(const SizedBox());
    return out;
  }

  testWidgets('first 5 minutes of play: not one ad widget on any screen', (t) async {
    final r = await walk(t, played: 30);
    for (final e in r.entries) {
      expect(e.value, 0, reason: '${e.key} shows an ad widget during the grace');
    }
  });

  testWidgets('the emergency offer slot shows no ad in the grace, and its help button after it', (t) async {
    await setScreen(t, 360, 640, dpr: 2);
    final engine = newEngine(seed: 5);
    Widget offer(FakeAdService ads) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: OfferButton(
                engine: engine,
                ads: ads,
                goldActive: false,
                emergencyHelp: true,
                onGold: () {},
                onEmergency: () {},
                onBoost: () {},
                freeCoinsRun: () async => false,
              ),
            ),
          ),
        );
    await t.pumpWidget(offer(FakeAdService()..playedSeconds = () => 5));
    expect(adWidgets(t), 0);
    await t.pumpWidget(offer(FakeAdService()..playedSeconds = () => AdsConfig.firstSessionNoAdsSec + 1.0));
    expect(adWidgets(t), greaterThan(0));
  });

  testWidgets('after the grace the same screens show their ads', (t) async {
    final r = await walk(t, played: AdsConfig.firstSessionNoAdsSec + 5.0);
    // ignore: avoid_print
    print('ad widgets after the grace: $r');
    for (final k in ['building sheet', 'shop', 'welcome back']) {
      expect(r[k], greaterThan(0), reason: '$k shows no ad after the grace');
    }
    expect(r.values.fold(0, (a, b) => a + b), greaterThan(3));
  });
}
