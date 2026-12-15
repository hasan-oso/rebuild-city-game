import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/council_screen.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R4 item 4: the council tree and the region map: stars, buying with feedback, refund, locked states, and the plan's
/// layout rules (no overlap, every target >= 48 dp, every text >= 12 sp, RTL) in 3 languages x 3 phones.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const phones = [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)];
  const langs = ['en', 'ar', 'tr'];

  GameEngine withStars({bool all = false}) {
    final e = village();
    e.tick(0.1);
    final r = e.s.region;
    r.records['village'] = r.recordOf('village')
      ..finished = true
      ..goals = true
      ..mastery = all;
    if (all) {
      r.records['town'] = r.recordOf('town')
        ..finished = true
        ..goals = true
        ..mastery = true;
    }
    return e;
  }

  Future<void> openCouncil(WidgetTester t, GameEngine e, String lang) async {
    await pumpOpen<void>(t, locale: Locale(lang), show: (ctx) => CouncilScreen.show(ctx, engine: e));
  }

  Future<void> openRegion(WidgetTester t, GameEngine e, String lang) async {
    await pumpOpen<HubExit>(
      t,
      locale: Locale(lang),
      show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: HubTab.region)),
    );
  }

  testWidgets('council: every branch tab obeys the layout rules (3 languages x 3 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in phones) {
      for (final lang in langs) {
        await setScreen(t, w, h, dpr: 2);
        final e = withStars();
        await openCouncil(t, e, lang);
        final why = '$lang ${w.toInt()}x${h.toInt()}';
        for (final b in e.cfg.councilCfg.branches) {
          await t.tap(find.byKey(ValueKey('council-tab-$b')));
          await t.pump(const Duration(milliseconds: 300));
          final hits = hitsUnder<CouncilScreen>(collectTappables(t, Size(w, h), includeMap: true));
          expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why $b overlap');
          expect(tooSmall(hits), isEmpty, reason: '$why $b small targets');
          expect(textProblems(t), isEmpty, reason: '$why $b text');
          expect(t.takeException(), isNull, reason: '$why $b');
        }
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('council: stars shown, a buy changes the numbers and says so, a short balance says why, refund is two-step', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withStars();
    await openCouncil(t, e, 'en');
    final l = lookupAppLocalizations(const Locale('en'));
    expect(find.text('2'), findsWidgets, reason: 'the star balance chip');
    expect(e.availableStars, 2);
    final before = e.metaEffect('income_pct');
    await t.tap(find.byKey(const ValueKey('council-buy-eco_income_1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.metaEffect('income_pct'), greaterThan(before));
    expect(e.s.council.levelOf('eco_income_1'), 1);
    expect(find.byKey(const ValueKey('council-banner')), findsOneWidget);
    expect(find.text(l.councilBoughtToast('Market Days', 1)), findsOneWidget);
    expect(e.availableStars, 1);
    // the second level costs 2 stars, one is left: the banner names the missing star and nothing is bought
    await t.tap(find.byKey(const ValueKey('council-buy-eco_income_1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.s.council.levelOf('eco_income_1'), 1, reason: 'a buy without enough stars changes nothing');
    expect(e.availableStars, 1);
    expect(find.text(l.councilNeedStars(1)), findsWidgets);
    expect(find.byKey(const ValueKey('council-banner')), findsOneWidget);
    // refund: first tap asks, "keep" changes nothing, "refund" gives the stars back
    await t.tap(find.byKey(const ValueKey('council-respec')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('council-respec-yes')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('council-respec-no')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.availableStars, 1);
    await t.tap(find.byKey(const ValueKey('council-respec')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('council-respec-yes')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.availableStars, 2);
    expect(e.metaEffect('income_pct'), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('council: svc_districts (a "later" node before R6) is buyable now; migration gifts are marked', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withStars(all: true);
    e.s.council.granted['svc_range_1'] = 2;
    await openCouncil(t, e, 'en');
    await t.tap(find.byKey(const ValueKey('council-tab-services')));
    await t.pump(const Duration(milliseconds: 300));
    final l = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l.councilGift), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const ValueKey('council-node-svc_districts')), 80, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.byKey(const ValueKey('council-buy-svc_districts')));
    await t.pump();
    expect(find.text(l.councilLockedLater), findsNothing, reason: 'every node works since R6');
    await t.tap(find.byKey(const ValueKey('council-buy-svc_districts')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.s.council.levelOf('svc_districts'), 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('region: five cities, stars, locked / coming soon states, claim a milestone (3 languages x 3 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in phones) {
      for (final lang in langs) {
        await setScreen(t, w, h, dpr: 2);
        final e = withStars();
        await openRegion(t, e, lang);
        final l = lookupAppLocalizations(Locale(lang));
        final why = '$lang ${w.toInt()}x${h.toInt()}';
        expect(find.byKey(const ValueKey('region-stars-total')), findsOneWidget, reason: why);
        for (final c in e.cfg.regionCfg.cities) {
          await t.ensureVisible(find.byKey(ValueKey('region-city-${c.id}')));
          expect(find.byKey(ValueKey('region-city-${c.id}')), findsOneWidget, reason: '$why ${c.id}');
        }
        await t.ensureVisible(find.byKey(const ValueKey('region-state-harbor')));
        expect(t.widget<Text>(find.byKey(const ValueKey('region-state-harbor'))).data, contains(l.regionComingSoon), reason: why);
        await t.ensureVisible(find.byKey(const ValueKey('region-state-city')));
        expect(t.widget<Text>(find.byKey(const ValueKey('region-state-city'))).data, contains(l.regionLocked), reason: why);
        final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
        expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
        expect(tooSmall(hits), isEmpty, reason: '$why small targets');
        expect(textProblems(t), isEmpty, reason: '$why text');
        expect(t.takeException(), isNull, reason: why);
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('region: the milestone claim pays gems once; the income bonus follows the stars', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withStars(all: true); // 3 + 3 = 6 stars: milestones m3 and m6 are ready
    expect(e.s.region.totalStars, 6);
    await openRegion(t, e, 'en');
    final gems = e.s.gems;
    final m3 = e.cfg.regionCfg.milestones.firstWhere((m) => m.id == 'm3');
    await t.ensureVisible(find.byKey(const ValueKey('region-claim-m3')));
    await t.tap(find.byKey(const ValueKey('region-claim-m3')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.s.gems, gems + m3.gems);
    expect(find.byKey(const ValueKey('region-claim-toast')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('region-claim-m3')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.s.gems, gems + m3.gems, reason: 'a milestone pays once');
    expect(e.regionIncomePct, closeTo(3.0, 1e-9));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('region: cities 4 and 5 stay locked (coming soon) and do not break anything', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withStars(all: true);
    for (final id in ['harbor', 'green_city']) {
      expect(e.cfg.regionCfg.cities.indexWhere((c) => c.id == id), greaterThanOrEqualTo(3));
    }
    expect(e.cfg.stageCount, 3);
    await openRegion(t, e, 'ar');
    for (final id in ['harbor', 'green_city']) {
      await t.ensureVisible(find.byKey(ValueKey('region-state-$id')));
      expect(find.byKey(ValueKey('region-state-$id')), findsOneWidget);
    }
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
