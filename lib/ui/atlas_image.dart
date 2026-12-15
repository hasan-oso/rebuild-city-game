import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../stage/stage_assets.dart';
import 'widgets.dart';

/// Where dialogs (built above HomeScreen) find the rendered sprites once HomeScreen has loaded them.
class SpriteAtlasHolder {
  SpriteAtlasHolder._();
  static SpriteAtlas? atlas;
}

const ColorFilter _greyFilter = ColorFilter.matrix(<double>[
  0.33, 0.33, 0.33, 0, 0, //
  0.33, 0.33, 0.33, 0, 0,
  0.33, 0.33, 0.33, 0, 0,
  0, 0, 0, 1, 0,
]);

/// A rendered sprite (portrait, 3D icon...) drawn into a square box. Falls back to a flat UI glyph
/// (or [fallbackWidget]) only while the atlas is not available (e.g. the first frames), never as a
/// replacement for world art. [grey] draws it desaturated (locked things).
class AtlasImage extends StatelessWidget {
  const AtlasImage(
    this.keyName, {
    super.key,
    this.size = 64,
    this.fallback,
    this.fallbackWidget,
    this.grey = false,
    this.opacity = 1,
  });
  final String keyName;
  final double size;
  final GameIcon? fallback;
  final Widget? fallbackWidget;
  final bool grey;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final e = SpriteAtlasHolder.atlas?[keyName];
    if (e == null) {
      return SizedBox(
        width: size,
        height: size,
        child: fallbackWidget ?? (fallback == null ? null : Center(child: GameIconView(fallback!, size: size * 0.7))),
      );
    }
    return SizedBox(width: size, height: size, child: CustomPaint(painter: _AtlasPainter(e, grey, opacity)));
  }
}

class _AtlasPainter extends CustomPainter {
  _AtlasPainter(this.e, this.grey, this.opacity);
  final SpriteEntry e;
  final bool grey;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / e.width < size.height / e.height ? size.width / e.width : size.height / e.height;
    final dst = Rect.fromCenter(center: size.center(Offset.zero), width: e.width * k, height: e.height * k);
    final p = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true
      ..color = Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0));
    if (grey) p.colorFilter = _greyFilter;
    canvas.drawImageRect(e.image, Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()), dst, p);
  }

  @override
  bool shouldRepaint(covariant _AtlasPainter old) => old.e != e || old.grey != grey || old.opacity != opacity;
}
