import 'dart:async';

import 'dart:io';

import 'dart:math' as math;

import 'dart:ui' as ui;



import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:flutter/material.dart';

import 'package:flutter/rendering.dart';

import 'package:flutter/scheduler.dart';

import 'package:path_provider/path_provider.dart';

import 'package:share_plus/share_plus.dart';



import '../ads/ad_flow.dart' show guardAdFuture;

import '../ads/ad_service.dart';
import '../config/ads_config.dart';

import '../app_controller.dart';

import '../art/icon_art.dart';

import '../art/palette.dart';

import '../audio/music.dart';
import '../audio/sfx.dart';

import '../game/city.dart';

import '../game/engine.dart';

import '../game/crews.dart' show Incident;
import '../game/disaster.dart' show DisasterPhase;
import '../game/events.dart';

import '../game/format.dart';

import '../game/story.dart';

import '../l10n/gen/app_localizations.dart';

import '../stage/stage_assets.dart';
import 'placement.dart';

import '../stage/stage_camera.dart';

import '../stage/stage_view.dart';

import 'ad_coins_host.dart';

import 'atlas_image.dart';

import 'chunky.dart';



import 'dialogs.dart';

import 'fly_coins.dart';

import 'focus_target.dart';

import 'feel.dart';
import 'fx.dart';

import 'guide.dart';

import 'build_menu.dart';

import 'build_dialog.dart';

import 'city_hub.dart';
import 'council_screen.dart';

import 'city_widgets.dart';

import 'hud.dart';

import 'main_hud.dart';

import 'slots.dart';

import 'shop_dialog.dart';

import 'land_dialog.dart';

import 'low_money.dart';

import 'milestone_banner.dart';
import 'moments.dart';
import 'loading_view.dart';
import 'moment_builders.dart';

import '../stage/weather_fx.dart';

import 'disaster_banner.dart';
import 'emergency_ui.dart';
import 'request_dialog.dart';

import 'parcel_points.dart';

import 'story_ui.dart';

import 'landmark_texts.dart';
import 'texts.dart';

import 'trophies_dialog.dart';

import 'upgrade_sheet.dart';

import 'widgets.dart';



/// The single game screen: the baked isometric stage full-bleed, HUD on top (coins, stage bar,

/// three task cards), button bar at the bottom, upgrade sheet opened by tapping a building.

/// Also owns the frame ticker, sound cues, dialogs and ad-moment triggers.

class HomeScreen extends StatefulWidget {

  const HomeScreen({

    super.key,

    required this.app,

    this.runStartup = true,

    this.enableAudio = true,

    this.preloadedAssets,

    this.preloadedAtlas,

    this.preloadedPoints,

    this.enableStory,

  });

  final AppController app;



  /// Story beats pop up as visual-novel cards. Defaults to [runStartup] (tests leave both off).

  final bool? enableStory;



  /// Tests can skip the offline/daily startup dialogs.

  final bool runStartup;



  /// Tests turn audio off (no platform channel available there).

  final bool enableAudio;



  /// Tests (and screenshots) hand in already decoded assets: stage index (0-based) -> assets.

  final Map<int, StageAssets>? preloadedAssets;

  final SpriteAtlas? preloadedAtlas;



  /// Parcel / district positions of each stage (0-based), for the camera moves of "Show me" and bought districts

  /// (tests hand them in; a running app loads `city.json` itself).

  final Map<int, ParcelPoints>? preloadedPoints;



  @override

  State<HomeScreen> createState() => HomeScreenState();

}



/// Tip index of the one-time "drag to look around, pinch to zoom" hint (the regular tips are 0..5).

const int kCameraTip = 100;



/// The camera hint is shown at most once per app run (no save field on purpose).

bool _cameraHintShownThisRun = false;



/// Tests reset the once-per-run camera hint.

void resetCameraHintForTest() => _cameraHintShownThisRun = false;



class _GoldBonus {

  _GoldBonus(this.amount, this.until);

  final double amount;

  final double until;

}



class _ToastData {

  const _ToastData(this.text, {this.icon, this.target});

  final String text;

  final String? icon;



  /// Where a tap on the toast moves the camera (null = the toast is not tappable).

  final FocusTarget? target;

}



class HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin, WidgetsBindingObserver {

  late final GameEngine engine = widget.app.engine;

  late final AdService ads = widget.app.ads;

  /// One budget for every money effect (floating numbers, sparks, flying coins): at most [FxBudget.maxLive] live.

  final FxBudget fxBudget = FxBudget();

  late final FxState fx = FxState(5, 5, budget: fxBudget);

  late final FlyCoins fly = FlyCoins(budget: fxBudget);



  /// The map camera (pan + zoom). The UI waves drive it: `camera.focusOn(frameXY, zoom: 1.6, inset: mapInsets())`

  /// (or [focusTarget]); there is no fit / zoom button, the player pinches, double-taps and drags.

  late final StageCameraController camera = StageCameraController(vsync: this);

  final ValueNotifier<int> frame = ValueNotifier(0);

  final ValueNotifier<int> secondTick = ValueNotifier(0);

  final GlobalKey _sceneKey = GlobalKey();

  final ValueNotifier<_ToastData?> _toast = ValueNotifier(null);



  /// Camera target of a queued / shown banner (key = [MilestoneInfo.id]); a tap on the banner moves the camera there.

  final Map<int, FocusTarget> _bannerFocus = {};

  final ValueNotifier<MilestoneInfo?> milestone = ValueNotifier(null);

  final ValueNotifier<int?> tipIndex = ValueNotifier(null);

  final ValueNotifier<_GoldBonus?> _goldBonus = ValueNotifier(null);

  final ValueNotifier<int?> sheetLane = ValueNotifier(null);

  /// Screen y of the top of the guide's speech bubble (null when none shows): map money bubbles stay clear of it.
  final ValueNotifier<double?> guideTop = ValueNotifier(null);

  final ValueNotifier<StageGeometry?> geoOut = ValueNotifier(null);
  final PlacementController placement = PlacementController();


  /// Active disaster info for breaking news banner in HUD.

  final ValueNotifier<DisasterInfo?> disasterBanner = ValueNotifier(null);

  /// Play layer of the map: the pick mode of the finale preparation, and the option whose text the tray shows.
  final PlayUi playUi = PlayUi();
  final ValueNotifier<String?> _prepFocus = ValueNotifier(null);
  DisasterInfo? _ownedBanner;



  /// Weather FX overlay state (rain, storm dimming, fire glow).

  final WeatherFxState weather = WeatherFxState();



  /// City Life: the

  /// star rating the last banner announced.



  int _lastStars = 0;



  /// The stage geometry under the current camera (null while a stage loads).

  StageGeometry? get stageGeometry => geoOut.value;



  /// Camera before the upgrade sheet moved it (restored when the sheet closes) and the player-gesture count then.

  StageCamera? _sheetBefore;

  int _sheetEpoch = 0;

  double _cameraHintHideAt = 0;



  /// Mood and district the banners / camera last reacted to.

  int _lastMood = 2;

  String? _boughtDistrict;

  ParcelPoints _points = ParcelPoints.empty;



  StageAssets? _assets;

  SpriteAtlas? _atlas;

  int _assetsStage = -1;

  bool _loading = false;

  Object? _loadError;



  late final Ticker _ticker;

  Duration _last = Duration.zero;

  StreamSubscription<GameEvent>? _sub;

  Timer? _autosave;

  Timer? _second;

  Timer? _toastTimer;

  Timer? _storyTimer;

  Timer? _milestoneTimer;

  Completer<void>? _storyDrain;

  final List<MilestoneInfo> _milestoneQueue = [];

  /// Round 9: the BIG celebrations wait here, one on screen at a time (district, landmark, rank, city finished).
  late final BigMomentQueue _bigMoments = BigMomentQueue(
    present: (m) => _guarded<void>(() => showBigMoment(context, m)),
    canPresent: () => mounted && _dialogs == 0,
  );

  void _big(BigMoment m) {
    if (mounted) _bigMoments.add(m);
  }

  int _milestoneId = 0;

  bool _storyBusy = false;

  OverlayEntry? _flyEntry;

  Timer? _flyTimer;

  late final GuideTipScheduler _tips = GuideTipScheduler(start: engine.s.sessions, count: engine.hasCity ? 9 : 6);

  int _dialogs = 0;

  int _adBusy = 0;

  bool _promptBusy = false;



  /// The "You need X more" strip (a refused purchase offers a rewarded ad that pays the gap and carries it out once).

  late final LowMoneyController lowMoney = LowMoneyController(

    engine: engine,

    ads: ads,

    runAd: () => _rewarded(RewardedKind.lowMoney),

    onClaimed: _onLowMoneyClaimed,

  );



  /// Fingers on the screen and the seconds since the last one left: the forced-ad tap gap (a long drag counts as tapping).

  int _pointers = 0;

  double _touchGap = 999;

  bool _appPaused = false;

  double _bottomInset = 0;

  double _topInset = 0;

  HudMetrics _m = HudMetrics.normal;

  double _screenW = 360;

  SlotLayout? _slotLayout;

  /// Where a goal's reward starts its flight (the goal chip) and where a star lands (the satisfaction face).
  Offset get _goalCenter => _slotLayout?.rect(HudSlot.goal).center ?? Offset(_screenW / 2, _topInset + 70);

  Offset get _faceCenter {
    final r = _slotLayout?.rect(HudSlot.top);
    if (r == null) return Offset(_rtl ? 74 : _screenW - 74, _topInset + 30);
    return Offset(_rtl ? r.left + 74 : r.right - 74, r.center.dy);
  }

  bool _rtl = false;



  @override

  void initState() {

    super.initState();
    Moments.load();
    AdCoinsHost.engine = engine;

    AdCoinsHost.ads = ads;

    AdCoinsHost.runAd = () => _rewarded(RewardedKind.freeCoins);

    AdCoinsHost.onClaimed = (from, amount) => fly.add(from, _coinTarget, amount.round(), engine.time);

    AdCoinsHost.lowMoney = lowMoney;

    // the pre-screen of the rewarded interstitial and its reward (the service decides when it is due)

    ads.forcedHooks = AdForcedHooks(prompt: _forcedPrompt, onRewarded: _onForcedRewarded, breakPrompt: _breakPrompt, onBreakRewarded: _onBreakRewarded);

    WidgetsBinding.instance.addObserver(this);

    SfxPlayer.instance.enabled = engine.s.soundOn && widget.enableAudio;

    if (widget.enableAudio) SfxPlayer.instance.init();

    if (widget.enableAudio) {

      final music = MusicPlayer.instance;

      music.enabled = engine.s.musicOn;

      music.init();

    }

    _sub = engine.events.listen(_onEvent);

    engine.addListener(_onEngineChanged);

    sheetLane.addListener(_onSheetLane);

    _lastStars = engine.cityStars;

    _lastMood = engine.mood;

    _points = widget.preloadedPoints?[engine.stage] ?? ParcelPoints.empty;

    _ticker = createTicker(_onTick)..start();

    _autosave = Timer.periodic(const Duration(seconds: 15), (_) => widget.app.persist());

    _second = Timer.periodic(const Duration(seconds: 1), (_) {

      secondTick.value++;
      _syncEmergency();
      _syncGuideCamera();

      _guideTick();

    });

    _atlas = widget.preloadedAtlas;

    SpriteAtlasHolder.atlas = _atlas;

    final pre = widget.preloadedAssets?[engine.stage];

    if (pre != null) {

      _assets = pre;

      _assetsStage = engine.stage;

    }

    if (widget.runStartup) {

      WidgetsBinding.instance.addPostFrameCallback((_) => _startup());

    } else if (_storyEnabled) {

      // Beats that triggered while the engine was built are not streamed: look once after the first frame.

      WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleStory(const Duration(milliseconds: 600)));

    }

  }



  bool get _storyEnabled => widget.enableStory ?? widget.runStartup;



  @override

  void didChangeDependencies() {

    super.didChangeDependencies();

    _ensureAssets();

  }



  @override

  void dispose() {

    WidgetsBinding.instance.removeObserver(this);

    engine.removeListener(_onEngineChanged);

    sheetLane.removeListener(_onSheetLane);

    if (widget.enableAudio) MusicPlayer.instance.suspended = true;

    _ticker.dispose();

    camera.dispose();

    _sub?.cancel();

    _autosave?.cancel();

    _second?.cancel();

    _toastTimer?.cancel();

    _storyTimer?.cancel();

    _milestoneTimer?.cancel();

    _flyTimer?.cancel();

    _removeFlyEntry();

    _finishDrain();

    _bigMoments.dispose();
    disasterBanner.dispose();
    playUi.dispose();
    _prepFocus.dispose();

    weather.dispose();

    milestone.dispose();

    tipIndex.dispose();

    frame.dispose();

    secondTick.dispose();

    _toast.dispose();

    _goldBonus.dispose();

    sheetLane.dispose();


    geoOut.dispose();
    placement.dispose();
    if (widget.preloadedAssets == null) _assets?.dispose();

    ads.forcedHooks = null;

    ads.setDialogOpen(false);

    AdCoinsHost.clear();

    lowMoney.dispose();

    super.dispose();

  }



  // ---- assets -----------------------------------------------------------------



  void _onEngineChanged() {

    if (engine.stage != _assetsStage && !_loading) _ensureAssets();

  }



  Future<void> _ensureAssets() async {

    if (_loading) return;

    final stage = engine.stage;

    if (_assetsStage == stage && _assets != null && _atlas != null) return;

    final mq = MediaQuery.of(context);

    // decode a bit sharper than the fit view needs: the camera zooms the baked frame up to 2x (never above full size)

    final scale = (mq.size.width * mq.devicePixelRatio / 1440 * 1.33).clamp(0.25, 1.0).toDouble();

    _loading = true;

    if (mounted) setState(() {});

    try {

      final pre = widget.preloadedAssets?[stage];

      // engine.stage is 0-based, the asset folders are assets/stages/stage1..3

      final a = pre ?? await StageAssets.load(stage + 1, scale: scale);

      _atlas ??= await SpriteAtlas.load(scale: scale);

      SpriteAtlasHolder.atlas = _atlas;

      final pts = widget.preloadedPoints?[stage] ?? (pre != null ? ParcelPoints.empty : await ParcelPoints.load(stage + 1));

      if (!mounted) return;

      final old = _assets;

      setState(() {

        _assets = a;

        _points = pts;

        _assetsStage = stage;

        _loadError = null;

        // a new stage always starts from the fit view (no restore of the previous stage's camera)

        _sheetBefore = null;

        camera.reset();

        sheetLane.value = null;

      });

      if (old != null && widget.preloadedAssets == null && old != a) old.dispose();

    } catch (e, st) {

      debugPrint('Stage assets failed to load: $e $st');

      if (mounted) setState(() => _loadError = e);

    } finally {

      _loading = false;

      if (mounted && _loadError == null && engine.stage != _assetsStage) _ensureAssets();

    }

  }



  // ---- ticker / pan ------------------------------------------------------------



  void _onTick(Duration elapsed) {

    final dt = math.min(0.1, (elapsed - _last).inMicroseconds / 1e6);

    _last = elapsed;

    if (_assets != null && _assetsStage == engine.stage) {

      engine.s.ret.hold = _adDialogOpen || ads.fullScreenAdActive;
      engine.tick(dt);

      _feedAds(dt);

    }

    final gb = _goldBonus.value;

    if (gb != null && engine.time > gb.until) _goldBonus.value = null;

    _syncMusic();

    weather.update(dt);

    frame.value++;

  }



  // ---- camera ----------------------------------------------------------------------



  /// The part of the screen the map should use: below the HUD and, with [sheet], above the open upgrade sheet.

  /// Pass it as `inset:` to `camera.focusOn`.

  ///

  /// [sheetHeight] is a modal bottom sheet of the city (build menu, parcel sheet): it covers the bottom bar too.

  EdgeInsets mapInsets({bool sheet = false, double? sheetHeight}) => EdgeInsets.only(

        top: _topInset + _m.topHeight + 6,

        bottom: sheetHeight != null

            ? _bottomInset + sheetHeight + 6

            : _bottomInset + _m.bottomBar + 4 + (sheet ? 8 + kSheetHeight + 6 : 6),

      );



  /// Opening the upgrade sheet moves the camera so the plot sits in the free area above it; closing the sheet

  /// brings the previous camera back (unless the player moved the map meanwhile).

  void _onSheetLane() {

    _syncAdDialog();

    final a = _assets;

    if (a == null || _assetsStage != engine.stage) return;

    final lane = sheetLane.value;

    if (lane != null) {

      if (lane >= a.scene.plots.length) return;

      _sheetBefore ??= camera.camera;

      camera.focusOn(a.scene.plotFocus(lane), zoom: math.max(camera.zoom, 1.3), inset: mapInsets(sheet: true));

      _sheetEpoch = camera.userEpoch;

    } else {

      final before = _sheetBefore;

      _sheetBefore = null;

      if (before != null && camera.userEpoch == _sheetEpoch) camera.animateTo(before);

    }

  }



  @override

  void didChangeAppLifecycleState(AppLifecycleState state) {

    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {

      // a full-screen ad takes the screen this way; the flow remembers that the app really left (once per absence)

      if (!_appPaused) {

        _appPaused = true;

        ads.onAppPaused();

      }

      widget.app.persist();

    } else if (state == AppLifecycleState.resumed) {

      _appPaused = false;

      _pointers = 0;

      ads.onAppResumed();

      _last = Duration.zero;

      engine.noteDay(DateTime.now());

      _handleOffline();

      _scheduleStory();

    }

  }



  /// Music follows the game: emergency theme while a disaster is in its warning, preparation or impact
  /// phase, calm otherwise; silent while the app is in the background or a full-screen ad is up.
  void _syncMusic() {
    if (!widget.enableAudio) return;
    final music = MusicPlayer.instance;
    music.setTrack(musicTrackFor(engine.disaster.hasActiveDisaster ? engine.disaster.active!.phase : null));
    music.suspended = _appPaused || ads.fullScreenAdActive;
  }

  // ---- startup / offline / daily -----------------------------------------



  Future<void> _startup() async {

    await _handleOffline();

    if (!mounted) return;

    // Story first (the introduction on a fresh install), then the daily gift.

    if (_storyEnabled && engine.nextStory() != null) {

      _storyDrain = Completer<void>();

      _scheduleStory(const Duration(milliseconds: 400));

      await _storyDrain!.future;

      if (!mounted) return;

    }

    await _maybeDaily();

  }



  // ---- story queue -------------------------------------------------------------



  void _finishDrain() {

    final d = _storyDrain;

    _storyDrain = null;

    if (d != null && !d.isCompleted) d.complete();

  }



  bool get _canShowStory =>

      mounted &&

      _dialogs == 0 &&

      !_promptBusy &&

      _adBusy == 0 &&

      !ads.adFlowBusy &&

      _assets != null &&

      _atlas != null &&

      _assetsStage == engine.stage;



  /// Asks for the next unread beat after [delay] (default ~1 s so the player sees the action first).

  /// Never two at once; waits while another dialog or an ad prompt is up.

  void _scheduleStory([Duration delay = const Duration(seconds: 1)]) {

    if (!_storyEnabled || !mounted) return;

    if (_storyTimer?.isActive ?? false) return;

    _storyTimer = Timer(delay, _storyTick);

  }



  void _storyTick() {

    if (!mounted || _storyBusy) return;

    final beat = engine.nextStory();

    if (beat == null) {

      _finishDrain();

      return;

    }

    if (!_canShowStory) {

      _scheduleStory(const Duration(milliseconds: 800));

      return;

    }

    _playBeat(beat);

  }



  Future<void> _playBeat(StoryBeat beat) async {

    _storyBusy = true;

    sheetLane.value = null;

    tipIndex.value = null;

    bool? done;

    try {

      done = await _guarded<bool>(() => showStoryDialog(context, beat));

    } finally {

      _storyBusy = false;

    }

    if (!mounted) return;

    if (done == true) {

      engine.markStorySeen(beat.id);

      widget.app.persist();

      _scheduleStory(const Duration(milliseconds: 700));

    } else {

      _scheduleStory(const Duration(seconds: 3));

    }

  }



  // ---- guide tips ---------------------------------------------------------------



  void _guideTick() {

    if (!mounted) return;

    final l = AppLocalizations.of(context);

    final baseBusy = _dialogs > 0 ||

        _storyBusy ||

        (_storyTimer?.isActive ?? false) ||

        _adBusy > 0 ||

        ads.adFlowBusy ||

        sheetLane.value != null ||

        _toast.value != null ||

        _goldBonus.value != null ||

        milestone.value != null ||

        engine.stageReady ||

        engine.combo >= 2 ||

        _assets == null ||

        _assetsStage != engine.stage ||

        guideHint(l, engine) != null;


    final busy = baseBusy;

    // The one-time camera hint (once per app run): from stage 2 on, or when 3 buildings stand; while it shows the

    // regular tip scheduler stays quiet.

    if (tipIndex.value == kCameraTip) {

      if (busy || engine.time >= _cameraHintHideAt) tipIndex.value = null;

      return;

    }

    if (!_cameraHintShownThisRun && !busy && !_tips.visible && engine.sinceLastTap >= 4 && _cameraHintDue) {

      _cameraHintShownThisRun = true;

      _cameraHintHideAt = engine.time + 9;

      tipIndex.value = kCameraTip;

      return;

    }

    final idx = _tips.update(now: engine.time, idle: engine.sinceLastTap, busy: busy);

    if (idx != null) {

      tipIndex.value = idx;

    } else if (!_tips.visible && tipIndex.value != null) {

      tipIndex.value = null;

    }

  }



  bool get _cameraHintDue {

    if (engine.stage >= 1) return true;

    var built = 0;

    for (var lane = 0; lane < engine.lanes; lane++) {

      if (engine.isBuilt(lane)) built++;

    }

    return built >= 3;

  }



  // ---- milestones ----------------------------------------------------------------



  void _queueMilestone(int lane, int level, double mult) {

    if (lane < 0 || lane >= engine.lanes) return;

    _queueBanner(MilestoneInfo(++_milestoneId, engine.bld(lane).id, level, mult), focus: FocusLane(lane));

  }



  /// Queues a banner; with [focus] a tap on it moves the camera to that place.

  void _queueBanner(MilestoneInfo info, {FocusTarget? focus}) {

    if (focus != null) _bannerFocus[info.id] = focus;

    _milestoneQueue.add(info);

    if (_milestoneQueue.length > 4) _milestoneQueue.removeAt(0);

    if (milestone.value == null) _nextMilestone();

  }



  void _nextMilestone() {

    if (!mounted) return;

    if (_milestoneQueue.isEmpty) {

      milestone.value = null;

      _bannerFocus.clear();

      return;

    }

    milestone.value = _milestoneQueue.removeAt(0);

    final shown = milestone.value!.id;

    _bannerFocus.removeWhere((id, _) => id != shown && !_milestoneQueue.any((m) => m.id == id));

    final mi = milestone.value!;
    SfxPlayer.instance.play(mi.alert ? Sfx.error : (mi.building != null ? Sfx.milestone : Sfx.stamp));

    _milestoneTimer?.cancel();

    _milestoneTimer = Timer(MilestoneBanner.life, _nextMilestone);

  }



  Future<void> _handleOffline() async {

    final s = engine.s;

    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (s.lastSavedMs == 0) return;

    final away = (nowMs - s.lastSavedMs) / 1000;

    final since = DateTime.fromMillisecondsSinceEpoch(s.lastSavedMs);

    s.lastSavedMs = nowMs;

    // the time away was a full-screen ad (it takes the screen like the app leaving): not an offline period

    if (ads.absenceWasAd(since)) return;

    if (away < engine.cfg.offlineMinSeconds || !mounted) return;

    final capped = math.min(away, engine.cfg.offlineCapHours * 3600);
    final amount = engine.applyOffline(away);
    if (amount <= 0) return;

    final action = await _showDialog<dynamic>(
      OfflineDialog(
        amount: amount,
        seconds: capped.round(),
        adAvailable: ads.rewardedAvailable,
        gemsCost: engine.cfg.offline4xGemsCost,
        gemsAvailable: engine.s.gems >= engine.cfg.offline4xGemsCost,
      ),
    );

    if (action == OfflineAction.gems4x || action == 'gems4x') {
      if (engine.claimOfflineGems4x(amount)) {
        SfxPlayer.instance.play(Sfx.claim);
        Haptics.reward();
      }
    } else if ((action == true || action == OfflineAction.doubleAd) && await _rewarded(RewardedKind.offlineDouble)) {
      engine.grant(amount);
      SfxPlayer.instance.play(Sfx.claim);
      Haptics.reward();
    }

    widget.app.persist();
    ads.onNaturalMoment(AdMoment.offlineReturn);

  }



  Future<void> _openShop({int initialTab = 0}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ShopDialog(
        engine: engine,
        ads: ads,
        initialTab: initialTab,
      ),
    );
  }

  Future<void> _maybeDaily() async {
    final now = DateTime.now();
    // R8: the Mayor's calendar is the one daily reward; the old shop gift is folded into it (DECISIONS.md)
    if (engine.dailyGiftFolded) {
      if (!engine.guideActive && engine.hasCity && engine.calendarClaimable(now)) await openHub(tab: HubTab.calendar);
      return;
    }
    if (!engine.dailyAvailable(now)) return;
    await _openShop();
  }







  /// Counts [open] as an open dialog while it is up (story queue, tips and ad pacing look at the counter).

  Future<T?> _guarded<T>(Future<T?> Function() open) async {

    if (!mounted) return null;

    _dialogs++;

    _syncAdDialog();

    try {

      return await open();

    } finally {

      _dialogs--;

      if (_dialogs == 0 && mounted) _bigMoments.poke();
      _syncAdDialog();

    }

  }



  /// A dialog or the upgrade sheet is open: no forced ad starts meanwhile.

  /// A build preview or an open incident count too (plan 4.4: no interstitial then).
  bool get _adDialogOpen => _dialogs > 0 || sheetLane.value != null || placement.active || engine.guideActive || (engine.crews?.incidents.isNotEmpty ?? false);



  bool _adWasOpen = false;
  EventBreak? _pendingBreak;
  double _pendingBreakAt = 0;

  /// A main event that ended by a tap (quest claim, district bought, landmark stage): its bonus break waits for the next
  /// dialog-close point (audit 2026-12-12: a forced ad never lands on an action tap).
  void _deferBreak(EventBreak e) {
    _pendingBreak = e;
    _pendingBreakAt = engine.time;
  }

  void _syncAdDialog() {
    final open = _adDialogOpen;
    ads.setDialogOpen(open);
    if (_adWasOpen && !open) {
      // a dialog / hub / sheet just closed: the only natural moment of a scheduled ad, and the point a deferred event break starts
      ads.onNaturalMoment(AdMoment.dialogClosed);
      final p = _pendingBreak;
      _pendingBreak = null;
      if (p != null && engine.time - _pendingBreakAt < 120) ads.onEventBreak(p);
    }
    _adWasOpen = open;
  }



  /// One frame of active play for the ad scheduler: play time, the tap gap, the open dialogs.

  void _feedAds(double dt) {

    _syncAdDialog(); // also catches an emergency ending (not a dialog call)
    _touchGap = _pointers > 0 ? 0 : _touchGap + dt;

    ads.onPlayTick(dt, secondsSinceLastTap: math.min(engine.sinceLastTap, _touchGap), dialogOpen: _adDialogOpen);

  }



  void _touched() {

    _touchGap = 0;

    ads.onTap();

  }



  Future<T?> _showDialog<T>(Widget dialog) => _guarded<T>(() => showDialog<T>(context: context, builder: (_) => dialog));



  /// Runs [job] (a rewarded / interstitial ad) while the story queue keeps quiet.

  Future<T> _withAd<T>(Future<T> Function() job) async {

    _adBusy++;

    try {

      return await job();

    } finally {

      _adBusy--;

    }

  }



  /// Shows the rewarded ad of [kind] behind the UI guard (`guardAdFuture`: never stuck, even if the flow is); true only

  /// when the reward was earned, and the caller pays it exactly once.

  Future<bool> _rewarded(RewardedKind kind) async {
    // Round 9: an ad that was never ready gets a friendly line (nothing was spent, nothing is punished)
    final wasReady = ads.rewardedStatusFor(kind) == RewardedStatus.ready;
    final ok = await _withAd(() => guardAdFuture(() => ads.showRewarded(kind)));
    if (!ok && !wasReady && mounted && ads.rewardedStatusFor(kind) != RewardedStatus.grace) {
      _showToast(AppLocalizations.of(context).adNotReadyToast);
    }
    return ok;
  }



  /// The pre-screen of the rewarded interstitial: the reward in words, "Watch ad" and an equally visible "No thanks";

  /// no timer, a tap outside does not close it. true = the player wants to watch.

  Future<bool> _forcedPrompt() async {

    if (!mounted || _promptBusy) return false;

    _promptBusy = true;

    try {

      final r = await _guarded<bool>(

        () => showDialog<bool>(context: context, barrierDismissible: false, builder: (_) => const AdPromptDialog()),

      );

      return r == true;

    } finally {

      _promptBusy = false;

    }

  }



  void _onForcedRewarded() => engine.startBoost();

  /// The amount the event-break card showed: the very number paid when the ad is earned (plan 8.2).
  double _breakAmount = 0;

  /// The event-break intro card: reward as a number, a countdown, a small skip. true = the ad starts by itself.
  Future<bool> _breakPrompt() async {
    if (!mounted || _promptBusy) return false;
    _promptBusy = true;
    try {
      _breakAmount = engine.eventBreakAmount;
      final r = await _guarded<bool>(
        () => showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AdBreakIntroDialog(amount: fmtNum(_breakAmount), countdownSec: AdsConfig.eventBreakCountdownSec),
        ),
      );
      return r == true;
    } finally {
      _promptBusy = false;
    }
  }

  void _onBreakRewarded() {
    final paid = engine.claimEventBreak(_breakAmount);
    _breakAmount = 0;
    if (paid <= 0 || !mounted) return;
    SfxPlayer.instance.play(Sfx.claim);
    Haptics.reward();
    _showToast(AppLocalizations.of(context).adBreakCelebrate(fmtPlus(fmtNum(paid))), icon: 'ui_cash', ms: 2400);
  }



  void _onLowMoneyClaimed(Offset from, double amount) {

    fly.add(from, _coinTarget, spendCoins(amount), engine.time);

    _showFlyLayer();

  }



  // ---- events ---------------------------------------------------------------



  // ---- emergencies: the strip, incidents, the finale (REWORK_PLAN 3.3) ---------------------------

  bool get _trayShown {
    final d = engine.disaster.active;
    return d != null && d.played && (d.phase.name == 'warning' || d.phase.name == 'preparation');
  }

  /// Puts what is going on (the played finale, the most urgent incident) into the emergency strip; leaves a strip somebody
  /// else set (tests, other systems) alone.
  void _syncEmergency() {
    if (!mounted) return;
    final cur = disasterBanner.value;
    if (cur != null && !identical(cur, _ownedBanner)) return;
    final info = emergencyInfo(engine, AppLocalizations.of(context));
    if (info == null) {
      if (cur != null) {
        disasterBanner.value = null;
        _ownedBanner = null;
      }
      return;
    }
    final inc = engine.crews?.incidents;
    final urgent = inc == null ? const <Incident>[] : (inc.where((i) => !i.taken).toList()..sort((a, b) => a.left.compareTo(b.left)));
    final target = urgent.isEmpty ? null : urgent.first.parcel;
    final next = target == null ? info : info.copyWith(target: FocusParcel(target));
    final c = cur;
    if (c != null &&
        c.id == next.id &&
        c.phase == next.phase &&
        c.secondsRemaining == next.secondsRemaining &&
        c.warningMessage == next.warningMessage &&
        c.canOfferHelp == next.canOfferHelp &&
        c.crews.length == next.crews.length &&
        List.generate(c.crews.length, (i) => c.crews[i].busy == next.crews[i].busy && c.crews[i].kind == next.crews[i].kind).every((x) => x)) {
      return;
    }
    _ownedBanner = next;
    disasterBanner.value = next;
  }

  int _guideFocused = -1;

  /// The camera shows the plot a guided-start step is about once (a drag of the player is never fought).
  void _syncGuideCamera() {
    final p = engine.guideParcel;
    if (p == _guideFocused) return;
    _guideFocused = p;
    if (p >= 0 && !placement.active) focusTarget(FocusParcel(p));
  }

  void _onIncidentTap(int id) {
    if (!engine.dispatchCrew(id)) {
      final inc = engine.crews?.byId(id);
      if (inc != null && !inc.taken && mounted) _showToast(AppLocalizations.of(context).emgCrewsBusy);
    }
    _syncEmergency();
  }

  Future<void> _showFinaleResult(DisasterEnded e) async {
    if (!mounted) return;
    await _showDialog<void>(FinaleResultDialog(
      stars: e.stars,
      saved: e.saved,
      total: e.threats,
      reward: e.stars * (engine.cfg.play?.finale.rewardMinutesPerStar ?? 0) * engine.stakeOf('finale') * engine.nominalPerMinute,
    ));
    // plan 8.2: the result sheet is closed, the emergency is over: a natural break between main events
    ads.onEventBreak(EventBreak.disasterResult);
  }

  void _onEvent(GameEvent e) {

    final sfx = SfxPlayer.instance;

    switch (e) {

      case BubbleCollected(:final combo):

        sfx.play(combo > 2 ? Sfx.combo : Sfx.collect);
        Haptics.collect();

      case GoldCollected(:final amount):

        sfx.play(Sfx.gold);
        Haptics.collect();

        _goldBonus.value = _GoldBonus(amount, engine.time + 7);
        _showToast(AppLocalizations.of(context).goldBonus(fmtNum(amount)));

      case VipServed():

        sfx.play(Sfx.vip);

      case BuildingBuilt():
        Haptics.built();

        sfx.play(Sfx.build);

      case BuildingUpgraded():

        sfx.play(Sfx.upgrade);

      case AutoCollectUnlocked():

        sfx.play(Sfx.upgrade);

      case QuestClaimed(:final reward):
        // the reward flies from the goal chip to the coin counter
        Haptics.reward();
        fly.add(_goalCenter, _coinTarget, reward.round().clamp(1, 1 << 30), engine.time);

        sfx.play(Sfx.claim);
        _deferBreak(EventBreak.mainQuest);

      case StageReady():

        sfx.play(Sfx.stage);

      case CannotAfford(:final cost, :final retry):

        // no message: the "You need X more" strip (when the service lets it be offered) says it and offers the ad

        sfx.play(Sfx.deny);

        lowMoney.show(cost, retry);

      case BoostStarted():

        sfx.play(Sfx.upgrade);

      case StoryTriggered():

        _scheduleStory();

      case AchievementReady(:final id):

        sfx.play(Sfx.achievement);

        if (mounted) {

          final l = AppLocalizations.of(context);

          for (final a in engine.achievements) {

            if (a.id == id) {

              _showToast(l.trophyUnlockedToast(achText(l, a.nameKey)), icon: 'ui_trophy', ms: 2600);

            }

          }

        }

      case MilestoneReached(:final lane, :final level, :final mult):

        _queueMilestone(lane, level, mult);

      // ---- City Life ----

      case ProblemSpawned(:final id, :final kind):

        if (mounted) {

          final l = AppLocalizations.of(context);

          _queueBanner(

            MilestoneInfo.message(++_milestoneId, l.cityBannerProblem(probText(l, 'prob_${kind}_name')), icon: 'pb_$kind', alert: true),

            focus: FocusProblem(id),

          );

        }

      case IncidentSpawned():
        _syncEmergency();
      case IncidentHandled(:final kind, :final reward):
        sfx.play(Sfx.claim);
        if (reward > 0 && mounted) {
          final l = AppLocalizations.of(context);
          _showToast(l.emgIncidentSaved(incidentName(l, kind), fmtNum(reward)));
        }
        if (engine.crews?.incidents.isEmpty ?? true) ads.onNaturalMoment(AdMoment.disasterEnd);
        _syncEmergency();
      case IncidentExpired(:final kind, :final loss):
        if (loss > 0 && mounted) {
          final l = AppLocalizations.of(context);
          _showToast(l.emgIncidentLost(incidentName(l, kind), fmtNum(loss)));
        }
        if (engine.crews?.incidents.isEmpty ?? true) ads.onNaturalMoment(AdMoment.disasterEnd);
        _syncEmergency();
      case CrewDispatched():
        sfx.play(Sfx.collect);
        _syncEmergency();
      case DisasterWarningStarted():
        // the camera shows the heart of the city once (a drag of the player is never fought)
        final hub = engine.crews?.hub(engine.crewViewForTest) ?? -1;
        if (hub >= 0) focusTarget(FocusParcel(hub));
        _syncEmergency();
      case DisasterPhaseChanged(:final phase):
        if (phase == DisasterPhase.impact) Haptics.impact();
        playUi.pick.value = null;
        _syncEmergency();
      case DisasterEnded(:final stars) when stars > 0:
        _syncEmergency();
        _showFinaleResult(e);
      case ProblemSolved(:final byMayor):

        if (byMayor) sfx.play(Sfx.claim);

      case BuildStarted(:final parcel, :final type, :final level):

        sfx.play(Sfx.build);

        if (mounted) {

          final l = AppLocalizations.of(context);

          final name = buildingTypeName(l, type);

          _showToast(level > 1 ? l.toastUpgradeStarted(name, level) : l.toastBuildStarted(name),

              icon: buildingSprite(type, level > 1 ? level - 1 : 1), ms: 1800, target: FocusParcel(parcel));

        }

      case BuildFinished(:final parcel, :final type, :final level):
        Haptics.built();

        // the milestone chime comes with the banner; the map pops the finished building by itself

        if (mounted) {

          final l = AppLocalizations.of(context);

          final name = buildingTypeName(l, type);

          _queueBanner(

            MilestoneInfo.message(++_milestoneId, level > 1 ? l.bannerUpgraded(name, level) : l.bannerBuilt(name), icon: buildingSprite(type, level)),

            focus: FocusParcel(parcel),

          );

        }

      case DistrictBought(:final id):

        _boughtDistrict = id;
        _deferBreak(EventBreak.districtUnlock);

        if (mounted) {

          final l = AppLocalizations.of(context);

          _queueBanner(MilestoneInfo.message(++_milestoneId, l.bannerDistrict(districtName(l, id)), icon: 'land_sign'), focus: FocusDistrict(id));
          _big(districtMoment(l, id));

        }

      case MoodChanged(:final mood):

        final dropped = mood < _lastMood;

        _lastMood = mood;

        if (mounted) _queueBanner(MilestoneInfo.message(++_milestoneId, moodText(AppLocalizations.of(context), mood), icon: moodSprite(mood), alert: dropped));

      case UnderfundedChanged(:final underfunded):

        if (mounted) {

          final l = AppLocalizations.of(context);

          _queueBanner(MilestoneInfo.message(++_milestoneId, underfunded ? l.bannerUnderfunded : l.bannerFunded, icon: 'ic_budget', alert: underfunded));

        }

      case StageStarted():

        _lastMood = engine.mood;

        _lastStars = engine.cityStars;

      case PopulationMilestone(:final population):

        if (mounted) _queueBanner(MilestoneInfo.message(++_milestoneId, AppLocalizations.of(context).cityBannerPopulation(population), icon: 'ic_people'));

      case LandmarkStageDone(:final id, :final stage, :final complete):
        _deferBreak(EventBreak.landmarkStage);
        if (mounted) {
          final l = AppLocalizations.of(context);
          _showToast(complete ? l.landmarkCompleteToast(landmarkName(l, id)) : l.landmarkStageToast(landmarkName(l, id), stage), icon: 'ui_star', ms: 2800);
          if (complete) {
            _big(landmarkMoment(l, id, stages: engine.cfg.landmarksCfg?.landmarks[id]?.stageCount ?? 1));
          }
        }

      case CityStarsEarned(:final gained):
        // a star flies to the satisfaction face
        Haptics.reward();
        fly.add(Offset(_screenW / 2, _goalCenter.dy + 80), _faceCenter, 1, engine.time, icon: 'ui_star');
        if (mounted) _showToast(AppLocalizations.of(context).regionStarsToast(gained), icon: 'ui_star', ms: 2600);

      case CityStarsChanged(:final stars):

        if (stars > _lastStars) Haptics.reward();
        if (stars > _lastStars && mounted) {

          _queueBanner(MilestoneInfo.message(++_milestoneId, AppLocalizations.of(context).cityBannerStars(stars)));

        }

        _lastStars = stars;

      default:

    }

  }



  /// Pending toasts (one is shown at a time, in the toast slot; duplicates are merged, the oldest is dropped).
  final List<_ToastData> _toastQueue = [];

  void _showToast(String text, {String? icon, int ms = 2500, FocusTarget? target}) {
    final t = _ToastData(text, icon: icon, target: target);
    if (_toast.value != null || milestone.value != null) {
      if (_toast.value?.text == text || _toastQueue.any((q) => q.text == text)) return;
      _toastQueue.add(t);
      if (_toastQueue.length > 3) _toastQueue.removeAt(0);
      return;
    }
    _toast.value = t;
    _toastTimer?.cancel();
    _toastTimer = Timer(Duration(milliseconds: math.max(ms, 2500)), _nextToast);
  }

  void _nextToast() {
    if (!mounted) return;
    _toast.value = null;
    if (milestone.value != null || _toastQueue.isEmpty) return;
    final t = _toastQueue.removeAt(0);
    _showToast(t.text, icon: t.icon, target: t.target);
  }

  /// The neighbour chip was tapped: the decision card; the answer is applied by the engine.
  Future<void> _openRequest() async {
    final c = engine.pendingRequest;
    if (c == null || !mounted) return;
    final i = await _showDialog<int>(RequestDialog(engine: engine, card: c));
    if (!mounted || i == null) return;
    engine.answerRequest(i);
  }

  /// A finished goal was tapped: the small claim popup (claim, or double it with an ad).
  Future<void> _openGoalClaim(int slot) async {
    final v = engine.questView(slot);
    if (v == null || !v.done || !mounted) return;
    final canDouble = ads.rewardedStatusFor(RewardedKind.questDouble) == RewardedStatus.ready;
    final r = await _showDialog<int>(GoalClaimDialog(reward: v.reward, canDouble: canDouble));
    if (!mounted || r == null) return;
    if (r == 2) {
      await _claimDouble(slot);
    } else {
      _claim(slot);
    }
  }

  /// "Next stage" button: celebration first, then the next map starts from zero.

  Future<void> _nextStage() async {

    if (!engine.stageReady || !mounted) return;

    final l = AppLocalizations.of(context);

    final stage = engine.stage;

    final last = engine.isLastStage;

    SfxPlayer.instance.play(Sfx.stage);

    await _guarded<void>(() => showBigMoment(context, cityMoment(l, engine, stage, last: last)));

    if (!mounted) return;

    engine.advanceStage();

    sheetLane.value = null;

    widget.app.persist();

    // a natural break: a due forced ad may start (the service decides, from the next play tick)

    ads.onNaturalMoment(AdMoment.stageChange);
    ads.onEventBreak(EventBreak.cityFinished);

  }



  // ---- actions ------------------------------------------------------------



  Future<void> _boost() async {

    if (await _rewarded(RewardedKind.incomeBoost)) engine.startBoost();

  }



  /// "Upgrade at half price - watch an ad": the ad first, then ONE upgrade level charged at the half price (after the

  /// reward was earned; a closed or failed ad charges nothing and changes nothing).

  Future<void> _halfPriceUpgrade(int lane) async {

    if (ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade) != RewardedStatus.ready) return;

    if (!await _rewarded(RewardedKind.halfPriceUpgrade)) return;

    if (lane < 0 || lane >= engine.lanes) return;

    engine.buy(lane, BuyMode.one, costMult: engine.halfPriceFactorFor(engine.quote(lane, BuyMode.one).cost));

  }



  Future<void> _activateAutoCollect(int lane) async {

    if (ads.rewardedStatusFor(RewardedKind.autoCollect) != RewardedStatus.ready) return;

    final ok = await _rewarded(RewardedKind.autoCollect);

    if (ok && mounted) {

      engine.unlockAutoCollect(lane);

    }

  }



  void _claim(int slot) => engine.claimQuest(slot);



  Future<void> _claimDouble(int slot) async {

    final v = engine.questView(slot);

    if (v == null || !v.done) return;

    if (await _rewarded(RewardedKind.questDouble)) engine.claimQuest(slot, rewardMult: 2);

  }



  Future<void> _goldTriple() async {

    final gb = _goldBonus.value;

    if (gb == null) return;

    _goldBonus.value = null;

    if (await _rewarded(RewardedKind.goldMultiply)) {

      engine.grant(gb.amount * 2);

      SfxPlayer.instance.play(Sfx.gold);

    }

  }



  void _onLaneTap(int lane) {

    if (lane < 0) {

      sheetLane.value = null;

      return;

    }

    sheetLane.value = sheetLane.value == lane ? null : lane;

  }



  /// Moves the camera so every candidate lot of the placement mode is on screen.
  void _framePlacement() {
    final a = _assets, t = placement.type;
    if (a == null || t == null) return;
    Rect? box;
    for (final lot in engine.placementPreviews(t).keys) {
      final info = a.city.parcel(lot);
      if (info == null) continue;
      final r = Rect.fromCenter(center: info.anchor, width: 200, height: 200);
      box = box == null ? r : box.expandToInclude(r);
    }
    if (box != null) camera.focusRect(box, maxZoom: 1.2, inset: mapInsets(sheetHeight: 170));
  }

  /// Confirm in placement mode: build the chosen type on the chosen lot, or move the building there.
  void _confirmPlacement() {
    final t = placement.type, lot = placement.selected;
    if (t == null || lot == null) return;
    final from = placement.moveFrom;
    final ok = from != null ? engine.moveBuilding(from, lot) : engine.startBuild(lot, t);
    if (ok) placement.cancel();
  }

  Future<void> _onBarBuild() async {
    sheetLane.value = null;
    if (engine.cityCfg?.softZones == true) {
      final t = await showBuildPalette(context, engine);
      if (mounted && t != null) {
        placement.startBuild(t);
        _framePlacement();
      }
      return;
    }
    final exit = await showDialog<BuildExit>(
      context: context,
      builder: (_) => BuildDialog(
        engine: engine,
        ads: ads,
        onWatchAd: (kind) => _rewarded(kind),
      ),
    );
    if (!mounted || exit == null) return;
    switch (exit) {
      case BuildExitParcel(:final parcel):
        await openBuildMenu(parcel);
      case BuildExitLane(:final lane):
        sheetLane.value = lane;
        _onSheetLane();
    }
  }

  Future<void> _onBarUpgrades() async {
    await CouncilScreen.show(context, engine: engine);
  }



  // ---- the city: hub, build menu, parcel sheet, land, problems -------------------------------------------

  // The map calls these (parcel / sign / marker taps); the hub's "Show me" buttons call them too.



  /// Frame point to look at for a problem marker (a parcel or an income plot), null when unknown.

  Offset? _problemPoint(String id) {

    final a = _assets;

    ProblemState? p;

    for (final x in engine.s.city.problems) {

      if (x.id == id) p = x;

    }

    if (a == null || p == null) return null;

    if (p.anchorType == 'lane') return p.anchor >= 0 && p.anchor < a.scene.plots.length ? a.scene.plotFocus(p.anchor) : null;

    return _points.parcel(p.anchor);

  }



  /// Moves the camera to frame point [at] (inside the area left free by [sheetHeight] when a sheet will cover the bottom).

  void _lookAt(Offset at, {double zoom = 1.5, double? sheetHeight}) {

    if (_assets == null) return;

    camera.focusOn(at, zoom: math.max(camera.zoom, zoom), inset: mapInsets(sheetHeight: sheetHeight));

  }



  /// The frame point [target] stands for: a [FocusTarget] or a frame-px [Offset]. Null while the stage loads or when

  /// the target has no known place (a stage whose art has no parcel points, a gone problem).

  Offset? _targetPoint(Object? target) {

    final a = _assets;

    if (a == null || _assetsStage != engine.stage) return null;

    switch (target) {

      case Offset o:

        return o;

      case FocusPoint(:final frame):

        return frame;

      case FocusLane(:final lane):

        return lane >= 0 && lane < a.scene.plots.length ? a.scene.plotFocus(lane) : null;

      case FocusParcel(:final index):

        return _points.parcel(index);

      case FocusDistrict(:final id):

        // a bought district is looked at as a whole, one for sale at its board

        return engine.s.city.owns(id) ? (_points.district(id) ?? _points.sign(id)) : (_points.sign(id) ?? _points.district(id));

      case FocusProblem(:final id):

        return _problemPoint(id);

      default:

        return null;

    }

  }



  /// Moves the camera to [target] (a [FocusTarget] or a frame-px [Offset]): quest cards, alert banners and toasts call

  /// it, and so can a system that wants the player to look somewhere (disasters). An open upgrade sheet is closed first

  /// (the target would hide behind it). Returns false when there is nothing to look at.

  bool focusTarget(Object? target, {double zoom = 1.5}) {

    final at = _targetPoint(target);

    if (at == null) return false;

    _sheetBefore = null; // the camera is going somewhere on purpose: closing the sheet must not pull it back

    sheetLane.value = null;

    _lookAt(at, zoom: zoom);

    return true;

  }



  /// A tap on quest card [slot]: the map looks at what the quest is about (plot, parcel, district sign); quests

  /// without a place (coins, gold, combo ...) do nothing.

  bool focusQuest(int slot) {

    final v = engine.questView(slot);

    if (v == null) return false;

    final t = questFocusTarget(engine, v.def);

    return t != null && focusTarget(t);

  }



  /// A district was bought while a dialog covered the map: show it once the dialog is gone.

  /// The hub closed: a rank that went up while it was open (a medal claimed in the Rank tab) gets its big moment.
  void _celebrateRank(int before) {
    final cfg = engine.cfg.mayorCfg;
    final now = engine.mayorRankIndex;
    if (cfg == null || now <= before || now >= cfg.ranks.length) return;
    final l = AppLocalizations.of(context);
    _big(rankMoment(l, cfg, now));
  }

  void _showBoughtDistrict() {

    final id = _boughtDistrict;

    _boughtDistrict = null;

    final at = id == null ? null : (_points.district(id) ?? _points.sign(id));

    if (at != null) _lookAt(at, zoom: 1.0);

  }



  /// Opens the City Hub on [tab] (with [problem] highlighted on the Status tab). With [lookAt] (a frame point) the map

  /// first moves there and goes back when the hub closes. A hub request to build / upgrade / buy land is carried out

  /// after it closed.

  Future<void> openHub({HubTab? tab, String? problem, Offset? lookAt}) async {

    if (!mounted || _dialogs > 0 || !engine.hasCity) return;

    final before = camera.camera;

    sheetLane.value = null;

    _boughtDistrict = null;

    if (lookAt != null) _lookAt(lookAt, zoom: 1.4);

    final rankBefore = engine.mayorRankIndex;
    final exit = await _showDialog<HubExit>(CityHub(engine: engine, tab: tab ?? HubTab.status, autoTab: tab == null, focusProblem: problem, onSpent: _onSpent, ads: ads, runAd: _rewarded));

    if (!mounted) return;
    widget.app.persist();
    _celebrateRank(rankBefore);
    if (exit == null) {
      if (_boughtDistrict != null) {

        _showBoughtDistrict();

      } else if (lookAt != null) {

        camera.animateTo(before);

      }

      return;

    }

    switch (exit) {

      case HubBuild(:final type, :final parcel):

        if (parcel == null) {

          await _explainNoParcel();

        } else {

          await openBuildMenu(parcel, preselectType: type);

        }

      case HubUpgrade(:final parcel):

        await openParcelSheet(parcel);

      case HubLand(:final district):

        await openLand(districtId: district);
      case HubTrophies():
        await _openTrophies();
      case HubChronicle():
        await _openChronicle();

    }

  }



  /// No free parcel for what the advisor asked: say so and, when there is land to buy, open the Land dialog.

  Future<void> _explainNoParcel() async {

    if (!mounted) return;

    _showToast(AppLocalizations.of(context).hubNoFreeParcel, ms: 2200);

    if (engine.districts.any((d) => d.unlocked && !d.owned)) await openLand();

  }



  /// Opens the City Hub on the Status tab at problem [id] (a tapped marker): the map moves to the marker meanwhile.

  Future<void> openProblem(String id) => openHub(tab: HubTab.status, problem: id, lookAt: _problemPoint(id));



  /// Opens the Land dialog (a tapped "for sale" board passes its [districtId]); a bought district is shown afterwards.

  Future<void> openLand({String? districtId}) async {

    if (!mounted || _dialogs > 0 || !engine.hasCity) return;

    final before = camera.camera;

    sheetLane.value = null;

    _boughtDistrict = null;

    final at = districtId == null ? null : (_points.sign(districtId) ?? _points.district(districtId));

    if (at != null) _lookAt(at, zoom: 1.0);

    await _showDialog<void>(LandDialog(engine: engine, district: districtId, onSpent: _onSpent));

    if (!mounted) return;

    widget.app.persist();

    if (_boughtDistrict != null) {

      _showBoughtDistrict();

    } else if (at != null) {

      camera.animateTo(before);

    }

  }



  /// Opens the build menu for parcel [parcelIndex] (an empty one in an owned district), with [preselectType] picked.

  /// The camera first moves so the parcel sits above the sheet. A built / busy parcel opens [openParcelSheet], a parcel

  /// in a district that is not bought opens [openLand].

  Future<void> openBuildMenu(int parcelIndex, {String? preselectType}) async {

    if (!mounted || _dialogs > 0 || !engine.hasCity) return;

    final parcels = engine.parcels;

    if (parcelIndex < 0 || parcelIndex >= parcels.length) return;

    final pv = parcels[parcelIndex];

    if (!pv.districtOwned) return openLand(districtId: pv.district);

    if (pv.state != ParcelState.empty) return openParcelSheet(parcelIndex);

    await _runSheet(

      parcelIndex,

      buildSheetHeight(MediaQuery.of(context).size.height),

      (_) => BuildMenu(engine: engine, parcel: parcelIndex, preselect: preselectType, onSpent: _onSpent),

    );

  }



  /// Opens the sheet of a parcel that is not empty: the upgrade of a finished building, or the progress ring and the

  /// speed-up button of a construction. An empty parcel opens [openBuildMenu].

  Future<void> openParcelSheet(int parcelIndex) async {

    if (!mounted || _dialogs > 0 || !engine.hasCity) return;

    final parcels = engine.parcels;

    if (parcelIndex < 0 || parcelIndex >= parcels.length) return;

    final pv = parcels[parcelIndex];

    if (!pv.districtOwned) return openLand(districtId: pv.district);

    if (pv.state == ParcelState.empty) return openBuildMenu(parcelIndex);

    await _runSheet(

      parcelIndex,

      parcelSheetHeight(MediaQuery.of(context).size.height),

      (sheetCtx) => ParcelSheet(
        engine: engine,
        parcel: parcelIndex,
        onSpent: _onSpent,
        onMove: engine.cityCfg?.softZones == true
            ? () {
                final t = engine.s.city.parcels[parcelIndex].type;
                Navigator.of(sheetCtx).pop();
                if (t != null) {
                  placement.startMove(parcelIndex, t);
                  _framePlacement();
                }
              }
            : null,
      ),

    );

  }



  /// Shows a parcel's bottom sheet with the parcel in the free map area above it; afterwards the camera stays on the

  /// parcel when something was started there (the player watches the site) and returns to where it was otherwise.

  Future<void> _runSheet(int parcel, double height, WidgetBuilder builder) async {

    final before = camera.camera;

    final stateBefore = engine.parcels[parcel];

    sheetLane.value = null;

    tipIndex.value = null;

    final at = _points.parcel(parcel);

    if (at != null) _lookAt(at, sheetHeight: height);

    await _guarded<void>(() => showCitySheet<void>(context, builder: builder));

    if (!mounted) return;

    widget.app.persist();

    final now = engine.parcels[parcel];

    final changed = now.state != stateBefore.state || now.level != stateBefore.level;

    if (at == null) return;

    if (changed) {

      _lookAt(at);

    } else {

      camera.animateTo(before);

    }

  }



  /// Coins leave the counter for the button that paid (the dialogs sit above the HUD: a layer above them carries them).

  void _onSpent(Offset to, double cost) {

    fly.add(_coinTarget, to, spendCoins(cost), engine.time);

    _showFlyLayer();

  }



  void _onProblemTap(String id) => openProblem(id);



  /// Screen point of the coin counter (coins fly there).

  Offset get _coinTarget {

    final dx = _rtl ? _screenW - 96 : 96.0;

    return Offset(dx, _topInset + 6 + _m.topRow / 2);

  }



  void _onCollectFx(Offset from, int coins) {

    fly.add(from, _coinTarget, coins, engine.time);

  }



  Future<void> _share() async {

    final l = AppLocalizations.of(context);

    try {

      final boundary = _sceneKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2);

      final data = await image.toByteData(format: ui.ImageByteFormat.png);

      if (data == null) return;

      final dir = await getTemporaryDirectory();

      final file = File('${dir.path}/city.png');

      await file.writeAsBytes(data.buffer.asUint8List());

      await SharePlus.instance.share(ShareParams(

        text: l.shareText(l.appName),

        files: [XFile(file.path, mimeType: 'image/png')],

      ));

    } catch (_) {

      // Sharing is best-effort; never disturb the game.

    }

  }



  void _openSettings() => _showDialog<void>(SettingsDialog(app: widget.app, onShare: _share));



  Future<void> _openChronicle() async {

    await _showDialog<void>(ChronicleDialog(engine: engine));

    _scheduleStory(const Duration(milliseconds: 600));

  }



  Future<void> _openTrophies() async {

    await _showDialog<void>(TrophiesDialog(engine: engine, onClaim: _claimAchievement));

  }



  void _claimAchievement(String id, Offset from) {

    final amount = engine.claimAchievement(id);

    if (amount <= 0) return;

    SfxPlayer.instance.play(Sfx.claim);

    Haptics.reward();

    fly.add(from, _coinTarget, 12, engine.time);

    _showFlyLayer();

    widget.app.persist();

  }



  /// Coins from a dialog fly to the counter above the dialog: a temporary full-screen overlay entry.

  void _showFlyLayer() {

    final atlas = _atlas;

    if (atlas == null || !mounted) return;

    _flyTimer?.cancel();

    if (_flyEntry == null) {

      final entry = OverlayEntry(

        builder: (_) => Positioned.fill(

          child: IgnorePointer(child: CustomPaint(painter: FlyCoinsPainter(fly, atlas, () => engine.time, frame))),

        ),

      );

      Overlay.of(context, rootOverlay: true).insert(entry);

      _flyEntry = entry;

    }

    _flyTimer = Timer(const Duration(milliseconds: 1400), _removeFlyEntry);

  }



  void _removeFlyEntry() {

    final e = _flyEntry;

    _flyEntry = null;

    if (e == null) return;

    if (e.mounted) e.remove();

    e.dispose();

  }



  // ---- build ----------------------------------------------------------------



  @override

  Widget build(BuildContext context) {

    final l = AppLocalizations.of(context);

    final mq = MediaQuery.of(context);

    _topInset = mq.padding.top;

    _bottomInset = mq.padding.bottom;

    _screenW = mq.size.width;

    _rtl = Directionality.of(context) == TextDirection.rtl;

    _m = HudMetrics.forHeight(mq.size.height);
    final slots = SlotLayout(mq.size, mq.padding);
    _slotLayout = slots;
    fxBudget.reduceMotion = mq.disableAnimations;

    final insets = EdgeInsets.only(

      top: _topInset + _m.topHeight + 2,

      bottom: _bottomInset + _m.bottomBar + 4,

    );

    // While the next stage's frame is still loading, show the loading view (never mix a stage's

    // engine state with another stage's pictures).

    final assets = _assetsStage == engine.stage ? _assets : null;

    final atlas = _atlas;

    // BACK closes the upgrade sheet first (it is not a route); only with nothing open does it leave the app.

    return ValueListenableBuilder<int?>(

      valueListenable: sheetLane,

      builder: (context, openLane, child) => PopScope(

        canPop: openLane == null,

        onPopInvokedWithResult: (didPop, _) {

          if (!didPop) sheetLane.value = null;

        },

        child: child!,

      ),

      // every finger on the game (map or HUD) is a tap for the ad scheduler; dialogs sit above this subtree

      child: Listener(

      behavior: HitTestBehavior.translucent,

      onPointerDown: (_) {

        _pointers++;

        _touched();

      },

      onPointerUp: (_) {

        _pointers = math.max(0, _pointers - 1);

        _touched();

      },

      onPointerCancel: (_) {

        _pointers = math.max(0, _pointers - 1);

        _touched();

      },

      child: Scaffold(

      backgroundColor: Pal.cream,

      body: Stack(

        children: [

          Positioned.fill(

            child: assets == null || atlas == null

                ? LoadingView(error: _loadError)

                : RepaintBoundary(

                    key: _sceneKey,

                    child: StageView(

                      key: ValueKey('stage-$_assetsStage'),

                      engine: engine,

                      assets: assets,

                      atlas: atlas,

                      frame: frame,

                      fx: fx,

                      selectedLane: sheetLane,

                      camera: camera,

                      insets: insets,

                      geometryOut: geoOut,

                      onLaneTap: _onLaneTap,

                      onCollectFx: _onCollectFx,

                      onIncidentTap: _onIncidentTap,
                      onResidentTap: _openRequest,
                      playUi: playUi,

                      blockBelowY: guideTop,
                      onParcelTap: (i) {
                        final pick = playUi.pick.value;
                        if (pick != null) {
                          if (engine.choosePrep(pick, parcel: i)) {
                            playUi.pick.value = null;
                            _syncEmergency();
                          }
                          return;
                        }
                        if (placement.active) {
                          if (engine.placementPreviews(placement.type!).containsKey(i)) placement.select(i);
                          return;
                        }
                        final ps = engine.s.city.parcels;

                        if (i >= 0 && i < ps.length && ps[i].state != ParcelState.empty) {

                          openParcelSheet(i);

                        } else {

                          openBuildMenu(i);

                        }

                      },

                      onDistrictTap: (id) => openLand(districtId: id),

                      onProblemTap: _onProblemTap,
                      onLandmarkTap: () => openHub(tab: HubTab.landmarks),

                    ),

                  ),

          ),

          if (atlas != null)

            Positioned.fill(

              child: IgnorePointer(

                child: CustomPaint(painter: FlyCoinsPainter(fly, atlas, () => engine.time, frame)),

              ),

            ),

          Positioned.fill(
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: placement,
                builder: (_, _) => placement.active
                    ? CustomPaint(
                        painter: PlacementPainter(
                          engine: engine,
                          controller: placement,
                          geometry: geoOut,
                          assets: assets,
                          avoid: [slots.rect(HudSlot.top), slots.rect(HudSlot.bottom).expandToInclude(slots.rect(HudSlot.bottom).translate(0, -64))],
                          repaint: Listenable.merge([placement, camera, frame]),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: WeatherFxView(state: weather, time: engine.time, repaint: frame),

          ),

          // ---- HUD: every element lives in one named slot (lib/ui/slots.dart) ----
          SlotBox(
            slot: HudSlot.top,
            layout: slots,
            child: MainTopRow(engine: engine, onFace: () => openHub(), onSettings: _openSettings),
          ),
          // goal slot: the one goal chip, or (replacing it) the emergency strip
          SlotBox(
            slot: HudSlot.goal,
            layout: slots,
            child: ListenableBuilder(
              listenable: Listenable.merge([placement, disasterBanner]),
              builder: (context, _) {
                if (placement.active) return const SizedBox.shrink();
                final info = disasterBanner.value;
                if (info != null) {
                  return OverflowBox(
                    minHeight: 48,
                    maxHeight: 48,
                    child: DisasterBanner(info: info, onTap: () => info.target == null ? null : focusTarget(info.target)),
                  );
                }
                return GoalChip(
                  engine: engine,
                  onFocus: focusQuest,
                  onClaim: _openGoalClaim,
                  onChallenge: () => openHub(tab: HubTab.challenges),
                  onVisitor: () => openHub(tab: HubTab.overview),
                );
              },
            ),
          ),
          // offer slot: at most one ad button, always in the same place
          SlotBox(
            slot: HudSlot.offer,
            layout: slots,
            child: ListenableBuilder(
              listenable: Listenable.merge([placement, disasterBanner, _goldBonus, lowMoney, engine]),
              // plan 4.4: one ad button at a time - the low-money strip (it has its own ad button) takes the place of the offer
              builder: (context, _) => placement.active || lowMoney.visible || engine.guideActive
                  ? const SizedBox.shrink()
                  : OfferButton(
                      engine: engine,
                      ads: ads,
                      goldActive: _goldBonus.value != null,
                      emergencyHelp: disasterBanner.value?.canOfferHelp ?? false,
                      onGold: _goldTriple,
                      onEmergency: () async {
                        final info = disasterBanner.value;
                        if (await ads.showRewarded(RewardedKind.emergencyHelp)) info?.onHelpClaimed?.call();
                      },
                      onBoost: _boost,
                      freeCoinsRun: () => _rewarded(RewardedKind.freeCoins),
                      onFreeCoinsClaimed: (from, amount) => fly.add(from, _coinTarget, amount.round(), engine.time),
                    ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: slots.rect(HudSlot.goal).bottom + 6,
            child: IgnorePointer(child: _ComboBadge(engine: engine, frame: frame)),
          ),
          // tray slot: the preparation of the played finale (it replaces the toast while it lasts)
          SlotBox(
            slot: HudSlot.tray,
            layout: slots,
            child: ListenableBuilder(
              listenable: Listenable.merge([disasterBanner, placement]),
              builder: (context, _) {
                final d = engine.disaster.active;
                final prep = d != null && d.played && (d.phase.name == 'warning' || d.phase.name == 'preparation');
                if (!prep || placement.active) return const SizedBox.shrink();
                return FinaleTray(engine: engine, pick: playUi.pick, focus: _prepFocus);
              },
            ),
          ),
          // toast slot: one message at a time (a big event banner wins over a plain toast)
          SlotBox(
            slot: HudSlot.toast,
            layout: slots,
            child: ListenableBuilder(
              listenable: Listenable.merge([_toast, milestone, placement, engine, sheetLane, lowMoney]),
              builder: (context, _) {
                if (placement.active || _trayShown) return const SizedBox.shrink();
                final info = milestone.value;
                if (info != null) {
                  final banner = MilestoneBanner(key: ValueKey(info.id), info: info);
                  final focus = _bannerFocus[info.id];
                  if (focus == null) return IgnorePointer(child: banner);
                  return GestureDetector(key: const ValueKey('banner-focus'), behavior: HitTestBehavior.opaque, onTap: () => focusTarget(focus), child: banner);
                }
                final t = _toast.value;
                if (t == null) {
                  // the building sheet owns the bottom of the screen: the chip comes back when it closes
                  // the "You need X more" strip (its ad has no wait any more, so it shows often) takes the same band: the chip waits
                  if (engine.pendingRequest == null || sheetLane.value != null || lowMoney.offer != null) return const SizedBox.shrink();
                  return GestureDetector(
                    key: const ValueKey('request-chip'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _openRequest,
                    child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Center(widthFactor: 1, heightFactor: 1, child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: Pal.cream, borderRadius: BorderRadius.circular(22), border: Border.all(color: Pal.ink, width: 2.5)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Text('!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Pal.gold)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(AppLocalizations.of(context).reqMarker,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Pal.ink, fontWeight: FontWeight.w800, fontSize: 14)),
                        ),
                      ]),
                    ))),
                  );
                }
                final bubble = Container(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: t.icon == null ? 7 : 4),
                  decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(18)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (t.icon != null) ...[AtlasImage(t.icon!, size: 36), const SizedBox(width: 6)],
                    Flexible(
                      child: Text(t.text,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    ),
                  ]),
                );
                final target = t.target;
                if (target == null) return IgnorePointer(child: bubble);
                return GestureDetector(
                  key: const ValueKey('toast-focus'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => focusTarget(target),
                  child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Center(widthFactor: 1, heightFactor: 1, child: bubble)),
                );
              },
            ),
          ),

          // Bottom: next-stage button, guide hints / tips, upgrade sheet, button bar.

          Positioned(

            left: 10,

            right: 10,

            bottom: _bottomInset + 4,

            child: Column(

              mainAxisSize: MainAxisSize.min,

              children: [

                ListenableBuilder(

                  listenable: engine,

                  builder: (context, _) => engine.stageReady && !engine.s.gameCompleted

                      ? _NextStageButton(frame: frame, engine: engine, label: l.nextStage, onTap: _nextStage)

                      : const SizedBox.shrink(),

                ),

                ListenableBuilder(
 listenable: placement,
 builder: (_, _) => ValueListenableBuilder<int?>(

                  valueListenable: sheetLane,

                  builder: (context, lane, _) => placement.active ? const SizedBox.shrink() : lane == null || assets == null

                      ? _TopReporter(
                          target: guideTop,
                          listenable: Listenable.merge([engine, secondTick, tipIndex]),
                          child: _GuideLayer(

                          engine: engine,

                          secondTick: secondTick,

                          tipIndex: tipIndex,

                          onDismissTip: () {

                            _tips.dismiss();

                            tipIndex.value = null;

                          },

                        ))

                      : Padding(

                          padding: const EdgeInsets.only(bottom: 8),

                          child: UpgradeSheet(

                            key: ValueKey('sheet-$lane'),

                            engine: engine,

                            assets: assets,

                            lane: lane,

                            ads: ads,

                            onHalfPrice: _halfPriceUpgrade,

                            onActivateAutoCollect: _activateAutoCollect,

                            onClose: () => sheetLane.value = null,

                          ),

                        ),

                ),
 ),

                // "You need X more" (shown here only when no sheet / dialog above hosts its own strip)

                LowMoneySlot(controller: lowMoney, padding: const EdgeInsets.only(bottom: 8)),

                ListenableBuilder(
                  listenable: placement,
                  builder: (_, _) => placement.active
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                          child: PlacementBar(engine: engine, controller: placement, onConfirm: _confirmPlacement),
                        )
                      : const SizedBox.shrink(),
                ),
                SizedBox(
                  height: SlotSpec.bottomHeight,
                  child: MainBottomBar(
                    engine: engine,
                    secondTick: secondTick,
                    dailyAvailable: () => !engine.dailyGiftFolded && engine.dailyAvailable(DateTime.now()),
                    onBuild: _onBarBuild,
                    onCity: () => openHub(),
                    onCouncil: _onBarUpgrades,
                    onShop: _openShop,
                  ),
                ),

              ],

            ),

          ),

        ],

      ),

      ),

      ),

    );

  }

}



class _NextStageButton extends StatelessWidget {

  const _NextStageButton({required this.frame, required this.engine, required this.label, required this.onTap});

  final Listenable frame;

  final GameEngine engine;

  final String label;

  final VoidCallback onTap;



  @override

  Widget build(BuildContext context) => Padding(

        padding: const EdgeInsets.only(bottom: 10),

        child: ListenableBuilder(

          listenable: frame,

          builder: (context, _) => Transform.scale(

            scale: 1 + 0.04 * math.sin(engine.time * 6),

            child: ChunkyButton(

              onTap: onTap,

              color: Pal.cash,

              radius: 22,

              height: 66,

              padding: const EdgeInsets.symmetric(horizontal: 28),

              child: Row(mainAxisSize: MainAxisSize.min, children: [

                const GameIconView(GameIcon.trophy, size: 34, tint: Colors.white),

                const SizedBox(width: 10),

                OutlinedText(label, size: 24),

              ]),

            ),

          ),

        ),

      );

}



/// The stage guide's speech bubble: the first-minute hints (collect money, VIP) while they are needed,

/// otherwise a rare tip when the scheduler asks for one (tap to dismiss).

class _GuideLayer extends StatelessWidget {

  const _GuideLayer({

    required this.engine,

    required this.secondTick,

    required this.tipIndex,

    required this.onDismissTip,

  });

  final GameEngine engine;

  final Listenable secondTick;

  final ValueListenable<int?> tipIndex;

  final VoidCallback onDismissTip;



  @override

  Widget build(BuildContext context) {

    final l = AppLocalizations.of(context);

    return ListenableBuilder(

      listenable: Listenable.merge([engine, secondTick, tipIndex]),

      builder: (context, _) {

        final speaker = guideSpeaker(engine.stage);
        final step = guideStepText(l, engine);
        if (step != null) {
          return Padding(padding: const EdgeInsets.only(bottom: 8), child: GuideStepBar(speaker: speaker, text: step, onSkip: engine.skipGuide));
        }
        if (engine.disaster.hasActiveDisaster || (engine.crews?.incidents.isNotEmpty ?? false)) return const SizedBox(height: 0);

        final hint = guideHint(l, engine);

        if (hint != null) {

          return Padding(

            padding: const EdgeInsets.only(bottom: 8),

            child: IgnorePointer(child: GuideBubble(key: ValueKey('hint-$hint'), speaker: speaker, text: hint)),

          );

        }

        final i = tipIndex.value;

        if (i == null) {

          return const SizedBox(height: 0);

        }

        final text = i == kCameraTip ? l.cameraHint : guideTipText(l, engine.stage, i);

        return Padding(

          padding: const EdgeInsets.only(bottom: 8),

          child: GuideBubble(key: ValueKey('tip-${engine.stage}-$i'), speaker: speaker, text: text, onTap: onDismissTip),

        );

      },

    );

  }

}



class _ComboBadge extends StatelessWidget {

  const _ComboBadge({required this.engine, required this.frame});

  final GameEngine engine;

  final Listenable frame;



  @override

  Widget build(BuildContext context) {

    final l = AppLocalizations.of(context);

    return ListenableBuilder(

      listenable: frame,

      builder: (context, _) {

        final c = engine.combo;

        if (c < 2) return const SizedBox.shrink();

        final k = (engine.comboLeft / engine.cfg.comboWindow).clamp(0.0, 1.0);

        return Center(

          child: Transform.scale(

            scale: 1 + 0.06 * math.sin(engine.time * 14),

            child: Container(

              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),

              decoration: BoxDecoration(

                color: Pal.orange.withValues(alpha: 0.6 + 0.4 * k),

                borderRadius: BorderRadius.circular(16),

                border: Border.all(color: Pal.ink, width: 2),

              ),

              child: Text(l.comboLabel(c), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),

            ),

          ),

        );

      },

    );

  }

}



/// Reports the screen y of the top of [child] into [target] after every layout (null while it has no height), and
/// clears it when it leaves the tree.
class _TopReporter extends StatefulWidget {
  const _TopReporter({required this.target, required this.listenable, required this.child});
  final ValueNotifier<double?> target;
  final Listenable listenable;
  final Widget child;

  @override
  State<_TopReporter> createState() => _TopReporterState();
}

class _TopReporterState extends State<_TopReporter> {
  void _report() {
    if (!mounted) return;
    final ro = context.findRenderObject();
    double? y;
    if (ro is RenderBox && ro.hasSize && ro.size.height > 1) y = ro.localToGlobal(Offset.zero).dy;
    if (widget.target.value != y) widget.target.value = y;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.listenable,
      child: widget.child,
      builder: (context, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _report());
        return child!;
      },
    );
  }

  @override
  void dispose() {
    final target = widget.target;
    WidgetsBinding.instance.addPostFrameCallback((_) => target.value = null);
    super.dispose();
  }
}
