// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'bot.dart';
import 'sim_support.dart';

/// The economy criteria of one stage: ad watcher inside its window, no-ads player <= the ratio of the plan, 50 % ads in
/// between, nobody idles longer than 10 min, the city ignorer never finishes. Played from the stage's own start.
void economyStageTests(int st) {
  test('economy stage ${st + 1}: ad watcher, no-ads player, half-ads player, ignorer', () {
    final cfg = EconomyConfig.loadFile();
    final sw = Stopwatch()..start();
    List<StageResult> play(BotProfile p) => [for (final s in simSeeds) runStage(cfg, p, s, st).stages.first];
    final ideal = play(BotProfile.ideal), ads = play(BotProfile.idealAds), half = play(BotProfile.ideal50Ads);
    final ign = [
      for (final s in simSeeds) runStage(cfg, BotProfile.ignorer(hours: (adsMin[st] + adsMax[st]) / 2 * 2.2 / 60), s, st).stages.first,
    ];
    double dur(List<StageResult> l) => avgOf([for (final r in l) r.duration]);
    final di = dur(ideal), da = dur(ads), dh = dur(half);
    print('stage ${st + 1} (${sw.elapsed.inSeconds} s wall): ads ${minutes(da)} (window ${adsMin[st]}-${adsMax[st]}), '
        'no-ads ${minutes(di)} ratio ${(di / da).toStringAsFixed(2)} (window ${ratioMin[st]}-${ratioMax[st]}), 50% ads ${minutes(dh)}');
    print('  per seed ideal ${[for (final r in ideal) (r.duration / 60).toStringAsFixed(1)]} ads ${[for (final r in ads) (r.duration / 60).toStringAsFixed(1)]}');
    print('  max gap ideal ${minutes(avgOf([for (final r in ideal) r.maxGap]))}; ignorer finished ${[for (final r in ign) r.finished]} ${ign.first.stall}');
    for (final l in [ideal, ads, half]) {
      for (final r in l) {
        expect(r.finished, isTrue, reason: 'stage ${st + 1} must finish');
        expect(r.marks['firstPurchase']!, lessThan(15), reason: 'first purchase');
        expect(r.marks['firstCityBuild'], isNotNull, reason: 'the mayor builds');
        expect(r.marks['questsDone'], isNotNull, reason: 'all quests claimed');
      }
    }
    expect(da / 60, inInclusiveRange(adsMin[st], adsMax[st]), reason: 'ad watcher, stage ${st + 1}');
    expect(di / da, inInclusiveRange(ratioMin[st], ratioMax[st]), reason: 'no ads / ads, stage ${st + 1}');
    expect(avgOf([for (final r in ideal) r.maxGap]) / 60, lessThanOrEqualTo(10.0), reason: 'max gap');
    expect(dh, greaterThanOrEqualTo(da * 0.90), reason: '50 % ads in the range of the ad watcher');
    expect(dh, lessThanOrEqualTo(di), reason: '50 % ads finishes before no ads');
    for (final r in ign) {
      expect(r.finished, isFalse, reason: 'the city ignorer must stall (stage ${st + 1})');
      expect(r.stall, isNotEmpty);
    }
  }, timeout: const Timeout(Duration(minutes: 12)));
}
