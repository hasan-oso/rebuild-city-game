import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'manager_avatar.dart';
import 'texts.dart';
import 'widgets.dart';

/// Opens the manager picker sheet for a building lane.
Future<void> showManagerPicker(
  BuildContext context, {
  required GameEngine engine,
  required int lane,
  void Function(String)? onToast,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ManagerPickerSheet(
      engine: engine,
      lane: lane,
      onToast: onToast,
    ),
  );
}

class ManagerPickerSheet extends StatelessWidget {
  const ManagerPickerSheet({
    super.key,
    required this.engine,
    required this.lane,
    this.onToast,
  });

  final GameEngine engine;
  final int lane;
  final void Function(String)? onToast;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = engine.s;
    final bldId = engine.bld(lane).id;
    final bldName = buildingName(l, bldId);

    final allManagers = engine.cfg.managers.managers;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: Pal.sand,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Pal.curb,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 12),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l.managerPickerTitle}: $bldName',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Pal.ink,
                            fontFamily: 'Cairo',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.mgrIncomeBoost((engine.managerBoostFor(engine.cfg.managers.managers.first.id) * 100).round()),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Pal.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    key: const ValueKey('manager-picker-close-button'),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Pal.panel,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: GameIconView(GameIcon.close, size: 18, tint: Pal.inkSoft),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Pal.curb),

            // Managers list
            Flexible(
              child: ListView.separated(
                key: const ValueKey('manager-picker-list'),
                padding: const EdgeInsets.all(12),
                itemCount: allManagers.length,
                separatorBuilder: (_, index) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final def = allManagers[i];
                  // every manager is on the team from the start; their strength comes from the council now
                  final boostPct = (engine.managerBoostFor(def.id) * 100).round();
                  final assignedLane = s.assignedManagers.indexOf(def.id);
                  final isAssignedHere = assignedLane == lane;
                  final isAssignedElsewhere = assignedLane != -1 && !isAssignedHere;

                  final String statusText;
                  final Color statusBg;
                  final Color statusFg;
                  if (isAssignedHere) {
                    statusText = l.managerAssignedHere;
                    statusBg = Pal.green.withValues(alpha: 0.18);
                    statusFg = Pal.green;
                  } else if (isAssignedElsewhere) {
                    statusText = l.managerAssignedTo(buildingName(l, engine.bld(assignedLane).id));
                    statusBg = Pal.orange.withValues(alpha: 0.18);
                    statusFg = Pal.orange;
                  } else {
                    statusText = l.managerFree;
                    statusBg = Pal.teal.withValues(alpha: 0.18);
                    statusFg = Pal.teal;
                  }
                  final (String keyPart, Color color, String label, bool unassign) = isAssignedHere
                      ? ('unassign', Pal.red, l.unassignManager, true)
                      : isAssignedElsewhere
                          ? ('swap', Pal.orange, l.swapManager, false)
                          : ('assign', Pal.teal, l.assignManager, false);

                  return Container(
                    key: ValueKey('picker-item-${def.id}'),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isAssignedHere ? Pal.green : Pal.curb, width: isAssignedHere ? 2 : 1),
                    ),
                    child: Row(
                      children: [
                        ManagerAvatar(spec: AvatarSpec.fromJson(def.avatar), size: 44, found: true, lively: true),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizedManagerName(l, def.id),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Pal.ink),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '+$boostPct%',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.green),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                                child: Text(
                                  statusText,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: statusFg),
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChunkyButton(
                          key: ValueKey('manager-picker-$keyPart-${def.id}'),
                          color: color,
                          height: 48,
                          radius: 10,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onTap: () {
                            if (unassign) {
                              engine.unassignManager(lane);
                              onToast?.call(l.managerUnassignedToast);
                            } else {
                              engine.assignManager(def.id, lane);
                              onToast?.call(l.managerAssignedToast);
                            }
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
