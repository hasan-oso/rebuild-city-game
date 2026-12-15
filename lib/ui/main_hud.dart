import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/challenges.dart' show DailyChallenge;
import '../game/engine.dart';
import '../game/format.dart';
import '../game/state.dart' show kQuestSlots;
import '../l10n/gen/app_localizations.dart';
import 'ad_coins_button.dart';
import 'challenge_texts.dart';
import 'chunky.dart';
import 'design.dart';
import 'feel.dart';
import 'retention_texts.dart';
import 'bottom_bar.dart' show RedDot;
import 'slots.dart';
import 'texts.dart';
import 'widgets.dart';

/// The main-screen pieces of the slot layout (REWORK_PLAN 4.2): top row, one goal chip, one offer button, bottom bar.
/// Every piece is built to fit the size of its slot (see `slots.dart`), nothing else lives on the main screen.

/// Colour and mouth of the satisfaction face for [sat] (0..100).
Color faceColor(double sat) => sat >= 70
    ? const Color(0xFF5CC85C)
    : (sat >= 40 ? const Color(0xFFF2C230) : const Color(0xFFE5654A));

class _FacePainter extends CustomPainter {
  _FacePainter(this.sat);
  final double sat;
  @override
  void paint(Canvas c, Size s) {
    final r = s.shortestSide / 2;
    final ctr = s.center(Offset.zero);
    c.drawCircle(ctr, r, Paint()..color = faceColor(sat));
    c.drawCircle(
      ctr,
      r - 1.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = Pal.ink,
    );
    final eye = Paint()..color = Pal.ink;
    c.drawCircle(ctr.translate(-r * 0.36, -r * 0.2), r * 0.1, eye);
    c.drawCircle(ctr.translate(r * 0.36, -r * 0.2), r * 0.1, eye);
    // mouth: smile for happy, line for so-so, frown for unhappy
    final bend = sat >= 70 ? 0.34 : (sat >= 40 ? 0.0 : -0.3);
    final p = Path()
      ..moveTo(ctr.dx - r * 0.42, ctr.dy + r * 0.34)
      ..quadraticBezierTo(
        ctr.dx,
        ctr.dy + r * (0.34 + bend),
        ctr.dx + r * 0.42,
        ctr.dy + r * 0.34,
      );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = Pal.ink,
    );
  }

  @override
  bool shouldRepaint(_FacePainter o) => o.sat.round() != sat.round();
}

/// Top row (<= 56 dp): coins, gems, the satisfaction face (opens the city) and settings.
class MainTopRow extends StatelessWidget {
  const MainTopRow({
    super.key,
    required this.engine,
    required this.onFace,
    required this.onSettings,
  });
  final GameEngine engine;
  final VoidCallback onFace;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final s = engine.s;
        return Row(
          children: [
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsetsDirectional.only(start: 6, end: 10),
                decoration: BoxDecoration(
                  color: Pal.ink.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    const GameIconView(GameIcon.coin, size: 28),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AnimatedCount(
                          key: const ValueKey('hud-coins-count'),
                          value: s.coins,
                          builder: (context, v, _) =>
                              OutlinedText(fmtNum(v), size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Pal.ink.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GameIconView(
                    GameIcon.gem,
                    size: 24,
                    tint: Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 4),
                  AnimatedCount(
                    value: s.gems.toDouble(),
                    minFraction: 0,
                    builder: (context, v, tint) => Text(
                      fmtNum(v.round()),
                      key: const ValueKey('hud-gems-count'),
                      style: DsText.number.copyWith(
                        fontSize: 17,
                        color: Color.alphaBlend(tint ?? Colors.transparent, Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (engine.hasCity)
              Tooltip(
                message: l.faceTooltip,
                child: GestureDetector(
                  key: const ValueKey('hud-face'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onFace,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: DeltaFlash(
                      key: const ValueKey('hud-face-flash'),
                      value: s.city.sat,
                      child: Center(
                        child: CustomPaint(
                          size: const Size(40, 40),
                          painter: _FacePainter(s.city.sat),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (engine.hasCity) const SizedBox(width: 2),
            ChunkyButton(
              key: const ValueKey('hud-settings'),
              onTap: onSettings,
              tooltip: l.settingsTooltip,
              color: Ds.secondary,
              radius: 23,
              width: 48,
              height: 48,
              padding: EdgeInsets.zero,
              child: const GameIconView(
                GameIcon.settings,
                size: 26,
                tint: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The single goal chip (<= 44 dp tall, 48 dp to touch): shows one goal and its progress. A tap moves the camera to
/// what the goal is about; a swipe shows the next goal; a finished goal opens the small claim popup.
class GoalChip extends StatefulWidget {
  const GoalChip({
    super.key,
    required this.engine,
    required this.onFocus,
    required this.onClaim,
    this.onChallenge,
    this.onVisitor,
  });
  final GameEngine engine;
  final void Function(int slot) onFocus;
  final void Function(int slot) onClaim;

  /// A city visitor is waiting (R8): the chip carries it as one more entry, a tap opens the hub on the Overview tab.
  final VoidCallback? onVisitor;

  /// A daily challenge entry was tapped (R6): the home screen opens the City hub on its challenges tab.
  final VoidCallback? onChallenge;

  @override
  State<GoalChip> createState() => _GoalChipState();
}

/// Entry code of the visitor in the goal chip's list (quest slots are 0..2, challenges are negative).
const int _kVisitorEntry = 1000;

class _GoalChipState extends State<GoalChip> {
  int _pick = 0;

  /// Entries that hold a goal right now, finished ones first (they wait for a claim). A quest slot is its index (0..2);
  /// an unclaimed daily challenge `i` is `-(i + 1)` (R6: the chip carries the challenges, no extra button).
  List<int> _goals() {
    final e = widget.engine;
    final open = [
      for (var i = 0; i < kQuestSlots; i++)
        if (e.questView(i) != null) i,
    ];
    final ch = [
      if (widget.onChallenge != null && e.challengesEnabled && !e.guideActive)
        for (var i = 0; i < e.dailyChallenges.length; i++)
          if (!e.dailyChallenges[i].claimed) -(i + 1),
    ];
    bool chDone(int k) => e.dailyChallenges[-k - 1].done;
    final visitor = widget.onVisitor != null && !e.guideActive && e.visitorWaiting != null;
    final all = [
      ...open.where((i) => e.questView(i)!.done),
      ...ch.where(chDone),
      if (visitor) _kVisitorEntry,
      ...open.where((i) => !e.questView(i)!.done),
      ...ch.where((k) => !chDone(k)),
    ];
    return all;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = widget.engine;
    return ListenableBuilder(
      listenable: e,
      builder: (context, _) {
        final goals = _goals();
        if (goals.isEmpty) {
          return _chip(
            context,
            icon: GameIcon.lock,
            title: e.s.gameCompleted
                ? l.questsAllDone
                : (e.finalQuestLocked ? l.questFinalLocked : l.questsAllDone),
            trailing: '',
            progress: 0,
            done: false,
            dots: 0,
            at: 0,
            onTap: null,
          );
        }
        final at = _pick % goals.length;
        final slot = goals[at];
        if (slot == _kVisitorEntry) {
          return _visitorChip(context, l, goals.length, at, (d) => setState(() {
                _pick = (at + d + goals.length) % goals.length;
              }));
        }
        if (slot < 0) {
          final c = e.dailyChallenges[-slot - 1];
          return _challengeChip(context, l, c, goals.length, at, (d) => setState(() {
                _pick = (at + d + goals.length) % goals.length;
              }));
        }
        final v = e.questView(slot)!;
        final label = v.def.isFinal
            ? '${v.progress.floor()}/${v.target.floor()}'
            : '${fmtNum(v.progress.clamp(0, v.target))}/${fmtNum(v.target)}';
        return OverflowBox(
          minHeight: 48,
          maxHeight: 48,
          child: GestureDetector(
            key: const ValueKey('goal-chip'),
            behavior: HitTestBehavior.opaque,
            onTap: () => v.done ? widget.onClaim(slot) : widget.onFocus(slot),
            onHorizontalDragEnd: goals.length < 2
                ? null
                : (d) => setState(() {
                    final dir = (d.primaryVelocity ?? 0) < 0 ? 1 : -1;
                    _pick = (at + dir + goals.length) % goals.length;
                  }),
            child: Center(
              child: _chip(
                context,
                icon: questIcon(v.def.type),
                title: questTitle(l, e.cfg, v.def, e.stage),
                trailing: v.done ? l.claimAmount(fmtNum(v.reward)) : label,
                progress: (v.progress / v.target).clamp(0.0, 1.0),
                done: v.done,
                dots: goals.length,
                at: at,
                onTap: () {},
              ),
            ),
          ),
        );
      },
    );
  }

  /// The visitor waiting in the city as a goal-chip entry: who, and how many seconds are left. Non-blocking: a tap opens the hub.
  Widget _visitorChip(BuildContext context, AppLocalizations l, int total, int at, void Function(int dir) swipe) {
    final e = widget.engine;
    final w = e.visitorWaiting;
    return OverflowBox(
      minHeight: 48,
      maxHeight: 48,
      child: GestureDetector(
        key: const ValueKey('goal-chip'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onVisitor,
        onHorizontalDragEnd: total < 2 ? null : (d) => swipe((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
        child: Center(
          child: _chip(
            context,
            icon: GameIcon.gift,
            title: l.visitorChip(w == null ? '' : visitorName(l, w.kindId)),
            trailing: l.visitorSecs(e.visitorSecondsLeft),
            progress: 0,
            done: true,
            dots: total,
            at: at,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  Widget _challengeChip(BuildContext context, AppLocalizations l, DailyChallenge c, int total, int at, void Function(int dir) swipe) {
    final text = l.challengeChip(dailyChallengeText(l, c.templateId, c.target));
    return OverflowBox(
      minHeight: 48,
      maxHeight: 48,
      child: GestureDetector(
        key: const ValueKey('goal-chip'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onChallenge,
        onHorizontalDragEnd: total < 2 ? null : (d) => swipe((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
        child: Center(
          child: _chip(
            context,
            icon: GameIcon.star,
            title: text,
            trailing: c.done ? l.challengeClaim : l.challengeProgress(fmtNum(c.progress.clamp(0, c.target)), fmtNum(c.target)),
            progress: (c.progress / c.target).clamp(0.0, 1.0),
            done: c.done,
            dots: total,
            at: at,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required GameIcon icon,
    required String title,
    required String trailing,
    required double progress,
    required bool done,
    required int dots,
    required int at,
    required VoidCallback? onTap,
  }) {
    // 44 dp visible chip inside the 48 dp touch box of the caller
    return Container(
      height: SlotSpec44.h,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 8, 2),
      decoration: BoxDecoration(
        color: done ? const Color(0xFFE3F6E6) : Ds.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: done ? Ds.money : Ds.outline, width: Ds.strokeThick),
        boxShadow: Ds.shadowCard,
      ),
      child: Stack(
        children: [
          Row(
            children: [
              GameIconView(icon, size: 22, tint: Pal.ink),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ds.textPrimary,
                    height: 1.05,
                  ),
                ),
              ),
              if (trailing.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  trailing,
                  maxLines: 1,
                  style: DsText.number.copyWith(
                    fontSize: 12.5,
                    color: done ? Ds.money : Ds.textSecondary,
                  ),
                ),
              ],
              if (dots > 4) ...[
                // many entries (quests and daily challenges): a position counter instead of a column of dots
                const SizedBox(width: 6),
                Text('${at + 1}/$dots', maxLines: 1, style: DsText.label.copyWith(fontSize: 12)),
              ] else if (dots > 1) ...[
                const SizedBox(width: 6),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < dots; i++)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(vertical: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == at
                              ? Pal.ink
                              : Pal.ink.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          if (!done && progress > 0)
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Ds.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Goal chip height (the plan's 44 dp), kept next to the chip so the slot and the chip cannot drift apart.
abstract final class SlotSpec44 {
  static const double h = 44;
}

/// What the single offer button does right now.
enum OfferKind { goldTriple, emergencyHelp, boost, freeCoins }

/// The one contextual ad offer of the main screen (48 dp, fixed place). Priority: tripling a gold coin, extra emergency
/// crew, x2 income, free coins. Hidden when no ad can run. At most one is ever shown.
class OfferButton extends StatelessWidget {
  const OfferButton({
    super.key,
    required this.engine,
    required this.ads,
    required this.goldActive,
    required this.emergencyHelp,
    required this.onGold,
    required this.onEmergency,
    required this.onBoost,
    required this.freeCoinsRun,
    this.onFreeCoinsClaimed,
  });
  final GameEngine engine;
  final AdService ads;
  final bool goldActive;
  final bool emergencyHelp;
  final VoidCallback onGold;
  final VoidCallback onEmergency;
  final VoidCallback onBoost;
  final AdCoinsRunAd freeCoinsRun;
  final AdCoinsClaimedCallback? onFreeCoinsClaimed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([engine, ads]),
      builder: (context, _) {
        final kind = pick();
        if (kind == null) return const SizedBox.shrink();
        if (kind == OfferKind.freeCoins) {
          return AdCoinsChip(
            engine: engine,
            ads: ads,
            runAd: freeCoinsRun,
            onClaimed: onFreeCoinsClaimed,
            size: 48,
          );
        }
        final (label, tip, cb) = switch (kind) {
          OfferKind.goldTriple => (l.adTriple, l.goldAdTooltip, onGold),
          OfferKind.emergencyHelp => (
            l.disaster_help_ad,
            l.disaster_help_ad,
            onEmergency,
          ),
          _ => (
            l.adDouble(fmtMult(engine.boostOfferMult)),
            l.boostTooltip(fmtMult(engine.boostOfferMult), '${engine.boostOfferMinutes}'),
            onBoost,
          ),
        };
        return SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ChunkyButton(
                key: ValueKey('offer-${kind.name}'),
                onTap: cb,
                tooltip: tip,
                color: Ds.gift,
                radius: 24,
                width: 48,
                height: 48,
                padding: EdgeInsets.zero,
                child: kind == OfferKind.emergencyHelp
                    ? const GameIconView(
                        GameIcon.shield,
                        size: 26,
                        tint: Ds.textPrimary,
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: DsText.number.copyWith(fontSize: 18, fontWeight: FontWeight.w900))),
                      ),
              ),
              const PositionedDirectional(
                bottom: -6,
                end: -6,
                child: AdBadge(),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The offer that is shown now, or null.
  OfferKind? pick() {
    bool ok(RewardedKind k) => ads.rewardedStatusFor(k) == RewardedStatus.ready;
    if (goldActive && ok(RewardedKind.goldMultiply)) {
      return OfferKind.goldTriple;
    }
    if (emergencyHelp && ok(RewardedKind.emergencyHelp)) {
      return OfferKind.emergencyHelp;
    }
    if (engine.s.boostLeft <= 0 && ok(RewardedKind.incomeBoost)) {
      return OfferKind.boost;
    }
    if (ok(RewardedKind.freeCoins)) {
      return OfferKind.freeCoins;
    }
    return null;
  }
}

/// The four buttons of the bottom bar: build, city, council, shop. At most one red dot (the most important alert).
class MainBottomBar extends StatelessWidget {
  const MainBottomBar({
    super.key,
    required this.engine,
    required this.secondTick,
    required this.dailyAvailable,
    required this.onBuild,
    required this.onCity,
    required this.onCouncil,
    required this.onShop,
  });
  final GameEngine engine;
  final Listenable secondTick;
  final bool Function() dailyAvailable;
  final VoidCallback onBuild, onCity, onCouncil, onShop;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([engine, secondTick]),
      builder: (context, _) {
        // the single red dot goes to the most urgent of: city problems, something to build, an upgrade, the shop
        final alert = engine.cityAlerts > 0
            ? 1
            : engine.hasBuildAlert
            ? 0
            : (engine.hasCouncilPurchase ||
                  engine.hasAffordableBuildingUpgrade)
            ? 2
            : (!engine.guideActive && engine.challengesClaimable > 0)
            ? 1
            : (!engine.guideActive && engine.retentionAlert(DateTime.now()))
            ? 1
            : (dailyAvailable() || engine.hasShopBadge)
            ? 3
            : -1;
        Widget btn(
          int i,
          Key k,
          GameIcon icon,
          String label,
          VoidCallback tap,
        ) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ChunkyButton(
                  key: k,
                  onTap: tap,
                  color: Ds.night,
                  height: SlotSpec.bottomHeight,
                  width: double.infinity,
                  radius: Ds.rMd,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GameIconView(icon, size: 24, tint: Colors.white),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (alert == i)
                  PositionedDirectional(top: -2, end: 4, child: const RedDot()),
              ],
            ),
          ),
        );
        return Row(
          children: [
            btn(
              0,
              const ValueKey('build-button'),
              GameIcon.build,
              l.barBuild,
              onBuild,
            ),
            btn(
              1,
              const ValueKey('city-button'),
              GameIcon.hall,
              l.barCity,
              onCity,
            ),
            // the council and the shop open when the guided start is over (plan 4.5)
            if (!engine.guideActive) ...[
              btn(
                2,
                const ValueKey('council-button'),
                GameIcon.upgrade,
                l.barCouncil,
                onCouncil,
              ),
              btn(
                3,
                const ValueKey('shop-button'),
                GameIcon.gift,
                l.barShop,
                onShop,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Small popup for a finished goal: claim the reward, or double it after an ad (the choice is written on the button).
/// Pops 1 (claim), 2 (double) or null (closed).
class GoalClaimDialog extends StatelessWidget {
  const GoalClaimDialog({
    super.key,
    required this.reward,
    required this.canDouble,
  });
  final double reward;
  final bool canDouble;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: ChunkyPanel(
          color: Ds.surface,
          radius: Ds.rLg + 2,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.goalDoneTitle,
                textAlign: TextAlign.center,
                style: DsText.title,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GameIconView(GameIcon.coin, size: 34),
                  const SizedBox(width: 8),
                  OutlinedText(fmtNum(reward), size: 28, color: Pal.gold),
                ],
              ),
              const SizedBox(height: 14),
              ChunkyButton(
                key: const ValueKey('goal-claim'),
                onTap: () => Navigator.pop(context, 1),
                color: Ds.primary,
                height: 52,
                width: double.infinity,
                child: Text(
                  l.claim,
                  style: DsText.button.copyWith(fontSize: 18),
                ),
              ),
              if (canDouble) ...[
                const SizedBox(height: 10),
                ChunkyButton(
                  key: const ValueKey('goal-double'),
                  onTap: () => Navigator.pop(context, 2),
                  color: Ds.gift,
                  height: 52,
                  width: double.infinity,
                  child: giftContent('${l.goalDoubleAd}  ${fmtNum(reward * 2)}', maxLines: 1, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  l.goalDoubleHint,
                  textAlign: TextAlign.center,
                  style: DsText.label.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
