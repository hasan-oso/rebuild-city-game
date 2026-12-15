import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';

/// One rendered sprite (a PNG from tools/render_sprites.py). [anchor] is the ground origin in
/// ORIGINAL pixels; [decodeScale] is decodedWidth / originalWidth (we decode smaller to save memory).
class SpriteEntry {
  SpriteEntry(this.image, this.width, this.height, this.anchorX, this.anchorY, this.decodeScale);
  final Image image;
  final double width;
  final double height;
  final double anchorX;
  final double anchorY;
  final double decodeScale;
}

/// All sprites decoded once at start-up. [empty] is used by tests and as the code-drawn fallback.
class SpriteAtlas {
  SpriteAtlas._(this._sprites, this.tileWidth);

  static final SpriteAtlas empty = SpriteAtlas._(const {}, 192);

  final Map<String, SpriteEntry> _sprites;

  /// Width in sprite pixels of one ground tile diamond (from the manifest).
  final double tileWidth;

  bool get isEmpty => _sprites.isEmpty;
  bool has(String key) => _sprites.containsKey(key);
  SpriteEntry? operator [](String key) => _sprites[key];

  static final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws sprite [key] so that its ground origin lands on [at]. [k] = dp per original sprite pixel.
  /// [squashX]/[squashY] scale around the ground origin (build/upgrade pop). Returns false if missing.
  bool draw(
    Canvas canvas,
    String key,
    Offset at,
    double k, {
    double opacity = 1,
    double squashX = 1,
    double squashY = 1,
    double flash = 0,
  }) {
    final s = _sprites[key];
    if (s == null) return false;
    final w = s.width * k * squashX;
    final h = s.height * k * squashY;
    final dst = Rect.fromLTWH(at.dx - s.anchorX * k * squashX, at.dy - s.anchorY * k * squashY, w, h);
    final src = Rect.fromLTWH(0, 0, s.image.width.toDouble(), s.image.height.toDouble());
    final p = _paint;
    p.color = Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0));
    p.colorFilter = flash > 0 ? ColorFilter.mode(Color.fromRGBO(255, 255, 255, flash * 0.55), BlendMode.srcATop) : null;
    canvas.drawImageRect(s.image, src, dst, p);
    return true;
  }

  /// Loads assets/sprites/manifest.json and every PNG it lists. Missing/bad files are skipped
  /// (the scene then falls back to code-drawn shapes for those keys). Never throws.
  static Future<SpriteAtlas> load({AssetBundle? bundle, double decodeScale = 1}) async {
    final b = bundle ?? rootBundle;
    try {
      final manifest = json.decode(await b.loadString('assets/sprites/manifest.json')) as Map<String, dynamic>;
      final tile = manifest['tile'] as Map<String, dynamic>?;
      final tileW = (tile?['w'] as num?)?.toDouble() ?? 192;
      final entries = <String, Map<String, dynamic>>{};
      final raw = manifest['sprites'];
      if (raw is Map<String, dynamic>) {
        raw.forEach((k, v) => entries[k] = v as Map<String, dynamic>);
      } else if (raw is List) {
        for (final e in raw) {
          final m = e as Map<String, dynamic>;
          final file = m['file'] as String;
          entries[file.replaceAll('.png', '')] = m;
        }
      }
      final out = <String, SpriteEntry>{};
      final keys = entries.keys.toList();
      const batch = 8;
      for (var i = 0; i < keys.length; i += batch) {
        await Future.wait([
          for (final k in keys.skip(i).take(batch)) _loadOne(b, k, entries[k]!, decodeScale, out),
        ]);
      }
      return SpriteAtlas._(out, tileW);
    } catch (_) {
      return SpriteAtlas.empty;
    }
  }

  static Future<void> _loadOne(
    AssetBundle b,
    String key,
    Map<String, dynamic> m,
    double decodeScale,
    Map<String, SpriteEntry> out,
  ) async {
    try {
      final file = (m['file'] as String?) ?? '$key.png';
      final data = await b.load('assets/sprites/$file');
      final w = (m['width'] as num).toDouble();
      final h = (m['height'] as num).toDouble();
      final anchor = (m['anchor'] as List?)?.cast<num>() ?? [w / 2, h / 2];
      final target = (w * decodeScale).round().clamp(16, w.round());
      final codec = await instantiateImageCodec(data.buffer.asUint8List(), targetWidth: target);
      final frame = await codec.getNextFrame();
      out[key] = SpriteEntry(frame.image, w, h, anchor[0].toDouble(), anchor[1].toDouble(), target / w);
    } catch (_) {
      // skip this sprite
    }
  }
}
