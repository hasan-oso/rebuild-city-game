import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/city_visitors.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'challenges_tab.dart' show RunAd;
import 'chunky.dart';
import 'design.dart';
import 'hub_widgets.dart';
import 'retention_texts.dart';
import 'retention_widgets.dart';
import 'widgets.dart';

/// Seconds a visitor must have left for the "double with an ad" button to show: an ad takes time and a visitor that
/// leaves meanwhile would swallow the reward the player just earned.
const int kVisitorDoubleMinLeft = 40;

/// The visitor waiting in the city (R8), shown at the top of the hub: who they are, how long they stay, the two options
/// and "Not now". The flagged option may be doubled by an optional ad. Nothing is lost when the visitor leaves.
class VisitorCard extends StatefulWidget {
  const VisitorCard({super.key, required this.engine, this.ads, this.runAd});
  final GameEngine engine;
  final AdService? ads;
  final RunAd? runAd;

  @override
  State<VisitorCard> createState() => _VisitorCardState();
}

class _VisitorCardState extends State<VisitorCard> {
  String? _toast;
  bool _busy = false;
  // compact by default: one row; a tap opens the choices (the city summary stays in view on a small phone)
  bool _open = false;

  GameEngine get engine => widget.engine;

  Future<void> _choose(AppLocalizations l, int index, {required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final ok = await widget.runAd!(RewardedKind.questDouble);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) return;
    }
    final r = engine.chooseVisitor(index, adDoubled: doubled);
    if (!mounted) return;
    final paid = r?.paid;
    setState(() => _toast = r == null
        ? l.visitorLeft
        : [l.visitorThanks, if (paid != null && !paid.isEmpty) retPaidText(l, coins: paid.coins, gems: paid.gems, stars: paid.stars)].join('\n'));
  }

  String _label(AppLocalizations l, VisitorOptionDef o) {
    switch (o.primary) {
      case 'coins':
        return l.visitorOptCoins(o.coinMinutes.round());
      case 'boost':
        final mult = o.boostMult == o.boostMult.roundToDouble() ? o.boostMult.toStringAsFixed(0) : o.boostMult.toStringAsFixed(1);
        return l.visitorOptBoost(mult, o.boostSeconds ~/ 60);
      case 'satisfaction':
        return l.visitorOptSatisfaction(o.satisfaction);
      case 'gems':
        return l.visitorOptGems(o.gems);
      default:
        return l.visitorOptStars(o.stars);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cfg = engine.cfg.visitorsCfg;
    final w = engine.visitorWaiting;
    final kind = w == null ? null : cfg?.kind(w.kindId);
    if (cfg == null || w == null || kind == null) {
      // the answer stays on screen after the visitor is gone
      if (_toast == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          _toast!,
          key: const ValueKey('visitor-toast'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.cashDark, height: 1.25),
        ),
      );
    }
    final left = engine.visitorSecondsLeft;
    final adsOk = retAdReady(widget.ads, widget.runAd) && !_busy && left >= kVisitorDoubleMinLeft;
    if (!_open) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = true),
          child: HubPanel(
            key: const ValueKey('visitor-card'),
            tone: HubTone.claim,
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            child: Row(children: [
              const GameIconView(GameIcon.gift, size: 28, tint: Pal.cashDark),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.visitorTitle, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.1)),
                  Text(
                    visitorName(l, kind.id),
                    key: const ValueKey('visitor-name'),
                    maxLines: 2,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15),
                  ),
                ]),
              ),
              const SizedBox(width: 6),
              ChunkyButton(
                key: const ValueKey('visitor-open'),
                height: 48,
                width: 104,
                color: Ds.primary,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                onTap: () => setState(() => _open = true),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.visitorChoose, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white))),
              ),
            ]),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: HubPanel(
        key: const ValueKey('visitor-card'),
        tone: HubTone.claim,
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const GameIconView(GameIcon.gift, size: 28, tint: Pal.cashDark),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  l.visitorTitle,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.1),
                ),
                Text(
                  visitorName(l, kind.id),
                  key: const ValueKey('visitor-name'),
                  maxLines: 2,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15),
                ),
              ]),
            ),
            const SizedBox(width: 6),
            ChunkyButton(
              key: const ValueKey('visitor-later'),
              height: 48,
              color: const Color(0xFF9AA0A6),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              onTap: _busy
                  ? null
                  : () {
                      engine.dismissVisitor();
                      setState(() => _toast = null);
                    },
              child: Text(l.visitorLater, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            visitorText(l, kind.id),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.25),
          ),
          const SizedBox(height: 2),
          Text(
            l.visitorStay(left),
            key: const ValueKey('visitor-stay'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft),
          ),
          const SizedBox(height: 8),
          Text(l.visitorChoose, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.inkSoft)),
          for (var i = 0; i < kind.options.length; i++) ...[
            const SizedBox(height: 6),
            ChunkyButton(
              key: ValueKey('visitor-option-$i'),
              height: 52,
              width: double.infinity,
              color: Ds.primary,
              onTap: _busy ? null : () => _choose(l, i, doubled: false),
              child: Text(
                _label(l, kind.options[i]),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1),
              ),
            ),
            if (kind.options[i].adDouble && adsOk) ...[
              const SizedBox(height: 4),
              KeyedSubtree(
                key: ValueKey('visitor-double-$i'),
                child: RetAdButton(label: l.visitorDouble, onTap: () => _choose(l, i, doubled: true)),
              ),
            ],
          ],
        ]),
      ),
    );
  }
}
