import 'dart:async';

import 'package:flutter/material.dart';

import '../ads/ad_flow.dart' show guardAdFuture;
import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../audio/sfx.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'design.dart';
import 'widgets.dart';

/// Runs the rewarded ad (HomeScreen passes its guarded `showRewarded(RewardedKind.freeCoins)` flow); true only
/// when the reward was earned. The button wraps it in `guardAdFuture` itself.
typedef AdCoinsRunAd = Future<bool> Function();

/// Called once after the coins were granted. [from] is the global centre of the tapped button (coins
/// fly from there to the counter), [amount] the coins just granted.
typedef AdCoinsClaimedCallback = void Function(Offset from, double amount);

/// What the free-coins widgets show.
enum AdCoinsPhase {
  /// First-session grace window or ads cannot run at all: nothing is drawn (no rewarded button then).
  hidden,

  /// Ad loaded, no cooldown: tappable.
  ready,

  /// Ad not loaded yet or an ad flow is in progress (disabled look, "Ad loading...").
  loading,
}

/// The one rule behind both widgets. Hiding wins (grace window: no rewarded buttons at all), then an ad flow in progress,
/// then a still-loading ad. There is no cooldown: the next view may follow at once (owner order 2026-12-12).
AdCoinsPhase adCoinsPhase({required RewardedStatus ads, required bool busy}) {
  if (ads == RewardedStatus.grace || ads == RewardedStatus.unavailable) return AdCoinsPhase.hidden;
  if (busy) return AdCoinsPhase.loading;
  return ads == RewardedStatus.ready ? AdCoinsPhase.ready : AdCoinsPhase.loading;
}

/// Snapshot handed to the two looks.
class AdCoinsView {
  const AdCoinsView({required this.phase, required this.amount});
  final AdCoinsPhase phase;
  final double amount;

  bool get enabled => phase == AdCoinsPhase.ready;

  /// Second line of the button and body of the disabled tooltip.
  String status(AppLocalizations l) => switch (phase) {
        AdCoinsPhase.loading => l.adCoinsLoading,
        _ => l.adCoinsLabel,
      };

  String tooltip(AppLocalizations l) => enabled ? l.adCoinsTooltip(fmtNum(amount)) : status(l);
}

/// Compact chunky "watch an ad, get coins" button: video glyph, "+amount" with the coin, "AD" badge,
/// and a short label on its second line. Disabled look while the ad loads; hidden in the first-session grace window or when ads cannot run.
///
/// The widget runs [runAd]; on success it calls `engine.claimAdCoins()` exactly once, plays
/// [Sfx.claim] and reports through [onClaimed] (fly coins, persist). A failed or closed ad grants nothing.
class AdCoinsButton extends StatelessWidget {
  const AdCoinsButton({
    super.key,
    required this.engine,
    required this.ads,
    required this.runAd,
    this.onClaimed,
    this.height = 56,
  });

  final GameEngine engine;
  final AdService ads;
  final AdCoinsRunAd runAd;
  final AdCoinsClaimedCallback? onClaimed;
  final double height;

  @override
  Widget build(BuildContext context) => _AdCoinsHost(
        engine: engine,
        ads: ads,
        runAd: runAd,
        onClaimed: onClaimed,
        builder: (context, view, onTap) {
          final l = AppLocalizations.of(context);
          return Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
            ChunkyButton(
              onTap: onTap,
              enabled: view.enabled,
              tooltip: view.tooltip(l),
              color: Ds.gift,
              height: height,
              radius: Ds.rMd,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  GameIconView(GameIcon.adBadge, size: 30, tint: view.enabled ? Ds.textPrimary : Colors.white),
                  const SizedBox(width: 6),
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _AmountRow(text: l.adCoinsAmount(fmtNum(view.amount)), size: 20, color: view.enabled ? Ds.textPrimary : Colors.white),
                    Text(view.status(l), style: DsText.label.copyWith(fontSize: 12, color: view.enabled ? Ds.textPrimary : Colors.white)),
                  ]),
                ]),
              ),
            ),
            PositionedDirectional(top: -8, end: 8, child: const AdBadge()),
          ]);
        },
      );
}

/// Small round variant for the end of the coin pill: a play glyph with a "+" mark, an "AD" badge and
/// a tooltip (amount, countdown or "loading"). Same logic and states as [AdCoinsButton].
class AdCoinsChip extends StatelessWidget {
  const AdCoinsChip({
    super.key,
    required this.engine,
    required this.ads,
    required this.runAd,
    this.onClaimed,
    this.size = 40,
  });

  final GameEngine engine;
  final AdService ads;
  final AdCoinsRunAd runAd;
  final AdCoinsClaimedCallback? onClaimed;
  final double size;

  @override
  Widget build(BuildContext context) => _AdCoinsHost(
        engine: engine,
        ads: ads,
        runAd: runAd,
        onClaimed: onClaimed,
        builder: (context, view, onTap) {
          final l = AppLocalizations.of(context);
          return SizedBox(
            width: size,
            height: size,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              ChunkyButton(
                onTap: onTap,
                enabled: view.enabled,
                tooltip: view.tooltip(l),
                color: Ds.gift,
                width: size,
                height: size,
                radius: size / 2,
                padding: EdgeInsets.zero,
                child: GameIconView(GameIcon.adBadge, size: size * 0.55, tint: view.enabled ? Ds.textPrimary : Colors.white),
              ),
              PositionedDirectional(
                top: -3,
                end: -3,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Pal.ink, width: 1.5),
                  ),
                  child: const CustomPaint(painter: _PlusPainter()),
                ),
              ),
              PositionedDirectional(bottom: -8, end: -8, child: const AdBadge()),
            ]),
          );
        },
      );
}

/// "+12K" followed by the coin, always laid out left-to-right (the sign must stay in front of the
/// number in Arabic too); the whole row mirrors with the layout around it.
class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.text, required this.size, required this.color});
  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: DsText.number.copyWith(fontSize: size, color: color)),
          const SizedBox(width: 4),
          GameIconView(GameIcon.coin, size: size),
        ]),
      );
}

class _PlusPainter extends CustomPainter {
  const _PlusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Pal.ink
      ..strokeWidth = size.width * 0.17
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    final r = size.width * 0.26;
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), p);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), p);
  }

  @override
  bool shouldRepaint(covariant _PlusPainter old) => false;
}

/// Shared logic of the button and the chip: listens to the engine and the ad service and runs the tap flow.
class _AdCoinsHost extends StatefulWidget {
  const _AdCoinsHost({
    required this.engine,
    required this.ads,
    required this.runAd,
    required this.onClaimed,
    required this.builder,
  });

  final GameEngine engine;
  final AdService ads;
  final AdCoinsRunAd runAd;
  final AdCoinsClaimedCallback? onClaimed;
  final Widget Function(BuildContext context, AdCoinsView view, VoidCallback? onTap) builder;

  @override
  State<_AdCoinsHost> createState() => _AdCoinsHostState();
}

class _AdCoinsHostState extends State<_AdCoinsHost> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.engine.addListener(_changed);
    widget.ads.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant _AdCoinsHost old) {
    super.didUpdateWidget(old);
    if (old.engine != widget.engine) {
      old.engine.removeListener(_changed);
      widget.engine.addListener(_changed);
    }
    if (old.ads != widget.ads) {
      old.ads.removeListener(_changed);
      widget.ads.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.engine.removeListener(_changed);
    widget.ads.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
  }

  AdCoinsView _view() {
    final e = widget.engine;
    return AdCoinsView(
      phase: adCoinsPhase(
        ads: widget.ads.rewardedStatusFor(RewardedKind.freeCoins),
        busy: _busy,
      ),
      amount: e.adCoinsAmount,
    );
  }

  Future<void> _tap() async {
    if (_busy || _view().phase != AdCoinsPhase.ready) return;
    final from = _center();
    setState(() => _busy = true);
    var earned = false;
    try {
      // guardAdFuture: whatever the ad flow does (or never does), the button is released after AdsConfig.adUiGuardSec
      earned = await guardAdFuture(widget.runAd);
    } catch (_) {
      earned = false;
    }
    // The ad was watched: the reward is paid even if this widget left the tree meanwhile.
    if (earned) {
      final amount = widget.engine.claimAdCoins();
      if (amount > 0) {
        SfxPlayer.instance.play(Sfx.claim);
        widget.onClaimed?.call(from, amount);
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Offset _center() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Offset.zero;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    final view = _view();
    if (view.phase == AdCoinsPhase.hidden) return const SizedBox.shrink();
    return widget.builder(context, view, view.enabled ? _tap : null);
  }
}
