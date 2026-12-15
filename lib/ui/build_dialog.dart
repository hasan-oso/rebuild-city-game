import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/city.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'design.dart';
import 'low_money.dart';
import 'texts.dart';
import 'widgets.dart';

sealed class BuildExit {
  const BuildExit();
}

class BuildExitParcel extends BuildExit {
  const BuildExitParcel(this.parcel);
  final int parcel;
}

class BuildExitLane extends BuildExit {
  const BuildExitLane(this.lane);
  final int lane;
}

class BuildDialog extends StatefulWidget {
  const BuildDialog({
    super.key,
    required this.engine,
    required this.ads,
    required this.onWatchAd,
    this.initialTab = 0,
  });

  final GameEngine engine;
  final AdService ads;
  final Future<bool> Function(RewardedKind kind) onWatchAd;
  final int initialTab;

  @override
  State<BuildDialog> createState() => _BuildDialogState();
}

class _BuildDialogState extends State<BuildDialog> {
  late int _currentTab;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab.clamp(0, 2);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = widget.engine;
    final now = DateTime.now();
    final size = MediaQuery.sizeOf(context);
    final maxW = math.min(size.width * 0.94, 480.0);
    final maxH = math.min(size.height * 0.88, 660.0);

    return ListenableBuilder(
      listenable: e,
      builder: (context, _) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: maxW,
              height: maxH,
              decoration: BoxDecoration(
                color: Ds.surface,
                borderRadius: BorderRadius.circular(Ds.rLg + 2),
                border: Border.all(color: Ds.outline, width: Ds.strokeThick),
                boxShadow: Ds.shadowFloat,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Ds.rLg - 1),
                child: Column(
                  children: [
                    // --- Header ---
                    _buildHeader(context, l),

                    // --- Top Card: Free Upgrade for All ---
                    // plan 8.2: no ad card during the new player's grace (the one ad gate)
                    if (widget.ads.adsVisible) _buildFreeUpgradeCard(context, l, e, now),

                    const SizedBox(height: 6),

                    // --- Tabs Selector ---
                    _buildTabsRow(context, l, e),

                    // --- Tab Content ---
                    Expanded(
                      child: switch (_currentTab) {
                        0 => _buildBuildingsTab(context, l, e),
                        _ => _buildParcelsTab(context, l, e),
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, AppLocalizations l) {
    return Container(
      height: 52,
      padding: const EdgeInsetsDirectional.only(start: 14, end: 2),
      decoration: const BoxDecoration(color: Ds.night),
      child: Row(
        children: [
          const GameIconView(GameIcon.build, size: 24, tint: Colors.white),
          const SizedBox(width: Ds.s8),
          Expanded(
            child: Text(l.buildDialogTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.title.copyWith(color: Colors.white)),
          ),
          DsCloseButton(key: const ValueKey('build-dialog-close-button'), light: true, onTap: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  Widget _buildFreeUpgradeCard(
    BuildContext context,
    AppLocalizations l,
    GameEngine e,
    DateTime now,
  ) {
    final adsWatched = e.freeUpgradeAds;
    final underCap = e.hasAnyBuildingUnderCap;
    final canWatch = e.canWatchFreeUpgradeAd(now);

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Ds.night, Color(0xFF2C164D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(color: Ds.outline, width: Ds.strokeThin),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const GameIconView(GameIcon.star, size: 20, tint: Pal.goldLight),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.buildFreeUpgradeTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      l.buildFreeUpgradeSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE4D8FA),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: i < adsWatched
                        ? const Color(0xFF2E7D32)
                        : const Color(0x33FFFFFF),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: i < adsWatched ? Colors.greenAccent : Colors.white38,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: i < adsWatched
                        ? const GameIconView(GameIcon.check, size: 16, tint: Colors.white)
                        : Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
                if (i < 2)
                  Container(
                    width: 14,
                    height: 2.5,
                    color: i < adsWatched ? Colors.greenAccent : Colors.white24,
                  ),
              ],
              const Spacer(),
              if (!underCap)
                _infoChip(l.buildFreeUpgradeMaxCap)
              else
                ElevatedButton(
                  key: const ValueKey('build-free-upgrade-watch-button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Ds.gift,
                    foregroundColor: Ds.textPrimary,
                    disabledBackgroundColor: Ds.disabled,
                    disabledForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: const Size(90, Ds.touch),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ds.rMd - 4), side: const BorderSide(color: Ds.outline, width: Ds.strokeThin)),
                    elevation: 2,
                  ),
                  onPressed: canWatch
                      ? () async {
                          final ok = await widget.onWatchAd(RewardedKind.freeUpgradeAll);
                          if (ok && mounted) {
                            e.recordFreeUpgradeAdWatched(DateTime.now());
                            _toast(adsWatched == 2 ? l.buildFreeUpgradeDone : l.buildFreeUpgradeCounted);
                          }
                        }
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GameIconView(GameIcon.gift, size: 18, tint: Ds.textPrimary),
                      const SizedBox(width: 4),
                      Text(
                        l.buildFreeUpgradeWatch(adsWatched + 1),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x33000000),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFE0E0E0),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildTabsRow(BuildContext context, AppLocalizations l, GameEngine e) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      height: Ds.touch,
      decoration: BoxDecoration(
        color: Ds.surfaceSunken,
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
      ),
      child: Row(
        children: [
          _tabButton(0, l.buildTabBuildings, false),
          _tabButton(1, l.buildTabParcels, false),
        ],
      ),
    );
  }

  Widget _tabButton(int index, String label, bool badge) {
    final active = _currentTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _currentTab = index),
        child: Container(
          decoration: BoxDecoration(
            color: active ? Ds.night : Colors.transparent,
            borderRadius: BorderRadius.circular(Ds.rMd - 2),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? Colors.white : Ds.textSecondary,
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
              if (badge)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Pal.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Tab 0: Buildings to Upgrade ---
  Widget _buildBuildingsTab(BuildContext context, AppLocalizations l, GameEngine e) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            itemCount: e.lanes,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, lane) {
              if (!e.isUnlocked(lane)) return const SizedBox.shrink();
              final id = e.stageCfg.buildings[lane].id;
              final name = buildingName(l, id);
              final level = e.s.levels[lane];
              final cap = e.stageCfg.capOf(lane);
              final income = e.incomeRate(lane);
              final quote = e.quote(lane, BuyMode.one);
              final atCap = quote.atCap || level >= cap;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Pal.purpleLight.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: GameIconView(GameIcon.build, size: 22, tint: Pal.purpleDark),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Ds.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                l.levelLabel(level, cap),
                                style: const TextStyle(
                                  color: Ds.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '+${fmtNum(income)}/s',
                                style: const TextStyle(
                                  color: Ds.money,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (quote.gated)
                      Container(
                        key: ValueKey('build-gate-lane-$lane'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Ds.surfaceSunken, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          l.levelGateNeeds(quote.gateNeed - e.cityBuildingCount),
                          style: const TextStyle(color: Ds.textSecondary, fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      )
                    else if (atCap)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Ds.surfaceSunken,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          l.buildMaxLevel,
                          style: const TextStyle(
                            color: Ds.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else
                      ElevatedButton(
                        key: ValueKey('build-upgrade-lane-$lane-button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: quote.canAfford ? Ds.primary : Ds.disabled,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: const Size(64, Ds.touch),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: quote.canAfford ? 2 : 0,
                        ),
                        onPressed: () {
                          e.buy(lane, BuyMode.one);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GameIconView(GameIcon.coin, size: 14, tint: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              fmtNum(quote.cost),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const LowMoneySlot(padding: EdgeInsets.fromLTRB(10, 0, 10, 6)),
      ],
    );
  }

  // --- Tab 1: Empty Parcels ---
  Widget _buildParcelsTab(BuildContext context, AppLocalizations l, GameEngine e) {
    if (e.hasCity && e.parcels.isNotEmpty) {
      final parcels = e.parcels;
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        itemCount: parcels.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, idx) {
          final pv = parcels[idx];
          final isOwned = pv.districtOwned;
          final isEmpty = pv.state == ParcelState.empty;
          final zColor = zoneColor(pv.zone);
          final zGlyph = zoneGlyph(pv.zone);

          final zoneName = switch (pv.zone) {
            'housing' => l.buildZoneHousing,
            'care' => l.buildZoneCare,
            _ => l.buildZoneUtility,
          };

          if (isEmpty && isOwned) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).pop(BuildExitParcel(pv.index));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Colors.green.shade400, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: zColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: GameIconView(zGlyph, size: 22, tint: zColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${districtName(l, pv.district)} • #P${pv.index + 1}',
                                style: const TextStyle(
                                  color: Ds.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: zColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  zoneName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            l.buildEmptyParcelReady,
                            style: TextStyle(
                              color: Ds.money,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Ds.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop(BuildExitParcel(pv.index));
                      },
                      child: Text(
                        l.buildButton,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
            );
          } else if (!isOwned) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(Ds.rMd),
                border: Border.all(color: Ds.surfaceSunken, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Ds.surfaceSunken,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: GameIconView(GameIcon.lock, size: 20, tint: Ds.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${districtName(l, pv.district)} • #P${pv.index + 1}',
                          style: const TextStyle(
                            color: Ds.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l.buildParcelLocked,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          } else {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Ds.rMd),
                border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: zColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: GameIconView(zGlyph, size: 20, tint: zColor),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#P${pv.index + 1} • ${pv.type ?? ''}',
                          style: const TextStyle(
                            color: Ds.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l.levelLabel(pv.level, pv.maxLevel),
                          style: const TextStyle(
                            color: Ds.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        },
      );
    } else {
      final unbuiltLanes = <int>[];
      for (var i = 0; i < e.lanes; i++) {
        if (e.isUnlocked(i) && !e.isBuilt(i)) unbuiltLanes.add(i);
      }

      if (unbuiltLanes.isEmpty) {
        return Center(
          child: Text(
            l.buildNoEmptyParcels,
            style: const TextStyle(color: Ds.textSecondary, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        itemCount: unbuiltLanes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, idx) {
          final lane = unbuiltLanes[idx];
          final id = e.stageCfg.buildings[lane].id;
          final name = buildingName(l, id);
          final quote = e.quote(lane, BuyMode.one);

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Ds.rMd),
              border: Border.all(color: Colors.green.shade400, width: 2),
            ),
            child: Row(
              children: [
                const GameIconView(GameIcon.build, size: 24, tint: Ds.money),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Ds.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w900)),
                      Text(l.buildEmptyParcelReady, style: TextStyle(color: Ds.money, fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Ds.money,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop(BuildExitLane(lane));
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GameIconView(GameIcon.coin, size: 14, tint: Colors.white),
                      const SizedBox(width: 4),
                      Text(fmtNum(quote.cost), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
  }

}
