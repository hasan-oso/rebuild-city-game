import '../ads/ad_service.dart';
import '../game/engine.dart';
import 'ad_coins_button.dart';
import 'low_money.dart';

/// What the ad widgets (HUD chip, hub header, build menu, low-money strip) need from the running home screen. The home
/// screen fills it in while it is alive; dialogs built above it read it, so no widget has to thread the ad flow through.
class AdCoinsHost {
  AdCoinsHost._();
  static GameEngine? engine;
  static AdService? ads;
  static AdCoinsRunAd? runAd;
  static AdCoinsClaimedCallback? onClaimed;

  /// The "You need X more" strip's state (one per home screen); [LowMoneySlot] reads it.
  static LowMoneyController? lowMoney;

  static bool get ready => engine != null && ads != null && runAd != null;

  static void clear() {
    engine = null;
    ads = null;
    runAd = null;
    onClaimed = null;
    lowMoney = null;
  }
}
