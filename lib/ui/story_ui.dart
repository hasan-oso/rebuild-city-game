import 'dart:async';

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../audio/sfx.dart';
import '../game/engine.dart';
import '../game/story.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'avatar_life.dart';
import 'chunky.dart';
import 'dialogs.dart';
import 'hud.dart';
import 'moments.dart';
import 'texts.dart';
import 'widgets.dart';

// ---------------------------------------------------------------------------------------
// Speakers

/// Who guides the player on [stage] (0-based): `elder` (village), `teacher` (town), `engineer` (city).
String guideSpeaker(int stage) => const ['elder', 'teacher', 'engineer'][stage.clamp(0, 2)];

/// Atlas key of a speaker's bust. The narrator is the player's own avatar, the Mayor.
String portraitKey(String speaker) => switch (speaker) {
      'elder' => 'portrait_elder',
      'teacher' => 'portrait_teacher',
      'engineer' => 'portrait_engineer',
      'citizen' => 'ic_people',
      _ => 'portrait_mayor',
    };

/// Localized name of a guide, or null for the narrator.
String? speakerName(AppLocalizations l, String speaker) => switch (speaker) {
      'elder' => l.speakerElder,
      'teacher' => l.speakerTeacher,
      'engineer' => l.speakerEngineer,
      _ => null,
    };

Color speakerColor(String speaker) => switch (speaker) {
      'elder' => const Color(0xFFF08A24),
      'teacher' => Pal.teal,
      'engineer' => const Color(0xFF3F7FD6),
      'citizen' => const Color(0xFFE08A4B),
      _ => const Color(0xFF7E57C2),
    };

/// Stage (0-based) a story beat belongs to: stage-bound beats use their own stage, the others
/// (narrator moments) belong to the stage of the last stage-bound beat before them in the file.
List<int> storyStages(List<StoryBeat> beats) {
  var cur = 0;
  final out = <int>[];
  for (final b in beats) {
    if (b.when.isStageBound) cur = (b.when.stage - 1).clamp(0, 2);
    out.add(cur);
  }
  return out;
}

/// Rounded-square picture frame around a speaker's bust.
class PortraitFrame extends StatelessWidget {
  const PortraitFrame({super.key, required this.speaker, this.size = 64, this.locked = false, this.talking, this.cue = 0, this.happy = false, this.lively = false});
  final String speaker;
  final double size;
  final bool locked;

  /// Round 9: [lively] gives the picture a nod when it appears; [talking] (the typewriter controller) a bounce and a
  /// "..." badge while the line is typed; [cue] a nod per page; [happy] a star badge on the last page.
  final bool lively;
  final AnimationController? talking;
  final int cue;
  final bool happy;

  @override
  Widget build(BuildContext context) {
    final frame = _frame();
    if (!lively && talking == null) return frame;
    return AvatarLife(talking: talking, cue: cue, happy: happy, child: frame);
  }

  Widget _frame() {
    final c = locked ? Pal.locked : speakerColor(speaker);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(color: Pal.ink, width: size >= 80 ? 3 : 2.5),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [shade(c, 1.35), shade(c, 0.95)]),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.2),
        child: locked
            ? Center(child: GameIconView(GameIcon.lock, size: size * 0.5, tint: Colors.white))
            : AtlasImage(portraitKey(speaker), size: size - 6, fallback: GameIcon.crown),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------
// Story dialog

/// Shows [beat] as a visual-novel card. Completes with true when the player went through the last page.
Future<bool?> showStoryDialog(BuildContext context, StoryBeat beat) => showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => StoryDialog(beat: beat),
      transitionBuilder: (context, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.14), end: Offset.zero).animate(curved), child: child),
        );
      },
    );

/// The visual-novel card: speaker portrait (start side), name chip, title, typewriter text, page dots and a
/// Next / Continue button. Tap = finish the line, tap again = next page.
class StoryDialog extends StatefulWidget {
  const StoryDialog({super.key, required this.beat});
  final StoryBeat beat;

  /// Milliseconds per character of the typewriter.
  static const int msPerChar = 24;

  @override
  State<StoryDialog> createState() => _StoryDialogState();
}

class _StoryDialogState extends State<StoryDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _type = AnimationController(vsync: this);
  List<String> _pages = const [];
  int _page = 0;
  bool _armed = false;
  bool _started = false;
  Timer? _arm;

  @override
  void initState() {
    super.initState();
    // Ignore the first touches: the player may still be tapping bubbles when the card appears.
    _arm = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _armed = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l = AppLocalizations.of(context);
    _pages = [for (final k in widget.beat.pageKeys) noOrphan(storyText(l, k))];
    if (!_started) {
      _started = true;
      _startPage();
    }
  }

  @override
  void dispose() {
    _arm?.cancel();
    _type.dispose();
    super.dispose();
  }

  void _startPage() {
    SfxPlayer.instance.play(Sfx.page);
    final len = _pages[_page].characters.length;
    final instant = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _type
      ..duration = Duration(milliseconds: (len * StoryDialog.msPerChar).clamp(300, 8000))
      ..value = 0;
    if (instant) {
      _type.value = 1;
    } else {
      _type.forward();
    }
  }

  void _advance() {
    if (!_armed) return;
    if (_page >= _pages.length - 1) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _page++);
    _startPage();
  }

  /// Leaves the beat at once; it counts as read (it joins the chronicle).
  void _skip() {
    if (!_armed) return;
    Navigator.of(context).pop(true);
  }

  void _tapCard() {
    if (!_armed) return;
    if (_type.isAnimating) {
      _type.value = 1;
    } else {
      _advance();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final m = HudMetrics.forHeight(mq.size.height);
    final beat = widget.beat;
    final speaker = beat.speaker;
    final name = speakerName(l, speaker);
    final last = _page >= _pages.length - 1;
    final portrait = m.compact ? 86.0 : 100.0;
    final overhang = portrait * 0.5;
    final bottom = mq.padding.bottom + m.bottomBar + 4 + 8;
    const bodyStyle = TextStyle(fontFamily: 'Cairo', fontSize: 15.5, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.38);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _advance();
      },
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tapCard,
          child: Align(
            alignment: Alignment.bottomCenter,
            // Soft shade only behind the card (never over the HUD): <= 30 % black, fading in from the top.
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x4D000000)]),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 24, 12, bottom),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Padding(
                        padding: EdgeInsets.only(top: overhang),
                        child: Semantics(
                          container: true,
                          child: ChunkyPanel(
                            color: Pal.cream,
                            radius: 22,
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(minHeight: portrait - overhang - 2),
                                child: Row(children: [
                                  SizedBox(width: portrait + 6),
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                      _SpeakerChip(speaker: speaker, name: name),
                                      const SizedBox(height: 3),
                                      Text(storyText(l, beat.titleKey),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15)),
                                    ]),
                                  ),
                                ]),
                              ),
                              const SizedBox(height: 4),
                              // Every page is laid out invisibly so the card never changes height between pages.
                              Stack(children: [
                                for (final t in _pages)
                                  Visibility(
                                    visible: false,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: Text(t, style: bodyStyle),
                                  ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: 0,
                                  child: AnimatedBuilder(
                                    animation: _type,
                                    builder: (context, _) => _Typewriter(text: _pages[_page], t: _type.value, style: bodyStyle),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              Row(children: [
                                _Dots(count: _pages.length, index: _page, color: speakerColor(speaker)),
                                const Spacer(),
                                if (!last)
                                  Semantics(
                                    button: true,
                                    child: InkWell(
                                      key: const ValueKey('story-skip'),
                                      onTap: _skip,
                                      borderRadius: BorderRadius.circular(14),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8),
                                            child: Text(l.storySkip,
                                                maxLines: 1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Pal.inkSoft)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ChunkyButton(
                                  onTap: _advance,
                                  color: last ? Pal.cash : Pal.teal,
                                  height: 52,
                                  width: 132,
                                  radius: 18,
                                  child: Text(last ? l.storyContinue : l.storyNext, style: const TextStyle(fontSize: 17)),
                                ),
                              ]),
                              // one affordance for every card: "tap to continue" once the line is complete (room kept, no jump)
                              SizedBox(
                                height: 18,
                                child: Center(
                                  child: AnimatedBuilder(
                                    animation: _type,
                                    builder: (context, _) => _type.isAnimating ? const SizedBox.shrink() : const TapToContinue(),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      PositionedDirectional(top: 0, start: 8, child: PortraitFrame(speaker: speaker, size: portrait, talking: _type, cue: _page, happy: last)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text revealed up to fraction [t]. The rest is laid out transparently so lines never re-wrap while typing.
class _Typewriter extends StatelessWidget {
  const _Typewriter({required this.text, required this.t, required this.style});
  final String text;
  final double t;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (t >= 1) return Text(text, style: style);
    final chars = text.characters;
    final n = (chars.length * t).floor();
    return Text.rich(TextSpan(style: style, children: [
      TextSpan(text: chars.take(n).toString()),
      TextSpan(text: chars.skip(n).toString(), style: style.copyWith(color: Colors.transparent)),
    ]));
  }
}

class _SpeakerChip extends StatelessWidget {
  const _SpeakerChip({required this.speaker, required this.name});
  final String speaker;
  final String? name;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          constraints: const BoxConstraints(minHeight: 24),
          padding: const EdgeInsetsDirectional.fromSTEB(10, 1, 10, 2),
          decoration: BoxDecoration(
            color: speakerColor(speaker),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Pal.ink, width: 2),
          ),
          child: name == null
              ? const AtlasImage('ui_book', size: 22, fallback: GameIcon.quest)
              : Text(name!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, height: 1.25)),
        ),
      );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.color});
  final int count;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsetsDirectional.only(end: 6),
            width: i == index ? 22 : 10,
            height: 10,
            decoration: BoxDecoration(
              color: i == index ? Pal.gold : Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Pal.ink, width: 2),
            ),
          ),
      ]);
}

// ---------------------------------------------------------------------------------------
// Chronicle

/// The story book: every chapter read so far (tap = read it again), the rest as "???".
class ChronicleDialog extends StatelessWidget {
  const ChronicleDialog({super.key, required this.engine});
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final beats = engine.cfg.story;
    final stages = storyStages(beats);
    final seen = engine.s.storySeen;
    final listH = (mq.size.height - 330).clamp(180.0, 560.0);
    final rows = <Widget>[];
    for (var st = 0; st < 3; st++) {
      final idx = [for (var i = 0; i < beats.length; i++) if (stages[i] == st) i];
      if (idx.isEmpty) continue;
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6),
        child: Row(children: [
          Text(stageName(l, st), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.tealDark)),
          const SizedBox(width: 8),
          const Expanded(child: Divider(height: 2, thickness: 2, color: Pal.curb)),
        ]),
      ));
      for (final i in idx) {
        final b = beats[i];
        final open = seen.contains(b.id);
        rows.add(_ChapterRow(
          beat: b,
          open: open,
          title: open ? storyText(l, b.titleKey) : l.chronicleLocked,
          onTap: open ? () => showStoryDialog(context, b) : null,
        ));
      }
    }
    return DialogShell(
      title: l.chronicleTitle,
      header: const AtlasImage('ui_book', size: 96, fallback: GameIcon.quest),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(color: const Color(0xFFFFF0C2), borderRadius: BorderRadius.circular(12), border: Border.all(color: Pal.gold, width: 2)),
          child: Text(l.chronicleCount(engine.chronicle.length, engine.storyTotal),
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Pal.ink)),
        ),
        const SizedBox(height: 6),
        Text(l.chronicleHint, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Pal.inkSoft)),
        const SizedBox(height: 4),
        SizedBox(
          height: listH,
          child: ListView(padding: EdgeInsets.zero, children: rows),
        ),
      ]),
      actions: [dialogFull(ChunkyButton(onTap: () => Navigator.pop(context), child: Text(l.close)))],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.beat, required this.open, required this.title, required this.onTap});
  final StoryBeat beat;
  final bool open;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Material(
          color: open ? Colors.white : const Color(0xFFEDE6D6),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsetsDirectional.fromSTEB(6, 5, 10, 5),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: open ? Pal.curb : const Color(0xFFD3C9B3), width: 1.5)),
              child: Row(children: [
                PortraitFrame(speaker: beat.speaker, size: 46, locked: !open),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: open ? Pal.ink : Pal.locked, height: 1.15)),
                ),
                if (open) const _PlayBadge(),
              ]),
            ),
          ),
        ),
      );
}

/// Small teal "replay" badge: a circle with a play triangle.
class _PlayBadge extends StatelessWidget {
  const _PlayBadge();

  @override
  Widget build(BuildContext context) => SizedBox(width: 30, height: 30, child: CustomPaint(painter: _PlayPainter()));
}

class _PlayPainter extends CustomPainter {
  const _PlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, size.width / 2 - 1, Paint()..color = Pal.teal);
    canvas.drawCircle(
      c,
      size.width / 2 - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Pal.ink,
    );
    final r = size.width * 0.2;
    final path = Path()
      ..moveTo(c.dx - r * 0.7, c.dy - r * 1.1)
      ..lineTo(c.dx + r * 1.2, c.dy)
      ..lineTo(c.dx - r * 0.7, c.dy + r * 1.1)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _PlayPainter old) => false;
}
