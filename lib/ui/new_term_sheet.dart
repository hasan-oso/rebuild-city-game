import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../game/new_term.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'charter_texts.dart';
import 'chunky.dart';
import 'city_widgets.dart';
import 'moments.dart';
import 'texts.dart';

/// "2 h 5 min" / "35 min" (play time of a term).
String termDuration(AppLocalizations l, double seconds) {
  final m = (seconds / 60).floor();
  final h = m ~/ 60;
  return h > 0 ? l.termDurationHm(h, m % 60) : l.termDurationM(math.max(1, m));
}

/// What the finished term looks like in numbers (existing data only): time, cities, stars, residents, and the
/// decisions that mattered (requests answered, storms weathered) when there were any.
List<MomentLine> termSummary(AppLocalizations l, GameEngine e, {bool forCity = false}) {
  final s = e.s;
  final storms = s.finaleStars.where((x) => x > 0).length;
  final cities = e.cfg.regionCfg.cities.length;
  final done = s.region.records.values.where((r) => r.finished).length;
  return [
    MomentLine(l.termSumTime, termDuration(l, s.newTerm.termSeconds), icon: const MomentIcon('ic_rent', GameIcon.clock)),
    if (!forCity) MomentLine(l.termSumCities, '$done/$cities', icon: const MomentIcon('land_sign', GameIcon.hall)),
    if (!forCity || s.region.totalStars > 0) MomentLine(l.termSumStars, '${s.region.totalStars}', icon: const MomentIcon('ui_star', GameIcon.star)),
    MomentLine(l.termSumResidents, fmtNum(s.life.maxPopulation), icon: const MomentIcon('ic_people', GameIcon.house)),
    if (s.reqAnswered > 0) MomentLine(l.termSumRequests, '${s.reqAnswered}', icon: const MomentIcon('ic_advisor', GameIcon.manager)),
    if (storms > 0) MomentLine(l.termSumStorms, '$storms', icon: const MomentIcon('ui_medal', GameIcon.shield)),
  ];
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// The new-term summary (REWORK_PLAN 3.6): what is kept, what starts over, the stars and the permanent bonus the term
/// gives, and the optional charter conditions (harder term, more stars). Returns true when the term was started.
class NewTermSheet extends StatefulWidget {
  const NewTermSheet({super.key, required this.engine});
  final GameEngine engine;

  static Future<bool> show(BuildContext context, GameEngine engine) async =>
      await showDialog<bool>(context: context, builder: (_) => NewTermSheet(engine: engine)) ?? false;

  @override
  State<NewTermSheet> createState() => _NewTermSheetState();
}

class _NewTermSheetState extends State<NewTermSheet> {
  final List<String> _picked = [];

  GameEngine get engine => widget.engine;
  NewTermConfig get nt => engine.cfg.newTermCfg!;

  /// Why [c] cannot be added now (null = it can; picked ones can always be removed).
  String? _blocked(AppLocalizations l, CharterCondition c) {
    if (_picked.contains(c.id)) return null;
    if (_picked.length >= engine.charterSlots) return l.newTermFull;
    if (_picked.any((p) => c.conflicts.contains(p))) return l.newTermConflict;
    return null;
  }

  double get _rewardPct => nt.charterRewardPct(_picked);

  Future<void> _start() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.newTermConfirmTitle),
        content: Text(l.newTermConfirmBody),
        actions: [
          TextButton(
            key: const ValueKey('newterm-confirm-no'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.newTermCancel),
          ),
          TextButton(
            key: const ValueKey('newterm-confirm-yes'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.newTermStart),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final tr = engine.startNewTerm(List.of(_picked));
    if (tr != null && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pre = engine.newTermPreview(_picked)!;
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 600;
    // the stars this term pays are computed from the charter it was played under; the picked one pays next term
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 14, vertical: tight ? 8 : 18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 760),
        child: ChunkyPanel(
          color: Pal.cream,
          radius: 26,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!tight) const MomentHero(icon: MomentIcon('ui_trophy', GameIcon.trophy), size: 84),
            Text(l.termCompleteTitle,
                key: const ValueKey('newterm-complete'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Pal.goldDark, height: 1.15)),
            Text(l.newTermTitle,
                key: const ValueKey('newterm-title'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.2)),
            const SizedBox(height: 6),
            Flexible(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  HubCard(
                    key: const ValueKey('newterm-summary'),
                    color: Colors.white,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(l.termSumTitle, style: _body(w: FontWeight.w900, s: 14)),
                      const SizedBox(height: 2),
                      for (final ln in termSummary(l, engine))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(children: [
                            if (ln.icon != null) ...[AtlasImage(ln.icon!.key, size: 22, fallback: ln.icon!.fallback), const SizedBox(width: 8)],
                            Expanded(child: Text(ln.label, style: _body())),
                            const SizedBox(width: 6),
                            Text(ln.value, textDirection: valueDirection(ln.value), style: _body(w: FontWeight.w900, s: 14, c: Pal.tealDark)),
                          ]),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  HubCard(
                    color: const Color(0xFFE6F6EA),
                    child: _block(l.newTermKeepsTitle, l.newTermKeepsBody, 'newterm-keeps'),
                  ),
                  const SizedBox(height: 6),
                  HubCard(
                    color: const Color(0xFFFDEBE4),
                    child: _block(l.newTermResetsTitle, l.newTermResetsBody, 'newterm-resets'),
                  ),
                  const SizedBox(height: 6),
                  HubCard(
                    color: const Color(0xFFFFF3C4),
                    border: Pal.gold,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.newTermStars(pre.totalStars, pre.regionStars, pre.completionStars),
                          key: const ValueKey('newterm-stars'), style: _body(w: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(l.newTermPermanent(pctText(_num(pre.permanentBefore)), pctText(_num(pre.permanentAfter))),
                          key: const ValueKey('newterm-permanent'), style: _body(c: Pal.cashDark)),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  HubCard(
                    key: const ValueKey('newterm-next'),
                    color: const Color(0xFFEAF3FF),
                    child: Row(children: [
                      const AtlasImage('land_sign', size: 40, fallback: GameIcon.hall),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.termNextCity(stageName(l, 0)), style: _body(w: FontWeight.w900, s: 14)),
                          Text(l.termNextHint, style: _body(c: Pal.ink.withValues(alpha: 0.75))),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Text(l.newTermCharterTitle, style: _body(w: FontWeight.w900, s: 14)),
                  Text(l.newTermCharterHint, style: _body(c: Pal.ink.withValues(alpha: 0.7))),
                  const SizedBox(height: 2),
                  Text(
                    '${l.newTermCharterSlots(_picked.length, engine.charterSlots)}  -  ${l.newTermCharterReward(pctText(_num(_rewardPct)))}',
                    key: const ValueKey('newterm-slots'),
                    style: _body(w: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  for (final c in nt.conditions.values) _condition(l, c),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: ChunkyButton(
                  key: const ValueKey('newterm-cancel'),
                  color: Pal.sand,
                  height: 52,
                  onTap: () => Navigator.pop(context, false),
                  child: Text(l.newTermCancel, style: _body(w: FontWeight.w900, s: 14)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ChunkyButton(
                  key: const ValueKey('newterm-start'),
                  color: Pal.teal,
                  height: 52,
                  onTap: _start,
                  child: Text(l.newTermStart,
                      textAlign: TextAlign.center, style: _body(w: FontWeight.w900, s: 14, c: Colors.white)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _block(String title, String body, String key) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: _body(w: FontWeight.w900, s: 14)),
        Text(body, key: ValueKey(key), style: _body()),
      ]);

  Widget _condition(AppLocalizations l, CharterCondition c) {
    final on = _picked.contains(c.id);
    final why = _blocked(l, c);
    final enabled = why == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        button: true,
        selected: on,
        enabled: enabled,
        child: InkWell(
          key: ValueKey('charter-${c.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: enabled ? () => setState(() => on ? _picked.remove(c.id) : _picked.add(c.id)) : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.55,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: HubCard(
                focused: on,
                border: on ? Pal.gold : null,
                child: Row(children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? Pal.cashDark : Pal.ink, width: 2.5)),
                    child: on
                        ? Center(child: Container(width: 12, height: 12, decoration: const BoxDecoration(shape: BoxShape.circle, color: Pal.cashDark)))
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(charterName(l, c.id), style: _body(w: FontWeight.w900, s: 14)),
                      Text(charterDesc(l, nt, c), style: _body()),
                      if (!enabled) Text(why, style: _body(c: Pal.ink.withValues(alpha: 0.7))),
                    ]),
                  ),
                  const SizedBox(width: 6),
                  Text(l.newTermCharterRewardChip(signedPct(_num(c.rewardPct))), textDirection: TextDirection.ltr, style: _body(w: FontWeight.w900, c: Pal.cashDark)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static TextStyle _body({FontWeight w = FontWeight.w700, double s = 12, Color c = Pal.ink}) =>
      TextStyle(fontSize: s, fontWeight: w, color: c, height: 1.25);
}
