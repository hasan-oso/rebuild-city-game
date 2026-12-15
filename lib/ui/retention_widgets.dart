import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/format.dart';
import '../game/retention_reward.dart';
import '../l10n/gen/app_localizations.dart';
import 'hub_widgets.dart';
import 'widgets.dart';

/// True when an optional rewarded ad of the retention systems can be offered now: [ads] exist, the hub has a way to run it,
/// the 8.2 grace is over (`AdService.adsVisible`, which `rewardedStatusFor` folds in) and an ad is loaded.
bool retAdReady(AdService? ads, Object? runAd) =>
    ads != null && runAd != null && ads.adsVisible && ads.rewardedStatusFor(RewardedKind.questDouble) == RewardedStatus.ready;

/// Wraps [text] so a number with a sign or a percent keeps its order inside right-to-left text.
String ltrIsolate(String text) => '\u2066$text\u2069';

/// One small reward chip: icon and number (28 dp tall).
class RetChip extends StatelessWidget {
  const RetChip({super.key, required this.icon, required this.text, this.tint});
  final GameIcon icon;
  final String text;
  final Color? tint;

  @override
  Widget build(BuildContext context) => Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3C4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Pal.gold, width: 1.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          GameIconView(icon, size: 16, tint: tint),
          const SizedBox(width: 3),
          Text(ltrIsolate(text), maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.1)),
        ]),
      );
}

/// The chips of a [RetReward]: coins (as the number they are worth now), gems and stars.
class RetRewardChips extends StatelessWidget {
  const RetRewardChips({super.key, required this.reward, required this.coins});
  final RetReward reward;
  final double coins;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 4, runSpacing: 4, children: [
        if (reward.coinMinutes > 0) RetChip(icon: GameIcon.coin, text: fmtNum(coins)),
        if (reward.gems > 0) RetChip(icon: GameIcon.gem, text: '+${reward.gems}', tint: const Color(0xFF0284C7)),
        if (reward.stars > 0) RetChip(icon: GameIcon.star, text: '+${reward.stars}'),
      ]);
}

/// The optional rewarded-ad button of the retention views: the one hub "watch" look with a short label.
class RetAdButton extends StatelessWidget {
  const RetAdButton({super.key, required this.label, required this.onTap, this.enabled = true});
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => HubWatchButton(label: label, onTap: onTap, enabled: enabled);
}

/// A line of what a claim paid, for the result text under the buttons.
String retPaidText(AppLocalizations l, {required double coins, required int gems, required int stars}) {
  final parts = <String>[
    if (coins > 0) l.retGotCoins(fmtNum(coins)),
    if (gems > 0) l.retGotGems(gems),
    if (stars > 0) l.retGotStars(stars),
  ];
  return parts.join('   ');
}
