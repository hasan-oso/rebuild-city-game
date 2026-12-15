import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads/admob_ad_service.dart';
import 'app.dart';
import 'app_controller.dart';
import 'game/config.dart';
import 'game/connectivity.dart';
import 'game/engine.dart';
import 'game/save.dart';
import 'ui/feel.dart' show Haptics;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Haptics.load();
  final cfg = await EconomyConfig.loadAsset();
  final save = GameSave(cfg, PrefsSaveStore());
  final state = await save.load();

  final now = DateTime.now();
  final firstEver = state.firstLaunchMs == 0;
  if (firstEver) {
    state.firstLaunchMs = now.millisecondsSinceEpoch;
    // The first daily reward arrives tomorrow, not in the very first minute.
    state.lastDailyDate = GameEngine.dateKey(now);
  }
  state.sessions++;

  final engine = GameEngine(cfg, state);
  engine.noteDay(now); // lifetime "days played" (achievements)
  final ads = AdMobAdService(counters: await AdCountersStore.load());
  // Plan 8.2: the ad grace is the first 5 minutes of ACTIVE PLAY of a new player, read from the save (so it survives closing
  // and reopening; a player who already played longer has none).
  ads.playedSeconds = () => engine.s.playSeconds;

  // Plan 8.1: no internet, no game. The first probe runs before the first frame; later drops pause behind the gate.
  var connCfg = const ConnectivityConfig();
  try {
    connCfg = ConnectivityConfig.fromString(await rootBundle.loadString('assets/config/connectivity.json'));
  } catch (_) {}
  late final AppController app;
  final conn = ConnectivityMonitor(
    checker: SocketConnectivityChecker(connCfg),
    cfg: connCfg,
    onBeforePause: () => app.persist(),
  );
  app = AppController(engine: engine, ads: ads, save: save, connectivity: conn);
  await conn.check();

  runApp(OmranhaApp(app: app));
  // Consent form + SDK init after the first frame so the Activity is ready.
  unawaited(Future<void>.delayed(const Duration(seconds: 2), ads.init));
}
