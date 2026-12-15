import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/game/challenges.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/ui/challenges_tab.dart' show RunAd;
import 'package:omranha/ui/city_hub.dart';

import '../helpers.dart';
import 'city_ui_support.dart';
import 'overlap_support.dart';

/// R6 item 2: the challenges tab of the City hub. Claim, double with an ad the player chooses (amount written first),
/// the weekly sprint, and the layout rules in 3 languages x 3 phones.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  GameEngine withChallenges({bool done = true}) {
    final e = village();
    e.refreshChallenges(DateTime(2026, 12, 11, 9));
    e.s.challenges.daily = [
      DailyChallenge(templateId: 'collect_bubbles', target: 20, reward: const Reward('gems', 4))..progress = done ? 20 : 5,
      DailyChallenge(templateId: 'place_buildings', target: 3, reward: const Reward('coin_hours', 1))..progress = 1,
      DailyChallenge(templateId: 'good_adjacency', target: 2, reward: const Reward('gems', 3)),
    ];
    return e;
  }

  Future<void> openTab(WidgetTester t, GameEngine e, String lang, {AdService? ads, RunAd? runAd}) async {
    await pumpOpen<HubExit>(
      t,
      locale: Locale(lang),
      show: (ctx) => showDialog<HubExit>(context: ctx, builder: (_) => CityHub(engine: e, tab: HubTab.challenges, ads: ads, runAd: runAd)),
    );
  }

  testWidgets('layout rules: 3 languages x 3 phones, finished challenge + running sprint', (t) async {
    await loadAtlas(t);
    for (final (w, h) in const [(320.0, 568.0), (360.0, 640.0), (412.0, 915.0)]) {
      for (final lang in kLocales) {
        await setScreen(t, w, h, dpr: 2);
        final e = withChallenges();
        e.s.decor.add('pond');
        e.startSprint();
        await openTab(t, e, lang, ads: FakeAdService(), runAd: (_) async => true);
        await t.pump(const Duration(milliseconds: 300));
        final why = '$lang ${w.toInt()}x${h.toInt()}';
        final hits = hitsUnder<CityHub>(collectTappables(t, Size(w, h), includeMap: true));
        expect(overlaps(clippedToViewports(hits)), isEmpty, reason: '$why overlap');
        expect(tooSmall(hits), isEmpty, reason: '$why small targets');
        expect(textProblems(t), isEmpty, reason: '$why text');
        expect(t.takeException(), isNull, reason: why);
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('claim pays once; the doubled claim runs the ad first and pays twice the amount', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withChallenges();
    var adRuns = 0;
    await openTab(t, e, 'en', ads: FakeAdService(), runAd: (k) async {
      adRuns++;
      expect(k, RewardedKind.questDouble);
      return true;
    });
    expect(find.byKey(const ValueKey('challenge-claim-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-claim-1')), findsNothing, reason: 'unfinished: no claim button');
    expect(find.textContaining('Double: 8 gems'), findsOneWidget, reason: 'the doubled reward is written before the ad');
    final g = e.s.gems;
    await t.tap(find.byKey(const ValueKey('challenge-double-0')));
    await t.pump(const Duration(milliseconds: 500));
    expect(adRuns, 1);
    expect(e.s.gems, g + 8);
    expect(find.byKey(const ValueKey('challenge-claim-0')), findsNothing);
    expect(find.byKey(const ValueKey('challenge-toast')), findsOneWidget);
  });

  testWidgets('a failed ad pays nothing and the challenge stays claimable; plain claim needs no ad', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withChallenges();
    await openTab(t, e, 'en', ads: FakeAdService(), runAd: (_) async => false);
    final g = e.s.gems;
    await t.tap(find.byKey(const ValueKey('challenge-double-0')));
    await t.pump(const Duration(milliseconds: 100));
    expect(e.s.gems, g);
    expect(find.byKey(const ValueKey('challenge-claim-0')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('challenge-claim-0')));
    await t.pump(const Duration(milliseconds: 100));
    expect(e.s.gems, g + 4);
  });

  testWidgets('without a ready ad there is no double button (never a misleading one)', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withChallenges();
    await openTab(t, e, 'en', ads: FakeAdService(available: false), runAd: (_) async => true);
    expect(find.byKey(const ValueKey('challenge-claim-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-double-0')), findsNothing);
  });

  testWidgets('the weekly sprint starts from the tab and shows its goal and time', (t) async {
    await loadAtlas(t);
    await setScreen(t, 360, 640, dpr: 2);
    final e = withChallenges(done: false);
    await openTab(t, e, 'en');
    await t.dragUntilVisible(find.byKey(const ValueKey('sprint-start')), find.byType(SingleChildScrollView).last, const Offset(0, -80));
    await t.tap(find.byKey(const ValueKey('sprint-start')));
    await t.pump(const Duration(milliseconds: 500)); // the hub refreshes twice a second
    expect(e.s.sprint, isNotNull);
    expect(find.byKey(const ValueKey('sprint-goal')), findsOneWidget);
    expect(find.byKey(const ValueKey('sprint-time')), findsOneWidget);
  });
}
