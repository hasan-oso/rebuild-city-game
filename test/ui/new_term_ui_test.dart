import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/new_term_sheet.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R6 item 4: the region card, the new-term summary and the charter picker.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  GameEngine done() {
    final e = village();
    final cs = e.cfg.regionCfg.cities;
    for (var i = 0; i < e.cfg.stageCount && i < cs.length; i++) {
      e.s.region.records[cs[i].id] = e.s.region.recordOf(cs[i].id)
        ..finished = true
        ..goals = true;
    }
    return e;
  }

  Future<void> openHub(WidgetTester t, GameEngine e, String lang) => pumpOpen<HubExit>(
        t,
        locale: Locale(lang),
        show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: HubTab.region)),
      );

  testWidgets('the region card offers the new term only when every city is done', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    await openHub(t, village(), 'en');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('region-newterm')), findsOneWidget);
    expect(find.byKey(const ValueKey('newterm-open')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await openHub(t, done(), 'en');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('newterm-open')), findsOneWidget);
  });

  testWidgets('summary and picker obey the layout rules (3 languages x 3 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)]) {
      for (final lang in kLocales) {
        await setScreen(t, w, h, dpr: 2);
        final e = done();
        await pumpOpen<bool>(t, locale: Locale(lang), show: (ctx) => NewTermSheet.show(ctx, e).then((_) => false));
        await t.pump(const Duration(milliseconds: 300));
        final why = '$lang ${w.toInt()}x${h.toInt()}';
        final hits = hitsUnder<NewTermSheet>(collectTappables(t, Size(w, h), includeMap: true));
        expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
        expect(tooSmall(hits), isEmpty, reason: '$why small targets');
        expect(textProblems(t), isEmpty, reason: '$why text');
        expect(t.takeException(), isNull, reason: why);
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('conflicting conditions are blocked, the slots are limited, start asks to confirm and restarts', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = done();
    await pumpOpen<bool>(t, locale: const Locale('en'), show: (ctx) => NewTermSheet.show(ctx, e).then((_) => false));
    await t.pump(const Duration(milliseconds: 300));
    Future<void> tap(String k) async {
      final f = find.byKey(ValueKey(k));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 200));
    }

    await tap('charter-more_incidents');
    expect(find.textContaining('1 of ${e.charterSlots}'), findsWidgets);
    // conflicts with the picked one, and the single slot is used: tapping does nothing
    await tap('charter-stormy_season');
    expect(find.textContaining('1 of ${e.charterSlots}'), findsWidgets);
    await tap('newterm-start');
    expect(find.byKey(const ValueKey('newterm-confirm-yes')), findsOneWidget);
    await tap('newterm-confirm-yes');
    expect(e.s.newTerm.termsCompleted, 1);
    expect(e.s.newTerm.charter, ['more_incidents']);
    expect(e.stage, 0);
  });
}
