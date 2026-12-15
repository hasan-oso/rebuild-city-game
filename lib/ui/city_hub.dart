import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/city.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'ad_coins_button.dart';
import 'ad_coins_host.dart';
import 'atlas_image.dart';
import 'bottom_bar.dart' show RedDot;
import 'chunky.dart';
import 'feel.dart';
import 'city_widgets.dart';
import 'low_money.dart';
import '../ads/ad_service.dart' show AdService, RewardedKind, RewardedStatus;
import 'calendar_tab.dart';
import 'challenges_tab.dart';
import 'hub_tab_icons.dart';
import 'design.dart';
import 'hub_widgets.dart';
import 'landmarks_tab.dart';
import 'rank_tab.dart';
import 'region_tab.dart';
import 'visitor_card.dart';
import 'texts.dart';
import 'widgets.dart';

/// Pages of the City Hub. They live in four sections of the bottom bar (see [HubSection]).
enum HubTab {
  overview,
  indicators,
  needs,
  region,
  challenges,
  landmarks,
  calendar,
  rank;

  // Backwards compatibility aliases
  static const HubTab status = HubTab.overview;
  static const HubTab buildings = HubTab.overview;
  static const HubTab land = HubTab.overview;
  static const HubTab policy = HubTab.overview;
  static const HubTab goals = HubTab.overview;
}

/// The four sections of the hub's one navigation row, and the pages each one holds (a switch above the page picks one).
enum HubSection {
  city([HubTab.overview, HubTab.indicators, HubTab.needs]),
  goals([HubTab.challenges, HubTab.calendar]),
  collection([HubTab.landmarks, HubTab.rank]),
  region([HubTab.region]);

  const HubSection(this.tabs);
  final List<HubTab> tabs;

  /// The section a page belongs to (every deep link to a [HubTab] lands in its section).
  static HubSection of(HubTab t) => values.firstWhere((s) => s.tabs.contains(t));
}

/// What the hub asks the home screen to do on the map once it closed (the hub itself is a dialog above the map).
sealed class HubExit {
  const HubExit();
}

/// Open the build menu for [type] on [parcel] (null = no free parcel: the home screen explains).
class HubBuild extends HubExit {
  const HubBuild(this.type, {this.parcel});
  final String type;
  final int? parcel;
}

/// Open the parcel sheet (upgrade) of the building on [parcel].
class HubUpgrade extends HubExit {
  const HubUpgrade(this.parcel);
  final int parcel;
}

/// Open the Land dialog (optionally on [district]).
class HubLand extends HubExit {
  const HubLand([this.district]);
  final String? district;
}

/// Open the trophies / the chronicle (they moved here from the top row of the main screen).
class HubTrophies extends HubExit {
  const HubTrophies();
}

class HubChronicle extends HubExit {
  const HubChronicle();
}

/// Gets the screen point of the button that just spent [cost] coins (the home screen flies coins from the counter).
typedef SpendCallback = void Function(Offset from, double cost);

/// Slot of the "free coins" rewarded-video button: shown by the build menu / parcel sheet when the player cannot
/// afford what they picked and in the hub header (hidden by the button itself in the first-session grace window).
Widget buildAdCoinsSlot(BuildContext context) {
  if (!AdCoinsHost.ready) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: AdCoinsButton(
      engine: AdCoinsHost.engine!,
      ads: AdCoinsHost.ads!,
      runAd: AdCoinsHost.runAd!,
      onClaimed: AdCoinsHost.onClaimed,
      height: 52,
    ),
  );
}

const Color _urgentBg = Color(0xFFFFE3DC);
const Color _soonBg = Color(0xFFFFF0D6);
const Color _okBg = Color(0xFFE9F7EC);

/// The City Hub (the Mayor's board): a title row, the page of the chosen section and ONE row of navigation at the bottom
/// (City, Goals, Collection, Region). A section with more than one page has a small switch above its page:
/// - City: Overview (gauge, visitor, problems, advice), Indicators, Needs.
/// - Goals: daily Challenges, the Daily calendar.
/// - Collection: Landmarks, mayor Rank and medals.
/// - Region: the five cities, the stars and the milestones.
/// A section with something to claim wears a red dot or a count; opened without a page ([autoTab]) the hub starts on the
/// first of them (City when none).
class CityHub extends StatefulWidget {
  const CityHub({
    super.key,
    required this.engine,
    this.tab = HubTab.overview,
    this.autoTab = false,
    this.focusProblem,
    this.onSpent,
    this.ads,
    this.runAd,
    this.clock,
  });

  final GameEngine engine;

  /// "Now" for the calendar (tests inject it; null = the device clock).
  final DateTime Function()? clock;

  /// For the rewarded offers inside the tabs (double a challenge reward); null in tests that do not need ads.
  final AdService? ads;
  final RunAd? runAd;
  final HubTab tab;

  /// No page was asked for: open on the section that has something to claim (the City otherwise).
  final bool autoTab;

  /// Problem id to scroll to and highlight on the Overview tab.
  final String? focusProblem;
  final SpendCallback? onSpent;

  @override
  State<CityHub> createState() => _CityHubState();
}

class _CityHubState extends State<CityHub> {
  late HubTab _tab = _available(widget.autoTab && widget.focusProblem == null ? _firstWithClaim() : widget.tab);
  late String? _focusProblem = widget.focusProblem;
  final ValueNotifier<int> _rev = ValueNotifier(0);
  final GlobalKey _focusKey = GlobalKey();
  final ScrollController _scroll = ScrollController();
  Timer? _timer;

  GameEngine get engine => widget.engine;
  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  /// The pages the engine has switched on in [s].
  List<HubTab> _pagesOf(HubSection s) => [
        for (final t in s.tabs)
          if (switch (t) {
            HubTab.challenges => engine.challengesEnabled,
            HubTab.calendar => engine.calendarEnabled,
            HubTab.landmarks => engine.landmarksEnabled,
            HubTab.rank => engine.mayorEnabled,
            _ => true,
          })
            t,
      ];

  List<HubSection> get _sections => [
        for (final s in HubSection.values)
          if (_pagesOf(s).isNotEmpty) s,
      ];

  /// A page that is switched off falls back to the Overview.
  HubTab _available(HubTab t) => _pagesOf(HubSection.of(t)).contains(t) ? t : HubTab.overview;

  bool get _milestoneReady {
    final st = engine.s.region;
    return engine.cfg.regionCfg.milestones.any((m) => st.totalStars >= m.stars && !st.claimedMilestones.contains(m.id));
  }

  /// The page to open on when none was asked for: a waiting visitor (City), then Daily / Challenges, medals, region milestones.
  HubTab _firstWithClaim() {
    if (engine.visitorsEnabled && engine.visitorWaiting != null) return HubTab.overview;
    if (engine.calendarEnabled && engine.calendarClaimable(_now)) return HubTab.calendar;
    if (engine.challengesEnabled && engine.challengesClaimable > 0) return HubTab.challenges;
    if (engine.mayorEnabled && engine.mayorClaimableCount > 0) return HubTab.rank;
    if (_milestoneReady) return HubTab.region;
    return HubTab.overview;
  }

  @override
  void initState() {
    super.initState();
    // Coins and construction change every tick without a notification: refresh twice a second.
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) => _refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFocus());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rev.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) _rev.value++;
  }

  void _scrollToFocus() {
    if (!mounted) return;
    final ctx = _focusKey.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 280), alignment: 0.1, curve: Curves.easeOut);
  }

  void _setTab(HubTab t) {
    if (t == _tab) return;
    setState(() => _tab = t);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// A tap on another section opens the first page of that section.
  void _setSection(HubSection s) {
    if (HubSection.of(_tab) == s) return;
    _setTab(_pagesOf(s).first);
  }

  /// Runs an engine action from the button at [ctx]; spends are announced for the coin flight.
  void _act(BuildContext ctx, double cost, bool Function() action) {
    final from = screenCenterOf(ctx);
    if (action() && from != null) widget.onSpent?.call(from, cost);
    _refresh();
  }

  void _exit(HubExit e) => Navigator.pop(context, e);

  void _onAdvice(AdviceView a) {
    switch (a.kind) {
      case 'build':
        final type = a.type;
        if (type != null) _exit(HubBuild(type, parcel: a.parcel ?? engine.suggestParcel(type)));
      case 'upgrade':
        final p = a.parcel;
        if (p != null) _exit(HubUpgrade(p));
      case 'district':
        _exit(HubLand(a.district));
      case 'problem':
        setState(() {
          _focusProblem = a.problemId;
          _tab = HubTab.overview;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFocus());
      case 'policy':
        break;
    }
  }

  void _onNeed(NeedView n) {
    if (n.fixedByType.isEmpty) return;
    _exit(HubBuild(n.fixedByType, parcel: engine.suggestParcel(n.fixedByType)));
  }

  // ---- badges -------------------------------------------------------------------------

  /// A red dot for one thing, a count for several; [key] keeps the handle the tests look for.
  Widget? _badge(int n, Key key) => n <= 0 ? null : (n == 1 ? RedDot(key: key) : KeyedSubtree(key: key, child: CountBadge(count: n)));

  Widget? _sectionBadge(HubSection s) {
    switch (s) {
      case HubSection.city:
        if (engine.cityAlerts > 0) return CountBadge(count: engine.cityAlerts);
        return engine.visitorWaiting != null ? const RedDot(key: ValueKey('dot-visitor')) : null;
      case HubSection.goals:
        final cal = engine.calendarEnabled && engine.calendarClaimable(_now);
        final ch = engine.challengesEnabled ? engine.challengesClaimable : 0;
        return _badge(ch + (cal ? 1 : 0), ValueKey(cal ? 'dot-calendar' : 'dot-challenges'));
      case HubSection.collection:
        return _badge(engine.mayorEnabled ? engine.mayorClaimableCount : 0, const ValueKey('dot-rank'));
      case HubSection.region:
        return _milestoneReady ? const RedDot(key: ValueKey('dot-region')) : null;
    }
  }

  Widget? _pageBadge(HubTab t) => switch (t) {
        HubTab.challenges => engine.challengesClaimable > 0 ? const RedDot(key: ValueKey('subdot-challenges')) : null,
        HubTab.calendar => engine.calendarClaimable(_now) ? const RedDot(key: ValueKey('subdot-calendar')) : null,
        HubTab.rank => engine.mayorClaimableCount > 0 ? const RedDot(key: ValueKey('subdot-rank')) : null,
        _ => null,
      };

  Widget _sectionIcon(HubSection s) => switch (s) {
        HubSection.city => const AtlasImage('ic_house', size: 26, fallback: GameIcon.build),
        HubSection.goals => const HubTabIcon(HubTabGlyph.challenges, size: 26),
        HubSection.collection => const HubTabIcon(HubTabGlyph.landmarks, size: 26),
        HubSection.region => const HubTabIcon(HubTabGlyph.region, size: 26),
      };

  String _sectionLabel(AppLocalizations l, HubSection s) => switch (s) {
        HubSection.city => l.hubSecCity,
        HubSection.goals => l.hubSecGoals,
        HubSection.collection => l.hubSecCollection,
        HubSection.region => l.hubTabRegion,
      };

  String _pageLabel(AppLocalizations l, HubTab t) => switch (t) {
        HubTab.overview => l.hubTabOverview,
        HubTab.indicators => l.hubTabIndicators,
        HubTab.needs => l.hubTabNeeds,
        HubTab.region => l.hubTabRegion,
        HubTab.challenges => l.hubTabChallenges,
        HubTab.landmarks => l.hubTabLandmarks,
        HubTab.calendar => l.hubTabDaily,
        HubTab.rank => l.hubTabRank,
      };

  Widget _body() => switch (_tab) {
        HubTab.overview => _OverviewTab(
            engine: engine,
            focusProblem: _focusProblem,
            focusKey: _focusKey,
            act: _act,
            onAdvice: _onAdvice,
            onNeed: _onNeed,
            ads: widget.ads,
            runAd: widget.runAd,
          ),
        HubTab.indicators => _IndicatorsTab(engine: engine),
        HubTab.region => RegionTab(engine: engine),
        HubTab.challenges => ChallengesTab(engine: engine, ads: widget.ads, runAd: widget.runAd),
        HubTab.landmarks => LandmarksTab(engine: engine, ads: widget.ads, runAd: widget.runAd),
        HubTab.calendar => CalendarTab(engine: engine, ads: widget.ads, runAd: widget.runAd, clock: widget.clock),
        HubTab.rank => RankTab(engine: engine, ads: widget.ads, runAd: widget.runAd),
        HubTab.needs => _NeedsTab(engine: engine, onExit: _exit, onNeed: _onNeed),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 600;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 14, vertical: tight ? 8 : 18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 760),
        child: ChunkyPanel(
          color: Pal.cream,
          radius: 26,
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: ValueListenableBuilder<int>(
            valueListenable: _rev,
            builder: (context, _, _) {
              final sections = _sections;
              final section = HubSection.of(_tab);
              final pages = _pagesOf(section);
              return Column(children: [
                Row(children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l.mayorTitle,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: l.trophiesTooltip,
                    child: InkResponse(
                      key: const ValueKey('hub-trophies'),
                      onTap: () => Navigator.pop(context, const HubTrophies()),
                      radius: 26,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Stack(alignment: Alignment.center, children: [
                          const GameIconView(GameIcon.trophy, size: 26, tint: Pal.gold),
                          if (engine.achievementsClaimable > 0) const PositionedDirectional(top: 6, end: 6, child: RedDot()),
                        ]),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: l.chronicleTooltip,
                    child: InkResponse(
                      key: const ValueKey('hub-chronicle'),
                      onTap: () => Navigator.pop(context, const HubChronicle()),
                      radius: 26,
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(child: GameIconView(GameIcon.quest, size: 26, tint: Color(0xFF7E57C2))),
                      ),
                    ),
                  ),
                  DsCloseButton(key: const ValueKey('hub-close'), onTap: () => Navigator.pop(context)),
                ]),
                if (pages.length > 1)
                  HubSubSwitch(
                    items: [
                      for (final t in pages)
                        HubNavItem(key: ValueKey('hub-tab-${t.name}'), label: _pageLabel(l, t), icon: const SizedBox.shrink(), badge: _pageBadge(t)),
                    ],
                    selected: pages.indexOf(_tab).clamp(0, pages.length - 1),
                    onTap: (i) => _setTab(pages[i]),
                  ),
                const SizedBox(height: 4),
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey('hub-body-${_tab.name}'),
                    controller: _scroll,
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (_tab == HubTab.overview) ...[_Gauge(engine: engine), const SizedBox(height: 8)],
                      _body(),
                    ]),
                  ),
                ),
                // "You need X more": the strip an unaffordable buy / problem fix opens
                const LowMoneySlot(padding: EdgeInsets.only(bottom: 6)),
                HubNavBar(
                  items: [
                    for (final s in sections)
                      HubNavItem(
                        // the Region section is one page: it keeps the handle of its old tab
                        key: ValueKey(s == HubSection.region ? 'hub-tab-region' : 'hub-sec-${s.name}'),
                        label: _sectionLabel(l, s),
                        icon: _sectionIcon(s),
                        badge: _sectionBadge(s),
                      ),
                  ],
                  selected: sections.indexOf(section).clamp(0, sections.length - 1),
                  onTap: (i) => _setSection(sections[i]),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

typedef _Act = void Function(BuildContext ctx, double cost, bool Function() action);

// ---------------------------------------------------------------------------------------
// Header gauge (the head band of the Overview)

class _Gauge extends StatelessWidget {
  const _Gauge({required this.engine});
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mood = engine.mood;
    final sat = engine.satisfaction;
    final c = moodColor(mood);
    return HubPanel(
      border: c,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Pal.cream,
            border: Border.all(color: c, width: 4.5),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
          ),
          alignment: Alignment.center,
          child: MoodFace(mood, size: 50),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(
                '${sat.round()}%',
                key: const ValueKey('hub-sat'),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.hubSatisfaction,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Pal.inkSoft),
                ),
              ),
            ]),
            HubBar(value: sat / 100, color: c, height: 11),
            const SizedBox(height: 4),
            Text(
              moodText(l, mood),
              key: const ValueKey('hub-verdict'),
              maxLines: 2,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.2),
            ),
            const SizedBox(height: 4),
            Row(children: [
              StarRow(stars: engine.cityStars, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedCount(
                      key: const ValueKey('hub-pop-count'),
                      value: engine.population.toDouble(),
                      bounce: false,
                      minFraction: 0.05,
                      builder: (context, v, tint) => Text(
                        l.hubResidents(v.round(), engine.housingCapacity),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color.alphaBlend((tint ?? Colors.transparent).withValues(alpha: (tint?.a ?? 0) * 0.8), Pal.inkSoft),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------
// 1. Overview Tab

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.engine,
    required this.focusProblem,
    required this.focusKey,
    required this.act,
    required this.onAdvice,
    required this.onNeed,
    this.ads,
    this.runAd,
  });

  final AdService? ads;
  final RunAd? runAd;
  final GameEngine engine;
  final String? focusProblem;
  final GlobalKey focusKey;
  final _Act act;
  final void Function(AdviceView a) onAdvice;
  final void Function(NeedView n) onNeed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final advice = engine.advice;
    final problems = engine.problems;
    final progress = (engine.builtCount / math.max(1, engine.lanes)).clamp(0.0, 1.0);
    final progressPct = (progress * 100).round();
    final hasDisaster = engine.disaster.hasActiveDisaster;
    final activeDisaster = engine.disaster.active;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // R8: the visitor waiting in the city (nothing when none)
      if (engine.visitorsEnabled) VisitorCard(engine: engine, ads: ads, runAd: runAd),
      // two numbers: money per second and how far the stage is
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: HubPanel(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Row(children: [
                const GameIconView(GameIcon.coin, size: 26, tint: Pal.gold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l.cityNetIncomeSec(fmtNum(engine.incomePerSecond)),
                    maxLines: 2,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: HubPanel(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  l.cityStageProgress(progressPct),
                  maxLines: 3,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
                ),
                const SizedBox(height: 6),
                HubBar(value: progress, height: 9),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      // Disaster / Readiness card
      HubPanel(
        tone: hasDisaster ? HubTone.warn : HubTone.claim,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(children: [
          GameIconView(GameIcon.shield, size: 28, tint: hasDisaster ? Pal.danger : Pal.cashDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                hasDisaster
                    ? l.cityDisasterActive(
                        disasterName(l, activeDisaster?.type ?? ''),
                        ((1.0 - (activeDisaster?.isPrepared == true ? 0.5 : 1.0)) * 100).round(),
                      )
                    : l.cityDisasterSurvived(l.cityDisasterState(l.cityDisasterCalm), engine.disastersSurvived),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: hasDisaster ? Pal.danger : Pal.ink,
                  height: 1.25,
                ),
              ),
              if (engine.canReplayFinale) ...[
                const SizedBox(height: 8),
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
                  StarRow(stars: engine.finaleBestStars, size: 17),
                  ChunkyButton(
                    key: const ValueKey('finale-replay'),
                    color: Ds.primary,
                    height: 48,
                    onTap: () {
                      Navigator.of(context).maybePop();
                      engine.replayFinale();
                    },
                    child: Text(l.finaleReplay, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(l.finaleReplayHint, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.2)),
                if (engine.retryBonusReady)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l.finaleRetryBonusReady(engine.retryBonusPicks),
                        key: const ValueKey('finale-retry-ready'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.cashDark, height: 1.15)),
                  )
                else if (engine.retryBonusOffered && ads != null && runAd != null && ads!.rewardedStatusFor(RewardedKind.emergencyHelp) == RewardedStatus.ready)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: HubWatchButton(
                      buttonKey: const ValueKey('finale-retry-ad'),
                      height: 52,
                      label: l.finaleRetryBonusAd(engine.retryBonusPicks),
                      onTap: () async {
                        if (await runAd!(RewardedKind.emergencyHelp)) engine.applyRetryBonus();
                      },
                    ),
                  ),
              ],
            ]),
          ),
        ]),
      ),

      // Active Problems
      if (problems.isNotEmpty) ...[
        HubLabel(l.cityProblemsTitle, icon: const AtlasImage('ic_alert', size: 22, fallback: GameIcon.shield)),
        for (final p in problems) ...[
          _ProblemCard(
            key: p.id == focusProblem ? focusKey : ValueKey('prob-${p.id}'),
            view: p,
            focused: p.id == focusProblem,
            engine: engine,
            act: act,
          ),
          const SizedBox(height: 8),
        ],
      ],

      // Development Advice
      HubLabel(l.hubDevelopTitle, icon: const AtlasImage('ic_advisor', size: 22, fallback: GameIcon.quest)),
      if (advice.isEmpty)
        HubEmpty(icon: const AtlasImage('ic_happy', size: 40, fallback: GameIcon.star), text: l.hubNothingToDo)
      else
        for (var i = 0; i < advice.length; i++) ...[
          _AdviceRow(index: i, advice: advice[i], engine: engine, onTap: () => onAdvice(advice[i])),
          const SizedBox(height: 8),
        ],
    ]);
  }
}

// ---------------------------------------------------------------------------------------
// 2. Indicators Tab

class _IndicatorsTab extends StatelessWidget {
  const _IndicatorsTab({required this.engine});
  final GameEngine engine;

  Color _indicatorColor(double val) {
    if (val >= 70.0) return const Color(0xFF2FAF5F); // Green >= 70
    if (val >= 40.0) return const Color(0xFFF2B134); // Yellow 40-70
    return const Color(0xFFE53935); // Red < 40
  }

  Widget _row(Key key, Widget icon, String name, double val) {
    final c = _indicatorColor(val);
    return HubPanel(
      key: key,
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      child: Row(children: [
        SizedBox(width: 36, height: 36, child: Center(child: icon)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(name, maxLines: 2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15)),
            const SizedBox(height: 5),
            HubBar(value: val / 100, color: c, height: 12),
          ]),
        ),
        const SizedBox(width: 10),
        Text('${val.round()}%', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: c, height: 1.1)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sat = engine.satisfaction.clamp(0.0, 100.0);
    final needs = engine.needs;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const AtlasImage('ic_gauge', size: 30, fallback: GameIcon.star),
        title: l.hubTabIndicators,
        subtitle: l.hubSubIndicators,
      ),
      // Happiness / Satisfaction indicator
      _row(const ValueKey('indicator-happiness'), const AtlasImage('ic_happy', size: 34, fallback: GameIcon.star), l.hubSatisfaction, sat),
      const SizedBox(height: 8),
      // Service indicators (only unlocked/active needs in current stage - rule: no contradiction)
      for (final n in needs) ...[
        _row(
          ValueKey('indicator-${n.id}'),
          AtlasImage(buildingSprite(n.fixedByType.isEmpty ? 'house' : n.fixedByType, 1), size: 34, fallback: GameIcon.quest),
          needName(l, n.id),
          n.value.clamp(0.0, 100.0),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

// ---------------------------------------------------------------------------------------
// 3. Needs Tab

class _NeedsTab extends StatelessWidget {
  const _NeedsTab({
    required this.engine,
    required this.onExit,
    required this.onNeed,
  });

  final GameEngine engine;
  final void Function(HubExit e) onExit;
  final void Function(NeedView n) onNeed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final needs = engine.needs;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const AtlasImage('ic_needs', size: 30, fallback: GameIcon.quest),
        title: l.hubNeedsTitle,
        subtitle: l.hubSubNeeds,
      ),
      for (final n in needs) ...[
        _NeedCard(
          view: n,
          engine: engine,
          onTap: () => onNeed(n),
          onBuild: () {
            onExit(HubBuild(n.fixedByType, parcel: engine.suggestParcel(n.fixedByType)));
          },
          onUpgrade: (parcelIndex) {
            onExit(HubUpgrade(parcelIndex));
          },
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({
    required this.view,
    required this.engine,
    required this.onTap,
    required this.onBuild,
    required this.onUpgrade,
  });

  final NeedView view;
  final GameEngine engine;
  final VoidCallback onTap;
  final VoidCallback onBuild;
  final void Function(int parcelIndex) onUpgrade;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = view;
    final cov = v.coverage.isFinite ? v.coverage : 1.0;
    final covered = cov >= 1.0;
    final demand = v.demand.isFinite ? v.demand.ceil() : 0;
    final capacity = v.capacity.isFinite ? v.capacity.floor() : 0;
    final deficit = math.max(0, demand - capacity);

    // Look for an existing standing parcel of this building type
    final existingParcel = engine.parcels.where((p) => p.type == v.fixedByType && p.state != ParcelState.empty).firstOrNull;

    final isUpgrade = existingParcel != null;
    void action() {
      if (isUpgrade) {
        onUpgrade(existingParcel.index);
      } else {
        onBuild();
      }
    }

    return GestureDetector(
      key: ValueKey('need-${v.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: action,
      child: HubPanel(
        tone: covered ? HubTone.claim : HubTone.warn,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Row(children: [
          AtlasImage(
            buildingSprite(v.fixedByType.isEmpty ? 'house' : v.fixedByType, 1),
            size: 48,
            fallback: GameIcon.build,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(
                needName(l, v.id),
                maxLines: 2,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15),
              ),
              const SizedBox(height: 2),
              Text(
                covered ? l.needStatusCovered : l.needStatusDeficit(deficit),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: covered ? Pal.cashDark : Pal.danger,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l.needFixedBy(buildingTypeName(l, v.fixedByType)),
                maxLines: 2,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.15),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          ChunkyButton(
            key: ValueKey('need-action-${v.id}'),
            onTap: action,
            color: isUpgrade ? Ds.secondary : Ds.primary,
            radius: 14,
            height: 48,
            width: 80,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                isUpgrade ? l.needActionUpgrade : l.needActionBuild,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------
// Advice & Problem cards

class _AdviceRow extends StatelessWidget {
  const _AdviceRow({required this.index, required this.advice, required this.engine, required this.onTap});
  final int index;
  final AdviceView advice;
  final GameEngine engine;
  final VoidCallback onTap;

  Widget _icon() {
    final a = advice;
    switch (a.kind) {
      case 'build':
      case 'upgrade':
        return AtlasImage(buildingSprite(a.type ?? 'house', 1), size: 48, fallback: GameIcon.build);
      case 'district':
        return const AtlasImage('land_sign', size: 48, fallback: GameIcon.fit);
      case 'problem':
        final kind = engine.problems.where((p) => p.id == a.problemId).map((p) => p.kind).firstOrNull ?? ProblemKind.garbage;
        return AtlasImage('pb_$kind', size: 48, fallback: GameIcon.shield);
      default:
        return const AtlasImage('ic_budget', size: 48, fallback: GameIcon.coin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final u = advice.urgency;
    final (bg, border) = u >= 0.8 ? (_urgentBg, Pal.danger) : (u >= 0.5 ? (_soonBg, Pal.orange) : (Colors.white, Pal.curb));
    return HubPanel(
      color: bg,
      border: border,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _icon(),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(adviceText(l, advice), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.22)),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ChunkyButton(
                key: ValueKey('advice-show-$index'),
                onTap: onTap,
                color: Pal.teal,
                radius: 14,
                height: 48,
                width: 116,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.hubShowMe, style: const TextStyle(fontSize: 14))),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({super.key, required this.view, required this.focused, required this.engine, required this.act});
  final ProblemView view;
  final bool focused;
  final GameEngine engine;
  final _Act act;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = view;
    final fix = v.fixedByType;
    return HubPanel(
      focused: focused,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AtlasImage('pb_${v.kind}', size: 56, fallback: GameIcon.shield),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(probText(l, v.nameKey), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.15)),
              const SizedBox(height: 2),
              Text(probText(l, v.descKey), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.2)),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: fix == null
                ? const SizedBox.shrink()
                : Text(
                    l.cityFixedBy(buildingTypeName(l, fix)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.tealDark, height: 1.15),
                  ),
          ),
          const SizedBox(width: 8),
          CostButton(
            key: ValueKey('solve-${v.id}'),
            label: l.citySolve,
            cost: v.cost,
            canAfford: v.canAfford,
            onTap: (ctx) => act(ctx, v.cost, () => engine.solveProblem(v.id)),
          ),
        ]),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------
// Land (shared by the hub tab and the Land dialog)

/// The purchasable districts with owned state, parcel count, price and a Buy button.
class LandList extends StatelessWidget {
  const LandList({super.key, required this.engine, required this.act, this.focus, this.focusKey});
  final GameEngine engine;
  final void Function(BuildContext ctx, double cost, bool Function() action) act;

  /// District to highlight (the one a sign / advice pointed at), and the key that lets the caller scroll to it.
  final String? focus;
  final GlobalKey? focusKey;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final free = engine.parcels.where((p) => p.state == ParcelState.empty && p.districtOwned).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
        child: Text(
          l.landIntro,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatChip(l.hubFreeParcels(free), icon: GameIcon.fit),
        ),
      ),
      for (final d in engine.districts) ...[
        _DistrictCard(
          key: d.id == focus && focusKey != null ? focusKey : ValueKey('district-${d.id}'),
          view: d,
          focused: d.id == focus,
          engine: engine,
          act: act,
        ),
        const SizedBox(height: 6),
      ],
    ]);
  }
}

class _DistrictCard extends StatelessWidget {
  const _DistrictCard({super.key, required this.view, required this.focused, required this.engine, required this.act});
  final DistrictView view;
  final bool focused;
  final GameEngine engine;
  final void Function(BuildContext ctx, double cost, bool Function() action) act;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = view;
    final locked = !d.owned && !d.unlocked;
    final Widget trailing;
    if (d.owned) {
      trailing = Column(mainAxisSize: MainAxisSize.min, children: [
        const DoneBadge(size: 36),
        const SizedBox(height: 2),
        Text(l.landOwned, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Pal.cashDark)),
      ]);
    } else if (locked) {
      trailing = const GameIconView(GameIcon.lock, size: 28, tint: Pal.inkSoft);
    } else {
      trailing = CostButton(
        key: ValueKey('buy-district-${d.id}'),
        label: l.landBuy,
        cost: d.cost,
        canAfford: d.canAfford,
        onTap: (ctx) => act(ctx, d.cost, () => engine.buyDistrict(d.id)),
      );
    }
    return HubPanel(
      focused: focused,
      color: d.owned ? _okBg : Colors.white,
      child: Row(children: [
        AtlasImage('land_sign', size: 56, grey: locked, opacity: locked ? 0.75 : 1, fallback: GameIcon.fit),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(districtName(l, d.id), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2)),
            Text(l.landParcels(d.parcelCount), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25)),
            if (locked)
              Text(l.lock_quests(d.lockQuests), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.25)),
          ]),
        ),
        const SizedBox(width: 8),
        trailing,
      ]),
    );
  }
}
