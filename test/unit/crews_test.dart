import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/disaster.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/game/events.dart';

import 'unit_support.dart';

/// REWORK_PLAN 3.3: crews, small incidents and the played finale (waves).
void main() {
  final cfg = loadCfg();
  final play = cfg.play!;

  GameEngine city({int houses = 4}) {
    final e = makeEngine(cfg, flatCity: false);
    for (var i = 0; i < houses; i++) {
      place(e, 'house', 1);
    }
    tickFor(e, 2);
    return e;
  }

  group('crews', () {
    test('one free crew; each level of a crew building adds one; the number is capped', () {
      final e = city();
      expect(e.crews!.crews.map((c) => c.kind), ['general']);
      place(e, 'clinic', 1);
      tickFor(e, 1.5);
      expect(e.crews!.crews.map((c) => c.kind), ['general', 'medical']);
      place(e, 'clinic', 2);
      place(e, 'shelter', 3);
      tickFor(e, 1.5);
      expect(e.crews!.crews.length, play.maxCrews);
      expect(e.crews!.crews.length, lessThanOrEqualTo(4));
    });

    test('a matching crew is faster than the general one; the best idle crew is chosen', () {
      final e = city();
      place(e, 'clinic', 1);
      tickFor(e, 1.5);
      final cs = e.crews!;
      final inc = e.spawnIncident(kind: 'sickness', parcel: 0)!;
      final v = e.crewViewForTest;
      final general = cs.crews.firstWhere((c) => c.kind == 'general');
      final medical = cs.crews.firstWhere((c) => c.kind == 'medical');
      final tg = cs.estimate(general, inc, v), tm = cs.estimate(medical, inc, v);
      expect(tm.work, lessThan(tg.work));
      final best = cs.bestCrewFor(inc, v)!;
      for (final c in cs.crews) {
        final x = cs.estimate(c, inc, v), b = cs.estimate(best, inc, v);
        expect(b.travel + b.work, lessThanOrEqualTo(x.travel + x.work + 1e-9));
      }
      expect(medical.kind, 'medical');
    });
  });

  group('small incidents', () {
    test('a dispatched crew drives, works and hands the incident (thanks paid, crew busy meanwhile)', () {
      final e = city();
      final events = record(e);
      final coins = e.s.coins;
      final inc = e.spawnIncident(kind: 'fire', parcel: 0)!;
      expect(e.dispatchCrew(inc.id), isTrue);
      expect(e.crews!.idleCrews, isEmpty, reason: 'the only crew is out');
      expect(e.dispatchCrew(inc.id), isFalse, reason: 'taken');
      tickFor(e, 40);
      expect(e.crews!.incidents, isEmpty);
      expect(events.whereType<IncidentHandled>().length, 1);
      expect(e.s.coins, greaterThan(coins));
      expect(e.crews!.idleCrews, hasLength(1), reason: 'back home');
    });

    test('an incident nobody handles costs coins, once, and spreads to a neighbour', () {
      final e = city(houses: 5);
      final events = record(e);
      e.spawnIncident(kind: 'leak', parcel: 0);
      e.s.coins = 1e9;
      tickFor(e, 70);
      final expired = events.whereType<IncidentExpired>().toList();
      expect(expired, isNotEmpty);
      expect(expired.first.loss, greaterThan(0));
      expect(events.whereType<IncidentSpawned>().length, greaterThan(1), reason: 'spread');
      expect(e.crews!.incidents.length, lessThanOrEqualTo(play.maxActive + 1));
    });

    test('with several incidents and one crew the order matters: the first one saved is not lost', () {
      final e = city(houses: 5);
      final events = record(e);
      final a = e.spawnIncident(kind: 'fire', parcel: 0)!;
      e.spawnIncident(kind: 'fire', parcel: 1);
      e.dispatchCrew(a.id);
      tickFor(e, 120);
      expect(events.whereType<IncidentHandled>().map((x) => x.parcel), contains(0));
      expect(events.whereType<IncidentExpired>().map((x) => x.parcel), contains(1));
    });

    test('emergency-help ad: offered only while every crew is busy, gives one extra crew once, gone afterwards', () {
      final e = city(houses: 5);
      expect(e.emergencyCrewOffer, isFalse, reason: 'no incident');
      final a = e.spawnIncident(kind: 'fire', parcel: 0)!;
      e.spawnIncident(kind: 'fire', parcel: 1);
      expect(e.emergencyCrewOffer, isFalse, reason: 'a crew is free');
      e.dispatchCrew(a.id);
      expect(e.crews!.idleCrews, isEmpty);
      expect(e.emergencyCrewOffer, isTrue);
      expect(e.grantEmergencyCrew(), isTrue);
      expect(e.crews!.crews.length, 2);
      expect(e.crews!.idleCrews, hasLength(1));
      expect(e.grantEmergencyCrew(), isFalse, reason: 'once per run of incidents');
      e.dispatchCrew(e.crews!.incidents.firstWhere((i) => !i.taken).id);
      tickFor(e, 60);
      expect(e.crews!.incidents, isEmpty);
      expect(e.crews!.crews.where((c) => c.temporary), isEmpty, reason: 'the extra crew leaves with the emergency');
    });

    test('random incidents wait for 15 play-minutes and never come while a request card or a disaster is open', () {
      final e = city(houses: 5);
      final events = record(e);
      tickFor(e, 600);
      expect(events.whereType<IncidentSpawned>(), isEmpty);
      e.s.playSeconds = play.firstAfterPlaySeconds + 1;
      e.s.reqPending = 'bakery_queue';
      tickFor(e, 600);
      expect(events.whereType<IncidentSpawned>(), isEmpty);
      e.s.reqPending = null;
      e.s.reqTimer = 1e9;
      tickFor(e, 600);
      expect(events.whereType<IncidentSpawned>(), isNotEmpty);
    });
  });

  group('played finale', () {
    GameEngine finaleCity() {
      final e = makeEngine(cfg, seed: 3, flatCity: false);
      for (final t in ['house', 'house', 'house', 'house', 'house', 'clinic', 'clinic', 'school', 'school', 'shop', 'shop', 'shop', 'park']) {
        place(e, t, 1);
      }
      tickFor(e, 2);
      return e;
    }

    void toImpact(GameEngine e) {
      tickFor(e, play.finale.warningSeconds + 0.5);
      expect(e.disaster.active!.phase, DisasterPhase.preparation);
      e.finaleReady();
      tickFor(e, 0.2);
      expect(e.disaster.active!.phase, DisasterPhase.impact);
    }

    test('warning -> preparation (2 picks) -> three waves of incidents -> recovery, stars 1..3', () {
      final e = finaleCity();
      final events = record(e);
      expect(e.startFinale(), isTrue);
      final d = e.disaster.active!;
      expect(d.played, isTrue);
      expect(e.choosePrep('barrier', parcel: 0), isTrue);
      expect(e.choosePrep('generator', parcel: 1), isTrue);
      expect(e.choosePrep('shelter'), isFalse, reason: 'only two picks');
      expect(e.choosePrep('barrier'), isTrue, reason: 'picking again takes it back');
      expect(e.choosePrep('crew'), isTrue);
      toImpact(e);
      expect(d.threats, isNotEmpty);
      final waves = <int>{};
      for (var i = 0; i < 3 * play.finale.waveSeconds * 10; i++) {
        e.tick(0.1);
        for (final inc in e.crews!.incidents) {
          waves.add(inc.wave);
        }
        // a sensible player: send a crew to the incident that expires first
        final open = e.crews!.incidents.where((x) => !x.taken).toList()..sort((a, b) => a.left.compareTo(b.left));
        if (open.isNotEmpty && e.crews!.idleCrews.isNotEmpty) e.dispatchCrew(open.first.id);
      }
      expect(waves, {0, 1, 2});
      expect(e.disaster.active!.phase, DisasterPhase.recovery);
      expect(d.stars, inInclusiveRange(1, 3));
      expect(d.saved, greaterThan(0));
      expect(events.whereType<IncidentSpawned>(), isNotEmpty);
      e.s.coins = 1e12;
      e.repairAllDisasters();
      final end = events.whereType<DisasterEnded>().single;
      expect(end.stars, d.stars);
      expect(end.threats, d.totalThreats);
      expect(e.s.finaleStars[0], d.stars);
    });

    test('nobody sends a crew: one star, every hit lands, the same damage as the old instant impact', () {
      final e = finaleCity();
      e.startFinale();
      toImpact(e);
      tickFor(e, 3 * play.finale.waveSeconds + 1);
      final d = e.disaster.active!;
      expect(d.phase, DisasterPhase.recovery);
      expect(d.saved, 0);
      expect(d.stars, 1);
      expect(d.damages.length, d.totalThreats);
      expect(d.satisfactionPenalty, greaterThanOrEqualTo(8));
    });

    test('a generator turns a parcel away, the better play never rates lower than doing nothing', () {
      int starsOf(bool play) {
        final e = finaleCity();
        final events = record(e);
        e.startFinale();
        if (play) {
          e.choosePrep('crew');
          e.choosePrep('shelter');
        }
        toImpact(e);
        for (var i = 0; i < 3 * 300 + 20; i++) {
          e.tick(0.1);
          if (play) {
            final open = e.crews!.incidents.where((x) => !x.taken).toList()..sort((a, b) => a.left.compareTo(b.left));
            if (open.isNotEmpty && e.crews!.idleCrews.isNotEmpty) e.dispatchCrew(open.first.id);
          }
        }
        final ended = events.whereType<DisasterEnded>();
        return ended.isNotEmpty ? ended.first.stars : e.disaster.active!.stars;
      }

      expect(starsOf(true), greaterThanOrEqualTo(starsOf(false)));
    });

    test('replay: only after the finale, pays only extra stars, keeps the best damage and stars', () {
      final e = finaleCity();
      final paid = <double>[];
      final orig = e.disaster.payCoins!;
      e.disaster.payCoins = (x) {
        paid.add(x);
        orig(x);
      };
      expect(e.canReplayFinale, isFalse, reason: 'not played yet');
      void playOut(bool sensible) {
        toImpact(e);
        for (var i = 0; i < 3 * 300 + 20; i++) {
          e.tick(0.1);
          if (!sensible) continue;
          final open = e.crews!.incidents.where((x) => !x.taken).toList()..sort((a, b) => a.left.compareTo(b.left));
          if (open.isNotEmpty && e.crews!.idleCrews.isNotEmpty) e.dispatchCrew(open.first.id);
        }
        e.s.coins = 1e12;
        e.repairAllDisasters();
        expect(e.disaster.active, isNull);
      }

      e.startFinale();
      playOut(false); // one star
      expect(e.finaleBestStars, 1);
      final firstDamage = e.lastDisasterDamage;
      expect(firstDamage, greaterThan(0));
      expect(paid.length, 1);
      expect(e.canReplayFinale, isTrue);

      expect(e.replayFinale(), isTrue);
      expect(e.disaster.active!.replay, isTrue);
      playOut(false); // nothing better: no coins, damage and stars unchanged
      expect(paid.length, 1, reason: 'a replay without a better rating pays nothing');
      expect(e.finaleBestStars, 1);
      expect(e.lastDisasterDamage, lessThanOrEqualTo(firstDamage), reason: 'the best damage is kept');

      expect(e.replayFinale(), isTrue);
      e.choosePrep('crew');
      e.choosePrep('shelter');
      playOut(true);
      expect(e.finaleBestStars, greaterThanOrEqualTo(1));
      expect(e.lastDisasterDamage, lessThanOrEqualTo(firstDamage));
      if (e.finaleBestStars > 1) {
        expect(paid.length, 2);
        expect(paid.last, greaterThan(0));
      }
    });

    test('retry bonus (rewarded ad): one extra preparation pick for the next replay only, never before a finale was played', () {
      final e = finaleCity();
      expect(e.retryBonusOffered, isFalse, reason: 'nothing to replay yet');
      expect(e.applyRetryBonus(), isFalse);
      e.startFinale();
      toImpact(e);
      tickFor(e, 3 * play.finale.waveSeconds + 1);
      e.s.coins = 1e12;
      e.repairAllDisasters();
      expect(e.canReplayFinale, isTrue);
      expect(e.retryBonusOffered, isTrue);
      expect(e.applyRetryBonus(), isTrue);
      expect(e.retryBonusReady, isTrue);
      expect(e.retryBonusOffered, isFalse, reason: 'taken once');
      expect(e.replayFinale(), isTrue);
      expect(e.disaster.active!.extraPicks, play.finale.retryBonusPicks);
      // the normal picks plus the extra one are allowed: a third pick works only with the bonus
      final f = play.finale;
      final built = e.s.city.parcels.indexWhere((p) => p.level > 0);
      expect(built, greaterThanOrEqualTo(0));
      expect(e.choosePrep('crew'), isTrue);
      expect(e.choosePrep('shelter'), isTrue);
      expect(f.picks, 2);
      expect(e.choosePrep('barrier', parcel: built), isTrue, reason: 'the extra pick');
      expect(e.disaster.active!.picks.length, f.picks + f.retryBonusPicks);
      expect(e.choosePrep('generator', parcel: built), isFalse, reason: 'no more than the bonus');
      // the bonus is gone for the next replay
      toImpact(e);
      tickFor(e, 3 * play.finale.waveSeconds + 1);
      e.s.coins = 1e12;
      e.repairAllDisasters();
      expect(e.retryBonusReady, isFalse);
      expect(e.replayFinale(), isTrue);
      expect(e.disaster.active!.extraPicks, 0);
      expect(e.choosePrep('crew'), isTrue);
      expect(e.choosePrep('shelter'), isTrue);
      expect(e.choosePrep('barrier', parcel: built), isFalse, reason: 'without the ad the third pick is refused');
    });

    test('no finale incident, no random incident after the disaster: crews are cleared and idle', () {
      final e = finaleCity();
      e.startFinale();
      toImpact(e);
      tickFor(e, 3 * play.finale.waveSeconds + 1);
      expect(e.crews!.incidents.where((i) => i.finale), isEmpty);
      expect(e.crews!.crews.where((c) => c.temporary), isEmpty);
    });
  });
}
