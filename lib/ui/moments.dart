// Round 9: the three celebration levels (docs/r9-moments.md) and the pieces they share.
//   small  - collect / upgrade: a tick and a number that rolls up (<= 300 ms; AnimatedCount in feel.dart)
//   medium - quest done, lot bought, request answered: the stamp banner (milestone_banner.dart), <= 1.2 s, never blocks
//   big    - district unlocked, disaster survived, rank up, landmark, city finished: [BigMomentDialog], one at a time
// Numbers live in assets/config/moments.json ([MomentsConfig]); everything is one-shot (no endless controllers) and
// every effect has a calm path (MediaQuery.disableAnimations): the picture only fades in, numbers show at once.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../audio/sfx.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'feel.dart';

/// Timings of the moments (assets/config/moments.json). [defaults] mirrors the file (a unit test keeps them equal) so
/// a widget that is built before the file is read still behaves.
class MomentsConfig {
  const MomentsConfig({
    this.countMs = 300,
    this.bannerMs = 1200,
    this.stampMs = 340,
    this.stampFrom = 1.7,
    this.ringMs = 420,
    this.entryMs = 420,
    this.skipAfterMs = 1000,
    this.armMs = 350,
    this.raysMs = 2600,
    this.rewardDelayMs = 420,
    this.rewardCountMs = 1100,
    this.starStepMs = 220,
    this.sparks = 6,
    this.queueGapMs = 350,
    this.maxQueued = 4,
    this.fadeMs = 220,
    this.shakeMs = 320,
    this.shakeAmp = 5,
    this.nodMs = 420,
    this.bobDp = 2.2,
    this.tiltDeg = 2.4,
    this.bobPerSecond = 2.6,
    this.emoteMs = 360,
    this.gateBobMs = 1800,
    this.gateBobDp = 5,
    this.gateBobCycles = 3,
    this.gateHoldMs = 600,
    this.hintPulses = 3,
    this.hintCycleMs = 900,
  });

  final int countMs, bannerMs, stampMs, ringMs;
  final double stampFrom;
  final int entryMs, skipAfterMs, armMs, raysMs, rewardDelayMs, rewardCountMs, starStepMs, sparks, queueGapMs, maxQueued, fadeMs;
  final int shakeMs;
  final double shakeAmp;
  final int nodMs;
  final double bobDp, tiltDeg, bobPerSecond;
  final int emoteMs, gateBobMs;
  final double gateBobDp;
  final int gateBobCycles, gateHoldMs, hintPulses, hintCycleMs;

  static const MomentsConfig defaults = MomentsConfig();

  factory MomentsConfig.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(String k) => (j[k] as Map?)?.cast<String, dynamic>() ?? const {};
    final s = m('small'), md = m('medium'), b = m('big'), sh = m('shake'), a = m('avatar'), g = m('gate'), h = m('tapHint');
    const d = MomentsConfig.defaults;
    int i(Map<String, dynamic> x, String k, int fb) => (x[k] as num?)?.toInt() ?? fb;
    double f(Map<String, dynamic> x, String k, double fb) => (x[k] as num?)?.toDouble() ?? fb;
    return MomentsConfig(
      countMs: i(s, 'countMs', d.countMs),
      bannerMs: i(md, 'bannerMs', d.bannerMs),
      stampMs: i(md, 'stampMs', d.stampMs),
      stampFrom: f(md, 'stampFrom', d.stampFrom),
      ringMs: i(md, 'ringMs', d.ringMs),
      entryMs: i(b, 'entryMs', d.entryMs),
      skipAfterMs: i(b, 'skipAfterMs', d.skipAfterMs),
      armMs: i(b, 'armMs', d.armMs),
      raysMs: i(b, 'raysMs', d.raysMs),
      rewardDelayMs: i(b, 'rewardDelayMs', d.rewardDelayMs),
      rewardCountMs: i(b, 'rewardCountMs', d.rewardCountMs),
      starStepMs: i(b, 'starStepMs', d.starStepMs),
      sparks: i(b, 'sparks', d.sparks),
      queueGapMs: i(b, 'queueGapMs', d.queueGapMs),
      maxQueued: i(b, 'maxQueued', d.maxQueued),
      fadeMs: i(b, 'fadeMs', d.fadeMs),
      shakeMs: i(sh, 'ms', d.shakeMs),
      shakeAmp: f(sh, 'amplitude', d.shakeAmp),
      nodMs: i(a, 'nodMs', d.nodMs),
      bobDp: f(a, 'bobDp', d.bobDp),
      tiltDeg: f(a, 'tiltDeg', d.tiltDeg),
      bobPerSecond: f(a, 'bobPerSecond', d.bobPerSecond),
      emoteMs: i(a, 'emoteMs', d.emoteMs),
      gateBobMs: i(g, 'bobMs', d.gateBobMs),
      gateBobDp: f(g, 'bobDp', d.gateBobDp),
      gateBobCycles: i(g, 'bobCycles', d.gateBobCycles),
      gateHoldMs: i(g, 'holdMs', d.gateHoldMs),
      hintPulses: i(h, 'pulses', d.hintPulses),
      hintCycleMs: i(h, 'cycleMs', d.hintCycleMs),
    );
  }
}

/// The loaded [MomentsConfig] (defaults until [load] has read the file).
class Moments {
  Moments._();
  static MomentsConfig cfg = MomentsConfig.defaults;
  static bool _loaded = false;

  static Future<void> load([AssetBundle? bundle]) async {
    if (_loaded) return;
    try {
      final raw = await (bundle ?? rootBundle).loadString('assets/config/moments.json');
      cfg = MomentsConfig.fromJson(json.decode(raw) as Map<String, dynamic>);
      _loaded = true;
    } catch (_) {}
  }
}

// ---------------------------------------------------------------------------------------------------------------------
// Big moments

/// One picture of a moment: an atlas sprite with a painted fallback.
class MomentIcon {
  const MomentIcon(this.key, this.fallback);
  final String key;
  final GameIcon fallback;
}

/// One row of a moment's summary ("Time played ... 2 h 5 min").
class MomentLine {
  const MomentLine(this.label, this.value, {this.icon});
  final String label, value;
  final MomentIcon? icon;
}

enum BigKind { district, landmark, rank, disaster, city, term }

/// What a big moment shows. Presentation only: the reward was already paid by the engine, [reward] is the number that
/// counts up.
class BigMoment {
  const BigMoment({
    required this.id,
    required this.kind,
    required this.title,
    required this.hero,
    this.subtitle,
    this.body,
    this.side = const [],
    this.reward = 0,
    this.stars,
    this.lines = const [],
    this.footer,
    this.accent = Pal.gold,
    this.buttonLabel,
    this.sound = Sfx.fanfare,
    this.heroWidget,
  });

  /// Same id twice in the queue = one moment.
  final String id;
  final BigKind kind;
  final String title;
  final String? subtitle, body, footer, buttonLabel;
  final MomentIcon hero;
  final List<MomentIcon> side;
  final double reward;

  /// 0..3 stars drawn under the picture (a disaster result), null = no star row.
  final int? stars;
  final List<MomentLine> lines;
  final Color accent;
  final Sfx sound;

  /// A ready-made hero (a landmark's own sprite view) instead of the atlas picture [hero].
  final Widget? heroWidget;
}

/// Shows [m] as a dialog: a soft fade, one continue button (a tap elsewhere skips after [MomentsConfig.skipAfterMs]).
Future<void> showBigMoment(BuildContext context, BigMoment m) => showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: const Color(0x8A000000),
      transitionDuration: Duration(milliseconds: Moments.cfg.fadeMs),
      pageBuilder: (_, _, _) => BigMomentDialog(moment: m),
      transitionBuilder: (context, anim, _, child) => FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
    );

/// Big moments wait in line: one at a time, a short gap between two, never more than [MomentsConfig.maxQueued] waiting.
class BigMomentQueue {
  BigMomentQueue({required this.present, this.canPresent});

  /// Shows one moment and completes when the player has closed it.
  final Future<void> Function(BigMoment m) present;

  /// False while something else holds the screen (another dialog is open): the moment waits, without a timer, until
  /// [poke] is called (the owner pokes when a dialog closes). Null = always.
  final bool Function()? canPresent;
  final List<BigMoment> _q = [];
  bool _busy = false;
  bool _disposed = false;

  /// Moments waiting (not the one on screen).
  int get waiting => _q.length;

  /// A moment is on screen.
  bool get busy => _busy;

  void add(BigMoment m) {
    if (_disposed || _q.any((x) => x.id == m.id)) return;
    _q.add(m);
    while (_q.length > Moments.cfg.maxQueued) {
      _q.removeAt(0);
    }
    unawaited(_pump());
  }

  /// Something that held the screen has gone: show the next waiting moment if there is one.
  void poke() => unawaited(_pump());

  Future<void> _pump() async {
    if (_busy) return;
    _busy = true;
    try {
      while (_q.isNotEmpty && !_disposed && (canPresent?.call() ?? true)) {
        final m = _q.removeAt(0);
        try {
          await present(m);
        } catch (_) {}
        if (_q.isNotEmpty && !_disposed) await Future<void>.delayed(Duration(milliseconds: Moments.cfg.queueGapMs));
      }
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    _disposed = true;
    _q.clear();
  }
}

/// The big celebration card: title, a picture built from the game's own sprites (rays, hero, side pictures, sparks),
/// optional stars / summary rows, the reward counting up, and ONE continue button (inert for the first 0.35 s; a tap
/// anywhere else skips after 1 s, so a player who is tapping bubbles does not dismiss it by accident). Tap on the card = finish the
/// count-up at once. No endless animation: one controller, [MomentsConfig.raysMs] long.
class BigMomentDialog extends StatefulWidget {
  const BigMomentDialog({super.key, required this.moment, this.continueKey = const ValueKey('moment-continue')});
  final BigMoment moment;

  /// Key of the continue button (a caller that has its own tests keeps its old key).
  final Key continueKey;

  @override
  State<BigMomentDialog> createState() => _BigMomentDialogState();
}

class _BigMomentDialogState extends State<BigMomentDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.raysMs))..forward();
  bool _fast = false;

  MomentsConfig get cfg => Moments.cfg;

  @override
  void initState() {
    super.initState();
    SfxPlayer.instance.play(widget.moment.sound);
    Haptics.reward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get _ms => _c.value * cfg.raysMs;

  /// The continue button works after [MomentsConfig.armMs] (a player who is still tapping bubbles does not close the card
  /// by accident); a tap anywhere else skips only after [MomentsConfig.skipAfterMs].
  bool get _armed => _ms >= cfg.armMs;
  bool get _skippable => _ms >= cfg.skipAfterMs;

  void _close({bool button = false}) {
    if (button ? _armed : _skippable) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = widget.moment;
    final calm = reduceMotionOf(context);
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 600;
    final heroBox = tight ? 118.0 : 150.0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _close,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: tight ? 8 : 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: GestureDetector(
                    onTap: () {
                      // a tap on the card finishes the count-up; it never closes the card
                      if (!_fast) setState(() => _fast = true);
                    },
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => _card(context, l, m, calm, heroBox),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, AppLocalizations l, BigMoment m, bool calm, double heroBox) {
    final ms = _ms;
    final entry = calm ? 1.0 : Curves.easeOutBack.transform((ms / cfg.entryMs).clamp(0.0, 1.0));
    final fade = (ms / (calm ? cfg.fadeMs : cfg.entryMs * 0.6)).clamp(0.0, 1.0);
    final rewardT = _fast || calm ? 1.0 : ((ms - cfg.rewardDelayMs) / cfg.rewardCountMs).clamp(0.0, 1.0);
    final shownReward = m.reward * Curves.easeOutCubic.transform(rewardT);
    final ready = _armed;
    final btnA = ((ms / 250).clamp(0.0, 1.0));
    return Opacity(
      opacity: fade,
      child: Transform.scale(
        scale: calm ? 1 : 0.86 + 0.14 * entry,
        child: ChunkyPanel(
          color: Pal.cream,
          radius: 28,
          borderColor: m.accent == Pal.gold ? Pal.goldDark : m.accent,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(m.title,
                      key: const ValueKey('moment-title'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15)),
                  const SizedBox(height: 4),
                  SizedBox(height: heroBox, width: double.infinity, child: _picture(m, calm, ms, heroBox)),
                  if (m.stars != null) ...[
                    const SizedBox(height: 2),
                    _starRow(m.stars!, calm, ms),
                  ],
                  if (m.subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(m.subtitle!,
                        key: const ValueKey('moment-subtitle'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Pal.tealDark, height: 1.2)),
                  ],
                  if (m.body != null) ...[
                    const SizedBox(height: 4),
                    Text(noOrphan(m.body!), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.35)),
                  ],
                  if (m.lines.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _lines(m, calm, ms),
                  ],
                  if (m.footer != null) ...[
                    const SizedBox(height: 8),
                    Text(noOrphan(m.footer!), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.3)),
                  ],
                  if (m.reward > 0) ...[
                    const SizedBox(height: 10),
                    _rewardChip(shownReward, ms, calm),
                  ],
                  const SizedBox(height: 10),
                ]),
              ),
            ),
            // the button's room is reserved from the start (the card does not jump when it appears)
            IgnorePointer(
              ignoring: !ready,
              child: Opacity(
                opacity: btnA,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ChunkyButton(
                    key: widget.continueKey,
                    onTap: () => _close(button: true),
                    color: Pal.cash,
                    height: 54,
                    width: double.infinity,
                    child: Text(m.buttonLabel ?? l.stageContinue,
                        maxLines: 1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _picture(BigMoment m, bool calm, double ms, double box) {
    final heroSize = box * 0.72;
    final pop = calm ? 1.0 : Curves.elasticOut.transform(((ms - 120) / 700).clamp(0.0, 1.0));
    final raysA = calm ? 0.0 : (1 - (ms / cfg.raysMs)).clamp(0.0, 1.0) * (ms / 300).clamp(0.0, 1.0);
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      if (!calm)
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              key: const ValueKey('moment-rays'),
              painter: _RaysPainter(m.accent, ms / cfg.raysMs, raysA),
            ),
          ),
        ),
      for (var i = 0; i < math.min(2, m.side.length); i++)
        PositionedDirectional(
          start: i == 0 ? 6 : null,
          end: i == 1 ? 6 : null,
          bottom: 6,
          child: Opacity(
            opacity: calm ? 1 : ((ms - 380 - i * 140) / 240).clamp(0.0, 1.0),
            child: Transform.scale(
              scale: calm ? 1 : 0.7 + 0.3 * Curves.easeOutBack.transform(((ms - 380 - i * 140) / 360).clamp(0.0, 1.0)),
              child: AtlasImage(m.side[i].key, size: box * 0.36, fallback: m.side[i].fallback),
            ),
          ),
        ),
      Transform.scale(
        scale: 0.4 + 0.6 * pop,
        child: m.heroWidget ?? AtlasImage(m.hero.key, size: heroSize, fallback: m.hero.fallback),
      ),
      if (!calm && cfg.sparks > 0)
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(key: const ValueKey('moment-sparks'), painter: _SparksPainter(ms, math.min(cfg.sparks, FxLimits.liveParticles)))),
        ),
    ]);
  }

  Widget _starRow(int stars, bool calm, double ms) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < 3; i++)
        Builder(builder: (context) {
          final on = i < stars;
          final t = calm ? 1.0 : ((ms - 450 - i * cfg.starStepMs) / 300).clamp(0.0, 1.0);
          final s = on ? 0.3 + 0.7 * Curves.elasticOut.transform(t) : 1.0;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Transform.scale(
              scale: s,
              child: Opacity(
                opacity: on ? (calm ? 1 : t.clamp(0.0, 1.0)) : 1,
                child: SizedBox(width: 44, height: 44, child: CustomPaint(painter: _StarPainter(on))),
              ),
            ),
          );
        }),
    ]);
  }

  Widget _lines(BigMoment m, bool calm, double ms) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Pal.curb, width: 2)),
      child: Column(children: [
        for (var i = 0; i < m.lines.length; i++)
          Builder(builder: (context) {
            final a = calm ? 1.0 : ((ms - 500 - i * 120) / 240).clamp(0.0, 1.0);
            final ln = m.lines[i];
            return Opacity(
              opacity: a,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  if (ln.icon != null) ...[AtlasImage(ln.icon!.key, size: 24, fallback: ln.icon!.fallback), const SizedBox(width: 8)],
                  Expanded(child: Text(ln.label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.2))),
                  const SizedBox(width: 8),
                  Text(ln.value, textDirection: valueDirection(ln.value), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.tealDark)),
                ]),
              ),
            );
          }),
      ]),
    );
  }

  Widget _rewardChip(double shown, double ms, bool calm) {
    final done = _fast || calm || ms >= cfg.rewardDelayMs + cfg.rewardCountMs;
    // one pulse when the count lands
    final landed = ms - (cfg.rewardDelayMs + cfg.rewardCountMs);
    final pulse = !calm && landed >= 0 && landed < 300 ? 1 + 0.12 * math.sin(landed / 300 * math.pi) : 1.0;
    return Transform.scale(
      scale: pulse,
      child: Container(
        key: const ValueKey('moment-reward'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0C2),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Pal.gold, width: 3),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const AtlasImage('ui_coin', size: 30, fallback: GameIcon.coin),
          const SizedBox(width: 8),
          Text('+${fmtNum(done ? widget.moment.reward : shown.roundToDouble())}',
              textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Pal.cashDark)),
        ]),
      ),
    );
  }
}


/// A compact one-shot "hero": a picture popping in over slow rays (the header of the term sheet; the same look as the
/// big card's picture, without the card). Calm mode: just the picture.
class MomentHero extends StatelessWidget {
  const MomentHero({super.key, required this.icon, this.size = 96, this.accent = Pal.gold});
  final MomentIcon icon;
  final double size;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotionOf(context);
    final picture = AtlasImage(icon.key, size: size * 0.78, fallback: icon.fallback);
    if (calm) return SizedBox(width: size * 1.5, height: size, child: Center(child: picture));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: Moments.cfg.raysMs),
      builder: (context, t, _) {
        final ms = t * Moments.cfg.raysMs;
        final pop = Curves.elasticOut.transform(((ms - 100) / 700).clamp(0.0, 1.0));
        final a = (1 - t) * (ms / 300).clamp(0.0, 1.0);
        return SizedBox(
          width: size * 1.5,
          height: size,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _RaysPainter(accent, t, a)))),
            Transform.scale(scale: 0.4 + 0.6 * pop, child: picture),
          ]),
        );
      },
    );
  }
}

/// Direction for a summary value: pure numbers ("3/5", "4.82K") stay left-to-right in every language; a value with
/// words in it ("2 س 14 د") follows the reading direction of the screen.
TextDirection? valueDirection(String v) => RegExp(r'^[\x00-\x7F]*$').hasMatch(v) ? TextDirection.ltr : null;

/// Typesetting: the last two words of a text of three or more words are joined by a no-break space, so a line never
/// ends with one lonely word (same number of characters, so the typewriter is unaffected; works for ar / tr / en).
String noOrphan(String text) {
  final t = text.trimRight();
  final i = t.lastIndexOf(' ');
  if (i <= 0 || !t.substring(0, i).contains(' ')) return text;
  return '${t.substring(0, i)}\u00A0${t.substring(i + 1)}';
}

/// The hard cap on particles a celebration may draw (the money budget has the same number).
class FxLimits {
  FxLimits._();
  static const int liveParticles = 12;
}

/// Slow sun-rays behind the hero: fades in, turns a little, fades out (finite).
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color, this.t, this.alpha);
  final Color color;
  final double t, alpha;

  @override
  void paint(Canvas canvas, Size size) {
    if (alpha <= 0.01) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.62;
    const n = 12;
    final rot = t * 0.9;
    final p = Paint()..color = color.withValues(alpha: 0.28 * alpha);
    for (var i = 0; i < n; i++) {
      final a0 = rot + i * 2 * math.pi / n;
      final a1 = a0 + math.pi / n * 0.9;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + math.cos(a0) * r, c.dy + math.sin(a0) * r)
          ..lineTo(c.dx + math.cos(a1) * r, c.dy + math.sin(a1) * r)
          ..close(),
        p,
      );
    }
    canvas.drawCircle(c, size.shortestSide * 0.36, Paint()..color = color.withValues(alpha: 0.22 * alpha));
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => old.t != t || old.alpha != alpha || old.color != color;
}

/// A few four-point glints that fly outward once and fade (<= [FxLimits.liveParticles]).
class _SparksPainter extends CustomPainter {
  _SparksPainter(this.ms, this.count);
  final double ms;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final t = ((ms - 200) / 900).clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count + 0.4;
      final d = size.shortestSide * (0.28 + 0.26 * out) * (i.isEven ? 1 : 0.8);
      final p = c + Offset(math.cos(a) * d, math.sin(a) * d);
      final s = (5 + 4 * math.sin(t * math.pi)) * (i.isEven ? 1 : 0.75);
      final path = Path()
        ..moveTo(p.dx, p.dy - s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s);
      canvas.drawPath(path, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 1 - t));
    }
  }

  @override
  bool shouldRepaint(covariant _SparksPainter old) => old.ms != ms;
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.on);
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2, ri = r * 0.45;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : ri;
      final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = on ? const Color(0xFFFFB300) : const Color(0xFFD9D2C3));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..color = on ? const Color(0xFF8D5A00) : const Color(0xFFB0A89A));
  }

  @override
  bool shouldRepaint(covariant _StarPainter o) => o.on != on;
}

// ---------------------------------------------------------------------------------------------------------------------
// Small shared pieces

/// "Tap to continue": the one affordance every text card uses (story, guide, summaries). Pulses a few times and then
/// rests (finite, so `pumpAndSettle` ends); calm mode shows it still.
class TapToContinue extends StatelessWidget {
  const TapToContinue({super.key, this.color = Pal.inkSoft});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final calm = reduceMotionOf(context);
    final c = Moments.cfg;
    Widget label(double a) => Opacity(
          opacity: a,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 14, height: 14, child: CustomPaint(painter: _ChevronPainter(color))),
            const SizedBox(width: 6),
            Flexible(child: Text(l.tapToContinue, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color))),
          ]),
        );
    if (calm) return label(0.85);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: c.hintPulses * c.hintCycleMs),
      builder: (context, v, _) => label(0.8 + 0.2 * math.cos(v * c.hintPulses * 2 * math.pi) * (1 - v)),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * 0.15, size.height * 0.3)
      ..lineTo(size.width * 0.5, size.height * 0.72)
      ..lineTo(size.width * 0.85, size.height * 0.3);
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color);
  }

  @override
  bool shouldRepaint(covariant _ChevronPainter old) => old.color != color;
}

/// Shakes [child] sideways (gently) each time [trigger] changes. Nothing moves with reduce motion. For a cost the player
/// cannot afford: wrap the counter or the price chip and bump the notifier on the refused tap.
class ShakeBox extends StatefulWidget {
  const ShakeBox({super.key, required this.trigger, required this.child});
  final ValueListenable<int> trigger;
  final Widget child;

  @override
  State<ShakeBox> createState() => _ShakeBoxState();
}

class _ShakeBoxState extends State<ShakeBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: Moments.cfg.shakeMs));

  @override
  void initState() {
    super.initState();
    widget.trigger.addListener(_go);
  }

  @override
  void didUpdateWidget(ShakeBox old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) {
      old.trigger.removeListener(_go);
      widget.trigger.addListener(_go);
    }
  }

  void _go() {
    if (!mounted || reduceMotionOf(context)) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.trigger.removeListener(_go);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => _c.isAnimating
            ? Transform.translate(offset: Offset(math.sin(_c.value * math.pi * 4) * Moments.cfg.shakeAmp * (1 - _c.value), 0), child: child)
            : child!,
      );
}
