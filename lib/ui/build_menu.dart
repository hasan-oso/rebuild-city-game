import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/city.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'city_hub.dart' show SpendCallback, buildAdCoinsSlot;
import 'city_widgets.dart';
import 'design.dart';
import 'low_money.dart';
import 'texts.dart';
import 'widgets.dart';

/// Height (dp) of the build menu on a screen that is [screenHeight] tall. The home screen uses the same number to
/// keep the parcel in the free map area above the sheet.
double buildSheetHeight(double screenHeight) => (screenHeight * 0.62).clamp(380.0, 560.0);

/// Height (dp) of the parcel sheet (upgrade / construction progress).
double parcelSheetHeight(double screenHeight) => (screenHeight * 0.5).clamp(330.0, 470.0);

/// Shows [builder] as a chunky bottom sheet over the map (the map stays visible, dimmed, above it).
Future<T?> showCitySheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.32),
      elevation: 0,
      sheetAnimationStyle: Ds.sheetAnimation,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: builder,
    );

/// The cream panel of the sheets: rounded on top, dark outline, a grab handle.
class SheetPanel extends StatelessWidget {
  const SheetPanel({super.key, required this.height, required this.child});
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SheetSurface(
      height: height + bottom,
      padding: EdgeInsets.fromLTRB(Ds.s12, Ds.s6, Ds.s12, 10 + bottom),
      child: Column(children: [
        const SheetHandle(),
        Expanded(child: child),
      ]),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, this.chip});
  final String title;
  final Widget? chip;

  @override
  Widget build(BuildContext context) => SheetHeader(title: title, trailing: chip);
}

/// The zone of a parcel: its round plate (the colour and glyph of the badge on the map) and its name.
class ZoneTag extends StatelessWidget {
  const ZoneTag({super.key, required this.zone});
  final String zone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = zoneColor(zone);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Pal.ink, width: 2)),
        child: Center(child: GameIconView(zoneGlyph(zone), size: 15, tint: Colors.white)),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(zoneName(l, zone), maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.body.copyWith(fontWeight: FontWeight.w900, color: Color.lerp(c, Pal.ink, 0.5))),
      ),
    ]);
  }
}

/// Refreshes its subtree about every 150 ms (the coins and the construction picture change every tick).
class _Live extends StatefulWidget {
  const _Live({required this.builder});
  final Widget Function(BuildContext context) builder;

  @override
  State<_Live> createState() => _LiveState();
}

class _LiveState extends State<_Live> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

String _pct(double coverage) {
  final v = coverage.isFinite ? coverage : 1.0;
  return '${(math.min(v, 1.0) * 100).round()}%';
}

/// What a build / upgrade changes once it is finished: the need's coverage, the satisfaction, the residents and
/// the budget (all from `GameEngine.previewBuild`).
class _Effects extends StatelessWidget {
  const _Effects({required this.preview, required this.type, required this.engine});
  final BuildPreview preview;
  final BuildingTypeView type;
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = preview;
    final satBefore = p.satisfactionBefore.round();
    final satAfter = p.satisfactionAfter.round();
    final budget = p.budgetAfter - p.budgetBefore;
    final pop = engine.population;
    final popAfter = p.populationAfter.floor();
    Widget row(String label, Widget value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(label, style: DsText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w800, height: 1.25))),
            value,
          ]),
        );
    return HubCard(
      key: const ValueKey('build-effects'),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        row(needName(l, type.need), FromTo(from: _pct(p.coverageBefore), to: _pct(p.coverageAfter), better: p.coverageAfter > p.coverageBefore + 1e-6 ? true : null)),
        row(l.hubSatisfaction,
            FromTo(from: '$satBefore%', to: '$satAfter%', better: satAfter > satBefore ? true : (satAfter < satBefore ? false : null))),
        if (type.need == CityNeed.housing && popAfter != pop) row(l.cityPopulation, FromTo(from: '$pop', to: '$popAfter', better: popAfter > pop ? true : null)),
        if (budget.abs() >= 0.005)
          row(
            '',
            Text(l.bldBudgetPerSec(fmtSigned(budget)),
                style: DsText.number.copyWith(fontSize: 13, color: budget < 0 ? Ds.dangerText : Ds.money)),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------
// Build menu

/// Bottom sheet for an empty parcel: cards of the building types that fit it, the details and what-if of the picked one
/// and one confirm button that starts the construction.
class BuildMenu extends StatefulWidget {
  const BuildMenu({super.key, required this.engine, required this.parcel, this.preselect, this.onSpent});
  final GameEngine engine;
  final int parcel;

  /// Building type to pick when the menu opens (the advisor's "Show me").
  final String? preselect;
  final SpendCallback? onSpent;

  @override
  State<BuildMenu> createState() => _BuildMenuState();
}

class _BuildMenuState extends State<BuildMenu> {
  String? _sel;
  final GlobalKey _selKey = GlobalKey();
  bool _closing = false;

  GameEngine get engine => widget.engine;

  /// Only the types of the parcel's zone (and size) are offered; nothing else can be built here.
  List<BuildingTypeView> _fitting() => [
        for (final t in engine.typesForParcel(widget.parcel))
          if (engine.previewBuild(t.id, widget.parcel) != null) t,
      ];

  @override
  void initState() {
    super.initState();
    final fit = _fitting();
    final pre = widget.preselect;
    if (pre != null && fit.any((t) => t.id == pre)) {
      _sel = pre;
    } else {
      final open = fit.where((t) => t.unlocked).toList();
      _sel = (open.where((t) => t.canAfford).firstOrNull ?? open.firstOrNull ?? fit.firstOrNull)?.id;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 200), alignment: 0.5);
    });
  }

  void _confirm(BuildContext ctx, BuildingTypeView t) {
    final from = screenCenterOf(ctx);
    if (engine.startBuild(widget.parcel, t.id)) {
      if (from != null) widget.onSpent?.call(from, t.cost);
      _close();
    } else {
      setState(() {});
    }
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final h = buildSheetHeight(MediaQuery.of(context).size.height);
    final pv = engine.parcels[widget.parcel];
    return SheetPanel(
      height: h,
      child: _Live(
        builder: (context) {
          // the parcel got built some other way (the low-money ad carried the refused build out): the menu is done
          if (engine.parcels[widget.parcel].state != ParcelState.empty && !_closing) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _close();
            });
          }
          final fit = _fitting();
          final sel = fit.where((t) => t.id == _sel).firstOrNull;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _SheetHeader(title: l.buildHereTitle, chip: StatChip(pv.size == 'L' ? l.buildSizeL : l.buildSizeS, icon: GameIcon.fit)),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, end: 4, bottom: 6),
              child: Align(alignment: AlignmentDirectional.centerStart, child: ZoneTag(key: const ValueKey('build-zone'), zone: pv.zone)),
            ),
            if (fit.isEmpty)
              Expanded(child: Center(child: Text(l.buildNoTypes, textAlign: TextAlign.center, style: DsText.body.copyWith(color: Ds.textSecondary))))
            else ...[
              SizedBox(
                height: 118,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
                  itemCount: fit.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final t = fit[i];
                    return _TypeCard(
                      key: t.id == _sel ? _selKey : ValueKey('type-card-${t.id}'),
                      view: t,
                      selected: t.id == _sel,
                      onTap: () => setState(() => _sel = t.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Expanded(child: sel == null ? const SizedBox.shrink() : _Detail(engine: engine, parcel: widget.parcel, view: sel)),
              const LowMoneySlot(padding: EdgeInsets.only(top: 6)),
              const SizedBox(height: 8),
              if (sel != null) _ConfirmButton(view: sel, onTap: (ctx) => _confirm(ctx, sel)),
            ],
          ]);
        },
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({super.key, required this.view, required this.selected, required this.onTap});
  final BuildingTypeView view;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = view;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF3C4) : (t.unlocked ? Ds.surfaceRaised : const Color(0xFFEFE9DA)),
          borderRadius: BorderRadius.circular(Ds.rMd),
          border: Border.all(color: selected ? Pal.gold : Ds.hairline, width: selected ? 3 : Ds.strokeThin),
          boxShadow: selected ? null : Ds.shadowCard,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          AtlasImage(buildingSprite(t.id, 1), size: 52, grey: !t.unlocked, opacity: t.unlocked ? 1 : 0.7, fallback: GameIcon.build),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(buildingTypeName(l, t.id), style: DsText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w900, color: t.unlocked ? Ds.textPrimary : Ds.textSecondary)),
          ),
          if (t.unlocked)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const GameIconView(GameIcon.coin, size: 15),
              const SizedBox(width: 3),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(fmtNum(t.cost), style: DsText.number.copyWith(fontSize: 13, color: t.canAfford ? Ds.money : Ds.dangerText)),
                ),
              ),
            ])
          else
            const GameIconView(GameIcon.lock, size: 20, tint: Ds.textSecondary),
        ]),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.engine, required this.parcel, required this.view});
  final GameEngine engine;
  final int parcel;
  final BuildingTypeView view;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = view;
    final lv = t.levels.first;
    final preview = engine.previewBuild(t.id, parcel);
    return SingleChildScrollView(
      key: ValueKey('build-detail-${t.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(buildingTypeDesc(l, t.id), style: DsText.body.copyWith(fontSize: 13, color: Ds.textSecondary, height: 1.3)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          StatChip(l.bldServes(lv.capacity.round()), icon: GameIcon.manager),
          if (lv.upkeep > 0) StatChip(l.bldUpkeepPerSec(fmtRate(lv.upkeep)), icon: GameIcon.coin),
        ]),
        const SizedBox(height: 8),
        if (!t.unlocked)
          HubCard(
            key: const ValueKey('build-lock'),
            color: const Color(0xFFFFF0D6),
            border: Pal.orange,
            child: Row(children: [
              const GameIconView(GameIcon.lock, size: 26, tint: Pal.inkSoft),
              const SizedBox(width: 8),
              Expanded(child: Text(t.lockKey == null ? '' : l.lock_quests(t.lockQuests), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.2))),
            ]),
          )
        else if (preview != null)
          _Effects(preview: preview, type: t, engine: engine),
        // the "watch a video for free coins" button (it shows only when the player is short of coins); the
        // "You need X more" strip appears under the details after a tap on the grey build button
        if (t.unlocked && !t.canAfford) buildAdCoinsSlot(context),
      ]),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({required this.view, required this.onTap});
  final BuildingTypeView view;
  final void Function(BuildContext ctx) onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = view;
    return SizedBox(
      height: 56,
      child: Builder(
        builder: (ctx) => ChunkyButton(
          key: const ValueKey('build-confirm'),
          onTap: t.unlocked ? () => onTap(ctx) : null,
          color: Ds.primary,
          enabled: t.unlocked && t.canAfford,
          radius: Ds.rMd,
          child: t.unlocked
              ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.buildButton, style: DsText.button.copyWith(fontSize: 18)))),
                  const SizedBox(width: 10),
                  const GameIconView(GameIcon.coin, size: 24),
                  const SizedBox(width: 4),
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtNum(t.cost), style: DsText.button.copyWith(fontSize: 18)))),
                ])
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const GameIconView(GameIcon.lock, size: 22, tint: Colors.white),
                  const SizedBox(width: 6),
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(t.lockKey == null ? '' : l.lock_quests(t.lockQuests), style: const TextStyle(fontSize: 15)))),
                ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------
// Parcel sheet: a building going up (a couple of cosmetic seconds) or a finished one (upgrade)

/// Bottom sheet for a parcel that is not empty: a building that is going up shows its progress ring (builds are
/// instant for the economy, only the picture takes a couple of seconds: no waiting, no time, no speed-up); a finished
/// building shows its level and the next level (cost, capacity, effect).
class ParcelSheet extends StatefulWidget {
  const ParcelSheet({super.key, required this.engine, required this.parcel, this.onSpent, this.onMove});
  final VoidCallback? onMove;
  final GameEngine engine;
  final int parcel;
  final SpendCallback? onSpent;

  @override
  State<ParcelSheet> createState() => _ParcelSheetState();
}

class _ParcelSheetState extends State<ParcelSheet> {
  GameEngine get engine => widget.engine;

  void _act(BuildContext ctx, double cost, bool Function() action) {
    final from = screenCenterOf(ctx);
    if (action() && from != null) widget.onSpent?.call(from, cost);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final h = parcelSheetHeight(MediaQuery.of(context).size.height);
    return SheetPanel(height: h, child: _Live(builder: _content));
  }

  Widget _content(BuildContext context) {
    final l = AppLocalizations.of(context);
    final parcels = engine.parcels;
    if (widget.parcel < 0 || widget.parcel >= parcels.length || parcels[widget.parcel].type == null) {
      return Column(children: [_SheetHeader(title: l.buildHereTitle)]);
    }
    final pv = parcels[widget.parcel];
    final type = engine.buildingTypes.firstWhere((t) => t.id == pv.type);
    final busy = pv.state == ParcelState.building || pv.state == ParcelState.upgrading;
    final firstBuild = pv.state == ParcelState.building;
    final sprite = firstBuild ? 'site_${pv.size}' : buildingSprite(type.id, pv.level);
    final status = firstBuild
        ? l.parcelBuilding
        : (pv.state == ParcelState.upgrading ? l.parcelUpgrading(pv.level) : l.levelLabel(pv.level, pv.maxLevel));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SheetHeader(
        title: buildingTypeName(l, type.id),
        chip: StatChip(pv.size == 'L' ? l.buildSizeL : l.buildSizeS, icon: GameIcon.fit),
      ),
      Row(children: [
        AtlasImage(sprite, size: 84, fallback: GameIcon.build),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(status, key: const ValueKey('parcel-status'), style: DsText.heading),
            const SizedBox(height: 3),
            Text(buildingTypeDesc(l, type.id), maxLines: 3, overflow: TextOverflow.ellipsis, style: DsText.label.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
      if (!busy && widget.onMove != null && engine.moveCost(widget.parcel) != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('parcel-move'),
            onPressed: widget.onMove,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.open_with_rounded, size: 20, color: Ds.textPrimary),
            label: Text('${l.placeMove} · ${fmtNum(engine.moveCost(widget.parcel)!)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.ink)),
          ),
        ),
      const SizedBox(height: 8),
      Expanded(
        child: SingleChildScrollView(
          child: busy ? _progress(l, pv) : _upgrade(l, pv, type),
        ),
      ),
      const LowMoneySlot(padding: EdgeInsets.only(top: 6)),
    ]);
  }

  /// A construction is cosmetic (a couple of seconds, the capacity counts at once): the ring and a short status only.
  Widget _progress(AppLocalizations l, ParcelView pv) => HubCard(
        key: const ValueKey('parcel-progress'),
        child: Row(children: [
          ProgressRing(value: pv.progress, size: 80, child: OutlinedText('${(pv.progress * 100).floor()}%', size: 16)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(pv.state == ParcelState.building ? l.parcelBuilding : l.parcelUpgrading(pv.level),
                style: DsText.heading),
          ),
        ]),
      );

  Widget _upgrade(AppLocalizations l, ParcelView pv, BuildingTypeView type) {
    final cur = type.levels[(pv.level - 1).clamp(0, type.levels.length - 1)];
    if (!pv.canUpgrade) {
      return HubCard(
        key: const ValueKey('parcel-max'),
        color: const Color(0xFFE9F7EC),
        child: Row(children: [
          const DoneBadge(),
          const SizedBox(width: 10),
          Expanded(child: Text(l.maxLevel, style: DsText.heading.copyWith(color: Ds.money))),
          StatChip(l.bldServes(cur.capacity.round()), icon: GameIcon.manager),
        ]),
      );
    }
    final next = type.levels[pv.level];
    final preview = engine.previewBuild(type.id, widget.parcel);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.upgradeToLevel(pv.level + 1), style: DsText.heading),
      const SizedBox(height: 6),
      if (next.upkeep > 0) ...[
        Wrap(spacing: 6, runSpacing: 6, children: [StatChip(l.bldUpkeepPerSec(fmtRate(next.upkeep)), icon: GameIcon.coin)]),
        const SizedBox(height: 8),
      ],
      HubCard(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        child: Row(children: [
          Expanded(child: Text(l.bldCapacityLabel, style: DsText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w800))),
          FromTo(from: '${cur.capacity.round()}', to: '${next.capacity.round()}', better: true),
        ]),
      ),
      if (preview != null) ...[
        const SizedBox(height: 6),
        _Effects(preview: preview, type: type, engine: engine),
      ],
      if (!pv.canAffordUpgrade) buildAdCoinsSlot(context),
      const SizedBox(height: 10),
      SizedBox(
        height: 56,
        child: Builder(
          builder: (ctx) => ChunkyButton(
            key: const ValueKey('upgrade-confirm'),
            onTap: () => _act(ctx, pv.upgradeCost, () => engine.startUpgrade(widget.parcel)),
            color: Ds.primary,
            enabled: pv.canAffordUpgrade,
            radius: Ds.rMd,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.upgradeButton, style: DsText.button.copyWith(fontSize: 18)))),
              const SizedBox(width: 10),
              const GameIconView(GameIcon.coin, size: 24),
              const SizedBox(width: 4),
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtNum(pv.upgradeCost), style: DsText.button.copyWith(fontSize: 18)))),
            ]),
          ),
        ),
      ),
    ]);
  }
}
