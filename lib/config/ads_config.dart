// The ONLY place in the app that holds ad unit ids and ad pacing values.
//
// Ad units: by default (every build, every test, the APK you install on your phone) the units are Google's
// official TEST units: they always serve test creatives and are safe to tap. The owner's REAL AdMob units
// are compiled in ONLY when two explicit compile-time flags are provided together:
//     flutter build apk --release --dart-define=ADS_MODE=live --dart-define=ALLOW_LIVE=YES
// (never tap live ads on your own phone; add the phone to AdMob test devices first, see docs/ads-guide-ar.md).
// The AdMob app id is the owner's real one in both modes (test units work with any app id).
// To change ids (full steps in docs/ads-setup.md):
//   1. Create the app and the three ad units (rewarded, rewarded interstitial, interstitial) in AdMob.
//   2. Replace [androidAppId] here AND the same value in
//      android/app/src/main/AndroidManifest.xml (meta-data com.google.android.gms.ads.APPLICATION_ID).
//      The SDK reads the manifest copy; the constant here only keeps both in one reviewable spot.
//   3. Put your own phone's hashed id into [testDeviceIds] (logcat prints it) so you never tap
//      live ads on your own device.
// Pacing numbers are in seconds unless the name says otherwise.

class AdsConfig {
  const AdsConfig._();

  /// Both flags must be explicitly supplied at compile-time to allow live ad units:
  /// `--dart-define=ADS_MODE=live --dart-define=ALLOW_LIVE=YES`
  static const String adsMode = String.fromEnvironment('ADS_MODE', defaultValue: 'test');
  static const String allowLive = String.fromEnvironment('ALLOW_LIVE', defaultValue: 'NO');

  /// True ONLY when BOTH flags are explicitly provided at compile time:
  /// `--dart-define=ADS_MODE=live --dart-define=ALLOW_LIVE=YES`
  /// In all test, debug, and off builds, this is false and dead-code elimination
  /// strips live ad units completely from the compiled binary.
  static const bool live = (adsMode == 'live') && (allowLive == 'YES');

  // --- Ids ---
  /// The owner's AdMob app id (same value in android/app/src/main/AndroidManifest.xml).
  static const String androidAppId = 'ca-app-pub-0000000000000000~0000000000';

  // Google official TEST units.
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedInterstitial = 'ca-app-pub-3940256099942544/5354046379';
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  // Live units are ONLY embedded inside the conditional branch when live == true.
  // When live == false, constant folding and tree-shaking drop these strings entirely.
  static const String rewardedId = live ? 'ca-app-pub-0000000000000000/0000000000' : _testRewarded;
  static const String freeCoinsId = live ? 'ca-app-pub-0000000000000000/0000000000' : _testRewarded;
  static const String rewardedInterstitialId = live ? 'ca-app-pub-0000000000000000/0000000000' : _testRewardedInterstitial;
  static const String interstitialId = live ? 'ca-app-pub-0000000000000000/0000000000' : _testInterstitial;

  // --- Consent (UMP) test switches: both stay off in every normal and store build ---
  /// `--dart-define=UMP_DEBUG_EEA=true`: the consent SDK treats the device as being in the EEA and forgets the stored
  /// consent at every start, so the consent form and the Settings "Privacy options" button can be checked anywhere.
  static const bool umpDebugEea = bool.fromEnvironment('UMP_DEBUG_EEA');

  /// `--dart-define=UMP_TEST_DEVICE=<hashed id>`: the consent SDK only honours the simulation on listed devices.
  /// The id is printed in logcat ("addTestDeviceHashedId") the first time the app asks for consent info.
  static const String umpTestDevice = String.fromEnvironment('UMP_TEST_DEVICE');

  /// Hashed ids of devices that must always receive test ads (empty = none).
  static const List<String> testDeviceIds = <String>[];

  // --- Pacing (forced ads: lib/ads/ad_scheduler.dart; the player's own rewarded buttons are never paced, except the
  // per-kind limits of lowMoney / halfPriceUpgrade below, which live in lib/ads/ad_limits.dart) ---
  /// Active play (play-time ticks, not wall clock; paused / closed time does not count) between two forced ads.
  /// The forced ads alternate plain interstitial -> rewarded interstitial, so a rewarded interstitial comes every 2x this.
  static const int forcedAdIntervalSec = 600;

  /// A forced ad is never shown sooner than this after ANY other full-screen ad (forced or chosen by the player).
  static const int fullScreenGapSec = 300;

  /// Plan 8.2 grace: a NEW player sees no ad button, ad offer, ad chip or ad of any kind (forced, event break, rewarded)
  /// during the first this-many seconds of ACTIVE PLAY (the save's total play seconds, so it survives closing and
  /// reopening; a player who already played longer has none). The gate is `AdService.adsVisible`.
  static const int firstSessionNoAdsSec = 300;

  /// Plan 8.2 event breaks (an automatic rewarded interstitial after a main event, ON TOP of the scheduler above, which
  /// is untouched): at least this much ACTIVE play between two event-break ads. The reward is in economy.json (eventBreak).
  static const int eventBreakMinGapSec = 300;

  /// Never two full-screen ads back to back: an event break is dropped when any full-screen ad ended less than this ago
  /// (the scheduled ad is only delayed, by its own 90 s gap, never cancelled).
  static const int eventBreakSeparationSec = 300;

  /// Seconds of the intro card countdown before the event-break ad starts by itself.
  static const int eventBreakCountdownSec = 5;

  /// No forced ad this long after an emergency (incident or finale) ended (REWORK_PLAN 3.3 / 4.4).
  static const int afterEmergencyQuietSec = 60;

  /// A forced ad is never shown sooner than this after the player's last tap.
  static const int minSecondsSinceTap = 3;

  /// A natural moment (quest claim, upgrade / build / parcel / hire / land done, stage change, back from the offline
  /// dialog, end of a disaster) stays usable this long, so the 3 s tap gap after the tap that caused it can pass. A due
  /// ad that finds no fresh moment keeps waiting for the next one (it is never forced).
  static const int momentWindowSec = 60;

  /// A due ad whose ad is not loaded (or fails to show) is postponed this long, silently.
  static const int loadFailurePostponeSec = 60;

  /// After this many declined rewarded-interstitial pre-screens in a row the next such slot is a plain interstitial.
  static const int declinesBeforePlain = 2;

  // Optional rewarded buttons have NO timing rules (owner order 2026-12-12): no cooldown, no daily or session cap.

  // --- Loading behaviour ---
  /// How long an on-demand load (rewarded interstitial) may take before the offer is dropped.
  static const int loadTimeoutSec = 8;

  /// Safety net for preloads whose callback never arrives.
  static const int loadWatchdogSec = 30;

  /// Max wait for MobileAds.initialize() / the UMP consent-info update.
  static const int sdkInitTimeoutSec = 15;

  /// Retry backoff after a failed preload: base * 2^(failures-1), capped at max.
  static const int retryBaseSec = 5;
  static const int retryMaxSec = 300;

  /// Loaded ads expire after about an hour; drop and reload a bit earlier.
  static const int adExpiryMinutes = 50;

  // --- Full-screen flow safety (state machine in lib/ads/ad_flow.dart) ---
  /// The app came back from a full-screen ad but no dismiss callback arrived: release the game after this long.
  static const int adResumeTimeoutSec = 8;

  /// Neither a dismiss nor a resume ever arrived: release the game after this long (reward kept if it was earned).
  static const int adHardCapSec = 180;

  /// A "resumed" this soon after the ad started, without a pause in between, is a stale event, not the ad closing.
  static const int adMinShowSec = 2;

  /// The rewarded-interstitial pre-screen counts as declined when it stays unanswered this long (no auto-dismiss
  /// of the dialog itself: the player has plenty of time to decide).
  static const int adPromptCapSec = 600;

  /// UI-side guard (a little above [adHardCapSec]): a screen that awaits an ad never waits longer than this.
  static const int adUiGuardSec = adHardCapSec + 10;

  /// After an ad ended, a return to the app within this window is the ad closing, not an offline absence.
  static const int adAbsenceSlackSec = 30;
}
