import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'city_widgets.dart';
import 'texts.dart';

/// District managers (council `svc_districts`): one row per owned district, a seat each up to the council's limit.
/// A seated manager lifts the shops and services of his district (see engine `_districtBoost`).
class DistrictManagersCard extends StatelessWidget {
  const DistrictManagersCard({super.key, required this.engine, required this.onChanged});
  final GameEngine engine;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final slots = engine.districtManagerSlots;
    final owned = [for (final d in engine.districts) if (d.owned) d];
    final pct = (engine.managerBoostFor(engine.cfg.managers.managers.first.id) * 100).round().toString();
    return HubCard(
      key: const ValueKey('district-managers'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.districtMgrTitle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Pal.ink)),
        Text(l.districtMgrSeats(engine.districtManagersSeated, slots), key: const ValueKey('district-seats'), style: _small(w: FontWeight.w800)),
        Text(l.districtMgrEffect(pct), style: _small()),
        const SizedBox(height: 4),
        for (final d in owned)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: InkWell(
              key: ValueKey('district-seat-${d.id}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pick(context, d.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Pal.sand,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Pal.curb, width: 1.5),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(districtName(l, d.id), style: _small(w: FontWeight.w900, s: 13)),
                        Text(
                          engine.districtManagerOf(d.id) == null
                              ? l.districtMgrEmptySeat
                              : localizedManagerName(l, engine.districtManagerOf(d.id)!),
                          style: _small(),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _pick(BuildContext context, String district) async {
    final l = AppLocalizations.of(context);
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 640),
          child: ChunkyPanel(
            color: Pal.cream,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.districtMgrPick(districtName(l, district)),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Pal.ink)),
              const SizedBox(height: 6),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  if (engine.districtManagerOf(district) != null)
                    _row(ctx, l.districtMgrRemove, '', key: 'seat-remove'),
                  for (final m in engine.cfg.managers.managers)
                    _row(ctx, localizedManagerName(l, m.id), m.id, key: 'seat-${m.id}', note: _elsewhere(l, m.id, district)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
    if (picked == null) return;
    final ok = engine.seatDistrictManager(district, picked.isEmpty ? null : picked);
    if (!ok && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.districtMgrFull)));
    }
    onChanged();
  }

  String? _elsewhere(AppLocalizations l, String id, String district) {
    for (final e in engine.s.districtMgr.entries) {
      if (e.value == id && e.key != district) return l.districtMgrElsewhere(districtName(l, e.key));
    }
    return null;
  }

  Widget _row(BuildContext ctx, String text, String value, {required String key, String? note}) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: InkWell(
          key: ValueKey(key),
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.pop(ctx, value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Pal.curb, width: 1.5)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(text, style: _small(w: FontWeight.w900, s: 13)),
                if (note != null) Text(note, style: _small()),
              ]),
            ),
          ),
        ),
      );

  static TextStyle _small({FontWeight w = FontWeight.w700, double s = 12}) =>
      TextStyle(fontSize: s, fontWeight: w, color: Pal.ink, height: 1.25);
}
