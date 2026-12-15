import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'challenge_texts.dart';
import 'chunky.dart';
import 'hub_tab_icons.dart';
import 'hub_widgets.dart';
import 'widgets.dart';

/// Runs a rewarded ad for [kind]; true = the player earned the reward (HomeScreen passes its guarded flow).
typedef RunAd = Future<bool> Function(RewardedKind kind);

/// Daily challenges, streak, the weekly sprint and the decor collection (REWORK_PLAN 3.6), a page of the City hub.
/// A finished challenge can be claimed as it is, or doubled by a rewarded ad the player chooses: the doubled amount is
/// written on the button before anything is watched.
class ChallengesTab extends StatefulWidget {
  const ChallengesTab({super.key, required this.engine, this.ads, this.runAd});
  final GameEngine engine;
  final AdService? ads;
  final RunAd? runAd;

  @override
  State<ChallengesTab> createState() => _ChallengesTabState();
}

class _ChallengesTabState extends State<ChallengesTab> {
  String? _toast;
  bool _busy = false;

  GameEngine get engine => widget.engine;

  bool get _canDouble =>
      widget.ads != null && widget.runAd != null && widget.ads!.rewardedStatusFor(RewardedKind.questDouble) == RewardedStatus.ready;

  void _say(AppLocalizations l, AppliedReward? r) {
    if (r == null) return;
    setState(() => _toast = rewardText(l, r.kind, r.amount, decor: r.decor));
  }

  Future<void> _claim(AppLocalizations l, int i, {required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final ok = await widget.runAd!(RewardedKind.questDouble);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) return; // no reward earned: the challenge stays claimable the normal way
    }
    _say(l, engine.claimDailyChallenge(i, doubled: doubled));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cc = engine.cfg.challengesCfg;
    if (cc == null) return const SizedBox.shrink();
    final daily = engine.dailyChallenges;
    final streakBonus = engine.streakBonusReady;
    // one gentle pulse per page: the first thing waiting to be claimed
    final firstClaim = daily.indexWhere((c) => c.done && !c.claimed);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const HubTabIcon(HubTabGlyph.challenges, size: 30),
        title: l.challengeTitle,
        subtitle: l.hubSubChallenges,
        accent: Pal.danger,
      ),
      if (daily.isEmpty) HubEmpty(icon: const GameIconView(GameIcon.quest, size: 28, tint: Pal.locked), text: l.challengeNone),
      for (var i = 0; i < daily.length; i++) ...[
        _DailyCard(
          key: ValueKey('challenge-daily-$i'),
          engine: engine,
          index: i,
          pulse: i == firstClaim,
          canDouble: _canDouble && !_busy,
          onClaim: () => _claim(l, i, doubled: false),
          onDouble: () => _claim(l, i, doubled: true),
        ),
        const SizedBox(height: 8),
      ],
      HubPanel(
        tone: streakBonus != null ? HubTone.claim : HubTone.gold,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), shape: BoxShape.circle, border: Border.all(color: Pal.gold, width: 2)),
              child: const GameIconView(GameIcon.star, size: 24, tint: Pal.gold),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  l.challengeStreak(engine.s.challenges.streak),
                  key: const ValueKey('challenge-streak'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(l.challengeStreakHint, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.2)),
              ]),
            ),
          ]),
          if (streakBonus != null) ...[
            const SizedBox(height: 10),
            HubPulse(
              active: firstClaim < 0,
              child: HubClaimButton(
                buttonKey: const ValueKey('challenge-streak-claim'),
                height: 52,
                label: l.challengeStreakBonus(rewardText(l, streakBonus.kind, streakBonus.amount, decor: streakBonus.id)),
                onTap: () {
                  final r = engine.claimChallengeStreak();
                  _say(l, r);
                },
              ),
            ),
          ],
        ]),
      ),
      if (_toast != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _toast!,
            key: const ValueKey('challenge-toast'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.cashDark, height: 1.25),
          ),
        ),
      HubLabel(l.challengeWeeklyTitle, icon: const GameIconView(GameIcon.trophy, size: 20, tint: Pal.gold)),
      _SprintCard(engine: engine),
      HubLabel(l.challengeDecorTitle, icon: const GameIconView(GameIcon.gift, size: 20, tint: Pal.danger)),
      _DecorRow(engine: engine),
    ]);
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    super.key,
    required this.engine,
    required this.index,
    required this.pulse,
    required this.canDouble,
    required this.onClaim,
    required this.onDouble,
  });
  final GameEngine engine;
  final int index;
  final bool pulse;
  final bool canDouble;
  final VoidCallback onClaim, onDouble;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = engine.dailyChallenges[index];
    final shown = c.progress.clamp(0, c.target).toDouble();
    final text = dailyChallengeText(l, c.templateId, c.target);
    final reward = engine.previewDailyReward(index)!;
    final doubled = engine.previewDailyReward(index, mult: 2)!;
    final rewardLabel = rewardText(l, reward.kind, reward.amount);
    final ready = c.done && !c.claimed;
    return Semantics(
      container: true,
      label: '$text, $rewardLabel',
      child: HubPanel(
        tone: ready ? HubTone.claim : HubTone.plain,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: c.claimed ? Pal.inkSoft : Pal.ink, height: 1.2)),
            ),
            const SizedBox(width: 8),
            if (c.claimed)
              const GameIconView(GameIcon.check, size: 24, tint: Pal.cashDark)
            else
              Flexible(child: HubTag(rewardLabel, color: Pal.goldDark, icon: GameIcon.gift)),
          ]),
          const SizedBox(height: 8),
          HubBar(value: c.target <= 0 ? 1 : shown / c.target, color: c.done ? Pal.cashDark : Pal.teal, height: 12),
          const SizedBox(height: 4),
          Text(
            c.claimed ? l.challengeClaimed : l.challengeProgress(fmtNum(shown.floor()), fmtNum(c.target)),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.claimed ? Pal.cashDark : Pal.inkSoft),
          ),
          if (ready) ...[
            const SizedBox(height: 8),
            HubPulse(
              active: pulse,
              child: HubClaimButton(buttonKey: ValueKey('challenge-claim-$index'), label: l.challengeClaim, onTap: onClaim),
            ),
            if (canDouble) ...[
              const SizedBox(height: 6),
              HubWatchButton(
                buttonKey: ValueKey('challenge-double-$index'),
                label: l.challengeDoubleAd(rewardText(l, doubled.kind, doubled.amount)),
                onTap: onDouble,
              ),
            ],
          ],
        ]),
      ),
    );
  }
}

class _SprintCard extends StatelessWidget {
  const _SprintCard({required this.engine});
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = engine.sprintView;
    if (v == null) return const SizedBox.shrink();
    final sp = engine.s.sprint;
    final ended = sp != null && !sp.running;
    final progress = sp == null || sp.target <= sp.start ? 0.0 : ((v.current - sp.start) / (sp.target - sp.start)).clamp(0.0, 1.0);
    return KeyedSubtree(
      key: const ValueKey('sprint-card'),
      child: HubPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(
                weeklyChallengeName(l, v.templateId),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(child: HubTag(l.challengeSprintBest(v.bestStars), color: Pal.cashDark)),
          ]),
          const SizedBox(height: 6),
          if (sp == null) ...[
            Text(
              l.challengeSprintIdle(v.limit ~/ 60),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25),
            ),
            const SizedBox(height: 8),
            ChunkyButton(
              key: const ValueKey('sprint-start'),
              height: 52,
              width: double.infinity,
              color: Pal.teal,
              enabled: engine.canStartSprint,
              onTap: engine.canStartSprint ? engine.startSprint : null,
              child: Text(l.challengeSprintStart, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ] else ...[
            Text(
              sprintGoalText(l, sp.metric, sp.target),
              key: const ValueKey('sprint-goal'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
            ),
            const SizedBox(height: 6),
            HubBar(value: ended && sp.won == true ? 1 : progress, height: 12),
            const SizedBox(height: 4),
            if (!ended)
              Text(
                l.challengeSprintTimeLeft(clockText(v.limit - v.elapsed)),
                key: const ValueKey('sprint-time'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft),
              )
            else ...[
              Text(
                sp.won == true ? l.challengeSprintWon(v.stars) : l.challengeSprintLost,
                key: const ValueKey('sprint-result'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: sp.won == true ? Pal.cashDark : Pal.danger),
              ),
              const SizedBox(height: 8),
              ChunkyButton(
                key: const ValueKey('sprint-ok'),
                height: 48,
                width: double.infinity,
                color: Pal.teal,
                onTap: engine.dismissSprint,
                child: Text(l.challengeSprintOk, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
            ],
          ],
        ]),
      ),
    );
  }
}

class _DecorRow extends StatefulWidget {
  const _DecorRow({required this.engine});
  final GameEngine engine;

  @override
  State<_DecorRow> createState() => _DecorRowState();
}

class _DecorRowState extends State<_DecorRow> {
  GameEngine get engine => widget.engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final owned = engine.s.decor.toList()..sort();
    if (owned.isEmpty) {
      return HubEmpty(icon: const GameIconView(GameIcon.gift, size: 28, tint: Pal.locked), text: l.challengeDecorEmpty);
    }
    final each = engine.cfg.challengesCfg?.decorSatisfactionPctEach ?? 0;
    final eachText = each == each.roundToDouble() ? each.toInt().toString() : each.toStringAsFixed(1);
    return HubPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.challengeDecorSpots(engine.s.decorShown.length, engine.decorSpots, eachText),
            key: const ValueKey('decor-spots'),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.25)),
        const SizedBox(height: 2),
        Text(l.challengeDecorHint, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final d in owned)
            InkWell(
              key: ValueKey('decor-$d'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                final ok = engine.toggleDecor(d);
                if (!ok) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.challengeDecorFull)));
                setState(() {});
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: engine.s.decorShown.contains(d) ? kHubGoldBg : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: engine.s.decorShown.contains(d) ? Pal.gold : Pal.curb, width: 1.5),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (engine.s.decorShown.contains(d)) ...[const GameIconView(GameIcon.check, size: 16, tint: Pal.cashDark), const SizedBox(width: 4)],
                    Text(decorName(l, d), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.ink)),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
