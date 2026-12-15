import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/challenges_tab.dart' show RunAd;
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/calendar_tab.dart';
import 'package:omranha/ui/retention_texts.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/rank_tab.dart';
import 'package:omranha/ui/visitor_card.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R8: the calendar (Daily), the ranks (Rank) and the visitor card inside the Mayor hub, in 3 languages on the two
/// smallest phones: no overflow, no overlap, 48 dp targets, the red dots, the ad gating of the repair button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  final cfg = EconomyConfig.loadFile();
  final today = DateTime(2026, 12, 10, 9);

  GameEngine engine() {
    final e = newEngine(seed: 4, cfg: cfg);
    e.s.coins = 1e9;
    e.tick(0.1);
    return e;
  }

  /// Three claimed days, then a gap: today shows the missed-day box.
  GameEngine withMissedDay() {
    final e = engine();
    for (var d = 3; d >= 1; d--) {
      e.claimCalendar(today.subtract(Duration(days: d + 1)));
    }
    e.noteDay(today);
    return e;
  }

  Future<void> open(WidgetTester t, GameEngine e, HubTab tab, String lang, {AdService? ads, RunAd? runAd}) =>
      pumpOpen<HubExit>(
        t,
        locale: Locale(lang),
        show: (ctx) => showDialog<HubExit>(
          context: ctx,
          builder: (_) => CityHub(engine: e, tab: tab, ads: ads, runAd: runAd, clock: () => today),
        ),
      );

  void expectClean(WidgetTester t, double w, double h, String why) {
    final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
    expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
    // 48 dp targets for everything R8 adds (the older hub rows keep their own sizes)
    final mine = [...hitsUnder<VisitorCard>(hits), ...hitsUnder<CalendarTab>(hits), ...hitsUnder<RankTab>(hits)];
    expect(tooSmall(mine), isEmpty, reason: '$why small targets');
    expect(textProblems(t), isEmpty, reason: '$why text');
    expect(t.takeException(), isNull, reason: why);
  }

  testWidgets('layout: Daily, Rank and Overview-with-visitor, 3 languages x 2 phones', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0)]) {
      for (final lang in kLocales) {
        for (final tab in [HubTab.calendar, HubTab.rank, HubTab.overview]) {
          await setScreen(t, w, h, dpr: 2);
          final e = withMissedDay();
          e.s.life.buildingsBuilt = 500;
          e.tick(1.2);
          e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
          final ads = FakeAdService();
          await open(t, e, tab, lang, ads: ads, runAd: (_) async => true);
          await t.pump(const Duration(milliseconds: 300));
          expectClean(t, w, h, '$lang ${w.toInt()}x${h.toInt()} ${tab.name}');
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('claiming today with one tap pays once and the button goes', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = engine();
    await open(t, e, HubTab.calendar, 'en');
    final coins = e.s.coins;
    expect(find.byKey(const ValueKey('calendar-claim')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('calendar-claim')));
    await t.pump(const Duration(milliseconds: 400));
    expect(e.s.coins, greaterThan(coins));
    expect(e.calendar.totalClaims, 1);
    expect(find.byKey(const ValueKey('calendar-claim')), findsNothing);
    expect(find.byKey(const ValueKey('calendar-toast')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-day-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('track-day-1')), findsWidgets);
  });

  testWidgets('the missed-day box offers the ad repair; the reward is granted once, after the ad', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withMissedDay();
    var runs = 0;
    await open(t, e, HubTab.calendar, 'en', ads: FakeAdService(), runAd: (_) async {
      runs++;
      return true;
    });
    expect(find.byKey(const ValueKey('calendar-missed')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-repair')), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('calendar-repair')));
    await t.tap(find.byKey(const ValueKey('calendar-repair')));
    await t.pump(const Duration(milliseconds: 400));
    expect(runs, 1);
    expect(e.calendarMissed(today), 0);
    expect(find.byKey(const ValueKey('calendar-repair')), findsNothing);
  });

  testWidgets('a failed ad repairs nothing', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withMissedDay();
    await open(t, e, HubTab.calendar, 'en', ads: FakeAdService(), runAd: (_) async => false);
    await t.ensureVisible(find.byKey(const ValueKey('calendar-repair')));
    await t.tap(find.byKey(const ValueKey('calendar-repair')));
    await t.pump(const Duration(milliseconds: 400));
    expect(e.calendarMissed(today), greaterThan(0));
  });

  testWidgets('no ad buttons in the first 5 play minutes, nor when no ad is ready, nor without an ad service', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final grace = FakeAdService()..playedSeconds = () => 10.0;
    expect(grace.adsVisible, isFalse);
    var e = withMissedDay();
    await open(t, e, HubTab.calendar, 'en', ads: grace, runAd: (_) async => true);
    expect(find.byKey(const ValueKey('calendar-missed')), findsOneWidget, reason: 'the missed-day state itself stays');
    expect(find.byKey(const ValueKey('calendar-repair')), findsNothing);
    await t.pumpWidget(const SizedBox());
    e = withMissedDay();
    await open(t, e, HubTab.calendar, 'en', ads: FakeAdService(available: false), runAd: (_) async => true);
    expect(find.byKey(const ValueKey('calendar-repair')), findsNothing);
    await t.pumpWidget(const SizedBox());
    e = withMissedDay();
    await open(t, e, HubTab.calendar, 'en');
    expect(find.byKey(const ValueKey('calendar-repair')), findsNothing);
  });

  testWidgets('Rank: the rank card, a reached medal is claimed once', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = engine();
    e.s.life.buildingsBuilt = 500;
    e.tick(1.2);
    await open(t, e, HubTab.rank, 'en');
    expect(find.byKey(const ValueKey('rank-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('rank-bar')), findsOneWidget);
    final key = find.byKey(const ValueKey('medal-claim-builder'));
    await t.dragUntilVisible(key, find.byType(SingleChildScrollView).last, const Offset(0, -80));
    final points = e.s.ret.mayor.points;
    await t.tap(key);
    await t.pump(const Duration(milliseconds: 400));
    expect(e.s.ret.mayor.points, greaterThan(points));
    final after = e.s.ret.mayor.points;
    await t.pump(const Duration(milliseconds: 600));
    expect(e.s.ret.mayor.points, after);
  });

  testWidgets('Visitor card: name, stay time, options; choosing pays and removes it', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = engine();
    e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
    await open(t, e, HubTab.overview, 'en');
    expect(find.byKey(const ValueKey('visitor-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('visitor-name')), findsOneWidget);
    // one compact row first; a tap opens the choices
    expect(find.byKey(const ValueKey('visitor-option-0')), findsNothing);
    await t.tap(find.byKey(const ValueKey('visitor-open')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('visitor-stay')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('visitor-option-0')));
    await t.pump(const Duration(milliseconds: 400));
    expect(e.s.ret.visitors.helped, 1);
    expect(find.byKey(const ValueKey('visitor-card')), findsNothing);
  });

  testWidgets('red dots: Daily while a day waits, Rank for a medal, Overview for a visitor; none when all is claimed', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = engine();
    e.s.life.buildingsBuilt = 500;
    e.tick(1.2);
    e.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 100000);
    await open(t, e, HubTab.overview, 'en');
    expect(find.byKey(const ValueKey('dot-calendar')), findsOneWidget);
    expect(find.byKey(const ValueKey('dot-rank')), findsOneWidget);
    expect(find.byKey(const ValueKey('dot-visitor')), findsOneWidget);
    await t.pumpWidget(const SizedBox());

    e.claimCalendar(today);
    e.claimAllMayor();
    e.dismissVisitor();
    await open(t, e, HubTab.overview, 'en');
    expect(find.byKey(const ValueKey('dot-calendar')), findsNothing);
    expect(find.byKey(const ValueKey('dot-rank')), findsNothing);
    expect(find.byKey(const ValueKey('dot-visitor')), findsNothing);
  });

  test('every config id has a text in en, ar and tr', () {
    final vis = cfg.visitorsCfg!;
    for (final lang in kLocales) {
      final l = lookupAppLocalizations(Locale(lang));
      for (final a in cfg.mayorCfg!.achievements) {
        expect(mayorAchName(l, a.id).trim(), isNotEmpty, reason: '${a.id} $lang');
        expect(mayorAchDesc(l, a.id, '5').contains('5'), isTrue, reason: '${a.id} $lang target');
      }
      for (final r in cfg.mayorCfg!.ranks) {
        expect(mayorRankName(l, r.id).trim(), isNotEmpty, reason: '${r.id} $lang');
      }
      for (final k in vis.kinds) {
        expect(visitorName(l, k.id).trim(), isNotEmpty, reason: '${k.id} $lang');
        expect(visitorText(l, k.id).trim(), isNotEmpty, reason: '${k.id} $lang');
      }
    }
  });
}
