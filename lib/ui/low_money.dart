import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'ad_coins_host.dart';
import 'chunky.dart';
import 'design.dart';
import 'widgets.dart';

// The "You need X more" strip: one small widget that replaces every "not enough coins" message. A purchase the wallet
// cannot pay (upgrade, build, land, hire / automation, problem) makes the engine emit `CannotAfford(cost, retry)`;
// the home screen hands it to [LowMoneyController.show]. The strip offers a rewarded ad (RewardedKind.lowMoney) that
// pays `engine.lowMoneyAmount(shortfall)`; once the reward is earned the refused purchase is carried out ONCE, and only
// if the coins now cover it. The service enforces the 20 s gap between two such ads and hides the kind in a disaster.

/// A refused purchase waiting for the player's answer: what it needed and how to run it again.
class LowMoneyOffer {
  const LowMoneyOffer(this.cost, this.retry);
  final double cost;

  /// Carries the same purchase out again (the engine's own call); null = nothing to run, the coins are just paid.
  final bool Function()? retry;
}

/// Called once after the ad paid [amount]; [from] is the global centre of the tapped button (coins fly from there).
typedef LowMoneyClaimed = void Function(Offset from, double amount);

/// State of the low-money strip (no widgets inside; the home screen owns one, [LowMoneySlot]s show it).
class LowMoneyController extends ChangeNotifier {
  LowMoneyController({
    required this.engine,
    required this.ads,
    required this.runAd,
    this.onClaimed,
    this.lifeSeconds = 15,
  }) {
    ads.addListener(_adsChanged);
  }

  final GameEngine engine;
  final AdService ads;

  /// Shows the rewarded ad (the home screen passes its guarded `showRewarded(RewardedKind.lowMoney)`); true = earned.
  final Future<bool> Function() runAd;

  /// Told once per paid ad, with the button's position (the home screen flies coins from there).
  LowMoneyClaimed? onClaimed;

  /// An unanswered strip goes away by itself after this many seconds.
  final double lifeSeconds;

  LowMoneyOffer? _offer;
  bool _busy = false;
  bool _disposed = false;
  double _age = 0;
  Timer? _timer;

  /// The surfaces that currently show a [LowMoneySlot], oldest first; only the newest (the one on top) shows the strip.
  final List<Object> _hosts = <Object>[];

  LowMoneyOffer? get offer => _offer;

  /// The ad is on screen (the strip shows "loading", nothing else can be tapped on it).
  bool get busy => _busy;

  RewardedStatus get status => ads.rewardedStatusFor(RewardedKind.lowMoney);

  /// May a strip be offered at all right now: not in the first-session grace, not while ads are off or a disaster is
  /// active (service says unavailable). No gap after a low-money ad: the next may follow at once.
  bool get mayOffer {
    if (engine.guideActive) return false; // no ad offer before the guided start is over
    final st = status;
    if (st == RewardedStatus.grace || st == RewardedStatus.unavailable) return false;
    return true;
  }

  /// Coins still missing for the refused purchase (live).
  double get shortfall {
    final o = _offer;
    return o == null ? 0 : math.max(0.0, o.cost - engine.s.coins);
  }

  /// What the ad would pay for the current [shortfall].
  double get amount => engine.lowMoneyAmount(shortfall);

  /// The strip is on offer: a refused purchase is pending, still unaffordable, and the service allows the offer.
  bool get visible => _offer != null && mayOffer && shortfall > 0;

  /// The gold button works (an ad is loaded and none is running).
  bool get canWatch => _offer != null && !_busy && status == RewardedStatus.ready;

  /// A purchase costing [cost] was refused; [retry] runs it again. Returns true when the strip is now on offer
  /// (false: nothing is offered, the caller keeps its plain feedback, e.g. the error cue).
  bool show(double cost, bool Function()? retry) {
    if (_disposed || _busy || !mayOffer || cost <= engine.s.coins) return false;
    _offer = LowMoneyOffer(cost, retry);
    _age = 0;
    _timer ??= Timer.periodic(const Duration(milliseconds: 500), _tick);
    notifyListeners();
    return true;
  }

  /// The close button (or the surface going away): the strip leaves, nothing is paid.
  void dismiss() {
    if (_offer == null && !_busy) return;
    _offer = null;
    _stopTimer();
    _notifyNow();
  }

  /// Runs the ad for the offer on screen. When the reward is earned the amount shown is credited and the refused
  /// purchase runs once if the coins now suffice. The strip is always gone afterwards (no second tap, no reappearing
  /// inside the gap). [from] is where the coins fly from.
  Future<void> watch({Offset from = Offset.zero}) async {
    final o = _offer;
    if (o == null || !canWatch) return;
    final pay = amount;
    _busy = true;
    _notifyNow();
    var earned = false;
    try {
      earned = await runAd();
    } catch (_) {
      earned = false;
    }
    _busy = false;
    _offer = null;
    _stopTimer();
    if (earned) {
      // Paid even if the screen left meanwhile (the engine outlives it).
      engine.payLowMoney(pay, cost: o.cost, retry: o.retry);
      if (!_disposed) onClaimed?.call(from, pay);
    }
    _notifyNow();
  }

  // ---- hosts (which surface shows the strip) ----

  void attach(Object host) {
    _hosts.remove(host);
    _hosts.add(host);
    _notifyLater();
  }

  void detach(Object host) {
    final wasTop = isActive(host);
    _hosts.remove(host);
    // The surface the offer was made on is gone: the offer goes with it.
    if (wasTop && _offer != null && !_busy) {
      _offer = null;
      _stopTimer();
    }
    _notifyLater();
  }

  /// [host] is the newest surface, the one on top of the others.
  bool isActive(Object host) => _hosts.isNotEmpty && identical(_hosts.last, host);

  // ---- internals ----

  void _tick(Timer _) {
    final o = _offer;
    if (o == null) {
      _stopTimer();
      return;
    }
    if (_busy) return;
    _age += 0.5;
    if (engine.s.coins >= o.cost || _age >= lifeSeconds) {
      dismiss();
      return;
    }
    notifyListeners();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _adsChanged() {
    if (_offer != null) _notifyNow();
  }

  void _notifyNow() {
    if (!_disposed) notifyListeners();
  }

  /// For changes made while the tree is building or being torn down (attach / detach).
  void _notifyLater() {
    if (_disposed) return;
    SchedulerBinding.instance.addPostFrameCallback((_) => _notifyNow());
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    ads.removeListener(_adsChanged);
    super.dispose();
  }
}

/// Where a surface (upgrade sheet, build menu, parcel sheet, hub, land dialog, home screen) shows the strip. Several
/// slots can be mounted at once (the home screen under a sheet); only the newest one shows it. [fallback] is what the
/// slot shows when there is no strip (the upgrade sheet puts its ad buttons there). Never wider than its parent,
/// [height] dp tall (at most 96).
class LowMoneySlot extends StatefulWidget {
  const LowMoneySlot({super.key, this.controller, this.fallback, this.padding = EdgeInsets.zero, this.height = 56});

  /// Defaults to the running home screen's controller ([AdCoinsHost.lowMoney]); none = the slot stays empty.
  final LowMoneyController? controller;
  final Widget? fallback;
  final EdgeInsetsGeometry padding;
  final double height;

  @override
  State<LowMoneySlot> createState() => _LowMoneySlotState();
}

class _LowMoneySlotState extends State<LowMoneySlot> {
  LowMoneyController? _c;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant LowMoneySlot old) {
    super.didUpdateWidget(old);
    _bind();
  }

  void _bind() {
    final c = widget.controller ?? AdCoinsHost.lowMoney;
    if (identical(c, _c)) return;
    _c?.detach(this);
    _c = c;
    c?.attach(this);
  }

  @override
  void dispose() {
    _c?.detach(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final fallback = widget.fallback ?? const SizedBox.shrink();
    if (c == null) return fallback;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (!c.isActive(this) || !c.visible) return fallback;
        return Padding(padding: widget.padding, child: LowMoneyStrip(controller: c, height: widget.height));
      },
    );
  }
}

/// The strip itself: "You need X more", a gold "Watch an ad to get Y" button (48 dp tall) and a close button.
/// RTL-safe (a Row), 56 dp tall by default, never above 96.
class LowMoneyStrip extends StatefulWidget {
  const LowMoneyStrip({super.key, required this.controller, this.height = 56});
  final LowMoneyController controller;
  final double height;

  @override
  State<LowMoneyStrip> createState() => _LowMoneyStripState();
}

class _LowMoneyStripState extends State<LowMoneyStrip> {
  @override
  void initState() {
    super.initState();
    // Inside a scrolling dialog (the land list) the strip may appear below the fold: bring it into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Scrollable.maybeOf(context) != null) {
        Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 200));
      }
    });
  }

  Offset _centerOf(BuildContext ctx) {
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Offset.zero;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.controller;
    final h = widget.height.clamp(56.0, 96.0);
    final can = c.canWatch;
    final loading = c.busy || c.status == RewardedStatus.loading;
    return SizedBox(
      key: const ValueKey('low-money-strip'),
      height: h,
      child: Container(
        // 56 dp tall: 2 dp border, then the 48 dp button with 2 dp above and below
        padding: const EdgeInsetsDirectional.only(start: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3C4),
          borderRadius: BorderRadius.circular(Ds.rMd + 2),
          border: Border.all(color: Pal.goldDark, width: 2),
          boxShadow: Ds.shadowFloat,
        ),
        child: LayoutBuilder(builder: (context, box) {
          // the button is compact (gift, "+amount", AD tag); the long sentences sit in the strip's own text
          final btnW = (box.maxWidth * 0.36).clamp(112.0, 150.0);
          return Row(children: [
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  l.lowMoneyNeed(fmtNum(c.shortfall)),
                  key: const ValueKey('low-money-need'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w900, height: 1.2),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(l.lowMoneyWatch(fmtNum(c.amount)), maxLines: 1, style: DsText.label.copyWith(fontSize: 12, height: 1.2)),
                ),
              ]),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: btnW,
              height: 48,
              child: Builder(
                builder: (btn) => ChunkyButton(
                  key: const ValueKey('low-money-watch'),
                  onTap: can ? () => c.watch(from: _centerOf(btn)) : null,
                  enabled: can,
                  color: Ds.gift,
                  radius: Ds.rMd,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      GameIconView(GameIcon.gift, size: 20, tint: can ? Ds.textPrimary : Colors.white),
                      const SizedBox(width: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          loading ? l.adCoinsLoading : '+${fmtNum(c.amount)}',
                          maxLines: 1,
                          style: DsText.number.copyWith(fontSize: 16, color: can ? Ds.textPrimary : Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const AdBadge(),
                    ]),
                  ),
                ),
              ),
            ),
            Tooltip(
              message: l.close,
              child: InkResponse(
                key: const ValueKey('low-money-close'),
                onTap: c.dismiss,
                radius: 24,
                child: const SizedBox(width: 48, height: 48, child: Center(child: GameIconView(GameIcon.close, size: 20, tint: Ds.textSecondary))),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}
