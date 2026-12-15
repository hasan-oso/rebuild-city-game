import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/achievements.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'design.dart';
import 'dialogs.dart';
import 'hub_widgets.dart';
import 'texts.dart';
import 'widgets.dart';

/// Atlas key of an achievement icon (`trophy|medal|star|book|gift`).
String achievementSprite(String icon) => 'ui_$icon';

/// Lifetime trophies: rendered icon, name, description, progress and a Claim button when done.
/// [onClaim] receives the achievement id and the screen point of the tapped button (coins fly from there).
class TrophiesDialog extends StatelessWidget {
  const TrophiesDialog({super.key, required this.engine, required this.onClaim});
  final GameEngine engine;
  final void Function(String id, Offset from) onClaim;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final listH = (mq.size.height - 330).clamp(180.0, 600.0);
    return DialogShell(
      title: l.trophiesTitle,
      header: const AtlasImage('ui_trophy', size: 96, fallback: GameIcon.trophy),
      child: ListenableBuilder(
        listenable: engine,
        builder: (context, _) {
          final all = engine.achievements;
          final doneCount = all.where((a) => a.done).length;
          // claimable first, then still open (file order), claimed last
          int rank(AchievementView a) => a.done && !a.claimed ? 0 : (a.claimed ? 2 : 1);
          final sorted = [...all]..sort((a, b) => rank(a).compareTo(rank(b)));
          return Column(children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              decoration: BoxDecoration(color: kHubGoldBg, borderRadius: BorderRadius.circular(Ds.rMd), border: Border.all(color: Pal.gold, width: Ds.strokeThick), boxShadow: Ds.shadowCard),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(l.trophiesCount(doneCount, all.length), style: DsText.heading.copyWith(fontSize: 14.5)),
                const SizedBox(height: 5),
                SizedBox(width: 200, child: HubBar(value: all.isEmpty ? 0 : doneCount / all.length, color: Pal.goldDark, height: 10)),
              ]),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: listH,
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: sorted.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, i) => _TrophyRow(key: ValueKey(sorted[i].id), view: sorted[i], onClaim: onClaim),
              ),
            ),
          ]);
        },
      ),
      actions: [dialogFull(ChunkyButton(onTap: () => Navigator.pop(context), child: Text(l.close)))],
    );
  }
}

class _TrophyRow extends StatelessWidget {
  const _TrophyRow({super.key, required this.view, required this.onClaim});
  final AchievementView view;
  final void Function(String id, Offset from) onClaim;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = view;
    final claimable = v.done && !v.claimed;
    final label = '${fmtNum(v.progress)}/${fmtNum(v.target)}';
    return HubPanel(
      tone: claimable ? HubTone.gold : (v.claimed ? HubTone.claim : HubTone.plain),
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 6),
      child: Row(children: [
        AtlasImage(achievementSprite(v.icon), size: 54, grey: !v.done, opacity: v.done ? 1 : 0.7, fallback: GameIcon.trophy),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(achText(l, v.nameKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15)),
            Text(achText(l, v.descKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.15)),
            const SizedBox(height: 4),
            HubBar(value: v.fraction, color: v.done ? Pal.cashDark : Pal.teal, height: 10),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft)),
          ]),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 88,
          child: claimable
              ? Builder(builder: (context) {
                  return ChunkyButton(
                    onTap: () {
                      final box = context.findRenderObject() as RenderBox?;
                      final from = box == null ? Offset.zero : box.localToGlobal(box.size.center(Offset.zero));
                      onClaim(v.id, from);
                    },
                    color: Ds.primary,
                    height: 58,
                    radius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(l.trophyClaim, style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 2),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const GameIconView(GameIcon.coin, size: 16),
                        const SizedBox(width: 2),
                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtNum(v.reward), style: const TextStyle(fontSize: 13)))),
                      ]),
                    ]),
                  );
                })
              : v.claimed
                  ? Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Pal.cash, border: Border.all(color: Pal.ink, width: 2.5)),
                        child: const Center(child: GameIconView(GameIcon.check, size: 26, tint: Colors.white)),
                      ),
                    )
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      const GameIconView(GameIcon.coin, size: 24),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(fmtNum(v.reward), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.inkSoft)),
                      ),
                    ]),
        ),
      ]),
    );
  }
}
