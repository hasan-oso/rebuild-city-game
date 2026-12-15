import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'stage_assets.dart';

/// The rendered landmark sprites (R8): `lm_<id>_<k>` for k = 0 (foundation, scaffold, crane) .. N (finished), listed in
/// `assets/sprites/landmarks.json` (a separate manifest: the main sprite atlas stays lean). A sprite is decoded on demand,
/// at [decodeScale] of its size, and kept: a screen asks for the few it shows, never for all 80.
class LandmarkArt {
  LandmarkArt._();

  static final LandmarkArt instance = LandmarkArt._();

  /// Decoded px per sprite px (the card draws a landmark ~100 dp wide, the map at most ~ 0.7 x the world scale).
  static const double decodeScale = 0.5;

  /// Bumps whenever a sprite or the manifest finished loading (widgets listen and repaint).
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Tests point this at a bundle with the real files (the default is [rootBundle]).
  AssetBundle? bundle;

  final Map<String, _Meta> _meta = {};
  final Map<int, LandmarkSpot> _spots = {};
  final Map<String, SpriteEntry> _cache = {};
  final Map<String, Future<SpriteEntry?>> _inflight = {};
  Future<void>? _manifest;
  bool _ready = false;

  bool get ready => _ready;

  static String key(String id, int k) => 'lm_${id}_$k';

  /// Loads the sprite manifest and the reserved map spots (once; never throws).
  Future<void> ensureManifest() => _manifest ??= _loadManifest();

  Future<void> _loadManifest() async {
    final b = bundle ?? rootBundle;
    try {
      final m = json.decode(await b.loadString('assets/sprites/landmarks.json')) as Map<String, dynamic>;
      for (final e in (m['sprites'] as Map<String, dynamic>).entries) {
        final v = e.value as Map<String, dynamic>;
        final a = (v['anchor'] as List).cast<num>();
        _meta[e.key] = _Meta(v['file'] as String, (v['w'] as num).toDouble(), (v['h'] as num).toDouble(), a[0].toDouble(), a[1].toDouble());
      }
    } catch (e) {
      debugPrint('Landmark sprites skipped ($e)');
    }
    try {
      _spots
        ..clear()
        ..addAll(LandmarkSpot.parseAll(await b.loadString('assets/config/landmark_spots.json')));
    } catch (e) {
      debugPrint('Landmark spots skipped ($e)');
    }
    _ready = true;
    revision.value++;
  }

  /// Reserved map spot of stage / city [stage] (1-based), or null when that city has none.
  LandmarkSpot? spot(int stage) => _spots[stage];

  bool has(String id, int k) => _meta.containsKey(key(id, k));

  /// Union extent of the sprites of landmark [id] in sprite px around the anchor, as (left, up, right, down) distances;
  /// null while the manifest is not loaded or the landmark has no sprite.
  ({double left, double up, double right, double down})? extent(String id) {
    var l = 0.0, u = 0.0, r = 0.0, d = 0.0;
    var any = false;
    for (var k = 0; k < 8; k++) {
      final m = _meta[key(id, k)];
      if (m == null) continue;
      any = true;
      if (m.ax > l) l = m.ax;
      if (m.w - m.ax > r) r = m.w - m.ax;
      if (m.ay > u) u = m.ay;
      if (m.h - m.ay > d) d = m.h - m.ay;
    }
    return any ? (left: l, up: u, right: r, down: d) : null;
  }

  /// The decoded sprite when it is already loaded (never starts a load).
  SpriteEntry? peek(String id, int k) => _cache[key(id, k)];

  /// Loads (or returns the loaded) sprite [id] / [k]; null when it does not exist or cannot be decoded.
  Future<SpriteEntry?> load(String id, int k) {
    final kk = key(id, k);
    final have = _cache[kk];
    if (have != null) return Future.value(have);
    return _inflight[kk] ??= _decode(kk).whenComplete(() {
      // (a block: returning the removed future would make whenComplete wait for itself)
      _inflight.remove(kk);
    });
  }

  Future<SpriteEntry?> _decode(String kk) async {
    if (!_ready) await ensureManifest();
    final m = _meta[kk];
    if (m == null) return null;
    try {
      final data = await (bundle ?? rootBundle).load('assets/sprites/${m.file}');
      final codec = await instantiateImageCodec(data.buffer.asUint8List(), targetWidth: (m.w * decodeScale).round().clamp(8, 2048));
      final f = await codec.getNextFrame();
      codec.dispose();
      final e = SpriteEntry(f.image, m.w, m.h, m.ax, m.ay, decodeScale);
      _cache[kk] = e;
      revision.value++;
      return e;
    } catch (e) {
      debugPrint('Landmark sprite $kk skipped ($e)');
      return null;
    }
  }

  /// Drops every decoded picture (tests, low memory).
  void clearImages() {
    for (final e in _cache.values) {
      e.image.dispose();
    }
    _cache.clear();
  }
}

class _Meta {
  const _Meta(this.file, this.w, this.h, this.ax, this.ay);
  final String file;
  final double w, h, ax, ay;
}

/// The reserved decorative place of the landmark on one city's map: the ground centre of its pad in frame px and the
/// frame px per sprite px (`assets/config/landmark_spots.json`, found by `test/tool/gen_landmark_spots_test.dart`).
class LandmarkSpot {
  const LandmarkSpot(this.anchor, this.scale);
  final Offset anchor;
  final double scale;

  static Map<int, LandmarkSpot> parseAll(String source) {
    final j = json.decode(source) as Map<String, dynamic>;
    final out = <int, LandmarkSpot>{};
    for (final e in (j['spots'] as Map<String, dynamic>).entries) {
      final stage = int.tryParse(e.key.replaceFirst('stage', ''));
      if (stage == null) continue;
      final v = e.value as Map<String, dynamic>;
      final a = (v['anchor'] as List).cast<num>();
      out[stage] = LandmarkSpot(Offset(a[0].toDouble(), a[1].toDouble()), (v['scale'] as num).toDouble());
    }
    return out;
  }
}
