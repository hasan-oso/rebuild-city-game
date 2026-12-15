import 'dart:async';

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import 'widgets.dart';
import '../art/palette.dart';
import '../game/council.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'design.dart';
import 'hub_widgets.dart';
import 'council_texts.dart';

/// Formats the per-level value of a council effect for the description text (whole numbers stay whole).
String councilValueText(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// The city council (REWORK_PLAN 3.7): one screen with the whole tree of permanent upgrades. Six branches as tabs, the
/// nodes of the open branch as cards (name, level, effect per level, next price in stars, buy button 48 dp), the
/// star balance in the header and a free refund of every star that was spent.
class CouncilScreen extends StatefulWidget {
  const CouncilScreen({super.key, required this.engine, this.initialBranch});
  final GameEngine engine;
  final String? initialBranch;

  static Future<void> show(BuildContext context, {required GameEngine engine}) =>
      showDialog<void>(context: context, builder: (_) => CouncilScreen(engine: engine));

  @override
  State<CouncilScreen> createState() => _CouncilScreenState();
}

class _CouncilScreenState extends State<CouncilScreen> {
  late String _branch = widget.initialBranch ?? widget.engine.cfg.councilCfg.branches.first;
  String? _banner;
  bool _bannerGood = true;
  String? _flash;
  bool _asking = false;
  Timer? _bannerTimer;

  GameEngine get engine => widget.engine;
  CouncilConfig get cc => engine.cfg.councilCfg;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _say(String text, {required bool good, String? flash}) {
    _bannerTimer?.cancel();
    setState(() {
      _banner = text;
      _bannerGood = good;
      _flash = flash;
    });
    _bannerTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _banner = null;
          _flash = null;
        });
      }
    });
  }

  String _reason(AppLocalizations l, CouncilNode n, CouncilBuyResult r) {
    switch (r) {
      case CouncilBuyResult.notEnoughStars:
        return l.councilNeedStars((engine.s.council.nextCost(cc, n.id) ?? 0) - engine.availableStars);
      case CouncilBuyResult.needsPrerequisite:
        for (final e in n.requires.entries) {
          if (engine.s.council.levelOf(e.key) < e.value) {
            return l.councilLockedPrereq(councilNodeName(l, e.key), e.value);
          }
        }
        return '';
      case CouncilBuyResult.needsTerm:
        return l.councilLockedTerm(n.minTerm);
      case CouncilBuyResult.locked:
        return l.councilLockedLater;
      default:
        return '';
    }
  }

  void _buy(AppLocalizations l, CouncilNode n) {
    final r = engine.buyCouncil(n.id);
    if (r == CouncilBuyResult.ok) {
      _say(l.councilBoughtToast(councilNodeName(l, n.id), engine.s.council.levelOf(n.id)), good: true, flash: n.id);
    } else if (r != CouncilBuyResult.maxLevel) {
      _say(_reason(l, n, r), good: false, flash: n.id);
    }
  }

  void _respec(AppLocalizations l) {
    final n = engine.respecCouncil();
    setState(() => _asking = false);
    _say(l.councilRespecDone(n), good: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 600;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 10, vertical: tight ? 6 : 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 760),
        child: ChunkyPanel(
          color: Pal.cream,
          radius: 26,
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: ListenableBuilder(
            listenable: engine,
            builder: (context, _) => Column(children: [
              _header(l),
              const SizedBox(height: 4),
              _tabs(l),
              const SizedBox(height: 8),
              Expanded(child: _nodes(l)),
              if (_banner != null) _bannerRow(),
              const SizedBox(height: 6),
              _footer(l),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) {
    return Row(children: [
      Expanded(
        child: Text(
          l.councilTitle,
          maxLines: 2,
          style: DsText.title.copyWith(height: 1.2),
        ),
      ),
      Container(
        key: const ValueKey('council-stars'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: kHubGoldBg,
          borderRadius: BorderRadius.circular(Ds.rMd),
          border: Border.all(color: Pal.gold, width: Ds.strokeThick),
          boxShadow: Ds.shadowCard,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const GameIconView(GameIcon.star, size: 20, tint: Pal.gold),
          const SizedBox(width: 4),
          Text(
            '${engine.availableStars}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Pal.ink),
          ),
        ]),
      ),
      DsCloseButton(key: const ValueKey('council-close'), onTap: () => Navigator.pop(context)),
    ]);
  }

  Widget _tabs(AppLocalizations l) {
    final branches = cc.branches;
    return Column(children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          engine.earnedStars == 0 ? l.councilStarsHint : l.councilStarsAvailable(engine.availableStars),
          key: const ValueKey('council-stars-text'),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.2),
        ),
      ),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, c) {
        const gap = 6.0;
        final w = (c.maxWidth - gap * 2) / 3;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final b in branches)
            SizedBox(
              width: w,
              child: ChunkyButton(
                key: ValueKey('council-tab-$b'),
                onTap: () => setState(() => _branch = b),
                color: Ds.secondary,
                enabled: _branch == b,
                radius: 14,
                height: 48,
                width: w,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  councilBranchName(l, b),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
                ),
              ),
            ),
        ]);
      }),
    ]);
  }

  List<CouncilNode> _branchNodes() {
    final list = [for (final n in cc.nodes.values) if (n.branch == _branch) n];
    final order = {for (var i = 0; i < cc.nodes.length; i++) cc.nodes.keys.elementAt(i): i};
    list.sort((a, b) {
      final t = a.tier.compareTo(b.tier);
      return t != 0 ? t : order[a.id]!.compareTo(order[b.id]!);
    });
    return list;
  }

  Widget _nodes(AppLocalizations l) {
    final nodes = _branchNodes();
    return ListView.separated(
      key: ValueKey('council-list-$_branch'),
      padding: EdgeInsets.zero,
      itemCount: nodes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, i) => _NodeCard(
        key: ValueKey('council-node-${nodes[i].id}'),
        node: nodes[i],
        engine: engine,
        flash: _flash == nodes[i].id,
        onBuy: () => _buy(l, nodes[i]),
        reason: (r) => _reason(l, nodes[i], r),
      ),
    );
  }

  Widget _bannerRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        key: const ValueKey('council-banner'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _bannerGood ? const Color(0xFFE9F7EC) : const Color(0xFFFFE3DC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _bannerGood ? Pal.cash : Pal.danger, width: 2),
        ),
        child: Row(children: [
          GameIconView(_bannerGood ? GameIcon.check : GameIcon.lock, size: 20, tint: _bannerGood ? Pal.cashDark : Pal.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _banner!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.2),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _footer(AppLocalizations l) {
    if (_asking) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          l.councilRespecAsk(engine.s.council.spentStars),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.2),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: ChunkyButton(
              key: const ValueKey('council-respec-no'),
              onTap: () => setState(() => _asking = false),
              color: Pal.teal,
              height: 48,
              child: Text(l.councilRespecNo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ChunkyButton(
              key: const ValueKey('council-respec-yes'),
              onTap: () => _respec(l),
              color: const Color(0xFFD9822B),
              height: 48,
              child: Text(l.councilRespecYes, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
            ),
          ),
        ]),
      ]);
    }
    return ChunkyButton(
      key: const ValueKey('council-respec'),
      onTap: () {
        if (engine.s.council.spentStars <= 0) {
          _say(l.councilNothingToRefund, good: false);
        } else {
          setState(() => _asking = true);
        }
      },
      color: const Color(0xFFD9822B),
      enabled: engine.s.council.spentStars > 0,
      height: 48,
      width: double.infinity,
      child: Text(l.councilRespec, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
    );
  }
}

class _NodeCard extends StatelessWidget {
  const _NodeCard({
    super.key,
    required this.node,
    required this.engine,
    required this.flash,
    required this.onBuy,
    required this.reason,
  });
  final CouncilNode node;
  final GameEngine engine;
  final bool flash;
  final VoidCallback onBuy;
  final String Function(CouncilBuyResult) reason;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final st = engine.s.council;
    final level = st.levelOf(node.id);
    final maxed = level >= node.maxLevel;
    final check = engine.councilCheck(node.id);
    final cost = st.nextCost(engine.cfg.councilCfg, node.id);
    final canBuy = check == CouncilBuyResult.ok;
    final value = node.effects.values.first;
    final lockText = maxed || canBuy ? null : reason(check);
    final later = check == CouncilBuyResult.locked;
    final granted = (st.granted[node.id] ?? 0) > 0;
    return Semantics(
      container: true,
      label: l.councilRowSemantics(councilNodeName(l, node.id), level, node.maxLevel),
      child: HubPanel(
        tone: later ? HubTone.locked : (canBuy ? HubTone.claim : HubTone.plain),
        focused: flash,
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            councilNodeName(l, node.id),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
          ),
          const SizedBox(height: 2),
          const SizedBox(height: 4),
          HubSteps(done: level, total: node.maxLevel, color: Pal.goldDark),
          const SizedBox(height: 3),
          Text(
            l.councilLevel(level, node.maxLevel),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft),
          ),
          const SizedBox(height: 2),
          Text(
            councilNodeDesc(l, node.id, councilValueText(value)),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.25),
          ),
          if (granted)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                l.councilGift,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.cashDark),
              ),
            ),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
              child: Text(
                maxed ? l.councilMaxed : (lockText ?? ''),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: maxed ? Pal.cashDark : Pal.danger,
                  height: 1.2,
                ),
              ),
            ),
            if (!maxed)
              ChunkyButton(
                key: ValueKey('council-buy-${node.id}'),
                onTap: onBuy,
                color: Ds.primary,
                enabled: canBuy,
                radius: 14,
                height: 48,
                width: 104,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(l.councilBuy, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                  const SizedBox(width: 6),
                  const GameIconView(GameIcon.star, size: 16, tint: Pal.gold),
                  const SizedBox(width: 2),
                  Text('${cost ?? 0}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}
