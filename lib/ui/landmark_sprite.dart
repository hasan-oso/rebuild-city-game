import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../stage/landmark_art.dart';
import '../stage/stage_assets.dart';
import 'landmark_emblem.dart';

/// A landmark as its rendered isometric sprite (R8): the sprite of the stages finished so far - the foundation with its
/// scaffold and crane at 0, the finished monument at the last stage - drawn at ONE scale for all stages of the landmark, so
/// it visibly grows. While a stage is being built a thin progress bar sits under it; a locked landmark shows the finished
/// one greyed out as the goal. Until the picture is decoded (and when a landmark has none) the old painted emblem stays.
class LandmarkSpriteView extends StatefulWidget {
  const LandmarkSpriteView({
    super.key,
    required this.id,
    required this.halo,
    required this.stagesDone,
    required this.stages,
    this.building = false,
    this.locked = false,
    this.progress,
    this.width = 96,
    this.height = 84,
  });
  final String id;
  final Color halo;
  final int stagesDone;
  final int stages;
  final bool building;
  final bool locked;

  /// 0..1 of the stage under construction (drawn as a bar under the sprite), null = no bar.
  final double? progress;
  final double width, height;

  @override
  State<LandmarkSpriteView> createState() => _LandmarkSpriteViewState();
}

class _LandmarkSpriteViewState extends State<LandmarkSpriteView> with SingleTickerProviderStateMixin {
  late AnimationController _pop;
  final LandmarkArt _art = LandmarkArt.instance;

  int get _k => widget.locked ? widget.stages : widget.stagesDone.clamp(0, widget.stages);

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _art.revision.addListener(_onArt);
    _request();
  }

  @override
  void didUpdateWidget(covariant LandmarkSpriteView old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.stagesDone != widget.stagesDone || old.locked != widget.locked) _request();
    // a stage that just finished: a short celebration of the card's picture
    if (widget.stagesDone > old.stagesDone && old.id == widget.id) _pop.forward(from: 0);
  }

  void _request() {
    _art.ensureManifest();
    _art.load(widget.id, _k);
  }

  void _onArt() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _art.revision.removeListener(_onArt);
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = _art.peek(widget.id, _k);
    final ext = _art.extent(widget.id);
    final w = widget.width, h = widget.height;
    final bar = widget.progress;
    final barH = bar == null ? 0.0 : 7.0;
    final Widget art;
    if (e == null || ext == null) {
      art = Center(
        child: LandmarkEmblem(id: widget.id, halo: widget.halo, stagesDone: widget.stagesDone, stages: widget.stages, building: widget.building, size: math.min(w, h - barH)),
      );
    } else {
      art = AnimatedBuilder(
        animation: _pop,
        builder: (context, _) => CustomPaint(
          size: Size(w, h - barH),
          painter: _SpritePainter(e, ext, widget.halo, glow: widget.stagesDone > 0 && !widget.locked, grey: widget.locked, pop: _pop.value),
        ),
      );
    }
    return SizedBox(
      key: ValueKey('landmark-sprite-${widget.id}'),
      width: w,
      height: h,
      child: Column(children: [
        Expanded(child: art),
        if (bar != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: barH - 2,
                child: LinearProgressIndicator(
                  key: ValueKey('landmark-progress-${widget.id}'),
                  value: bar.clamp(0.0, 1.0),
                  backgroundColor: Pal.inkSoft.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation(Pal.teal),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

const ColorFilter _grey = ColorFilter.matrix(<double>[
  0.33, 0.33, 0.33, 0, 0, //
  0.33, 0.33, 0.33, 0, 0,
  0.33, 0.33, 0.33, 0, 0,
  0, 0, 0, 1, 0,
]);

class _SpritePainter extends CustomPainter {
  _SpritePainter(this.e, this.ext, this.halo, {required this.glow, required this.grey, required this.pop});
  final SpriteEntry e;
  final ({double left, double up, double right, double down}) ext;
  final Color halo;
  final bool glow, grey;
  final double pop;

  @override
  void paint(Canvas canvas, Size size) {
    final uw = ext.left + ext.right, uh = ext.up + ext.down;
    final k = math.min(size.width / uw, size.height / uh);
    final ax = (size.width - uw * k) / 2 + ext.left * k;
    final ay = (size.height - uh * k) / 2 + ext.up * k;
    if (glow) {
      final c = Offset(ax, ay - e.height * 0.28 * k);
      final r = Rect.fromCenter(center: c, width: size.width * 1.05, height: size.height * 0.95);
      canvas.drawOval(r, Paint()..shader = RadialGradient(colors: [halo.withValues(alpha: 0.38), halo.withValues(alpha: 0)]).createShader(r));
    }
    // celebration: a squash-and-stretch pop and a warm flash that fades
    final s = pop > 0 && pop < 1 ? math.sin(pop * math.pi) : 0.0;
    canvas.save();
    canvas.translate(ax, ay);
    canvas.scale(1 + 0.08 * s * (pop < 0.5 ? 1 : -0.6), 1 - 0.1 * s * (pop < 0.5 ? 1 : -0.7));
    canvas.translate(-ax, -ay);
    final dst = Rect.fromLTWH(ax - e.anchorX * k, ay - e.anchorY * k, e.width * k, e.height * k);
    final p = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true
      ..color = Colors.white.withValues(alpha: grey ? 0.5 : 1);
    if (grey) p.colorFilter = _grey;
    canvas.drawImageRect(e.image, Rect.fromLTWH(0, 0, e.image.width.toDouble(), e.image.height.toDouble()), dst, p);
    canvas.restore();
    if (s > 0) {
      final r = Rect.fromCenter(center: Offset(ax, ay - e.height * 0.3 * k), width: size.width * 1.1, height: size.height);
      canvas.drawOval(
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [const Color(0xFFFFD27A).withValues(alpha: 0.5 * s), const Color(0x00FFD27A)]).createShader(r),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpritePainter old) => old.e != e || old.ext != ext || old.halo != halo || old.glow != glow || old.grey != grey || old.pop != pop;
}
