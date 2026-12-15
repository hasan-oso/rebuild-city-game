import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/landmarks.dart' show LandmarkStatus;
import '../game/region.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'hub_tab_icons.dart';
import 'design.dart';
import 'hub_widgets.dart';
import 'council_texts.dart';
import 'charter_texts.dart' show pctText;
import 'district_managers.dart';
import 'landmark_emblem.dart';
import 'landmark_sprite.dart';
import 'landmark_texts.dart';
import 'new_term_sheet.dart';
import 'widgets.dart' show GameIconView;

/// The region map of the City hub (REWORK_PLAN 3.6): the five cities in a row of cards (stars, state, unlock
/// requirement), the region income bonus and the star milestones with their claim buttons.
class RegionTab extends StatefulWidget {
  const RegionTab({super.key, required this.engine});
  final GameEngine engine;

  @override
  State<RegionTab> createState() => _RegionTabState();
}

class _RegionTabState extends State<RegionTab> {
  String? _claimedText;

  GameEngine get engine => widget.engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cfg = engine.cfg.regionCfg;
    final st = engine.s.region;
    final firstReady = cfg.milestones.indexWhere((m) => st.totalStars >= m.stars && !st.claimedMilestones.contains(m.id));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const HubTabIcon(HubTabGlyph.region, size: 30),
        title: l.hubTabRegion,
        subtitle: l.hubSubRegion,
        accent: Pal.tealDark,
      ),
      HubPanel(
        tone: HubTone.gold,
        child: Row(children: [
          const GameIconView(GameIcon.star, size: 34, tint: Pal.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(
                l.regionStarsTotal(st.totalStars, cfg.maxStars),
                key: const ValueKey('region-stars-total'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
              ),
              const SizedBox(height: 5),
              HubBar(value: cfg.maxStars <= 0 ? 0 : st.totalStars / cfg.maxStars, color: Pal.goldDark, height: 11),
              const SizedBox(height: 5),
              Text(
                l.regionIncomeBonus(_pct(engine.regionIncomePct)),
                key: const ValueKey('region-income'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.cashDark, height: 1.2),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      if (engine.newTermEnabled) ...[
        _NewTermCard(
          engine: engine,
          onStarted: (text) => setState(() => _claimedText = text),
        ),
        const SizedBox(height: 8),
      ],
      for (final c in cfg.cities) ...[
        _CityCard(key: ValueKey('region-city-${c.id}'), engine: engine, def: c),
        const SizedBox(height: 8),
      ],
      if (engine.hasCity && engine.districtManagerSlots > 0) ...[
        DistrictManagersCard(engine: engine, onChanged: () => setState(() {})),
        const SizedBox(height: 8),
      ],
      if (engine.landmarksEnabled) ...[
        HubLabel(l.landmarkRegionStrip, icon: const GameIconView(GameIcon.hall, size: 20, tint: Pal.tealDark)),
        _LandmarkStrip(engine: engine),
      ],
      HubLabel(l.regionMilestonesTitle, icon: const GameIconView(GameIcon.trophy, size: 20, tint: Pal.gold)),
      for (var i = 0; i < cfg.milestones.length; i++) ...[
        _MilestoneRow(
          key: ValueKey('region-milestone-${cfg.milestones[i].id}'),
          milestone: cfg.milestones[i],
          stars: st.totalStars,
          claimed: st.claimedMilestones.contains(cfg.milestones[i].id),
          ready: st.totalStars >= cfg.milestones[i].stars && !st.claimedMilestones.contains(cfg.milestones[i].id),
          pulse: i == firstReady,
          onClaim: () {
            final r = engine.claimMilestone(cfg.milestones[i].id);
            if (r != null) setState(() => _claimedText = l.regionClaimToast(r.gems));
          },
        ),
        const SizedBox(height: 8),
      ],
      if (_claimedText != null)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            _claimedText!,
            key: const ValueKey('region-claim-toast'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.cashDark),
          ),
        ),
    ]);
  }

  static String _pct(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _CityCard extends StatelessWidget {
  const _CityCard({super.key, required this.engine, required this.def});
  final GameEngine engine;
  final RegionCityDef def;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cfg = engine.cfg.regionCfg;
    final st = engine.s.region;
    final rec = st.records[def.id];
    final idx = cfg.cities.indexOf(def);
    final playable = idx < engine.cfg.stageCount;
    final unlocked = st.isUnlocked(cfg, def.id);
    final finished = st.isFinished(def.id);
    final here = playable && st.activeCity == def.id && !finished;

    String state;
    Color stateColor;
    if (!playable) {
      state = l.regionComingSoon;
      stateColor = Pal.inkSoft;
    } else if (finished) {
      state = l.regionFinished;
      stateColor = Pal.cashDark;
    } else if (here) {
      state = l.regionHere;
      stateColor = Pal.tealDark;
    } else if (!unlocked) {
      state = l.regionLocked;
      stateColor = Pal.danger;
    } else {
      state = '';
      stateColor = Pal.ink;
    }
    String? need;
    if (!unlocked) {
      final missing = st.starsMissing(cfg, def.id);
      need = missing > 0 ? l.regionUnlockNeeds(missing) : (idx > 0 ? l.regionNeedsPrev : null);
    }
    final conds = [
      (l.regionStarFinish, rec?.finished ?? false),
      (l.regionStarGoals, rec?.goals ?? false),
      (regionMasteryText(l, def.id, def.mastery.id), rec?.mastery ?? false),
    ];
    return Semantics(
      container: true,
      label: '${regionCityName(l, def.id)}, ${l.regionStarsTotal(st.starsOf(def.id), cfg.maxStarsPerCity)}',
      child: HubPanel(
        focused: here,
        tone: finished ? HubTone.claim : (unlocked && playable ? HubTone.plain : HubTone.locked),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (!unlocked || !playable) ...[const GameIconView(GameIcon.lock, size: 20, tint: Pal.locked), const SizedBox(width: 6)],
            Expanded(
              child: Text(
                regionCityName(l, def.id),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: unlocked && playable ? Pal.ink : Pal.inkSoft, height: 1.2),
              ),
            ),
            for (var i = 0; i < cfg.maxStarsPerCity; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 2),
                child: GameIconView(GameIcon.star, size: 24, tint: i < st.starsOf(def.id) ? Pal.gold : Pal.locked),
              ),
          ]),
          if (state.isNotEmpty || need != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                [if (state.isNotEmpty) state, ?need].join(' - '),
                key: ValueKey('region-state-${def.id}'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: stateColor, height: 1.2),
              ),
            ),
          const SizedBox(height: 6),
          for (final c in conds)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                GameIconView(c.$2 ? GameIcon.check : GameIcon.lock, size: 16, tint: c.$2 ? Pal.cashDark : Pal.locked),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    c.$1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: c.$2 ? FontWeight.w800 : FontWeight.w700,
                      color: c.$2 ? Pal.ink : Pal.inkSoft,
                      height: 1.2,
                    ),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    super.key,
    required this.milestone,
    required this.stars,
    required this.claimed,
    required this.ready,
    required this.pulse,
    required this.onClaim,
  });
  final RegionMilestone milestone;
  final int stars;
  final bool claimed;
  final bool ready;
  final bool pulse;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final button = ChunkyButton(
      key: ValueKey('region-claim-${milestone.id}'),
      onTap: ready ? onClaim : null,
      enabled: ready,
      color: Ds.primary,
      radius: 14,
      height: 48,
      width: 100,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(claimed ? l.regionClaimed : l.regionClaim, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
      ),
    );
    return HubPanel(
      tone: ready ? HubTone.claim : (claimed ? HubTone.locked : HubTone.plain),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(children: [
        const GameIconView(GameIcon.star, size: 24, tint: Pal.gold),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              '${l.regionMilestoneStars(milestone.stars)} - ${l.regionMilestoneGems(milestone.gems)}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: claimed ? Pal.inkSoft : Pal.ink, height: 1.2),
            ),
            if (!claimed) ...[
              const SizedBox(height: 5),
              HubBar(value: milestone.stars <= 0 ? 1 : stars / milestone.stars, color: ready ? Pal.cashDark : Pal.goldDark, height: 8),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        ready ? HubPulse(active: pulse, child: button) : button,
      ]),
    );
  }
}

/// The landmarks that stand (or are being built) in the region, as a row of painted monuments.
class _LandmarkStrip extends StatelessWidget {
  const _LandmarkStrip({required this.engine});
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = [
      for (final d in engine.landmarkDefs)
        if (engine.landmarkStagesDone(d.id) > 0 || engine.landmarkStatus(d.id) == LandmarkStatus.building) d,
    ];
    if (shown.isEmpty) {
      return KeyedSubtree(
        key: const ValueKey('region-landmarks-none'),
        child: HubEmpty(icon: const GameIconView(GameIcon.hall, size: 28, tint: Pal.locked), text: l.landmarkRegionNone),
      );
    }
    return HubPanel(
      key: const ValueKey('region-landmarks'),
      padding: const EdgeInsets.all(8),
      child: Wrap(spacing: 6, runSpacing: 6, children: [
        for (final d in shown)
          Semantics(
            label: '${landmarkName(l, d.id)}, ${l.landmarkStage(engine.landmarkStagesDone(d.id), d.stageCount)}',
            child: LandmarkSpriteView(
              id: d.id,
              halo: LandmarkEmblem.haloColor(d.halo),
              stagesDone: engine.landmarkStagesDone(d.id),
              stages: d.stageCount,
              building: engine.landmarkStatus(d.id) == LandmarkStatus.building,
              width: 84,
              height: 70,
            ),
          ),
      ]),
    );
  }
}

/// The new term: how many were played, the permanent bonus, and (once every city is done) the way to the summary.
class _NewTermCard extends StatelessWidget {
  const _NewTermCard({required this.engine, required this.onStarted});
  final GameEngine engine;
  final void Function(String toast) onStarted;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ready = engine.canStartNewTerm;
    final nt = engine.cfg.newTermCfg!;
    final terms = engine.termsCompleted;
    final pct = nt.permanentIncomePct(terms);
    return HubPanel(
      key: const ValueKey('region-newterm'),
      tone: ready ? HubTone.claim : HubTone.plain,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.newTermCardTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink)),
        const SizedBox(height: 2),
        if (!ready)
          HubLockNote(l.newTermCardLocked)
        else
          Text(l.newTermCardReady, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.25)),
        if (terms > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l.newTermCardTerms(pctText(pct == pct.roundToDouble() ? pct.toInt().toString() : pct.toStringAsFixed(1)), terms),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.cashDark, height: 1.25),
            ),
          ),
        if (ready) ...[
          const SizedBox(height: 8),
          HubPulse(
            child: ChunkyButton(
              key: const ValueKey('newterm-open'),
              color: Pal.teal,
              height: 52,
              width: double.infinity,
              onTap: () async {
                final before = engine.earnedStars;
                final started = await NewTermSheet.show(context, engine);
                if (started) onStarted(l.newTermStartedToast(engine.earnedStars - before));
              },
              child: Text(l.newTermOpen, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
            ),
          ),
        ],
      ]),
    );
  }
}
