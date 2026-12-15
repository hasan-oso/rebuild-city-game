import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/stage/stage_assets.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/placement.dart';
import 'package:omranha/app_controller.dart';

import '../../helpers.dart';
import '../../sim/bot.dart';
import 'recorder.dart';

/// One running game screen (the real HomeScreen on a 360x640 dp surface, device pixel ratio 3 = 1080x1920 px).
class Scene {
  Scene(this.t, this.key, this.engine, this.app, this.home, this.assets, this.atlas);
  final WidgetTester t;
  final GlobalKey key;
  final GameEngine engine;
  final AppController app;
  final HomeScreenState home;
  final Map<int, StageAssets> assets;
  final SpriteAtlas atlas;

  StageAssets get stageAssets => assets[engine.stage]!;

  /// Screen point (dp) of the money bubble of plot [lane].
  Offset bubbleAt(int lane) => home.geoOut.value!.bubbleRect(lane, 40).center;

  /// Screen point (dp) of the placement number badge of parcel [lot].
  Offset lotAt(int lot) => PlacementPainter.centerOf(home.geoOut.value!, stageAssets, lot)!;

  /// Rectangle (dp) of a widget found by key.
  Rect rectOf(Finder f) => t.getRect(f);
}

/// Ads are hidden through the game's own gate (`AdService.adsVisible`, the new player's first 5 play minutes): no ad
/// button, offer or chip is built anywhere, so no frame shows an ad.
FakeAdService noAds() => FakeAdService(inGrace: true);

/// Boots the real game screen. [setup] edits the engine before the first frame; [stage] is the stage index (0..2).
Future<Scene> boot(
  WidgetTester t, {
  String lang = 'ar',
  int seed = 7,
  int stage = 0,
  void Function(GameEngine e)? setup,
  bool story = false,
  bool guide = false,
}) async {
  await setScreen(t, 360, 640, dpr: 3);
  final (assets, atlas) = await loadStageAssets(t, stages: [stage + 1], scale: 1.0);
  final points = await loadParcelPoints(t, stages: [stage + 1]);
  final key = GlobalKey();
  final engine = newEngine(seed: seed);
  if (stage > 0) engine.startStage(stage);
  if (!guide) engine.skipGuide();
  setup?.call(engine);
  final app = newApp(engine: engine, ads: noAds());
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points, enableStory: story),
  ));
  await t.pump();
  final home = t.state<HomeScreenState>(find.byType(HomeScreen));
  return Scene(t, key, engine, app, home, assets, atlas);
}

/// Builds [types] (parcel index -> type id) at [level], like the engine does after a confirmed placement.
void buildParcels(GameEngine e, Map<int, String> types, {int level = 2}) {
  for (final en in types.entries) {
    e.s.city.parcels[en.key]
      ..type = en.value
      ..level = level
      ..state = ParcelState.built;
  }
  e.refreshCity();
}

/// Saves the current frame of [key] as a 1080x1920 PNG at [path].
Future<void> savePng(WidgetTester t, GlobalKey key, String path, {double pixelRatio = 3}) async {
  final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: pixelRatio);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    img.dispose();
  });
}

/// Taps screen point [p] (dp) and pumps nothing: the next recorded frame shows the result.
Future<void> tapAt(WidgetTester t, Offset p) async => t.tapAt(p);

Future<void> tapKey(WidgetTester t, String k) async => t.tap(find.byKey(ValueKey(k)));

/// Advances the engine without drawing (cuts between recorded segments). Real engine ticks of 0.1 s.
void fastForward(GameEngine e, double seconds) {
  for (var i = 0; i < (seconds / 0.1).round(); i++) {
    e.tick(0.1);
  }
}

Future<Recorder> startClip(WidgetTester t, Scene s, String name, {Set<int> png = const {}}) async {
  final r = Recorder(t, s.key, name, pngFrames: png);
  await r.start();
  return r;
}

/// Plays the game logic headlessly with the sim's greedy bot (the same one the balance sims use) up to [untilSeconds]
/// of engine time: a real, seeded mid-game state without touching the UI.
void botPlay(GameEngine e, double untilSeconds, {int seed = 7, bool finaleCrews = true}) {
  Bot(
    e,
    BotProfile('kit', period: 4, watch: 4, expectedMult: 1.4, onlyStage: true, ads: false, crews: true, finaleCrews: finaleCrews),
  ).run(seed, until: untilSeconds);
}

/// Plays the finale the way a player with good reflexes does, without drawing: every 0.25 s a free crew is sent to every
/// open finale threat (the same `dispatchCrew` call the tap on a marker makes). Runs until the finale has ended or
/// [maxSeconds] passed. Returns the seconds played.
double playFinaleHeadless(GameEngine e, {double maxSeconds = 400, bool Function()? stopWhen}) {
  var t = 0.0;
  while (t < maxSeconds && e.disaster.active != null) {
    if (stopWhen != null && stopWhen()) break;
    e.tick(0.05);
    t += 0.05;
    if ((t * 20).round() % 5 == 0) {
      for (final x in e.crews!.incidents.where((x) => !x.taken && x.finale).toList()) {
        e.dispatchCrew(x.id);
      }
    }
  }
  return t;
}

/// All rectangles worth knowing on the current screen, in image pixels: every widget with a string ValueKey (the game's
/// own element names) and every visible Text, taken from the real render objects (`tester.getRect * pixelRatio`).
List<Map<String, Object?>> screenRects(WidgetTester t, {double px = 3}) {
  final out = <Map<String, Object?>>[];
  final screen = Offset.zero & const Size(360, 640);
  Map<String, Object?>? entry(Element el, String kind, String name, String? text) {
    final box = el.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final r = box.localToGlobal(Offset.zero) & box.size;
    final vis = r.intersect(screen);
    if (vis.width <= 1 || vis.height <= 1 || r.width <= 0) return null;
    return {
      'kind': kind,
      'name': name,
      'x': (vis.left * px).round(),
      'y': (vis.top * px).round(),
      'w': (vis.width * px).round(),
      'h': (vis.height * px).round(),
      'text': text,
    };
  }

  String? firstText(Element el) {
    String? found;
    void visit(Element e) {
      if (found != null) return;
      final w = e.widget;
      if (w is Text && (w.data ?? '').trim().isNotEmpty) {
        found = w.data;
        return;
      }
      e.visitChildren(visit);
    }

    el.visitChildren(visit);
    return found;
  }

  for (final el in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) {
    final k = (el.widget.key! as ValueKey<String>).value;
    if (k.startsWith('stage-') || k.startsWith('guide-') && false) continue;
    final e = entry(el, 'element', k, firstText(el));
    if (e != null) out.add(e);
  }
  for (final el in find.byType(Text).evaluate()) {
    final w = el.widget as Text;
    final s = w.data;
    if (s == null || s.trim().isEmpty) continue;
    final e = entry(el, 'text', 'text', s);
    if (e != null) out.add(e);
  }
  return out;
}
