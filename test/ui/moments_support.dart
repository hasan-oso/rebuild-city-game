import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/app.dart' show resolveLocale;
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/mayor_achievements.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/moment_builders.dart';
import 'package:omranha/ui/moments.dart';
import 'package:omranha/ui/emergency_ui.dart';


/// A bare app that can set the text scale and the reduce-motion flag; the child is built under a Scaffold.
Widget momentHost({
  required Widget Function(BuildContext context) child,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
  bool calm = false,
}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveLocale,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: calm),
        child: c!,
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFF8ED1FC),
        body: Builder(builder: child),
      ),
    );

/// Every big moment the game has, built with the real builders: (name, builder from l10n).
List<(String, BigMoment Function(AppLocalizations l))> allBigMoments(GameEngine engine) => [
      ('district', (l) => districtMoment(l, 'east')),
      ('landmark', (l) => landmarkMoment(l, 'town_clock_tower', stages: 3)),
      ('rank', (l) => rankMoment(l, MayorConfig.fromJson(json.decode(File('assets/config/mayor_achievements.json').readAsStringSync()) as Map<String, dynamic>), 3)),
      ('disaster', (l) => finaleMoment(l, stars: 2, saved: 7, total: 9, reward: 125000)),
      ('city', (l) => cityMoment(l, engine, 0, last: false)),
    ];

/// Opens [m] with showBigMoment from a button and lets it settle for [ms] milliseconds after the open.
Future<void> openMoment(WidgetTester t, BigMoment m, {Locale locale = const Locale('en'), double textScale = 1.0, bool calm = false, int ms = 300}) async {
  await t.pumpWidget(momentHost(
    locale: locale,
    textScale: textScale,
    calm: calm,
    child: (context) => Center(child: TextButton(onPressed: () => showBigMoment(context, m), child: const Text('open'))),
  ));
  await t.tap(find.text('open'));
  await t.pump();
  await t.pump(Duration(milliseconds: ms));
}
