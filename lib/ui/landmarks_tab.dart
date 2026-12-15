import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../game/landmarks.dart';
import '../l10n/gen/app_localizations.dart';
import 'challenge_texts.dart' show clockText;
import 'challenges_tab.dart' show RunAd;
import 'chunky.dart';
import 'hub_tab_icons.dart';
import 'hub_widgets.dart';
import 'landmark_emblem.dart';
import 'landmark_sprite.dart';
import 'landmark_texts.dart';

/// The landmarks of the region (REWORK_PLAN 3.6): a card per landmark with its emblem, its aura, the stage in progress,
/// the price written on the button, a gems speed-up and, for long stages, a rewarded speed-up written before the ad.
class LandmarksTab extends StatefulWidget {
  const LandmarksTab({super.key, required this.engine, this.ads, this.runAd});
  final GameEngine engine;
  final AdService? ads;
  final RunAd? runAd;

  @override
  State<LandmarksTab> createState() => _LandmarksTabState();
}

class _LandmarksTabState extends State<LandmarksTab> {
  String? _note;
  bool _busy = false;
  GameEngine get engine => widget.engine;

  Future<void> _start(AppLocalizations l, String id) async {
    final r = engine.startLandmark(id);
    setState(() {
      _note = switch (r) {
        LandmarkBuy.noGems => l.landmarkNeedGems,
        LandmarkBuy.tooMany => l.landmarkBusy,
        _ => null,
      };
    });
  }

  Future<void> _adSpeed(String id) async {
    if (_busy || widget.runAd == null) return;
    setState(() => _busy = true);
    final ok = await widget.runAd!(RewardedKind.incomeBoost);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) engine.applyLandmarkAdSpeedUp(id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final defs = engine.landmarkDefs;
    // open and building ones first, locked ones after, each group in config order
    int rank(LandmarkDef d) => switch (engine.landmarkStatus(d.id)) {
          LandmarkStatus.building => 0,
          LandmarkStatus.available => 1,
          LandmarkStatus.complete => 2,
          LandmarkStatus.locked => 3,
        };
    final sorted = [...defs]..sort((a, b) => rank(a).compareTo(rank(b)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const HubTabIcon(HubTabGlyph.landmarks, size: 30),
        title: l.landmarksTitle,
        subtitle: l.hubSubLandmarks,
        accent: Pal.tealDark,
      ),
      if (_note != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(_note!, key: const ValueKey('landmark-note'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.danger)),
        ),
      for (final d in sorted) ...[
        _LandmarkCard(
          key: ValueKey('landmark-${d.id}'),
          engine: engine,
          def: d,
          canAd: widget.ads != null && widget.runAd != null && !_busy && widget.ads!.rewardedStatusFor(RewardedKind.incomeBoost) == RewardedStatus.ready,
          onStart: () => _start(l, d.id),
          onAd: () => _adSpeed(d.id),
        ),
        const SizedBox(height: 8),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
        child: Text(l.landmarksIntro, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25)),
      ),
    ]);
  }
}

class _LandmarkCard extends StatelessWidget {
  const _LandmarkCard({super.key, required this.engine, required this.def, required this.canAd, required this.onStart, required this.onAd});
  final GameEngine engine;
  final LandmarkDef def;
  final bool canAd;
  final VoidCallback onStart, onAd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final st = engine.landmarkStatus(def.id);
    final done = engine.landmarkStagesDone(def.id);
    final halo = LandmarkEmblem.haloColor(def.halo);
    final offer = engine.landmarkOffer(def.id);
    final locked = st == LandmarkStatus.locked;
    String? status;
    Color statusColor = Pal.inkSoft;
    switch (st) {
      case LandmarkStatus.complete:
        status = l.landmarkComplete;
        statusColor = Pal.cashDark;
      case LandmarkStatus.building:
        status = l.landmarkBuilding(clockText(engine.landmarkRemaining(def.id)));
        statusColor = Pal.tealDark;
      case LandmarkStatus.locked:
        status = l.landmarkLockedStars(engine.landmarkStarsMissing(def.id));
        statusColor = Pal.danger;
      case LandmarkStatus.available:
        status = null;
    }
    return Semantics(
      container: true,
      label: '${landmarkName(l, def.id)}, ${l.landmarkStage(done, def.stageCount)}',
      child: HubPanel(
        tone: locked ? HubTone.locked : (st == LandmarkStatus.complete ? HubTone.gold : HubTone.plain),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LandmarkSpriteView(
              id: def.id,
              halo: halo,
              stagesDone: done,
              stages: def.stageCount,
              building: st == LandmarkStatus.building,
              locked: locked,
              progress: st == LandmarkStatus.building && done < def.stageCount && def.stages[done].workSeconds > 0
                  ? 1 - engine.landmarkRemaining(def.id) / def.stages[done].workSeconds
                  : null,
              width: 92,
              height: 82,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(landmarkName(l, def.id), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: locked ? Pal.inkSoft : Pal.ink, height: 1.2)),
                const SizedBox(height: 4),
                HubSteps(done: done, total: def.stageCount, color: st == LandmarkStatus.complete ? Pal.goldDark : Pal.cash),
                const SizedBox(height: 3),
                Text(l.landmarkStage(done, def.stageCount), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft)),
                const SizedBox(height: 2),
                Text(landmarkAura(l, def.id), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.ink, height: 1.2)),
              ]),
            ),
          ]),
          if (status != null) ...[
            const SizedBox(height: 6),
            if (locked)
              HubLockNote(status)
            else
              Align(alignment: AlignmentDirectional.centerStart, child: HubTag(status, color: statusColor, icon: st == LandmarkStatus.complete ? GameIcon.check : null)),
          ],
          if (st == LandmarkStatus.available && offer != null) ...[
            const SizedBox(height: 6),
            Text(
              l.landmarkBuildTime(clockText(offer.workSeconds.toDouble())),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft),
            ),
            const SizedBox(height: 6),
            ChunkyButton(
              key: ValueKey('landmark-start-${def.id}'),
              height: 54,
              width: double.infinity,
              color: Pal.teal,
              onTap: onStart,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(l.landmarkStart(offer.stage), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
                Text(
                  offer.gems > 0 ? l.landmarkCostBoth(fmtNum(offer.coins), offer.gems) : l.landmarkCostCoins(fmtNum(offer.coins)),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
                ),
              ]),
            ),
          ],
          if (st == LandmarkStatus.building) ...[
            const SizedBox(height: 8),
            ChunkyButton(
              key: ValueKey('landmark-gems-${def.id}'),
              height: 48,
              width: double.infinity,
              color: const Color(0xFFD9822B),
              onTap: () => engine.speedUpLandmarkWithGems(def.id),
              child: Text(
                l.landmarkSpeedGems(engine.landmarkSpeedUpGems(def.id) ?? 0),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white, height: 1.05),
              ),
            ),
            if (canAd && engine.landmarkAdSpeedUpOffered(def.id)) ...[
              const SizedBox(height: 6),
              HubWatchButton(
                buttonKey: ValueKey('landmark-ad-${def.id}'),
                label: l.landmarkSpeedAd(engine.landmarkAdCutSeconds ~/ 60),
                onTap: onAd,
              ),
            ],
          ],
        ]),
      ),
    );
  }
}
