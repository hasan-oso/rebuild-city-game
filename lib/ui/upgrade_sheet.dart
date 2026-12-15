import 'dart:async';

import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/config.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import '../stage/stage_assets.dart';
import 'ad_coins_button.dart';
import 'ad_coins_host.dart';
import 'chunky.dart';
import 'design.dart';
import 'low_money.dart';
import 'manager_avatar.dart';
import 'manager_picker_sheet.dart';
import 'texts.dart';
import 'widgets.dart';

/// Height reserved for the sheet when panning the world above it (the tallest it gets: with the ad row).
const double kSheetHeight = 218;

/// Height of the sheet while it has no ad row (first-session grace, ads off): the old compact window.
const double kSheetBaseHeight = 172;

/// The automation row (manager + auto-collect): 48 dp buttons, 12 sp text.
const double kSheetAutoRow = 60;

/// The ad row: the half-price and free-coins buttons, or the "You need X more" strip in their place.
const double kSheetAdRow = 56;

/// Lower window opened by tapping a building: level / upgrade on top, the ad row (half-price upgrade, free coins, or
/// the low-money strip) in the middle and automation chips below.
class UpgradeSheet extends StatefulWidget {
  const UpgradeSheet({
    super.key,
    required this.engine,
    required this.assets,
    required this.lane,
    required this.onClose,
    required this.ads,
    this.onHalfPrice,
    this.onActivateAutoCollect,
  });
  final GameEngine engine;
  final StageAssets assets;
  final int lane;
  final VoidCallback onClose;
  final AdService ads;

  /// Runs the half-price upgrade of the building (the home screen shows the ad, then charges half once).
  final Future<void> Function(int lane)? onHalfPrice;

  /// Activates auto-collect via rewarded ad for eligible buildings.
  final Future<void> Function(int lane)? onActivateAutoCollect;

  @override
  State<UpgradeSheet> createState() => _UpgradeSheetState();
}

class _UpgradeSheetState extends State<UpgradeSheet> {
  BuyMode _mode = BuyMode.one;

  GameEngine get e => widget.engine;

  /// The one-level quote the half-price offer is about (null = no offer for this building: not built, at the cap, too
  /// cheap to be worth an ad, or the service says grace / unavailable).
  BuyQuote? _halfQuote(int b) {
    if (!e.isBuilt(b)) return null;
    final q = e.quote(b, BuyMode.one);
    if (q.atCap || q.locked || q.gated || !e.halfPriceWorth(q.cost)) return null;
    final st = widget.ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade);
    if (st == RewardedStatus.grace || st == RewardedStatus.unavailable) return null;
    return q;
  }

  /// Coins per second the quoted purchase adds (0 when it cannot be told).
  double _gain(int b, BuyQuote q) {
    if (q.atCap || q.locked || q.gated || q.count < 1) return 0;
    final level = e.s.levels[b];
    final st = e.stageCfg;
    final after = e.eco.incomePerIcon(st, b, level + q.count);
    if (level <= 0) return after / e.cfg.avgVisitInterval;
    final before = e.eco.incomePerIcon(st, b, level);
    return before <= 0 ? 0 : e.incomeRate(b) * (after / before - 1);
  }

  /// "Affordable in 2 min" while the coins are short (null when affordable, capped or no income to wait on).
  String? _waitLine(AppLocalizations l, BuyQuote q) {
    if (q.atCap || q.locked || q.gated || q.canAfford) return null;
    final need = q.cost - e.s.coins;
    final rate = e.incomePerSecond;
    if (need <= 0 || rate <= 0) return null;
    return l.sheetAffordableIn(fmtDurationL(l, (need / rate).ceil().clamp(1, 359999)));
  }

  bool get _showFree {
    if (!AdCoinsHost.ready) return false;
    final st = widget.ads.rewardedStatusFor(RewardedKind.freeCoins);
    return st != RewardedStatus.grace && st != RewardedStatus.unavailable;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lm = AdCoinsHost.lowMoney;
    return ListenableBuilder(
      listenable: Listenable.merge([e, widget.ads, ?lm]),
      builder: (context, _) {
        final b = widget.lane.clamp(0, e.lanes - 1);
        final id = e.bld(b).id;
        final built = e.isBuilt(b);
        final level = e.s.levels[b];
        final q = e.quote(b, _mode);
        final halfQuote = _halfQuote(b);
        final showFree = _showFree;
        final hasButtons = halfQuote != null || showFree;
        final showRow = hasButtons || (lm?.visible ?? false);
        return SizedBox(
          height: showRow ? kSheetHeight : kSheetBaseHeight,
          child: ChunkyPanel(
            color: Ds.surface,
            radius: Ds.rLg,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: LayoutBuilder(builder: (context, box) {
              // the building picture is dropped on narrow phones: the name, the level and the buttons need the room
              final portrait = box.maxWidth >= 330;
              return Column(children: [
                // The primary action comes first and is the biggest thing in the sheet; the facts sit below it.
                Expanded(
                  child: Row(children: [
                    Expanded(child: SizedBox(height: 54, child: _BuyButton(engine: e, b: b, mode: _mode, quote: q, gain: _gain(b, q)))),
                    const SizedBox(width: 4),
                    if (!q.atCap) ...[
                      ChunkyButton(
                        onTap: () => setState(() => _mode = BuyMode.values[(_mode.index + 1) % BuyMode.values.length]),
                        color: Ds.surfaceRaised,
                        width: 48,
                        height: 48,
                        radius: Ds.rMd,
                        padding: EdgeInsets.zero,
                        child: Text(
                          switch (_mode) { BuyMode.one => l.buyOne, BuyMode.ten => l.buyTen, BuyMode.max => l.buyMax },
                          style: DsText.number.copyWith(fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                    _CloseButton(onTap: widget.onClose, tooltip: l.close),
                  ]),
                ),
                SizedBox(
                  height: 20,
                  child: Row(children: [
                    if (portrait) ...[
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CustomPaint(painter: _Portrait(built ? widget.assets.building(b, e.formOf(b).clamp(1, 3)) : widget.assets.rubble(b))),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: _Fit(
                        built
                            ? '${buildingName(l, id)} · ${l.levelLabel(level, e.stageCfg.capOf(b))} · ${l.incomePerSec(fmtNum(e.incomeRate(b)))}'
                            : buildingName(l, id),
                        DsText.label.copyWith(fontSize: 12, height: 1.15),
                      ),
                    ),
                    if (_waitLine(l, q) case final wait?) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: _Fit(wait, DsText.label.copyWith(fontSize: 12, fontWeight: FontWeight.w900, color: Ds.warning, height: 1.15)),
                      ),
                    ],
                  ]),
                ),
                // the ad row: half-price + free coins, or the strip when the player is short of coins
                LowMoneySlot(
                  height: kSheetAdRow,
                  padding: const EdgeInsets.only(top: 6),
                  fallback: !hasButtons
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: SizedBox(
                            height: kSheetAdRow,
                            child: _AdRow(
                              engine: e,
                              ads: widget.ads,
                              lane: b,
                              halfQuote: halfQuote,
                              showFree: showFree,
                              onHalfPrice: widget.onHalfPrice,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                _AutoCollectRow(engine: e, b: b, ads: widget.ads, onActivate: widget.onActivateAutoCollect),
              ]);
            }),
          ),
        );
      },
    );
  }
}

/// One line that shrinks instead of being cut (level / income labels on narrow phones).
class _Fit extends StatelessWidget {
  const _Fit(this.text, this.style);
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, maxLines: 1, style: style),
      );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap, required this.tooltip});
  final VoidCallback onTap;
  final String tooltip;
  @override
  Widget build(BuildContext context) => DsCloseButton(onTap: onTap);
}

/// Draws the rendered building layer (or rubble) scaled to fit the box.
class _Portrait extends CustomPainter {
  _Portrait(this.layer);
  final LayerImage? layer;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layer;
    if (l == null) return;
    final w = l.rect.width, h = l.rect.height;
    final k = (size.width / w) < (size.height / h) ? size.width / w : size.height / h;
    final dst = Rect.fromCenter(center: size.center(Offset.zero), width: w * k, height: h * k);
    canvas.drawImageRect(
      l.image,
      Rect.fromLTWH(0, 0, l.image.width.toDouble(), l.image.height.toDouble()),
      dst,
      Paint()
        ..filterQuality = FilterQuality.high
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _Portrait old) => old.layer != layer;
}

class _BuyButton extends StatelessWidget {
  const _BuyButton({required this.engine, required this.b, required this.mode, required this.quote, this.gain = 0});
  final GameEngine engine;
  final int b;
  final BuyMode mode;
  final BuyQuote quote;

  /// Coins per second this purchase adds (shown on the label; 0 = not shown).
  final double gain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (quote.atCap) {
      return ChunkyButton(onTap: null, color: Ds.primary, child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.maxLevel)));
    }
    if (quote.gated) {
      return ChunkyButton(
        key: const ValueKey('level-gate'),
        onTap: null,
        disabledReason: l.levelGateNeeds(quote.gateNeed - engine.cityBuildingCount),
        color: Ds.disabled,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.levelGateNeeds(quote.gateNeed - engine.cityBuildingCount))),
      );
    }
    final built = engine.isBuilt(b);
    final label = built ? l.upgradeButton : l.buildButton;
    return ChunkyButton(
      onTap: () => engine.buy(b, mode),
      enabled: quote.canAfford,
      color: Ds.primary,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(quote.count > 1 ? '$label ×${quote.count}' : label),
            if (gain > 0) Text(' · ${l.sheetGives(fmtNum(gain))}'),
          ]),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          const GameIconView(GameIcon.coin, size: 18),
          const SizedBox(width: 3),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtNum(quote.cost), style: DsText.button.copyWith(fontSize: 16)))),
        ]),
      ]),
    );
  }
}

/// The two ad buttons the building window always shows (when ads are on): "Upgrade at half price - watch an ad" for an
/// upgrade worth it and the free-coins button. Both are 48 dp tall.
class _AdRow extends StatefulWidget {
  const _AdRow({
    required this.engine,
    required this.ads,
    required this.lane,
    required this.halfQuote,
    required this.showFree,
    required this.onHalfPrice,
  });
  final GameEngine engine;
  final AdService ads;
  final int lane;

  /// The one-level quote the half-price offer is about; null = no half-price button.
  final BuyQuote? halfQuote;
  final bool showFree;
  final Future<void> Function(int lane)? onHalfPrice;

  @override
  State<_AdRow> createState() => _AdRowState();
}

class _AdRowState extends State<_AdRow> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hq = widget.halfQuote;
    Widget? half;
    if (hq != null) {
      final e = widget.engine;
      final st = widget.ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade);
      final ready = st == RewardedStatus.ready && e.s.coins >= hq.cost * e.halfPriceFactorFor(hq.cost);
      final label = l.halfPriceUpgrade;
      half = ChunkyButton(
        key: const ValueKey('half-price'),
        onTap: ready ? () => widget.onHalfPrice?.call(widget.lane) : null,
        enabled: ready,
        tooltip: l.halfPriceTooltip,
        color: Ds.gift,
        height: 48,
        radius: Ds.rMd,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          GameIconView(GameIcon.gift, size: 20, tint: ready ? Ds.textPrimary : Colors.white),
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(label, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.1, color: ready ? Ds.textPrimary : Colors.white)),
              ),
            ),
          ),
          const SizedBox(width: 4),
          const AdBadge(),
        ]),
      );
    }
    final free = widget.showFree && AdCoinsHost.runAd != null
        ? AdCoinsButton(
            engine: widget.engine,
            ads: widget.ads,
            runAd: AdCoinsHost.runAd!,
            onClaimed: AdCoinsHost.onClaimed,
            height: 48,
          )
        : null;
    return Row(children: [
      if (half != null) Expanded(child: half),
      if (half != null && free != null) const SizedBox(width: 6),
      if (free != null) half == null ? Expanded(child: free) : SizedBox(width: 116, child: free),
    ]);
  }
}

class _AutoCollectRow extends StatelessWidget {
  const _AutoCollectRow({
    required this.engine,
    required this.b,
    required this.ads,
    this.onActivate,
  });

  final GameEngine engine;
  final int b;
  final AdService ads;
  final Future<void> Function(int lane)? onActivate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = engine;
    final isManual = e.isAlwaysManual(b);
    final isActive = e.isAutoActive(b);
    final isUnlocked = e.isAutoUnlocked(b);
    final isEligible = e.isAutoEligible(b);

    final assignedId = e.s.assignedManagers.length > b ? e.s.assignedManagers[b] : null;
    final ManagerDef? assignedDef = assignedId != null
        ? e.cfg.managers.managers.where((m) => m.id == assignedId).firstOrNull
        : null;
    final int boostPct = assignedId != null ? (e.managerBoostOf(b) * 100).round() : 0;
    final bool hasManager = assignedDef != null;

    final String statusLabel;
    final Color statusColor;
    if (isManual) {
      statusLabel = l.autoCollectAlwaysManual;
      statusColor = Ds.textSecondary;
    } else if (isActive) {
      statusLabel = l.autoCollectActive;
      statusColor = Ds.money;
    } else {
      statusLabel = l.autoCollectInactive;
      statusColor = Ds.warning;
    }

    // plan 8.2: the activation is an ad button, so it is absent during the new player's grace
    final bool showActivateButton = isEligible && !isUnlocked && ads.adsVisible;
    final bool canActivate = hasManager && ads.rewardedStatusFor(RewardedKind.autoCollect) == RewardedStatus.ready;

    const ts = TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Ds.textPrimary, height: 1.05);
    return Container(
      height: kSheetAutoRow,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5EE),
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
      ),
      child: Row(children: [
        // Manager slot: one 48 dp button, assigned or not (the picker also unassigns)
        Expanded(
          flex: 5,
          child: assignedDef != null
              ? GestureDetector(
                  key: ValueKey('sheet-manager-assigned-$b'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showManagerPicker(context, engine: e, lane: b),
                  child: SizedBox(
                    height: 48,
                    child: Row(children: [
                      ManagerAvatar(spec: AvatarSpec.fromJson(assignedDef.avatar), size: 36, found: true),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(localizedManagerName(l, assignedDef.id), maxLines: 1, style: ts),
                            Text(
                              '+$boostPct%',
                              maxLines: 1,
                              style: DsText.number.copyWith(fontSize: 12, color: Ds.money, height: 1.05),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                )
              : ChunkyButton(
                  key: ValueKey('sheet-manager-assign-$b'),
                  onTap: () => showManagerPicker(context, engine: e, lane: b),
                  color: Pal.purple,
                  height: 48,
                  radius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const GameIconView(GameIcon.manager, size: 18, tint: Colors.white),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        l.assignManager,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, height: 1.05),
                      ),
                    ),
                  ]),
                ),
        ),
        const SizedBox(width: 4),
        Container(width: 1, height: 32, color: Pal.curb),
        const SizedBox(width: 4),
        // Auto-collect slot: status text (up to 3 short lines) and, when it can be bought, a 48 dp ad button
        Expanded(
          flex: 6,
          child: Row(children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l.autoCollect}: $statusLabel', maxLines: 2, style: ts.copyWith(color: statusColor)),
                  if ((showActivateButton || (isUnlocked && !isManual)) && !hasManager)
                    Text(
                      l.autoCollectNeedsManager,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Ds.warning, height: 1.05),
                    ),
                ],
              ),
            ),
            if (showActivateButton) ...[
              const SizedBox(width: 2),
              ChunkyButton(
                key: ValueKey('sheet-activate-auto-$b'),
                onTap: canActivate ? () => onActivate?.call(b) : null,
                color: canActivate ? Ds.gift : Ds.surfaceRaised,
                height: 48,
                width: 64,
                radius: 12,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(
                    l.autoCollectActivateShort,
                    maxLines: 1,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: canActivate ? Ds.textPrimary : Ds.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  const AdBadge(),
                ]),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}
