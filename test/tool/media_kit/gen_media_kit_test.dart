import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart' hide testWidgets;
import 'package:flutter_test/flutter_test.dart' as ft show testWidgets;
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_view.dart';
import 'package:omranha/ui/focus_target.dart';

import '../../helpers.dart';
import 'kit.dart';
import 'recorder.dart';

/// Media kit generator (Instagram Reels material for the Arabic audience). Renders the REAL game widgets frame by frame
/// (360x640 dp at device pixel ratio 3 = 1080x1920, 30 fps, fake clock advanced by exactly 1/30 s per frame) with real
/// Cairo text and the real sprites, drives the real engine with fixed seeds, and pipes the frames to ffmpeg.
///
/// One clip per command:
///   flutter test test/tool/media_kit/gen_media_kit_test.dart --plain-name "01_hook_ar"
/// Environment: FFMPEG (ffmpeg binary), KIT_OUT (folder for mp4 + json + shots), KIT_PNG (check frames),
/// KIT_EVERY=N (also save every Nth frame as PNG for review).
///
/// The game state of every clip comes from a seeded run of the sim's greedy bot (test/sim/bot.dart, seed 7, village):
/// 1500 s of play for the mid-game city, the whole stage for the finished city. Ads never appear: the game's own gate
/// (`AdService.adsVisible`, the new player's first 5 minutes) is on, so no ad button is built anywhere.
/// Generator, not a test: runs only when the FFMPEG env var points at ffmpeg (see tool/media_kit).
void testWidgets(String description, WidgetTesterCallback callback) => ft.testWidgets(description, callback,
    skip: Platform.environment['FFMPEG'] == null); // skipped without FFMPEG: set it to run the generator

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const midBot = 1500.0;

  /// Mid-game village built by the bot.
  Future<Scene> midCity(WidgetTester t, String lang, {void Function(GameEngine e)? extra}) async {
    final s = await boot(t, lang: lang, seed: 7, setup: (e) {
      botPlay(e, midBot);
      extra?.call(e);
    });
    await pumpSeconds(t, 2);
    s.home.tipIndex.value = null; // the new-player tip bubble does not belong to a mid-game city
    return s;
  }

  /// The finished village (the bot played the whole stage, the finale included).
  Future<Scene> doneCity(WidgetTester t, String lang) async {
    final s = await boot(t, lang: lang, seed: 7, setup: (e) => botPlay(e, 1e9));
    await pumpSeconds(t, 3);
    return s;
  }

  bool onScreen(Offset p) => const Rect.fromLTWH(8, 110, 344, 440).contains(p);

  Offset? incidentCenter(Scene s, int id) {
    final inc = s.engine.crews!.byId(id);
    if (inc == null) return null;
    final info = s.stageAssets.city.parcel(inc.parcel);
    final g = s.home.geoOut.value;
    if (info == null || g == null) return null;
    return g.incidentMarker(info).center;
  }

  /// The test taps the marker of the open threat [id]; when it is off screen it taps the emergency banner first (the
  /// banner moves the camera to the most urgent incident, exactly like a player would).
  Future<void> tapIncident(WidgetTester t, Scene s, Recorder r, int id) async {
    var c = incidentCenter(s, id);
    if (c == null || !onScreen(c)) {
      await tapKey(t, 'disaster-banner-tap');
      await r.seconds(0.9);
      c = incidentCenter(s, id);
    }
    if (c != null) await tapAt(t, c);
  }

  List<int> openThreats(GameEngine e) => [for (final x in e.crews!.incidents) if (!x.taken && x.finale) x.id];

  void untilThreat(GameEngine e) {
    for (var i = 0; i < 4000 && openThreats(e).isEmpty; i++) {
      e.tick(0.05);
    }
  }

  // ---------------------------------------------------------------- 01 hook
  for (final lang in ['ar', 'en']) {
    testWidgets('01_hook_$lang', (t) async {
      final s = await midCity(t, lang);
      final e = s.engine;
      final r = await startClip(t, s, '01_hook_$lang');
      r.event('مدينة حيّة: فقاعات الدخل فوق المباني');
      await r.seconds(0.6);
      r.event('إنذار فيضان: يظهر شريط التحذير بالعدّ التنازلي');
      e.startFinale();
      await r.seconds(1.1);
      r.event('اللاعب يختار استعدادين: فريق وملجأ');
      await tapKey(t, 'finale-opt-crew');
      await r.seconds(0.35);
      await tapKey(t, 'finale-opt-shelter');
      await r.seconds(0.35);
      r.event('يضغط «جاهز»: تبدأ الموجة الأولى');
      await tapKey(t, 'finale-ready');
      await r.seconds(0.3);
      // cut: engine time passes until the first threat appears
      untilThreat(e);
      await r.skip(1.3); // the banner learns the target on its 1 s timer
      r.event('ضربة: علامة طوارئ على أحد المباني (الشريط يقود الكاميرا إليها)');
      await r.seconds(0.2);
      final id = openThreats(e).first;
      await tapIncident(t, s, r, id);
      r.event('يرسل فريق الإنقاذ بلمسة واحدة');
      await r.seconds(1.5);
      // cut: the rest of the finale (a crew is sent at once to every threat)
      playFinaleHeadless(e);
      r.event('بطاقة النتيجة: انتهت الكارثة بثلاث نجوم');
      await r.seconds(2.0);
      await r.finish();
    });
  }

  // ---------------------------------------------------------------- 02 core loop
  for (final lang in ['ar', 'en']) {
    testWidgets('02_core_loop_$lang', (t) async {
      // a young village (state set like the repo's own screenshot generators do: built lots, levels, an owned district)
      final s = await boot(t, lang: lang, seed: 7, setup: (e) {
        e.s.stats.collected = 30;
        e.s.coins = 4e6;
        e.s.questsClaimed = 26;
        e.s.levels[0] = 12;
        e.s.levels[1] = 6;
        e.s.levels[2] = 3;
        e.s.city.districts.addAll(['west']);
        buildParcels(e, {0: 'house', 1: 'house', 2: 'shop', 3: 'clinic'}, level: 2);
        e.pinSatisfaction(62);
      });
      await pumpSeconds(t, 2);
      s.home.tipIndex.value = null;
      final e = s.engine;
      for (var l = 0; l < e.lanes; l++) {
        e.s.pending[l] = 1500.0 * (l + 1);
      }
      await pumpSeconds(t, 0.3);
      final r = await startClip(t, s, '02_core_loop_$lang');
      await r.seconds(0.4);
      r.event('يجمع الدخل: لمسة على فقاعة المال');
      await tapAt(t, s.bubbleAt(0));
      await r.seconds(0.4);
      await tapAt(t, s.bubbleAt(1));
      r.event('فقاعة ثانية: يرتفع عدّاد الكومبو');
      await r.seconds(0.8);
      r.event('يفتح قائمة البناء');
      await tapKey(t, 'build-button');
      await r.seconds(0.9);
      r.event('يختار حديقة');
      await tapKey(t, 'palette-park');
      await r.seconds(1.1);
      final pv = e.placementPreviews('park');
      final lots = pv.entries.where((x) => onScreen(s.lotAt(x.key))).toList();
      final pick = (lots.isEmpty ? pv.entries.toList() : lots).reduce((a, b) => a.value.score >= b.value.score ? a : b).key;
      r.event('يرى أثر الجيران على كل قطعة ويختار الأفضل (أخضر)');
      await tapAt(t, s.lotAt(pick));
      await r.seconds(1.1);
      r.event('يؤكّد البناء: الحديقة بجانب البيوت ترفع الرضا والدخل');
      await tapKey(t, 'placement-confirm');
      await r.seconds(1.0);
      // upgrade a built house
      final house = [for (var i = 0; i < e.s.city.parcels.length; i++) if (e.s.city.parcels[i].type == 'house' && e.s.city.parcels[i].level < 3) i].first;
      s.home.focusTarget(FocusParcel(house), zoom: 1.3);
      await r.seconds(0.7);
      r.event('يفتح بيتاً: مستواه وأثر الجيران عليه');
      unawaited(s.home.openParcelSheet(house));
      await r.seconds(1.2);
      if (find.byKey(const ValueKey('sheet-close')).evaluate().isNotEmpty) {
        await tapKey(t, 'sheet-close');
        await r.seconds(0.5);
      }
      // a citizen asks
      e.s.reqPending = 'bakery_queue';
      e.pinSatisfaction(null);
      r.event('مواطن يطلب قراراً: لافتة فوق الحي');
      await r.seconds(0.6);
      if (find.byKey(const ValueKey('request-chip')).evaluate().isNotEmpty) {
        await tapKey(t, 'request-chip');
        await r.seconds(0.6);
        r.event('يقرأ الخيارين وأثرهما ثم يجيب');
        await tapKey(t, 'request-choice-0');
        await r.seconds(0.5);
      }
      await r.finish();
    });
  }

  // ---------------------------------------------------------------- 03 win
  testWidgets('03_win_ar', (t) async {
    final s = await doneCity(t, 'ar');
    final r = await startClip(t, s, '03_win_ar');
    r.event('المدينة مكتملة: زرّ «المرحلة التالية» يلمع');
    await r.seconds(1.2);
    r.event('نظرة على لوحة العمدة: رضا مرتفع وخمس نجوم');
    await tapKey(t, 'city-button');
    await r.seconds(1.6);
    await tapKey(t, 'hub-close');
    await r.seconds(0.5);
    r.event('يضغط «المرحلة التالية»: احتفال وقصاصات ملوّنة');
    await t.tap(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_NextStageButton'));
    await r.seconds(3.2);
    await r.finish();
  });

  // ---------------------------------------------------------------- 04 tension
  testWidgets('04_tension_ar', (t) async {
    final s = await midCity(t, 'ar');
    final e = s.engine;
    final built = [for (var i = 0; i < e.s.city.parcels.length; i++) if (e.s.city.parcels[i].level > 0) i];
    final r = await startClip(t, s, '04_tension_ar');
    await r.seconds(0.4);
    r.event('إنذار: فيضان قادم، العدّ التنازلي يبدأ');
    e.startFinale();
    await r.seconds(1.4);
    final a = built.firstWhere((i) => onScreen(s.lotAt(i)), orElse: () => built.first);
    r.event('يختار «مولّد» ثم يحدد المبنى الذي يحميه');
    await tapKey(t, 'finale-opt-generator');
    await r.seconds(0.6);
    await tapAt(t, s.lotAt(a));
    await r.seconds(0.7);
    final b = built.firstWhere((i) => i != a && onScreen(s.lotAt(i)), orElse: () => a);
    r.event('يختار «حواجز» ويحدد مبنىً آخر');
    await tapKey(t, 'finale-opt-barrier');
    await r.seconds(0.6);
    await tapAt(t, s.lotAt(b));
    await r.seconds(0.7);
    // cut: the clock runs
    fastForward(e, 110);
    await r.skip(0.2);
    r.event('الوقت يمضي: ينقص العدّاد');
    await r.seconds(1.0);
    r.event('يضغط «جاهز»: الموجة الأولى');
    await tapKey(t, 'finale-ready');
    await r.seconds(0.8);
    untilThreat(e);
    await r.skip(1.3);
    r.event('أول ضربة: علامة الطوارئ بمؤقّتها');
    await tapKey(t, 'disaster-banner-tap');
    await r.seconds(1.6);
    await r.finish();
  });

  // ---------------------------------------------------------------- 05 progress
  testWidgets('05_progress_ar', (t) async {
    final s = await midCity(t, 'ar', extra: (e) => e.s.coins = 9e8);
    final e = s.engine;
    final ups = [for (var i = 0; i < e.s.city.parcels.length; i++) if (e.s.city.parcels[i].type == 'house' && e.s.city.parcels[i].level < 3) i];
    final r = await startClip(t, s, '05_progress_ar');
    final p = ups.first;
    s.home.focusTarget(FocusParcel(p), zoom: 1.4);
    await r.seconds(0.9);
    r.event('بيت بمستواه الحالي');
    unawaited(s.home.openParcelSheet(p));
    await r.seconds(0.7);
    r.event('تفاصيل المبنى: مستواه التالي وأثر الجيران');
    await r.seconds(1.8);
    if (find.byKey(const ValueKey('sheet-close')).evaluate().isNotEmpty) {
      await tapKey(t, 'sheet-close');
      await r.seconds(0.4);
    }
    r.event('لوحة العمدة: الإقليم وخمس مدن');
    await tapKey(t, 'city-button');
    await r.seconds(0.6);
    await tapKey(t, 'hub-tab-region');
    await r.seconds(1.4);
    await t.drag(find.byKey(const ValueKey('hub-body-region')), const Offset(0, -260));
    await r.seconds(1.4);
    await tapKey(t, 'hub-close');
    await r.seconds(0.5);
    r.event('مجلس المدينة: نجوم تُنفق على ترقيات دائمة');
    await tapKey(t, 'council-button');
    await r.seconds(2.0);
    await r.finish();
  });

  // ---------------------------------------------------------------- 06 special
  testWidgets('06_special_ar', (t) async {
    final s = await midCity(t, 'ar', extra: (e) {
      e.s.challenges.daily = [
        DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))..progress = 20,
        DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 1,
        DailyChallenge(templateId: 'good_adjacency', target: 2, reward: const Reward('gems', 3)),
      ];
    });
    final e = s.engine;
    final built = [for (var i = 0; i < e.s.city.parcels.length; i++) if (e.s.city.parcels[i].level > 0) i];
    final r = await startClip(t, s, '06_special_ar');
    final p = built.first;
    s.home.focusTarget(FocusParcel(p), zoom: 1.3);
    await r.seconds(0.8);
    final fire = e.spawnIncident(kind: 'fire', parcel: p)!;
    r.event('حريق صغير في مبنى: علامة طوارئ بمؤقّت');
    await r.seconds(1.0);
    r.event('اللاعب يرسل فريق الإطفاء بلمسة');
    await tapAt(t, incidentCenter(s, fire.id)!);
    await r.seconds(2.2);
    // cut: the crew works
    for (var i = 0; i < 600 && e.crews!.byId(fire.id) != null; i++) {
      e.tick(0.1);
    }
    await r.skip(0.2);
    r.event('الحريق أُخمد: يكسب مكافأة شكر');
    await r.seconds(1.0);
    r.event('التحديات اليومية: مكافأة جاهزة للاستلام');
    await tapKey(t, 'city-button');
    await r.seconds(0.5);
    await tapKey(t, 'hub-sec-goals');
    await r.seconds(0.4);
    // the page chips exist only when a section holds more than one enabled page
    if (find.byKey(const ValueKey('hub-tab-challenges')).evaluate().isNotEmpty) await tapKey(t, 'hub-tab-challenges');
    await r.seconds(1.2);
    final claim = find.byKey(const ValueKey('challenge-claim-0'));
    if (claim.evaluate().isNotEmpty) {
      r.event('يستلم الجائزة');
      await t.tap(claim);
      await r.seconds(1.0);
    }
    await r.seconds(1.0);
    await r.finish();
  });

  // ---------------------------------------------------------------- 07 start
  testWidgets('07_start_ar', (t) async {
    final s = await boot(t, lang: 'ar', seed: 7, story: true, guide: true);
    final r = await startClip(t, s, '07_start_ar');
    r.event('أول ما يراه اللاعب الجديد: قرية بعد الفيضان');
    await r.seconds(1.2);
    r.event('بطاقة القصة تبدأ بالكتابة');
    await r.seconds(2.0);
    for (var i = 0; i < 3; i++) {
      final next = find.text('التالي');
      if (next.evaluate().isEmpty) break;
      r.event('يضغط «التالي»');
      await t.tap(next.first);
      await r.seconds(1.2);
    }
    final go = find.text('متابعة');
    if (go.evaluate().isNotEmpty) {
      r.event('يضغط «متابعة»: تنتهي القصة وتبدأ اللعبة');
      await t.tap(go.first);
    }
    r.event('المرشد يشير إلى أول خطوة على الخريطة');
    await r.seconds(3.0);
    await r.finish();
  });

  // ---------------------------------------------------------------- 08 result
  testWidgets('08_result_ar', (t) async {
    final s = await doneCity(t, 'ar');
    final e = s.engine;
    debugPrint('RESULT time=${e.time} sat=${e.satisfaction} stars=${e.cityStars} pop=${e.population} finale=${e.s.finaleStars} income=${e.incomePerSecond}');
    final r = await startClip(t, s, '08_result_ar');
    await r.seconds(0.5);
    r.event('لوحة العمدة بأرقام تشغيل حقيقي لمنطق اللعبة');
    await tapKey(t, 'city-button');
    await r.seconds(2.0);
    r.event('المؤشرات: الإسكان والتعليم والصحة');
    await tapKey(t, 'hub-sec-city');
    await r.seconds(0.4); // the section's page chips are built on the next frames
    if (find.byKey(const ValueKey('hub-tab-indicators')).evaluate().isNotEmpty) await tapKey(t, 'hub-tab-indicators');
    await r.seconds(2.2);
    r.event('الإقليم: مدن بنجومها');
    await tapKey(t, 'hub-tab-region');
    await r.seconds(2.2);
    await r.finish();
  });

  // ---------------------------------------------------------------- stills
  testWidgets('shots_ar', (t) async {
    final out = Platform.environment['KIT_OUT'] ?? 'build/media_kit';
    final dir = '$out/shots';
    Directory(dir).createSync(recursive: true);
    Future<void> shot(Scene s, String name) async {
      await savePng(t, s.key, '$dir/$name.png');
      File('$dir/$name.rects.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
        'image': {'width': 1080, 'height': 1920},
        'note': 'x,y from the top-left in image pixels; rectangles from the real widget render boxes times 3',
        'rects': screenRects(t),
      }));
    }

    // 1) first launch
    var s = await boot(t, lang: 'ar', seed: 7, story: true, guide: true);
    await pumpSeconds(t, 3.5);
    await shot(s, '01_start_screen');
    await t.pumpWidget(const SizedBox());

    // 2) mid game, bubbles to collect
    s = await midCity(t, 'ar');
    await pumpSeconds(t, 6);
    await shot(s, '02_gameplay_map');
    // 3) the build menu
    await tapKey(t, 'build-button');
    await pumpSeconds(t, 1.5);
    await shot(s, '03_gameplay_build_menu');
    await t.tapAt(const Offset(180, 40));
    await pumpSeconds(t, 1);
    // 4) the emergency
    s.engine.startFinale();
    await pumpSeconds(t, 1.5);
    await tapKey(t, 'finale-opt-crew');
    await pumpSeconds(t, 0.5);
    await shot(s, '04_gameplay_emergency_preparation');
    await tapKey(t, 'finale-opt-shelter');
    await tapKey(t, 'finale-ready');
    untilThreat(s.engine);
    await pumpSeconds(t, 0.5);
    await tapKey(t, 'disaster-banner-tap');
    await pumpSeconds(t, 1.2);
    await shot(s, '05_gameplay_emergency_wave');
    // 5) result of the finale
    playFinaleHeadless(s.engine);
    await pumpSeconds(t, 2.5);
    await shot(s, '06_result_finale');
    await t.pumpWidget(const SizedBox());

    // 6) clean map, no HUD: the picture the game's share button takes (the repaint boundary around the stage view)
    s = await doneCity(t, 'ar');
    await pumpSeconds(t, 4);
    final scene = find.ancestor(of: find.byType(StageView), matching: find.byType(RepaintBoundary)).first;
    final boundary = t.renderObject<RenderRepaintBoundary>(scene);
    await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 3.0);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      File('$dir/07_clean_map_no_hud.png').writeAsBytesSync(bytes);
      img.dispose();
    });
    File('$dir/07_clean_map_no_hud.rects.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
      'image': {'width': 1080, 'height': 1920},
      'note': 'map only: the picture the game\'s own share button takes (no HUD, no dialogs); no UI elements to list',
      'rects': <Object>[],
    }));
    // 7) a finished city's overview with the real numbers
    await tapKey(t, 'city-button');
    await pumpSeconds(t, 0.5);
    await tapKey(t, 'hub-sec-city'); // a finished city opens the hub on the region page; the overview holds the result numbers
    await pumpSeconds(t, 1.5);
    await shot(s, '08_result_city_overview');
    await t.pumpWidget(const SizedBox());
  });
}
