import 'package:flutter/material.dart';

import '../art/emergency_art.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'disaster_banner.dart';
import 'moments.dart';
import 'texts.dart';

/// The crew icons of the emergency strip: every crew (at most four), busy ones with a ring of the time left.
List<CrewChipInfo> crewChips(GameEngine e) {
  final cs = e.crews;
  if (cs == null) return const [];
  return [
    for (final c in cs.crews.take(4)) CrewChipInfo(c.kind, c.idle ? null : (c.left / (c.total <= 0 ? 1 : c.total)).clamp(0.0, 1.0)),
  ];
}

/// What the emergency strip shows right now, or null when nothing is going on: the played finale (its phase, the wave,
/// the countdown) or the most urgent small incident. [unit] formats nothing; texts come from [l].
DisasterInfo? emergencyInfo(GameEngine e, AppLocalizations l) {
  final d = e.disaster.active;
  final cs = e.crews;
  if (d != null && d.played) {
    final f = e.cfg.play!.finale;
    final String phase;
    final String msg;
    final int secs;
    switch (d.phase.name) {
      case 'warning':
        phase = 'warning';
        msg = disasterWarning(l, d.type);
        secs = d.phaseRemaining.ceil();
      case 'preparation':
        phase = 'preparation';
        msg = l.finalePrep((f.picks + d.extraPicks).toString(), d.picks.length.toString());
        secs = d.phaseRemaining.ceil();
      case 'impact':
        phase = 'impact';
        msg = l.finaleWave(((d.wave < 0 ? 0 : d.wave) + 1).toString(), f.waves.toString());
        secs = d.phaseRemaining.ceil();
      default:
        phase = 'recovery';
        msg = disasterWarning(l, d.type);
        secs = 0;
    }
    return DisasterInfo(
      id: 'finale-${d.type}',
      kind: d.type,
      phase: phase,
      warningMessage: msg,
      secondsRemaining: phase == 'recovery' ? null : secs,
      crews: phase == 'impact' ? crewChips(e) : const [],
      canOfferHelp: phase == 'impact' && e.emergencyCrewOffer,
      onHelpClaimed: e.grantEmergencyCrew,
    );
  }
  if (cs != null && cs.incidents.isNotEmpty) {
    final open = cs.incidents.toList()..sort((a, b) => a.left.compareTo(b.left));
    final first = open.first;
    final free = cs.idleCrews.isNotEmpty;
    return DisasterInfo(
      id: 'incident-${first.id}',
      kind: 'incident',
      phase: 'incident:${first.kind}',
      warningMessage: free ? l.emgSendCrew : l.emgCrewsBusy,
      secondsRemaining: first.left.ceil(),
      crews: crewChips(e),
      canOfferHelp: e.emergencyCrewOffer,
      onHelpClaimed: e.grantEmergencyCrew,
    );
  }
  return null;
}

/// The preparation tray of the played finale: four options (two may be picked), a line that says what the last one
/// does and the "Ready" button. A targeted option (barrier, generator) asks for a building on the map.
class FinaleTray extends StatelessWidget {
  const FinaleTray({super.key, required this.engine, required this.pick, required this.focus});
  final GameEngine engine;

  /// The option waiting for a building (the map highlights them), null when none.
  final ValueNotifier<String?> pick;

  /// The option whose description is shown.
  final ValueNotifier<String?> focus;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = engine.disaster.active;
    final f = engine.cfg.play?.finale;
    if (d == null || !d.played || f == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([engine, pick, focus]),
      builder: (context, _) {
        final picks = d.picks;
        final full = picks.length >= f.picks + d.extraPicks;
        final fo = focus.value;
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(18)),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 48,
              child: Row(children: [
                for (final o in f.options) ...[
                  if (o != f.options.first) const SizedBox(width: 6),
                  Expanded(child: _Opt(key: ValueKey('finale-opt-$o'), option: o, picked: picks.containsKey(o), waiting: pick.value == o, disabled: full && !picks.containsKey(o), onTap: () => _tap(o))),
                ],
              ]),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 48,
              child: Row(children: [
                Expanded(
                  child: Text(
                    pick.value != null ? l.finalePickParcel : (fo == null ? l.finaleDescDefault : finaleOptionDesc(l, fo)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1, shadows: [Shadow(blurRadius: 3, color: Colors.black87)]),
                  ),
                ),
                const SizedBox(width: 8),
                ChunkyButton(
                  key: const ValueKey('finale-ready'),
                  onTap: () => engine.finaleReady(),
                  color: Pal.cash,
                  height: 48,
                  width: 104,
                  child: Text(l.finaleReady, maxLines: 1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ]),
            ),
          ],
        ));
      },
    );
  }

  void _tap(String o) {
    final d = engine.disaster.active;
    if (d == null) return;
    focus.value = o;
    if (d.picks.containsKey(o)) {
      engine.choosePrep(o);
      pick.value = null;
      return;
    }
    if (o == 'barrier' || o == 'generator') {
      if (d.picks.length >= engine.cfg.play!.finale.picks + d.extraPicks) return;
      pick.value = pick.value == o ? null : o;
      return;
    }
    pick.value = null;
    engine.choosePrep(o);
  }
}

class _Opt extends StatelessWidget {
  const _Opt({super.key, required this.option, required this.picked, required this.waiting, required this.disabled, required this.onTap});
  final String option;
  final bool picked, waiting, disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: ChunkyButton(
        onTap: onTap,
        color: picked ? Pal.cash : (waiting ? Pal.adBadge : const Color(0xFF4527A0)),
        height: 48,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 22, height: 22, child: CustomPaint(painter: EmergencyBadgePainter(option, ring: false))),
            FittedBox(fit: BoxFit.scaleDown, child: Text(finaleOptionName(l, option), maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white))),
          ],
        ),
      ),
    );
  }
}

/// The finale result as a BIG moment: the storm is over, the stars pop in one by one, the hits stopped, the reward.
BigMoment finaleMoment(AppLocalizations l, {required int stars, required int saved, required int total, required double reward}) => BigMoment(
      id: 'finale',
      kind: BigKind.disaster,
      title: l.finaleResultTitle,
      hero: const MomentIcon('ui_medal', GameIcon.shield),
      side: const [MomentIcon('ic_happy', GameIcon.star), MomentIcon('ic_people', GameIcon.house)],
      stars: stars.clamp(0, 3),
      body: l.finaleResultSaved(saved.toString(), total.toString()),
      reward: reward,
      buttonLabel: l.finaleResultOk,
      accent: Pal.teal,
    );

/// The result of a played finale ([finaleMoment] in a [BigMomentDialog]; the continue button keeps its old key).
class FinaleResultDialog extends StatelessWidget {
  const FinaleResultDialog({super.key, required this.stars, required this.saved, required this.total, required this.reward});
  final int stars, saved, total;
  final double reward;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.finaleStars(stars.toString()),
      child: BigMomentDialog(
        continueKey: const ValueKey('finale-result-ok'),
        moment: finaleMoment(l, stars: stars, saved: saved, total: total, reward: reward),
      ),
    );
  }
}
