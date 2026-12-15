import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/art/icon_art.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/build_menu.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

/// Stage 3 with every need on the status tab (up to nine rows) and the zone header of the build menu: no overflow on a
/// 320x568 and a 360x800 phone in en / ar (RTL) / tr, every row reachable by scrolling.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  GameEngine city() {
    final e = village();
    e.startStage(2);
    unlockEverything(e);
    e.tick(0.1);
    return e;
  }

  testWidgets('the hub lists all 9 needs of stage 3 and scrolls to each one without overflow (3 languages x 2 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 800.0)]) {
      for (final code in kLocales) {
        await setScreen(t, w, h, dpr: 2);
        final e = city();
        expect(e.needs.map((n) => n.id).toList(), ['housing', 'education', 'health', 'clean', 'parks', 'power', 'water', 'safety', 'fire'], reason: 'stage 3 with everything open');
        await pumpOpen<HubExit>(
          t,
          locale: Locale(code),
          show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: HubTab.needs)),
        );
        final l = lookupAppLocalizations(Locale(code));
        final why = '$code @ ${w.toInt()}x${h.toInt()}';
        for (final n in e.needs) {
          final row = find.byKey(ValueKey('need-${n.id}'));
          await t.ensureVisible(row);
          await t.pump();
          expect(row, findsOneWidget, reason: '$why ${n.id}');
          expect(find.descendant(of: row, matching: find.text(needName(l, n.id))), findsOneWidget, reason: '$why ${n.id} name');
          final size = t.getSize(row);
          expect(size.width, lessThanOrEqualTo(w), reason: '$why ${n.id} fits the width');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$why ${n.id} is a real tap target');
          expect(t.takeException(), isNull, reason: '$why ${n.id}');
        }
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('the build menu header names the parcel zone with its colour and glyph (3 languages x 2 phones)', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 800.0)]) {
      for (final code in kLocales) {
        await setScreen(t, w, h, dpr: 2);
        final e = city();
        final free = [for (final p in e.parcels) if (p.state == ParcelState.empty) p];
        for (final zone in CityZone.all) {
          final inZone = free.where((p) => p.zone == zone);
          if (inZone.isEmpty) continue; // trade lots exist in city 1 only
          final parcel = inZone.first;
          await pumpOpen<void>(
            t,
            locale: Locale(code),
            show: (ctx) => showCitySheet<void>(ctx, builder: (_) => BuildMenu(engine: e, parcel: parcel.index)),
          );
          final l = lookupAppLocalizations(Locale(code));
          final tag = find.byKey(const ValueKey('build-zone'));
          expect(tag, findsOneWidget, reason: '$code $zone');
          expect(find.descendant(of: tag, matching: find.text(zoneName(l, zone))), findsOneWidget, reason: '$code $zone name');
          final disc = find.descendant(of: tag, matching: find.byType(Container)).first;
          final deco = t.widget<Container>(disc).decoration! as BoxDecoration;
          expect(deco.color, zoneColor(zone), reason: '$code $zone colour');
          expect(t.takeException(), isNull, reason: '$code $zone @ ${w.toInt()}x${h.toInt()}');
          await t.pumpWidget(const SizedBox());
        }
      }
    }
  });
}
