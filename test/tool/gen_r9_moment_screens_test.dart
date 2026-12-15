import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/audio/sfx.dart';
import 'package:omranha/game/connectivity.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/landmark_art.dart';
import 'package:omranha/ui/atlas_image.dart';
import 'package:omranha/ui/connectivity_gate.dart';
import 'package:omranha/ui/milestone_banner.dart';
import 'package:omranha/ui/moments.dart';
import 'package:omranha/ui/new_term_sheet.dart';
import 'package:omranha/ui/story_ui.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import '../ui/city_ui_support.dart';
import '../ui/moments_support.dart';

/// Round 9 "moments of play": every medium and big celebration, the term sheet, the story card with its speaker, the
/// offline gate. ar + en, 320x568 and 360x640. Writes docs/screenshots/r9_moment_NAME_LANG_WxH.png.
/// Run: flutter test test/tool/gen_r9_moment_screens_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SfxPlayer.instance.enabled = false; // no audio device in tests
    await loadCairo();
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

  // a calm village-like backdrop so the shade of a big moment reads like it does over the map
  Widget backdrop(GlobalKey key, Widget child) => DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8ED1FC), Color(0xFFA8DB82)])),
        child: child,
      );

  for (final lang in ['ar', 'en']) {
    for (final (w, h) in [(320.0, 568.0), (360.0, 640.0)]) {
      final tag = '${lang}_${w.toInt()}x${h.toInt()}';
      testWidgets('r9 moments $tag', (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (_, atlas) = await loadStageAssets(t, stages: const [], scale: 0.75);
        SpriteAtlasHolder.atlas = atlas;
        await t.runAsync(() async {
          await LandmarkArt.instance.ensureManifest();
          await LandmarkArt.instance.load('town_clock_tower', 3);
        });
        final l = lookupAppLocalizations(Locale(lang));
        final engine = newEngine(seed: 3);
        engine.s.newTerm.termSeconds = 2 * 3600 + 14 * 60;
        engine.s.life.maxPopulation = 4820;
        engine.s.reqAnswered = 17;
        engine.s.finaleStars[0] = 3;
        engine.s.finaleStars[1] = 2;
        final key = GlobalKey();

        // ---- medium: the stamp banners (the icon has just landed, the ring is still opening)
        for (final (name, info) in [
          ('built', MilestoneInfo.message(1, l.bannerBuilt('Park'), icon: 'b_house_2')),
          ('district', MilestoneInfo.message(2, l.bannerDistrict(districtName(l, 'east')), icon: 'land_sign')),
          ('alert', MilestoneInfo.message(3, l.cityBannerProblem('Garbage'), icon: 'pb_garbage', alert: true)),
        ]) {
          await t.pumpWidget(RepaintBoundary(key: key, child: momentHost(
            locale: Locale(lang),
            child: (context) => backdrop(key, SafeArea(child: Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.only(top: 80), child: MilestoneBanner(info: info))))),
          )));
          await t.pump();
          await t.pump(const Duration(milliseconds: 220));
          await save(t, key, 'r9_moment_banner_${name}_$tag');
          await t.pump(const Duration(milliseconds: 1200));
        }

        // ---- big: one card each, 1.6 s in (the count has landed, the last rays are fading)
        for (final (name, build) in allBigMoments(engine)) {
          await t.pumpWidget(RepaintBoundary(key: key, child: momentHost(
            locale: Locale(lang),
            child: (context) => backdrop(key, Center(child: TextButton(onPressed: () => showBigMoment(context, build(l)), child: const Text('open')))),
          )));
          await t.tap(find.text('open'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 1700));
          await save(t, key, 'r9_moment_big_${name}_$tag');
          await t.pump(const Duration(milliseconds: 1500));
          await t.tap(find.byKey(const ValueKey('moment-continue')));
          await t.pump(const Duration(milliseconds: 600));
        }

        // ---- the term sheet (proudest moment): top of the sheet, then the next-city preview further down
        final done = village();
        final cs = done.cfg.regionCfg.cities;
        for (var i = 0; i < done.cfg.stageCount && i < cs.length; i++) {
          done.s.region.records[cs[i].id] = done.s.region.recordOf(cs[i].id)
            ..finished = true
            ..goals = true;
        }
        done.s.newTerm.termSeconds = 3 * 3600 + 5 * 60;
        done.s.life.maxPopulation = 5120;
        done.s.reqAnswered = 23;
        done.s.finaleStars[0] = 3;
        await t.pumpWidget(RepaintBoundary(key: key, child: momentHost(
          locale: Locale(lang),
          child: (context) => backdrop(key, Center(child: TextButton(onPressed: () => NewTermSheet.show(context, done), child: const Text('open')))),
        )));
        await t.tap(find.text('open'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 1400));
        await save(t, key, 'r9_moment_term_top_$tag');
        await t.ensureVisible(find.byKey(const ValueKey('newterm-next')));
        await t.pump(const Duration(milliseconds: 400));
        await save(t, key, 'r9_moment_term_next_$tag');

        await t.pumpWidget(const SizedBox());

        // ---- the story card with its speaker (typing: bounce + dots; done: tap to continue + star)
        final beat = done.cfg.story.firstWhere((b) => b.pageKeys.length > 1);
        await t.pumpWidget(RepaintBoundary(key: key, child: momentHost(
          locale: Locale(lang),
          child: (context) => backdrop(key, Center(child: TextButton(onPressed: () => showStoryDialog(context, beat), child: const Text('open')))),
        )));
        await t.tap(find.text('open'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
        await save(t, key, 'r9_moment_story_typing_$tag');
        await t.pump(const Duration(seconds: 6));
        await save(t, key, 'r9_moment_story_done_$tag');

        await t.pumpWidget(const SizedBox());

        // ---- waiting and failure: the offline gate (before and after a retry that found nothing)
        final m = ConnectivityMonitor(checker: FakeConnectivityChecker(online: false));
        await m.check();
        await t.pumpWidget(RepaintBoundary(key: key, child: momentHost(locale: Locale(lang), child: (context) => OfflineScreen(onRetry: m.check))));
        await t.pump(const Duration(milliseconds: 300));
        await save(t, key, 'r9_moment_offline_$tag');
        await t.tap(find.byKey(const ValueKey('offlineRetry')));
        await t.pump(const Duration(milliseconds: 150));
        await save(t, key, 'r9_moment_offline_checking_$tag');
        await t.pump(const Duration(milliseconds: 900));
        await save(t, key, 'r9_moment_offline_still_$tag');
        m.dispose();
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
