// The BIG moments of the game as data (round 9). One place, so the home screen and the screenshot tests show the same card.
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../audio/sfx.dart';
import '../game/engine.dart';
import '../game/mayor_achievements.dart';
import '../l10n/gen/app_localizations.dart';
import 'landmark_sprite.dart';
import 'landmark_texts.dart';
import 'moments.dart';
import 'new_term_sheet.dart';
import 'retention_texts.dart';
import 'texts.dart';

/// A district was bought: "New district!" and its name.
BigMoment districtMoment(AppLocalizations l, String id) => BigMoment(
      id: 'district-$id',
      kind: BigKind.district,
      title: l.momentDistrictTitle,
      subtitle: districtName(l, id),
      body: l.momentDistrictBody,
      hero: const MomentIcon('land_sign', GameIcon.hall),
      side: const [MomentIcon('site_L', GameIcon.build), MomentIcon('ic_house', GameIcon.house)],
      accent: Pal.teal,
    );

/// The last stage of a landmark was finished.
BigMoment landmarkMoment(AppLocalizations l, String id, {int stages = 1}) => BigMoment(
      id: 'landmark-$id',
      kind: BigKind.landmark,
      title: l.momentLandmarkTitle,
      subtitle: landmarkName(l, id),
      body: l.momentLandmarkBody,
      hero: const MomentIcon('ui_trophy', GameIcon.trophy),
      heroWidget: LandmarkSpriteView(id: id, halo: Pal.gold, stagesDone: stages, stages: stages, width: 150, height: 112),
      side: const [MomentIcon('ui_star', GameIcon.star), MomentIcon('ui_trophy', GameIcon.trophy)],
    );

/// The mayor reached rank [index] of [cfg].
BigMoment rankMoment(AppLocalizations l, MayorConfig cfg, int index) => BigMoment(
      id: 'rank-$index',
      kind: BigKind.rank,
      title: l.momentRankTitle,
      subtitle: mayorRankName(l, cfg.ranks[index].id),
      body: l.momentRankBody,
      hero: const MomentIcon('ui_medal', GameIcon.crown),
      side: const [MomentIcon('ui_trophy', GameIcon.trophy), MomentIcon('ui_star', GameIcon.star)],
      accent: Pal.purpleLight,
    );

/// A city (stage) was finished: the chest, what it was, the term so far, what comes next.
BigMoment cityMoment(AppLocalizations l, GameEngine engine, int stage, {required bool last}) => BigMoment(
      id: 'stage-$stage',
      kind: BigKind.city,
      title: last ? l.gameCompleteTitle : l.stageCompleteTitle(stage + 1),
      hero: const MomentIcon('ui_chest_open', GameIcon.trophy),
      side: const [MomentIcon('ui_star', GameIcon.star), MomentIcon('ic_people', GameIcon.house)],
      body: last ? l.gameCompleteBody : l.stageCompleteNext(stageName(l, stage + 1)),
      lines: termSummary(l, engine, forCity: true),
      sound: Sfx.stage,
    );
