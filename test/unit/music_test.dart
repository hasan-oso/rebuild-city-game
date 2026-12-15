import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/audio/music.dart';
import 'package:omranha/game/disaster.dart' show DisasterPhase;
import 'package:omranha/game/save.dart';
import 'package:omranha/game/state.dart';

import 'unit_support.dart';

void main() {
  final cfg = loadCfg(graph: false);

  group('music setting in the save', () {
    test('defaults to on for a new game', () {
      expect(GameState(cfg).musicOn, isTrue);
    });

    test('saved and restored (off and on)', () async {
      for (final on in [false, true]) {
        final s = GameState(cfg)..musicOn = on;
        final store = MemorySaveStore();
        await GameSave(cfg, store).save(s);
        expect((json.decode(store.data!) as Map)['mus'], on);
        expect((await GameSave(cfg, store).load()).musicOn, on);
      }
    });

    test('an old save without the field loads with music on and the sound setting untouched', () async {
      final j = (GameState(cfg)..soundOn = false).toJson()..remove('mus');
      final store = MemorySaveStore()..data = json.encode(j);
      final s = await GameSave(cfg, store).load();
      expect(s.musicOn, isTrue);
      expect(s.soundOn, isFalse);
    });

    test('music and sound are independent', () {
      final j = (GameState(cfg)..soundOn = false).toJson();
      expect(GameState.fromJson(cfg, json.decode(json.encode(j)) as Map<String, dynamic>).musicOn, isTrue);
    });
  });

  group('track choice', () {
    test('calm with no disaster, in recovery and when resolved', () {
      expect(musicTrackFor(null), MusicTrack.calm);
      expect(musicTrackFor(DisasterPhase.recovery), MusicTrack.calm);
      expect(musicTrackFor(DisasterPhase.resolved), MusicTrack.calm);
    });

    test('emergency during warning, preparation and impact', () {
      for (final p in [DisasterPhase.warning, DisasterPhase.preparation, DisasterPhase.impact]) {
        expect(musicTrackFor(p), MusicTrack.emergency, reason: '$p');
      }
    });
  });

  group('music config and files', () {
    test('config values are sane and every track file exists', () {
      final c = MusicConfig.fromJson(json.decode(File('assets/config/music.json').readAsStringSync()) as Map<String, dynamic>);
      expect(c.volume, inInclusiveRange(0.05, 0.5), reason: 'clearly below the effects');
      expect(c.emergencyVolume, inInclusiveRange(0.05, 0.5));
      expect(c.fadeMs, greaterThan(0));
      expect(c.fadeStepMs, inInclusiveRange(1, c.fadeMs));
      var total = 0;
      for (final t in MusicTrack.values) {
        final f = File('assets/music/${t.name}.wav');
        expect(f.existsSync(), isTrue, reason: t.name);
        total += f.lengthSync();
      }
      expect(total, lessThan(1500000));
    });
  });
}
