import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import 'texts.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'design.dart';
import 'feel.dart';
import 'ledger_dialog.dart';
import 'widgets.dart';

class DialogShell extends StatelessWidget {
  const DialogShell({super.key, required this.title, required this.child, this.actions = const [], this.header});
  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? header;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            Padding(
              padding: EdgeInsets.only(top: header != null ? 46 : 0),
              child: ChunkyPanel(
                color: Ds.surface,
                radius: Ds.rLg + 2,
                padding: EdgeInsets.fromLTRB(18, header != null ? 52 : 18, 18, 16),
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    // Cairo's Arabic ascenders rise above a tight line box and the scroll view clips at its edge.
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(title,
                          textAlign: TextAlign.center,
                          style: DsText.title.copyWith(fontSize: 22)),
                    ),
                    const SizedBox(height: 6),
                    child,
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        actions[i],
                      ],
                    ],
                  ]),
                ),
              ),
            ),
            if (header != null) Positioned(top: 0, child: header!),
          ]),
        ),
      );
}

Widget dialogBody(String text) => Text(text,
    textAlign: TextAlign.center,
    style: DsText.body.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600));

Widget dialogFull(Widget w) => SizedBox(width: double.infinity, height: 52, child: w);

/// Welcome-back dialog. Returns true when the player tapped the rewarded "double it" button.
enum OfflineAction {
  collect,
  doubleAd,
  gems4x,
}

class OfflineDialog extends StatelessWidget {
  const OfflineDialog({
    super.key,
    required this.amount,
    required this.seconds,
    required this.adAvailable,
    this.gemsAvailable = false,
    this.gemsCost = 40,
  });
  final double amount;
  final int seconds;
  final bool adAvailable;
  final bool gemsAvailable;
  final int gemsCost;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DialogShell(
      title: l.offlineTitle,
      header: const AtlasImage('ui_cash', size: 96, fallback: GameIcon.coin),
      child: Column(children: [
        dialogBody(l.offlineBody(fmtNum(amount), fmtDurationL(l, seconds))),
      ]),
      actions: [
        dialogFull(ChunkyButton(
          key: const ValueKey('offline-4x-button'),
          onTap: () => Navigator.pop(context, OfflineAction.gems4x),
          color: gemsAvailable ? Pal.purpleDeep : Ds.disabled,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(l.offline4x),
            const SizedBox(width: 8),
            const GameIconView(GameIcon.gem, size: 16, tint: Color(0xFF38BDF8)),
            const SizedBox(width: 4),
            Text('$gemsCost', style: const TextStyle(fontWeight: FontWeight.w900)),
          ]),
        )),
        if (adAvailable)
          dialogFull(ChunkyButton(
            key: const ValueKey('offline-double-button'),
            onTap: () => Navigator.pop(context, OfflineAction.doubleAd),
            color: Ds.gift,
            // the reward is written before the ad: exactly what is added
            child: giftContent(l.offlineDoubleReward(fmtNum(amount))),
          )),
        dialogFull(ChunkyButton(
          key: const ValueKey('offline-collect-button'),
          onTap: () => Navigator.pop(context, OfflineAction.collect),
          color: Ds.primary,
          child: Text(l.offlineCollect),
        )),
      ],
    );
  }
}

/// Seven-day reward calendar. Pops with true when claimed.
class DailyDialog extends StatelessWidget {
  const DailyDialog({super.key, required this.engine, required this.now, this.claimed = false});
  final GameEngine engine;
  final DateTime now;

  /// Today's reward was already collected: the same ladder, tomorrow highlighted, no claim button.
  final bool claimed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final days = engine.cfg.dailyMinutes.length;
    final today = claimed ? (engine.s.dailyDay + 1) % days : engine.dailyDayToClaim(now);
    return DialogShell(
      title: l.dailyTitle,
      header: const AtlasImage('ui_gift', size: 96, fallback: GameIcon.gift),
      child: Column(children: [
        LayoutBuilder(builder: (context, c) {
          final w = (c.maxWidth - 3 * 6) / 4;
          return Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
            for (var d = 0; d < days; d++)
              Container(
                width: w,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: d == today ? const Color(0xFFFFF0C2) : (d < today ? const Color(0xFFDDF3E4) : Colors.white),
                  borderRadius: BorderRadius.circular(Ds.rMd - 4),
                  border: Border.all(color: d == today ? Pal.gold : Ds.hairline, width: d == today ? 2.4 : 1),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l.dailyDay(d + 1),
                        style: DsText.label.copyWith(fontSize: 12)),
                  ),
                  const SizedBox(height: 2),
                  d < today
                      ? const GameIconView(GameIcon.check, size: 24, tint: Ds.money)
                      : const GameIconView(GameIcon.coin, size: 24),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(fmtNum(engine.eco.dailyReward(engine.s, d)),
                        style: DsText.number.copyWith(fontSize: 12)),
                  ),
                ]),
              ),
          ]);
        }),
        const SizedBox(height: 10),
        dialogBody(claimed ? (engine.s.dailyDay < 0 ? l.dailyFirstTomorrow : l.dailyClaimedToday) : l.dailyTomorrow),
      ]),
      actions: [
        if (claimed)
          dialogFull(ChunkyButton(onTap: () => Navigator.pop(context, false), child: Text(l.close)))
        else
          dialogFull(ChunkyButton(
            onTap: () => Navigator.pop(context, true),
            color: Ds.primary,
            child: Text('${l.dailyClaim} ${fmtNum(engine.dailyRewardAmount(now))}'),
          )),
      ],
    );
  }
}

/// Pre-screen for the rewarded interstitial: clear message, equally visible "No thanks".
class AdPromptDialog extends StatelessWidget {
  const AdPromptDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DialogShell(
      title: l.promptTitle,
      header: const AtlasImage('ui_star', size: 92, fallback: GameIcon.speed),
      child: dialogBody(l.promptBody),
      actions: [
        dialogFull(ChunkyButton(
          onTap: () => Navigator.pop(context, true),
          color: Ds.gift,
          child: giftContent(l.promptWatch),
        )),
        dialogFull(ChunkyButton(
          onTap: () => Navigator.pop(context, false),
          color: Ds.textSecondary,
          child: Text(l.promptNo),
        )),
      ],
    );
  }
}

/// Stage / game completion celebration with falling confetti.
class StageDialog extends StatefulWidget {
  const StageDialog({super.key, required this.stage, required this.last, this.nextName});
  final int stage;
  final bool last;

  /// Localized name of the next map (null on the last stage).
  final String? nextName;

  @override
  State<StageDialog> createState() => _StageDialogState();
}

class _StageDialogState extends State<StageDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..forward();

  @override
  void initState() {
    super.initState();
    Haptics.reward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final calm = reduceMotionOf(context);
    // The celebration plays once (2.4 s, never blocks: a tap anywhere outside the card or on the button closes it).
    return Stack(alignment: Alignment.center, children: [
      if (!calm)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => _c.isCompleted ? const SizedBox.shrink() : CustomPaint(key: const ValueKey('stage-confetti'), painter: _ConfettiPainter(_c.value)),
            ),
          ),
        ),
      _CardPop(calm: calm, child: DialogShell(
        title: widget.last ? l.gameCompleteTitle : l.stageCompleteTitle(widget.stage + 1),
        header: const AtlasImage('ui_chest_open', size: 104, fallback: GameIcon.trophy),
        child: Column(children: [
          dialogBody(widget.last ? l.gameCompleteBody : l.stageCompleteNext(widget.nextName ?? '')),
        ]),
        actions: [
          dialogFull(ChunkyButton(onTap: () => Navigator.pop(context), child: Text(l.stageContinue))),
        ],
      )),
    ]);
  }
}

/// The celebration card drops in with a small overshoot (one shot; instant with reduce motion).
class _CardPop extends StatelessWidget {
  const _CardPop({required this.calm, required this.child});
  final bool calm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (calm) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static const _colors = [Pal.gold, Pal.teal, Pal.orange, Pal.danger, Pal.adBadge, Pal.leaf];

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(11);
    for (var i = 0; i < 70; i++) {
      final x = rng.nextDouble() * size.width;
      final speed = 0.5 + rng.nextDouble() * 0.9;
      final phase = rng.nextDouble();
      final y = ((t * speed + phase) % 1.0) * (size.height + 40) - 20;
      final w = 6 + rng.nextDouble() * 6;
      final rot = (t * 6 + i) * (0.5 + rng.nextDouble());
      canvas.save();
      canvas.translate(x + math.sin(t * 6 + i) * 12, y);
      canvas.rotate(rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.55),
        Paint()..color = _colors[i % _colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

/// Language, sound, share and privacy options. [onShare] shares a picture of the city (null = no share button).
class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key, required this.app, this.onShare});
  final AppController app;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final current = app.engine.s.localeCode;
        final langs = <(String, String)>[
          ('', l.languageAuto),
          ('ar', l.languageNameAr),
          ('tr', l.languageNameTr),
          ('en', l.languageNameEn),
        ];
        return DialogShell(
          title: l.settingsTitle,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.language, style: DsText.label),
            const SizedBox(height: Ds.s6),
            Wrap(spacing: Ds.s6, runSpacing: Ds.s6, children: [
              for (final (code, name) in langs) DsChoiceChip(label: name, selected: current == code, onTap: () => app.setLocale(code)),
            ]),
            const SizedBox(height: Ds.s8),
            DsSwitchRow(label: l.sound, icon: app.engine.s.soundOn ? GameIcon.soundOn : GameIcon.soundOff, value: app.engine.s.soundOn, onChanged: app.setSound),
            StatefulBuilder(
              builder: (context, setHaptic) => DsSwitchRow(
                key: const ValueKey('settings-haptics'),
                label: l.hapticsLabel,
                icon: GameIcon.speed,
                value: Haptics.enabled,
                onChanged: (on) {
                  Haptics.setEnabled(on);
                  setHaptic(() {});
                },
              ),
            ),
            DsSwitchRow(key: const ValueKey('settings-music'), label: l.music, icon: GameIcon.soundOn, value: app.engine.s.musicOn, onChanged: app.setMusic),
            const SizedBox(height: Ds.s8),
            if (onShare != null) ...[
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                height: Ds.touch,
                child: ChunkyButton(
                  key: const ValueKey('settings-share'),
                  onTap: onShare,
                  color: Ds.secondary,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const GameIconView(GameIcon.share, size: 26, tint: Colors.white),
                    const SizedBox(width: 8),
                    Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.shareButtonTooltip))),
                  ]),
                ),
              ),
              const SizedBox(height: Ds.s4),
            ],
            if (app.ads.privacyOptionsRequired)
              dialogFull(OutlinedButton(
                onPressed: app.ads.showPrivacyOptions,
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(l.privacyOptions),
              )),
            Center(
              child: GestureDetector(
                onLongPress: () {
                  if (const bool.fromEnvironment('DEBUG_LEDGER', defaultValue: false)) {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => EconomyLedgerDialog(ledger: app.engine.ledger),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: Text(
                    'v1.0.16 (116)',
                    style: DsText.label.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

          ]),
          actions: [dialogFull(ChunkyButton(onTap: () => Navigator.pop(context), color: Ds.surfaceRaised, child: Text(l.close, style: const TextStyle(color: Ds.textPrimary))))],
        );
      },
    );
  }
}

/// Intro card of the event-break rewarded interstitial (plan 8.2, required by the AdMob policy of this format): the
/// reward as an exact number, a countdown after which the ad starts by itself (the dialog pops `true`), and one small
/// secondary "skip" (pops `false`: no reward, no penalty). Android back also skips. The countdown is an animation, so
/// nothing keeps running once the card is gone.
class AdBreakIntroDialog extends StatefulWidget {
  const AdBreakIntroDialog({super.key, required this.amount, this.countdownSec = 5});

  /// The reward, already formatted (the same number the engine pays when the ad is earned).
  final String amount;
  final int countdownSec;

  @override
  State<AdBreakIntroDialog> createState() => _AdBreakIntroDialogState();
}

class _AdBreakIntroDialogState extends State<AdBreakIntroDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(seconds: widget.countdownSec))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) Navigator.of(context).pop(true);
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DialogShell(
      key: const ValueKey('ad-break-intro'),
      title: l.adBreakHeadline(fmtPlus(widget.amount)),
      header: const AtlasImage('ui_cash', size: 88, fallback: GameIcon.coin),
      actions: [
        Center(
          child: TextButton(
            key: const ValueKey('ad-break-skip'),
            style: TextButton.styleFrom(minimumSize: const Size(88, 48), foregroundColor: Ds.textSecondary),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.adBreakSkip, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final left = math.max(1, (widget.countdownSec * (1 - _c.value)).ceil());
          return Column(mainAxisSize: MainAxisSize.min, children: [
            dialogBody(l.adBreakStarts(left)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: _c.value, minHeight: 8, color: Ds.primary, backgroundColor: const Color(0x22000000)),
            ),
          ]);
        },
      ),
    );
  }
}
