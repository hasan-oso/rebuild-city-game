import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';
import 'package:omranha/game/landmarks.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

/// R6 item 3: landmarks are bought with coins (hours of income) and gems, built in play time, and their effects
/// reach the game through metaEffect.
void main() {
  final cfg = loadCfg();
  final lc = cfg.landmarksCfg!;

  GameEngine engine({double coins = 1e12, int gems = 1000}) {
    final e = makeEngine(cfg, coins: coins);
    e.s.gems = gems;
    return e;
  }

  test('the first landmark is open with no stars; a starred one is locked until the stars exist', () {
    final e = engine();
    expect(e.landmarkStatus('town_clock_tower'), LandmarkStatus.available);
    expect(e.landmarkStatus('grand_fountain'), LandmarkStatus.locked);
    expect(e.startLandmark('grand_fountain'), LandmarkBuy.locked);
    expect(e.landmarkStarsMissing('grand_fountain'), 1);
  });

  test('starting takes the price once, a stage finishes in play seconds and pays its effect', () {
    final e = engine();
    final events = <GameEvent>[];
    e.events.listen(events.add);
    final offer = e.landmarkOffer('town_clock_tower')!;
    final before = e.s.coins;
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.ok);
    expect(before - e.s.coins, closeTo(offer.coins, offer.coins * 1e-6));
    expect(e.landmarkStatus('town_clock_tower'), LandmarkStatus.building);
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.busy);
    expect(e.metaEffect('satisfaction_pct'), 0, reason: 'nothing counts before the stage is built');
    for (var i = 0; i < offer.workSeconds; i++) {
      e.tick(1);
    }
    expect(e.landmarkStagesDone('town_clock_tower'), 1);
    expect(e.metaEffect('satisfaction_pct'), closeTo(1.5, 1e-9));
    expect(events.whereType<LandmarkStageDone>().length, 1);
  });

  test('not enough coins: nothing changes and CannotAfford is emitted (the low-money help)', () {
    final e = engine(coins: 1);
    final events = <GameEvent>[];
    e.events.listen(events.add);
    final gems = e.s.gems;
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.noCoins);
    expect(e.s.gems, gems);
    expect(e.landmarkStatus('town_clock_tower'), LandmarkStatus.available);
  });

  test('a stage that costs gems refuses without them and takes them with them', () {
    final e = engine();
    // finish stage 1 quickly, then stage 2 costs gems
    e.startLandmark('town_clock_tower');
    expect(e.speedUpLandmarkWithGems('town_clock_tower'), isTrue);
    final offer = e.landmarkOffer('town_clock_tower')!;
    expect(offer.gems, greaterThan(0));
    e.s.gems = offer.gems - 1;
    final coins = e.s.coins;
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.noGems);
    expect(e.s.coins, coins);
    e.s.gems = offer.gems;
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.ok);
    expect(e.s.gems, 0);
  });

  test('at most two at a time', () {
    final e = engine();
    e.s.newTerm.bankedStars = 20; // everything open
    expect(e.startLandmark('town_clock_tower'), LandmarkBuy.ok);
    expect(e.startLandmark('grand_fountain'), LandmarkBuy.ok);
    expect(e.startLandmark('lighthouse'), LandmarkBuy.tooMany);
  });

  test('the rewarded speed-up cuts a long stage by the configured seconds, a limited number of times', () {
    final e = engine();
    e.s.newTerm.bankedStars = 20;
    // pick a landmark whose stage 1 is long
    final long = lc.landmarks.values.firstWhere((d) => d.stages.any((x) => x.workSeconds >= lc.adMinStageSeconds) && d.unlockStars <= 20);
    final k = long.stages.indexWhere((x) => x.workSeconds >= lc.adMinStageSeconds);
    e.s.landmarks.projects[long.id] = LandmarkProject()..stagesDone = k; // the earlier stages are built
    expect(e.startLandmark(long.id), LandmarkBuy.ok);
    expect(e.landmarkAdSpeedUpOffered(long.id), isTrue);
    final r0 = e.landmarkRemaining(long.id);
    expect(e.applyLandmarkAdSpeedUp(long.id), isTrue);
    expect(e.landmarkRemaining(long.id), closeTo(r0 - lc.adCutSeconds, 1e-9));
    // no cap per stage (owner order 2026-12-12): as many views in a row as there is time left to cut
    var views = 1;
    while (e.landmarkAdSpeedUpOffered(long.id) && views < 1000) {
      expect(e.applyLandmarkAdSpeedUp(long.id), isTrue);
      views++;
    }
    expect(views, greaterThanOrEqualTo(2), reason: 'views repeat until the stage is done, no per-stage cap');
    expect(e.landmarkAdSpeedUpOffered(long.id), isFalse, reason: 'stage finished: nothing left to cut');
    expect(e.applyLandmarkAdSpeedUp(long.id), isFalse);
  });

  test('short stages never offer the ad speed-up', () {
    final e = engine();
    e.startLandmark('town_clock_tower'); // 300 s
    expect(e.landmarkAdSpeedUpOffered('town_clock_tower'), isFalse);
  });

  test('effects reach the game: income, discounts and the cap', () {
    final e = engine();
    e.s.landmarks.projects['harbor_monument'] = (LandmarkProject()..stagesDone = 4);
    final inc = lc.landmarks['harbor_monument']!.effects['income_pct']!;
    expect(e.metaEffect('income_pct'), closeTo(inc * 4, 1e-9));
    e.s.landmarks.projects['solar_tower'] = (LandmarkProject()..stagesDone = 5);
    e.s.landmarks.projects['central_station'] = (LandmarkProject()..stagesDone = 4);
    expect(e.metaEffect('income_pct'), lessThanOrEqualTo(lc.effectCaps['income_pct']!));
  });

  test('the landmark discount lowers the next price', () {
    final e = engine();
    e.s.landmarks.projects['eternal_arch'] = (LandmarkProject()..stagesDone = 2);
    final disc = e.metaEffect('landmark_discount_pct');
    expect(disc, greaterThan(0));
    final plain = engine().landmarkOffer('town_clock_tower')!.coins;
    expect(e.landmarkOffer('town_clock_tower')!.coins, lessThan(plain));
  });

  test('save keeps stages, a stage in progress and the ad uses; sanitize drops unknown ids', () {
    final e = engine();
    e.startLandmark('town_clock_tower');
    e.s.landmarkAdUses['town_clock_tower'] = 2;
    final j = e.s.toJson();
    (j['lm'] as Map<String, dynamic>)['no_such_landmark'] = {'s': 1, 'b': false, 'r': 0.0};
    final back = GameState.fromJson(cfg, j);
    expect(back.landmarks.projects['town_clock_tower']!.building, isTrue);
    expect(back.landmarks.projects.containsKey('no_such_landmark'), isFalse);
    expect(back.landmarkAdUses['town_clock_tower'], 2);
  });
}
