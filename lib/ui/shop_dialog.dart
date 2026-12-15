import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import 'texts.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'wheel_painter.dart';
import 'design.dart';
import 'widgets.dart';

class ShopDialog extends StatefulWidget {
  const ShopDialog({
    super.key,
    required this.engine,
    required this.ads,
    this.initialTab = 0,
  });

  final GameEngine engine;
  final AdService ads;
  final int initialTab;

  @override
  State<ShopDialog> createState() => _ShopDialogState();
}

class _ShopDialogState extends State<ShopDialog> {
  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    // a toast of the shop must not stay over the bottom bar once the shop is closed
    _messenger?.clearSnackBars();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
        duration: const Duration(seconds: 2),
        backgroundColor: Pal.ink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final inset = MediaQuery.paddingOf(context);
    final isCompact = size.height < 700;

    return ListenableBuilder(
      listenable: widget.engine,
      builder: (context, _) {
        final s = widget.engine.s;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.fromLTRB(12, inset.top + 8, 12, inset.bottom + 8),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
            decoration: BoxDecoration(
              color: Ds.surface,
              borderRadius: BorderRadius.circular(Ds.rLg + 2),
              border: Border.all(color: Ds.outline, width: Ds.strokeThick),
              boxShadow: Ds.shadowFloat,
            ),
            child: Column(
              children: [
                // Header: title first, the two balances, the close button last (same order as every sheet)
                Container(
                  padding: const EdgeInsetsDirectional.only(start: 14, end: 2),
                  decoration: const BoxDecoration(
                    color: Ds.night,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(Ds.rLg - 1)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(l.shopTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.title.copyWith(color: Colors.white)),
                      ),
                      _BalancePill(icon: const GameIconView(GameIcon.coin, size: 16), text: fmtNum(s.coins), border: Pal.goldLight),
                      const SizedBox(width: 6),
                      _BalancePill(
                        key: const ValueKey('shop-gems-balance'),
                        icon: const GameIconView(GameIcon.gem, size: 16, tint: Color(0xFF38BDF8)),
                        text: fmtNum(s.gems),
                        border: const Color(0xFF38BDF8),
                      ),
                      DsCloseButton(key: const ValueKey('shop-close-button'), light: true, onTap: () => Navigator.of(context).pop()),
                    ],
                  ),
                ),

                Expanded(
                  child: _ShopTabContent(
                    engine: widget.engine,
                    ads: widget.ads,
                    toast: _toast,
                    isCompact: isCompact,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// TAB 0: SHOP CONTENT
// =============================================================================

class _ShopTabContent extends StatelessWidget {
  const _ShopTabContent({
    required this.engine,
    required this.ads,
    required this.toast,
    required this.isCompact,
  });

  final GameEngine engine;
  final AdService ads;
  final void Function(String) toast;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = engine.s;
    final now = DateTime.now();
    engine.s.checkShopDailyReset(GameEngine.dateKey(now));

    final incomePerMin = engine.incomePerSecond * 60;
    final adCoinsVal = incomePerMin * 10;
    final tier1Val = engine.gemExchangeValueForTier(1);
    final tier2Val = engine.gemExchangeValueForTier(2);
    final tier3Val = engine.gemExchangeValueForTier(3);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // 1. Daily Gift Card (R8: with the Mayor's calendar the calendar is the one daily reward and this card is gone)
        if (!engine.dailyGiftFolded) ...[
          _DailyGiftCard(engine: engine, toast: toast),
          const SizedBox(height: 12),
        ],

        // 2. Lucky wheel and 3. the free / ad offers: every one of them is an ad button, so the whole block is absent during
        // the new player's grace (plan 8.2, `AdService.adsVisible` is the one gate) and the layout closes up.
        ListenableBuilder(
          listenable: ads,
          builder: (context, _) {
            if (!ads.adsVisible) return const SizedBox(height: 8);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 2. Lucky Wheel Card
                _WheelEntryCard(
                  engine: engine,
                  ads: ads,
                  toast: toast,
                ),
                const SizedBox(height: 16), // Separation >= 16dp

                // 3. Free & Ad Offers Section (all [AD] buttons)
                _SectionHeader(title: l.shopSectionFree),
                const SizedBox(height: 8),

                // Ad for Gems
                _AdOfferTile(
                  key: const ValueKey('shop-ad-gems-tile'),
                  icon: GameIcon.gem,
                  iconTint: const Color(0xFF38BDF8),
                  title: l.shopAdGems,
                  subtitle: '',
                  adAvailable: ads.rewardedStatusFor(RewardedKind.adGems) == RewardedStatus.ready,
                  onWatchAd: () async {
                    final ok = await ads.showRewarded(RewardedKind.adGems);
                    if (ok) {
                      engine.claimShopAdGems(DateTime.now());
                      toast(l.shopToastGems(2));
                    }
                  },
                ),
                const SizedBox(height: 8),

                // Coins for Ad (10m income, 5m cooldown)
                _AdOfferTile(
                  key: const ValueKey('shop-ad-coins-tile'),
                  icon: GameIcon.coin,
                  title: '${l.shopAdCoins} (+${fmtNum(adCoinsVal)})',
                  subtitle: '',
                  adAvailable: ads.rewardedStatusFor(RewardedKind.freeCoins) == RewardedStatus.ready,
                  onWatchAd: () async {
                    final ok = await ads.showRewarded(RewardedKind.freeCoins);
                    if (ok) {
                      final amt = engine.claimAdCoins();
                      toast(l.shopToastCoins(fmtNum(amt)));
                    }
                  },
                ),

              ],
            );
          },
        ),

        const SizedBox(height: 20), // Separation >= 16dp between ad buttons and gem purchase buttons

        // 4. Gems Market Section
        _SectionHeader(title: l.shopSectionGems),
        const SizedBox(height: 8),

        // Coins Tier 1 (40 gems -> 8m income)
        _GemPurchaseTile(
          key: const ValueKey('shop-gem-coins-t1-tile'),
          icon: GameIcon.coin,
          title: '${l.shopCoinsTier1} (+${fmtNum(tier1Val)})',
          subtitle: engine.isGemExchangeOnCooldown
              ? l.shopCooldown(fmtDurationL(l, engine.gemExchangeCooldownLeft.ceil()))
              : l.shopRemainingDaily(math.max(0, engine.cfg.gemExchangeDailyLimit - s.gemExchangesToday)),
          gemCost: engine.gemExchangeCostForTier(1),
          canAfford: engine.canBuyShopCoinsWithGems(1, now),
          onBuy: () {
            if (engine.buyShopCoinsWithGems(1, DateTime.now())) {
              toast(l.shopToastCoins(fmtNum(tier1Val)));
            } else {
              toast(l.shopNotEnoughGems);
            }
          },
        ),
        const SizedBox(height: 8),

        // Coins Tier 2 (100 gems -> 25m income)
        _GemPurchaseTile(
          key: const ValueKey('shop-gem-coins-t2-tile'),
          icon: GameIcon.coin,
          title: '${l.shopCoinsTier2} (+${fmtNum(tier2Val)})',
          subtitle: engine.isGemExchangeOnCooldown
              ? l.shopCooldown(fmtDurationL(l, engine.gemExchangeCooldownLeft.ceil()))
              : l.shopRemainingDaily(math.max(0, engine.cfg.gemExchangeDailyLimit - s.gemExchangesToday)),
          gemCost: engine.gemExchangeCostForTier(2),
          canAfford: engine.canBuyShopCoinsWithGems(2, now),
          onBuy: () {
            if (engine.buyShopCoinsWithGems(2, DateTime.now())) {
              toast(l.shopToastCoins(fmtNum(tier2Val)));
            } else {
              toast(l.shopNotEnoughGems);
            }
          },
        ),
        const SizedBox(height: 8),

        // Coins Tier 3 (250 gems -> 75m income)
        _GemPurchaseTile(
          key: const ValueKey('shop-gem-coins-t3-tile'),
          icon: GameIcon.coin,
          title: '${l.shopCoinsTier3} (+${fmtNum(tier3Val)})',
          subtitle: engine.isGemExchangeOnCooldown
              ? l.shopCooldown(fmtDurationL(l, engine.gemExchangeCooldownLeft.ceil()))
              : l.shopRemainingDaily(math.max(0, engine.cfg.gemExchangeDailyLimit - s.gemExchangesToday)),
          gemCost: engine.gemExchangeCostForTier(3),
          canAfford: engine.canBuyShopCoinsWithGems(3, now),
          onBuy: () {
            if (engine.buyShopCoinsWithGems(3, DateTime.now())) {
              toast(l.shopToastCoins(fmtNum(tier3Val)));
            } else {
              toast(l.shopNotEnoughGems);
            }
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Daily Gift Card with 7-Day progression
// -----------------------------------------------------------------------------

class _DailyGiftCard extends StatelessWidget {
  const _DailyGiftCard({required this.engine, required this.toast});

  final GameEngine engine;
  final void Function(String) toast;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final isAvailable = engine.dailyAvailable(now);
    final currentDay = engine.dailyDayToClaim(now);
    final streak = engine.s.dailyDay >= 0 ? engine.s.dailyDay + 1 : 0;

    return Container(
      padding: const EdgeInsets.all(Ds.s12),
      decoration: BoxDecoration(
        color: Ds.surfaceRaised,
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
        boxShadow: Ds.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const GameIconView(GameIcon.gift, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.shopDailyGift,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsText.heading.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Ds.night,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l.shopDailyStreak(streak),
                  style: DsText.button.copyWith(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 7-day strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(kDailyGiftSchedule.length, (i) {
                final spec = kDailyGiftSchedule[i];
                final isDone = !isAvailable ? i <= currentDay : i < currentDay;
                final isToday = isAvailable && i == currentDay;

                return Container(
                  key: ValueKey('daily-tile-$i'),
                  width: 54,
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  decoration: BoxDecoration(
                    color: isToday ? Pal.goldLight : (isDone ? const Color(0xFFE6E1D3) : Ds.surface),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isToday ? Pal.gold : (isDone ? const Color(0xFFB5AE9B) : Ds.hairline),
                      width: isToday ? 2.5 : 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        l.shopDayLabel(i + 1),
                        style: DsText.label.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: isDone ? Ds.textSecondary : Ds.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      if (spec.gems > 0)
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const GameIconView(GameIcon.gem, size: 12, tint: Ds.gems),
                              Text('+${spec.gems}', style: DsText.number.copyWith(fontSize: 12, color: Ds.gems)),
                            ],
                          ),
                        ),
                      const SizedBox(height: 2),
                      if (isDone)
                        const GameIconView(GameIcon.check, size: 14, tint: Ds.money)
                      else
                        const GameIconView(GameIcon.coin, size: 14),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),

          // Claim button or status
          if (isAvailable)
            ChunkyButton(
              key: const ValueKey('shop-daily-claim-button'),
              color: Ds.primary,
              height: Ds.touch,
              onTap: () {
                final rew = engine.claimDailyGift(DateTime.now());
                toast(l.shopToastDaily(fmtNum(rew.coins), rew.gems));
              },
              child: Text(
                l.shopDailyClaim,
                style: DsText.button,
              ),
            )
          else
            Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Ds.surfaceSunken,
                borderRadius: BorderRadius.circular(Ds.rSm),
              ),
              child: Text(
                l.shopDailyComeBack,
                style: DsText.label.copyWith(fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Lucky Wheel Entry Card
// -----------------------------------------------------------------------------

class _WheelEntryCard extends StatelessWidget {
  const _WheelEntryCard({
    required this.engine,
    required this.ads,
    required this.toast,
  });

  final GameEngine engine;
  final AdService ads;
  final void Function(String) toast;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(Ds.s12),
      decoration: BoxDecoration(
        color: Ds.surfaceRaised,
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
        boxShadow: Ds.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const WheelGlyph(size: 48, slots: kWheelSlots),
            const SizedBox(width: 12),
            Expanded(child: Text(l.shopWheelTitle, style: DsText.heading.copyWith(fontSize: 16))),
          ]),
          const SizedBox(height: Ds.s8),
          SizedBox(
            height: Ds.touch,
            child: ChunkyButton(
              key: const ValueKey('shop-wheel-open-button'),
              color: Ds.gift,
              height: Ds.touch,
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => _LuckyWheelDialog(
                    engine: engine,
                    ads: ads,
                    toast: toast,
                  ),
                );
              },
              child: giftContent(l.shopWheelSpin, maxLines: 1, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Lucky Wheel Dialog Modal
// -----------------------------------------------------------------------------

class _LuckyWheelDialog extends StatefulWidget {
  const _LuckyWheelDialog({
    required this.engine,
    required this.ads,
    required this.toast,
  });

  final GameEngine engine;
  final AdService ads;
  final void Function(String) toast;

  @override
  State<_LuckyWheelDialog> createState() => _LuckyWheelDialogState();
}

class _LuckyWheelDialogState extends State<_LuckyWheelDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late CurvedAnimation _eased;

  double _fromAngle = 0;
  double _toAngle = 0;
  WheelPrize? _wonPrize;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _eased = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _spinning = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    if (_spinning) return;

    final ok = await widget.ads.showRewarded(RewardedKind.wheelSpin);
    if (!ok || !mounted) return;

    final prize = widget.engine.spinLuckyWheel(DateTime.now());
    if (prize == null) return;

    final targetSector = prize.slot;
    final restAngle = restAngleOf(targetSector, kWheelSlots.length);
    final turns = 4 * 2 * math.pi; // 4 full turns

    setState(() {
      _spinning = true;
      _wonPrize = prize;
      _fromAngle = _toAngle % (2 * math.pi);
      _toAngle = _fromAngle + turns + restAngle;
    });

    _ctrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const size = 240.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Ds.surface,
          borderRadius: BorderRadius.circular(Ds.rLg + 2),
          border: Border.all(color: Ds.outline, width: Ds.strokeThick),
          boxShadow: Ds.shadowFloat,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.shopWheelTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.title)),
                DsCloseButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 12),

            // Wheel container with pointer
            SizedBox(
              width: size,
              height: size + 20,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 18,
                    child: AnimatedBuilder(
                      animation: _eased,
                      builder: (context, _) {
                        final currentAngle = _fromAngle + (_toAngle - _fromAngle) * _eased.value;
                        return Transform.rotate(
                          angle: currentAngle,
                          child: const WheelDisc(
                            key: ValueKey('wheel-disc'),
                            slots: kWheelSlots,
                            size: size,
                          ),
                        );
                      },
                    ),
                  ),
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(child: WheelPointer(size: 34)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Won prize banner
            if (_wonPrize != null && !_spinning)
              Container(
                key: const ValueKey('wheel-prize-banner'),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Pal.goldLight,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Pal.gold, width: 2),
                ),
                child: Text(
                  _wonPrize!.coins > 0
                      ? l.shopToastCoins(fmtNum(_wonPrize!.coins))
                      : (_wonPrize!.gems > 0
                          ? l.shopToastGems(_wonPrize!.gems)
                          : l.shopWheelBoost),
                  style: DsText.heading.copyWith(fontSize: 16),
                ),
              ),

            // Spin button
            ChunkyButton(
              key: const ValueKey('wheel-spin-button'),
              color: Ds.gift,
              enabled: !_spinning,
              height: Ds.touch,
              onTap: !_spinning ? _spin : null,
              child: giftContent(l.shopWheelSpin, maxLines: 1, enabled: !_spinning, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Tiles and Section Helpers
// -----------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4),
        child: Text(title, style: DsText.heading),
      );
}

/// Balance pill of the shop header (coins / gems) on the dark header.
class _BalancePill extends StatelessWidget {
  const _BalancePill({super.key, required this.icon, required this.text, required this.border});
  final Widget icon;
  final String text;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Ds.s8, vertical: 4),
        decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(Ds.rMd - 4), border: Border.all(color: border, width: Ds.strokeThin)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(width: Ds.s4),
          Text(text, maxLines: 1, style: DsText.number.copyWith(fontSize: 13, color: Colors.white)),
        ]),
      );
}

/// A shop row: icon, title (+ subtitle) and one action on the end side.
class _ShopRow extends StatelessWidget {
  const _ShopRow({required this.icon, required this.title, required this.subtitle, required this.action});
  final Widget icon;
  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) => DsCard(
        padding: const EdgeInsets.symmetric(horizontal: Ds.s12, vertical: 10),
        child: Row(children: [
          icon,
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: DsText.body.copyWith(fontWeight: FontWeight.w800)),
              if (subtitle.isNotEmpty) Text(subtitle, style: DsText.label),
            ]),
          ),
          const SizedBox(width: Ds.s8),
          action,
        ]),
      );
}

class _AdOfferTile extends StatelessWidget {
  const _AdOfferTile({
    super.key,
    required this.icon,
    this.iconTint,
    required this.title,
    required this.subtitle,
    required this.adAvailable,
    required this.onWatchAd,
  });

  final GameIcon icon;
  final Color? iconTint;
  final String title;
  final String subtitle;
  final bool adAvailable;
  final VoidCallback onWatchAd;

  @override
  Widget build(BuildContext context) => _ShopRow(
        icon: GameIconView(icon, size: 30, tint: iconTint),
        title: title,
        subtitle: subtitle,
        action: ChunkyButton(
          color: Ds.gift,
          enabled: adAvailable,
          width: 104,
          height: Ds.touch,
          onTap: adAvailable ? onWatchAd : null,
          padding: const EdgeInsets.symmetric(horizontal: Ds.s4),
          child: giftContent(AppLocalizations.of(context).shopWatch, maxLines: 1, enabled: adAvailable, fontSize: 14),
        ),
      );
}

class _GemPurchaseTile extends StatelessWidget {
  const _GemPurchaseTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gemCost,
    required this.canAfford,
    required this.onBuy,
  });

  final GameIcon icon;
  final String title;
  final String subtitle;
  final int gemCost;
  final bool canAfford;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) => _ShopRow(
        icon: GameIconView(icon, size: 30),
        title: title,
        subtitle: subtitle,
        action: ChunkyButton(
          color: Ds.night,
          enabled: canAfford,
          width: 92,
          height: Ds.touch,
          onTap: onBuy,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const GameIconView(GameIcon.gem, size: 16, tint: Color(0xFF7DD3FC)),
            const SizedBox(width: Ds.s4),
            Text('$gemCost', style: DsText.button.copyWith(fontSize: 15)),
          ]),
        ),
      );
}
