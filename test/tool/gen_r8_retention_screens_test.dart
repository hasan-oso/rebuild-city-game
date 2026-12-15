import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/city_visitors.dart';
import 'package:omranha/game/config.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';

/// R8 retention wiring: the Daily (calendar), Rank (medals) and visitor views of the Mayor hub, Arabic and English at
/// 320x568. Writes docs/screenshots/r8_retention_NAME_LANG_WxH.png.
/// Run: flutter test test/tool/gen_r8_retention_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  final cfg = EconomyConfig.loadFile();
  final today = DateTime(2026, 12, 10, 9);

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

  GameEngine engine({int streak = 0, bool missed = false}) {
    final e = newEngine(seed: 4, cfg: cfg);
    e.s.coins = 1e6;
    e.tick(0.1);
    for (var d = streak; d >= 1; d--) {
      e.claimCalendar(today.subtract(Duration(days: d + (missed ? 2 : 0))));
    }
    e.noteDay(today);
    return e;
  }

  for (final lang in ['ar', 'en']) {
    for (final (w, h) in [(320.0, 568.0)]) {
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r8 retention screens $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        await loadAtlas(t);
        final key = GlobalKey();
        final ads = FakeAdService();

        Future<void> hub(GameEngine e, HubTab tab) async {
          await t.pumpWidget(RepaintBoundary(
            key: key,
            child: hostApp(
              locale: Locale(lang),
              opener: (context) => TextButton(
                onPressed: () => showDialog<HubExit>(
                    context: context, builder: (_) => CityHub(engine: e, tab: tab, ads: ads, runAd: (_) async => true, clock: () => today)),
                child: const Text('open'),
              ),
            ),
          ));
          await t.tap(find.text('open'));
          await t.pump(const Duration(milliseconds: 500));
          await t.pump(const Duration(milliseconds: 500));
        }

        // 1. today waits (day 4 of a streak)
        await hub(engine(streak: 3), HubTab.calendar);
        await save(t, key, 'r8_retention_calendar_$tag');
        await t.pumpWidget(const SizedBox());

        // 2. a missed day: the repair offer
        await hub(engine(streak: 3, missed: true), HubTab.calendar);
        await save(t, key, 'r8_retention_calendar_missed_$tag');
        await t.pumpWidget(const SizedBox());

        // 3. the 28-day track (scrolled down)
        await hub(engine(streak: 9), HubTab.calendar);
        await t.dragUntilVisible(find.byKey(const ValueKey('calendar-track')), find.byType(SingleChildScrollView).last, const Offset(0, -80));
        await t.pump(const Duration(milliseconds: 300));
        await save(t, key, 'r8_retention_track_$tag');
        await t.pumpWidget(const SizedBox());

        // 4. ranks and medals
        final r = engine(streak: 2);
        r.s.life.buildingsBuilt = 60;
        r.s.life.collected = 400;
        r.s.life.upgrades = 30;
        r.tick(1.2);
        await hub(r, HubTab.rank);
        await save(t, key, 'r8_retention_rank_$tag');
        await t.pumpWidget(const SizedBox());

        // 5. a visitor on the Overview
        final v = engine(streak: 2);
        v.s.ret.visitors.waiting = const VisitorOffer(kindId: 'tourists', startedSec: 0, expiresSec: 90);
        await hub(v, HubTab.overview);
        await save(t, key, 'r8_retention_visitor_$tag');
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
