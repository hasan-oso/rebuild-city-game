import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/ui/city_hub.dart';
import 'package:omranha/ui/new_term_sheet.dart';
import 'package:omranha/ui/council_screen.dart';
import 'package:omranha/ui/home_screen.dart';

import '../helpers.dart';
import 'overlap_support.dart';

/// REWORK_PLAN R2 item 8: a seeded "touch bot" plays the main screen for 15 simulated minutes with random taps, drags
/// and taps on real buttons (dialogs, hub, shop, building sheets open and close under it). Nothing may throw (overflow
/// included), and at sampled moments (every 60 s, dialogs closed) the rules of no_overlap_test hold: no overlapping
/// tappables, every target >= 48 dp, every text >= 12 sp and not cut with "...", and at most one ad button is visible.
/// Debug aid: the texts inside and the widget types around the tappable named by [line].
String _describe(List<Hit> hits, String line) {
  for (final h in hits) {
    if (h.toString() != line) continue;
    final texts = <String>[];
    void walk(Element e) {
      final w = e.widget;
      if (w is Text && w.data != null) texts.add(w.data!);
      e.visitChildren(walk);
    }

    walk(h.element);
    final up = <String>[];
    h.element.visitAncestorElements((a) {
      final n = a.widget.runtimeType.toString();
      if (!n.startsWith('_')) up.add(n);
      return up.length < 8;
    });
    return '{${texts.take(3).join('|')}} in ${up.join('<')}';
  }
  return '';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  const sizes = <(String, double, double)>[('360x640', 360, 640), ('320x568', 320, 568)];
  const langs = ['en', 'ar'];
  const totalSeconds = 900.0;
  const sampleEvery = 60.0;

  int adButtons() {
    var n = 0;
    for (final e in find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && (k.value.startsWith('offer-') || k.value == 'low-money-watch');
    }).evaluate()) {
      var hidden = false;
      e.visitAncestorElements((a) {
        final w = a.widget;
        if (w is Offstage && w.offstage) hidden = true;
        if (w is IgnorePointer && w.ignoring) hidden = true;
        if (w is Opacity && w.opacity == 0) hidden = true;
        return !hidden;
      });
      if (!hidden) n++;
    }
    return n;
  }

  for (final (sname, w, h) in sizes) {
    for (final lang in langs) {
      testWidgets('touch bot, 15 min: $sname $lang', timeout: const Timeout(Duration(minutes: 12)), (t) async {
        await setScreen(t, w, h, dpr: 2);
        final (assets, atlas) = await loadStageAssets(t, stages: [1], scale: 0.5);
        final points = await loadParcelPoints(t, stages: [1]);
        final engine = newEngine(seed: 11);
        final app = newApp(engine: engine);
        await t.pumpWidget(wrapHome(app, locale: Locale(lang), assets: assets, atlas: atlas, points: points));
        await t.pump();
        engine.startStage(0);
        engine.skipGuide();
        // two stars of the village so that the council has something to buy
        engine.s.region.records['village'] = engine.s.region.recordOf('village')
          ..finished = true
          ..goals = true;
        await pumpSeconds(t, 1.0);

        // keep the full report (widget chain) of the last Flutter error: takeException() only gives its message
        String lastReport = '';
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (d) {
          lastReport = d.toString();
          prevOnError?.call(d);
        };
        addTearDown(() => FlutterError.onError = prevOnError);
        final rng = math.Random(sname.hashCode ^ lang.hashCode);
        final screen = Size(w, h);
        final problems = <String>[];
        var seenIncidents = 0, nextIncident = 90.0;
        var finaleDone = false;
        var clock = 0.0, nextSample = sampleEvery, taps = 0, drags = 0, buttonTaps = 0, samples = 0;

        void closeDialogs() {
          final nav = t.state<NavigatorState>(find.byType(Navigator).first);
          nav.popUntil((r) => r.isFirst);
          // the building sheet is a panel of the main screen, not a route: close it too (it is a separate known debt,
          // see DECISIONS.md 2026-12-11 R2 item 8)
          t.state<HomeScreenState>(find.byType(HomeScreen)).sheetLane.value = null;
        }

        while (clock < totalSeconds) {
          // keep the economy moving so buildings, requests and incidents appear: a bot that never has money sees nothing
          if (engine.s.coins < 2e5) engine.s.coins += 1e5 * (1 + clock / 30);
          // events the bot would otherwise wait 15+ play-minutes for: a small incident every two minutes, one finale
          if (clock >= nextIncident && (engine.crews?.incidents.isEmpty ?? true) && engine.disaster.active == null) {
            nextIncident = clock + 120;
            engine.spawnIncident();
          }
          if (!finaleDone && clock >= 600 && (engine.crews?.incidents.isEmpty ?? true)) {
            finaleDone = true;
            engine.triggerDisaster(DisasterType.flood, isClimactic: true, warningDuration: 20, prepDuration: 20);
          }
          final roll = rng.nextDouble();
          if (roll < 0.45) {
            taps++;
            await t.tapAt(Offset(rng.nextDouble() * w, rng.nextDouble() * h));
          } else if (roll < 0.65) {
            drags++;
            final from = Offset(40 + rng.nextDouble() * (w - 80), 80 + rng.nextDouble() * (h - 160));
            await t.dragFrom(from, Offset((rng.nextDouble() - 0.5) * 220, (rng.nextDouble() - 0.5) * 220));
          } else if (roll < 0.92) {
            final hits = collectTappables(t, screen);
            if (hits.isNotEmpty) {
              buttonTaps++;
              await t.tapAt(hits[rng.nextInt(hits.length)].rect.center);
            }
          } else {
            closeDialogs();
          }
          final dt = 0.25 + rng.nextDouble() * 0.75;
          await pumpSeconds(t, dt);
          clock += dt;
          if (engine.crews?.incidents.isNotEmpty ?? false) seenIncidents++;
          final ex = t.takeException();
          if (ex != null) fail('exception at ${clock.toStringAsFixed(0)} s ($sname $lang): $ex\n$lastReport');

          if (clock >= nextSample) {
            nextSample += sampleEvery;
            closeDialogs();
            await pumpSeconds(t, 1.0);
            clock += 1.0;
            final ex2 = t.takeException();
            if (ex2 != null) fail('exception while sampling at ${clock.toStringAsFixed(0)} s ($sname $lang): $ex2');
            if (find.byType(HomeScreen).evaluate().isEmpty) {
              problems.add('[${clock.toStringAsFixed(0)} s] the main screen is gone');
              break;
            }
            samples++;
            final tag = '[${clock.toStringAsFixed(0)} s]';
            final hits = collectTappables(t, screen);
            for (final x in overlaps(hits)) {
              problems.add('$tag overlap: $x');
            }
            for (final x in tooSmall(hits)) {
              problems.add('$tag small target: $x ${_describe(hits, x)}');
            }
            for (final x in textProblems(t)) {
              problems.add('$tag text: $x');
            }
            final ads = adButtons();
            if (ads > 1) problems.add('$tag $ads ad buttons visible at once');

            // R4: the council tree and the region map, opened with the real buttons, checked like the main screen
            Future<void> checkScreen<T extends Widget>(String what) async {
              final inside = hitsUnder<T>(collectTappables(t, screen, includeMap: true));
              if (inside.isEmpty) problems.add('$tag $what did not open');
              for (final x in overlaps(clippedToViewports(inside))) {
                problems.add('$tag $what overlap: $x');
              }
              for (final x in tooSmall(inside)) {
                problems.add('$tag $what small target: $x');
              }
              for (final x in textProblems(t)) {
                problems.add('$tag $what text: $x');
              }
              final ex3 = t.takeException();
              if (ex3 != null) fail('exception in $what at ${clock.toStringAsFixed(0)} s ($sname $lang): $ex3');
            }

            if (find.byKey(const ValueKey('council-button')).evaluate().isNotEmpty) {
              await t.tap(find.byKey(const ValueKey('council-button')));
              await pumpSeconds(t, 0.6);
              await checkScreen<CouncilScreen>('council');
              final tabs = engine.cfg.councilCfg.branches;
              final branch = tabs[samples % tabs.length];
              final tab = find.byKey(ValueKey('council-tab-$branch'));
              if (tab.evaluate().isNotEmpty) {
                await t.tap(tab);
                await pumpSeconds(t, 0.4);
                await checkScreen<CouncilScreen>('council branch');
                final first = engine.cfg.councilCfg.nodes.values.firstWhere((n) => n.branch == branch).id;
                final buy = find.byKey(ValueKey('council-buy-$first'));
                if (buy.evaluate().isNotEmpty) {
                  await t.tap(buy);
                  await pumpSeconds(t, 0.4);
                  await checkScreen<CouncilScreen>('council after a buy');
                }
              }
              closeDialogs();
              await pumpSeconds(t, 0.4);
              await t.tap(find.byKey(const ValueKey('city-button')));
              await pumpSeconds(t, 0.6);
              await t.tap(find.byKey(const ValueKey('hub-tab-region')));
              await pumpSeconds(t, 0.4);
              await checkScreen<CityHub>('region map');
              // R6: challenges, landmarks and (once every city is done) the new-term summary
              for (final tabName in ['challenges', 'landmarks']) {
                // the pages live in sections of the bottom bar: open the section first
                final sec = find.byKey(ValueKey(tabName == 'challenges' ? 'hub-sec-goals' : 'hub-sec-collection'));
                if (sec.evaluate().isNotEmpty) {
                  await t.tap(sec);
                  await pumpSeconds(t, 0.3);
                }
                final tabBtn = find.byKey(ValueKey('hub-tab-$tabName'));
                if (tabBtn.evaluate().isEmpty) continue;
                await t.tap(tabBtn);
                await pumpSeconds(t, 0.4);
                await checkScreen<CityHub>('$tabName tab');
              }
              if (samples == 2) {
                final cs = engine.cfg.regionCfg.cities;
                for (var i = 0; i < engine.cfg.stageCount && i < cs.length; i++) {
                  engine.s.region.records[cs[i].id] = engine.s.region.recordOf(cs[i].id)
                    ..finished = true
                    ..goals = true;
                }
                await t.tap(find.byKey(const ValueKey('hub-tab-region')));
                await pumpSeconds(t, 0.4);
                final open = find.byKey(const ValueKey('newterm-open'));
                if (open.evaluate().isEmpty) problems.add('$tag the new-term button is missing once every city is done');
                if (open.evaluate().isNotEmpty) {
                  await t.ensureVisible(open);
                  await t.tap(open);
                  await pumpSeconds(t, 0.5);
                  await checkScreen<NewTermSheet>('new-term summary');
                  final cancel = find.byKey(const ValueKey('newterm-cancel'));
                  if (cancel.evaluate().isNotEmpty) await t.tap(cancel);
                  await pumpSeconds(t, 0.4);
                }
              }
              closeDialogs();
              await pumpSeconds(t, 0.4);
            }
          }
        }
        // ignore: avoid_print
        print('touch bot $sname $lang: ${clock.toStringAsFixed(0)} s, $taps taps, $drags drags, $buttonTaps button taps, $samples samples, '
            'built ${engine.builtCount} lanes + ${engine.s.city.parcels.where((p) => p.level > 0).length} city parcels, incidents seen $seenIncidents, coins ${engine.s.coins.toStringAsExponential(1)}');
        expect(samples, greaterThanOrEqualTo(14), reason: 'the bot must reach the sampled moments');
        expect(problems, isEmpty, reason: problems.take(25).join('\n'));
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
