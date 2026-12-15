import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../game/mayor_achievements.dart';
import '../l10n/gen/app_localizations.dart';
import 'challenges_tab.dart' show RunAd;
import 'hub_tab_icons.dart';
import 'hub_widgets.dart';
import 'retention_texts.dart';
import 'retention_widgets.dart';
import 'widgets.dart';

const List<Color> _medalColors = [Color(0xFFB87333), Color(0xFFA8B0B8), Color(0xFFFFC107)];

/// Mayor rank and the medals (R8), a tab of the hub: the current rank with its permanent perks and the way to the next
/// one, then every achievement with its three medals, a progress bar and the reward of the next tier. A reached tier is
/// claimed with one tap; silver and gold may be doubled by an optional ad.
class RankTab extends StatefulWidget {
  const RankTab({super.key, required this.engine, this.ads, this.runAd});
  final GameEngine engine;
  final AdService? ads;
  final RunAd? runAd;

  @override
  State<RankTab> createState() => _RankTabState();
}

class _RankTabState extends State<RankTab> {
  String? _toast;
  bool _busy = false;

  GameEngine get engine => widget.engine;

  void _say(AppLocalizations l, List<MayorPaid> claims) {
    if (claims.isEmpty) return;
    final total = claims.fold(const RetPayout(), (a, c) => a + c.paid);
    final lines = <String>[retPaidText(l, coins: total.coins, gems: total.gems, stars: total.stars)];
    final up = claims.where((c) => c.claim.rankUp).lastOrNull;
    if (up != null) {
      final cfg = engine.cfg.mayorCfg!;
      lines.add(l.mayorRankUp(mayorRankName(l, cfg.ranks[up.claim.rankAfter].id)));
    }
    setState(() => _toast = lines.join('\n'));
  }

  Future<void> _claim(AppLocalizations l, String id, {required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final ok = await widget.runAd!(RewardedKind.questDouble);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) return;
    }
    final c = engine.claimMayor(id, adDoubled: doubled);
    if (c != null) _say(l, [c]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cfg = engine.cfg.mayorCfg;
    if (cfg == null) return const SizedBox.shrink();
    final m = engine.s.ret.mayor;
    final rank = m.rankIndex(cfg);
    final claimable = m.claimable(cfg);
    final adsOk = retAdReady(widget.ads, widget.runAd) && !_busy;

    // claimable first, then the ones nearest to their next tier, finished ones last
    double frac(MayorAchievementDef a) {
      final p = m.progress(cfg, a.id);
      final t = p.target;
      return t == null ? 2 : p.value / t;
    }

    final list = [...cfg.achievements]..sort((a, b) {
        final ca = claimable.contains(a.id) ? 0 : 1, cb = claimable.contains(b.id) ? 0 : 1;
        if (ca != cb) return ca.compareTo(cb);
        return (frac(a) >= 2 ? 2.0 : 1 - frac(a)).compareTo(frac(b) >= 2 ? 2.0 : 1 - frac(b));
      });

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const HubTabIcon(HubTabGlyph.rank, size: 30),
        title: l.mayorRankTitle,
        subtitle: l.hubSubRank,
        accent: Pal.gold,
      ),
      _RankCard(engine: engine, cfg: cfg, rank: rank),
      if (claimable.length > 1) ...[
        const SizedBox(height: 8),
        HubPulse(
          child: HubClaimButton(
            buttonKey: const ValueKey('rank-claim-all'),
            label: l.mayorClaimAll,
            onTap: _busy ? null : () => _say(l, engine.claimAllMayor()),
          ),
        ),
      ],
      if (_toast != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _toast!,
            key: const ValueKey('rank-toast'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.cashDark, height: 1.25),
          ),
        ),
      HubLabel(l.mayorMedalsTitle, icon: const GameIconView(GameIcon.trophy, size: 20, tint: Pal.gold)),
      for (var i = 0; i < list.length; i++) ...[
        _MedalCard(
          key: ValueKey('medal-${list[i].id}'),
          engine: engine,
          cfg: cfg,
          def: list[i],
          pulse: claimable.length <= 1 && i == 0 && claimable.contains(list[i].id),
          canDouble: adsOk,
          onClaim: () => _claim(l, list[i].id, doubled: false),
          onDouble: () => _claim(l, list[i].id, doubled: true),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({required this.engine, required this.cfg, required this.rank});
  final GameEngine engine;
  final MayorConfig cfg;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pts = engine.s.ret.mayor.points;
    final top = rank + 1 >= cfg.ranks.length;
    final span = top ? 1 : cfg.ranks[rank + 1].points - cfg.ranks[rank].points;
    final into = top ? 1 : pts - cfg.ranks[rank].points;
    final perks = engine.mayorPerks;
    final perkLines = <String>[
      if (perks.incomePct > 0) l.mayorPerkIncome(ltrIsolate('+${fmtNum(perks.incomePct)}%')),
      if (perks.extraDailySlots > 0) l.mayorPerkSlot,
      if (perks.offlineHours > 0) l.mayorPerkOffline(fmtNum(perks.offlineHours)),
    ];
    final frac = (into / span).clamp(0.0, 1.0);
    return KeyedSubtree(
      key: const ValueKey('rank-card'),
      child: HubPanel(
        tone: HubTone.gold,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            HubRing(
              value: top ? 1 : frac,
              size: 68,
              stroke: 8,
              color: Pal.goldDark,
              child: const GameIconView(GameIcon.crown, size: 30, tint: Pal.goldDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  mayorRankName(l, cfg.ranks[rank].id),
                  key: const ValueKey('rank-name'),
                  maxLines: 2,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15),
                ),
                const SizedBox(height: 2),
                Text(l.mayorRankPoints(pts), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          // the bar keeps its handle for the tests: the fill is the same fraction the ring shows
          KeyedSubtree(key: const ValueKey('rank-bar'), child: HubBar(value: top ? 1 : frac, color: Pal.goldDark, height: 12)),
          const SizedBox(height: 4),
          if (top)
            Text(l.mayorRankMax, key: const ValueKey('rank-next'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.cashDark))
          else
            Text(
              '${l.mayorRankNext(mayorRankName(l, cfg.ranks[rank + 1].id))}  -  ${l.mayorRankPointsLeft(cfg.pointsToNextRank(pts))}',
              key: const ValueKey('rank-next'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.25),
            ),
          const SizedBox(height: 8),
          Text(l.mayorPerksTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.inkSoft)),
          const SizedBox(height: 4),
          if (perkLines.isEmpty)
            Text(l.mayorPerkNone, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25))
          else
            Wrap(spacing: 6, runSpacing: 6, children: [for (final p in perkLines) HubTag(p, color: Pal.cashDark, icon: GameIcon.check)]),
        ]),
      ),
    );
  }
}

class _MedalCard extends StatelessWidget {
  const _MedalCard({
    super.key,
    required this.engine,
    required this.cfg,
    required this.def,
    required this.pulse,
    required this.canDouble,
    required this.onClaim,
    required this.onDouble,
  });
  final GameEngine engine;
  final MayorConfig cfg;
  final MayorAchievementDef def;
  final bool pulse;
  final bool canDouble;
  final VoidCallback onClaim, onDouble;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final m = engine.s.ret.mayor;
    final reached = m.reached[def.id] ?? 0;
    final claimed = m.claimed[def.id] ?? 0;
    final canClaim = claimed < reached;
    final prog = m.progress(cfg, def.id);
    final nextTier = claimed.clamp(0, 2);
    final tierDef = cfg.tiers[nextTier];
    final doubled = nextTier >= cfg.adDoubleFromTier;
    final target = def.targets[nextTier];
    final allDone = claimed >= 3;
    return Semantics(
      container: true,
      label: '${mayorAchName(l, def.id)}, ${mayorAchDesc(l, def.id, fmtNum(target))}',
      child: HubPanel(
        tone: canClaim ? HubTone.claim : (allDone ? HubTone.locked : HubTone.plain),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(
                mayorAchName(l, def.id),
                maxLines: 2,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: allDone ? Pal.inkSoft : Pal.ink, height: 1.2),
              ),
            ),
            const SizedBox(width: 6),
            for (var t = 0; t < 3; t++) ...[
              if (t > 0) const SizedBox(width: 3),
              _Medal(tier: t, state: t < claimed ? 2 : (t < reached ? 1 : 0)),
            ],
          ]),
          const SizedBox(height: 2),
          Text(
            mayorAchDesc(l, def.id, fmtNum(allDone ? def.targets[2] : target)),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.2),
          ),
          const SizedBox(height: 6),
          if (allDone)
            Text(l.mayorAchDone, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.cashDark))
          else ...[
            HubBar(
              value: prog.target == null || prog.target! <= 0 ? 1 : (prog.value / prog.target!).clamp(0.0, 1.0),
              color: canClaim ? Pal.cashDark : Pal.teal,
              height: 11,
            ),
            const SizedBox(height: 5),
            Row(children: [
              Text(
                prog.target == null ? '' : '${fmtNum(prog.value.clamp(0, prog.target!))} / ${fmtNum(prog.target!)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: RetRewardChips(
                    reward: tierDef.reward,
                    coins: engine.retCoinsFor(tierDef.reward, minCoins: engine.cfg.dailyMinReward),
                  ),
                ),
              ),
            ]),
          ],
          if (canClaim) ...[
            const SizedBox(height: 8),
            HubPulse(
              active: pulse,
              child: HubClaimButton(buttonKey: ValueKey('medal-claim-${def.id}'), label: l.mayorAchClaim, onTap: onClaim),
            ),
            if (doubled && canDouble) ...[
              const SizedBox(height: 6),
              KeyedSubtree(
                key: ValueKey('medal-double-${def.id}'),
                child: RetAdButton(label: l.mayorAchDouble, onTap: onDouble),
              ),
            ],
          ],
        ]),
      ),
    );
  }
}

/// A 28 dp medal: grey ring = not reached, coloured ring = reached and waiting, filled with a check = claimed.
class _Medal extends StatelessWidget {
  const _Medal({required this.tier, required this.state});
  final int tier;
  final int state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = _medalColors[tier];
    final name = [l.mayorTierBronze, l.mayorTierSilver, l.mayorTierGold][tier];
    return Semantics(
      label: name,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: state == 2 ? c : (state == 1 ? c.withValues(alpha: 0.35) : const Color(0xFFEFEAE0)),
          border: Border.all(color: state == 0 ? Pal.locked : c, width: state == 1 ? 3 : 2),
        ),
        child: state == 2 ? const Center(child: GameIconView(GameIcon.check, size: 16, tint: Colors.white)) : null,
      ),
    );
  }
}
