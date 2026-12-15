import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R6 item 5: district manager seats (region tab) and decor spots (challenges tab).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  GameEngine seated() {
    final e = village();
    e.s.council.bought['svc_districts'] = 2;
    e.s.council.bought['ppl_decor'] = 1;
    e.s.decor.addAll(['pond', 'bench_set', 'oak_grove']);
    e.s.questsClaimed = 99;
    e.s.city.districts.addAll([for (final d in e.districts) d.id]);
    e.refreshCity();
    return e;
  }

  Future<void> open(WidgetTester t, GameEngine e, HubTab tab, String lang) => pumpOpen<HubExit>(
        t,
        locale: Locale(lang),
        show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: tab)),
      );

  testWidgets('both views obey the layout rules (3 languages x 3 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)]) {
      for (final lang in kLocales) {
        for (final tab in [HubTab.region, HubTab.challenges]) {
          await setScreen(t, w, h, dpr: 2);
          final e = seated();
          await open(t, e, tab, lang);
          await t.pump(const Duration(milliseconds: 300));
          final why = '$lang ${w.toInt()}x${h.toInt()} ${tab.name}';
          final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
          expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
          expect(tooSmall(hits), isEmpty, reason: '$why small targets');
          expect(textProblems(t), isEmpty, reason: '$why text');
          expect(t.takeException(), isNull, reason: why);
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('seating a manager and showing decor work from the screens', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = seated();
    await open(t, e, HubTab.region, 'en');
    await t.pump(const Duration(milliseconds: 300));
    final district = e.districts.firstWhere((d) => d.owned).id;
    final seat = find.byKey(ValueKey('district-seat-$district'), skipOffstage: false);
    expect(find.byKey(const ValueKey('district-managers'), skipOffstage: false), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('district-managers'), skipOffstage: false));
    await t.pump();
    await t.tap(seat);
    await t.pump(const Duration(milliseconds: 300));
    final first = e.cfg.managers.managers.first.id;
    await t.tap(find.byKey(ValueKey('seat-$first')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.districtManagerOf(district), first);
    await t.pumpWidget(const SizedBox());

    await open(t, e, HubTab.challenges, 'en');
    await t.pump(const Duration(milliseconds: 300));
    final decor = find.byKey(const ValueKey('decor-pond'));
    await t.ensureVisible(decor);
    await t.tap(decor);
    await t.pump(const Duration(milliseconds: 300));
    expect(e.s.decorShown, ['pond']);
  });
}
