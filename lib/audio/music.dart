import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../game/disaster.dart' show DisasterPhase;

/// Background music tracks. Each plays `assets/music/<name>.wav` in a loop
/// (made by tool/gen_music.dart).
enum MusicTrack { calm, emergency }

/// Numbers for the music, read from `assets/config/music.json`.
class MusicConfig {
  const MusicConfig({
    required this.volume,
    required this.emergencyVolume,
    required this.fadeMs,
    required this.fadeStepMs,
  });

  factory MusicConfig.fromJson(Map<String, dynamic> j) => MusicConfig(
        volume: (j['volume'] as num).toDouble(),
        emergencyVolume: (j['emergencyVolume'] as num).toDouble(),
        fadeMs: (j['fadeMs'] as num).toInt(),
        fadeStepMs: (j['fadeStepMs'] as num).toInt(),
      );

  final double volume;
  final double emergencyVolume;
  final int fadeMs;
  final int fadeStepMs;

  double volumeOf(MusicTrack t) => t == MusicTrack.emergency ? emergencyVolume : volume;
}

/// Which track fits the disaster phase: the emergency theme from the warning
/// until the impact ends, the calm theme otherwise (no disaster, recovery, resolved).
MusicTrack musicTrackFor(DisasterPhase? phase) => switch (phase) {
      DisasterPhase.warning || DisasterPhase.preparation || DisasterPhase.impact => MusicTrack.emergency,
      _ => MusicTrack.calm,
    };

/// Looping background music with audioplayers.
///
/// Two players, one per track, both looping. Only the wanted track is audible:
/// its volume fades up while the other fades down (about [MusicConfig.fadeMs]),
/// and a silent player is paused. [suspended] (app in the background or a
/// full-screen ad) pauses everything and resumes afterwards. Every call
/// swallows errors (no audio device, widget tests).
class MusicPlayer {
  MusicPlayer._();

  static final MusicPlayer instance = MusicPlayer._();

  MusicConfig? _cfg;
  final Map<MusicTrack, AudioPlayer> _players = {};
  final Map<MusicTrack, double> _level = {}; // 0..1 fade level per track
  Timer? _fadeTimer;
  bool _started = false;
  bool _enabled = true;
  bool _suspended = false;
  MusicTrack _track = MusicTrack.calm;

  bool get enabled => _enabled;
  bool get suspended => _suspended;
  MusicTrack get track => _track;

  /// Music switch. Off fades to silence and stops; on starts the current track.
  set enabled(bool v) {
    if (_enabled == v) return;
    _enabled = v;
    _apply();
  }

  /// Pauses while true (app in the background, full-screen ad), resumes when false.
  set suspended(bool v) {
    if (_suspended == v) return;
    _suspended = v;
    _apply();
  }

  /// Picks the track; cross-fades when it changes.
  void setTrack(MusicTrack t) {
    if (_track == t) return;
    _track = t;
    _apply();
  }

  /// Loads the config and the two players. Safe to call more than once. Music
  /// stays silent when anything fails.
  Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      final raw = await rootBundle.loadString('assets/config/music.json');
      _cfg = MusicConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      for (final t in MusicTrack.values) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.loop);
        await p.setVolume(0);
        await p.setSource(AssetSource('music/${t.name}.wav'));
        _players[t] = p;
        _level[t] = 0;
      }
    } catch (_) {
      _cfg = null;
    }
    _apply();
  }

  /// Stops everything and frees the players. Never throws.
  Future<void> dispose() async {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    final ps = _players.values.toList();
    _players.clear();
    _level.clear();
    _started = false;
    for (final p in ps) {
      try {
        await p.dispose();
      } catch (_) {}
    }
  }

  bool get _playing => _enabled && !_suspended;

  void _apply() {
    if (_cfg == null) return;
    if (!_playing) {
      // a quick fade out when the switch is turned off, instant pause otherwise
      _fadeTimer?.cancel();
      _fadeTimer = null;
      for (final t in MusicTrack.values) {
        _level[t] = 0;
        _safe(() => _players[t]?.pause());
      }
      return;
    }
    for (final t in MusicTrack.values) {
      if (t == _track) _safe(() => _players[t]?.resume());
    }
    _fadeTimer ??= Timer.periodic(Duration(milliseconds: _cfg!.fadeStepMs), (_) => _step());
    _step();
  }

  void _step() {
    final cfg = _cfg;
    if (cfg == null) return;
    final delta = cfg.fadeStepMs / cfg.fadeMs;
    var moving = false;
    for (final t in MusicTrack.values) {
      final want = t == _track ? 1.0 : 0.0;
      final cur = _level[t] ?? 0;
      final next = cur < want ? (cur + delta).clamp(0.0, want) : (cur - delta).clamp(want, 1.0);
      if (next != cur) moving = true;
      _level[t] = next;
      final p = _players[t];
      if (p == null) continue;
      _safe(() => p.setVolume(next * cfg.volumeOf(t)));
      if (next == 0 && want == 0) _safe(() => p.pause());
    }
    if (!moving) {
      _fadeTimer?.cancel();
      _fadeTimer = null;
    }
  }

  void _safe(Future<void>? Function() f) {
    try {
      f()?.catchError((_) {});
    } catch (_) {}
  }
}
