// Round 9: small life for the speakers' pictures so text is not delivered by a still image. One-shot motion only
// (a nod when a page starts or the picture appears, a bounce and a "..." badge while the line is typed); nothing loops,
// so `pumpAndSettle` ends. Reduce motion: the picture stays still (the badge still shows what is going on).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/palette.dart';
import 'feel.dart';
import 'moments.dart';

/// Wraps a portrait. [talking] is the typewriter controller of the card (while it runs the picture bobs and tilts a
/// little in time with the typing and a "..." badge shows); [cue] changing (a new page) or the first build gives one nod;
/// [happy] shows a small star badge (the last page: "that is all").
class AvatarLife extends StatefulWidget {
  const AvatarLife({super.key, required this.child, this.talking, this.cue = 0, this.happy = false, this.badge = true});
  final Widget child;
  final AnimationController? talking;
  final int cue;
  final bool happy;
  final bool badge;

  @override
  State<AvatarLife> createState() => _AvatarLifeState();
}

class _AvatarLifeState extends State<AvatarLife> with SingleTickerProviderStateMixin {
  late final AnimationController _nod = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.nodMs));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!reduceMotionOf(context)) _nod.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(AvatarLife old) {
    super.didUpdateWidget(old);
    if (old.cue != widget.cue && !reduceMotionOf(context)) _nod.forward(from: 0);
  }

  @override
  void dispose() {
    _nod.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotionOf(context);
    final c = Moments.cfg;
    final talk = widget.talking;
    return AnimatedBuilder(
      animation: Listenable.merge([_nod, ?talk]),
      child: widget.child,
      builder: (context, child) {
        final talkingNow = talk != null && talk.isAnimating;
        var dy = 0.0, tilt = 0.0, sy = 1.0;
        if (!calm) {
          if (talkingNow) {
            final secs = talk.value * (talk.duration?.inMilliseconds ?? 0) / 1000.0;
            final ph = secs * c.bobPerSecond * 2 * math.pi;
            dy -= c.bobDp * math.sin(ph).abs();
            tilt = math.sin(ph * 0.5) * c.tiltDeg * math.pi / 180;
          }
          if (_nod.isAnimating) {
            final k = math.sin(_nod.value * math.pi);
            dy += 2.5 * k;
            sy = 1 - 0.05 * k;
          }
        }
        final body = Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: tilt, child: Transform.scale(scaleY: sy, alignment: Alignment.bottomCenter, child: child)),
        );
        if (!widget.badge) return body;
        final showDots = talkingNow;
        final showStar = widget.happy && !talkingNow;
        return Stack(clipBehavior: Clip.none, children: [
          body,
          if (showDots || showStar)
            PositionedDirectional(
              top: -6,
              end: -6,
              child: IgnorePointer(
                child: showDots ? _Dots(t: talk.value * (talk.duration?.inMilliseconds ?? 0) / 1000.0) : const _HappyStar(),
              ),
            ),
        ]);
      },
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('avatar-talk'),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Pal.ink, width: 1.5)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 4.5,
              height: 4.5,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Pal.ink.withValues(alpha: 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 9 - i * 1.4))),
              ),
            ),
        ]),
      );
}

class _HappyStar extends StatelessWidget {
  const _HappyStar();

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotionOf(context);
    final star = const Icon(Icons.star_rounded, size: 22, color: Color(0xFFFFB300), shadows: [Shadow(color: Pal.ink, blurRadius: 0, offset: Offset(0, 1.2))]);
    if (calm) return star;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('avatar-happy'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: Moments.cfg.emoteMs),
      builder: (context, v, child) => Transform.scale(scale: Curves.elasticOut.transform(v), child: child),
      child: star,
    );
  }
}
