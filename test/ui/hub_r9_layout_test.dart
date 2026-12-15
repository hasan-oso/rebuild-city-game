import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/hub_widgets.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R9: the redesigned hub. One row of navigation (every entry >= 48 dp), four sections, every page clean (no overlap, no
/// clipped / tiny text, no overflow) in ar / en / tr on 320x568, 360x640 and 412x915 at text scale 1.0 and 1.3; every
/// `HubTab` deep link lands in its section; the hub opens on the section with something to claim.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  final cfg = EconomyConfig.loadFile();
  final today = DateTime(2026, 12, 11, 9);

  GameEngine rich() {
    final e = newEngine(seed: 4, cfg: cfg);
    e.s.coins = 1e9;
    e.tick(0.1);
    e.refreshChallenges(today);
    e.s.challenges.daily = [
      DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))..progress = 20,
      DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 1,
    ];
    e.s.decor.add('pond');
    e.s.newTerm.bankedStars = 6;
    final long = cfg.landmarksCfg!.landmarks['old_library']!;
    final k = long.stages.indexWhere((x) => x.workSeconds >= cfg.landmarksCfg!.adMinStageSeconds);
    e.s.landmarks.projects['old_library'] = LandmarkProject()..stagesDone = k;
    e.s.gems = 500;
    e.startLandmark('old_library');
    for (var d = 3; d >= 1; d--) {
      e.claimCalendar(today.subtract(Duration(days: d + 1)));
    }
    e.noteDay(today);
    e.s.life.buildingsBuilt = 60;
    e.tick(1.2);
    e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
    return e;
  }

  /// A city with nothing to claim anywhere.
  GameEngine quiet() {
    final e = newEngine(seed: 4, cfg: cfg);
    e.s.coins = 1e9;
    e.tick(0.1);
    e.refreshChallenges(today);
    e.claimCalendar(today);
    e.noteDay(today);
    return e;
  }

  Future<void> open(WidgetTester t, GameEngine e, Locale locale, {HubTab? tab}) => pumpOpen<HubExit>(
        t,
        locale: locale,
        show: (ctx) => showDialog<HubExit>(
          context: ctx,
          builder: (_) => CityHub(
            engine: e,
            tab: tab ?? HubTab.overview,
            autoTab: tab == null,
            ads: FakeAdService(),
            runAd: (_) async => true,
            clock: () => today,
          ),
        ),
      );

  testWidgets('every page, 3 languages x 3 phones x 2 text scales: clean, and the navigation targets are 48 dp', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)]) {
      for (final scale in const [1.0, 1.3]) {
        for (final lang in kLocales) {
          for (final tab in HubTab.values) {
            await setScreen(t, w, h, dpr: 2);
            t.platformDispatcher.textScaleFactorTestValue = scale;
            final why = '$lang ${w.toInt()}x${h.toInt()} x$scale ${tab.name}';
            await open(t, rich(), Locale(lang), tab: tab);
            await t.pump(const Duration(milliseconds: 300));
            final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
            expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
            final nav = [...hitsUnder<HubNavBar>(hits), ...hitsUnder<HubSubSwitch>(hits)];
            expect(nav, isNotEmpty, reason: '$why navigation');
            expect(tooSmall(nav), isEmpty, reason: '$why small nav targets');
            expect(textProblems(t), isEmpty, reason: '$why text');
            expect(t.takeException(), isNull, reason: why);
            // the end of the page
            final body = find.byKey(ValueKey('hub-body-${tab.name}'));
            await t.drag(body, const Offset(0, -6000));
            await t.pump(const Duration(milliseconds: 300));
            final end = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
            expect(overlaps(clippedToViewports(end)), isEmpty, reason: '$why end overlap');
            expect(textProblems(t), isEmpty, reason: '$why end text');
            expect(t.takeException(), isNull, reason: '$why end');
            await t.pumpWidget(const SizedBox());
          }
        }
      }
    }
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('one row of navigation: four sections; the section of a deep link is the one selected', (t) async {
    await loadAtlas(t);
    await setScreen(t, 320, 568, dpr: 2);
    const expectSection = {
      HubTab.overview: HubSection.city,
      HubTab.indicators: HubSection.city,
      HubTab.needs: HubSection.city,
      HubTab.challenges: HubSection.goals,
      HubTab.calendar: HubSection.goals,
      HubTab.landmarks: HubSection.collection,
      HubTab.rank: HubSection.collection,
      HubTab.region: HubSection.region,
    };
    for (final tab in HubTab.values) {
      expect(HubSection.of(tab), expectSection[tab], reason: tab.name);
      await open(t, rich(), const Locale('en'), tab: tab);
      expect(find.byType(HubNavBar), findsOneWidget);
      expect(t.widget<HubNavBar>(find.byType(HubNavBar)).items.length, 4);
      final bar = t.getRect(find.byType(HubNavBar));
      expect(bar.height, lessThan(70), reason: 'a single row');
      final sel = t.widget<HubNavBar>(find.byType(HubNavBar)).selected;
      expect(HubSection.values[sel], expectSection[tab], reason: 'selected section of ${tab.name}');
      expect(find.byKey(ValueKey('hub-body-${tab.name}')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('sections switch pages and keep the old handles', (t) async {
    await loadAtlas(t);
    await setScreen(t, 320, 568, dpr: 2);
    await open(t, rich(), const Locale('en'), tab: HubTab.overview);
    await t.tap(find.byKey(const ValueKey('hub-sec-goals')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-challenges')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hub-tab-calendar')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-calendar')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hub-sec-collection')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-landmarks')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hub-tab-rank')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-rank')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hub-tab-region')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-region')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hub-sec-city')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hub-body-overview')), findsOneWidget);
  });

  testWidgets('opened without a page: the section with something to claim, the City when nothing is waiting', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    // a visitor waits: City
    await open(t, rich(), const Locale('en'));
    expect(find.byKey(const ValueKey('hub-body-overview')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // no visitor, the calendar waits: Goals / Daily
    final e = rich();
    e.dismissVisitor();
    await open(t, e, const Locale('en'));
    expect(find.byKey(const ValueKey('hub-body-calendar')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // the calendar done, a challenge waits: Goals / Challenges
    e.claimCalendar(today);
    await open(t, e, const Locale('en'));
    expect(find.byKey(const ValueKey('hub-body-challenges')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // nothing at all: City
    await open(t, quiet(), const Locale('en'));
    expect(find.byKey(const ValueKey('hub-body-overview')), findsOneWidget);
    // a page asked for wins over the claim
    await t.pumpWidget(const SizedBox());
    await open(t, rich(), const Locale('en'), tab: HubTab.needs);
    expect(find.byKey(const ValueKey('hub-body-needs')), findsOneWidget);
  });

  testWidgets('a section with something to claim wears a badge', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    await open(t, rich(), const Locale('en'), tab: HubTab.overview);
    expect(find.byKey(const ValueKey('dot-calendar')), findsOneWidget, reason: 'Goals');
    expect(find.byKey(const ValueKey('dot-visitor')), findsOneWidget, reason: 'City');
    await t.pumpWidget(const SizedBox());
    await open(t, quiet(), const Locale('en'), tab: HubTab.overview);
    expect(find.byKey(const ValueKey('dot-calendar')), findsNothing);
    expect(find.byKey(const ValueKey('dot-challenges')), findsNothing);
    expect(find.byKey(const ValueKey('dot-rank')), findsNothing);
  });
}
