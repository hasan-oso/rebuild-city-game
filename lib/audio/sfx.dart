import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Sound effects. Each value plays `assets/sfx/<name>.wav` (made by tool/gen_sounds.dart).
enum Sfx {
  tap,
  collect,
  build,
  upgrade,
  gold,
  vip,
  claim,
  stage,
  error,
  combo,
  page,
  achievement,
  milestone,

  /// Round 9: medium celebration stamp, big celebration fanfare, gentle "cannot afford" bonk.
  stamp,
  fanfare,
  deny,
}

/// Plays short sound effects with audioplayers.
///
/// One low-latency [AudioPool] per [Sfx]. Low-latency pools never reclaim a
/// player on their own, so each voice is stopped by a timer after the clip's
/// length. Every call swallows errors (no audio device, widget tests).
class SfxPlayer {
  SfxPlayer._();

  static final SfxPlayer instance = SfxPlayer._();

  /// When false, [play] does nothing.
  bool enabled = true;

  /// Max voices per sfx at once. The oldest is cut off when a new one starts.
  static const int maxConcurrent = 4;

  /// Clip lengths in ms, matching tool/gen_sounds.dart.
  static const Map<Sfx, int> _lengthMs = {
    Sfx.tap: 80,
    Sfx.collect: 250,
    Sfx.build: 700,
    Sfx.upgrade: 500,
    Sfx.gold: 1000,
    Sfx.vip: 900,
    Sfx.claim: 800,
    Sfx.stage: 1900,
    Sfx.error: 250,
    Sfx.combo: 150,
    Sfx.page: 250,
    Sfx.achievement: 1100,
    Sfx.milestone: 800,
    Sfx.stamp: 300,
    Sfx.fanfare: 1500,
    Sfx.deny: 200,
  };

  static const int _tailMs = 60;

  final Map<Sfx, Future<AudioPool?>> _pools = {};
  final Map<Sfx, List<_Voice>> _voices = {};

  /// Loads all pools up front. Safe to call more than once.
  Future<void> init() async {
    try {
      await Future.wait(Sfx.values.map(_poolFor));
    } catch (_) {}
  }

  /// Plays [s] once. Never throws.
  Future<void> play(Sfx s) async {
    if (!enabled) return;
    try {
      final pool = await _poolFor(s);
      if (pool == null) return;
      final voices = _voices.putIfAbsent(s, () => []);
      await _trim(voices, maxConcurrent - 1);
      final voice = _Voice(await pool.start());
      voices.add(voice);
      voice.timer = Timer(
        Duration(milliseconds: (_lengthMs[s] ?? 1000) + _tailMs),
        () => unawaited(_end(voices, voice)),
      );
      await _trim(voices, maxConcurrent);
    } catch (_) {}
  }

  /// Stops all voices and frees every pool. Never throws.
  Future<void> dispose() async {
    try {
      for (final voices in _voices.values) {
        for (final v in List.of(voices)) {
          await _end(voices, v);
        }
      }
      _voices.clear();
      final pools = await Future.wait(_pools.values);
      _pools.clear();
      for (final pool in pools) {
        await pool?.dispose();
      }
    } catch (_) {}
  }

  Future<AudioPool?> _poolFor(Sfx s) =>
      _pools.putIfAbsent(s, () => _createPool(s));

  Future<AudioPool?> _createPool(Sfx s) async {
    try {
      return await AudioPool.create(
        source: AssetSource('sfx/${s.name}.wav'),
        maxPlayers: maxConcurrent,
        playerMode: PlayerMode.lowLatency,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _trim(List<_Voice> voices, int limit) async {
    while (voices.length > limit) {
      await _end(voices, voices.first);
    }
  }

  Future<void> _end(List<_Voice> voices, _Voice v) async {
    if (!voices.remove(v)) return;
    v.timer?.cancel();
    try {
      await v.stop();
    } catch (_) {}
  }
}

class _Voice {
  _Voice(this.stop);

  final Future<void> Function() stop;
  Timer? timer;
}
