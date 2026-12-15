import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Rebuild City'**
  String get appName;

  /// No description provided for @hapticsLabel.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get hapticsLabel;

  /// No description provided for @adBreakHeadline.
  ///
  /// In en, this message translates to:
  /// **'Bonus break: {amount} coins'**
  String adBreakHeadline(String amount);

  /// No description provided for @adBreakStarts.
  ///
  /// In en, this message translates to:
  /// **'A short ad starts in {n} s'**
  String adBreakStarts(int n);

  /// No description provided for @adBreakSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get adBreakSkip;

  /// No description provided for @adBreakCelebrate.
  ///
  /// In en, this message translates to:
  /// **'{amount}'**
  String adBreakCelebrate(String amount);

  /// No description provided for @durHours.
  ///
  /// In en, this message translates to:
  /// **'{n}h'**
  String durHours(int n);

  /// No description provided for @durMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n}m'**
  String durMinutes(int n);

  /// No description provided for @durSeconds.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String durSeconds(int n);

  /// No description provided for @durJoin.
  ///
  /// In en, this message translates to:
  /// **'{a} {b}'**
  String durJoin(String a, String b);

  /// No description provided for @adCoinsLabel.
  ///
  /// In en, this message translates to:
  /// **'Free coins'**
  String get adCoinsLabel;

  /// No description provided for @adCoinsAmount.
  ///
  /// In en, this message translates to:
  /// **'+{amount}'**
  String adCoinsAmount(String amount);

  /// No description provided for @adCoinsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad for {amount} free coins'**
  String adCoinsTooltip(String amount);

  /// No description provided for @adCoinsLoading.
  ///
  /// In en, this message translates to:
  /// **'Ad loading...'**
  String get adCoinsLoading;

  /// No description provided for @cameraHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to look around, pinch to zoom'**
  String get cameraHint;

  /// No description provided for @buildingBakery.
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get buildingBakery;

  /// No description provided for @buildingMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get buildingMarket;

  /// No description provided for @buildingWell.
  ///
  /// In en, this message translates to:
  /// **'Well'**
  String get buildingWell;

  /// No description provided for @buildingSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get buildingSchool;

  /// No description provided for @buildingHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get buildingHospital;

  /// No description provided for @stageLabel.
  ///
  /// In en, this message translates to:
  /// **'Stage {n}/{total}'**
  String stageLabel(int n, int total);

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Lv {level}/{cap}'**
  String levelLabel(int level, int cap);

  /// No description provided for @levelShort.
  ///
  /// In en, this message translates to:
  /// **'Lv {level}'**
  String levelShort(int level);

  /// No description provided for @lockedStage.
  ///
  /// In en, this message translates to:
  /// **'Stage {n}'**
  String lockedStage(int n);

  /// No description provided for @buildButton.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get buildButton;

  /// No description provided for @upgradeButton.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgradeButton;

  /// No description provided for @maxLevel.
  ///
  /// In en, this message translates to:
  /// **'Max level'**
  String get maxLevel;

  /// No description provided for @buyOne.
  ///
  /// In en, this message translates to:
  /// **'×1'**
  String get buyOne;

  /// No description provided for @buyTen.
  ///
  /// In en, this message translates to:
  /// **'×10'**
  String get buyTen;

  /// No description provided for @buyMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get buyMax;

  /// No description provided for @incomePerCoin.
  ///
  /// In en, this message translates to:
  /// **'+{amount} per coin'**
  String incomePerCoin(String amount);

  /// No description provided for @tapToBuild.
  ///
  /// In en, this message translates to:
  /// **'Tap Build to rebuild your first building!'**
  String get tapToBuild;

  /// No description provided for @guideBuild.
  ///
  /// In en, this message translates to:
  /// **'Build a house: tap an empty plot'**
  String get guideBuild;

  /// No description provided for @guidePark.
  ///
  /// In en, this message translates to:
  /// **'Put a park right next to your house'**
  String get guidePark;

  /// No description provided for @guideRequest.
  ///
  /// In en, this message translates to:
  /// **'A neighbour needs you: tap the !'**
  String get guideRequest;

  /// No description provided for @guideFire.
  ///
  /// In en, this message translates to:
  /// **'Fire! Tap the flame to send your crew'**
  String get guideFire;

  /// No description provided for @guideGoal.
  ///
  /// In en, this message translates to:
  /// **'Claim your first goal at the top'**
  String get guideGoal;

  /// No description provided for @guideSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get guideSkip;

  /// No description provided for @tapToCollect.
  ///
  /// In en, this message translates to:
  /// **'Tap a money bubble above a building to collect it'**
  String get tapToCollect;

  /// No description provided for @lockedHint.
  ///
  /// In en, this message translates to:
  /// **'Unlocks in stage {n}'**
  String lockedHint(int n);

  /// No description provided for @lowMoneyNeed.
  ///
  /// In en, this message translates to:
  /// **'You need {amount} more'**
  String lowMoneyNeed(String amount);

  /// No description provided for @lowMoneyWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to get {amount}'**
  String lowMoneyWatch(String amount);

  /// No description provided for @halfPriceUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade at half price - watch an ad'**
  String get halfPriceUpgrade;

  /// No description provided for @halfPriceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad and this upgrade costs half'**
  String get halfPriceTooltip;

  /// No description provided for @manager.
  ///
  /// In en, this message translates to:
  /// **'City Manager'**
  String get manager;

  /// No description provided for @managerHired.
  ///
  /// In en, this message translates to:
  /// **'Hired'**
  String get managerHired;

  /// No description provided for @maxed.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get maxed;

  /// No description provided for @questUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade {building} to level {level}'**
  String questUpgrade(String building, int level);

  /// No description provided for @questBuild.
  ///
  /// In en, this message translates to:
  /// **'Build the {building}'**
  String questBuild(String building);

  /// No description provided for @questCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect coins: {count}'**
  String questCollect(int count);

  /// No description provided for @questVip.
  ///
  /// In en, this message translates to:
  /// **'Serve VIP customers: {count}'**
  String questVip(int count);

  /// No description provided for @questTotal.
  ///
  /// In en, this message translates to:
  /// **'Earn {amount} coins in total'**
  String questTotal(String amount);

  /// No description provided for @questFinal.
  ///
  /// In en, this message translates to:
  /// **'Upgrade every building to level {cap}'**
  String questFinal(int cap);

  /// No description provided for @questFinalTop.
  ///
  /// In en, this message translates to:
  /// **'Upgrade every building to its top level'**
  String get questFinalTop;

  /// No description provided for @questFinalLocked.
  ///
  /// In en, this message translates to:
  /// **'Final task: finish the other tasks first'**
  String get questFinalLocked;

  /// No description provided for @questsAllDone.
  ///
  /// In en, this message translates to:
  /// **'All tasks complete'**
  String get questsAllDone;

  /// No description provided for @claim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get claim;

  /// No description provided for @claimAmount.
  ///
  /// In en, this message translates to:
  /// **'Claim {amount}'**
  String claimAmount(String amount);

  /// No description provided for @adBadge.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get adBadge;

  /// No description provided for @adDouble.
  ///
  /// In en, this message translates to:
  /// **'×{mult}'**
  String adDouble(String mult);

  /// No description provided for @adTriple.
  ///
  /// In en, this message translates to:
  /// **'×3'**
  String get adTriple;

  /// No description provided for @boostTooltip.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad for ×{mult} income for {minutes} minutes'**
  String boostTooltip(String mult, String minutes);

  /// No description provided for @questAdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to double this reward'**
  String get questAdTooltip;

  /// No description provided for @goldAdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to triple this gold coin'**
  String get goldAdTooltip;

  /// No description provided for @goldBonus.
  ///
  /// In en, this message translates to:
  /// **'Gold coin! +{amount}'**
  String goldBonus(String amount);

  /// No description provided for @vipBonus.
  ///
  /// In en, this message translates to:
  /// **'VIP served! +{amount}'**
  String vipBonus(String amount);

  /// No description provided for @vipHint.
  ///
  /// In en, this message translates to:
  /// **'VIP customer! Tap to serve them'**
  String get vipHint;

  /// No description provided for @comboLabel.
  ///
  /// In en, this message translates to:
  /// **'Combo ×{n}'**
  String comboLabel(int n);

  /// No description provided for @dailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reward'**
  String get dailyTitle;

  /// No description provided for @dailyDay.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String dailyDay(int n);

  /// No description provided for @dailyClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get dailyClaim;

  /// No description provided for @dailyTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow for a bigger reward!'**
  String get dailyTomorrow;

  /// No description provided for @dailyClaimedToday.
  ///
  /// In en, this message translates to:
  /// **'You already collected today\'s reward. Come back tomorrow for a bigger one!'**
  String get dailyClaimedToday;

  /// No description provided for @dailyFirstTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Your first daily gift arrives tomorrow. Come back then!'**
  String get dailyFirstTomorrow;

  /// No description provided for @dailyButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Daily reward'**
  String get dailyButtonTooltip;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back!'**
  String get offlineTitle;

  /// No description provided for @offlineBody.
  ///
  /// In en, this message translates to:
  /// **'Your city earned {amount} while you were away ({duration}).'**
  String offlineBody(String amount, String duration);

  /// No description provided for @offlineCollect.
  ///
  /// In en, this message translates to:
  /// **'Great!'**
  String get offlineCollect;

  /// No description provided for @offlineDouble.
  ///
  /// In en, this message translates to:
  /// **'Double it'**
  String get offlineDouble;

  /// No description provided for @promptTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick bonus?'**
  String get promptTitle;

  /// No description provided for @promptBody.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to get double income for 5 minutes.'**
  String get promptBody;

  /// No description provided for @promptWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch ad'**
  String get promptWatch;

  /// No description provided for @promptNo.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get promptNo;

  /// No description provided for @stageCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Stage {n} complete!'**
  String stageCompleteTitle(int n);

  /// No description provided for @stageCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your city is growing! Buildings can now reach level {cap}.'**
  String stageCompleteBody(int cap);

  /// No description provided for @stageNewBuilding.
  ///
  /// In en, this message translates to:
  /// **'New building unlocked: {building}'**
  String stageNewBuilding(String building);

  /// No description provided for @stageContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get stageContinue;

  /// No description provided for @gameCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'City rebuilt!'**
  String get gameCompleteTitle;

  /// No description provided for @gameCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'You rebuilt the whole city. More stages are coming soon!'**
  String get gameCompleteBody;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get languageAuto;

  /// No description provided for @languageNameEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEn;

  /// No description provided for @languageNameAr.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageNameAr;

  /// No description provided for @languageNameTr.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageNameTr;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @privacyOptions.
  ///
  /// In en, this message translates to:
  /// **'Privacy options'**
  String get privacyOptions;

  /// No description provided for @shareButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share your city'**
  String get shareButtonTooltip;

  /// No description provided for @shareText.
  ///
  /// In en, this message translates to:
  /// **'Look at the city I rebuilt in {appName}!'**
  String shareText(String appName);

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @automationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Accountants and managers'**
  String get automationTooltip;

  /// No description provided for @boostWord.
  ///
  /// In en, this message translates to:
  /// **'income'**
  String get boostWord;

  /// No description provided for @buildingLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get buildingLibrary;

  /// No description provided for @buildingBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get buildingBank;

  /// No description provided for @buildingHotel.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get buildingHotel;

  /// No description provided for @buildingMall.
  ///
  /// In en, this message translates to:
  /// **'Mall'**
  String get buildingMall;

  /// No description provided for @buildingFactory.
  ///
  /// In en, this message translates to:
  /// **'Factory'**
  String get buildingFactory;

  /// No description provided for @buildingStadium.
  ///
  /// In en, this message translates to:
  /// **'Stadium'**
  String get buildingStadium;

  /// No description provided for @buildingTower.
  ///
  /// In en, this message translates to:
  /// **'Office Tower'**
  String get buildingTower;

  /// No description provided for @stageName1.
  ///
  /// In en, this message translates to:
  /// **'Village'**
  String get stageName1;

  /// No description provided for @stageName2.
  ///
  /// In en, this message translates to:
  /// **'Town'**
  String get stageName2;

  /// No description provided for @stageName3.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get stageName3;

  /// No description provided for @nextStage.
  ///
  /// In en, this message translates to:
  /// **'Next stage'**
  String get nextStage;

  /// No description provided for @stageCompleteNext.
  ///
  /// In en, this message translates to:
  /// **'Next map: {name}'**
  String stageCompleteNext(String name);

  /// No description provided for @upgradeLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} {level}/{max}'**
  String upgradeLevelLabel(String name, int level, int max);

  /// No description provided for @questGold.
  ///
  /// In en, this message translates to:
  /// **'Collect gold coins: {count}'**
  String questGold(int count);

  /// No description provided for @questCombo.
  ///
  /// In en, this message translates to:
  /// **'Reach combo ×{count}'**
  String questCombo(int count);

  /// No description provided for @incomePerSec.
  ///
  /// In en, this message translates to:
  /// **'{amount}/s'**
  String incomePerSec(String amount);

  /// No description provided for @storyT_intro.
  ///
  /// In en, this message translates to:
  /// **'After the Flood'**
  String get storyT_intro;

  /// No description provided for @story_intro_1.
  ///
  /// In en, this message translates to:
  /// **'A great flood swept through the valley of Sunrise Hollow. When the water left, it took almost everything with it.'**
  String get story_intro_1;

  /// No description provided for @story_intro_2.
  ///
  /// In en, this message translates to:
  /// **'That\'s you. Elder Salem is waiting at the muddy gate, straw hat on, kettle ready, and a lot of free advice.'**
  String get story_intro_2;

  /// No description provided for @storyT_intro_later.
  ///
  /// In en, this message translates to:
  /// **'Before You Came'**
  String get storyT_intro_later;

  /// No description provided for @story_intro_later_1.
  ///
  /// In en, this message translates to:
  /// **'When the water left, only mud, a few bricks and one stubborn old farmer remained. That farmer was me.'**
  String get story_intro_later_1;

  /// No description provided for @story_intro_later_2.
  ///
  /// In en, this message translates to:
  /// **'I\'ve farmed this valley for sixty years. Today it gets a fresh start, and so do you, Mayor.'**
  String get story_intro_later_2;

  /// No description provided for @storySkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get storySkip;

  /// No description provided for @sheetGives.
  ///
  /// In en, this message translates to:
  /// **'+{amount}/s'**
  String sheetGives(String amount);

  /// No description provided for @sheetAffordableIn.
  ///
  /// In en, this message translates to:
  /// **'Affordable in {time}'**
  String sheetAffordableIn(String time);

  /// No description provided for @storyT_s1_start.
  ///
  /// In en, this message translates to:
  /// **'Welcome, Mayor'**
  String get storyT_s1_start;

  /// No description provided for @story_s1_start_1.
  ///
  /// In en, this message translates to:
  /// **'The bakery is on the house. Tap its bubble to collect coins, then spend them to build it up. Hungry folk pay well!'**
  String get story_s1_start_1;

  /// No description provided for @storyT_s1_market.
  ///
  /// In en, this message translates to:
  /// **'A Real Market'**
  String get storyT_s1_market;

  /// No description provided for @story_s1_market_1.
  ///
  /// In en, this message translates to:
  /// **'A market! Now we can trade, gossip and complain about the weather. Everything a proper village needs.'**
  String get story_s1_market_1;

  /// No description provided for @storyT_first_gold.
  ///
  /// In en, this message translates to:
  /// **'Something Shiny'**
  String get storyT_first_gold;

  /// No description provided for @story_first_gold_1.
  ///
  /// In en, this message translates to:
  /// **'A gold bubble! It\'s shy and fades fast, so tap it quickly. Gold coins are worth far more than plain ones.'**
  String get story_first_gold_1;

  /// No description provided for @storyT_first_auto.
  ///
  /// In en, this message translates to:
  /// **'Helping Hands'**
  String get storyT_first_auto;

  /// No description provided for @story_first_auto_1.
  ///
  /// In en, this message translates to:
  /// **'At last, some help! Helpers collect your coins on their own, but only the plain ones.'**
  String get story_first_auto_1;

  /// No description provided for @story_first_auto_2.
  ///
  /// In en, this message translates to:
  /// **'Combos, gold and VIPs still need your finger. Think of it as a small, very rewarding workout.'**
  String get story_first_auto_2;

  /// No description provided for @storyT_s1_oven.
  ///
  /// In en, this message translates to:
  /// **'A Warm Oven'**
  String get storyT_s1_oven;

  /// No description provided for @story_s1_oven_1.
  ///
  /// In en, this message translates to:
  /// **'Look at that bakery! New oven, new roof, new smell. Even the birds are queuing up outside.'**
  String get story_s1_oven_1;

  /// No description provided for @storyT_s1_q3.
  ///
  /// In en, this message translates to:
  /// **'Good Start, Mayor'**
  String get storyT_s1_q3;

  /// No description provided for @story_s1_q3_1.
  ///
  /// In en, this message translates to:
  /// **'Three jobs done and nobody has run away yet. That\'s better than our last mayor. He was a goat.'**
  String get story_s1_q3_1;

  /// No description provided for @story_s1_q3_2.
  ///
  /// In en, this message translates to:
  /// **'Keep going. Folks here never forget kindness, and a full belly makes a loyal friend.'**
  String get story_s1_q3_2;

  /// No description provided for @storyT_first_vip.
  ///
  /// In en, this message translates to:
  /// **'A Very Important Guest'**
  String get storyT_first_vip;

  /// No description provided for @story_first_vip_1.
  ///
  /// In en, this message translates to:
  /// **'A VIP is strolling by in very fancy shoes! Tap them for a big tip before they wander off.'**
  String get story_first_vip_1;

  /// No description provided for @storyT_combo_4.
  ///
  /// In en, this message translates to:
  /// **'On a Roll'**
  String get storyT_combo_4;

  /// No description provided for @story_combo_4_1.
  ///
  /// In en, this message translates to:
  /// **'Combo ×4! Tap bubbles quickly, one after another, and the bonus keeps growing. Your fingers are fast!'**
  String get story_combo_4_1;

  /// No description provided for @storyT_s1_well.
  ///
  /// In en, this message translates to:
  /// **'Clean Water'**
  String get storyT_s1_well;

  /// No description provided for @story_s1_well_1.
  ///
  /// In en, this message translates to:
  /// **'The well works! Cold, clear water. Nothing makes a village smile like not drinking from puddles.'**
  String get story_s1_well_1;

  /// No description provided for @story_s1_well_2.
  ///
  /// In en, this message translates to:
  /// **'Bread and water, Mayor. We\'re officially a village again. Let\'s keep building.'**
  String get story_s1_well_2;

  /// No description provided for @storyT_s1_ready.
  ///
  /// In en, this message translates to:
  /// **'The River Calls'**
  String get storyT_s1_ready;

  /// No description provided for @story_s1_ready_1.
  ///
  /// In en, this message translates to:
  /// **'Look at Sunrise Hollow now! Smoke from the chimneys, laughter in the lanes. That\'s your doing, Mayor.'**
  String get story_s1_ready_1;

  /// No description provided for @story_s1_ready_2.
  ///
  /// In en, this message translates to:
  /// **'Lately the river has been whispering. Downstream, the town of Riverbend has nobody to lead it.'**
  String get story_s1_ready_2;

  /// No description provided for @story_s1_ready_3.
  ///
  /// In en, this message translates to:
  /// **'I\'m too old to move, but you aren\'t. Go when you\'re ready. We\'ll keep your chair warm.'**
  String get story_s1_ready_3;

  /// No description provided for @storyT_s2_start.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Riverbend'**
  String get storyT_s2_start;

  /// No description provided for @story_s2_start_1.
  ///
  /// In en, this message translates to:
  /// **'Hello, Mayor! I\'m Lina, the teacher. Well, the only teacher. Also the janitor and the bell.'**
  String get story_s2_start_1;

  /// No description provided for @story_s2_start_2.
  ///
  /// In en, this message translates to:
  /// **'Riverbend lost its school first, so we start there. Build it up and this town will learn fast.'**
  String get story_s2_start_2;

  /// No description provided for @storyT_s2_hospital.
  ///
  /// In en, this message translates to:
  /// **'Clinic Open'**
  String get storyT_s2_hospital;

  /// No description provided for @story_s2_hospital_1.
  ///
  /// In en, this message translates to:
  /// **'A hospital! Now a scraped knee gets a plaster, not a lecture. Well, a short lecture. I\'m still a teacher.'**
  String get story_s2_hospital_1;

  /// No description provided for @storyT_s2_school.
  ///
  /// In en, this message translates to:
  /// **'A Taller School'**
  String get storyT_s2_school;

  /// No description provided for @story_s2_school_1.
  ///
  /// In en, this message translates to:
  /// **'The school has a second floor! Children run up the stairs, teachers run after them. It is lovely.'**
  String get story_s2_school_1;

  /// No description provided for @storyT_s2_library.
  ///
  /// In en, this message translates to:
  /// **'The Library'**
  String get storyT_s2_library;

  /// No description provided for @story_s2_library_1.
  ///
  /// In en, this message translates to:
  /// **'Books! Hundreds of them, and all dry. Please don\'t tell the river I said that.'**
  String get story_s2_library_1;

  /// No description provided for @story_s2_library_2.
  ///
  /// In en, this message translates to:
  /// **'Knowledge is the safest savings, Mayor. It never loses value, and it only costs a little silence.'**
  String get story_s2_library_2;

  /// No description provided for @storyT_s2_q6.
  ///
  /// In en, this message translates to:
  /// **'Top Marks'**
  String get storyT_s2_q6;

  /// No description provided for @story_s2_q6_1.
  ///
  /// In en, this message translates to:
  /// **'Six jobs done! The whole class gives you top marks. Try not to let it go to your head.'**
  String get story_s2_q6_1;

  /// No description provided for @story_s2_q6_2.
  ///
  /// In en, this message translates to:
  /// **'Riverbend believes in you, Mayor. Even the quiet ones at the back.'**
  String get story_s2_q6_2;

  /// No description provided for @storyT_s2_bank.
  ///
  /// In en, this message translates to:
  /// **'The Bank'**
  String get storyT_s2_bank;

  /// No description provided for @story_s2_bank_1.
  ///
  /// In en, this message translates to:
  /// **'The bank is open! Put a little aside every day. Small coins grow quietly, like patient trees.'**
  String get story_s2_bank_1;

  /// No description provided for @storyT_s2_ready.
  ///
  /// In en, this message translates to:
  /// **'A Railway Rumour'**
  String get storyT_s2_ready;

  /// No description provided for @story_s2_ready_1.
  ///
  /// In en, this message translates to:
  /// **'Mayor, a traveller brought news: engineers are laying a railway all the way to the coast.'**
  String get story_s2_ready_1;

  /// No description provided for @story_s2_ready_2.
  ///
  /// In en, this message translates to:
  /// **'Where the rails end, a great city is waiting to be built. Sea air, tall towers, endless work.'**
  String get story_s2_ready_2;

  /// No description provided for @story_s2_ready_3.
  ///
  /// In en, this message translates to:
  /// **'Riverbend will always be home. But I think the city needs you now. Go, and write to me!'**
  String get story_s2_ready_3;

  /// No description provided for @storyT_s3_start.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Omranha'**
  String get storyT_s3_start;

  /// No description provided for @story_s3_start_1.
  ///
  /// In en, this message translates to:
  /// **'Mayor! Omar, chief engineer. Mind the hat, mind the dust, and please mind the cranes.'**
  String get story_s3_start_1;

  /// No description provided for @story_s3_start_2.
  ///
  /// In en, this message translates to:
  /// **'The rails brought us here. Now we build a city from the ground up. Start with a hotel, visitors need beds!'**
  String get story_s3_start_2;

  /// No description provided for @storyT_s3_mall.
  ///
  /// In en, this message translates to:
  /// **'Shops and Lights'**
  String get storyT_s3_mall;

  /// No description provided for @story_s3_mall_1.
  ///
  /// In en, this message translates to:
  /// **'A mall! Shops, lights and a fountain nobody asked for. Everybody loves the fountain.'**
  String get story_s3_mall_1;

  /// No description provided for @storyT_s3_factory.
  ///
  /// In en, this message translates to:
  /// **'The Factory'**
  String get storyT_s3_factory;

  /// No description provided for @story_s3_factory_1.
  ///
  /// In en, this message translates to:
  /// **'The factory hums! Honest work, honest wages, and a whistle that tells everyone when lunch is.'**
  String get story_s3_factory_1;

  /// No description provided for @storyT_s3_stadium.
  ///
  /// In en, this message translates to:
  /// **'Game Day'**
  String get storyT_s3_stadium;

  /// No description provided for @story_s3_stadium_1.
  ///
  /// In en, this message translates to:
  /// **'A stadium! Cheering for the same team is the fastest way to turn strangers into neighbours.'**
  String get story_s3_stadium_1;

  /// No description provided for @storyT_s3_tower.
  ///
  /// In en, this message translates to:
  /// **'Touch the Sky'**
  String get storyT_s3_tower;

  /// No description provided for @story_s3_tower_1.
  ///
  /// In en, this message translates to:
  /// **'The tower reaches the clouds! From the top you can see the whole skyline, Mayor. Your skyline.'**
  String get story_s3_tower_1;

  /// No description provided for @story_s3_tower_2.
  ///
  /// In en, this message translates to:
  /// **'I measured it twice. It\'s tall. Very tall. Please don\'t make me climb it again.'**
  String get story_s3_tower_2;

  /// No description provided for @storyT_s3_q9.
  ///
  /// In en, this message translates to:
  /// **'Almost There'**
  String get storyT_s3_q9;

  /// No description provided for @story_s3_q9_1.
  ///
  /// In en, this message translates to:
  /// **'Nine jobs done and the blueprints are nearly empty. I\'ve never seen a mayor work this fast.'**
  String get story_s3_q9_1;

  /// No description provided for @story_s3_q9_2.
  ///
  /// In en, this message translates to:
  /// **'Soon every building will stand tall and this city will glow. I\'d bet my hard hat on it.'**
  String get story_s3_q9_2;

  /// No description provided for @storyT_s3_ready.
  ///
  /// In en, this message translates to:
  /// **'The Big Night'**
  String get storyT_s3_ready;

  /// No description provided for @story_s3_ready_1.
  ///
  /// In en, this message translates to:
  /// **'Every tower, every street, every lamp... Mayor, Omranha City is ready for its big night.'**
  String get story_s3_ready_1;

  /// No description provided for @story_s3_ready_2.
  ///
  /// In en, this message translates to:
  /// **'Press the button when you\'re ready. I\'ll hold the ribbon. The scissors are somewhere. Probably.'**
  String get story_s3_ready_2;

  /// No description provided for @storyT_finale.
  ///
  /// In en, this message translates to:
  /// **'The Mayor of Omranha'**
  String get storyT_finale;

  /// No description provided for @story_finale_1.
  ///
  /// In en, this message translates to:
  /// **'The valley was flooded once. Now lights glow all the way from the village to the sea.'**
  String get story_finale_1;

  /// No description provided for @story_finale_2.
  ///
  /// In en, this message translates to:
  /// **'Sunrise Hollow bakes, Riverbend learns, Omranha City shines. Three homes, one Mayor.'**
  String get story_finale_2;

  /// No description provided for @story_finale_3.
  ///
  /// In en, this message translates to:
  /// **'Salem, Lina and Omar tip their hats. Everyone knows your name. Thank you for rebuilding it all.'**
  String get story_finale_3;

  /// No description provided for @achName_collect50.
  ///
  /// In en, this message translates to:
  /// **'First Fifty'**
  String get achName_collect50;

  /// No description provided for @achDesc_collect50.
  ///
  /// In en, this message translates to:
  /// **'Collect 50 money bubbles.'**
  String get achDesc_collect50;

  /// No description provided for @achName_collect500.
  ///
  /// In en, this message translates to:
  /// **'Bubble Collector'**
  String get achName_collect500;

  /// No description provided for @achDesc_collect500.
  ///
  /// In en, this message translates to:
  /// **'Collect 500 money bubbles.'**
  String get achDesc_collect500;

  /// No description provided for @achName_collect5000.
  ///
  /// In en, this message translates to:
  /// **'Bubble Tycoon'**
  String get achName_collect5000;

  /// No description provided for @achDesc_collect5000.
  ///
  /// In en, this message translates to:
  /// **'Collect 5000 money bubbles.'**
  String get achDesc_collect5000;

  /// No description provided for @achName_vip3.
  ///
  /// In en, this message translates to:
  /// **'Friendly Host'**
  String get achName_vip3;

  /// No description provided for @achDesc_vip3.
  ///
  /// In en, this message translates to:
  /// **'Serve 3 VIP guests.'**
  String get achDesc_vip3;

  /// No description provided for @achName_vip25.
  ///
  /// In en, this message translates to:
  /// **'Red Carpet'**
  String get achName_vip25;

  /// No description provided for @achDesc_vip25.
  ///
  /// In en, this message translates to:
  /// **'Serve 25 VIP guests.'**
  String get achDesc_vip25;

  /// No description provided for @achName_gold5.
  ///
  /// In en, this message translates to:
  /// **'Gold Finder'**
  String get achName_gold5;

  /// No description provided for @achDesc_gold5.
  ///
  /// In en, this message translates to:
  /// **'Collect 5 gold coins.'**
  String get achDesc_gold5;

  /// No description provided for @achName_gold30.
  ///
  /// In en, this message translates to:
  /// **'Gold Rush'**
  String get achName_gold30;

  /// No description provided for @achDesc_gold30.
  ///
  /// In en, this message translates to:
  /// **'Collect 30 gold coins.'**
  String get achDesc_gold30;

  /// No description provided for @achName_combo4.
  ///
  /// In en, this message translates to:
  /// **'Quick Fingers'**
  String get achName_combo4;

  /// No description provided for @achDesc_combo4.
  ///
  /// In en, this message translates to:
  /// **'Reach a combo of ×4.'**
  String get achDesc_combo4;

  /// No description provided for @achName_combo8.
  ///
  /// In en, this message translates to:
  /// **'Combo Master'**
  String get achName_combo8;

  /// No description provided for @achDesc_combo8.
  ///
  /// In en, this message translates to:
  /// **'Reach a combo of ×8.'**
  String get achDesc_combo8;

  /// No description provided for @achName_stage1.
  ///
  /// In en, this message translates to:
  /// **'Village Rebuilt'**
  String get achName_stage1;

  /// No description provided for @achDesc_stage1.
  ///
  /// In en, this message translates to:
  /// **'Rebuild Sunrise Hollow and move on to Riverbend.'**
  String get achDesc_stage1;

  /// No description provided for @achName_stage2.
  ///
  /// In en, this message translates to:
  /// **'Town Rebuilt'**
  String get achName_stage2;

  /// No description provided for @achDesc_stage2.
  ///
  /// In en, this message translates to:
  /// **'Rebuild Riverbend and move on to Omranha City.'**
  String get achDesc_stage2;

  /// No description provided for @achName_stage3.
  ///
  /// In en, this message translates to:
  /// **'City Rebuilt'**
  String get achName_stage3;

  /// No description provided for @achDesc_stage3.
  ///
  /// In en, this message translates to:
  /// **'Finish Omranha City and complete the story.'**
  String get achDesc_stage3;

  /// No description provided for @achName_build12.
  ///
  /// In en, this message translates to:
  /// **'Master Builder'**
  String get achName_build12;

  /// No description provided for @achDesc_build12.
  ///
  /// In en, this message translates to:
  /// **'Build all 12 buildings across the three stages.'**
  String get achDesc_build12;

  /// No description provided for @achName_upgrade100.
  ///
  /// In en, this message translates to:
  /// **'Handy Mayor'**
  String get achName_upgrade100;

  /// No description provided for @achDesc_upgrade100.
  ///
  /// In en, this message translates to:
  /// **'Buy 100 building levels.'**
  String get achDesc_upgrade100;

  /// No description provided for @achName_upgrade1000.
  ///
  /// In en, this message translates to:
  /// **'Never Stops Building'**
  String get achName_upgrade1000;

  /// No description provided for @achDesc_upgrade1000.
  ///
  /// In en, this message translates to:
  /// **'Buy 1000 building levels.'**
  String get achDesc_upgrade1000;

  /// No description provided for @achName_days3.
  ///
  /// In en, this message translates to:
  /// **'Regular Visitor'**
  String get achName_days3;

  /// No description provided for @achDesc_days3.
  ///
  /// In en, this message translates to:
  /// **'Play on 3 different days.'**
  String get achDesc_days3;

  /// No description provided for @achName_days7.
  ///
  /// In en, this message translates to:
  /// **'Loyal Mayor'**
  String get achName_days7;

  /// No description provided for @achDesc_days7.
  ///
  /// In en, this message translates to:
  /// **'Play on 7 different days.'**
  String get achDesc_days7;

  /// No description provided for @speakerElder.
  ///
  /// In en, this message translates to:
  /// **'Elder Salem'**
  String get speakerElder;

  /// No description provided for @speakerTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher Lina'**
  String get speakerTeacher;

  /// No description provided for @speakerEngineer.
  ///
  /// In en, this message translates to:
  /// **'Engineer Omar'**
  String get speakerEngineer;

  /// No description provided for @storyNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get storyNext;

  /// No description provided for @storyContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get storyContinue;

  /// No description provided for @chronicleTitle.
  ///
  /// In en, this message translates to:
  /// **'Chronicle'**
  String get chronicleTitle;

  /// No description provided for @chronicleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Chronicle'**
  String get chronicleTooltip;

  /// No description provided for @chronicleCount.
  ///
  /// In en, this message translates to:
  /// **'{n}/{total} chapters'**
  String chronicleCount(int n, int total);

  /// No description provided for @chronicleLocked.
  ///
  /// In en, this message translates to:
  /// **'???'**
  String get chronicleLocked;

  /// No description provided for @chronicleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a chapter to read it again'**
  String get chronicleHint;

  /// No description provided for @trophiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Trophies'**
  String get trophiesTitle;

  /// No description provided for @trophiesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Trophies'**
  String get trophiesTooltip;

  /// No description provided for @trophiesCount.
  ///
  /// In en, this message translates to:
  /// **'{n}/{total} unlocked'**
  String trophiesCount(int n, int total);

  /// No description provided for @trophyClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get trophyClaim;

  /// No description provided for @trophyUnlockedToast.
  ///
  /// In en, this message translates to:
  /// **'Trophy unlocked: {name}'**
  String trophyUnlockedToast(String name);

  /// No description provided for @milestoneBanner.
  ///
  /// In en, this message translates to:
  /// **'{building} level {level}: income ×{mult}!'**
  String milestoneBanner(String building, int level, String mult);

  /// No description provided for @guideTip1_1.
  ///
  /// In en, this message translates to:
  /// **'Tap bubbles one after another and your combo grows. Quick fingers earn bonus coins!'**
  String get guideTip1_1;

  /// No description provided for @guideTip1_2.
  ///
  /// In en, this message translates to:
  /// **'See a gold coin? Grab it fast, it only stays a few seconds.'**
  String get guideTip1_2;

  /// No description provided for @guideTip1_3.
  ///
  /// In en, this message translates to:
  /// **'A VIP is walking by! Tap them for a big tip.'**
  String get guideTip1_3;

  /// No description provided for @guideTip1_4.
  ///
  /// In en, this message translates to:
  /// **'Helpers collect the plain coins for you. The calculator button hires them.'**
  String get guideTip1_4;

  /// No description provided for @guideTip1_5.
  ///
  /// In en, this message translates to:
  /// **'Come back every day for a gift. Seven days in a row is the best.'**
  String get guideTip1_5;

  /// No description provided for @guideTip1_6.
  ///
  /// In en, this message translates to:
  /// **'Every level makes a building earn more, and some levels double its income!'**
  String get guideTip1_6;

  /// No description provided for @guideTip2_1.
  ///
  /// In en, this message translates to:
  /// **'A combo is just tapping in rhythm. Keep the chain going and the bonus keeps growing.'**
  String get guideTip2_1;

  /// No description provided for @guideTip2_2.
  ///
  /// In en, this message translates to:
  /// **'Gold coins are rare and quick. Spot one and tap before it fades.'**
  String get guideTip2_2;

  /// No description provided for @guideTip2_3.
  ///
  /// In en, this message translates to:
  /// **'VIP visitors pay generously. Don\'t let them leave without a tap.'**
  String get guideTip2_3;

  /// No description provided for @guideTip2_4.
  ///
  /// In en, this message translates to:
  /// **'Managers work even while you rest. Check the calculator button for upgrades.'**
  String get guideTip2_4;

  /// No description provided for @guideTip2_5.
  ///
  /// In en, this message translates to:
  /// **'Your daily gift is waiting in the gift box. A little coin each day adds up!'**
  String get guideTip2_5;

  /// No description provided for @guideTip2_6.
  ///
  /// In en, this message translates to:
  /// **'Special levels give a big income boost. Keep upgrading and you will see them.'**
  String get guideTip2_6;

  /// No description provided for @guideTip3_1.
  ///
  /// In en, this message translates to:
  /// **'Chain your collects to build a combo. A good engineer loves efficiency.'**
  String get guideTip3_1;

  /// No description provided for @guideTip3_2.
  ///
  /// In en, this message translates to:
  /// **'Gold coin on the map! Tap it before the timer ring runs out.'**
  String get guideTip3_2;

  /// No description provided for @guideTip3_3.
  ///
  /// In en, this message translates to:
  /// **'VIPs bring serious money. Spot the crown and tap.'**
  String get guideTip3_3;

  /// No description provided for @guideTip3_4.
  ///
  /// In en, this message translates to:
  /// **'Automation handles the plain coins. Combos, gold and VIPs still need you.'**
  String get guideTip3_4;

  /// No description provided for @guideTip3_5.
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget the daily gift. Free coins, no engineering required.'**
  String get guideTip3_5;

  /// No description provided for @guideTip3_6.
  ///
  /// In en, this message translates to:
  /// **'Milestone levels multiply a building\'s income. Aim for the next one!'**
  String get guideTip3_6;

  /// No description provided for @storyT_s1_house.
  ///
  /// In en, this message translates to:
  /// **'A Roof Over Our Heads'**
  String get storyT_s1_house;

  /// No description provided for @story_s1_house_1.
  ///
  /// In en, this message translates to:
  /// **'A new house! Families slept in tents since the flood. Tonight they sleep under a real roof.'**
  String get story_s1_house_1;

  /// No description provided for @story_s1_house_2.
  ///
  /// In en, this message translates to:
  /// **'More homes bring more neighbours, and neighbours pay a little rent. Build where the signs say \'for rent\'.'**
  String get story_s1_house_2;

  /// No description provided for @storyT_s1_worry.
  ///
  /// In en, this message translates to:
  /// **'The First Worry'**
  String get storyT_s1_worry;

  /// No description provided for @story_s1_worry_1.
  ///
  /// In en, this message translates to:
  /// **'Mayor, folks are worried! See the red sign on the map? That\'s a problem waiting for you.'**
  String get story_s1_worry_1;

  /// No description provided for @story_s1_worry_2.
  ///
  /// In en, this message translates to:
  /// **'Tap it to see what\'s wrong. Pay to fix it now, or build the right project so it stays fixed.'**
  String get story_s1_worry_2;

  /// No description provided for @storyT_s1_project.
  ///
  /// In en, this message translates to:
  /// **'Something for Everyone'**
  String get storyT_s1_project;

  /// No description provided for @story_s1_project_1.
  ///
  /// In en, this message translates to:
  /// **'Our first civic project! It earns no coins, but people feel it. Happy people work harder, you know.'**
  String get story_s1_project_1;

  /// No description provided for @story_s1_project_2.
  ///
  /// In en, this message translates to:
  /// **'Watch the bars on the Mayor board: schooling, health, clean streets and homes. The coins follow.'**
  String get story_s1_project_2;

  /// No description provided for @storyT_s1_people.
  ///
  /// In en, this message translates to:
  /// **'A Growing Village'**
  String get storyT_s1_people;

  /// No description provided for @story_s1_people_1.
  ///
  /// In en, this message translates to:
  /// **'Sixty people live here now! I remember when it was just me, a goat and a very wet hat.'**
  String get story_s1_people_1;

  /// No description provided for @storyT_s2_blackout.
  ///
  /// In en, this message translates to:
  /// **'Lights Out'**
  String get storyT_s2_blackout;

  /// No description provided for @story_s2_blackout_1.
  ///
  /// In en, this message translates to:
  /// **'The lights went out! A blackout halves a building\'s income. Pay the electricians or wait it out.'**
  String get story_s2_blackout_1;

  /// No description provided for @story_s2_blackout_2.
  ///
  /// In en, this message translates to:
  /// **'I\'ll keep teaching by candlelight. Very romantic. Very hard to read the blackboard.'**
  String get story_s2_blackout_2;

  /// No description provided for @storyT_s2_night.
  ///
  /// In en, this message translates to:
  /// **'Night School'**
  String get storyT_s2_night;

  /// No description provided for @story_s2_night_1.
  ///
  /// In en, this message translates to:
  /// **'Night school is open! Bakers, guards and grandmas are learning to read. Riverbend never sleeps now.'**
  String get story_s2_night_1;

  /// No description provided for @storyT_s2_stars.
  ///
  /// In en, this message translates to:
  /// **'Four Stars'**
  String get storyT_s2_stars;

  /// No description provided for @story_s2_stars_1.
  ///
  /// In en, this message translates to:
  /// **'Four stars for Riverbend! That\'s an A minus, Mayor. I never give an A plus on the first try.'**
  String get story_s2_stars_1;

  /// No description provided for @storyT_s3_university.
  ///
  /// In en, this message translates to:
  /// **'The University'**
  String get storyT_s3_university;

  /// No description provided for @story_s3_university_1.
  ///
  /// In en, this message translates to:
  /// **'A university! Young engineers like me, only smarter. Please don\'t tell them I said that.'**
  String get story_s3_university_1;

  /// No description provided for @story_s3_university_2.
  ///
  /// In en, this message translates to:
  /// **'Clever people find clever fixes. Education stays high and the dropouts come back to class.'**
  String get story_s3_university_2;

  /// No description provided for @storyT_s3_people.
  ///
  /// In en, this message translates to:
  /// **'Three Hundred Strong'**
  String get storyT_s3_people;

  /// No description provided for @story_s3_people_1.
  ///
  /// In en, this message translates to:
  /// **'Three hundred people call Omranha home! The trains are full and the streets are busy. Mind the traffic.'**
  String get story_s3_people_1;

  /// No description provided for @storyT_s3_stars.
  ///
  /// In en, this message translates to:
  /// **'Five Stars'**
  String get storyT_s3_stars;

  /// No description provided for @story_s3_stars_1.
  ///
  /// In en, this message translates to:
  /// **'Five stars! Clean streets, healthy people, homes for everyone. My blueprints never looked this good.'**
  String get story_s3_stars_1;

  /// No description provided for @story_s3_stars_2.
  ///
  /// In en, this message translates to:
  /// **'This is what a city should be, Mayor. I\'m putting your picture up in the control room.'**
  String get story_s3_stars_2;

  /// No description provided for @achName_houses5.
  ///
  /// In en, this message translates to:
  /// **'Landlord'**
  String get achName_houses5;

  /// No description provided for @achDesc_houses5.
  ///
  /// In en, this message translates to:
  /// **'Build or upgrade 5 houses.'**
  String get achDesc_houses5;

  /// No description provided for @achName_houses30.
  ///
  /// In en, this message translates to:
  /// **'Property Tycoon'**
  String get achName_houses30;

  /// No description provided for @achDesc_houses30.
  ///
  /// In en, this message translates to:
  /// **'Build or upgrade 30 houses.'**
  String get achDesc_houses30;

  /// No description provided for @achName_solve5.
  ///
  /// In en, this message translates to:
  /// **'Problem Solver'**
  String get achName_solve5;

  /// No description provided for @achDesc_solve5.
  ///
  /// In en, this message translates to:
  /// **'Solve 5 city problems.'**
  String get achDesc_solve5;

  /// No description provided for @achName_solve40.
  ///
  /// In en, this message translates to:
  /// **'Trusted Mayor'**
  String get achName_solve40;

  /// No description provided for @achDesc_solve40.
  ///
  /// In en, this message translates to:
  /// **'Solve 40 city problems.'**
  String get achDesc_solve40;

  /// No description provided for @achName_projects10.
  ///
  /// In en, this message translates to:
  /// **'Civic Builder'**
  String get achName_projects10;

  /// No description provided for @achDesc_projects10.
  ///
  /// In en, this message translates to:
  /// **'Build 10 levels of civic projects.'**
  String get achDesc_projects10;

  /// No description provided for @achName_pop300.
  ///
  /// In en, this message translates to:
  /// **'Big City'**
  String get achName_pop300;

  /// No description provided for @achDesc_pop300.
  ///
  /// In en, this message translates to:
  /// **'Reach a population of 300.'**
  String get achDesc_pop300;

  /// No description provided for @achName_stars5.
  ///
  /// In en, this message translates to:
  /// **'Five-Star City'**
  String get achName_stars5;

  /// No description provided for @achDesc_stars5.
  ///
  /// In en, this message translates to:
  /// **'Earn a five-star city rating.'**
  String get achDesc_stars5;

  /// No description provided for @proj_well_pipes_name.
  ///
  /// In en, this message translates to:
  /// **'Water Pipes'**
  String get proj_well_pipes_name;

  /// No description provided for @proj_well_pipes_desc.
  ///
  /// In en, this message translates to:
  /// **'Clean water to every door. Better health and cleaner streets.'**
  String get proj_well_pipes_desc;

  /// No description provided for @proj_compost_name.
  ///
  /// In en, this message translates to:
  /// **'Compost Yard'**
  String get proj_compost_name;

  /// No description provided for @proj_compost_desc.
  ///
  /// In en, this message translates to:
  /// **'Turns kitchen scraps into soil. Keeps the village clean.'**
  String get proj_compost_desc;

  /// No description provided for @proj_schoolhouse_name.
  ///
  /// In en, this message translates to:
  /// **'Schoolhouse'**
  String get proj_schoolhouse_name;

  /// No description provided for @proj_schoolhouse_desc.
  ///
  /// In en, this message translates to:
  /// **'One room, one teacher, lots of curious kids. Raises education.'**
  String get proj_schoolhouse_desc;

  /// No description provided for @proj_clinic_name.
  ///
  /// In en, this message translates to:
  /// **'Village Clinic'**
  String get proj_clinic_name;

  /// No description provided for @proj_clinic_desc.
  ///
  /// In en, this message translates to:
  /// **'A nurse, a warm bed and plenty of tea. Raises health.'**
  String get proj_clinic_desc;

  /// No description provided for @proj_park_name.
  ///
  /// In en, this message translates to:
  /// **'Park'**
  String get proj_park_name;

  /// No description provided for @proj_park_desc.
  ///
  /// In en, this message translates to:
  /// **'Trees, benches and fresh air. Cleaner air, happier people.'**
  String get proj_park_desc;

  /// No description provided for @proj_recycling_name.
  ///
  /// In en, this message translates to:
  /// **'Recycling Center'**
  String get proj_recycling_name;

  /// No description provided for @proj_recycling_desc.
  ///
  /// In en, this message translates to:
  /// **'Sorts the trash so the streets stay clean.'**
  String get proj_recycling_desc;

  /// No description provided for @proj_vaccination_name.
  ///
  /// In en, this message translates to:
  /// **'Vaccination Drive'**
  String get proj_vaccination_name;

  /// No description provided for @proj_vaccination_desc.
  ///
  /// In en, this message translates to:
  /// **'A shot for everyone. Keeps outbreaks away and raises health.'**
  String get proj_vaccination_desc;

  /// No description provided for @proj_night_school_name.
  ///
  /// In en, this message translates to:
  /// **'Night School'**
  String get proj_night_school_name;

  /// No description provided for @proj_night_school_desc.
  ///
  /// In en, this message translates to:
  /// **'Evening classes for grown-ups. Raises education.'**
  String get proj_night_school_desc;

  /// No description provided for @proj_university_name.
  ///
  /// In en, this message translates to:
  /// **'University'**
  String get proj_university_name;

  /// No description provided for @proj_university_desc.
  ///
  /// In en, this message translates to:
  /// **'Lecture halls and labs. A big boost to education.'**
  String get proj_university_desc;

  /// No description provided for @proj_metro_name.
  ///
  /// In en, this message translates to:
  /// **'Metro Line'**
  String get proj_metro_name;

  /// No description provided for @proj_metro_desc.
  ///
  /// In en, this message translates to:
  /// **'Fast trains under the city. Less traffic, happier people.'**
  String get proj_metro_desc;

  /// No description provided for @proj_clinics_name.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhood Clinics'**
  String get proj_clinics_name;

  /// No description provided for @proj_clinics_desc.
  ///
  /// In en, this message translates to:
  /// **'A clinic on every block. Raises health.'**
  String get proj_clinics_desc;

  /// No description provided for @prob_housing_name.
  ///
  /// In en, this message translates to:
  /// **'Housing Shortage'**
  String get prob_housing_name;

  /// No description provided for @prob_housing_desc.
  ///
  /// In en, this message translates to:
  /// **'People have nowhere to live. Build or upgrade houses.'**
  String get prob_housing_desc;

  /// No description provided for @prob_garbage_name.
  ///
  /// In en, this message translates to:
  /// **'Garbage Pile-up'**
  String get prob_garbage_name;

  /// No description provided for @prob_garbage_desc.
  ///
  /// In en, this message translates to:
  /// **'Trash is piling up and the streets are getting dirty.'**
  String get prob_garbage_desc;

  /// No description provided for @prob_outbreak_name.
  ///
  /// In en, this message translates to:
  /// **'Outbreak'**
  String get prob_outbreak_name;

  /// No description provided for @prob_outbreak_desc.
  ///
  /// In en, this message translates to:
  /// **'People are falling sick and health keeps dropping.'**
  String get prob_outbreak_desc;

  /// No description provided for @prob_dropout_name.
  ///
  /// In en, this message translates to:
  /// **'School Dropouts'**
  String get prob_dropout_name;

  /// No description provided for @prob_dropout_desc.
  ///
  /// In en, this message translates to:
  /// **'Children are skipping school and education keeps dropping.'**
  String get prob_dropout_desc;

  /// No description provided for @prob_blackout_name.
  ///
  /// In en, this message translates to:
  /// **'Blackout'**
  String get prob_blackout_name;

  /// No description provided for @prob_blackout_desc.
  ///
  /// In en, this message translates to:
  /// **'The power is out. This building earns half until it is fixed.'**
  String get prob_blackout_desc;

  /// No description provided for @cityEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get cityEducation;

  /// No description provided for @cityHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get cityHealth;

  /// No description provided for @cityClean.
  ///
  /// In en, this message translates to:
  /// **'Cleanliness'**
  String get cityClean;

  /// No description provided for @cityHappiness.
  ///
  /// In en, this message translates to:
  /// **'Happiness: {val}%'**
  String cityHappiness(int val);

  /// No description provided for @cityHousing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get cityHousing;

  /// No description provided for @cityPopulation.
  ///
  /// In en, this message translates to:
  /// **'Population'**
  String get cityPopulation;

  /// No description provided for @rentCheap.
  ///
  /// In en, this message translates to:
  /// **'Cheap rent'**
  String get rentCheap;

  /// No description provided for @rentFair.
  ///
  /// In en, this message translates to:
  /// **'Fair rent'**
  String get rentFair;

  /// No description provided for @rentHigh.
  ///
  /// In en, this message translates to:
  /// **'High rent'**
  String get rentHigh;

  /// Why a civic project level is locked: a building of the stage must reach a level first.
  ///
  /// In en, this message translates to:
  /// **'Needs {building} at level {level}'**
  String cityLockLane(String building, int level);

  /// Why a civic project level is locked: a city indicator (e.g. Education) must reach a value first.
  ///
  /// In en, this message translates to:
  /// **'Needs {indicator} {value}+'**
  String cityLockIndicator(String indicator, int value);

  /// No description provided for @mayorTitle.
  ///
  /// In en, this message translates to:
  /// **'Mayor\'s Board'**
  String get mayorTitle;

  /// No description provided for @mayorTabCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get mayorTabCity;

  /// No description provided for @mayorTabProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get mayorTabProjects;

  /// City rating read out for the star row (accessibility) and the HUD badge.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 5 stars'**
  String cityStarsLabel(int stars);

  /// Income multiplier the city's happiness gives, e.g. Income ×1.12.
  ///
  /// In en, this message translates to:
  /// **'Income ×{mult}'**
  String cityIncomeMult(String mult);

  /// Label over the number of people the homes can hold.
  ///
  /// In en, this message translates to:
  /// **'Room for'**
  String get cityCapacity;

  /// Label over the number of people who would like to move into the city.
  ///
  /// In en, this message translates to:
  /// **'Want to live here'**
  String get cityDemand;

  /// No description provided for @cityProblemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get cityProblemsTitle;

  /// No description provided for @cityNoProblems.
  ///
  /// In en, this message translates to:
  /// **'Everything runs smoothly, Mayor!'**
  String get cityNoProblems;

  /// No description provided for @citySolve.
  ///
  /// In en, this message translates to:
  /// **'Solve'**
  String get citySolve;

  /// Hint on a problem card: this civic project solves it for free.
  ///
  /// In en, this message translates to:
  /// **'Or build: {project}'**
  String cityFixedBy(String project);

  /// No description provided for @cityShortage.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a home: {n}'**
  String cityShortage(int n);

  /// No description provided for @cityVacancy.
  ///
  /// In en, this message translates to:
  /// **'Empty homes: {n}'**
  String cityVacancy(int n);

  /// No description provided for @cityBalanced.
  ///
  /// In en, this message translates to:
  /// **'Homes match the people'**
  String get cityBalanced;

  /// No description provided for @cityRentPerSec.
  ///
  /// In en, this message translates to:
  /// **'Rent {amount}/s'**
  String cityRentPerSec(String amount);

  /// No description provided for @cityRentPolicy.
  ///
  /// In en, this message translates to:
  /// **'Rent policy'**
  String get cityRentPolicy;

  /// What the chosen rent policy does, e.g. Rent ×0.6, happiness +8.
  ///
  /// In en, this message translates to:
  /// **'Rent ×{mult}, happiness {happy}'**
  String cityPolicyEffect(String mult, String happy);

  /// No description provided for @cityLotTitle.
  ///
  /// In en, this message translates to:
  /// **'Lot {n}'**
  String cityLotTitle(int n);

  /// No description provided for @cityLotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty lot: build a home!'**
  String get cityLotEmpty;

  /// No description provided for @cityLotRoom.
  ///
  /// In en, this message translates to:
  /// **'Room for {n}'**
  String cityLotRoom(int n);

  /// No description provided for @cityLotNext.
  ///
  /// In en, this message translates to:
  /// **'Next level: room for {n}'**
  String cityLotNext(int n);

  /// No description provided for @cityGainLine.
  ///
  /// In en, this message translates to:
  /// **'Each level: {gains}'**
  String cityGainLine(String gains);

  /// No description provided for @cityGainItem.
  ///
  /// In en, this message translates to:
  /// **'+{value} {indicator}'**
  String cityGainItem(String value, String indicator);

  /// No description provided for @cityOnMap.
  ///
  /// In en, this message translates to:
  /// **'Appears on the map'**
  String get cityOnMap;

  /// No description provided for @cityThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you, Mayor!'**
  String get cityThanks;

  /// No description provided for @cityToastHouse.
  ///
  /// In en, this message translates to:
  /// **'Home built! Room for {n} more'**
  String cityToastHouse(int n);

  /// No description provided for @cityToastProject.
  ///
  /// In en, this message translates to:
  /// **'{name} built (level {level})'**
  String cityToastProject(String name, int level);

  /// No description provided for @cityBannerProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem: {name}'**
  String cityBannerProblem(String name);

  /// No description provided for @cityBannerPopulation.
  ///
  /// In en, this message translates to:
  /// **'{population} residents!'**
  String cityBannerPopulation(int population);

  /// No description provided for @cityBannerStars.
  ///
  /// In en, this message translates to:
  /// **'City rating: {stars} stars!'**
  String cityBannerStars(int stars);

  /// No description provided for @bld_house_name.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get bld_house_name;

  /// No description provided for @bld_house_desc.
  ///
  /// In en, this message translates to:
  /// **'Homes for new residents. Bigger levels house more families and pay more rent.'**
  String get bld_house_desc;

  /// No description provided for @bld_school_name.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get bld_school_name;

  /// No description provided for @bld_school_desc.
  ///
  /// In en, this message translates to:
  /// **'Classrooms for the children. Raises education for as many residents as it can serve.'**
  String get bld_school_desc;

  /// No description provided for @bld_clinic_name.
  ///
  /// In en, this message translates to:
  /// **'Clinic'**
  String get bld_clinic_name;

  /// No description provided for @bld_clinic_desc.
  ///
  /// In en, this message translates to:
  /// **'Doctors and nurses keep people healthy and stop outbreaks.'**
  String get bld_clinic_desc;

  /// No description provided for @bld_waste_name.
  ///
  /// In en, this message translates to:
  /// **'Waste Depot'**
  String get bld_waste_name;

  /// No description provided for @bld_waste_desc.
  ///
  /// In en, this message translates to:
  /// **'Garbage trucks and recycling keep the streets clean.'**
  String get bld_waste_desc;

  /// No description provided for @bld_park_name.
  ///
  /// In en, this message translates to:
  /// **'Park'**
  String get bld_park_name;

  /// No description provided for @bld_park_desc.
  ///
  /// In en, this message translates to:
  /// **'Trees, benches and fountains: green space makes people happy.'**
  String get bld_park_desc;

  /// No description provided for @bld_university_name.
  ///
  /// In en, this message translates to:
  /// **'University'**
  String get bld_university_name;

  /// No description provided for @bld_university_desc.
  ///
  /// In en, this message translates to:
  /// **'A big step for education. Needs a large parcel.'**
  String get bld_university_desc;

  /// No description provided for @bld_power_name.
  ///
  /// In en, this message translates to:
  /// **'Power Plant'**
  String get bld_power_name;

  /// No description provided for @bld_power_desc.
  ///
  /// In en, this message translates to:
  /// **'Solar panels and turbines keep the lights on and the machines running.'**
  String get bld_power_desc;

  /// No description provided for @bld_water_name.
  ///
  /// In en, this message translates to:
  /// **'Water Works'**
  String get bld_water_name;

  /// No description provided for @bld_water_desc.
  ///
  /// In en, this message translates to:
  /// **'Wells, tanks and pipes bring clean water to every street.'**
  String get bld_water_desc;

  /// No description provided for @bld_police_name.
  ///
  /// In en, this message translates to:
  /// **'Police Station'**
  String get bld_police_name;

  /// No description provided for @bld_police_desc.
  ///
  /// In en, this message translates to:
  /// **'Patrols keep the streets safe and the residents calm.'**
  String get bld_police_desc;

  /// No description provided for @bld_firestation_name.
  ///
  /// In en, this message translates to:
  /// **'Fire Station'**
  String get bld_firestation_name;

  /// No description provided for @bld_firestation_desc.
  ///
  /// In en, this message translates to:
  /// **'Fire trucks and a quick crew stand ready for any blaze.'**
  String get bld_firestation_desc;

  /// No description provided for @need_housing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get need_housing;

  /// No description provided for @need_education.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get need_education;

  /// No description provided for @need_health.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get need_health;

  /// No description provided for @need_clean.
  ///
  /// In en, this message translates to:
  /// **'Cleanliness'**
  String get need_clean;

  /// No description provided for @need_parks.
  ///
  /// In en, this message translates to:
  /// **'Parks'**
  String get need_parks;

  /// No description provided for @need_power.
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get need_power;

  /// No description provided for @need_water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get need_water;

  /// No description provided for @need_safety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get need_safety;

  /// No description provided for @need_fire.
  ///
  /// In en, this message translates to:
  /// **'Fire safety'**
  String get need_fire;

  /// No description provided for @zone_housing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get zone_housing;

  /// No description provided for @zone_care.
  ///
  /// In en, this message translates to:
  /// **'Education & health'**
  String get zone_care;

  /// No description provided for @zone_utility.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get zone_utility;

  /// No description provided for @mood_0.
  ///
  /// In en, this message translates to:
  /// **'Furious: people are packing their bags!'**
  String get mood_0;

  /// No description provided for @mood_1.
  ///
  /// In en, this message translates to:
  /// **'Unhappy: residents are grumbling.'**
  String get mood_1;

  /// No description provided for @mood_2.
  ///
  /// In en, this message translates to:
  /// **'So-so: people get by, nothing more.'**
  String get mood_2;

  /// No description provided for @mood_3.
  ///
  /// In en, this message translates to:
  /// **'Content: the town likes its mayor.'**
  String get mood_3;

  /// No description provided for @mood_4.
  ///
  /// In en, this message translates to:
  /// **'Delighted: people sing your praises!'**
  String get mood_4;

  /// No description provided for @district_core.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get district_core;

  /// No description provided for @district_north.
  ///
  /// In en, this message translates to:
  /// **'North'**
  String get district_north;

  /// No description provided for @district_south.
  ///
  /// In en, this message translates to:
  /// **'South'**
  String get district_south;

  /// No description provided for @district_east.
  ///
  /// In en, this message translates to:
  /// **'East'**
  String get district_east;

  /// No description provided for @district_west.
  ///
  /// In en, this message translates to:
  /// **'West'**
  String get district_west;

  /// No description provided for @advice_build_1.
  ///
  /// In en, this message translates to:
  /// **'{count} people want to move in but have nowhere to live. Build or upgrade houses.'**
  String advice_build_1(int count);

  /// No description provided for @advice_build_2.
  ///
  /// In en, this message translates to:
  /// **'Only {pct}% of the children have a classroom. Build or upgrade a {building}.'**
  String advice_build_2(int pct, String building);

  /// No description provided for @advice_build_3.
  ///
  /// In en, this message translates to:
  /// **'Doctors can treat only {pct}% of the residents. Build or upgrade a {building}.'**
  String advice_build_3(int pct, String building);

  /// No description provided for @advice_build_4.
  ///
  /// In en, this message translates to:
  /// **'Only {pct}% of the garbage is collected. Build or upgrade a {building}.'**
  String advice_build_4(int pct, String building);

  /// No description provided for @advice_build_5.
  ///
  /// In en, this message translates to:
  /// **'Green space for only {pct}% of the residents. Build or upgrade a {building}.'**
  String advice_build_5(int pct, String building);

  /// No description provided for @advice_need_power.
  ///
  /// In en, this message translates to:
  /// **'Power covers only {pct}% of the town, so buildings earn less. Build or upgrade a {building}.'**
  String advice_need_power(int pct, String building);

  /// No description provided for @advice_need_water.
  ///
  /// In en, this message translates to:
  /// **'Water reaches only {pct}% of the town, so buildings earn less. Build or upgrade a {building}.'**
  String advice_need_water(int pct, String building);

  /// No description provided for @advice_need_safety.
  ///
  /// In en, this message translates to:
  /// **'Police can watch over only {pct}% of the residents. Build or upgrade a {building}.'**
  String advice_need_safety(int pct, String building);

  /// No description provided for @advice_need_fire.
  ///
  /// In en, this message translates to:
  /// **'Firefighters can cover only {pct}% of the town. Build or upgrade a {building}.'**
  String advice_need_fire(int pct, String building);

  /// No description provided for @advice_build_6.
  ///
  /// In en, this message translates to:
  /// **'The plan calls for a {building}. Pick a parcel and build it.'**
  String advice_build_6(String building);

  /// No description provided for @advice_upgrade_1.
  ///
  /// In en, this message translates to:
  /// **'No free parcel: upgrade a {building} to serve more people.'**
  String advice_upgrade_1(String building);

  /// No description provided for @advice_upgrade_2.
  ///
  /// In en, this message translates to:
  /// **'The plan needs a {building} at level {level}. Upgrade it.'**
  String advice_upgrade_2(String building, int level);

  /// No description provided for @advice_district_1.
  ///
  /// In en, this message translates to:
  /// **'No room left for a {building}. Buy the {district} district.'**
  String advice_district_1(String building, String district);

  /// No description provided for @advice_district_2.
  ///
  /// In en, this message translates to:
  /// **'The plan needs the {district} district. Buy it to get new parcels.'**
  String advice_district_2(String district);

  /// No description provided for @advice_problem_1.
  ///
  /// In en, this message translates to:
  /// **'People sleep in tents! Build houses, or pay for shelter now.'**
  String get advice_problem_1;

  /// No description provided for @advice_problem_2.
  ///
  /// In en, this message translates to:
  /// **'Garbage piles up in the streets! Pay for a clean-up, or build a waste depot.'**
  String get advice_problem_2;

  /// No description provided for @advice_problem_3.
  ///
  /// In en, this message translates to:
  /// **'People are sick! Pay for doctors now, or build a clinic.'**
  String get advice_problem_3;

  /// No description provided for @advice_problem_4.
  ///
  /// In en, this message translates to:
  /// **'Children skip school! Pay for tutors, or build more classrooms.'**
  String get advice_problem_4;

  /// No description provided for @advice_problem_5.
  ///
  /// In en, this message translates to:
  /// **'The power is out! Pay the electricians, or wait for the repair.'**
  String get advice_problem_5;

  /// No description provided for @advice_policy_1.
  ///
  /// In en, this message translates to:
  /// **'High rents make people unhappy. Try fair rent.'**
  String get advice_policy_1;

  /// No description provided for @advice_policy_2.
  ///
  /// In en, this message translates to:
  /// **'Upkeep costs more than rent brings in: the budget is in the red.'**
  String get advice_policy_2;

  /// No description provided for @advice_policy_3.
  ///
  /// In en, this message translates to:
  /// **'Services are underfunded and work at half strength! Keep some coins and cut costs.'**
  String get advice_policy_3;

  /// No description provided for @quest_build.
  ///
  /// In en, this message translates to:
  /// **'Build {building}: {count}'**
  String quest_build(String building, int count);

  /// No description provided for @quest_level.
  ///
  /// In en, this message translates to:
  /// **'Upgrade a {building} to level {level}'**
  String quest_level(String building, int level);

  /// No description provided for @quest_population.
  ///
  /// In en, this message translates to:
  /// **'Reach {count} residents'**
  String quest_population(int count);

  /// No description provided for @quest_disasterDamage.
  ///
  /// In en, this message translates to:
  /// **'Finish the big disaster with damage {max} or less'**
  String quest_disasterDamage(int max);

  /// No description provided for @finaleReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay the finale'**
  String get finaleReplay;

  /// No description provided for @finaleReplayHint.
  ///
  /// In en, this message translates to:
  /// **'Better stars for a bonus, the best result counts'**
  String get finaleReplayHint;

  /// No description provided for @quest_satisfaction.
  ///
  /// In en, this message translates to:
  /// **'Keep satisfaction at {min}%+ for {seconds} s'**
  String quest_satisfaction(int min, int seconds);

  /// No description provided for @quest_coverage.
  ///
  /// In en, this message translates to:
  /// **'{need}: serve {min}% of the residents'**
  String quest_coverage(String need, int min);

  /// No description provided for @quest_district.
  ///
  /// In en, this message translates to:
  /// **'Buy the {district} district'**
  String quest_district(String district);

  /// No description provided for @lock_quests.
  ///
  /// In en, this message translates to:
  /// **'Unlocks after {count} more tasks'**
  String lock_quests(int count);

  /// No description provided for @storyT_s1_hub.
  ///
  /// In en, this message translates to:
  /// **'How Folks Feel'**
  String get storyT_s1_hub;

  /// No description provided for @story_s1_hub_1.
  ///
  /// In en, this message translates to:
  /// **'See the round button with a face? That\'s how your people feel. Tap it to see what they need, Mayor.'**
  String get story_s1_hub_1;

  /// No description provided for @story_s1_hub_2.
  ///
  /// In en, this message translates to:
  /// **'Happy folk earn more. Unhappy folk pack their carts and leave. I\'ve seen it happen. Mostly to goats.'**
  String get story_s1_hub_2;

  /// No description provided for @storyT_s1_homes.
  ///
  /// In en, this message translates to:
  /// **'A Real Roof'**
  String get storyT_s1_homes;

  /// No description provided for @story_s1_homes_1.
  ///
  /// In en, this message translates to:
  /// **'The first house is up! Builders work fast around here, and new homes fill with neighbours right away.'**
  String get story_s1_homes_1;

  /// No description provided for @story_s1_homes_2.
  ///
  /// In en, this message translates to:
  /// **'Homes bring neighbours, and neighbours pay a little rent. More houses, more people, more needs.'**
  String get story_s1_homes_2;

  /// No description provided for @storyT_s1_sick.
  ///
  /// In en, this message translates to:
  /// **'Fever in the Village'**
  String get storyT_s1_sick;

  /// No description provided for @story_s1_sick_1.
  ///
  /// In en, this message translates to:
  /// **'Mayor, people are sick! The old healer can\'t keep up. Pay a doctor for now, or better, build a clinic.'**
  String get story_s1_sick_1;

  /// No description provided for @storyT_s1_clinic.
  ///
  /// In en, this message translates to:
  /// **'The Clinic Opens'**
  String get storyT_s1_clinic;

  /// No description provided for @story_s1_clinic_1.
  ///
  /// In en, this message translates to:
  /// **'A clinic! Each building serves only so many people. Watch the health bar as the village grows.'**
  String get story_s1_clinic_1;

  /// No description provided for @story_s1_clinic_2.
  ///
  /// In en, this message translates to:
  /// **'When it gets crowded, raise the clinic a level or build another. Healthy folk work harder.'**
  String get story_s1_clinic_2;

  /// No description provided for @storyT_s1_school.
  ///
  /// In en, this message translates to:
  /// **'Chalk and Benches'**
  String get storyT_s1_school;

  /// No description provided for @story_s1_school_1.
  ///
  /// In en, this message translates to:
  /// **'Our own school! No more lessons under the olive tree. Children learn in classrooms, not from a button.'**
  String get story_s1_school_1;

  /// No description provided for @storyT_s1_land.
  ///
  /// In en, this message translates to:
  /// **'The East Fields'**
  String get storyT_s1_land;

  /// No description provided for @story_s1_land_1.
  ///
  /// In en, this message translates to:
  /// **'The east fields are ours! More parcels for homes and services. The village is growing past its walls.'**
  String get story_s1_land_1;

  /// No description provided for @storyT_s1_happy.
  ///
  /// In en, this message translates to:
  /// **'Content Neighbours'**
  String get storyT_s1_happy;

  /// No description provided for @story_s1_happy_1.
  ///
  /// In en, this message translates to:
  /// **'Listen, Mayor: people are humming in the streets. Content folk stay, and they tell their cousins.'**
  String get story_s1_happy_1;

  /// No description provided for @storyT_s2_classes.
  ///
  /// In en, this message translates to:
  /// **'Classes Begin'**
  String get storyT_s2_classes;

  /// No description provided for @story_s2_classes_1.
  ///
  /// In en, this message translates to:
  /// **'The school is open and the bell works! Every new family needs desks, so keep an eye on education.'**
  String get story_s2_classes_1;

  /// No description provided for @storyT_s2_land.
  ///
  /// In en, this message translates to:
  /// **'Room to Grow'**
  String get storyT_s2_land;

  /// No description provided for @story_s2_land_1.
  ///
  /// In en, this message translates to:
  /// **'New land for Riverbend! Plan it well: homes near schools, parks near homes. It\'s like a seating chart.'**
  String get story_s2_land_1;

  /// No description provided for @storyT_s2_waste.
  ///
  /// In en, this message translates to:
  /// **'Clean Streets'**
  String get storyT_s2_waste;

  /// No description provided for @story_s2_waste_1.
  ///
  /// In en, this message translates to:
  /// **'The waste depot is running. Trucks at dawn, clean streets by breakfast. Even the cats approve.'**
  String get story_s2_waste_1;

  /// No description provided for @storyT_s2_budget.
  ///
  /// In en, this message translates to:
  /// **'Lesson: The Budget'**
  String get storyT_s2_budget;

  /// No description provided for @story_s2_budget_1.
  ///
  /// In en, this message translates to:
  /// **'A little lesson, Mayor. Every service costs upkeep each second, and rent from homes pays for it first.'**
  String get story_s2_budget_1;

  /// No description provided for @story_s2_budget_2.
  ///
  /// In en, this message translates to:
  /// **'Spend more than rent brings in and the rest comes out of your income. Build what people need, not more.'**
  String get story_s2_budget_2;

  /// No description provided for @storyT_s3_land.
  ///
  /// In en, this message translates to:
  /// **'Two New Districts'**
  String get storyT_s3_land;

  /// No description provided for @story_s3_land_1.
  ///
  /// In en, this message translates to:
  /// **'Two districts bought! The skyline spreads in every direction. I need a bigger map. And more coffee.'**
  String get story_s3_land_1;

  /// No description provided for @storyT_s3_parks.
  ///
  /// In en, this message translates to:
  /// **'Green Lungs'**
  String get storyT_s3_parks;

  /// No description provided for @story_s3_parks_1.
  ///
  /// In en, this message translates to:
  /// **'Three parks! Trees between the towers, benches by the fountains. Even the factory workers smile now.'**
  String get story_s3_parks_1;

  /// No description provided for @storyT_s3_goal.
  ///
  /// In en, this message translates to:
  /// **'The City Hums'**
  String get storyT_s3_goal;

  /// No description provided for @story_s3_goal_1.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction is high and the trains run on time. Keep it there, Mayor: a happy city is a rich city.'**
  String get story_s3_goal_1;

  /// No description provided for @achName_city10.
  ///
  /// In en, this message translates to:
  /// **'Builder'**
  String get achName_city10;

  /// No description provided for @achDesc_city10.
  ///
  /// In en, this message translates to:
  /// **'Finish 10 city buildings or upgrades.'**
  String get achDesc_city10;

  /// No description provided for @achName_city60.
  ///
  /// In en, this message translates to:
  /// **'Master Builder'**
  String get achName_city60;

  /// No description provided for @achDesc_city60.
  ///
  /// In en, this message translates to:
  /// **'Finish 60 city buildings or upgrades.'**
  String get achDesc_city60;

  /// No description provided for @achName_land1.
  ///
  /// In en, this message translates to:
  /// **'New Horizons'**
  String get achName_land1;

  /// No description provided for @achDesc_land1.
  ///
  /// In en, this message translates to:
  /// **'Buy your first district.'**
  String get achDesc_land1;

  /// No description provided for @achName_land8.
  ///
  /// In en, this message translates to:
  /// **'Land Baron'**
  String get achName_land8;

  /// No description provided for @achDesc_land8.
  ///
  /// In en, this message translates to:
  /// **'Buy 8 districts.'**
  String get achDesc_land8;

  /// No description provided for @achName_happy80.
  ///
  /// In en, this message translates to:
  /// **'Content City'**
  String get achName_happy80;

  /// No description provided for @achDesc_happy80.
  ///
  /// In en, this message translates to:
  /// **'Reach 80% satisfaction.'**
  String get achDesc_happy80;

  /// No description provided for @achName_happy95.
  ///
  /// In en, this message translates to:
  /// **'Beloved Mayor'**
  String get achName_happy95;

  /// No description provided for @achDesc_happy95.
  ///
  /// In en, this message translates to:
  /// **'Reach 95% satisfaction.'**
  String get achDesc_happy95;

  /// No description provided for @hubTabStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get hubTabStatus;

  /// No description provided for @hubTabBuildings.
  ///
  /// In en, this message translates to:
  /// **'Buildings'**
  String get hubTabBuildings;

  /// No description provided for @hubTabLand.
  ///
  /// In en, this message translates to:
  /// **'Land'**
  String get hubTabLand;

  /// No description provided for @hubTabPolicy.
  ///
  /// In en, this message translates to:
  /// **'Policy'**
  String get hubTabPolicy;

  /// No description provided for @hubTabGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get hubTabGoals;

  /// No description provided for @hubSatisfaction.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction'**
  String get hubSatisfaction;

  /// No description provided for @hubSatisfactionPct.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction {pct}%'**
  String hubSatisfactionPct(int pct);

  /// No description provided for @hubResidents.
  ///
  /// In en, this message translates to:
  /// **'{pop} residents, homes for {cap}'**
  String hubResidents(int pop, int cap);

  /// No description provided for @hubDevelopTitle.
  ///
  /// In en, this message translates to:
  /// **'What to develop'**
  String get hubDevelopTitle;

  /// No description provided for @hubShowMe.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get hubShowMe;

  /// No description provided for @hubNothingToDo.
  ///
  /// In en, this message translates to:
  /// **'Nothing urgent. Your people are doing fine!'**
  String get hubNothingToDo;

  /// No description provided for @hubNeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs'**
  String get hubNeedsTitle;

  /// No description provided for @hubServed.
  ///
  /// In en, this message translates to:
  /// **'{served} of {total} served'**
  String hubServed(int served, int total);

  /// No description provided for @hubNoFreeParcel.
  ///
  /// In en, this message translates to:
  /// **'No free parcel. Buy more land first.'**
  String get hubNoFreeParcel;

  /// No description provided for @hubBuilt.
  ///
  /// In en, this message translates to:
  /// **'Built: {count}'**
  String hubBuilt(int count);

  /// No description provided for @hubFreeParcels.
  ///
  /// In en, this message translates to:
  /// **'Free parcels: {count}'**
  String hubFreeParcels(int count);

  /// No description provided for @bldServes.
  ///
  /// In en, this message translates to:
  /// **'Serves {n}'**
  String bldServes(int n);

  /// No description provided for @bldUpkeepPerSec.
  ///
  /// In en, this message translates to:
  /// **'Upkeep {amount}/s'**
  String bldUpkeepPerSec(String amount);

  /// No description provided for @bldCapacityLabel.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get bldCapacityLabel;

  /// No description provided for @bldBudgetPerSec.
  ///
  /// In en, this message translates to:
  /// **'Budget {amount}/s'**
  String bldBudgetPerSec(String amount);

  /// No description provided for @buildHereTitle.
  ///
  /// In en, this message translates to:
  /// **'Build here'**
  String get buildHereTitle;

  /// No description provided for @buildSizeS.
  ///
  /// In en, this message translates to:
  /// **'Small plot'**
  String get buildSizeS;

  /// No description provided for @buildSizeL.
  ///
  /// In en, this message translates to:
  /// **'Large plot'**
  String get buildSizeL;

  /// No description provided for @buildNoTypes.
  ///
  /// In en, this message translates to:
  /// **'Nothing can be built on this plot yet.'**
  String get buildNoTypes;

  /// No description provided for @upgradeToLevel.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to level {level}'**
  String upgradeToLevel(int level);

  /// No description provided for @parcelBuilding.
  ///
  /// In en, this message translates to:
  /// **'Under construction'**
  String get parcelBuilding;

  /// No description provided for @parcelUpgrading.
  ///
  /// In en, this message translates to:
  /// **'Upgrading to level {level}'**
  String parcelUpgrading(int level);

  /// No description provided for @landIntro.
  ///
  /// In en, this message translates to:
  /// **'Buy land to get more parcels to build on.'**
  String get landIntro;

  /// No description provided for @landParcels.
  ///
  /// In en, this message translates to:
  /// **'Parcels: {count}'**
  String landParcels(int count);

  /// No description provided for @landBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get landBuy;

  /// No description provided for @landOwned.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get landOwned;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'City budget'**
  String get budgetTitle;

  /// No description provided for @budgetBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}/s'**
  String budgetBalance(String amount);

  /// No description provided for @budgetDeficitNote.
  ///
  /// In en, this message translates to:
  /// **'Upkeep is higher than rent: the rest comes out of your income.'**
  String get budgetDeficitNote;

  /// No description provided for @budgetSurplusNote.
  ///
  /// In en, this message translates to:
  /// **'Rent covers all upkeep. The rest goes to your wallet.'**
  String get budgetSurplusNote;

  /// No description provided for @budgetUnderfunded.
  ///
  /// In en, this message translates to:
  /// **'Underfunded! Services work at half strength until the budget recovers.'**
  String get budgetUnderfunded;

  /// No description provided for @goalsStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'The plan'**
  String get goalsStepsTitle;

  /// No description provided for @goalsFinalTitle.
  ///
  /// In en, this message translates to:
  /// **'Final goals'**
  String get goalsFinalTitle;

  /// No description provided for @goalsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get goalsCurrent;

  /// No description provided for @toastBuildStarted.
  ///
  /// In en, this message translates to:
  /// **'Construction started: {name}'**
  String toastBuildStarted(String name);

  /// No description provided for @toastUpgradeStarted.
  ///
  /// In en, this message translates to:
  /// **'Upgrading {name} to level {level}'**
  String toastUpgradeStarted(String name, int level);

  /// No description provided for @bannerBuilt.
  ///
  /// In en, this message translates to:
  /// **'{name} is ready!'**
  String bannerBuilt(String name);

  /// No description provided for @bannerUpgraded.
  ///
  /// In en, this message translates to:
  /// **'{name} is now level {level}!'**
  String bannerUpgraded(String name, int level);

  /// No description provided for @bannerDistrict.
  ///
  /// In en, this message translates to:
  /// **'The {district} district is yours!'**
  String bannerDistrict(String district);

  /// No description provided for @bannerUnderfunded.
  ///
  /// In en, this message translates to:
  /// **'Budget empty! Services at half strength'**
  String get bannerUnderfunded;

  /// No description provided for @bannerFunded.
  ///
  /// In en, this message translates to:
  /// **'Budget recovered. Services are back'**
  String get bannerFunded;

  /// No description provided for @guideTipCity1.
  ///
  /// In en, this message translates to:
  /// **'The round face button shows how your people feel. Tap it to see what to build next.'**
  String get guideTipCity1;

  /// No description provided for @guideTipCity2.
  ///
  /// In en, this message translates to:
  /// **'Buildings work the moment you buy them. Tap an empty parcel to see what each one would change before you pay.'**
  String get guideTipCity2;

  /// No description provided for @guideTipCity3.
  ///
  /// In en, this message translates to:
  /// **'Each service reaches only so many people. Upgrade it or build another when its bar drops.'**
  String get guideTipCity3;

  /// No description provided for @achName_ads10.
  ///
  /// In en, this message translates to:
  /// **'Sponsored Mayor'**
  String get achName_ads10;

  /// No description provided for @achDesc_ads10.
  ///
  /// In en, this message translates to:
  /// **'Watch 10 free-coin ads.'**
  String get achDesc_ads10;

  /// No description provided for @bld_shelter_name.
  ///
  /// In en, this message translates to:
  /// **'Emergency Shelter'**
  String get bld_shelter_name;

  /// No description provided for @bld_shelter_desc.
  ///
  /// In en, this message translates to:
  /// **'Protects residents and provides relief during natural disasters and emergencies.'**
  String get bld_shelter_desc;

  /// No description provided for @disaster_flood_name.
  ///
  /// In en, this message translates to:
  /// **'Flood'**
  String get disaster_flood_name;

  /// No description provided for @disaster_storm_name.
  ///
  /// In en, this message translates to:
  /// **'Storm'**
  String get disaster_storm_name;

  /// No description provided for @disaster_fire_name.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get disaster_fire_name;

  /// No description provided for @disaster_incident_name.
  ///
  /// In en, this message translates to:
  /// **'Incident'**
  String get disaster_incident_name;

  /// No description provided for @disaster_warning_flood.
  ///
  /// In en, this message translates to:
  /// **'Flood Warning: Rising waters detected!'**
  String get disaster_warning_flood;

  /// No description provided for @disaster_warning_storm.
  ///
  /// In en, this message translates to:
  /// **'Storm Warning: Severe gale approaching!'**
  String get disaster_warning_storm;

  /// No description provided for @disaster_warning_fire.
  ///
  /// In en, this message translates to:
  /// **'Fire Warning: Blaze spreading rapidly!'**
  String get disaster_warning_fire;

  /// No description provided for @disaster_warning_incident.
  ///
  /// In en, this message translates to:
  /// **'Incident Warning: Emergency reported!'**
  String get disaster_warning_incident;

  /// No description provided for @disaster_phase_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get disaster_phase_warning;

  /// No description provided for @disaster_phase_preparation.
  ///
  /// In en, this message translates to:
  /// **'Preparation'**
  String get disaster_phase_preparation;

  /// No description provided for @disaster_phase_impact.
  ///
  /// In en, this message translates to:
  /// **'Impact'**
  String get disaster_phase_impact;

  /// No description provided for @disaster_phase_incident.
  ///
  /// In en, this message translates to:
  /// **'Incident'**
  String get disaster_phase_incident;

  /// No description provided for @disaster_phase_recovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get disaster_phase_recovery;

  /// No description provided for @disaster_help_ad.
  ///
  /// In en, this message translates to:
  /// **'Emergency Help'**
  String get disaster_help_ad;

  /// No description provided for @barCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get barCity;

  /// No description provided for @barShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get barShop;

  /// No description provided for @barBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get barBuild;

  /// No description provided for @barUpgrades.
  ///
  /// In en, this message translates to:
  /// **'Upgrades'**
  String get barUpgrades;

  /// No description provided for @hubTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get hubTabOverview;

  /// No description provided for @hubTabIndicators.
  ///
  /// In en, this message translates to:
  /// **'Indicators'**
  String get hubTabIndicators;

  /// No description provided for @hubTabNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs'**
  String get hubTabNeeds;

  /// No description provided for @hubSecCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get hubSecCity;

  /// No description provided for @hubSecGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get hubSecGoals;

  /// No description provided for @hubSecCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get hubSecCollection;

  /// No description provided for @hubSubIndicators.
  ///
  /// In en, this message translates to:
  /// **'How happy each part of the city is.'**
  String get hubSubIndicators;

  /// No description provided for @hubSubNeeds.
  ///
  /// In en, this message translates to:
  /// **'What people ask for and which building answers it.'**
  String get hubSubNeeds;

  /// No description provided for @hubSubChallenges.
  ///
  /// In en, this message translates to:
  /// **'Small tasks with gifts. Finish them to grow your streak.'**
  String get hubSubChallenges;

  /// No description provided for @hubSubCalendar.
  ///
  /// In en, this message translates to:
  /// **'Open the game each day for a bigger gift.'**
  String get hubSubCalendar;

  /// No description provided for @hubSubLandmarks.
  ///
  /// In en, this message translates to:
  /// **'Build great monuments for the whole region.'**
  String get hubSubLandmarks;

  /// No description provided for @hubSubRank.
  ///
  /// In en, this message translates to:
  /// **'Medals raise your rank and open perks.'**
  String get hubSubRank;

  /// No description provided for @hubSubRegion.
  ///
  /// In en, this message translates to:
  /// **'Five cities, their stars and the rewards.'**
  String get hubSubRegion;

  /// No description provided for @cityPopCap.
  ///
  /// In en, this message translates to:
  /// **'Population: {pop} / {cap}'**
  String cityPopCap(int pop, int cap);

  /// No description provided for @cityNetIncomeSec.
  ///
  /// In en, this message translates to:
  /// **'Net Income: {val}/s'**
  String cityNetIncomeSec(String val);

  /// No description provided for @cityStageProgress.
  ///
  /// In en, this message translates to:
  /// **'Stage Progress: {val}%'**
  String cityStageProgress(int val);

  /// No description provided for @cityDisasterState.
  ///
  /// In en, this message translates to:
  /// **'Disaster: {status}'**
  String cityDisasterState(String status);

  /// No description provided for @cityDisasterCalm.
  ///
  /// In en, this message translates to:
  /// **'Normal & Prepared'**
  String get cityDisasterCalm;

  /// No description provided for @cityDisasterActive.
  ///
  /// In en, this message translates to:
  /// **'Active: {name} (-{pct}% penalty)'**
  String cityDisasterActive(String name, int pct);

  /// No description provided for @needStatusCovered.
  ///
  /// In en, this message translates to:
  /// **'Covered'**
  String get needStatusCovered;

  /// No description provided for @needStatusDeficit.
  ///
  /// In en, this message translates to:
  /// **'Deficit: {amount}'**
  String needStatusDeficit(int amount);

  /// No description provided for @needFixedBy.
  ///
  /// In en, this message translates to:
  /// **'Covered by: {name}'**
  String needFixedBy(String name);

  /// No description provided for @needActionBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get needActionBuild;

  /// No description provided for @needActionUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get needActionUpgrade;

  /// No description provided for @boostMaxed.
  ///
  /// In en, this message translates to:
  /// **'Income boost maxed (30m)!'**
  String get boostMaxed;

  /// No description provided for @autoCollect.
  ///
  /// In en, this message translates to:
  /// **'Auto-collect'**
  String get autoCollect;

  /// No description provided for @autoCollectActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get autoCollectActive;

  /// No description provided for @autoCollectInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get autoCollectInactive;

  /// No description provided for @autoCollectAlwaysManual.
  ///
  /// In en, this message translates to:
  /// **'Always manual'**
  String get autoCollectAlwaysManual;

  /// No description provided for @autoCollectActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate auto-collect'**
  String get autoCollectActivate;

  /// No description provided for @autoCollectNeedsManager.
  ///
  /// In en, this message translates to:
  /// **'Assign a manager first'**
  String get autoCollectNeedsManager;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shopTitle;

  /// No description provided for @shopTabShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shopTabShop;

  /// No description provided for @shopDailyGift.
  ///
  /// In en, this message translates to:
  /// **'Daily Gift'**
  String get shopDailyGift;

  /// No description provided for @shopDailyStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak: {n}'**
  String shopDailyStreak(int n);

  /// No description provided for @shopDailyClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim Gift'**
  String get shopDailyClaim;

  /// No description provided for @shopDailyClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get shopDailyClaimed;

  /// No description provided for @shopDailyComeBack.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow'**
  String get shopDailyComeBack;

  /// No description provided for @shopDailyForgive.
  ///
  /// In en, this message translates to:
  /// **'Miss one day and your streak stays'**
  String get shopDailyForgive;

  /// No description provided for @shopWheelTitle.
  ///
  /// In en, this message translates to:
  /// **'Lucky Wheel'**
  String get shopWheelTitle;

  /// No description provided for @shopWheelSpin.
  ///
  /// In en, this message translates to:
  /// **'Spin Wheel'**
  String get shopWheelSpin;

  /// No description provided for @shopWheelPrizeWon.
  ///
  /// In en, this message translates to:
  /// **'You won: {prize}'**
  String shopWheelPrizeWon(String prize);

  /// No description provided for @shopSectionFree.
  ///
  /// In en, this message translates to:
  /// **'Free & Ad Offers'**
  String get shopSectionFree;

  /// No description provided for @shopSectionGems.
  ///
  /// In en, this message translates to:
  /// **'Gems Market'**
  String get shopSectionGems;

  /// No description provided for @shopAdGems.
  ///
  /// In en, this message translates to:
  /// **'+2 Gems'**
  String get shopAdGems;

  /// No description provided for @shopAdCoins.
  ///
  /// In en, this message translates to:
  /// **'10m Income'**
  String get shopAdCoins;

  /// No description provided for @shopCoinsTier1.
  ///
  /// In en, this message translates to:
  /// **'3m Income'**
  String get shopCoinsTier1;

  /// No description provided for @shopCoinsTier2.
  ///
  /// In en, this message translates to:
  /// **'9m Income'**
  String get shopCoinsTier2;

  /// No description provided for @shopCoinsTier3.
  ///
  /// In en, this message translates to:
  /// **'24m Income'**
  String get shopCoinsTier3;

  /// No description provided for @offline4x.
  ///
  /// In en, this message translates to:
  /// **'4x with Gems'**
  String get offline4x;

  /// No description provided for @shopRemainingDaily.
  ///
  /// In en, this message translates to:
  /// **'Left today: {n}'**
  String shopRemainingDaily(int n);

  /// No description provided for @shopCooldown.
  ///
  /// In en, this message translates to:
  /// **'Cooldown: {time}'**
  String shopCooldown(String time);

  /// No description provided for @shopNotEnoughGems.
  ///
  /// In en, this message translates to:
  /// **'Not enough gems'**
  String get shopNotEnoughGems;

  /// No description provided for @shopGems.
  ///
  /// In en, this message translates to:
  /// **'Gems'**
  String get shopGems;

  /// No description provided for @mgrIncomeBoost.
  ///
  /// In en, this message translates to:
  /// **'Building income +{pct}%'**
  String mgrIncomeBoost(int pct);

  /// No description provided for @assignManager.
  ///
  /// In en, this message translates to:
  /// **'Assign Manager'**
  String get assignManager;

  /// No description provided for @changeManager.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeManager;

  /// No description provided for @unassignManager.
  ///
  /// In en, this message translates to:
  /// **'Unassign'**
  String get unassignManager;

  /// No description provided for @managerAssignedHere.
  ///
  /// In en, this message translates to:
  /// **'Assigned here'**
  String get managerAssignedHere;

  /// No description provided for @managerAssignedTo.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {building}'**
  String managerAssignedTo(String building);

  /// No description provided for @managerFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get managerFree;

  /// No description provided for @managerPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Manager'**
  String get managerPickerTitle;

  /// No description provided for @swapManager.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swapManager;

  /// No description provided for @noManagerAssigned.
  ///
  /// In en, this message translates to:
  /// **'No manager'**
  String get noManagerAssigned;

  /// No description provided for @managerAssignedToast.
  ///
  /// In en, this message translates to:
  /// **'Manager assigned successfully'**
  String get managerAssignedToast;

  /// No description provided for @managerUnassignedToast.
  ///
  /// In en, this message translates to:
  /// **'Manager unassigned'**
  String get managerUnassignedToast;

  /// No description provided for @buildFreeUpgradeTitle.
  ///
  /// In en, this message translates to:
  /// **'Free Upgrade for All'**
  String get buildFreeUpgradeTitle;

  /// No description provided for @buildFreeUpgradeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Watch 3 ads to upgrade all buildings by 1 level'**
  String get buildFreeUpgradeSubtitle;

  /// No description provided for @buildFreeUpgradeWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch Ad ({cur}/3)'**
  String buildFreeUpgradeWatch(Object cur);

  /// No description provided for @buildFreeUpgradeMaxCap.
  ///
  /// In en, this message translates to:
  /// **'All buildings at max level'**
  String get buildFreeUpgradeMaxCap;

  /// No description provided for @buildDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Build & Upgrades'**
  String get buildDialogTitle;

  /// No description provided for @buildTabBuildings.
  ///
  /// In en, this message translates to:
  /// **'Buildings'**
  String get buildTabBuildings;

  /// No description provided for @buildTabParcels.
  ///
  /// In en, this message translates to:
  /// **'Empty Parcels'**
  String get buildTabParcels;

  /// No description provided for @buildUpgradeBtn.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get buildUpgradeBtn;

  /// No description provided for @buildMaxLevel.
  ///
  /// In en, this message translates to:
  /// **'Max Level'**
  String get buildMaxLevel;

  /// No description provided for @buildEmptyParcelReady.
  ///
  /// In en, this message translates to:
  /// **'Empty plot - Ready to build'**
  String get buildEmptyParcelReady;

  /// No description provided for @buildParcelLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked - Requires higher level'**
  String get buildParcelLocked;

  /// No description provided for @buildZoneHousing.
  ///
  /// In en, this message translates to:
  /// **'Residential Zone'**
  String get buildZoneHousing;

  /// No description provided for @buildZoneCare.
  ///
  /// In en, this message translates to:
  /// **'Care Zone'**
  String get buildZoneCare;

  /// No description provided for @buildZoneUtility.
  ///
  /// In en, this message translates to:
  /// **'Utility Zone'**
  String get buildZoneUtility;

  /// No description provided for @buildNoEmptyParcels.
  ///
  /// In en, this message translates to:
  /// **'No empty parcels right now'**
  String get buildNoEmptyParcels;

  /// No description provided for @bld_shop_name.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get bld_shop_name;

  /// No description provided for @bld_shop_desc.
  ///
  /// In en, this message translates to:
  /// **'Sells to the neighbours: likes houses and parks next door, hates a rival shop.'**
  String get bld_shop_desc;

  /// No description provided for @bld_workshop_name.
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get bld_workshop_name;

  /// No description provided for @bld_workshop_desc.
  ///
  /// In en, this message translates to:
  /// **'Big income, but noise and smoke trouble houses next door. Loves shops and other workshops.'**
  String get bld_workshop_desc;

  /// No description provided for @need_trade.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get need_trade;

  /// No description provided for @zone_commerce.
  ///
  /// In en, this message translates to:
  /// **'Commerce'**
  String get zone_commerce;

  /// No description provided for @placeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get placeCancel;

  /// No description provided for @placePickLot.
  ///
  /// In en, this message translates to:
  /// **'Pick a lot: the number is the effect on its neighbours'**
  String get placePickLot;

  /// No description provided for @placeBuildHere.
  ///
  /// In en, this message translates to:
  /// **'Build here · {cost}'**
  String placeBuildHere(String cost);

  /// No description provided for @placeMoveHere.
  ///
  /// In en, this message translates to:
  /// **'Move here · {cost}'**
  String placeMoveHere(String cost);

  /// No description provided for @placeNoLot.
  ///
  /// In en, this message translates to:
  /// **'No free lot for this building'**
  String get placeNoLot;

  /// No description provided for @placeReserve.
  ///
  /// In en, this message translates to:
  /// **'Keep room for the buildings your goals need first'**
  String get placeReserve;

  /// No description provided for @placeMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get placeMove;

  /// No description provided for @placeMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the new lot for this building'**
  String get placeMoveHint;

  /// No description provided for @palTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you build?'**
  String get palTitle;

  /// No description provided for @palLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get palLocked;

  /// No description provided for @palFree.
  ///
  /// In en, this message translates to:
  /// **'{n} free'**
  String palFree(int n);

  /// No description provided for @faceTooltip.
  ///
  /// In en, this message translates to:
  /// **'City mood'**
  String get faceTooltip;

  /// No description provided for @barCouncil.
  ///
  /// In en, this message translates to:
  /// **'Council'**
  String get barCouncil;

  /// No description provided for @goalDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal complete!'**
  String get goalDoneTitle;

  /// No description provided for @goalDoubleAd.
  ///
  /// In en, this message translates to:
  /// **'Double it'**
  String get goalDoubleAd;

  /// No description provided for @goalDoubleHint.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to get twice the reward'**
  String get goalDoubleHint;

  /// No description provided for @req_night_market_text.
  ///
  /// In en, this message translates to:
  /// **'The shop owner wants to stay open at night.'**
  String get req_night_market_text;

  /// No description provided for @req_night_market_a.
  ///
  /// In en, this message translates to:
  /// **'Open late'**
  String get req_night_market_a;

  /// No description provided for @req_night_market_b.
  ///
  /// In en, this message translates to:
  /// **'Keep the peace'**
  String get req_night_market_b;

  /// No description provided for @req_bakery_queue_text.
  ///
  /// In en, this message translates to:
  /// **'A long queue stands in front of the bakery.'**
  String get req_bakery_queue_text;

  /// No description provided for @req_bakery_queue_a.
  ///
  /// In en, this message translates to:
  /// **'Hand out free rolls'**
  String get req_bakery_queue_a;

  /// No description provided for @req_bakery_queue_b.
  ///
  /// In en, this message translates to:
  /// **'Let them wait'**
  String get req_bakery_queue_b;

  /// No description provided for @req_park_bench_text.
  ///
  /// In en, this message translates to:
  /// **'Neighbours ask for more benches in the park.'**
  String get req_park_bench_text;

  /// No description provided for @req_park_bench_a.
  ///
  /// In en, this message translates to:
  /// **'Buy benches'**
  String get req_park_bench_a;

  /// No description provided for @req_park_bench_b.
  ///
  /// In en, this message translates to:
  /// **'Save the coins'**
  String get req_park_bench_b;

  /// No description provided for @req_school_trip_text.
  ///
  /// In en, this message translates to:
  /// **'The school plans a trip to the fields.'**
  String get req_school_trip_text;

  /// No description provided for @req_school_trip_a.
  ///
  /// In en, this message translates to:
  /// **'Pay for the bus'**
  String get req_school_trip_a;

  /// No description provided for @req_school_trip_b.
  ///
  /// In en, this message translates to:
  /// **'Stay in class'**
  String get req_school_trip_b;

  /// No description provided for @req_school_trip_thanks_text.
  ///
  /// In en, this message translates to:
  /// **'The children thank you with a song.'**
  String get req_school_trip_thanks_text;

  /// No description provided for @req_school_trip_thanks_a.
  ///
  /// In en, this message translates to:
  /// **'Clap along'**
  String get req_school_trip_thanks_a;

  /// No description provided for @req_school_trip_thanks_b.
  ///
  /// In en, this message translates to:
  /// **'Wave from the window'**
  String get req_school_trip_thanks_b;

  /// No description provided for @req_clinic_night_text.
  ///
  /// In en, this message translates to:
  /// **'The clinic needs a night nurse.'**
  String get req_clinic_night_text;

  /// No description provided for @req_clinic_night_a.
  ///
  /// In en, this message translates to:
  /// **'Hire one'**
  String get req_clinic_night_a;

  /// No description provided for @req_clinic_night_b.
  ///
  /// In en, this message translates to:
  /// **'Share the shifts'**
  String get req_clinic_night_b;

  /// No description provided for @req_garbage_smell_text.
  ///
  /// In en, this message translates to:
  /// **'A smell drifts over the street.'**
  String get req_garbage_smell_text;

  /// No description provided for @req_garbage_smell_a.
  ///
  /// In en, this message translates to:
  /// **'Clean it today'**
  String get req_garbage_smell_a;

  /// No description provided for @req_garbage_smell_b.
  ///
  /// In en, this message translates to:
  /// **'Open the windows'**
  String get req_garbage_smell_b;

  /// No description provided for @req_market_day_text.
  ///
  /// In en, this message translates to:
  /// **'Farmers want a market day on the square.'**
  String get req_market_day_text;

  /// No description provided for @req_market_day_a.
  ///
  /// In en, this message translates to:
  /// **'Allow it'**
  String get req_market_day_a;

  /// No description provided for @req_market_day_b.
  ///
  /// In en, this message translates to:
  /// **'Decline politely'**
  String get req_market_day_b;

  /// No description provided for @req_lost_cat_text.
  ///
  /// In en, this message translates to:
  /// **'A child lost a cat near the houses.'**
  String get req_lost_cat_text;

  /// No description provided for @req_lost_cat_a.
  ///
  /// In en, this message translates to:
  /// **'Help search'**
  String get req_lost_cat_a;

  /// No description provided for @req_lost_cat_b.
  ///
  /// In en, this message translates to:
  /// **'Post a notice'**
  String get req_lost_cat_b;

  /// No description provided for @req_power_flicker_text.
  ///
  /// In en, this message translates to:
  /// **'The lights flicker in the evening.'**
  String get req_power_flicker_text;

  /// No description provided for @req_power_flicker_a.
  ///
  /// In en, this message translates to:
  /// **'Fix the line'**
  String get req_power_flicker_a;

  /// No description provided for @req_power_flicker_b.
  ///
  /// In en, this message translates to:
  /// **'Use candles tonight'**
  String get req_power_flicker_b;

  /// No description provided for @req_water_leak_text.
  ///
  /// In en, this message translates to:
  /// **'A pipe leaks under the road.'**
  String get req_water_leak_text;

  /// No description provided for @req_water_leak_a.
  ///
  /// In en, this message translates to:
  /// **'Dig now'**
  String get req_water_leak_a;

  /// No description provided for @req_water_leak_b.
  ///
  /// In en, this message translates to:
  /// **'Patch it later'**
  String get req_water_leak_b;

  /// No description provided for @req_new_neighbour_text.
  ///
  /// In en, this message translates to:
  /// **'A family wants to move in next door.'**
  String get req_new_neighbour_text;

  /// No description provided for @req_new_neighbour_a.
  ///
  /// In en, this message translates to:
  /// **'Welcome them'**
  String get req_new_neighbour_a;

  /// No description provided for @req_new_neighbour_b.
  ///
  /// In en, this message translates to:
  /// **'Ask for a deposit'**
  String get req_new_neighbour_b;

  /// No description provided for @req_street_music_text.
  ///
  /// In en, this message translates to:
  /// **'A musician plays on the corner.'**
  String get req_street_music_text;

  /// No description provided for @req_street_music_a.
  ///
  /// In en, this message translates to:
  /// **'Let him play'**
  String get req_street_music_a;

  /// No description provided for @req_street_music_b.
  ///
  /// In en, this message translates to:
  /// **'Ask him to move on'**
  String get req_street_music_b;

  /// No description provided for @req_tool_shed_text.
  ///
  /// In en, this message translates to:
  /// **'The workshop offers to build a tool shed.'**
  String get req_tool_shed_text;

  /// No description provided for @req_tool_shed_a.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get req_tool_shed_a;

  /// No description provided for @req_tool_shed_b.
  ///
  /// In en, this message translates to:
  /// **'Keep the yard open'**
  String get req_tool_shed_b;

  /// No description provided for @req_festival_lights_text.
  ///
  /// In en, this message translates to:
  /// **'The village wants lanterns for the harvest night.'**
  String get req_festival_lights_text;

  /// No description provided for @req_festival_lights_a.
  ///
  /// In en, this message translates to:
  /// **'Buy lanterns'**
  String get req_festival_lights_a;

  /// No description provided for @req_festival_lights_b.
  ///
  /// In en, this message translates to:
  /// **'Use old ones'**
  String get req_festival_lights_b;

  /// No description provided for @req_festival_crowd_text.
  ///
  /// In en, this message translates to:
  /// **'A crowd gathers under the lanterns.'**
  String get req_festival_crowd_text;

  /// No description provided for @req_festival_crowd_a.
  ///
  /// In en, this message translates to:
  /// **'Sell snacks'**
  String get req_festival_crowd_a;

  /// No description provided for @req_festival_crowd_b.
  ///
  /// In en, this message translates to:
  /// **'Enjoy the night'**
  String get req_festival_crowd_b;

  /// No description provided for @req_shelter_drill_text.
  ///
  /// In en, this message translates to:
  /// **'The shelter asks for a safety drill.'**
  String get req_shelter_drill_text;

  /// No description provided for @req_shelter_drill_a.
  ///
  /// In en, this message translates to:
  /// **'Run the drill'**
  String get req_shelter_drill_a;

  /// No description provided for @req_shelter_drill_b.
  ///
  /// In en, this message translates to:
  /// **'Post a guide'**
  String get req_shelter_drill_b;

  /// No description provided for @req_crow_fields_text.
  ///
  /// In en, this message translates to:
  /// **'Crows are eating the seeds in the east fields.'**
  String get req_crow_fields_text;

  /// No description provided for @req_crow_fields_a.
  ///
  /// In en, this message translates to:
  /// **'Build a scarecrow'**
  String get req_crow_fields_a;

  /// No description provided for @req_crow_fields_b.
  ///
  /// In en, this message translates to:
  /// **'Share the loss'**
  String get req_crow_fields_b;

  /// No description provided for @req_too_noisy_text.
  ///
  /// In en, this message translates to:
  /// **'Neighbours say the workshop is noisy.'**
  String get req_too_noisy_text;

  /// No description provided for @req_too_noisy_a.
  ///
  /// In en, this message translates to:
  /// **'Add a wall'**
  String get req_too_noisy_a;

  /// No description provided for @req_too_noisy_b.
  ///
  /// In en, this message translates to:
  /// **'Shorter hours'**
  String get req_too_noisy_b;

  /// No description provided for @req_dry_well_text.
  ///
  /// In en, this message translates to:
  /// **'The old well runs low this week.'**
  String get req_dry_well_text;

  /// No description provided for @req_dry_well_a.
  ///
  /// In en, this message translates to:
  /// **'Dig deeper'**
  String get req_dry_well_a;

  /// No description provided for @req_dry_well_b.
  ///
  /// In en, this message translates to:
  /// **'Ration the water'**
  String get req_dry_well_b;

  /// No description provided for @req_bridge_toll_text.
  ///
  /// In en, this message translates to:
  /// **'A trader proposes a small toll at the bridge.'**
  String get req_bridge_toll_text;

  /// No description provided for @req_bridge_toll_a.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get req_bridge_toll_a;

  /// No description provided for @req_bridge_toll_b.
  ///
  /// In en, this message translates to:
  /// **'Keep it free'**
  String get req_bridge_toll_b;

  /// No description provided for @req_garden_club_text.
  ///
  /// In en, this message translates to:
  /// **'A garden club wants a flower bed.'**
  String get req_garden_club_text;

  /// No description provided for @req_garden_club_a.
  ///
  /// In en, this message translates to:
  /// **'Plant flowers'**
  String get req_garden_club_a;

  /// No description provided for @req_garden_club_b.
  ///
  /// In en, this message translates to:
  /// **'Plant vegetables'**
  String get req_garden_club_b;

  /// No description provided for @req_stray_dogs_text.
  ///
  /// In en, this message translates to:
  /// **'Stray dogs follow the children home.'**
  String get req_stray_dogs_text;

  /// No description provided for @req_stray_dogs_a.
  ///
  /// In en, this message translates to:
  /// **'Build a shelter'**
  String get req_stray_dogs_a;

  /// No description provided for @req_stray_dogs_b.
  ///
  /// In en, this message translates to:
  /// **'Feed them'**
  String get req_stray_dogs_b;

  /// No description provided for @req_old_clock_text.
  ///
  /// In en, this message translates to:
  /// **'The old clock tower has stopped.'**
  String get req_old_clock_text;

  /// No description provided for @req_old_clock_a.
  ///
  /// In en, this message translates to:
  /// **'Repair it'**
  String get req_old_clock_a;

  /// No description provided for @req_old_clock_b.
  ///
  /// In en, this message translates to:
  /// **'Leave it'**
  String get req_old_clock_b;

  /// No description provided for @req_rainy_roofs_text.
  ///
  /// In en, this message translates to:
  /// **'Rain is coming and roofs need patching.'**
  String get req_rainy_roofs_text;

  /// No description provided for @req_rainy_roofs_a.
  ///
  /// In en, this message translates to:
  /// **'Patch the roofs'**
  String get req_rainy_roofs_a;

  /// No description provided for @req_rainy_roofs_b.
  ///
  /// In en, this message translates to:
  /// **'Hand out buckets'**
  String get req_rainy_roofs_b;

  /// No description provided for @req_trade_fair_text.
  ///
  /// In en, this message translates to:
  /// **'Neighbouring villages invite you to a trade fair.'**
  String get req_trade_fair_text;

  /// No description provided for @req_trade_fair_a.
  ///
  /// In en, this message translates to:
  /// **'Go and trade'**
  String get req_trade_fair_a;

  /// No description provided for @req_trade_fair_b.
  ///
  /// In en, this message translates to:
  /// **'Send a gift basket'**
  String get req_trade_fair_b;

  /// No description provided for @req_library_corner_text.
  ///
  /// In en, this message translates to:
  /// **'The school asks for a reading corner.'**
  String get req_library_corner_text;

  /// No description provided for @req_library_corner_a.
  ///
  /// In en, this message translates to:
  /// **'Fund it'**
  String get req_library_corner_a;

  /// No description provided for @req_library_corner_b.
  ///
  /// In en, this message translates to:
  /// **'Collect old books'**
  String get req_library_corner_b;

  /// No description provided for @req_fire_safety_text.
  ///
  /// In en, this message translates to:
  /// **'Someone left a fire pit burning at night.'**
  String get req_fire_safety_text;

  /// No description provided for @req_fire_safety_a.
  ///
  /// In en, this message translates to:
  /// **'Hold a safety talk'**
  String get req_fire_safety_a;

  /// No description provided for @req_fire_safety_b.
  ///
  /// In en, this message translates to:
  /// **'Post a warning sign'**
  String get req_fire_safety_b;

  /// No description provided for @req_c2_power_lines_text.
  ///
  /// In en, this message translates to:
  /// **'Old power lines buzz over School Street.'**
  String get req_c2_power_lines_text;

  /// No description provided for @req_c2_power_lines_a.
  ///
  /// In en, this message translates to:
  /// **'Bury the cables'**
  String get req_c2_power_lines_a;

  /// No description provided for @req_c2_power_lines_b.
  ///
  /// In en, this message translates to:
  /// **'Patch them for now'**
  String get req_c2_power_lines_b;

  /// No description provided for @req_c2_spare_generator_text.
  ///
  /// In en, this message translates to:
  /// **'The power plant can lend a spare generator for a day.'**
  String get req_c2_spare_generator_text;

  /// No description provided for @req_c2_spare_generator_a.
  ///
  /// In en, this message translates to:
  /// **'Power the shops'**
  String get req_c2_spare_generator_a;

  /// No description provided for @req_c2_spare_generator_b.
  ///
  /// In en, this message translates to:
  /// **'Light the homes'**
  String get req_c2_spare_generator_b;

  /// No description provided for @req_c2_storm_shutters_text.
  ///
  /// In en, this message translates to:
  /// **'Dark clouds roll in. Shutters are on sale.'**
  String get req_c2_storm_shutters_text;

  /// No description provided for @req_c2_storm_shutters_a.
  ///
  /// In en, this message translates to:
  /// **'Shutters for all'**
  String get req_c2_storm_shutters_a;

  /// No description provided for @req_c2_storm_shutters_b.
  ///
  /// In en, this message translates to:
  /// **'Save the coins'**
  String get req_c2_storm_shutters_b;

  /// No description provided for @req_c2_night_crew_text.
  ///
  /// In en, this message translates to:
  /// **'The lights flickered all evening.'**
  String get req_c2_night_crew_text;

  /// No description provided for @req_c2_night_crew_a.
  ///
  /// In en, this message translates to:
  /// **'Pay a night crew'**
  String get req_c2_night_crew_a;

  /// No description provided for @req_c2_night_crew_b.
  ///
  /// In en, this message translates to:
  /// **'Hand out candles'**
  String get req_c2_night_crew_b;

  /// No description provided for @req_c2_reading_hour_text.
  ///
  /// In en, this message translates to:
  /// **'The library wants a children\'s reading hour.'**
  String get req_c2_reading_hour_text;

  /// No description provided for @req_c2_reading_hour_a.
  ///
  /// In en, this message translates to:
  /// **'Start reading hour'**
  String get req_c2_reading_hour_a;

  /// No description provided for @req_c2_reading_hour_b.
  ///
  /// In en, this message translates to:
  /// **'Sell old books'**
  String get req_c2_reading_hour_b;

  /// No description provided for @req_c2_bank_line_text.
  ///
  /// In en, this message translates to:
  /// **'A long line winds out of the bank.'**
  String get req_c2_bank_line_text;

  /// No description provided for @req_c2_bank_line_a.
  ///
  /// In en, this message translates to:
  /// **'Open a second desk'**
  String get req_c2_bank_line_a;

  /// No description provided for @req_c2_bank_line_b.
  ///
  /// In en, this message translates to:
  /// **'Serve tea outside'**
  String get req_c2_bank_line_b;

  /// No description provided for @req_c2_school_bus_text.
  ///
  /// In en, this message translates to:
  /// **'Some pupils walk a long way to school.'**
  String get req_c2_school_bus_text;

  /// No description provided for @req_c2_school_bus_a.
  ///
  /// In en, this message translates to:
  /// **'Start a school bus'**
  String get req_c2_school_bus_a;

  /// No description provided for @req_c2_school_bus_b.
  ///
  /// In en, this message translates to:
  /// **'Let them walk'**
  String get req_c2_school_bus_b;

  /// No description provided for @req_c2_quiet_ward_text.
  ///
  /// In en, this message translates to:
  /// **'The hospital wants a quiet new ward.'**
  String get req_c2_quiet_ward_text;

  /// No description provided for @req_c2_quiet_ward_a.
  ///
  /// In en, this message translates to:
  /// **'Build the ward'**
  String get req_c2_quiet_ward_a;

  /// No description provided for @req_c2_quiet_ward_b.
  ///
  /// In en, this message translates to:
  /// **'Rent out the room'**
  String get req_c2_quiet_ward_b;

  /// No description provided for @req_c2_flu_week_text.
  ///
  /// In en, this message translates to:
  /// **'Flu season is near. The clinic asks for help.'**
  String get req_c2_flu_week_text;

  /// No description provided for @req_c2_flu_week_a.
  ///
  /// In en, this message translates to:
  /// **'Fund vaccine week'**
  String get req_c2_flu_week_a;

  /// No description provided for @req_c2_flu_week_b.
  ///
  /// In en, this message translates to:
  /// **'Skip it this year'**
  String get req_c2_flu_week_b;

  /// No description provided for @req_c2_police_scooter_text.
  ///
  /// In en, this message translates to:
  /// **'The police ask for a scooter to patrol the market.'**
  String get req_c2_police_scooter_text;

  /// No description provided for @req_c2_police_scooter_a.
  ///
  /// In en, this message translates to:
  /// **'Buy a scooter'**
  String get req_c2_police_scooter_a;

  /// No description provided for @req_c2_police_scooter_b.
  ///
  /// In en, this message translates to:
  /// **'Keep the old bikes'**
  String get req_c2_police_scooter_b;

  /// No description provided for @req_c2_two_squares_text.
  ///
  /// In en, this message translates to:
  /// **'Two districts want the new fountain.'**
  String get req_c2_two_squares_text;

  /// No description provided for @req_c2_two_squares_a.
  ///
  /// In en, this message translates to:
  /// **'Square in the east'**
  String get req_c2_two_squares_a;

  /// No description provided for @req_c2_two_squares_b.
  ///
  /// In en, this message translates to:
  /// **'Shop lane in the west'**
  String get req_c2_two_squares_b;

  /// No description provided for @req_c2_clogged_gutters_text.
  ///
  /// In en, this message translates to:
  /// **'Rain is coming and the gutters are clogged.'**
  String get req_c2_clogged_gutters_text;

  /// No description provided for @req_c2_clogged_gutters_a.
  ///
  /// In en, this message translates to:
  /// **'Hire a crew'**
  String get req_c2_clogged_gutters_a;

  /// No description provided for @req_c2_clogged_gutters_b.
  ///
  /// In en, this message translates to:
  /// **'Neighbours clean up'**
  String get req_c2_clogged_gutters_b;

  /// No description provided for @req_c2_water_tower_text.
  ///
  /// In en, this message translates to:
  /// **'The water tower needs fresh paint.'**
  String get req_c2_water_tower_text;

  /// No description provided for @req_c2_water_tower_a.
  ///
  /// In en, this message translates to:
  /// **'Paint it bright'**
  String get req_c2_water_tower_a;

  /// No description provided for @req_c2_water_tower_b.
  ///
  /// In en, this message translates to:
  /// **'Leave it rusty'**
  String get req_c2_water_tower_b;

  /// No description provided for @req_c2_storm_closing_text.
  ///
  /// In en, this message translates to:
  /// **'A storm is coming. Shops ask to close early.'**
  String get req_c2_storm_closing_text;

  /// No description provided for @req_c2_storm_closing_a.
  ///
  /// In en, this message translates to:
  /// **'Stay open late'**
  String get req_c2_storm_closing_a;

  /// No description provided for @req_c2_storm_closing_b.
  ///
  /// In en, this message translates to:
  /// **'Close and secure'**
  String get req_c2_storm_closing_b;

  /// No description provided for @req_c2_siren_order_text.
  ///
  /// In en, this message translates to:
  /// **'The workshop offers to build storm sirens.'**
  String get req_c2_siren_order_text;

  /// No description provided for @req_c2_siren_order_a.
  ///
  /// In en, this message translates to:
  /// **'Order the sirens'**
  String get req_c2_siren_order_a;

  /// No description provided for @req_c2_siren_order_b.
  ///
  /// In en, this message translates to:
  /// **'Keep the coins'**
  String get req_c2_siren_order_b;

  /// No description provided for @req_c2_park_lanterns_text.
  ///
  /// In en, this message translates to:
  /// **'Parents want lanterns for evening walks.'**
  String get req_c2_park_lanterns_text;

  /// No description provided for @req_c2_park_lanterns_a.
  ///
  /// In en, this message translates to:
  /// **'Hang lanterns'**
  String get req_c2_park_lanterns_a;

  /// No description provided for @req_c2_park_lanterns_b.
  ///
  /// In en, this message translates to:
  /// **'Allow night stalls'**
  String get req_c2_park_lanterns_b;

  /// No description provided for @req_c2_school_leak_text.
  ///
  /// In en, this message translates to:
  /// **'The school roof leaks after every rain.'**
  String get req_c2_school_leak_text;

  /// No description provided for @req_c2_school_leak_a.
  ///
  /// In en, this message translates to:
  /// **'Fix the roof'**
  String get req_c2_school_leak_a;

  /// No description provided for @req_c2_school_leak_b.
  ///
  /// In en, this message translates to:
  /// **'Teach in the library'**
  String get req_c2_school_leak_b;

  /// No description provided for @req_c2_sorting_bins_text.
  ///
  /// In en, this message translates to:
  /// **'The waste depot suggests sorting bins.'**
  String get req_c2_sorting_bins_text;

  /// No description provided for @req_c2_sorting_bins_a.
  ///
  /// In en, this message translates to:
  /// **'Buy sorting bins'**
  String get req_c2_sorting_bins_a;

  /// No description provided for @req_c2_sorting_bins_b.
  ///
  /// In en, this message translates to:
  /// **'Sell the scrap'**
  String get req_c2_sorting_bins_b;

  /// No description provided for @req_c2_harvest_stage_text.
  ///
  /// In en, this message translates to:
  /// **'The town wants a harvest stage in the square.'**
  String get req_c2_harvest_stage_text;

  /// No description provided for @req_c2_harvest_stage_a.
  ///
  /// In en, this message translates to:
  /// **'Build the stage'**
  String get req_c2_harvest_stage_a;

  /// No description provided for @req_c2_harvest_stage_b.
  ///
  /// In en, this message translates to:
  /// **'Just a picnic'**
  String get req_c2_harvest_stage_b;

  /// No description provided for @req_c2_storm_watch_text.
  ///
  /// In en, this message translates to:
  /// **'Volunteers want to practise a storm watch.'**
  String get req_c2_storm_watch_text;

  /// No description provided for @req_c2_storm_watch_a.
  ///
  /// In en, this message translates to:
  /// **'Run the drill'**
  String get req_c2_storm_watch_a;

  /// No description provided for @req_c2_storm_watch_b.
  ///
  /// In en, this message translates to:
  /// **'Post a notice'**
  String get req_c2_storm_watch_b;

  /// No description provided for @req_c3_filter_chimney_text.
  ///
  /// In en, this message translates to:
  /// **'Smoke drifts from the factory chimney.'**
  String get req_c3_filter_chimney_text;

  /// No description provided for @req_c3_filter_chimney_a.
  ///
  /// In en, this message translates to:
  /// **'Fit new filters'**
  String get req_c3_filter_chimney_a;

  /// No description provided for @req_c3_filter_chimney_b.
  ///
  /// In en, this message translates to:
  /// **'Run extra shifts'**
  String get req_c3_filter_chimney_b;

  /// No description provided for @req_c3_night_match_text.
  ///
  /// In en, this message translates to:
  /// **'Fans fill the stadium for a night match.'**
  String get req_c3_night_match_text;

  /// No description provided for @req_c3_night_match_a.
  ///
  /// In en, this message translates to:
  /// **'Sell more tickets'**
  String get req_c3_night_match_a;

  /// No description provided for @req_c3_night_match_b.
  ///
  /// In en, this message translates to:
  /// **'Free seats for kids'**
  String get req_c3_night_match_b;

  /// No description provided for @req_c3_weekend_sale_text.
  ///
  /// In en, this message translates to:
  /// **'The mall plans a big weekend sale.'**
  String get req_c3_weekend_sale_text;

  /// No description provided for @req_c3_weekend_sale_a.
  ///
  /// In en, this message translates to:
  /// **'Join the sale'**
  String get req_c3_weekend_sale_a;

  /// No description provided for @req_c3_weekend_sale_b.
  ///
  /// In en, this message translates to:
  /// **'Keep prices up'**
  String get req_c3_weekend_sale_b;

  /// No description provided for @req_c3_tour_group_text.
  ///
  /// In en, this message translates to:
  /// **'A big tour group needs rooms at the hotel.'**
  String get req_c3_tour_group_text;

  /// No description provided for @req_c3_tour_group_a.
  ///
  /// In en, this message translates to:
  /// **'Open every room'**
  String get req_c3_tour_group_a;

  /// No description provided for @req_c3_tour_group_b.
  ///
  /// In en, this message translates to:
  /// **'Keep nights calm'**
  String get req_c3_tour_group_b;

  /// No description provided for @req_c3_tower_lift_text.
  ///
  /// In en, this message translates to:
  /// **'The tower lift stops at noon.'**
  String get req_c3_tower_lift_text;

  /// No description provided for @req_c3_tower_lift_a.
  ///
  /// In en, this message translates to:
  /// **'Call the repair crew'**
  String get req_c3_tower_lift_a;

  /// No description provided for @req_c3_tower_lift_b.
  ///
  /// In en, this message translates to:
  /// **'Use the stairs'**
  String get req_c3_tower_lift_b;

  /// No description provided for @req_c3_new_lab_text.
  ///
  /// In en, this message translates to:
  /// **'The university asks for a new lab.'**
  String get req_c3_new_lab_text;

  /// No description provided for @req_c3_new_lab_a.
  ///
  /// In en, this message translates to:
  /// **'Fund the lab'**
  String get req_c3_new_lab_a;

  /// No description provided for @req_c3_new_lab_b.
  ///
  /// In en, this message translates to:
  /// **'Not this year'**
  String get req_c3_new_lab_b;

  /// No description provided for @req_c3_student_beds_text.
  ///
  /// In en, this message translates to:
  /// **'Students need beds close to the campus.'**
  String get req_c3_student_beds_text;

  /// No description provided for @req_c3_student_beds_a.
  ///
  /// In en, this message translates to:
  /// **'Convert old houses'**
  String get req_c3_student_beds_a;

  /// No description provided for @req_c3_student_beds_b.
  ///
  /// In en, this message translates to:
  /// **'Let them commute'**
  String get req_c3_student_beds_b;

  /// No description provided for @req_c3_campus_fair_text.
  ///
  /// In en, this message translates to:
  /// **'Students plan a street fair near campus.'**
  String get req_c3_campus_fair_text;

  /// No description provided for @req_c3_campus_fair_a.
  ///
  /// In en, this message translates to:
  /// **'Close the avenue'**
  String get req_c3_campus_fair_a;

  /// No description provided for @req_c3_campus_fair_b.
  ///
  /// In en, this message translates to:
  /// **'Sell stall spots'**
  String get req_c3_campus_fair_b;

  /// No description provided for @req_c3_hydrants_text.
  ///
  /// In en, this message translates to:
  /// **'Firefighters find rusty hydrants in the old streets.'**
  String get req_c3_hydrants_text;

  /// No description provided for @req_c3_hydrants_a.
  ///
  /// In en, this message translates to:
  /// **'Replace hydrants'**
  String get req_c3_hydrants_a;

  /// No description provided for @req_c3_hydrants_b.
  ///
  /// In en, this message translates to:
  /// **'Check them later'**
  String get req_c3_hydrants_b;

  /// No description provided for @req_c3_school_drill_text.
  ///
  /// In en, this message translates to:
  /// **'The school wants a fire drill with a real truck.'**
  String get req_c3_school_drill_text;

  /// No description provided for @req_c3_school_drill_a.
  ///
  /// In en, this message translates to:
  /// **'Invite the truck'**
  String get req_c3_school_drill_a;

  /// No description provided for @req_c3_school_drill_b.
  ///
  /// In en, this message translates to:
  /// **'Drill with whistles'**
  String get req_c3_school_drill_b;

  /// No description provided for @req_c3_old_wiring_text.
  ///
  /// In en, this message translates to:
  /// **'Old wiring crackles in the oldest street.'**
  String get req_c3_old_wiring_text;

  /// No description provided for @req_c3_old_wiring_a.
  ///
  /// In en, this message translates to:
  /// **'Rewire the street'**
  String get req_c3_old_wiring_a;

  /// No description provided for @req_c3_old_wiring_b.
  ///
  /// In en, this message translates to:
  /// **'Post a warning'**
  String get req_c3_old_wiring_b;

  /// No description provided for @req_c3_dry_lawn_text.
  ///
  /// In en, this message translates to:
  /// **'The park grass is dry as straw.'**
  String get req_c3_dry_lawn_text;

  /// No description provided for @req_c3_dry_lawn_a.
  ///
  /// In en, this message translates to:
  /// **'Water the lawns'**
  String get req_c3_dry_lawn_a;

  /// No description provided for @req_c3_dry_lawn_b.
  ///
  /// In en, this message translates to:
  /// **'Mow and sell hay'**
  String get req_c3_dry_lawn_b;

  /// No description provided for @req_c3_grill_spots_text.
  ///
  /// In en, this message translates to:
  /// **'Families want to grill in the park.'**
  String get req_c3_grill_spots_text;

  /// No description provided for @req_c3_grill_spots_a.
  ///
  /// In en, this message translates to:
  /// **'Allow grill spots'**
  String get req_c3_grill_spots_a;

  /// No description provided for @req_c3_grill_spots_b.
  ///
  /// In en, this message translates to:
  /// **'No open flames'**
  String get req_c3_grill_spots_b;

  /// No description provided for @req_c3_brass_band_text.
  ///
  /// In en, this message translates to:
  /// **'The police band wants to march down the avenue.'**
  String get req_c3_brass_band_text;

  /// No description provided for @req_c3_brass_band_a.
  ///
  /// In en, this message translates to:
  /// **'Close the avenue'**
  String get req_c3_brass_band_a;

  /// No description provided for @req_c3_brass_band_b.
  ///
  /// In en, this message translates to:
  /// **'Play in the square'**
  String get req_c3_brass_band_b;

  /// No description provided for @req_c3_rush_hour_text.
  ///
  /// In en, this message translates to:
  /// **'Rush hour jams the avenue every evening.'**
  String get req_c3_rush_hour_text;

  /// No description provided for @req_c3_rush_hour_a.
  ///
  /// In en, this message translates to:
  /// **'Add traffic lights'**
  String get req_c3_rush_hour_a;

  /// No description provided for @req_c3_rush_hour_b.
  ///
  /// In en, this message translates to:
  /// **'Hire a traffic guard'**
  String get req_c3_rush_hour_b;

  /// No description provided for @req_c3_peak_power_text.
  ///
  /// In en, this message translates to:
  /// **'City power use hits a new peak.'**
  String get req_c3_peak_power_text;

  /// No description provided for @req_c3_peak_power_a.
  ///
  /// In en, this message translates to:
  /// **'Dim the street lights'**
  String get req_c3_peak_power_a;

  /// No description provided for @req_c3_peak_power_b.
  ///
  /// In en, this message translates to:
  /// **'Buy extra power'**
  String get req_c3_peak_power_b;

  /// No description provided for @req_c3_water_pumps_text.
  ///
  /// In en, this message translates to:
  /// **'Water pressure drops on the top floors.'**
  String get req_c3_water_pumps_text;

  /// No description provided for @req_c3_water_pumps_a.
  ///
  /// In en, this message translates to:
  /// **'Install pumps'**
  String get req_c3_water_pumps_a;

  /// No description provided for @req_c3_water_pumps_b.
  ///
  /// In en, this message translates to:
  /// **'Ration at night'**
  String get req_c3_water_pumps_b;

  /// No description provided for @req_c3_shelter_shelves_text.
  ///
  /// In en, this message translates to:
  /// **'The shelter runs low on blankets and lamps.'**
  String get req_c3_shelter_shelves_text;

  /// No description provided for @req_c3_shelter_shelves_a.
  ///
  /// In en, this message translates to:
  /// **'Fill the shelves'**
  String get req_c3_shelter_shelves_a;

  /// No description provided for @req_c3_shelter_shelves_b.
  ///
  /// In en, this message translates to:
  /// **'Ask for donations'**
  String get req_c3_shelter_shelves_b;

  /// No description provided for @req_c3_roof_gardens_text.
  ///
  /// In en, this message translates to:
  /// **'Residents dream of gardens on the roofs.'**
  String get req_c3_roof_gardens_text;

  /// No description provided for @req_c3_roof_gardens_a.
  ///
  /// In en, this message translates to:
  /// **'Fund roof gardens'**
  String get req_c3_roof_gardens_a;

  /// No description provided for @req_c3_roof_gardens_b.
  ///
  /// In en, this message translates to:
  /// **'Rent roofs to shops'**
  String get req_c3_roof_gardens_b;

  /// No description provided for @req_c3_extra_truck_text.
  ///
  /// In en, this message translates to:
  /// **'The fire chief wants one more truck before the dry season.'**
  String get req_c3_extra_truck_text;

  /// No description provided for @req_c3_extra_truck_a.
  ///
  /// In en, this message translates to:
  /// **'Buy the truck'**
  String get req_c3_extra_truck_a;

  /// No description provided for @req_c3_extra_truck_b.
  ///
  /// In en, this message translates to:
  /// **'Wait a season'**
  String get req_c3_extra_truck_b;

  /// No description provided for @req_c3_old_quarter_text.
  ///
  /// In en, this message translates to:
  /// **'The old quarter and the new towers both want money.'**
  String get req_c3_old_quarter_text;

  /// No description provided for @req_c3_old_quarter_a.
  ///
  /// In en, this message translates to:
  /// **'Restore old quarter'**
  String get req_c3_old_quarter_a;

  /// No description provided for @req_c3_old_quarter_b.
  ///
  /// In en, this message translates to:
  /// **'Expand the towers'**
  String get req_c3_old_quarter_b;

  /// No description provided for @reqTitle.
  ///
  /// In en, this message translates to:
  /// **'A neighbour asks'**
  String get reqTitle;

  /// No description provided for @reqEffectCoins.
  ///
  /// In en, this message translates to:
  /// **'+{n} coins'**
  String reqEffectCoins(String n);

  /// No description provided for @reqEffectGems.
  ///
  /// In en, this message translates to:
  /// **'+{n} gems'**
  String reqEffectGems(String n);

  /// No description provided for @reqEffectMood.
  ///
  /// In en, this message translates to:
  /// **'Mood +{n}'**
  String reqEffectMood(String n);

  /// No description provided for @reqEffectBoost.
  ///
  /// In en, this message translates to:
  /// **'Income {pct} for {min} min'**
  String reqEffectBoost(String pct, String min);

  /// No description provided for @reqCostCoins.
  ///
  /// In en, this message translates to:
  /// **'Costs {n} coins'**
  String reqCostCoins(String n);

  /// No description provided for @reqMarker.
  ///
  /// In en, this message translates to:
  /// **'A neighbour wants to talk'**
  String get reqMarker;

  /// No description provided for @levelGateNeeds.
  ///
  /// In en, this message translates to:
  /// **'Build {n} more in the village'**
  String levelGateNeeds(int n);

  /// No description provided for @incident_fire.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get incident_fire;

  /// No description provided for @incident_leak.
  ///
  /// In en, this message translates to:
  /// **'Water leak'**
  String get incident_leak;

  /// No description provided for @incident_blackout.
  ///
  /// In en, this message translates to:
  /// **'Blackout'**
  String get incident_blackout;

  /// No description provided for @incident_sickness.
  ///
  /// In en, this message translates to:
  /// **'Sick residents'**
  String get incident_sickness;

  /// No description provided for @crew_general.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get crew_general;

  /// No description provided for @crew_fire.
  ///
  /// In en, this message translates to:
  /// **'Fire crew'**
  String get crew_fire;

  /// No description provided for @crew_repair.
  ///
  /// In en, this message translates to:
  /// **'Repair crew'**
  String get crew_repair;

  /// No description provided for @crew_medical.
  ///
  /// In en, this message translates to:
  /// **'Medical crew'**
  String get crew_medical;

  /// No description provided for @emgIncident.
  ///
  /// In en, this message translates to:
  /// **'{kind}: send a crew'**
  String emgIncident(String kind);

  /// No description provided for @emgCrewsBusy.
  ///
  /// In en, this message translates to:
  /// **'All crews are busy'**
  String get emgCrewsBusy;

  /// No description provided for @emgSendCrew.
  ///
  /// In en, this message translates to:
  /// **'Send a crew'**
  String get emgSendCrew;

  /// No description provided for @emgIncidentLost.
  ///
  /// In en, this message translates to:
  /// **'{kind} not stopped: -{coins}'**
  String emgIncidentLost(String kind, String coins);

  /// No description provided for @emgIncidentSaved.
  ///
  /// In en, this message translates to:
  /// **'{kind} handled: +{coins}'**
  String emgIncidentSaved(String kind, String coins);

  /// No description provided for @finaleWave.
  ///
  /// In en, this message translates to:
  /// **'Wave {n} of {total}'**
  String finaleWave(String n, String total);

  /// No description provided for @finalePrep.
  ///
  /// In en, this message translates to:
  /// **'Prepare: pick {n} of 4 ({picked}/{n})'**
  String finalePrep(String n, String picked);

  /// No description provided for @finalePickParcel.
  ///
  /// In en, this message translates to:
  /// **'Tap a building'**
  String get finalePickParcel;

  /// No description provided for @finaleOptBarrier.
  ///
  /// In en, this message translates to:
  /// **'Barriers'**
  String get finaleOptBarrier;

  /// No description provided for @finaleOptGenerator.
  ///
  /// In en, this message translates to:
  /// **'Backup power'**
  String get finaleOptGenerator;

  /// No description provided for @finaleOptCrew.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get finaleOptCrew;

  /// No description provided for @finaleOptShelter.
  ///
  /// In en, this message translates to:
  /// **'Shelter'**
  String get finaleOptShelter;

  /// No description provided for @finaleDescBarrier.
  ///
  /// In en, this message translates to:
  /// **'A building and its neighbours: hits there do only light damage.'**
  String get finaleDescBarrier;

  /// No description provided for @finaleDescGenerator.
  ///
  /// In en, this message translates to:
  /// **'One building is safe: nothing can hit it.'**
  String get finaleDescGenerator;

  /// No description provided for @finaleDescCrew.
  ///
  /// In en, this message translates to:
  /// **'One more crew for the waves.'**
  String get finaleDescCrew;

  /// No description provided for @finaleDescShelter.
  ///
  /// In en, this message translates to:
  /// **'Residents are safe: half the mood loss, faster repairs.'**
  String get finaleDescShelter;

  /// No description provided for @finaleDescDefault.
  ///
  /// In en, this message translates to:
  /// **'Pick 2 preparations, then press Ready.'**
  String get finaleDescDefault;

  /// No description provided for @finaleReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get finaleReady;

  /// No description provided for @finaleResultTitle.
  ///
  /// In en, this message translates to:
  /// **'The storm is over'**
  String get finaleResultTitle;

  /// No description provided for @finaleResultSaved.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {total} hits stopped'**
  String finaleResultSaved(String saved, String total);

  /// No description provided for @finaleResultReward.
  ///
  /// In en, this message translates to:
  /// **'Reward: {coins}'**
  String finaleResultReward(String coins);

  /// No description provided for @finaleResultOk.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get finaleResultOk;

  /// No description provided for @finaleStars.
  ///
  /// In en, this message translates to:
  /// **'{n} stars'**
  String finaleStars(String n);

  /// No description provided for @councilBranch_economy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get councilBranch_economy;

  /// No description provided for @councilBranch_building.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get councilBranch_building;

  /// No description provided for @councilBranch_services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get councilBranch_services;

  /// No description provided for @councilBranch_crisis.
  ///
  /// In en, this message translates to:
  /// **'Crisis'**
  String get councilBranch_crisis;

  /// No description provided for @councilBranch_people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get councilBranch_people;

  /// No description provided for @councilBranch_legacy.
  ///
  /// In en, this message translates to:
  /// **'Legacy'**
  String get councilBranch_legacy;

  /// No description provided for @councilNode_eco_income_1_name.
  ///
  /// In en, this message translates to:
  /// **'Market Days'**
  String get councilNode_eco_income_1_name;

  /// No description provided for @councilNode_eco_income_1_desc.
  ///
  /// In en, this message translates to:
  /// **'Income +{v}% per level.'**
  String councilNode_eco_income_1_desc(String v);

  /// No description provided for @councilNode_eco_income_2_name.
  ///
  /// In en, this message translates to:
  /// **'Trade Fair'**
  String get councilNode_eco_income_2_name;

  /// No description provided for @councilNode_eco_income_2_desc.
  ///
  /// In en, this message translates to:
  /// **'Income +{v}% per level.'**
  String councilNode_eco_income_2_desc(String v);

  /// No description provided for @councilNode_eco_income_3_name.
  ///
  /// In en, this message translates to:
  /// **'Golden Ledger'**
  String get councilNode_eco_income_3_name;

  /// No description provided for @councilNode_eco_income_3_desc.
  ///
  /// In en, this message translates to:
  /// **'Income +{v}% per level.'**
  String councilNode_eco_income_3_desc(String v);

  /// No description provided for @councilNode_eco_offline_name.
  ///
  /// In en, this message translates to:
  /// **'Night Shift'**
  String get councilNode_eco_offline_name;

  /// No description provided for @councilNode_eco_offline_desc.
  ///
  /// In en, this message translates to:
  /// **'Offline earnings last {v} more hours per level.'**
  String councilNode_eco_offline_desc(String v);

  /// No description provided for @councilNode_eco_collect_name.
  ///
  /// In en, this message translates to:
  /// **'Tip Jar'**
  String get councilNode_eco_collect_name;

  /// No description provided for @councilNode_eco_collect_desc.
  ///
  /// In en, this message translates to:
  /// **'Every bubble you collect pays +{v}% per level.'**
  String councilNode_eco_collect_desc(String v);

  /// No description provided for @councilNode_eco_start_name.
  ///
  /// In en, this message translates to:
  /// **'Seed Money'**
  String get councilNode_eco_start_name;

  /// No description provided for @councilNode_eco_start_desc.
  ///
  /// In en, this message translates to:
  /// **'Each new city starts with +{v}% coins per level.'**
  String councilNode_eco_start_desc(String v);

  /// No description provided for @councilNode_bld_discount_1_name.
  ///
  /// In en, this message translates to:
  /// **'Bulk Bricks'**
  String get councilNode_bld_discount_1_name;

  /// No description provided for @councilNode_bld_discount_1_desc.
  ///
  /// In en, this message translates to:
  /// **'New buildings cost {v}% less per level.'**
  String councilNode_bld_discount_1_desc(String v);

  /// No description provided for @councilNode_bld_discount_2_name.
  ///
  /// In en, this message translates to:
  /// **'Friendly Builders'**
  String get councilNode_bld_discount_2_name;

  /// No description provided for @councilNode_bld_discount_2_desc.
  ///
  /// In en, this message translates to:
  /// **'New buildings cost {v}% less per level.'**
  String councilNode_bld_discount_2_desc(String v);

  /// No description provided for @councilNode_bld_adjacency_1_name.
  ///
  /// In en, this message translates to:
  /// **'Good Neighbours'**
  String get councilNode_bld_adjacency_1_name;

  /// No description provided for @councilNode_bld_adjacency_1_desc.
  ///
  /// In en, this message translates to:
  /// **'Good neighbours help {v}% more per level.'**
  String councilNode_bld_adjacency_1_desc(String v);

  /// No description provided for @councilNode_bld_adjacency_2_name.
  ///
  /// In en, this message translates to:
  /// **'Garden Streets'**
  String get councilNode_bld_adjacency_2_name;

  /// No description provided for @councilNode_bld_adjacency_2_desc.
  ///
  /// In en, this message translates to:
  /// **'Good neighbours help {v}% more per level.'**
  String councilNode_bld_adjacency_2_desc(String v);

  /// No description provided for @councilNode_bld_upgrade_name.
  ///
  /// In en, this message translates to:
  /// **'Renovation Loans'**
  String get councilNode_bld_upgrade_name;

  /// No description provided for @councilNode_bld_upgrade_desc.
  ///
  /// In en, this message translates to:
  /// **'Upgrades cost {v}% less per level.'**
  String councilNode_bld_upgrade_desc(String v);

  /// No description provided for @councilNode_bld_relocate_name.
  ///
  /// In en, this message translates to:
  /// **'Moving Day'**
  String get councilNode_bld_relocate_name;

  /// No description provided for @councilNode_bld_relocate_desc.
  ///
  /// In en, this message translates to:
  /// **'{v} free building move per day, per level.'**
  String councilNode_bld_relocate_desc(String v);

  /// No description provided for @councilNode_svc_range_1_name.
  ///
  /// In en, this message translates to:
  /// **'Longer Pipes'**
  String get councilNode_svc_range_1_name;

  /// No description provided for @councilNode_svc_range_1_desc.
  ///
  /// In en, this message translates to:
  /// **'Every service covers {v}% more per level.'**
  String councilNode_svc_range_1_desc(String v);

  /// No description provided for @councilNode_svc_range_2_name.
  ///
  /// In en, this message translates to:
  /// **'Wide Network'**
  String get councilNode_svc_range_2_name;

  /// No description provided for @councilNode_svc_range_2_desc.
  ///
  /// In en, this message translates to:
  /// **'Every service covers {v}% more per level.'**
  String councilNode_svc_range_2_desc(String v);

  /// No description provided for @councilNode_svc_upkeep_name.
  ///
  /// In en, this message translates to:
  /// **'Thrifty Upkeep'**
  String get councilNode_svc_upkeep_name;

  /// No description provided for @councilNode_svc_upkeep_desc.
  ///
  /// In en, this message translates to:
  /// **'Service upkeep costs {v}% less per level.'**
  String councilNode_svc_upkeep_desc(String v);

  /// No description provided for @councilNode_svc_transport_name.
  ///
  /// In en, this message translates to:
  /// **'Express Lanes'**
  String get councilNode_svc_transport_name;

  /// No description provided for @councilNode_svc_transport_desc.
  ///
  /// In en, this message translates to:
  /// **'Traffic jams ease by {v}% per level.'**
  String councilNode_svc_transport_desc(String v);

  /// No description provided for @councilNode_svc_districts_name.
  ///
  /// In en, this message translates to:
  /// **'District Offices'**
  String get councilNode_svc_districts_name;

  /// No description provided for @councilNode_svc_districts_desc.
  ///
  /// In en, this message translates to:
  /// **'{v} more district manager seat per level.'**
  String councilNode_svc_districts_desc(String v);

  /// No description provided for @councilNode_svc_managers_name.
  ///
  /// In en, this message translates to:
  /// **'Seasoned Managers'**
  String get councilNode_svc_managers_name;

  /// No description provided for @councilNode_svc_managers_desc.
  ///
  /// In en, this message translates to:
  /// **'Managers give {v}% more per level.'**
  String councilNode_svc_managers_desc(String v);

  /// No description provided for @councilNode_cr_warning_name.
  ///
  /// In en, this message translates to:
  /// **'Early Sirens'**
  String get councilNode_cr_warning_name;

  /// No description provided for @councilNode_cr_warning_desc.
  ///
  /// In en, this message translates to:
  /// **'Disaster warnings last {v} s longer per level.'**
  String councilNode_cr_warning_desc(String v);

  /// No description provided for @councilNode_cr_damage_1_name.
  ///
  /// In en, this message translates to:
  /// **'Storm Shutters'**
  String get councilNode_cr_damage_1_name;

  /// No description provided for @councilNode_cr_damage_1_desc.
  ///
  /// In en, this message translates to:
  /// **'Disasters do {v}% less damage per level.'**
  String councilNode_cr_damage_1_desc(String v);

  /// No description provided for @councilNode_cr_damage_2_name.
  ///
  /// In en, this message translates to:
  /// **'Reinforced Roofs'**
  String get councilNode_cr_damage_2_name;

  /// No description provided for @councilNode_cr_damage_2_desc.
  ///
  /// In en, this message translates to:
  /// **'Disasters do {v}% less damage per level.'**
  String councilNode_cr_damage_2_desc(String v);

  /// No description provided for @councilNode_cr_crews_name.
  ///
  /// In en, this message translates to:
  /// **'Quick Crews'**
  String get councilNode_cr_crews_name;

  /// No description provided for @councilNode_cr_crews_desc.
  ///
  /// In en, this message translates to:
  /// **'Crews drive and work {v}% faster per level.'**
  String councilNode_cr_crews_desc(String v);

  /// No description provided for @councilNode_cr_free_fix_name.
  ///
  /// In en, this message translates to:
  /// **'Rapid Response'**
  String get councilNode_cr_free_fix_name;

  /// No description provided for @councilNode_cr_free_fix_desc.
  ///
  /// In en, this message translates to:
  /// **'{v} incident is put out instantly each day, per level.'**
  String councilNode_cr_free_fix_desc(String v);

  /// No description provided for @councilNode_cr_recovery_name.
  ///
  /// In en, this message translates to:
  /// **'Quick Recovery'**
  String get councilNode_cr_recovery_name;

  /// No description provided for @councilNode_cr_recovery_desc.
  ///
  /// In en, this message translates to:
  /// **'Damaged buildings recover {v}% faster per level.'**
  String councilNode_cr_recovery_desc(String v);

  /// No description provided for @councilNode_ppl_requests_name.
  ///
  /// In en, this message translates to:
  /// **'Open Door'**
  String get councilNode_ppl_requests_name;

  /// No description provided for @councilNode_ppl_requests_desc.
  ///
  /// In en, this message translates to:
  /// **'Thank-you gifts from neighbours are {v}% bigger per level.'**
  String councilNode_ppl_requests_desc(String v);

  /// No description provided for @councilNode_ppl_patience_name.
  ///
  /// In en, this message translates to:
  /// **'Open Ears'**
  String get councilNode_ppl_patience_name;

  /// No description provided for @councilNode_ppl_patience_desc.
  ///
  /// In en, this message translates to:
  /// **'Neighbours come by {v}% sooner per level.'**
  String councilNode_ppl_patience_desc(String v);

  /// No description provided for @councilNode_ppl_satisfaction_name.
  ///
  /// In en, this message translates to:
  /// **'Festival Spirit'**
  String get councilNode_ppl_satisfaction_name;

  /// No description provided for @councilNode_ppl_satisfaction_desc.
  ///
  /// In en, this message translates to:
  /// **'Happiness +{v}% per level.'**
  String councilNode_ppl_satisfaction_desc(String v);

  /// No description provided for @councilNode_ppl_decor_name.
  ///
  /// In en, this message translates to:
  /// **'Flower Boxes'**
  String get councilNode_ppl_decor_name;

  /// No description provided for @councilNode_ppl_decor_desc.
  ///
  /// In en, this message translates to:
  /// **'{v} more decor spots per level.'**
  String councilNode_ppl_decor_desc(String v);

  /// No description provided for @councilNode_ppl_region_name.
  ///
  /// In en, this message translates to:
  /// **'Sister Cities'**
  String get councilNode_ppl_region_name;

  /// No description provided for @councilNode_ppl_region_desc.
  ///
  /// In en, this message translates to:
  /// **'The region income bonus is {v}% bigger per level.'**
  String councilNode_ppl_region_desc(String v);

  /// No description provided for @councilNode_ppl_challenge_name.
  ///
  /// In en, this message translates to:
  /// **'Daily Cheer'**
  String get councilNode_ppl_challenge_name;

  /// No description provided for @councilNode_ppl_challenge_desc.
  ///
  /// In en, this message translates to:
  /// **'Challenge rewards +{v}% per level.'**
  String councilNode_ppl_challenge_desc(String v);

  /// No description provided for @councilNode_leg_stars_name.
  ///
  /// In en, this message translates to:
  /// **'Town Chronicle'**
  String get councilNode_leg_stars_name;

  /// No description provided for @councilNode_leg_stars_desc.
  ///
  /// In en, this message translates to:
  /// **'Stars of a finished term +{v}% per level.'**
  String councilNode_leg_stars_desc(String v);

  /// No description provided for @councilNode_leg_charter_name.
  ///
  /// In en, this message translates to:
  /// **'Founding Charter'**
  String get councilNode_leg_charter_name;

  /// No description provided for @councilNode_leg_charter_desc.
  ///
  /// In en, this message translates to:
  /// **'{v} more charter slot per level.'**
  String councilNode_leg_charter_desc(String v);

  /// No description provided for @councilNode_leg_landmark_name.
  ///
  /// In en, this message translates to:
  /// **'Master Mason'**
  String get councilNode_leg_landmark_name;

  /// No description provided for @councilNode_leg_landmark_desc.
  ///
  /// In en, this message translates to:
  /// **'Landmarks cost {v}% less per level.'**
  String councilNode_leg_landmark_desc(String v);

  /// No description provided for @councilTitle.
  ///
  /// In en, this message translates to:
  /// **'City Council'**
  String get councilTitle;

  /// No description provided for @councilStarsAvailable.
  ///
  /// In en, this message translates to:
  /// **'{n} stars to spend'**
  String councilStarsAvailable(int n);

  /// No description provided for @councilStarsHint.
  ///
  /// In en, this message translates to:
  /// **'Earn stars by finishing cities and their goals.'**
  String get councilStarsHint;

  /// No description provided for @councilLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {n} of {max}'**
  String councilLevel(int n, int max);

  /// No description provided for @councilBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get councilBuy;

  /// No description provided for @councilMaxed.
  ///
  /// In en, this message translates to:
  /// **'Maxed'**
  String get councilMaxed;

  /// No description provided for @councilGift.
  ///
  /// In en, this message translates to:
  /// **'Gift from your old upgrades'**
  String get councilGift;

  /// No description provided for @councilLockedPrereq.
  ///
  /// In en, this message translates to:
  /// **'Needs {name} level {n}'**
  String councilLockedPrereq(String name, int n);

  /// No description provided for @councilLockedTerm.
  ///
  /// In en, this message translates to:
  /// **'Needs {n} finished terms'**
  String councilLockedTerm(int n);

  /// No description provided for @councilLockedLater.
  ///
  /// In en, this message translates to:
  /// **'Opens in a later update'**
  String get councilLockedLater;

  /// No description provided for @councilNeedStars.
  ///
  /// In en, this message translates to:
  /// **'Needs {n} more stars'**
  String councilNeedStars(int n);

  /// No description provided for @councilBoughtToast.
  ///
  /// In en, this message translates to:
  /// **'{name} is now level {n}'**
  String councilBoughtToast(String name, int n);

  /// No description provided for @councilRespec.
  ///
  /// In en, this message translates to:
  /// **'Refund my stars'**
  String get councilRespec;

  /// No description provided for @councilRespecAsk.
  ///
  /// In en, this message translates to:
  /// **'Refund {n} stars and reset your purchases? Free levels from your old save stay.'**
  String councilRespecAsk(int n);

  /// No description provided for @councilRespecYes.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get councilRespecYes;

  /// No description provided for @councilRespecNo.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get councilRespecNo;

  /// No description provided for @councilRespecDone.
  ///
  /// In en, this message translates to:
  /// **'{n} stars refunded'**
  String councilRespecDone(int n);

  /// No description provided for @councilNothingToRefund.
  ///
  /// In en, this message translates to:
  /// **'Nothing to refund yet'**
  String get councilNothingToRefund;

  /// No description provided for @hubTabRegion.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get hubTabRegion;

  /// No description provided for @regionTitle.
  ///
  /// In en, this message translates to:
  /// **'The Region'**
  String get regionTitle;

  /// No description provided for @regionStarsTotal.
  ///
  /// In en, this message translates to:
  /// **'{n} of {max} stars'**
  String regionStarsTotal(int n, int max);

  /// No description provided for @regionIncomeBonus.
  ///
  /// In en, this message translates to:
  /// **'+{pct}% income in every city'**
  String regionIncomeBonus(String pct);

  /// No description provided for @regionCity_village_name.
  ///
  /// In en, this message translates to:
  /// **'Village'**
  String get regionCity_village_name;

  /// No description provided for @regionCity_town_name.
  ///
  /// In en, this message translates to:
  /// **'Town'**
  String get regionCity_town_name;

  /// No description provided for @regionCity_city_name.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get regionCity_city_name;

  /// No description provided for @regionCity_harbor_name.
  ///
  /// In en, this message translates to:
  /// **'Harbour'**
  String get regionCity_harbor_name;

  /// No description provided for @regionCity_green_city_name.
  ///
  /// In en, this message translates to:
  /// **'Green Valley'**
  String get regionCity_green_city_name;

  /// No description provided for @regionMastery_village_finale_3.
  ///
  /// In en, this message translates to:
  /// **'Get 3 stars in the flood'**
  String get regionMastery_village_finale_3;

  /// No description provided for @regionMastery_town_finale_3.
  ///
  /// In en, this message translates to:
  /// **'Get 3 stars in the storm'**
  String get regionMastery_town_finale_3;

  /// No description provided for @regionMastery_city_no_factory_beside_home.
  ///
  /// In en, this message translates to:
  /// **'No factory next to a home'**
  String get regionMastery_city_no_factory_beside_home;

  /// No description provided for @regionMastery_harbor_contracts_on_time.
  ///
  /// In en, this message translates to:
  /// **'Deliver every contract on time'**
  String get regionMastery_harbor_contracts_on_time;

  /// No description provided for @regionMastery_green_city_carbon_neutral.
  ///
  /// In en, this message translates to:
  /// **'End with a clean carbon balance'**
  String get regionMastery_green_city_carbon_neutral;

  /// No description provided for @regionStarFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the city'**
  String get regionStarFinish;

  /// No description provided for @regionStarGoals.
  ///
  /// In en, this message translates to:
  /// **'Reach every city goal'**
  String get regionStarGoals;

  /// No description provided for @regionStarMastery.
  ///
  /// In en, this message translates to:
  /// **'Mastery'**
  String get regionStarMastery;

  /// No description provided for @regionUnlockNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs {n} more stars'**
  String regionUnlockNeeds(int n);

  /// No description provided for @regionNeedsPrev.
  ///
  /// In en, this message translates to:
  /// **'Finish the city before it first'**
  String get regionNeedsPrev;

  /// No description provided for @regionComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get regionComingSoon;

  /// No description provided for @regionHere.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get regionHere;

  /// No description provided for @regionFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get regionFinished;

  /// No description provided for @regionLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get regionLocked;

  /// No description provided for @regionMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Region rewards'**
  String get regionMilestonesTitle;

  /// No description provided for @regionMilestoneStars.
  ///
  /// In en, this message translates to:
  /// **'{n} stars'**
  String regionMilestoneStars(int n);

  /// No description provided for @regionMilestoneGems.
  ///
  /// In en, this message translates to:
  /// **'+{n} gems'**
  String regionMilestoneGems(int n);

  /// No description provided for @regionClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get regionClaim;

  /// No description provided for @regionClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get regionClaimed;

  /// No description provided for @regionClaimToast.
  ///
  /// In en, this message translates to:
  /// **'+{n} gems'**
  String regionClaimToast(int n);

  /// No description provided for @regionStarsToast.
  ///
  /// In en, this message translates to:
  /// **'New city stars: +{n}'**
  String regionStarsToast(int n);

  /// No description provided for @decor_tree_pack_name.
  ///
  /// In en, this message translates to:
  /// **'Tree pack'**
  String get decor_tree_pack_name;

  /// No description provided for @decor_fountain_name.
  ///
  /// In en, this message translates to:
  /// **'Fountain'**
  String get decor_fountain_name;

  /// No description provided for @decor_flag_pack_name.
  ///
  /// In en, this message translates to:
  /// **'Flag pack'**
  String get decor_flag_pack_name;

  /// No description provided for @decor_garden_arch_name.
  ///
  /// In en, this message translates to:
  /// **'Garden arch'**
  String get decor_garden_arch_name;

  /// No description provided for @decor_golden_statue_name.
  ///
  /// In en, this message translates to:
  /// **'Golden statue'**
  String get decor_golden_statue_name;

  /// No description provided for @cityDisasterSurvived.
  ///
  /// In en, this message translates to:
  /// **'{state} ({n} survived)'**
  String cityDisasterSurvived(String state, int n);

  /// No description provided for @councilRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'Council upgrade {name}, level {n} of {max}'**
  String councilRowSemantics(String name, int n, int max);

  /// No description provided for @autoCollectActivateShort.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get autoCollectActivateShort;

  /// No description provided for @offlineGateText.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Connect to play your city.'**
  String get offlineGateText;

  /// No description provided for @offlineGateRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineGateRetry;

  /// No description provided for @hubTabChallenges.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get hubTabChallenges;

  /// No description provided for @hubTabLandmarks.
  ///
  /// In en, this message translates to:
  /// **'Landmarks'**
  String get hubTabLandmarks;

  /// No description provided for @challengeTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily challenges'**
  String get challengeTitle;

  /// No description provided for @challengeStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak: {n} days'**
  String challengeStreak(int n);

  /// No description provided for @challengeStreakHint.
  ///
  /// In en, this message translates to:
  /// **'Finish all three each day. Bonus at 3 and 7 days in a row.'**
  String get challengeStreakHint;

  /// No description provided for @challengeClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get challengeClaim;

  /// No description provided for @challengeClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get challengeClaimed;

  /// No description provided for @challengeDoubleAd.
  ///
  /// In en, this message translates to:
  /// **'Double: {reward}'**
  String challengeDoubleAd(String reward);

  /// No description provided for @challengeRewardGems.
  ///
  /// In en, this message translates to:
  /// **'{n} gems'**
  String challengeRewardGems(int n);

  /// No description provided for @challengeRewardCoinHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h of income'**
  String challengeRewardCoinHours(int n);

  /// No description provided for @challengeRewardDecor.
  ///
  /// In en, this message translates to:
  /// **'Decor: {name}'**
  String challengeRewardDecor(String name);

  /// No description provided for @challengeStreakBonus.
  ///
  /// In en, this message translates to:
  /// **'Streak bonus: {reward}'**
  String challengeStreakBonus(String reward);

  /// No description provided for @challengeProgress.
  ///
  /// In en, this message translates to:
  /// **'{a} / {b}'**
  String challengeProgress(String a, String b);

  /// No description provided for @challengeChip.
  ///
  /// In en, this message translates to:
  /// **'Daily: {text}'**
  String challengeChip(String text);

  /// No description provided for @challengeNone.
  ///
  /// In en, this message translates to:
  /// **'New challenges arrive tomorrow.'**
  String get challengeNone;

  /// No description provided for @challengeDaily_collect_bubbles.
  ///
  /// In en, this message translates to:
  /// **'Collect {n} bubbles'**
  String challengeDaily_collect_bubbles(int n);

  /// No description provided for @challengeDaily_play_minutes.
  ///
  /// In en, this message translates to:
  /// **'Play for {n} minutes'**
  String challengeDaily_play_minutes(int n);

  /// No description provided for @challengeDaily_finish_quests.
  ///
  /// In en, this message translates to:
  /// **'Finish {n} goals'**
  String challengeDaily_finish_quests(int n);

  /// No description provided for @challengeDaily_upgrade_buildings.
  ///
  /// In en, this message translates to:
  /// **'Upgrade buildings {n} times'**
  String challengeDaily_upgrade_buildings(int n);

  /// No description provided for @challengeDaily_place_buildings.
  ///
  /// In en, this message translates to:
  /// **'Build {n} new buildings'**
  String challengeDaily_place_buildings(int n);

  /// No description provided for @challengeDaily_good_adjacency.
  ///
  /// In en, this message translates to:
  /// **'Place {n} buildings next to good neighbours'**
  String challengeDaily_good_adjacency(int n);

  /// No description provided for @challengeDaily_move_buildings.
  ///
  /// In en, this message translates to:
  /// **'Move {n} buildings to a better spot'**
  String challengeDaily_move_buildings(int n);

  /// No description provided for @challengeDaily_answer_requests.
  ///
  /// In en, this message translates to:
  /// **'Answer {n} citizen requests'**
  String challengeDaily_answer_requests(int n);

  /// No description provided for @challengeDaily_reach_satisfaction.
  ///
  /// In en, this message translates to:
  /// **'Reach {n} satisfaction'**
  String challengeDaily_reach_satisfaction(int n);

  /// No description provided for @challengeDaily_happy_streak.
  ///
  /// In en, this message translates to:
  /// **'Make {n} wise choices in requests'**
  String challengeDaily_happy_streak(int n);

  /// No description provided for @challengeDaily_fix_incidents.
  ///
  /// In en, this message translates to:
  /// **'Fix {n} incidents with your crews'**
  String challengeDaily_fix_incidents(int n);

  /// No description provided for @challengeDaily_dispatch_crews.
  ///
  /// In en, this message translates to:
  /// **'Send crews out {n} times'**
  String challengeDaily_dispatch_crews(int n);

  /// No description provided for @challengeDaily_clear_alerts.
  ///
  /// In en, this message translates to:
  /// **'Clear {n} city alerts'**
  String challengeDaily_clear_alerts(int n);

  /// No description provided for @challengeDaily_earn_coin_hours.
  ///
  /// In en, this message translates to:
  /// **'Earn {n} hours of income'**
  String challengeDaily_earn_coin_hours(int n);

  /// No description provided for @challengeDaily_build_services.
  ///
  /// In en, this message translates to:
  /// **'Build {n} service buildings'**
  String challengeDaily_build_services(int n);

  /// No description provided for @challengeWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly sprint'**
  String get challengeWeeklyTitle;

  /// No description provided for @challengeWeekly_small_village.
  ///
  /// In en, this message translates to:
  /// **'Small village week'**
  String get challengeWeekly_small_village;

  /// No description provided for @challengeWeekly_no_factories.
  ///
  /// In en, this message translates to:
  /// **'Clean air week'**
  String get challengeWeekly_no_factories;

  /// No description provided for @challengeWeekly_tight_budget.
  ///
  /// In en, this message translates to:
  /// **'Tight budget week'**
  String get challengeWeekly_tight_budget;

  /// No description provided for @challengeWeekly_rainy_week.
  ///
  /// In en, this message translates to:
  /// **'Rainy week'**
  String get challengeWeekly_rainy_week;

  /// No description provided for @challengeWeekly_services_first.
  ///
  /// In en, this message translates to:
  /// **'Services first'**
  String get challengeWeekly_services_first;

  /// No description provided for @challengeWeekly_neighbors_matter.
  ///
  /// In en, this message translates to:
  /// **'Good neighbours week'**
  String get challengeWeekly_neighbors_matter;

  /// No description provided for @challengeWeekly_hill_town.
  ///
  /// In en, this message translates to:
  /// **'Hill town week'**
  String get challengeWeekly_hill_town;

  /// No description provided for @challengeWeekly_market_town.
  ///
  /// In en, this message translates to:
  /// **'Market town week'**
  String get challengeWeekly_market_town;

  /// No description provided for @challengeSprintGoal_population.
  ///
  /// In en, this message translates to:
  /// **'Grow to {n} residents'**
  String challengeSprintGoal_population(String n);

  /// No description provided for @challengeSprintGoal_happiness.
  ///
  /// In en, this message translates to:
  /// **'Raise happiness to {n}'**
  String challengeSprintGoal_happiness(String n);

  /// No description provided for @challengeSprintGoal_income_per_sec.
  ///
  /// In en, this message translates to:
  /// **'Reach {n} coins per second'**
  String challengeSprintGoal_income_per_sec(String n);

  /// No description provided for @challengeSprintGoal_service_coverage_pct.
  ///
  /// In en, this message translates to:
  /// **'Raise service coverage to {n}%'**
  String challengeSprintGoal_service_coverage_pct(String n);

  /// No description provided for @challengeSprintGoal_good_adjacency_count.
  ///
  /// In en, this message translates to:
  /// **'Have {n} buildings with good neighbours'**
  String challengeSprintGoal_good_adjacency_count(String n);

  /// No description provided for @challengeSprintIdle.
  ///
  /// In en, this message translates to:
  /// **'Reach the week\'s goal within {m} minutes of play. The goal is set when you start.'**
  String challengeSprintIdle(int m);

  /// No description provided for @challengeSprintStart.
  ///
  /// In en, this message translates to:
  /// **'Start sprint'**
  String get challengeSprintStart;

  /// No description provided for @challengeSprintTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left {t}'**
  String challengeSprintTimeLeft(String t);

  /// No description provided for @challengeSprintWon.
  ///
  /// In en, this message translates to:
  /// **'Sprint won: {n} of 3 stars!'**
  String challengeSprintWon(int n);

  /// No description provided for @challengeSprintLost.
  ///
  /// In en, this message translates to:
  /// **'Time is up. Try again.'**
  String get challengeSprintLost;

  /// No description provided for @challengeSprintBest.
  ///
  /// In en, this message translates to:
  /// **'Best this week: {n} of 3 stars'**
  String challengeSprintBest(int n);

  /// No description provided for @challengeSprintOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get challengeSprintOk;

  /// No description provided for @challengeDecorTitle.
  ///
  /// In en, this message translates to:
  /// **'Decor collection'**
  String get challengeDecorTitle;

  /// No description provided for @challengeDecorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Win weekly sprints to collect decor.'**
  String get challengeDecorEmpty;

  /// No description provided for @decor_oak_grove_name.
  ///
  /// In en, this message translates to:
  /// **'Oak grove'**
  String get decor_oak_grove_name;

  /// No description provided for @decor_rose_garden_name.
  ///
  /// In en, this message translates to:
  /// **'Rose garden'**
  String get decor_rose_garden_name;

  /// No description provided for @decor_lantern_row_name.
  ///
  /// In en, this message translates to:
  /// **'Lantern row'**
  String get decor_lantern_row_name;

  /// No description provided for @decor_pond_name.
  ///
  /// In en, this message translates to:
  /// **'Pond'**
  String get decor_pond_name;

  /// No description provided for @decor_clock_post_name.
  ///
  /// In en, this message translates to:
  /// **'Clock post'**
  String get decor_clock_post_name;

  /// No description provided for @decor_kite_flags_name.
  ///
  /// In en, this message translates to:
  /// **'Kite flags'**
  String get decor_kite_flags_name;

  /// No description provided for @decor_bandstand_name.
  ///
  /// In en, this message translates to:
  /// **'Bandstand'**
  String get decor_bandstand_name;

  /// No description provided for @decor_bench_set_name.
  ///
  /// In en, this message translates to:
  /// **'Bench set'**
  String get decor_bench_set_name;

  /// No description provided for @landmark_town_clock_tower_name.
  ///
  /// In en, this message translates to:
  /// **'Clock tower'**
  String get landmark_town_clock_tower_name;

  /// No description provided for @landmark_town_clock_tower_aura.
  ///
  /// In en, this message translates to:
  /// **'Residents everywhere are a little happier.'**
  String get landmark_town_clock_tower_aura;

  /// No description provided for @landmark_grand_fountain_name.
  ///
  /// In en, this message translates to:
  /// **'Grand fountain'**
  String get landmark_grand_fountain_name;

  /// No description provided for @landmark_grand_fountain_aura.
  ///
  /// In en, this message translates to:
  /// **'Good answers to requests pay more.'**
  String get landmark_grand_fountain_aura;

  /// No description provided for @landmark_lighthouse_name.
  ///
  /// In en, this message translates to:
  /// **'Lighthouse'**
  String get landmark_lighthouse_name;

  /// No description provided for @landmark_lighthouse_aura.
  ///
  /// In en, this message translates to:
  /// **'Every disaster warning comes earlier.'**
  String get landmark_lighthouse_aura;

  /// No description provided for @landmark_old_library_name.
  ///
  /// In en, this message translates to:
  /// **'Old library'**
  String get landmark_old_library_name;

  /// No description provided for @landmark_old_library_aura.
  ///
  /// In en, this message translates to:
  /// **'Cheaper upgrades and bigger challenge rewards.'**
  String get landmark_old_library_aura;

  /// No description provided for @landmark_botanical_garden_name.
  ///
  /// In en, this message translates to:
  /// **'Botanical garden'**
  String get landmark_botanical_garden_name;

  /// No description provided for @landmark_botanical_garden_aura.
  ///
  /// In en, this message translates to:
  /// **'Happier residents and faster recovery after a disaster.'**
  String get landmark_botanical_garden_aura;

  /// No description provided for @landmark_observatory_name.
  ///
  /// In en, this message translates to:
  /// **'Observatory'**
  String get landmark_observatory_name;

  /// No description provided for @landmark_observatory_aura.
  ///
  /// In en, this message translates to:
  /// **'Bigger collections and longer earnings while you are away.'**
  String get landmark_observatory_aura;

  /// No description provided for @landmark_central_station_name.
  ///
  /// In en, this message translates to:
  /// **'Central station'**
  String get landmark_central_station_name;

  /// No description provided for @landmark_central_station_aura.
  ///
  /// In en, this message translates to:
  /// **'Smoother traffic and more income.'**
  String get landmark_central_station_aura;

  /// No description provided for @landmark_science_museum_name.
  ///
  /// In en, this message translates to:
  /// **'Science museum'**
  String get landmark_science_museum_name;

  /// No description provided for @landmark_science_museum_aura.
  ///
  /// In en, this message translates to:
  /// **'New buildings cost less.'**
  String get landmark_science_museum_aura;

  /// No description provided for @landmark_sky_bridge_name.
  ///
  /// In en, this message translates to:
  /// **'Sky bridge'**
  String get landmark_sky_bridge_name;

  /// No description provided for @landmark_sky_bridge_aura.
  ///
  /// In en, this message translates to:
  /// **'Services reach farther.'**
  String get landmark_sky_bridge_aura;

  /// No description provided for @landmark_solar_tower_name.
  ///
  /// In en, this message translates to:
  /// **'Solar tower'**
  String get landmark_solar_tower_name;

  /// No description provided for @landmark_solar_tower_aura.
  ///
  /// In en, this message translates to:
  /// **'Lower upkeep and more income.'**
  String get landmark_solar_tower_aura;

  /// No description provided for @landmark_harbor_monument_name.
  ///
  /// In en, this message translates to:
  /// **'Harbor monument'**
  String get landmark_harbor_monument_name;

  /// No description provided for @landmark_harbor_monument_aura.
  ///
  /// In en, this message translates to:
  /// **'More income in every city.'**
  String get landmark_harbor_monument_aura;

  /// No description provided for @landmark_wind_garden_name.
  ///
  /// In en, this message translates to:
  /// **'Wind garden'**
  String get landmark_wind_garden_name;

  /// No description provided for @landmark_wind_garden_aura.
  ///
  /// In en, this message translates to:
  /// **'Disasters do less damage.'**
  String get landmark_wind_garden_aura;

  /// No description provided for @landmark_grand_market_hall_name.
  ///
  /// In en, this message translates to:
  /// **'Grand market hall'**
  String get landmark_grand_market_hall_name;

  /// No description provided for @landmark_grand_market_hall_aura.
  ///
  /// In en, this message translates to:
  /// **'Finished cities pay more to the region.'**
  String get landmark_grand_market_hall_aura;

  /// No description provided for @landmark_mayors_hall_name.
  ///
  /// In en, this message translates to:
  /// **'Mayor\'s hall'**
  String get landmark_mayors_hall_name;

  /// No description provided for @landmark_mayors_hall_aura.
  ///
  /// In en, this message translates to:
  /// **'Crews work faster and requests pay more.'**
  String get landmark_mayors_hall_aura;

  /// No description provided for @landmark_star_plaza_name.
  ///
  /// In en, this message translates to:
  /// **'Star plaza'**
  String get landmark_star_plaza_name;

  /// No description provided for @landmark_star_plaza_aura.
  ///
  /// In en, this message translates to:
  /// **'Every new term earns extra stars.'**
  String get landmark_star_plaza_aura;

  /// No description provided for @landmark_eternal_arch_name.
  ///
  /// In en, this message translates to:
  /// **'Eternal arch'**
  String get landmark_eternal_arch_name;

  /// No description provided for @landmark_eternal_arch_aura.
  ///
  /// In en, this message translates to:
  /// **'Good neighbours count more and landmarks cost less.'**
  String get landmark_eternal_arch_aura;

  /// No description provided for @landmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Landmarks'**
  String get landmarksTitle;

  /// No description provided for @landmarksIntro.
  ///
  /// In en, this message translates to:
  /// **'Great buildings for the whole region. Their bonus works in every city and stays across new terms.'**
  String get landmarksIntro;

  /// No description provided for @landmarkStage.
  ///
  /// In en, this message translates to:
  /// **'Stage {n} of {m}'**
  String landmarkStage(int n, int m);

  /// No description provided for @landmarkBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building, {t} left'**
  String landmarkBuilding(String t);

  /// No description provided for @landmarkLockedStars.
  ///
  /// In en, this message translates to:
  /// **'Needs {n} stars'**
  String landmarkLockedStars(int n);

  /// No description provided for @landmarkStart.
  ///
  /// In en, this message translates to:
  /// **'Build stage {n}'**
  String landmarkStart(int n);

  /// No description provided for @landmarkCostCoins.
  ///
  /// In en, this message translates to:
  /// **'{coins} coins'**
  String landmarkCostCoins(String coins);

  /// No description provided for @landmarkCostBoth.
  ///
  /// In en, this message translates to:
  /// **'{coins} coins + {gems} gems'**
  String landmarkCostBoth(String coins, int gems);

  /// No description provided for @landmarkBuildTime.
  ///
  /// In en, this message translates to:
  /// **'Takes {t} of play'**
  String landmarkBuildTime(String t);

  /// No description provided for @landmarkComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get landmarkComplete;

  /// No description provided for @landmarkSpeedGems.
  ///
  /// In en, this message translates to:
  /// **'Finish now: {n} gems'**
  String landmarkSpeedGems(int n);

  /// No description provided for @landmarkSpeedAd.
  ///
  /// In en, this message translates to:
  /// **'Skip {m} min'**
  String landmarkSpeedAd(int m);

  /// No description provided for @landmarkNeedGems.
  ///
  /// In en, this message translates to:
  /// **'Not enough gems'**
  String get landmarkNeedGems;

  /// No description provided for @landmarkBusy.
  ///
  /// In en, this message translates to:
  /// **'Two projects at a time. Finish one first.'**
  String get landmarkBusy;

  /// No description provided for @landmarkStageToast.
  ///
  /// In en, this message translates to:
  /// **'{name}: stage {n} finished!'**
  String landmarkStageToast(String name, int n);

  /// No description provided for @landmarkCompleteToast.
  ///
  /// In en, this message translates to:
  /// **'{name} is complete!'**
  String landmarkCompleteToast(String name);

  /// No description provided for @landmarkRegionStrip.
  ///
  /// In en, this message translates to:
  /// **'Landmarks of the region'**
  String get landmarkRegionStrip;

  /// No description provided for @landmarkRegionNone.
  ///
  /// In en, this message translates to:
  /// **'No landmark yet. Build one from the Landmarks tab.'**
  String get landmarkRegionNone;

  /// No description provided for @newTermCardTitle.
  ///
  /// In en, this message translates to:
  /// **'New term'**
  String get newTermCardTitle;

  /// No description provided for @newTermCardLocked.
  ///
  /// In en, this message translates to:
  /// **'Finish every city to open a new term.'**
  String get newTermCardLocked;

  /// No description provided for @newTermCardReady.
  ///
  /// In en, this message translates to:
  /// **'Every city is done. Start a new term and keep what you earned.'**
  String get newTermCardReady;

  /// No description provided for @newTermCardTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms completed: {n}, permanent income {pct}'**
  String newTermCardTerms(String pct, int n);

  /// No description provided for @newTermOpen.
  ///
  /// In en, this message translates to:
  /// **'Plan the new term'**
  String get newTermOpen;

  /// No description provided for @newTermTitle.
  ///
  /// In en, this message translates to:
  /// **'A new term'**
  String get newTermTitle;

  /// No description provided for @newTermKeepsTitle.
  ///
  /// In en, this message translates to:
  /// **'You keep'**
  String get newTermKeepsTitle;

  /// No description provided for @newTermKeepsBody.
  ///
  /// In en, this message translates to:
  /// **'Council levels, stars, gems, decor, landmarks, achievements and your history.'**
  String get newTermKeepsBody;

  /// No description provided for @newTermResetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Starts over'**
  String get newTermResetsTitle;

  /// No description provided for @newTermResetsBody.
  ///
  /// In en, this message translates to:
  /// **'Coins, the cities and their buildings, quests and records.'**
  String get newTermResetsBody;

  /// No description provided for @newTermStars.
  ///
  /// In en, this message translates to:
  /// **'This term banks {stars} stars ({region} from the cities, {bonus} for finishing).'**
  String newTermStars(int stars, int region, int bonus);

  /// No description provided for @newTermPermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent income: {before} now, {after} after this term.'**
  String newTermPermanent(String before, String after);

  /// No description provided for @newTermCharterTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose conditions (optional)'**
  String get newTermCharterTitle;

  /// No description provided for @newTermCharterHint.
  ///
  /// In en, this message translates to:
  /// **'Harder conditions pay more stars at the end of the term.'**
  String get newTermCharterHint;

  /// No description provided for @newTermCharterSlots.
  ///
  /// In en, this message translates to:
  /// **'Conditions: {used} of {max}'**
  String newTermCharterSlots(int used, int max);

  /// No description provided for @newTermCharterReward.
  ///
  /// In en, this message translates to:
  /// **'Bonus stars: {pct}'**
  String newTermCharterReward(String pct);

  /// No description provided for @newTermCharterRewardChip.
  ///
  /// In en, this message translates to:
  /// **'{pct}'**
  String newTermCharterRewardChip(String pct);

  /// No description provided for @newTermConflict.
  ///
  /// In en, this message translates to:
  /// **'Cannot be combined with another chosen condition.'**
  String get newTermConflict;

  /// No description provided for @newTermFull.
  ///
  /// In en, this message translates to:
  /// **'All condition slots are used.'**
  String get newTermFull;

  /// No description provided for @newTermStart.
  ///
  /// In en, this message translates to:
  /// **'Start the new term'**
  String get newTermStart;

  /// No description provided for @newTermCancel.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get newTermCancel;

  /// No description provided for @newTermConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Start over?'**
  String get newTermConfirmTitle;

  /// No description provided for @newTermConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your cities and coins reset. What you keep stays. This cannot be undone.'**
  String get newTermConfirmBody;

  /// No description provided for @newTermStartedToast.
  ///
  /// In en, this message translates to:
  /// **'New term started. +{stars} stars banked.'**
  String newTermStartedToast(int stars);

  /// No description provided for @charter_scarce_water_name.
  ///
  /// In en, this message translates to:
  /// **'Scarce water'**
  String get charter_scarce_water_name;

  /// No description provided for @charter_scarce_water_desc.
  ///
  /// In en, this message translates to:
  /// **'Water plants give {pct}% less.'**
  String charter_scarce_water_desc(String pct);

  /// No description provided for @charter_fewer_plots_name.
  ///
  /// In en, this message translates to:
  /// **'Fewer plots'**
  String get charter_fewer_plots_name;

  /// No description provided for @charter_fewer_plots_desc.
  ///
  /// In en, this message translates to:
  /// **'Land costs {pct}% more.'**
  String charter_fewer_plots_desc(String pct);

  /// No description provided for @charter_more_incidents_name.
  ///
  /// In en, this message translates to:
  /// **'More incidents'**
  String get charter_more_incidents_name;

  /// No description provided for @charter_more_incidents_desc.
  ///
  /// In en, this message translates to:
  /// **'Incidents appear {pct}% faster.'**
  String charter_more_incidents_desc(String pct);

  /// No description provided for @charter_stormy_season_name.
  ///
  /// In en, this message translates to:
  /// **'Stormy season'**
  String get charter_stormy_season_name;

  /// No description provided for @charter_stormy_season_desc.
  ///
  /// In en, this message translates to:
  /// **'Disasters hurt {pct}% more.'**
  String charter_stormy_season_desc(String pct);

  /// No description provided for @charter_pricey_materials_name.
  ///
  /// In en, this message translates to:
  /// **'Pricey materials'**
  String get charter_pricey_materials_name;

  /// No description provided for @charter_pricey_materials_desc.
  ///
  /// In en, this message translates to:
  /// **'Building costs {pct}% more.'**
  String charter_pricey_materials_desc(String pct);

  /// No description provided for @charter_slow_economy_name.
  ///
  /// In en, this message translates to:
  /// **'Slow economy'**
  String get charter_slow_economy_name;

  /// No description provided for @charter_slow_economy_desc.
  ///
  /// In en, this message translates to:
  /// **'Income is {pct}% lower.'**
  String charter_slow_economy_desc(String pct);

  /// No description provided for @charter_picky_residents_name.
  ///
  /// In en, this message translates to:
  /// **'Picky residents'**
  String get charter_picky_residents_name;

  /// No description provided for @charter_picky_residents_desc.
  ///
  /// In en, this message translates to:
  /// **'Thanks for answered requests pay {pct}% less.'**
  String charter_picky_residents_desc(String pct);

  /// No description provided for @charter_power_shortage_name.
  ///
  /// In en, this message translates to:
  /// **'Power shortage'**
  String get charter_power_shortage_name;

  /// No description provided for @charter_power_shortage_desc.
  ///
  /// In en, this message translates to:
  /// **'Power plants give {pct}% less.'**
  String charter_power_shortage_desc(String pct);

  /// No description provided for @charter_tight_budget_name.
  ///
  /// In en, this message translates to:
  /// **'Tight budget'**
  String get charter_tight_budget_name;

  /// No description provided for @charter_tight_budget_desc.
  ///
  /// In en, this message translates to:
  /// **'Each city starts with {pct}% fewer coins.'**
  String charter_tight_budget_desc(String pct);

  /// No description provided for @charter_slow_crews_name.
  ///
  /// In en, this message translates to:
  /// **'Slow crews'**
  String get charter_slow_crews_name;

  /// No description provided for @charter_slow_crews_desc.
  ///
  /// In en, this message translates to:
  /// **'Crews work {pct}% slower.'**
  String charter_slow_crews_desc(String pct);

  /// No description provided for @charter_grumpy_city_name.
  ///
  /// In en, this message translates to:
  /// **'Grumpy city'**
  String get charter_grumpy_city_name;

  /// No description provided for @charter_grumpy_city_desc.
  ///
  /// In en, this message translates to:
  /// **'Each city starts {pct}% less happy.'**
  String charter_grumpy_city_desc(String pct);

  /// No description provided for @charter_no_helpers_name.
  ///
  /// In en, this message translates to:
  /// **'No helpers'**
  String get charter_no_helpers_name;

  /// No description provided for @charter_no_helpers_desc.
  ///
  /// In en, this message translates to:
  /// **'Managers give no income boost.'**
  String charter_no_helpers_desc(String pct);

  /// No description provided for @charter_short_warning_name.
  ///
  /// In en, this message translates to:
  /// **'Short warning'**
  String get charter_short_warning_name;

  /// No description provided for @charter_short_warning_desc.
  ///
  /// In en, this message translates to:
  /// **'Disaster warnings are {pct}% shorter.'**
  String charter_short_warning_desc(String pct);

  /// No description provided for @charter_costly_upkeep_name.
  ///
  /// In en, this message translates to:
  /// **'Costly upkeep'**
  String get charter_costly_upkeep_name;

  /// No description provided for @charter_costly_upkeep_desc.
  ///
  /// In en, this message translates to:
  /// **'Service upkeep costs {pct}% more.'**
  String charter_costly_upkeep_desc(String pct);

  /// No description provided for @districtMgrTitle.
  ///
  /// In en, this message translates to:
  /// **'District managers'**
  String get districtMgrTitle;

  /// No description provided for @districtMgrSeats.
  ///
  /// In en, this message translates to:
  /// **'Seats: {used} of {max}'**
  String districtMgrSeats(int used, int max);

  /// No description provided for @districtMgrEffect.
  ///
  /// In en, this message translates to:
  /// **'A seated manager makes the shops of his district earn {pct}% more and its services reach {pct}% further.'**
  String districtMgrEffect(String pct);

  /// No description provided for @districtMgrEmptySeat.
  ///
  /// In en, this message translates to:
  /// **'Empty. Tap to seat a manager.'**
  String get districtMgrEmptySeat;

  /// No description provided for @districtMgrPick.
  ///
  /// In en, this message translates to:
  /// **'Seat a manager in {district}'**
  String districtMgrPick(String district);

  /// No description provided for @districtMgrRemove.
  ///
  /// In en, this message translates to:
  /// **'Empty the seat'**
  String get districtMgrRemove;

  /// No description provided for @districtMgrFull.
  ///
  /// In en, this message translates to:
  /// **'All seats are used. Empty one first.'**
  String get districtMgrFull;

  /// No description provided for @districtMgrElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Sits in {district}'**
  String districtMgrElsewhere(String district);

  /// No description provided for @challengeDecorSpots.
  ///
  /// In en, this message translates to:
  /// **'Decor spots: {used} of {max}. Each shown piece adds {pct}% happiness.'**
  String challengeDecorSpots(int used, int max, String pct);

  /// No description provided for @challengeDecorHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a piece to show it on a spot, tap again to take it off.'**
  String get challengeDecorHint;

  /// No description provided for @challengeDecorFull.
  ///
  /// In en, this message translates to:
  /// **'All spots are used. Take one off first.'**
  String get challengeDecorFull;

  /// No description provided for @finaleRetryBonusAd.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad: retry with {n} extra preparation pick'**
  String finaleRetryBonusAd(int n);

  /// No description provided for @finaleRetryBonusReady.
  ///
  /// In en, this message translates to:
  /// **'Retry bonus ready: {n} extra preparation pick on the next try.'**
  String finaleRetryBonusReady(int n);

  /// No description provided for @offlineDoubleReward.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad: get {amount} more'**
  String offlineDoubleReward(String amount);

  /// No description provided for @mayorAch_builder_name.
  ///
  /// In en, this message translates to:
  /// **'Master Builder'**
  String get mayorAch_builder_name;

  /// No description provided for @mayorAch_builder_desc.
  ///
  /// In en, this message translates to:
  /// **'Build {target} buildings.'**
  String mayorAch_builder_desc(String target);

  /// No description provided for @mayorAch_upgrader_name.
  ///
  /// In en, this message translates to:
  /// **'Upgrader'**
  String get mayorAch_upgrader_name;

  /// No description provided for @mayorAch_upgrader_desc.
  ///
  /// In en, this message translates to:
  /// **'Upgrade buildings {target} times.'**
  String mayorAch_upgrader_desc(String target);

  /// No description provided for @mayorAch_bubbles_name.
  ///
  /// In en, this message translates to:
  /// **'Bubble Catcher'**
  String get mayorAch_bubbles_name;

  /// No description provided for @mayorAch_bubbles_desc.
  ///
  /// In en, this message translates to:
  /// **'Tap {target} coin bubbles.'**
  String mayorAch_bubbles_desc(String target);

  /// No description provided for @mayorAch_flawless_name.
  ///
  /// In en, this message translates to:
  /// **'Flawless Rescue'**
  String get mayorAch_flawless_name;

  /// No description provided for @mayorAch_flawless_desc.
  ///
  /// In en, this message translates to:
  /// **'Finish {target} disasters with 3 stars.'**
  String mayorAch_flawless_desc(String target);

  /// No description provided for @mayorAch_survivor_name.
  ///
  /// In en, this message translates to:
  /// **'Storm Veteran'**
  String get mayorAch_survivor_name;

  /// No description provided for @mayorAch_survivor_desc.
  ///
  /// In en, this message translates to:
  /// **'Get through {target} disasters.'**
  String mayorAch_survivor_desc(String target);

  /// No description provided for @mayorAch_founder_name.
  ///
  /// In en, this message translates to:
  /// **'City Founder'**
  String get mayorAch_founder_name;

  /// No description provided for @mayorAch_founder_desc.
  ///
  /// In en, this message translates to:
  /// **'Finish {target} cities.'**
  String mayorAch_founder_desc(String target);

  /// No description provided for @mayorAch_landmarks_name.
  ///
  /// In en, this message translates to:
  /// **'Landmark Lover'**
  String get mayorAch_landmarks_name;

  /// No description provided for @mayorAch_landmarks_desc.
  ///
  /// In en, this message translates to:
  /// **'Complete {target} landmarks.'**
  String mayorAch_landmarks_desc(String target);

  /// No description provided for @mayorAch_habit_name.
  ///
  /// In en, this message translates to:
  /// **'Daily Habit'**
  String get mayorAch_habit_name;

  /// No description provided for @mayorAch_habit_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach a {target}-day challenge streak.'**
  String mayorAch_habit_desc(String target);

  /// No description provided for @mayorAch_challenger_name.
  ///
  /// In en, this message translates to:
  /// **'Challenger'**
  String get mayorAch_challenger_name;

  /// No description provided for @mayorAch_challenger_desc.
  ///
  /// In en, this message translates to:
  /// **'Complete {target} daily challenges.'**
  String mayorAch_challenger_desc(String target);

  /// No description provided for @mayorAch_weekly_name.
  ///
  /// In en, this message translates to:
  /// **'Weekly Champion'**
  String get mayorAch_weekly_name;

  /// No description provided for @mayorAch_weekly_desc.
  ///
  /// In en, this message translates to:
  /// **'Complete {target} weekly challenges.'**
  String mayorAch_weekly_desc(String target);

  /// No description provided for @mayorAch_neighbours_name.
  ///
  /// In en, this message translates to:
  /// **'Good Neighbours'**
  String get mayorAch_neighbours_name;

  /// No description provided for @mayorAch_neighbours_desc.
  ///
  /// In en, this message translates to:
  /// **'Make {target} neighbour bonuses.'**
  String mayorAch_neighbours_desc(String target);

  /// No description provided for @mayorAch_reelected_name.
  ///
  /// In en, this message translates to:
  /// **'Re-elected'**
  String get mayorAch_reelected_name;

  /// No description provided for @mayorAch_reelected_desc.
  ///
  /// In en, this message translates to:
  /// **'Serve {target} terms.'**
  String mayorAch_reelected_desc(String target);

  /// No description provided for @mayorAch_happytown_name.
  ///
  /// In en, this message translates to:
  /// **'Happy Town'**
  String get mayorAch_happytown_name;

  /// No description provided for @mayorAch_happytown_desc.
  ///
  /// In en, this message translates to:
  /// **'Keep satisfaction high for {target} minutes.'**
  String mayorAch_happytown_desc(String target);

  /// No description provided for @mayorAch_crowd_name.
  ///
  /// In en, this message translates to:
  /// **'Growing Crowd'**
  String get mayorAch_crowd_name;

  /// No description provided for @mayorAch_crowd_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach a population of {target}.'**
  String mayorAch_crowd_desc(String target);

  /// No description provided for @mayorAch_stars_name.
  ///
  /// In en, this message translates to:
  /// **'Star Collector'**
  String get mayorAch_stars_name;

  /// No description provided for @mayorAch_stars_desc.
  ///
  /// In en, this message translates to:
  /// **'Earn {target} stars.'**
  String mayorAch_stars_desc(String target);

  /// No description provided for @mayorAch_council_name.
  ///
  /// In en, this message translates to:
  /// **'Council Voice'**
  String get mayorAch_council_name;

  /// No description provided for @mayorAch_council_desc.
  ///
  /// In en, this message translates to:
  /// **'Buy {target} council levels.'**
  String mayorAch_council_desc(String target);

  /// No description provided for @mayorAch_host_name.
  ///
  /// In en, this message translates to:
  /// **'Host With Style'**
  String get mayorAch_host_name;

  /// No description provided for @mayorAch_host_desc.
  ///
  /// In en, this message translates to:
  /// **'Serve {target} VIP guests.'**
  String mayorAch_host_desc(String target);

  /// No description provided for @mayorAch_goldrush_name.
  ///
  /// In en, this message translates to:
  /// **'Gold Rush'**
  String get mayorAch_goldrush_name;

  /// No description provided for @mayorAch_goldrush_desc.
  ///
  /// In en, this message translates to:
  /// **'Collect {target} golden bubbles.'**
  String mayorAch_goldrush_desc(String target);

  /// No description provided for @mayorAch_combo_name.
  ///
  /// In en, this message translates to:
  /// **'Combo Master'**
  String get mayorAch_combo_name;

  /// No description provided for @mayorAch_combo_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach a combo of {target}.'**
  String mayorAch_combo_desc(String target);

  /// No description provided for @mayorAch_dedicated_name.
  ///
  /// In en, this message translates to:
  /// **'Dedicated Mayor'**
  String get mayorAch_dedicated_name;

  /// No description provided for @mayorAch_dedicated_desc.
  ///
  /// In en, this message translates to:
  /// **'Play for {target} minutes.'**
  String mayorAch_dedicated_desc(String target);

  /// No description provided for @mayorAch_regular_name.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get mayorAch_regular_name;

  /// No description provided for @mayorAch_regular_desc.
  ///
  /// In en, this message translates to:
  /// **'Play on {target} different days.'**
  String mayorAch_regular_desc(String target);

  /// No description provided for @mayorAch_neverMiss_name.
  ///
  /// In en, this message translates to:
  /// **'Never Miss a Day'**
  String get mayorAch_neverMiss_name;

  /// No description provided for @mayorAch_neverMiss_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach a {target}-day calendar streak.'**
  String mayorAch_neverMiss_desc(String target);

  /// No description provided for @mayorAch_keeper_name.
  ///
  /// In en, this message translates to:
  /// **'Calendar Keeper'**
  String get mayorAch_keeper_name;

  /// No description provided for @mayorAch_keeper_desc.
  ///
  /// In en, this message translates to:
  /// **'Claim {target} calendar days.'**
  String mayorAch_keeper_desc(String target);

  /// No description provided for @mayorAch_welcome_name.
  ///
  /// In en, this message translates to:
  /// **'Welcome Committee'**
  String get mayorAch_welcome_name;

  /// No description provided for @mayorAch_welcome_desc.
  ///
  /// In en, this message translates to:
  /// **'Greet {target} city visitors.'**
  String mayorAch_welcome_desc(String target);

  /// No description provided for @mayorAch_solver_name.
  ///
  /// In en, this message translates to:
  /// **'Problem Solver'**
  String get mayorAch_solver_name;

  /// No description provided for @mayorAch_solver_desc.
  ///
  /// In en, this message translates to:
  /// **'Solve {target} city problems.'**
  String mayorAch_solver_desc(String target);

  /// No description provided for @mayorAch_districts_name.
  ///
  /// In en, this message translates to:
  /// **'District Chief'**
  String get mayorAch_districts_name;

  /// No description provided for @mayorAch_districts_desc.
  ///
  /// In en, this message translates to:
  /// **'Open {target} districts.'**
  String mayorAch_districts_desc(String target);

  /// No description provided for @mayorAch_decorator_name.
  ///
  /// In en, this message translates to:
  /// **'Decorator'**
  String get mayorAch_decorator_name;

  /// No description provided for @mayorAch_decorator_desc.
  ///
  /// In en, this message translates to:
  /// **'Show {target} decor pieces.'**
  String mayorAch_decorator_desc(String target);

  /// No description provided for @mayorAch_beloved_name.
  ///
  /// In en, this message translates to:
  /// **'Beloved Mayor'**
  String get mayorAch_beloved_name;

  /// No description provided for @mayorAch_beloved_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach {target} points of satisfaction.'**
  String mayorAch_beloved_desc(String target);

  /// No description provided for @mayorAch_homes_name.
  ///
  /// In en, this message translates to:
  /// **'Home Sweet Home'**
  String get mayorAch_homes_name;

  /// No description provided for @mayorAch_homes_desc.
  ///
  /// In en, this message translates to:
  /// **'Finish {target} house levels.'**
  String mayorAch_homes_desc(String target);

  /// No description provided for @mayorAch_money_name.
  ///
  /// In en, this message translates to:
  /// **'Money Machine'**
  String get mayorAch_money_name;

  /// No description provided for @mayorAch_money_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach {target} digits of income per second.'**
  String mayorAch_money_desc(String target);

  /// No description provided for @mayorAch_stone_name.
  ///
  /// In en, this message translates to:
  /// **'Stone by Stone'**
  String get mayorAch_stone_name;

  /// No description provided for @mayorAch_stone_desc.
  ///
  /// In en, this message translates to:
  /// **'Finish {target} landmark stages.'**
  String mayorAch_stone_desc(String target);

  /// No description provided for @mayorAch_responder_name.
  ///
  /// In en, this message translates to:
  /// **'First Responder'**
  String get mayorAch_responder_name;

  /// No description provided for @mayorAch_responder_desc.
  ///
  /// In en, this message translates to:
  /// **'Call emergency help {target} times.'**
  String mayorAch_responder_desc(String target);

  /// No description provided for @mayorRank_newcomer.
  ///
  /// In en, this message translates to:
  /// **'Newcomer'**
  String get mayorRank_newcomer;

  /// No description provided for @mayorRank_volunteer.
  ///
  /// In en, this message translates to:
  /// **'Volunteer'**
  String get mayorRank_volunteer;

  /// No description provided for @mayorRank_clerk.
  ///
  /// In en, this message translates to:
  /// **'Town Clerk'**
  String get mayorRank_clerk;

  /// No description provided for @mayorRank_councillor.
  ///
  /// In en, this message translates to:
  /// **'Councillor'**
  String get mayorRank_councillor;

  /// No description provided for @mayorRank_planner.
  ///
  /// In en, this message translates to:
  /// **'City Planner'**
  String get mayorRank_planner;

  /// No description provided for @mayorRank_builder.
  ///
  /// In en, this message translates to:
  /// **'Chief Builder'**
  String get mayorRank_builder;

  /// No description provided for @mayorRank_steward.
  ///
  /// In en, this message translates to:
  /// **'Steward'**
  String get mayorRank_steward;

  /// No description provided for @mayorRank_treasurer.
  ///
  /// In en, this message translates to:
  /// **'Treasurer'**
  String get mayorRank_treasurer;

  /// No description provided for @mayorRank_deputy.
  ///
  /// In en, this message translates to:
  /// **'Deputy Mayor'**
  String get mayorRank_deputy;

  /// No description provided for @mayorRank_mayor.
  ///
  /// In en, this message translates to:
  /// **'Mayor'**
  String get mayorRank_mayor;

  /// No description provided for @mayorRank_seniormayor.
  ///
  /// In en, this message translates to:
  /// **'Senior Mayor'**
  String get mayorRank_seniormayor;

  /// No description provided for @mayorRank_governor.
  ///
  /// In en, this message translates to:
  /// **'Governor'**
  String get mayorRank_governor;

  /// No description provided for @mayorRank_grandmayor.
  ///
  /// In en, this message translates to:
  /// **'Grand Mayor'**
  String get mayorRank_grandmayor;

  /// No description provided for @mayorRank_legend.
  ///
  /// In en, this message translates to:
  /// **'Living Legend'**
  String get mayorRank_legend;

  /// No description provided for @visitor_inspector_name.
  ///
  /// In en, this message translates to:
  /// **'Inspector'**
  String get visitor_inspector_name;

  /// No description provided for @visitor_inspector_text.
  ///
  /// In en, this message translates to:
  /// **'A city inspector admires your streets and offers a reward.'**
  String get visitor_inspector_text;

  /// No description provided for @visitor_tourists_name.
  ///
  /// In en, this message translates to:
  /// **'Tourist Group'**
  String get visitor_tourists_name;

  /// No description provided for @visitor_tourists_text.
  ///
  /// In en, this message translates to:
  /// **'A bus of tourists wants to spend money in your town.'**
  String get visitor_tourists_text;

  /// No description provided for @visitor_foodtruck_name.
  ///
  /// In en, this message translates to:
  /// **'Food Truck'**
  String get visitor_foodtruck_name;

  /// No description provided for @visitor_foodtruck_text.
  ///
  /// In en, this message translates to:
  /// **'A food truck parks by the square and the smell fills the air.'**
  String get visitor_foodtruck_text;

  /// No description provided for @visitor_schooltrip_name.
  ///
  /// In en, this message translates to:
  /// **'School Trip'**
  String get visitor_schooltrip_name;

  /// No description provided for @visitor_schooltrip_text.
  ///
  /// In en, this message translates to:
  /// **'A class of cheerful children visits the town hall.'**
  String get visitor_schooltrip_text;

  /// No description provided for @visitor_band_name.
  ///
  /// In en, this message translates to:
  /// **'Street Band'**
  String get visitor_band_name;

  /// No description provided for @visitor_band_text.
  ///
  /// In en, this message translates to:
  /// **'A street band starts playing and the whole town hums along.'**
  String get visitor_band_text;

  /// No description provided for @visitor_filmcrew_name.
  ///
  /// In en, this message translates to:
  /// **'Film Crew'**
  String get visitor_filmcrew_name;

  /// No description provided for @visitor_filmcrew_text.
  ///
  /// In en, this message translates to:
  /// **'A film crew wants your town as their set.'**
  String get visitor_filmcrew_text;

  /// No description provided for @visitor_gardenclub_name.
  ///
  /// In en, this message translates to:
  /// **'Garden Club'**
  String get visitor_gardenclub_name;

  /// No description provided for @visitor_gardenclub_text.
  ///
  /// In en, this message translates to:
  /// **'The garden club offers to plant flowers along the road.'**
  String get visitor_gardenclub_text;

  /// No description provided for @visitor_cyclists_name.
  ///
  /// In en, this message translates to:
  /// **'Cycling Tour'**
  String get visitor_cyclists_name;

  /// No description provided for @visitor_cyclists_text.
  ///
  /// In en, this message translates to:
  /// **'A cycling tour rolls in and needs a place to rest.'**
  String get visitor_cyclists_text;

  /// No description provided for @visitor_balloons_name.
  ///
  /// In en, this message translates to:
  /// **'Balloon Seller'**
  String get visitor_balloons_name;

  /// No description provided for @visitor_balloons_text.
  ///
  /// In en, this message translates to:
  /// **'A balloon seller fills the square with colour.'**
  String get visitor_balloons_text;

  /// No description provided for @mayorTierBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get mayorTierBronze;

  /// No description provided for @mayorTierSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get mayorTierSilver;

  /// No description provided for @mayorTierGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get mayorTierGold;

  /// No description provided for @mayorAchTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get mayorAchTitle;

  /// No description provided for @mayorRankTitle.
  ///
  /// In en, this message translates to:
  /// **'Mayor rank'**
  String get mayorRankTitle;

  /// No description provided for @mayorRankUp.
  ///
  /// In en, this message translates to:
  /// **'New rank: {rank}'**
  String mayorRankUp(String rank);

  /// No description provided for @mayorRankPoints.
  ///
  /// In en, this message translates to:
  /// **'{points} rank points'**
  String mayorRankPoints(int points);

  /// No description provided for @mayorPerkIncome.
  ///
  /// In en, this message translates to:
  /// **'Permanent income bonus: {mult}'**
  String mayorPerkIncome(String mult);

  /// No description provided for @mayorPerkSlot.
  ///
  /// In en, this message translates to:
  /// **'Extra daily challenge slot'**
  String get mayorPerkSlot;

  /// No description provided for @mayorPerkOffline.
  ///
  /// In en, this message translates to:
  /// **'Longer time away earns income: +{hours} h'**
  String mayorPerkOffline(String hours);

  /// No description provided for @mayorAchClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get mayorAchClaim;

  /// No description provided for @mayorAchDouble.
  ///
  /// In en, this message translates to:
  /// **'Double with an ad'**
  String get mayorAchDouble;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Mayor\'s calendar'**
  String get calendarTitle;

  /// No description provided for @calendarDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String calendarDay(int day);

  /// No description provided for @calendarClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim today\'s gift'**
  String get calendarClaim;

  /// No description provided for @calendarClaimed.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow'**
  String get calendarClaimed;

  /// No description provided for @calendarStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak: {streak} days'**
  String calendarStreak(int streak);

  /// No description provided for @calendarFreeze.
  ///
  /// In en, this message translates to:
  /// **'Freeze saved: {count}'**
  String calendarFreeze(int count);

  /// No description provided for @calendarFreezeUsed.
  ///
  /// In en, this message translates to:
  /// **'A freeze kept your streak safe.'**
  String get calendarFreezeUsed;

  /// No description provided for @calendarDropped.
  ///
  /// In en, this message translates to:
  /// **'Your streak dropped a step.'**
  String get calendarDropped;

  /// No description provided for @calendarRepairAd.
  ///
  /// In en, this message translates to:
  /// **'Save my streak with an ad'**
  String get calendarRepairAd;

  /// No description provided for @calendarDouble.
  ///
  /// In en, this message translates to:
  /// **'Double today\'s gift with an ad'**
  String get calendarDouble;

  /// No description provided for @calendarChest.
  ///
  /// In en, this message translates to:
  /// **'Track chest: day {day}'**
  String calendarChest(int day);

  /// No description provided for @calendarTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'28-day track'**
  String get calendarTrackTitle;

  /// No description provided for @visitorChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a reward'**
  String get visitorChoose;

  /// No description provided for @visitorOptCoins.
  ///
  /// In en, this message translates to:
  /// **'Take {minutes} minutes of income now'**
  String visitorOptCoins(int minutes);

  /// No description provided for @visitorOptBoost.
  ///
  /// In en, this message translates to:
  /// **'Income x{mult} for {minutes} minutes'**
  String visitorOptBoost(String mult, int minutes);

  /// No description provided for @visitorOptSatisfaction.
  ///
  /// In en, this message translates to:
  /// **'City happiness +{points}'**
  String visitorOptSatisfaction(int points);

  /// No description provided for @visitorOptGems.
  ///
  /// In en, this message translates to:
  /// **'{gems} gems'**
  String visitorOptGems(int gems);

  /// No description provided for @visitorOptStars.
  ///
  /// In en, this message translates to:
  /// **'{stars} council star'**
  String visitorOptStars(int stars);

  /// No description provided for @visitorDouble.
  ///
  /// In en, this message translates to:
  /// **'Double with an ad'**
  String get visitorDouble;

  /// No description provided for @visitorLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get visitorLater;

  /// No description provided for @visitorLeft.
  ///
  /// In en, this message translates to:
  /// **'The visitor moved on.'**
  String get visitorLeft;

  /// No description provided for @hubTabDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get hubTabDaily;

  /// No description provided for @hubTabRank.
  ///
  /// In en, this message translates to:
  /// **'Rank'**
  String get hubTabRank;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: day {day}'**
  String calendarTomorrow(int day);

  /// No description provided for @calendarStreakBest.
  ///
  /// In en, this message translates to:
  /// **'Best streak: {streak}'**
  String calendarStreakBest(int streak);

  /// No description provided for @calendarMissedDays.
  ///
  /// In en, this message translates to:
  /// **'Days missed: {count}'**
  String calendarMissedDays(int count);

  /// No description provided for @calendarMissedCovered.
  ///
  /// In en, this message translates to:
  /// **'A saved freeze covers it. Your streak is safe.'**
  String get calendarMissedCovered;

  /// No description provided for @calendarStreakAfter.
  ///
  /// In en, this message translates to:
  /// **'Streak after claiming: {streak}'**
  String calendarStreakAfter(int streak);

  /// No description provided for @calendarRepairHint.
  ///
  /// In en, this message translates to:
  /// **'An ad can forgive the missed days. Once every 7 days.'**
  String get calendarRepairHint;

  /// No description provided for @calendarRepairDone.
  ///
  /// In en, this message translates to:
  /// **'Missed days forgiven. Streak saved!'**
  String get calendarRepairDone;

  /// No description provided for @calendarRepairWait.
  ///
  /// In en, this message translates to:
  /// **'Repair is ready again in {days} d'**
  String calendarRepairWait(int days);

  /// No description provided for @calendarChestOpened.
  ///
  /// In en, this message translates to:
  /// **'Track chest opened!'**
  String get calendarChestOpened;

  /// No description provided for @calendarFixedNote.
  ///
  /// In en, this message translates to:
  /// **'A fixed schedule: the same every week, nothing random.'**
  String get calendarFixedNote;

  /// No description provided for @calendarDayLabel.
  ///
  /// In en, this message translates to:
  /// **'{day}'**
  String calendarDayLabel(int day);

  /// No description provided for @retMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min of income'**
  String retMinutes(int minutes);

  /// No description provided for @retGotCoins.
  ///
  /// In en, this message translates to:
  /// **'+{amount} coins'**
  String retGotCoins(String amount);

  /// No description provided for @retGotGems.
  ///
  /// In en, this message translates to:
  /// **'+{gems} gems'**
  String retGotGems(int gems);

  /// No description provided for @retGotStars.
  ///
  /// In en, this message translates to:
  /// **'+{stars} star'**
  String retGotStars(int stars);

  /// No description provided for @mayorRankNext.
  ///
  /// In en, this message translates to:
  /// **'Next rank: {rank}'**
  String mayorRankNext(String rank);

  /// No description provided for @mayorRankMax.
  ///
  /// In en, this message translates to:
  /// **'Top rank reached!'**
  String get mayorRankMax;

  /// No description provided for @mayorRankPointsLeft.
  ///
  /// In en, this message translates to:
  /// **'{points} points to go'**
  String mayorRankPointsLeft(int points);

  /// No description provided for @mayorPerksTitle.
  ///
  /// In en, this message translates to:
  /// **'Rank perks'**
  String get mayorPerksTitle;

  /// No description provided for @mayorPerkNone.
  ///
  /// In en, this message translates to:
  /// **'No perks yet. Claim medals to rise.'**
  String get mayorPerkNone;

  /// No description provided for @mayorAchDone.
  ///
  /// In en, this message translates to:
  /// **'All medals earned'**
  String get mayorAchDone;

  /// No description provided for @mayorClaimAll.
  ///
  /// In en, this message translates to:
  /// **'Claim all'**
  String get mayorClaimAll;

  /// No description provided for @mayorMedalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Medals'**
  String get mayorMedalsTitle;

  /// No description provided for @visitorTitle.
  ///
  /// In en, this message translates to:
  /// **'A visitor is here'**
  String get visitorTitle;

  /// No description provided for @visitorStay.
  ///
  /// In en, this message translates to:
  /// **'Leaves in {seconds} s'**
  String visitorStay(int seconds);

  /// No description provided for @visitorChip.
  ///
  /// In en, this message translates to:
  /// **'Visitor: {name}'**
  String visitorChip(String name);

  /// No description provided for @visitorSecs.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String visitorSecs(int seconds);

  /// No description provided for @visitorThanks.
  ///
  /// In en, this message translates to:
  /// **'The visitor thanks you!'**
  String get visitorThanks;

  /// No description provided for @calendarClockBack.
  ///
  /// In en, this message translates to:
  /// **'Your phone clock is behind. The calendar waits until the date catches up.'**
  String get calendarClockBack;

  /// No description provided for @shopWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get shopWatch;

  /// No description provided for @shopToastCoins.
  ///
  /// In en, this message translates to:
  /// **'+{amount} coins!'**
  String shopToastCoins(String amount);

  /// No description provided for @shopToastGems.
  ///
  /// In en, this message translates to:
  /// **'+{n} gems!'**
  String shopToastGems(int n);

  /// No description provided for @shopToastDaily.
  ///
  /// In en, this message translates to:
  /// **'+{coins} coins & +{gems} gems!'**
  String shopToastDaily(String coins, int gems);

  /// No description provided for @shopWheelBoost.
  ///
  /// In en, this message translates to:
  /// **'Double income (5m)!'**
  String get shopWheelBoost;

  /// No description provided for @shopDayLabel.
  ///
  /// In en, this message translates to:
  /// **'D{n}'**
  String shopDayLabel(int n);

  /// No description provided for @buildFreeUpgradeDone.
  ///
  /// In en, this message translates to:
  /// **'All buildings upgraded!'**
  String get buildFreeUpgradeDone;

  /// No description provided for @buildFreeUpgradeCounted.
  ///
  /// In en, this message translates to:
  /// **'Watch counted'**
  String get buildFreeUpgradeCounted;

  /// No description provided for @momentDistrictTitle.
  ///
  /// In en, this message translates to:
  /// **'New district!'**
  String get momentDistrictTitle;

  /// No description provided for @momentDistrictBody.
  ///
  /// In en, this message translates to:
  /// **'More room to build and grow.'**
  String get momentDistrictBody;

  /// No description provided for @momentLandmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Landmark complete!'**
  String get momentLandmarkTitle;

  /// No description provided for @momentLandmarkBody.
  ///
  /// In en, this message translates to:
  /// **'Your city has something to be proud of.'**
  String get momentLandmarkBody;

  /// No description provided for @momentRankTitle.
  ///
  /// In en, this message translates to:
  /// **'New rank!'**
  String get momentRankTitle;

  /// No description provided for @momentRankBody.
  ///
  /// In en, this message translates to:
  /// **'Your medals made you a bigger mayor.'**
  String get momentRankBody;

  /// No description provided for @tapToContinue.
  ///
  /// In en, this message translates to:
  /// **'Tap to continue'**
  String get tapToContinue;

  /// No description provided for @termSumTitle.
  ///
  /// In en, this message translates to:
  /// **'Your term in numbers'**
  String get termSumTitle;

  /// No description provided for @termSumTime.
  ///
  /// In en, this message translates to:
  /// **'Time played'**
  String get termSumTime;

  /// No description provided for @termSumCities.
  ///
  /// In en, this message translates to:
  /// **'Cities finished'**
  String get termSumCities;

  /// No description provided for @termSumStars.
  ///
  /// In en, this message translates to:
  /// **'Stars earned'**
  String get termSumStars;

  /// No description provided for @termSumResidents.
  ///
  /// In en, this message translates to:
  /// **'Most residents'**
  String get termSumResidents;

  /// No description provided for @termSumRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests answered'**
  String get termSumRequests;

  /// No description provided for @termSumStorms.
  ///
  /// In en, this message translates to:
  /// **'Storms weathered'**
  String get termSumStorms;

  /// No description provided for @termDurationHm.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String termDurationHm(int h, int m);

  /// No description provided for @termDurationM.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String termDurationM(int m);

  /// No description provided for @termNextCity.
  ///
  /// In en, this message translates to:
  /// **'Next term starts in {name}'**
  String termNextCity(String name);

  /// No description provided for @termNextHint.
  ///
  /// In en, this message translates to:
  /// **'A fresh start, with your council, stars and a lasting income bonus.'**
  String get termNextHint;

  /// No description provided for @adNotReadyToast.
  ///
  /// In en, this message translates to:
  /// **'That ad is not ready yet. Nothing was lost, try again in a moment.'**
  String get adNotReadyToast;

  /// No description provided for @offlineGateHint.
  ///
  /// In en, this message translates to:
  /// **'The game needs the internet to run. Check Wi-Fi or mobile data, then tap Retry.'**
  String get offlineGateHint;

  /// No description provided for @offlineGateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get offlineGateChecking;

  /// No description provided for @offlineGateStill.
  ///
  /// In en, this message translates to:
  /// **'Still no connection. We will keep trying.'**
  String get offlineGateStill;

  /// No description provided for @loadingFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while loading. Please close the game and open it again.'**
  String get loadingFailed;

  /// No description provided for @termCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Term complete!'**
  String get termCompleteTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
