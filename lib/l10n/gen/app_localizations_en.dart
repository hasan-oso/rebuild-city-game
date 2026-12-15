// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Rebuild City';

  @override
  String get hapticsLabel => 'Vibration';

  @override
  String adBreakHeadline(String amount) {
    return 'Bonus break: $amount coins';
  }

  @override
  String adBreakStarts(int n) {
    return 'A short ad starts in $n s';
  }

  @override
  String get adBreakSkip => 'Skip';

  @override
  String adBreakCelebrate(String amount) {
    return '$amount';
  }

  @override
  String durHours(int n) {
    return '${n}h';
  }

  @override
  String durMinutes(int n) {
    return '${n}m';
  }

  @override
  String durSeconds(int n) {
    return '${n}s';
  }

  @override
  String durJoin(String a, String b) {
    return '$a $b';
  }

  @override
  String get adCoinsLabel => 'Free coins';

  @override
  String adCoinsAmount(String amount) {
    return '+$amount';
  }

  @override
  String adCoinsTooltip(String amount) {
    return 'Watch a short ad for $amount free coins';
  }

  @override
  String get adCoinsLoading => 'Ad loading...';

  @override
  String get cameraHint => 'Drag to look around, pinch to zoom';

  @override
  String get buildingBakery => 'Bakery';

  @override
  String get buildingMarket => 'Market';

  @override
  String get buildingWell => 'Well';

  @override
  String get buildingSchool => 'School';

  @override
  String get buildingHospital => 'Hospital';

  @override
  String stageLabel(int n, int total) {
    return 'Stage $n/$total';
  }

  @override
  String levelLabel(int level, int cap) {
    return 'Lv $level/$cap';
  }

  @override
  String levelShort(int level) {
    return 'Lv $level';
  }

  @override
  String lockedStage(int n) {
    return 'Stage $n';
  }

  @override
  String get buildButton => 'Build';

  @override
  String get upgradeButton => 'Upgrade';

  @override
  String get maxLevel => 'Max level';

  @override
  String get buyOne => '×1';

  @override
  String get buyTen => '×10';

  @override
  String get buyMax => 'Max';

  @override
  String incomePerCoin(String amount) {
    return '+$amount per coin';
  }

  @override
  String get tapToBuild => 'Tap Build to rebuild your first building!';

  @override
  String get guideBuild => 'Build a house: tap an empty plot';

  @override
  String get guidePark => 'Put a park right next to your house';

  @override
  String get guideRequest => 'A neighbour needs you: tap the !';

  @override
  String get guideFire => 'Fire! Tap the flame to send your crew';

  @override
  String get guideGoal => 'Claim your first goal at the top';

  @override
  String get guideSkip => 'Skip';

  @override
  String get tapToCollect =>
      'Tap a money bubble above a building to collect it';

  @override
  String lockedHint(int n) {
    return 'Unlocks in stage $n';
  }

  @override
  String lowMoneyNeed(String amount) {
    return 'You need $amount more';
  }

  @override
  String lowMoneyWatch(String amount) {
    return 'Watch an ad to get $amount';
  }

  @override
  String get halfPriceUpgrade => 'Upgrade at half price - watch an ad';

  @override
  String get halfPriceTooltip => 'Watch an ad and this upgrade costs half';

  @override
  String get manager => 'City Manager';

  @override
  String get managerHired => 'Hired';

  @override
  String get maxed => 'Max';

  @override
  String questUpgrade(String building, int level) {
    return 'Upgrade $building to level $level';
  }

  @override
  String questBuild(String building) {
    return 'Build the $building';
  }

  @override
  String questCollect(int count) {
    return 'Collect coins: $count';
  }

  @override
  String questVip(int count) {
    return 'Serve VIP customers: $count';
  }

  @override
  String questTotal(String amount) {
    return 'Earn $amount coins in total';
  }

  @override
  String questFinal(int cap) {
    return 'Upgrade every building to level $cap';
  }

  @override
  String get questFinalTop => 'Upgrade every building to its top level';

  @override
  String get questFinalLocked => 'Final task: finish the other tasks first';

  @override
  String get questsAllDone => 'All tasks complete';

  @override
  String get claim => 'Claim';

  @override
  String claimAmount(String amount) {
    return 'Claim $amount';
  }

  @override
  String get adBadge => 'AD';

  @override
  String adDouble(String mult) {
    return '×$mult';
  }

  @override
  String get adTriple => '×3';

  @override
  String boostTooltip(String mult, String minutes) {
    return 'Watch an ad for ×$mult income for $minutes minutes';
  }

  @override
  String get questAdTooltip => 'Watch an ad to double this reward';

  @override
  String get goldAdTooltip => 'Watch an ad to triple this gold coin';

  @override
  String goldBonus(String amount) {
    return 'Gold coin! +$amount';
  }

  @override
  String vipBonus(String amount) {
    return 'VIP served! +$amount';
  }

  @override
  String get vipHint => 'VIP customer! Tap to serve them';

  @override
  String comboLabel(int n) {
    return 'Combo ×$n';
  }

  @override
  String get dailyTitle => 'Daily reward';

  @override
  String dailyDay(int n) {
    return 'Day $n';
  }

  @override
  String get dailyClaim => 'Claim';

  @override
  String get dailyTomorrow => 'Come back tomorrow for a bigger reward!';

  @override
  String get dailyClaimedToday =>
      'You already collected today\'s reward. Come back tomorrow for a bigger one!';

  @override
  String get dailyFirstTomorrow =>
      'Your first daily gift arrives tomorrow. Come back then!';

  @override
  String get dailyButtonTooltip => 'Daily reward';

  @override
  String get offlineTitle => 'Welcome back!';

  @override
  String offlineBody(String amount, String duration) {
    return 'Your city earned $amount while you were away ($duration).';
  }

  @override
  String get offlineCollect => 'Great!';

  @override
  String get offlineDouble => 'Double it';

  @override
  String get promptTitle => 'Quick bonus?';

  @override
  String get promptBody =>
      'Watch a short ad to get double income for 5 minutes.';

  @override
  String get promptWatch => 'Watch ad';

  @override
  String get promptNo => 'No thanks';

  @override
  String stageCompleteTitle(int n) {
    return 'Stage $n complete!';
  }

  @override
  String stageCompleteBody(int cap) {
    return 'Your city is growing! Buildings can now reach level $cap.';
  }

  @override
  String stageNewBuilding(String building) {
    return 'New building unlocked: $building';
  }

  @override
  String get stageContinue => 'Continue';

  @override
  String get gameCompleteTitle => 'City rebuilt!';

  @override
  String get gameCompleteBody =>
      'You rebuilt the whole city. More stages are coming soon!';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageAuto => 'Automatic';

  @override
  String get languageNameEn => 'English';

  @override
  String get languageNameAr => 'العربية';

  @override
  String get languageNameTr => 'Türkçe';

  @override
  String get sound => 'Sound';

  @override
  String get music => 'Music';

  @override
  String get privacyOptions => 'Privacy options';

  @override
  String get shareButtonTooltip => 'Share your city';

  @override
  String shareText(String appName) {
    return 'Look at the city I rebuilt in $appName!';
  }

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get close => 'Close';

  @override
  String get ok => 'OK';

  @override
  String get loading => 'Loading…';

  @override
  String get automationTooltip => 'Accountants and managers';

  @override
  String get boostWord => 'income';

  @override
  String get buildingLibrary => 'Library';

  @override
  String get buildingBank => 'Bank';

  @override
  String get buildingHotel => 'Hotel';

  @override
  String get buildingMall => 'Mall';

  @override
  String get buildingFactory => 'Factory';

  @override
  String get buildingStadium => 'Stadium';

  @override
  String get buildingTower => 'Office Tower';

  @override
  String get stageName1 => 'Village';

  @override
  String get stageName2 => 'Town';

  @override
  String get stageName3 => 'City';

  @override
  String get nextStage => 'Next stage';

  @override
  String stageCompleteNext(String name) {
    return 'Next map: $name';
  }

  @override
  String upgradeLevelLabel(String name, int level, int max) {
    return '$name $level/$max';
  }

  @override
  String questGold(int count) {
    return 'Collect gold coins: $count';
  }

  @override
  String questCombo(int count) {
    return 'Reach combo ×$count';
  }

  @override
  String incomePerSec(String amount) {
    return '$amount/s';
  }

  @override
  String get storyT_intro => 'After the Flood';

  @override
  String get story_intro_1 =>
      'A great flood swept through the valley of Sunrise Hollow. When the water left, it took almost everything with it.';

  @override
  String get story_intro_2 =>
      'That\'s you. Elder Salem is waiting at the muddy gate, straw hat on, kettle ready, and a lot of free advice.';

  @override
  String get storyT_intro_later => 'Before You Came';

  @override
  String get story_intro_later_1 =>
      'When the water left, only mud, a few bricks and one stubborn old farmer remained. That farmer was me.';

  @override
  String get story_intro_later_2 =>
      'I\'ve farmed this valley for sixty years. Today it gets a fresh start, and so do you, Mayor.';

  @override
  String get storySkip => 'Skip';

  @override
  String sheetGives(String amount) {
    return '+$amount/s';
  }

  @override
  String sheetAffordableIn(String time) {
    return 'Affordable in $time';
  }

  @override
  String get storyT_s1_start => 'Welcome, Mayor';

  @override
  String get story_s1_start_1 =>
      'The bakery is on the house. Tap its bubble to collect coins, then spend them to build it up. Hungry folk pay well!';

  @override
  String get storyT_s1_market => 'A Real Market';

  @override
  String get story_s1_market_1 =>
      'A market! Now we can trade, gossip and complain about the weather. Everything a proper village needs.';

  @override
  String get storyT_first_gold => 'Something Shiny';

  @override
  String get story_first_gold_1 =>
      'A gold bubble! It\'s shy and fades fast, so tap it quickly. Gold coins are worth far more than plain ones.';

  @override
  String get storyT_first_auto => 'Helping Hands';

  @override
  String get story_first_auto_1 =>
      'At last, some help! Helpers collect your coins on their own, but only the plain ones.';

  @override
  String get story_first_auto_2 =>
      'Combos, gold and VIPs still need your finger. Think of it as a small, very rewarding workout.';

  @override
  String get storyT_s1_oven => 'A Warm Oven';

  @override
  String get story_s1_oven_1 =>
      'Look at that bakery! New oven, new roof, new smell. Even the birds are queuing up outside.';

  @override
  String get storyT_s1_q3 => 'Good Start, Mayor';

  @override
  String get story_s1_q3_1 =>
      'Three jobs done and nobody has run away yet. That\'s better than our last mayor. He was a goat.';

  @override
  String get story_s1_q3_2 =>
      'Keep going. Folks here never forget kindness, and a full belly makes a loyal friend.';

  @override
  String get storyT_first_vip => 'A Very Important Guest';

  @override
  String get story_first_vip_1 =>
      'A VIP is strolling by in very fancy shoes! Tap them for a big tip before they wander off.';

  @override
  String get storyT_combo_4 => 'On a Roll';

  @override
  String get story_combo_4_1 =>
      'Combo ×4! Tap bubbles quickly, one after another, and the bonus keeps growing. Your fingers are fast!';

  @override
  String get storyT_s1_well => 'Clean Water';

  @override
  String get story_s1_well_1 =>
      'The well works! Cold, clear water. Nothing makes a village smile like not drinking from puddles.';

  @override
  String get story_s1_well_2 =>
      'Bread and water, Mayor. We\'re officially a village again. Let\'s keep building.';

  @override
  String get storyT_s1_ready => 'The River Calls';

  @override
  String get story_s1_ready_1 =>
      'Look at Sunrise Hollow now! Smoke from the chimneys, laughter in the lanes. That\'s your doing, Mayor.';

  @override
  String get story_s1_ready_2 =>
      'Lately the river has been whispering. Downstream, the town of Riverbend has nobody to lead it.';

  @override
  String get story_s1_ready_3 =>
      'I\'m too old to move, but you aren\'t. Go when you\'re ready. We\'ll keep your chair warm.';

  @override
  String get storyT_s2_start => 'Welcome to Riverbend';

  @override
  String get story_s2_start_1 =>
      'Hello, Mayor! I\'m Lina, the teacher. Well, the only teacher. Also the janitor and the bell.';

  @override
  String get story_s2_start_2 =>
      'Riverbend lost its school first, so we start there. Build it up and this town will learn fast.';

  @override
  String get storyT_s2_hospital => 'Clinic Open';

  @override
  String get story_s2_hospital_1 =>
      'A hospital! Now a scraped knee gets a plaster, not a lecture. Well, a short lecture. I\'m still a teacher.';

  @override
  String get storyT_s2_school => 'A Taller School';

  @override
  String get story_s2_school_1 =>
      'The school has a second floor! Children run up the stairs, teachers run after them. It is lovely.';

  @override
  String get storyT_s2_library => 'The Library';

  @override
  String get story_s2_library_1 =>
      'Books! Hundreds of them, and all dry. Please don\'t tell the river I said that.';

  @override
  String get story_s2_library_2 =>
      'Knowledge is the safest savings, Mayor. It never loses value, and it only costs a little silence.';

  @override
  String get storyT_s2_q6 => 'Top Marks';

  @override
  String get story_s2_q6_1 =>
      'Six jobs done! The whole class gives you top marks. Try not to let it go to your head.';

  @override
  String get story_s2_q6_2 =>
      'Riverbend believes in you, Mayor. Even the quiet ones at the back.';

  @override
  String get storyT_s2_bank => 'The Bank';

  @override
  String get story_s2_bank_1 =>
      'The bank is open! Put a little aside every day. Small coins grow quietly, like patient trees.';

  @override
  String get storyT_s2_ready => 'A Railway Rumour';

  @override
  String get story_s2_ready_1 =>
      'Mayor, a traveller brought news: engineers are laying a railway all the way to the coast.';

  @override
  String get story_s2_ready_2 =>
      'Where the rails end, a great city is waiting to be built. Sea air, tall towers, endless work.';

  @override
  String get story_s2_ready_3 =>
      'Riverbend will always be home. But I think the city needs you now. Go, and write to me!';

  @override
  String get storyT_s3_start => 'Welcome to Omranha';

  @override
  String get story_s3_start_1 =>
      'Mayor! Omar, chief engineer. Mind the hat, mind the dust, and please mind the cranes.';

  @override
  String get story_s3_start_2 =>
      'The rails brought us here. Now we build a city from the ground up. Start with a hotel, visitors need beds!';

  @override
  String get storyT_s3_mall => 'Shops and Lights';

  @override
  String get story_s3_mall_1 =>
      'A mall! Shops, lights and a fountain nobody asked for. Everybody loves the fountain.';

  @override
  String get storyT_s3_factory => 'The Factory';

  @override
  String get story_s3_factory_1 =>
      'The factory hums! Honest work, honest wages, and a whistle that tells everyone when lunch is.';

  @override
  String get storyT_s3_stadium => 'Game Day';

  @override
  String get story_s3_stadium_1 =>
      'A stadium! Cheering for the same team is the fastest way to turn strangers into neighbours.';

  @override
  String get storyT_s3_tower => 'Touch the Sky';

  @override
  String get story_s3_tower_1 =>
      'The tower reaches the clouds! From the top you can see the whole skyline, Mayor. Your skyline.';

  @override
  String get story_s3_tower_2 =>
      'I measured it twice. It\'s tall. Very tall. Please don\'t make me climb it again.';

  @override
  String get storyT_s3_q9 => 'Almost There';

  @override
  String get story_s3_q9_1 =>
      'Nine jobs done and the blueprints are nearly empty. I\'ve never seen a mayor work this fast.';

  @override
  String get story_s3_q9_2 =>
      'Soon every building will stand tall and this city will glow. I\'d bet my hard hat on it.';

  @override
  String get storyT_s3_ready => 'The Big Night';

  @override
  String get story_s3_ready_1 =>
      'Every tower, every street, every lamp... Mayor, Omranha City is ready for its big night.';

  @override
  String get story_s3_ready_2 =>
      'Press the button when you\'re ready. I\'ll hold the ribbon. The scissors are somewhere. Probably.';

  @override
  String get storyT_finale => 'The Mayor of Omranha';

  @override
  String get story_finale_1 =>
      'The valley was flooded once. Now lights glow all the way from the village to the sea.';

  @override
  String get story_finale_2 =>
      'Sunrise Hollow bakes, Riverbend learns, Omranha City shines. Three homes, one Mayor.';

  @override
  String get story_finale_3 =>
      'Salem, Lina and Omar tip their hats. Everyone knows your name. Thank you for rebuilding it all.';

  @override
  String get achName_collect50 => 'First Fifty';

  @override
  String get achDesc_collect50 => 'Collect 50 money bubbles.';

  @override
  String get achName_collect500 => 'Bubble Collector';

  @override
  String get achDesc_collect500 => 'Collect 500 money bubbles.';

  @override
  String get achName_collect5000 => 'Bubble Tycoon';

  @override
  String get achDesc_collect5000 => 'Collect 5000 money bubbles.';

  @override
  String get achName_vip3 => 'Friendly Host';

  @override
  String get achDesc_vip3 => 'Serve 3 VIP guests.';

  @override
  String get achName_vip25 => 'Red Carpet';

  @override
  String get achDesc_vip25 => 'Serve 25 VIP guests.';

  @override
  String get achName_gold5 => 'Gold Finder';

  @override
  String get achDesc_gold5 => 'Collect 5 gold coins.';

  @override
  String get achName_gold30 => 'Gold Rush';

  @override
  String get achDesc_gold30 => 'Collect 30 gold coins.';

  @override
  String get achName_combo4 => 'Quick Fingers';

  @override
  String get achDesc_combo4 => 'Reach a combo of ×4.';

  @override
  String get achName_combo8 => 'Combo Master';

  @override
  String get achDesc_combo8 => 'Reach a combo of ×8.';

  @override
  String get achName_stage1 => 'Village Rebuilt';

  @override
  String get achDesc_stage1 =>
      'Rebuild Sunrise Hollow and move on to Riverbend.';

  @override
  String get achName_stage2 => 'Town Rebuilt';

  @override
  String get achDesc_stage2 => 'Rebuild Riverbend and move on to Omranha City.';

  @override
  String get achName_stage3 => 'City Rebuilt';

  @override
  String get achDesc_stage3 => 'Finish Omranha City and complete the story.';

  @override
  String get achName_build12 => 'Master Builder';

  @override
  String get achDesc_build12 =>
      'Build all 12 buildings across the three stages.';

  @override
  String get achName_upgrade100 => 'Handy Mayor';

  @override
  String get achDesc_upgrade100 => 'Buy 100 building levels.';

  @override
  String get achName_upgrade1000 => 'Never Stops Building';

  @override
  String get achDesc_upgrade1000 => 'Buy 1000 building levels.';

  @override
  String get achName_days3 => 'Regular Visitor';

  @override
  String get achDesc_days3 => 'Play on 3 different days.';

  @override
  String get achName_days7 => 'Loyal Mayor';

  @override
  String get achDesc_days7 => 'Play on 7 different days.';

  @override
  String get speakerElder => 'Elder Salem';

  @override
  String get speakerTeacher => 'Teacher Lina';

  @override
  String get speakerEngineer => 'Engineer Omar';

  @override
  String get storyNext => 'Next';

  @override
  String get storyContinue => 'Continue';

  @override
  String get chronicleTitle => 'Chronicle';

  @override
  String get chronicleTooltip => 'Chronicle';

  @override
  String chronicleCount(int n, int total) {
    return '$n/$total chapters';
  }

  @override
  String get chronicleLocked => '???';

  @override
  String get chronicleHint => 'Tap a chapter to read it again';

  @override
  String get trophiesTitle => 'Trophies';

  @override
  String get trophiesTooltip => 'Trophies';

  @override
  String trophiesCount(int n, int total) {
    return '$n/$total unlocked';
  }

  @override
  String get trophyClaim => 'Claim';

  @override
  String trophyUnlockedToast(String name) {
    return 'Trophy unlocked: $name';
  }

  @override
  String milestoneBanner(String building, int level, String mult) {
    return '$building level $level: income ×$mult!';
  }

  @override
  String get guideTip1_1 =>
      'Tap bubbles one after another and your combo grows. Quick fingers earn bonus coins!';

  @override
  String get guideTip1_2 =>
      'See a gold coin? Grab it fast, it only stays a few seconds.';

  @override
  String get guideTip1_3 => 'A VIP is walking by! Tap them for a big tip.';

  @override
  String get guideTip1_4 =>
      'Helpers collect the plain coins for you. The calculator button hires them.';

  @override
  String get guideTip1_5 =>
      'Come back every day for a gift. Seven days in a row is the best.';

  @override
  String get guideTip1_6 =>
      'Every level makes a building earn more, and some levels double its income!';

  @override
  String get guideTip2_1 =>
      'A combo is just tapping in rhythm. Keep the chain going and the bonus keeps growing.';

  @override
  String get guideTip2_2 =>
      'Gold coins are rare and quick. Spot one and tap before it fades.';

  @override
  String get guideTip2_3 =>
      'VIP visitors pay generously. Don\'t let them leave without a tap.';

  @override
  String get guideTip2_4 =>
      'Managers work even while you rest. Check the calculator button for upgrades.';

  @override
  String get guideTip2_5 =>
      'Your daily gift is waiting in the gift box. A little coin each day adds up!';

  @override
  String get guideTip2_6 =>
      'Special levels give a big income boost. Keep upgrading and you will see them.';

  @override
  String get guideTip3_1 =>
      'Chain your collects to build a combo. A good engineer loves efficiency.';

  @override
  String get guideTip3_2 =>
      'Gold coin on the map! Tap it before the timer ring runs out.';

  @override
  String get guideTip3_3 => 'VIPs bring serious money. Spot the crown and tap.';

  @override
  String get guideTip3_4 =>
      'Automation handles the plain coins. Combos, gold and VIPs still need you.';

  @override
  String get guideTip3_5 =>
      'Don\'t forget the daily gift. Free coins, no engineering required.';

  @override
  String get guideTip3_6 =>
      'Milestone levels multiply a building\'s income. Aim for the next one!';

  @override
  String get storyT_s1_house => 'A Roof Over Our Heads';

  @override
  String get story_s1_house_1 =>
      'A new house! Families slept in tents since the flood. Tonight they sleep under a real roof.';

  @override
  String get story_s1_house_2 =>
      'More homes bring more neighbours, and neighbours pay a little rent. Build where the signs say \'for rent\'.';

  @override
  String get storyT_s1_worry => 'The First Worry';

  @override
  String get story_s1_worry_1 =>
      'Mayor, folks are worried! See the red sign on the map? That\'s a problem waiting for you.';

  @override
  String get story_s1_worry_2 =>
      'Tap it to see what\'s wrong. Pay to fix it now, or build the right project so it stays fixed.';

  @override
  String get storyT_s1_project => 'Something for Everyone';

  @override
  String get story_s1_project_1 =>
      'Our first civic project! It earns no coins, but people feel it. Happy people work harder, you know.';

  @override
  String get story_s1_project_2 =>
      'Watch the bars on the Mayor board: schooling, health, clean streets and homes. The coins follow.';

  @override
  String get storyT_s1_people => 'A Growing Village';

  @override
  String get story_s1_people_1 =>
      'Sixty people live here now! I remember when it was just me, a goat and a very wet hat.';

  @override
  String get storyT_s2_blackout => 'Lights Out';

  @override
  String get story_s2_blackout_1 =>
      'The lights went out! A blackout halves a building\'s income. Pay the electricians or wait it out.';

  @override
  String get story_s2_blackout_2 =>
      'I\'ll keep teaching by candlelight. Very romantic. Very hard to read the blackboard.';

  @override
  String get storyT_s2_night => 'Night School';

  @override
  String get story_s2_night_1 =>
      'Night school is open! Bakers, guards and grandmas are learning to read. Riverbend never sleeps now.';

  @override
  String get storyT_s2_stars => 'Four Stars';

  @override
  String get story_s2_stars_1 =>
      'Four stars for Riverbend! That\'s an A minus, Mayor. I never give an A plus on the first try.';

  @override
  String get storyT_s3_university => 'The University';

  @override
  String get story_s3_university_1 =>
      'A university! Young engineers like me, only smarter. Please don\'t tell them I said that.';

  @override
  String get story_s3_university_2 =>
      'Clever people find clever fixes. Education stays high and the dropouts come back to class.';

  @override
  String get storyT_s3_people => 'Three Hundred Strong';

  @override
  String get story_s3_people_1 =>
      'Three hundred people call Omranha home! The trains are full and the streets are busy. Mind the traffic.';

  @override
  String get storyT_s3_stars => 'Five Stars';

  @override
  String get story_s3_stars_1 =>
      'Five stars! Clean streets, healthy people, homes for everyone. My blueprints never looked this good.';

  @override
  String get story_s3_stars_2 =>
      'This is what a city should be, Mayor. I\'m putting your picture up in the control room.';

  @override
  String get achName_houses5 => 'Landlord';

  @override
  String get achDesc_houses5 => 'Build or upgrade 5 houses.';

  @override
  String get achName_houses30 => 'Property Tycoon';

  @override
  String get achDesc_houses30 => 'Build or upgrade 30 houses.';

  @override
  String get achName_solve5 => 'Problem Solver';

  @override
  String get achDesc_solve5 => 'Solve 5 city problems.';

  @override
  String get achName_solve40 => 'Trusted Mayor';

  @override
  String get achDesc_solve40 => 'Solve 40 city problems.';

  @override
  String get achName_projects10 => 'Civic Builder';

  @override
  String get achDesc_projects10 => 'Build 10 levels of civic projects.';

  @override
  String get achName_pop300 => 'Big City';

  @override
  String get achDesc_pop300 => 'Reach a population of 300.';

  @override
  String get achName_stars5 => 'Five-Star City';

  @override
  String get achDesc_stars5 => 'Earn a five-star city rating.';

  @override
  String get proj_well_pipes_name => 'Water Pipes';

  @override
  String get proj_well_pipes_desc =>
      'Clean water to every door. Better health and cleaner streets.';

  @override
  String get proj_compost_name => 'Compost Yard';

  @override
  String get proj_compost_desc =>
      'Turns kitchen scraps into soil. Keeps the village clean.';

  @override
  String get proj_schoolhouse_name => 'Schoolhouse';

  @override
  String get proj_schoolhouse_desc =>
      'One room, one teacher, lots of curious kids. Raises education.';

  @override
  String get proj_clinic_name => 'Village Clinic';

  @override
  String get proj_clinic_desc =>
      'A nurse, a warm bed and plenty of tea. Raises health.';

  @override
  String get proj_park_name => 'Park';

  @override
  String get proj_park_desc =>
      'Trees, benches and fresh air. Cleaner air, happier people.';

  @override
  String get proj_recycling_name => 'Recycling Center';

  @override
  String get proj_recycling_desc =>
      'Sorts the trash so the streets stay clean.';

  @override
  String get proj_vaccination_name => 'Vaccination Drive';

  @override
  String get proj_vaccination_desc =>
      'A shot for everyone. Keeps outbreaks away and raises health.';

  @override
  String get proj_night_school_name => 'Night School';

  @override
  String get proj_night_school_desc =>
      'Evening classes for grown-ups. Raises education.';

  @override
  String get proj_university_name => 'University';

  @override
  String get proj_university_desc =>
      'Lecture halls and labs. A big boost to education.';

  @override
  String get proj_metro_name => 'Metro Line';

  @override
  String get proj_metro_desc =>
      'Fast trains under the city. Less traffic, happier people.';

  @override
  String get proj_clinics_name => 'Neighbourhood Clinics';

  @override
  String get proj_clinics_desc => 'A clinic on every block. Raises health.';

  @override
  String get prob_housing_name => 'Housing Shortage';

  @override
  String get prob_housing_desc =>
      'People have nowhere to live. Build or upgrade houses.';

  @override
  String get prob_garbage_name => 'Garbage Pile-up';

  @override
  String get prob_garbage_desc =>
      'Trash is piling up and the streets are getting dirty.';

  @override
  String get prob_outbreak_name => 'Outbreak';

  @override
  String get prob_outbreak_desc =>
      'People are falling sick and health keeps dropping.';

  @override
  String get prob_dropout_name => 'School Dropouts';

  @override
  String get prob_dropout_desc =>
      'Children are skipping school and education keeps dropping.';

  @override
  String get prob_blackout_name => 'Blackout';

  @override
  String get prob_blackout_desc =>
      'The power is out. This building earns half until it is fixed.';

  @override
  String get cityEducation => 'Education';

  @override
  String get cityHealth => 'Health';

  @override
  String get cityClean => 'Cleanliness';

  @override
  String cityHappiness(int val) {
    return 'Happiness: $val%';
  }

  @override
  String get cityHousing => 'Housing';

  @override
  String get cityPopulation => 'Population';

  @override
  String get rentCheap => 'Cheap rent';

  @override
  String get rentFair => 'Fair rent';

  @override
  String get rentHigh => 'High rent';

  @override
  String cityLockLane(String building, int level) {
    return 'Needs $building at level $level';
  }

  @override
  String cityLockIndicator(String indicator, int value) {
    return 'Needs $indicator $value+';
  }

  @override
  String get mayorTitle => 'Mayor\'s Board';

  @override
  String get mayorTabCity => 'City';

  @override
  String get mayorTabProjects => 'Projects';

  @override
  String cityStarsLabel(int stars) {
    return '$stars of 5 stars';
  }

  @override
  String cityIncomeMult(String mult) {
    return 'Income ×$mult';
  }

  @override
  String get cityCapacity => 'Room for';

  @override
  String get cityDemand => 'Want to live here';

  @override
  String get cityProblemsTitle => 'Problems';

  @override
  String get cityNoProblems => 'Everything runs smoothly, Mayor!';

  @override
  String get citySolve => 'Solve';

  @override
  String cityFixedBy(String project) {
    return 'Or build: $project';
  }

  @override
  String cityShortage(int n) {
    return 'Waiting for a home: $n';
  }

  @override
  String cityVacancy(int n) {
    return 'Empty homes: $n';
  }

  @override
  String get cityBalanced => 'Homes match the people';

  @override
  String cityRentPerSec(String amount) {
    return 'Rent $amount/s';
  }

  @override
  String get cityRentPolicy => 'Rent policy';

  @override
  String cityPolicyEffect(String mult, String happy) {
    return 'Rent ×$mult, happiness $happy';
  }

  @override
  String cityLotTitle(int n) {
    return 'Lot $n';
  }

  @override
  String get cityLotEmpty => 'Empty lot: build a home!';

  @override
  String cityLotRoom(int n) {
    return 'Room for $n';
  }

  @override
  String cityLotNext(int n) {
    return 'Next level: room for $n';
  }

  @override
  String cityGainLine(String gains) {
    return 'Each level: $gains';
  }

  @override
  String cityGainItem(String value, String indicator) {
    return '+$value $indicator';
  }

  @override
  String get cityOnMap => 'Appears on the map';

  @override
  String get cityThanks => 'Thank you, Mayor!';

  @override
  String cityToastHouse(int n) {
    return 'Home built! Room for $n more';
  }

  @override
  String cityToastProject(String name, int level) {
    return '$name built (level $level)';
  }

  @override
  String cityBannerProblem(String name) {
    return 'Problem: $name';
  }

  @override
  String cityBannerPopulation(int population) {
    return '$population residents!';
  }

  @override
  String cityBannerStars(int stars) {
    return 'City rating: $stars stars!';
  }

  @override
  String get bld_house_name => 'House';

  @override
  String get bld_house_desc =>
      'Homes for new residents. Bigger levels house more families and pay more rent.';

  @override
  String get bld_school_name => 'School';

  @override
  String get bld_school_desc =>
      'Classrooms for the children. Raises education for as many residents as it can serve.';

  @override
  String get bld_clinic_name => 'Clinic';

  @override
  String get bld_clinic_desc =>
      'Doctors and nurses keep people healthy and stop outbreaks.';

  @override
  String get bld_waste_name => 'Waste Depot';

  @override
  String get bld_waste_desc =>
      'Garbage trucks and recycling keep the streets clean.';

  @override
  String get bld_park_name => 'Park';

  @override
  String get bld_park_desc =>
      'Trees, benches and fountains: green space makes people happy.';

  @override
  String get bld_university_name => 'University';

  @override
  String get bld_university_desc =>
      'A big step for education. Needs a large parcel.';

  @override
  String get bld_power_name => 'Power Plant';

  @override
  String get bld_power_desc =>
      'Solar panels and turbines keep the lights on and the machines running.';

  @override
  String get bld_water_name => 'Water Works';

  @override
  String get bld_water_desc =>
      'Wells, tanks and pipes bring clean water to every street.';

  @override
  String get bld_police_name => 'Police Station';

  @override
  String get bld_police_desc =>
      'Patrols keep the streets safe and the residents calm.';

  @override
  String get bld_firestation_name => 'Fire Station';

  @override
  String get bld_firestation_desc =>
      'Fire trucks and a quick crew stand ready for any blaze.';

  @override
  String get need_housing => 'Housing';

  @override
  String get need_education => 'Education';

  @override
  String get need_health => 'Health';

  @override
  String get need_clean => 'Cleanliness';

  @override
  String get need_parks => 'Parks';

  @override
  String get need_power => 'Power';

  @override
  String get need_water => 'Water';

  @override
  String get need_safety => 'Safety';

  @override
  String get need_fire => 'Fire safety';

  @override
  String get zone_housing => 'Housing';

  @override
  String get zone_care => 'Education & health';

  @override
  String get zone_utility => 'Utilities';

  @override
  String get mood_0 => 'Furious: people are packing their bags!';

  @override
  String get mood_1 => 'Unhappy: residents are grumbling.';

  @override
  String get mood_2 => 'So-so: people get by, nothing more.';

  @override
  String get mood_3 => 'Content: the town likes its mayor.';

  @override
  String get mood_4 => 'Delighted: people sing your praises!';

  @override
  String get district_core => 'Center';

  @override
  String get district_north => 'North';

  @override
  String get district_south => 'South';

  @override
  String get district_east => 'East';

  @override
  String get district_west => 'West';

  @override
  String advice_build_1(int count) {
    return '$count people want to move in but have nowhere to live. Build or upgrade houses.';
  }

  @override
  String advice_build_2(int pct, String building) {
    return 'Only $pct% of the children have a classroom. Build or upgrade a $building.';
  }

  @override
  String advice_build_3(int pct, String building) {
    return 'Doctors can treat only $pct% of the residents. Build or upgrade a $building.';
  }

  @override
  String advice_build_4(int pct, String building) {
    return 'Only $pct% of the garbage is collected. Build or upgrade a $building.';
  }

  @override
  String advice_build_5(int pct, String building) {
    return 'Green space for only $pct% of the residents. Build or upgrade a $building.';
  }

  @override
  String advice_need_power(int pct, String building) {
    return 'Power covers only $pct% of the town, so buildings earn less. Build or upgrade a $building.';
  }

  @override
  String advice_need_water(int pct, String building) {
    return 'Water reaches only $pct% of the town, so buildings earn less. Build or upgrade a $building.';
  }

  @override
  String advice_need_safety(int pct, String building) {
    return 'Police can watch over only $pct% of the residents. Build or upgrade a $building.';
  }

  @override
  String advice_need_fire(int pct, String building) {
    return 'Firefighters can cover only $pct% of the town. Build or upgrade a $building.';
  }

  @override
  String advice_build_6(String building) {
    return 'The plan calls for a $building. Pick a parcel and build it.';
  }

  @override
  String advice_upgrade_1(String building) {
    return 'No free parcel: upgrade a $building to serve more people.';
  }

  @override
  String advice_upgrade_2(String building, int level) {
    return 'The plan needs a $building at level $level. Upgrade it.';
  }

  @override
  String advice_district_1(String building, String district) {
    return 'No room left for a $building. Buy the $district district.';
  }

  @override
  String advice_district_2(String district) {
    return 'The plan needs the $district district. Buy it to get new parcels.';
  }

  @override
  String get advice_problem_1 =>
      'People sleep in tents! Build houses, or pay for shelter now.';

  @override
  String get advice_problem_2 =>
      'Garbage piles up in the streets! Pay for a clean-up, or build a waste depot.';

  @override
  String get advice_problem_3 =>
      'People are sick! Pay for doctors now, or build a clinic.';

  @override
  String get advice_problem_4 =>
      'Children skip school! Pay for tutors, or build more classrooms.';

  @override
  String get advice_problem_5 =>
      'The power is out! Pay the electricians, or wait for the repair.';

  @override
  String get advice_policy_1 =>
      'High rents make people unhappy. Try fair rent.';

  @override
  String get advice_policy_2 =>
      'Upkeep costs more than rent brings in: the budget is in the red.';

  @override
  String get advice_policy_3 =>
      'Services are underfunded and work at half strength! Keep some coins and cut costs.';

  @override
  String quest_build(String building, int count) {
    return 'Build $building: $count';
  }

  @override
  String quest_level(String building, int level) {
    return 'Upgrade a $building to level $level';
  }

  @override
  String quest_population(int count) {
    return 'Reach $count residents';
  }

  @override
  String quest_disasterDamage(int max) {
    return 'Finish the big disaster with damage $max or less';
  }

  @override
  String get finaleReplay => 'Replay the finale';

  @override
  String get finaleReplayHint =>
      'Better stars for a bonus, the best result counts';

  @override
  String quest_satisfaction(int min, int seconds) {
    return 'Keep satisfaction at $min%+ for $seconds s';
  }

  @override
  String quest_coverage(String need, int min) {
    return '$need: serve $min% of the residents';
  }

  @override
  String quest_district(String district) {
    return 'Buy the $district district';
  }

  @override
  String lock_quests(int count) {
    return 'Unlocks after $count more tasks';
  }

  @override
  String get storyT_s1_hub => 'How Folks Feel';

  @override
  String get story_s1_hub_1 =>
      'See the round button with a face? That\'s how your people feel. Tap it to see what they need, Mayor.';

  @override
  String get story_s1_hub_2 =>
      'Happy folk earn more. Unhappy folk pack their carts and leave. I\'ve seen it happen. Mostly to goats.';

  @override
  String get storyT_s1_homes => 'A Real Roof';

  @override
  String get story_s1_homes_1 =>
      'The first house is up! Builders work fast around here, and new homes fill with neighbours right away.';

  @override
  String get story_s1_homes_2 =>
      'Homes bring neighbours, and neighbours pay a little rent. More houses, more people, more needs.';

  @override
  String get storyT_s1_sick => 'Fever in the Village';

  @override
  String get story_s1_sick_1 =>
      'Mayor, people are sick! The old healer can\'t keep up. Pay a doctor for now, or better, build a clinic.';

  @override
  String get storyT_s1_clinic => 'The Clinic Opens';

  @override
  String get story_s1_clinic_1 =>
      'A clinic! Each building serves only so many people. Watch the health bar as the village grows.';

  @override
  String get story_s1_clinic_2 =>
      'When it gets crowded, raise the clinic a level or build another. Healthy folk work harder.';

  @override
  String get storyT_s1_school => 'Chalk and Benches';

  @override
  String get story_s1_school_1 =>
      'Our own school! No more lessons under the olive tree. Children learn in classrooms, not from a button.';

  @override
  String get storyT_s1_land => 'The East Fields';

  @override
  String get story_s1_land_1 =>
      'The east fields are ours! More parcels for homes and services. The village is growing past its walls.';

  @override
  String get storyT_s1_happy => 'Content Neighbours';

  @override
  String get story_s1_happy_1 =>
      'Listen, Mayor: people are humming in the streets. Content folk stay, and they tell their cousins.';

  @override
  String get storyT_s2_classes => 'Classes Begin';

  @override
  String get story_s2_classes_1 =>
      'The school is open and the bell works! Every new family needs desks, so keep an eye on education.';

  @override
  String get storyT_s2_land => 'Room to Grow';

  @override
  String get story_s2_land_1 =>
      'New land for Riverbend! Plan it well: homes near schools, parks near homes. It\'s like a seating chart.';

  @override
  String get storyT_s2_waste => 'Clean Streets';

  @override
  String get story_s2_waste_1 =>
      'The waste depot is running. Trucks at dawn, clean streets by breakfast. Even the cats approve.';

  @override
  String get storyT_s2_budget => 'Lesson: The Budget';

  @override
  String get story_s2_budget_1 =>
      'A little lesson, Mayor. Every service costs upkeep each second, and rent from homes pays for it first.';

  @override
  String get story_s2_budget_2 =>
      'Spend more than rent brings in and the rest comes out of your income. Build what people need, not more.';

  @override
  String get storyT_s3_land => 'Two New Districts';

  @override
  String get story_s3_land_1 =>
      'Two districts bought! The skyline spreads in every direction. I need a bigger map. And more coffee.';

  @override
  String get storyT_s3_parks => 'Green Lungs';

  @override
  String get story_s3_parks_1 =>
      'Three parks! Trees between the towers, benches by the fountains. Even the factory workers smile now.';

  @override
  String get storyT_s3_goal => 'The City Hums';

  @override
  String get story_s3_goal_1 =>
      'Satisfaction is high and the trains run on time. Keep it there, Mayor: a happy city is a rich city.';

  @override
  String get achName_city10 => 'Builder';

  @override
  String get achDesc_city10 => 'Finish 10 city buildings or upgrades.';

  @override
  String get achName_city60 => 'Master Builder';

  @override
  String get achDesc_city60 => 'Finish 60 city buildings or upgrades.';

  @override
  String get achName_land1 => 'New Horizons';

  @override
  String get achDesc_land1 => 'Buy your first district.';

  @override
  String get achName_land8 => 'Land Baron';

  @override
  String get achDesc_land8 => 'Buy 8 districts.';

  @override
  String get achName_happy80 => 'Content City';

  @override
  String get achDesc_happy80 => 'Reach 80% satisfaction.';

  @override
  String get achName_happy95 => 'Beloved Mayor';

  @override
  String get achDesc_happy95 => 'Reach 95% satisfaction.';

  @override
  String get hubTabStatus => 'Status';

  @override
  String get hubTabBuildings => 'Buildings';

  @override
  String get hubTabLand => 'Land';

  @override
  String get hubTabPolicy => 'Policy';

  @override
  String get hubTabGoals => 'Goals';

  @override
  String get hubSatisfaction => 'Satisfaction';

  @override
  String hubSatisfactionPct(int pct) {
    return 'Satisfaction $pct%';
  }

  @override
  String hubResidents(int pop, int cap) {
    return '$pop residents, homes for $cap';
  }

  @override
  String get hubDevelopTitle => 'What to develop';

  @override
  String get hubShowMe => 'Show me';

  @override
  String get hubNothingToDo => 'Nothing urgent. Your people are doing fine!';

  @override
  String get hubNeedsTitle => 'Needs';

  @override
  String hubServed(int served, int total) {
    return '$served of $total served';
  }

  @override
  String get hubNoFreeParcel => 'No free parcel. Buy more land first.';

  @override
  String hubBuilt(int count) {
    return 'Built: $count';
  }

  @override
  String hubFreeParcels(int count) {
    return 'Free parcels: $count';
  }

  @override
  String bldServes(int n) {
    return 'Serves $n';
  }

  @override
  String bldUpkeepPerSec(String amount) {
    return 'Upkeep $amount/s';
  }

  @override
  String get bldCapacityLabel => 'Capacity';

  @override
  String bldBudgetPerSec(String amount) {
    return 'Budget $amount/s';
  }

  @override
  String get buildHereTitle => 'Build here';

  @override
  String get buildSizeS => 'Small plot';

  @override
  String get buildSizeL => 'Large plot';

  @override
  String get buildNoTypes => 'Nothing can be built on this plot yet.';

  @override
  String upgradeToLevel(int level) {
    return 'Upgrade to level $level';
  }

  @override
  String get parcelBuilding => 'Under construction';

  @override
  String parcelUpgrading(int level) {
    return 'Upgrading to level $level';
  }

  @override
  String get landIntro => 'Buy land to get more parcels to build on.';

  @override
  String landParcels(int count) {
    return 'Parcels: $count';
  }

  @override
  String get landBuy => 'Buy';

  @override
  String get landOwned => 'Yours';

  @override
  String get budgetTitle => 'City budget';

  @override
  String budgetBalance(String amount) {
    return 'Balance $amount/s';
  }

  @override
  String get budgetDeficitNote =>
      'Upkeep is higher than rent: the rest comes out of your income.';

  @override
  String get budgetSurplusNote =>
      'Rent covers all upkeep. The rest goes to your wallet.';

  @override
  String get budgetUnderfunded =>
      'Underfunded! Services work at half strength until the budget recovers.';

  @override
  String get goalsStepsTitle => 'The plan';

  @override
  String get goalsFinalTitle => 'Final goals';

  @override
  String get goalsCurrent => 'Now';

  @override
  String toastBuildStarted(String name) {
    return 'Construction started: $name';
  }

  @override
  String toastUpgradeStarted(String name, int level) {
    return 'Upgrading $name to level $level';
  }

  @override
  String bannerBuilt(String name) {
    return '$name is ready!';
  }

  @override
  String bannerUpgraded(String name, int level) {
    return '$name is now level $level!';
  }

  @override
  String bannerDistrict(String district) {
    return 'The $district district is yours!';
  }

  @override
  String get bannerUnderfunded => 'Budget empty! Services at half strength';

  @override
  String get bannerFunded => 'Budget recovered. Services are back';

  @override
  String get guideTipCity1 =>
      'The round face button shows how your people feel. Tap it to see what to build next.';

  @override
  String get guideTipCity2 =>
      'Buildings work the moment you buy them. Tap an empty parcel to see what each one would change before you pay.';

  @override
  String get guideTipCity3 =>
      'Each service reaches only so many people. Upgrade it or build another when its bar drops.';

  @override
  String get achName_ads10 => 'Sponsored Mayor';

  @override
  String get achDesc_ads10 => 'Watch 10 free-coin ads.';

  @override
  String get bld_shelter_name => 'Emergency Shelter';

  @override
  String get bld_shelter_desc =>
      'Protects residents and provides relief during natural disasters and emergencies.';

  @override
  String get disaster_flood_name => 'Flood';

  @override
  String get disaster_storm_name => 'Storm';

  @override
  String get disaster_fire_name => 'Fire';

  @override
  String get disaster_incident_name => 'Incident';

  @override
  String get disaster_warning_flood => 'Flood Warning: Rising waters detected!';

  @override
  String get disaster_warning_storm =>
      'Storm Warning: Severe gale approaching!';

  @override
  String get disaster_warning_fire => 'Fire Warning: Blaze spreading rapidly!';

  @override
  String get disaster_warning_incident =>
      'Incident Warning: Emergency reported!';

  @override
  String get disaster_phase_warning => 'Warning';

  @override
  String get disaster_phase_preparation => 'Preparation';

  @override
  String get disaster_phase_impact => 'Impact';

  @override
  String get disaster_phase_incident => 'Incident';

  @override
  String get disaster_phase_recovery => 'Recovery';

  @override
  String get disaster_help_ad => 'Emergency Help';

  @override
  String get barCity => 'City';

  @override
  String get barShop => 'Shop';

  @override
  String get barBuild => 'Build';

  @override
  String get barUpgrades => 'Upgrades';

  @override
  String get hubTabOverview => 'Overview';

  @override
  String get hubTabIndicators => 'Indicators';

  @override
  String get hubTabNeeds => 'Needs';

  @override
  String get hubSecCity => 'City';

  @override
  String get hubSecGoals => 'Goals';

  @override
  String get hubSecCollection => 'Collection';

  @override
  String get hubSubIndicators => 'How happy each part of the city is.';

  @override
  String get hubSubNeeds =>
      'What people ask for and which building answers it.';

  @override
  String get hubSubChallenges =>
      'Small tasks with gifts. Finish them to grow your streak.';

  @override
  String get hubSubCalendar => 'Open the game each day for a bigger gift.';

  @override
  String get hubSubLandmarks => 'Build great monuments for the whole region.';

  @override
  String get hubSubRank => 'Medals raise your rank and open perks.';

  @override
  String get hubSubRegion => 'Five cities, their stars and the rewards.';

  @override
  String cityPopCap(int pop, int cap) {
    return 'Population: $pop / $cap';
  }

  @override
  String cityNetIncomeSec(String val) {
    return 'Net Income: $val/s';
  }

  @override
  String cityStageProgress(int val) {
    return 'Stage Progress: $val%';
  }

  @override
  String cityDisasterState(String status) {
    return 'Disaster: $status';
  }

  @override
  String get cityDisasterCalm => 'Normal & Prepared';

  @override
  String cityDisasterActive(String name, int pct) {
    return 'Active: $name (-$pct% penalty)';
  }

  @override
  String get needStatusCovered => 'Covered';

  @override
  String needStatusDeficit(int amount) {
    return 'Deficit: $amount';
  }

  @override
  String needFixedBy(String name) {
    return 'Covered by: $name';
  }

  @override
  String get needActionBuild => 'Build';

  @override
  String get needActionUpgrade => 'Upgrade';

  @override
  String get boostMaxed => 'Income boost maxed (30m)!';

  @override
  String get autoCollect => 'Auto-collect';

  @override
  String get autoCollectActive => 'Active';

  @override
  String get autoCollectInactive => 'Inactive';

  @override
  String get autoCollectAlwaysManual => 'Always manual';

  @override
  String get autoCollectActivate => 'Activate auto-collect';

  @override
  String get autoCollectNeedsManager => 'Assign a manager first';

  @override
  String get shopTitle => 'Shop';

  @override
  String get shopTabShop => 'Shop';

  @override
  String get shopDailyGift => 'Daily Gift';

  @override
  String shopDailyStreak(int n) {
    return 'Day streak: $n';
  }

  @override
  String get shopDailyClaim => 'Claim Gift';

  @override
  String get shopDailyClaimed => 'Claimed';

  @override
  String get shopDailyComeBack => 'Come back tomorrow';

  @override
  String get shopDailyForgive => 'Miss one day and your streak stays';

  @override
  String get shopWheelTitle => 'Lucky Wheel';

  @override
  String get shopWheelSpin => 'Spin Wheel';

  @override
  String shopWheelPrizeWon(String prize) {
    return 'You won: $prize';
  }

  @override
  String get shopSectionFree => 'Free & Ad Offers';

  @override
  String get shopSectionGems => 'Gems Market';

  @override
  String get shopAdGems => '+2 Gems';

  @override
  String get shopAdCoins => '10m Income';

  @override
  String get shopCoinsTier1 => '3m Income';

  @override
  String get shopCoinsTier2 => '9m Income';

  @override
  String get shopCoinsTier3 => '24m Income';

  @override
  String get offline4x => '4x with Gems';

  @override
  String shopRemainingDaily(int n) {
    return 'Left today: $n';
  }

  @override
  String shopCooldown(String time) {
    return 'Cooldown: $time';
  }

  @override
  String get shopNotEnoughGems => 'Not enough gems';

  @override
  String get shopGems => 'Gems';

  @override
  String mgrIncomeBoost(int pct) {
    return 'Building income +$pct%';
  }

  @override
  String get assignManager => 'Assign Manager';

  @override
  String get changeManager => 'Change';

  @override
  String get unassignManager => 'Unassign';

  @override
  String get managerAssignedHere => 'Assigned here';

  @override
  String managerAssignedTo(String building) {
    return 'Assigned to $building';
  }

  @override
  String get managerFree => 'Free';

  @override
  String get managerPickerTitle => 'Select Manager';

  @override
  String get swapManager => 'Swap';

  @override
  String get noManagerAssigned => 'No manager';

  @override
  String get managerAssignedToast => 'Manager assigned successfully';

  @override
  String get managerUnassignedToast => 'Manager unassigned';

  @override
  String get buildFreeUpgradeTitle => 'Free Upgrade for All';

  @override
  String get buildFreeUpgradeSubtitle =>
      'Watch 3 ads to upgrade all buildings by 1 level';

  @override
  String buildFreeUpgradeWatch(Object cur) {
    return 'Watch Ad ($cur/3)';
  }

  @override
  String get buildFreeUpgradeMaxCap => 'All buildings at max level';

  @override
  String get buildDialogTitle => 'Build & Upgrades';

  @override
  String get buildTabBuildings => 'Buildings';

  @override
  String get buildTabParcels => 'Empty Parcels';

  @override
  String get buildUpgradeBtn => 'Upgrade';

  @override
  String get buildMaxLevel => 'Max Level';

  @override
  String get buildEmptyParcelReady => 'Empty plot - Ready to build';

  @override
  String get buildParcelLocked => 'Locked - Requires higher level';

  @override
  String get buildZoneHousing => 'Residential Zone';

  @override
  String get buildZoneCare => 'Care Zone';

  @override
  String get buildZoneUtility => 'Utility Zone';

  @override
  String get buildNoEmptyParcels => 'No empty parcels right now';

  @override
  String get bld_shop_name => 'Shop';

  @override
  String get bld_shop_desc =>
      'Sells to the neighbours: likes houses and parks next door, hates a rival shop.';

  @override
  String get bld_workshop_name => 'Workshop';

  @override
  String get bld_workshop_desc =>
      'Big income, but noise and smoke trouble houses next door. Loves shops and other workshops.';

  @override
  String get need_trade => 'Income';

  @override
  String get zone_commerce => 'Commerce';

  @override
  String get placeCancel => 'Cancel';

  @override
  String get placePickLot =>
      'Pick a lot: the number is the effect on its neighbours';

  @override
  String placeBuildHere(String cost) {
    return 'Build here · $cost';
  }

  @override
  String placeMoveHere(String cost) {
    return 'Move here · $cost';
  }

  @override
  String get placeNoLot => 'No free lot for this building';

  @override
  String get placeReserve =>
      'Keep room for the buildings your goals need first';

  @override
  String get placeMove => 'Move';

  @override
  String get placeMoveHint => 'Pick the new lot for this building';

  @override
  String get palTitle => 'What do you build?';

  @override
  String get palLocked => 'Locked';

  @override
  String palFree(int n) {
    return '$n free';
  }

  @override
  String get faceTooltip => 'City mood';

  @override
  String get barCouncil => 'Council';

  @override
  String get goalDoneTitle => 'Goal complete!';

  @override
  String get goalDoubleAd => 'Double it';

  @override
  String get goalDoubleHint => 'Watch a short ad to get twice the reward';

  @override
  String get req_night_market_text =>
      'The shop owner wants to stay open at night.';

  @override
  String get req_night_market_a => 'Open late';

  @override
  String get req_night_market_b => 'Keep the peace';

  @override
  String get req_bakery_queue_text =>
      'A long queue stands in front of the bakery.';

  @override
  String get req_bakery_queue_a => 'Hand out free rolls';

  @override
  String get req_bakery_queue_b => 'Let them wait';

  @override
  String get req_park_bench_text =>
      'Neighbours ask for more benches in the park.';

  @override
  String get req_park_bench_a => 'Buy benches';

  @override
  String get req_park_bench_b => 'Save the coins';

  @override
  String get req_school_trip_text => 'The school plans a trip to the fields.';

  @override
  String get req_school_trip_a => 'Pay for the bus';

  @override
  String get req_school_trip_b => 'Stay in class';

  @override
  String get req_school_trip_thanks_text =>
      'The children thank you with a song.';

  @override
  String get req_school_trip_thanks_a => 'Clap along';

  @override
  String get req_school_trip_thanks_b => 'Wave from the window';

  @override
  String get req_clinic_night_text => 'The clinic needs a night nurse.';

  @override
  String get req_clinic_night_a => 'Hire one';

  @override
  String get req_clinic_night_b => 'Share the shifts';

  @override
  String get req_garbage_smell_text => 'A smell drifts over the street.';

  @override
  String get req_garbage_smell_a => 'Clean it today';

  @override
  String get req_garbage_smell_b => 'Open the windows';

  @override
  String get req_market_day_text => 'Farmers want a market day on the square.';

  @override
  String get req_market_day_a => 'Allow it';

  @override
  String get req_market_day_b => 'Decline politely';

  @override
  String get req_lost_cat_text => 'A child lost a cat near the houses.';

  @override
  String get req_lost_cat_a => 'Help search';

  @override
  String get req_lost_cat_b => 'Post a notice';

  @override
  String get req_power_flicker_text => 'The lights flicker in the evening.';

  @override
  String get req_power_flicker_a => 'Fix the line';

  @override
  String get req_power_flicker_b => 'Use candles tonight';

  @override
  String get req_water_leak_text => 'A pipe leaks under the road.';

  @override
  String get req_water_leak_a => 'Dig now';

  @override
  String get req_water_leak_b => 'Patch it later';

  @override
  String get req_new_neighbour_text => 'A family wants to move in next door.';

  @override
  String get req_new_neighbour_a => 'Welcome them';

  @override
  String get req_new_neighbour_b => 'Ask for a deposit';

  @override
  String get req_street_music_text => 'A musician plays on the corner.';

  @override
  String get req_street_music_a => 'Let him play';

  @override
  String get req_street_music_b => 'Ask him to move on';

  @override
  String get req_tool_shed_text => 'The workshop offers to build a tool shed.';

  @override
  String get req_tool_shed_a => 'Accept';

  @override
  String get req_tool_shed_b => 'Keep the yard open';

  @override
  String get req_festival_lights_text =>
      'The village wants lanterns for the harvest night.';

  @override
  String get req_festival_lights_a => 'Buy lanterns';

  @override
  String get req_festival_lights_b => 'Use old ones';

  @override
  String get req_festival_crowd_text => 'A crowd gathers under the lanterns.';

  @override
  String get req_festival_crowd_a => 'Sell snacks';

  @override
  String get req_festival_crowd_b => 'Enjoy the night';

  @override
  String get req_shelter_drill_text => 'The shelter asks for a safety drill.';

  @override
  String get req_shelter_drill_a => 'Run the drill';

  @override
  String get req_shelter_drill_b => 'Post a guide';

  @override
  String get req_crow_fields_text =>
      'Crows are eating the seeds in the east fields.';

  @override
  String get req_crow_fields_a => 'Build a scarecrow';

  @override
  String get req_crow_fields_b => 'Share the loss';

  @override
  String get req_too_noisy_text => 'Neighbours say the workshop is noisy.';

  @override
  String get req_too_noisy_a => 'Add a wall';

  @override
  String get req_too_noisy_b => 'Shorter hours';

  @override
  String get req_dry_well_text => 'The old well runs low this week.';

  @override
  String get req_dry_well_a => 'Dig deeper';

  @override
  String get req_dry_well_b => 'Ration the water';

  @override
  String get req_bridge_toll_text =>
      'A trader proposes a small toll at the bridge.';

  @override
  String get req_bridge_toll_a => 'Agree';

  @override
  String get req_bridge_toll_b => 'Keep it free';

  @override
  String get req_garden_club_text => 'A garden club wants a flower bed.';

  @override
  String get req_garden_club_a => 'Plant flowers';

  @override
  String get req_garden_club_b => 'Plant vegetables';

  @override
  String get req_stray_dogs_text => 'Stray dogs follow the children home.';

  @override
  String get req_stray_dogs_a => 'Build a shelter';

  @override
  String get req_stray_dogs_b => 'Feed them';

  @override
  String get req_old_clock_text => 'The old clock tower has stopped.';

  @override
  String get req_old_clock_a => 'Repair it';

  @override
  String get req_old_clock_b => 'Leave it';

  @override
  String get req_rainy_roofs_text => 'Rain is coming and roofs need patching.';

  @override
  String get req_rainy_roofs_a => 'Patch the roofs';

  @override
  String get req_rainy_roofs_b => 'Hand out buckets';

  @override
  String get req_trade_fair_text =>
      'Neighbouring villages invite you to a trade fair.';

  @override
  String get req_trade_fair_a => 'Go and trade';

  @override
  String get req_trade_fair_b => 'Send a gift basket';

  @override
  String get req_library_corner_text => 'The school asks for a reading corner.';

  @override
  String get req_library_corner_a => 'Fund it';

  @override
  String get req_library_corner_b => 'Collect old books';

  @override
  String get req_fire_safety_text =>
      'Someone left a fire pit burning at night.';

  @override
  String get req_fire_safety_a => 'Hold a safety talk';

  @override
  String get req_fire_safety_b => 'Post a warning sign';

  @override
  String get req_c2_power_lines_text =>
      'Old power lines buzz over School Street.';

  @override
  String get req_c2_power_lines_a => 'Bury the cables';

  @override
  String get req_c2_power_lines_b => 'Patch them for now';

  @override
  String get req_c2_spare_generator_text =>
      'The power plant can lend a spare generator for a day.';

  @override
  String get req_c2_spare_generator_a => 'Power the shops';

  @override
  String get req_c2_spare_generator_b => 'Light the homes';

  @override
  String get req_c2_storm_shutters_text =>
      'Dark clouds roll in. Shutters are on sale.';

  @override
  String get req_c2_storm_shutters_a => 'Shutters for all';

  @override
  String get req_c2_storm_shutters_b => 'Save the coins';

  @override
  String get req_c2_night_crew_text => 'The lights flickered all evening.';

  @override
  String get req_c2_night_crew_a => 'Pay a night crew';

  @override
  String get req_c2_night_crew_b => 'Hand out candles';

  @override
  String get req_c2_reading_hour_text =>
      'The library wants a children\'s reading hour.';

  @override
  String get req_c2_reading_hour_a => 'Start reading hour';

  @override
  String get req_c2_reading_hour_b => 'Sell old books';

  @override
  String get req_c2_bank_line_text => 'A long line winds out of the bank.';

  @override
  String get req_c2_bank_line_a => 'Open a second desk';

  @override
  String get req_c2_bank_line_b => 'Serve tea outside';

  @override
  String get req_c2_school_bus_text => 'Some pupils walk a long way to school.';

  @override
  String get req_c2_school_bus_a => 'Start a school bus';

  @override
  String get req_c2_school_bus_b => 'Let them walk';

  @override
  String get req_c2_quiet_ward_text => 'The hospital wants a quiet new ward.';

  @override
  String get req_c2_quiet_ward_a => 'Build the ward';

  @override
  String get req_c2_quiet_ward_b => 'Rent out the room';

  @override
  String get req_c2_flu_week_text =>
      'Flu season is near. The clinic asks for help.';

  @override
  String get req_c2_flu_week_a => 'Fund vaccine week';

  @override
  String get req_c2_flu_week_b => 'Skip it this year';

  @override
  String get req_c2_police_scooter_text =>
      'The police ask for a scooter to patrol the market.';

  @override
  String get req_c2_police_scooter_a => 'Buy a scooter';

  @override
  String get req_c2_police_scooter_b => 'Keep the old bikes';

  @override
  String get req_c2_two_squares_text => 'Two districts want the new fountain.';

  @override
  String get req_c2_two_squares_a => 'Square in the east';

  @override
  String get req_c2_two_squares_b => 'Shop lane in the west';

  @override
  String get req_c2_clogged_gutters_text =>
      'Rain is coming and the gutters are clogged.';

  @override
  String get req_c2_clogged_gutters_a => 'Hire a crew';

  @override
  String get req_c2_clogged_gutters_b => 'Neighbours clean up';

  @override
  String get req_c2_water_tower_text => 'The water tower needs fresh paint.';

  @override
  String get req_c2_water_tower_a => 'Paint it bright';

  @override
  String get req_c2_water_tower_b => 'Leave it rusty';

  @override
  String get req_c2_storm_closing_text =>
      'A storm is coming. Shops ask to close early.';

  @override
  String get req_c2_storm_closing_a => 'Stay open late';

  @override
  String get req_c2_storm_closing_b => 'Close and secure';

  @override
  String get req_c2_siren_order_text =>
      'The workshop offers to build storm sirens.';

  @override
  String get req_c2_siren_order_a => 'Order the sirens';

  @override
  String get req_c2_siren_order_b => 'Keep the coins';

  @override
  String get req_c2_park_lanterns_text =>
      'Parents want lanterns for evening walks.';

  @override
  String get req_c2_park_lanterns_a => 'Hang lanterns';

  @override
  String get req_c2_park_lanterns_b => 'Allow night stalls';

  @override
  String get req_c2_school_leak_text =>
      'The school roof leaks after every rain.';

  @override
  String get req_c2_school_leak_a => 'Fix the roof';

  @override
  String get req_c2_school_leak_b => 'Teach in the library';

  @override
  String get req_c2_sorting_bins_text =>
      'The waste depot suggests sorting bins.';

  @override
  String get req_c2_sorting_bins_a => 'Buy sorting bins';

  @override
  String get req_c2_sorting_bins_b => 'Sell the scrap';

  @override
  String get req_c2_harvest_stage_text =>
      'The town wants a harvest stage in the square.';

  @override
  String get req_c2_harvest_stage_a => 'Build the stage';

  @override
  String get req_c2_harvest_stage_b => 'Just a picnic';

  @override
  String get req_c2_storm_watch_text =>
      'Volunteers want to practise a storm watch.';

  @override
  String get req_c2_storm_watch_a => 'Run the drill';

  @override
  String get req_c2_storm_watch_b => 'Post a notice';

  @override
  String get req_c3_filter_chimney_text =>
      'Smoke drifts from the factory chimney.';

  @override
  String get req_c3_filter_chimney_a => 'Fit new filters';

  @override
  String get req_c3_filter_chimney_b => 'Run extra shifts';

  @override
  String get req_c3_night_match_text =>
      'Fans fill the stadium for a night match.';

  @override
  String get req_c3_night_match_a => 'Sell more tickets';

  @override
  String get req_c3_night_match_b => 'Free seats for kids';

  @override
  String get req_c3_weekend_sale_text => 'The mall plans a big weekend sale.';

  @override
  String get req_c3_weekend_sale_a => 'Join the sale';

  @override
  String get req_c3_weekend_sale_b => 'Keep prices up';

  @override
  String get req_c3_tour_group_text =>
      'A big tour group needs rooms at the hotel.';

  @override
  String get req_c3_tour_group_a => 'Open every room';

  @override
  String get req_c3_tour_group_b => 'Keep nights calm';

  @override
  String get req_c3_tower_lift_text => 'The tower lift stops at noon.';

  @override
  String get req_c3_tower_lift_a => 'Call the repair crew';

  @override
  String get req_c3_tower_lift_b => 'Use the stairs';

  @override
  String get req_c3_new_lab_text => 'The university asks for a new lab.';

  @override
  String get req_c3_new_lab_a => 'Fund the lab';

  @override
  String get req_c3_new_lab_b => 'Not this year';

  @override
  String get req_c3_student_beds_text =>
      'Students need beds close to the campus.';

  @override
  String get req_c3_student_beds_a => 'Convert old houses';

  @override
  String get req_c3_student_beds_b => 'Let them commute';

  @override
  String get req_c3_campus_fair_text =>
      'Students plan a street fair near campus.';

  @override
  String get req_c3_campus_fair_a => 'Close the avenue';

  @override
  String get req_c3_campus_fair_b => 'Sell stall spots';

  @override
  String get req_c3_hydrants_text =>
      'Firefighters find rusty hydrants in the old streets.';

  @override
  String get req_c3_hydrants_a => 'Replace hydrants';

  @override
  String get req_c3_hydrants_b => 'Check them later';

  @override
  String get req_c3_school_drill_text =>
      'The school wants a fire drill with a real truck.';

  @override
  String get req_c3_school_drill_a => 'Invite the truck';

  @override
  String get req_c3_school_drill_b => 'Drill with whistles';

  @override
  String get req_c3_old_wiring_text =>
      'Old wiring crackles in the oldest street.';

  @override
  String get req_c3_old_wiring_a => 'Rewire the street';

  @override
  String get req_c3_old_wiring_b => 'Post a warning';

  @override
  String get req_c3_dry_lawn_text => 'The park grass is dry as straw.';

  @override
  String get req_c3_dry_lawn_a => 'Water the lawns';

  @override
  String get req_c3_dry_lawn_b => 'Mow and sell hay';

  @override
  String get req_c3_grill_spots_text => 'Families want to grill in the park.';

  @override
  String get req_c3_grill_spots_a => 'Allow grill spots';

  @override
  String get req_c3_grill_spots_b => 'No open flames';

  @override
  String get req_c3_brass_band_text =>
      'The police band wants to march down the avenue.';

  @override
  String get req_c3_brass_band_a => 'Close the avenue';

  @override
  String get req_c3_brass_band_b => 'Play in the square';

  @override
  String get req_c3_rush_hour_text =>
      'Rush hour jams the avenue every evening.';

  @override
  String get req_c3_rush_hour_a => 'Add traffic lights';

  @override
  String get req_c3_rush_hour_b => 'Hire a traffic guard';

  @override
  String get req_c3_peak_power_text => 'City power use hits a new peak.';

  @override
  String get req_c3_peak_power_a => 'Dim the street lights';

  @override
  String get req_c3_peak_power_b => 'Buy extra power';

  @override
  String get req_c3_water_pumps_text =>
      'Water pressure drops on the top floors.';

  @override
  String get req_c3_water_pumps_a => 'Install pumps';

  @override
  String get req_c3_water_pumps_b => 'Ration at night';

  @override
  String get req_c3_shelter_shelves_text =>
      'The shelter runs low on blankets and lamps.';

  @override
  String get req_c3_shelter_shelves_a => 'Fill the shelves';

  @override
  String get req_c3_shelter_shelves_b => 'Ask for donations';

  @override
  String get req_c3_roof_gardens_text =>
      'Residents dream of gardens on the roofs.';

  @override
  String get req_c3_roof_gardens_a => 'Fund roof gardens';

  @override
  String get req_c3_roof_gardens_b => 'Rent roofs to shops';

  @override
  String get req_c3_extra_truck_text =>
      'The fire chief wants one more truck before the dry season.';

  @override
  String get req_c3_extra_truck_a => 'Buy the truck';

  @override
  String get req_c3_extra_truck_b => 'Wait a season';

  @override
  String get req_c3_old_quarter_text =>
      'The old quarter and the new towers both want money.';

  @override
  String get req_c3_old_quarter_a => 'Restore old quarter';

  @override
  String get req_c3_old_quarter_b => 'Expand the towers';

  @override
  String get reqTitle => 'A neighbour asks';

  @override
  String reqEffectCoins(String n) {
    return '+$n coins';
  }

  @override
  String reqEffectGems(String n) {
    return '+$n gems';
  }

  @override
  String reqEffectMood(String n) {
    return 'Mood +$n';
  }

  @override
  String reqEffectBoost(String pct, String min) {
    return 'Income $pct for $min min';
  }

  @override
  String reqCostCoins(String n) {
    return 'Costs $n coins';
  }

  @override
  String get reqMarker => 'A neighbour wants to talk';

  @override
  String levelGateNeeds(int n) {
    return 'Build $n more in the village';
  }

  @override
  String get incident_fire => 'Fire';

  @override
  String get incident_leak => 'Water leak';

  @override
  String get incident_blackout => 'Blackout';

  @override
  String get incident_sickness => 'Sick residents';

  @override
  String get crew_general => 'Crew';

  @override
  String get crew_fire => 'Fire crew';

  @override
  String get crew_repair => 'Repair crew';

  @override
  String get crew_medical => 'Medical crew';

  @override
  String emgIncident(String kind) {
    return '$kind: send a crew';
  }

  @override
  String get emgCrewsBusy => 'All crews are busy';

  @override
  String get emgSendCrew => 'Send a crew';

  @override
  String emgIncidentLost(String kind, String coins) {
    return '$kind not stopped: -$coins';
  }

  @override
  String emgIncidentSaved(String kind, String coins) {
    return '$kind handled: +$coins';
  }

  @override
  String finaleWave(String n, String total) {
    return 'Wave $n of $total';
  }

  @override
  String finalePrep(String n, String picked) {
    return 'Prepare: pick $n of 4 ($picked/$n)';
  }

  @override
  String get finalePickParcel => 'Tap a building';

  @override
  String get finaleOptBarrier => 'Barriers';

  @override
  String get finaleOptGenerator => 'Backup power';

  @override
  String get finaleOptCrew => 'Crew';

  @override
  String get finaleOptShelter => 'Shelter';

  @override
  String get finaleDescBarrier =>
      'A building and its neighbours: hits there do only light damage.';

  @override
  String get finaleDescGenerator => 'One building is safe: nothing can hit it.';

  @override
  String get finaleDescCrew => 'One more crew for the waves.';

  @override
  String get finaleDescShelter =>
      'Residents are safe: half the mood loss, faster repairs.';

  @override
  String get finaleDescDefault => 'Pick 2 preparations, then press Ready.';

  @override
  String get finaleReady => 'Ready';

  @override
  String get finaleResultTitle => 'The storm is over';

  @override
  String finaleResultSaved(String saved, String total) {
    return '$saved of $total hits stopped';
  }

  @override
  String finaleResultReward(String coins) {
    return 'Reward: $coins';
  }

  @override
  String get finaleResultOk => 'Continue';

  @override
  String finaleStars(String n) {
    return '$n stars';
  }

  @override
  String get councilBranch_economy => 'Economy';

  @override
  String get councilBranch_building => 'Building';

  @override
  String get councilBranch_services => 'Services';

  @override
  String get councilBranch_crisis => 'Crisis';

  @override
  String get councilBranch_people => 'People';

  @override
  String get councilBranch_legacy => 'Legacy';

  @override
  String get councilNode_eco_income_1_name => 'Market Days';

  @override
  String councilNode_eco_income_1_desc(String v) {
    return 'Income +$v% per level.';
  }

  @override
  String get councilNode_eco_income_2_name => 'Trade Fair';

  @override
  String councilNode_eco_income_2_desc(String v) {
    return 'Income +$v% per level.';
  }

  @override
  String get councilNode_eco_income_3_name => 'Golden Ledger';

  @override
  String councilNode_eco_income_3_desc(String v) {
    return 'Income +$v% per level.';
  }

  @override
  String get councilNode_eco_offline_name => 'Night Shift';

  @override
  String councilNode_eco_offline_desc(String v) {
    return 'Offline earnings last $v more hours per level.';
  }

  @override
  String get councilNode_eco_collect_name => 'Tip Jar';

  @override
  String councilNode_eco_collect_desc(String v) {
    return 'Every bubble you collect pays +$v% per level.';
  }

  @override
  String get councilNode_eco_start_name => 'Seed Money';

  @override
  String councilNode_eco_start_desc(String v) {
    return 'Each new city starts with +$v% coins per level.';
  }

  @override
  String get councilNode_bld_discount_1_name => 'Bulk Bricks';

  @override
  String councilNode_bld_discount_1_desc(String v) {
    return 'New buildings cost $v% less per level.';
  }

  @override
  String get councilNode_bld_discount_2_name => 'Friendly Builders';

  @override
  String councilNode_bld_discount_2_desc(String v) {
    return 'New buildings cost $v% less per level.';
  }

  @override
  String get councilNode_bld_adjacency_1_name => 'Good Neighbours';

  @override
  String councilNode_bld_adjacency_1_desc(String v) {
    return 'Good neighbours help $v% more per level.';
  }

  @override
  String get councilNode_bld_adjacency_2_name => 'Garden Streets';

  @override
  String councilNode_bld_adjacency_2_desc(String v) {
    return 'Good neighbours help $v% more per level.';
  }

  @override
  String get councilNode_bld_upgrade_name => 'Renovation Loans';

  @override
  String councilNode_bld_upgrade_desc(String v) {
    return 'Upgrades cost $v% less per level.';
  }

  @override
  String get councilNode_bld_relocate_name => 'Moving Day';

  @override
  String councilNode_bld_relocate_desc(String v) {
    return '$v free building move per day, per level.';
  }

  @override
  String get councilNode_svc_range_1_name => 'Longer Pipes';

  @override
  String councilNode_svc_range_1_desc(String v) {
    return 'Every service covers $v% more per level.';
  }

  @override
  String get councilNode_svc_range_2_name => 'Wide Network';

  @override
  String councilNode_svc_range_2_desc(String v) {
    return 'Every service covers $v% more per level.';
  }

  @override
  String get councilNode_svc_upkeep_name => 'Thrifty Upkeep';

  @override
  String councilNode_svc_upkeep_desc(String v) {
    return 'Service upkeep costs $v% less per level.';
  }

  @override
  String get councilNode_svc_transport_name => 'Express Lanes';

  @override
  String councilNode_svc_transport_desc(String v) {
    return 'Traffic jams ease by $v% per level.';
  }

  @override
  String get councilNode_svc_districts_name => 'District Offices';

  @override
  String councilNode_svc_districts_desc(String v) {
    return '$v more district manager seat per level.';
  }

  @override
  String get councilNode_svc_managers_name => 'Seasoned Managers';

  @override
  String councilNode_svc_managers_desc(String v) {
    return 'Managers give $v% more per level.';
  }

  @override
  String get councilNode_cr_warning_name => 'Early Sirens';

  @override
  String councilNode_cr_warning_desc(String v) {
    return 'Disaster warnings last $v s longer per level.';
  }

  @override
  String get councilNode_cr_damage_1_name => 'Storm Shutters';

  @override
  String councilNode_cr_damage_1_desc(String v) {
    return 'Disasters do $v% less damage per level.';
  }

  @override
  String get councilNode_cr_damage_2_name => 'Reinforced Roofs';

  @override
  String councilNode_cr_damage_2_desc(String v) {
    return 'Disasters do $v% less damage per level.';
  }

  @override
  String get councilNode_cr_crews_name => 'Quick Crews';

  @override
  String councilNode_cr_crews_desc(String v) {
    return 'Crews drive and work $v% faster per level.';
  }

  @override
  String get councilNode_cr_free_fix_name => 'Rapid Response';

  @override
  String councilNode_cr_free_fix_desc(String v) {
    return '$v incident is put out instantly each day, per level.';
  }

  @override
  String get councilNode_cr_recovery_name => 'Quick Recovery';

  @override
  String councilNode_cr_recovery_desc(String v) {
    return 'Damaged buildings recover $v% faster per level.';
  }

  @override
  String get councilNode_ppl_requests_name => 'Open Door';

  @override
  String councilNode_ppl_requests_desc(String v) {
    return 'Thank-you gifts from neighbours are $v% bigger per level.';
  }

  @override
  String get councilNode_ppl_patience_name => 'Open Ears';

  @override
  String councilNode_ppl_patience_desc(String v) {
    return 'Neighbours come by $v% sooner per level.';
  }

  @override
  String get councilNode_ppl_satisfaction_name => 'Festival Spirit';

  @override
  String councilNode_ppl_satisfaction_desc(String v) {
    return 'Happiness +$v% per level.';
  }

  @override
  String get councilNode_ppl_decor_name => 'Flower Boxes';

  @override
  String councilNode_ppl_decor_desc(String v) {
    return '$v more decor spots per level.';
  }

  @override
  String get councilNode_ppl_region_name => 'Sister Cities';

  @override
  String councilNode_ppl_region_desc(String v) {
    return 'The region income bonus is $v% bigger per level.';
  }

  @override
  String get councilNode_ppl_challenge_name => 'Daily Cheer';

  @override
  String councilNode_ppl_challenge_desc(String v) {
    return 'Challenge rewards +$v% per level.';
  }

  @override
  String get councilNode_leg_stars_name => 'Town Chronicle';

  @override
  String councilNode_leg_stars_desc(String v) {
    return 'Stars of a finished term +$v% per level.';
  }

  @override
  String get councilNode_leg_charter_name => 'Founding Charter';

  @override
  String councilNode_leg_charter_desc(String v) {
    return '$v more charter slot per level.';
  }

  @override
  String get councilNode_leg_landmark_name => 'Master Mason';

  @override
  String councilNode_leg_landmark_desc(String v) {
    return 'Landmarks cost $v% less per level.';
  }

  @override
  String get councilTitle => 'City Council';

  @override
  String councilStarsAvailable(int n) {
    return '$n stars to spend';
  }

  @override
  String get councilStarsHint =>
      'Earn stars by finishing cities and their goals.';

  @override
  String councilLevel(int n, int max) {
    return 'Level $n of $max';
  }

  @override
  String get councilBuy => 'Buy';

  @override
  String get councilMaxed => 'Maxed';

  @override
  String get councilGift => 'Gift from your old upgrades';

  @override
  String councilLockedPrereq(String name, int n) {
    return 'Needs $name level $n';
  }

  @override
  String councilLockedTerm(int n) {
    return 'Needs $n finished terms';
  }

  @override
  String get councilLockedLater => 'Opens in a later update';

  @override
  String councilNeedStars(int n) {
    return 'Needs $n more stars';
  }

  @override
  String councilBoughtToast(String name, int n) {
    return '$name is now level $n';
  }

  @override
  String get councilRespec => 'Refund my stars';

  @override
  String councilRespecAsk(int n) {
    return 'Refund $n stars and reset your purchases? Free levels from your old save stay.';
  }

  @override
  String get councilRespecYes => 'Refund';

  @override
  String get councilRespecNo => 'Keep';

  @override
  String councilRespecDone(int n) {
    return '$n stars refunded';
  }

  @override
  String get councilNothingToRefund => 'Nothing to refund yet';

  @override
  String get hubTabRegion => 'Region';

  @override
  String get regionTitle => 'The Region';

  @override
  String regionStarsTotal(int n, int max) {
    return '$n of $max stars';
  }

  @override
  String regionIncomeBonus(String pct) {
    return '+$pct% income in every city';
  }

  @override
  String get regionCity_village_name => 'Village';

  @override
  String get regionCity_town_name => 'Town';

  @override
  String get regionCity_city_name => 'City';

  @override
  String get regionCity_harbor_name => 'Harbour';

  @override
  String get regionCity_green_city_name => 'Green Valley';

  @override
  String get regionMastery_village_finale_3 => 'Get 3 stars in the flood';

  @override
  String get regionMastery_town_finale_3 => 'Get 3 stars in the storm';

  @override
  String get regionMastery_city_no_factory_beside_home =>
      'No factory next to a home';

  @override
  String get regionMastery_harbor_contracts_on_time =>
      'Deliver every contract on time';

  @override
  String get regionMastery_green_city_carbon_neutral =>
      'End with a clean carbon balance';

  @override
  String get regionStarFinish => 'Finish the city';

  @override
  String get regionStarGoals => 'Reach every city goal';

  @override
  String get regionStarMastery => 'Mastery';

  @override
  String regionUnlockNeeds(int n) {
    return 'Needs $n more stars';
  }

  @override
  String get regionNeedsPrev => 'Finish the city before it first';

  @override
  String get regionComingSoon => 'Coming soon';

  @override
  String get regionHere => 'You are here';

  @override
  String get regionFinished => 'Finished';

  @override
  String get regionLocked => 'Locked';

  @override
  String get regionMilestonesTitle => 'Region rewards';

  @override
  String regionMilestoneStars(int n) {
    return '$n stars';
  }

  @override
  String regionMilestoneGems(int n) {
    return '+$n gems';
  }

  @override
  String get regionClaim => 'Claim';

  @override
  String get regionClaimed => 'Claimed';

  @override
  String regionClaimToast(int n) {
    return '+$n gems';
  }

  @override
  String regionStarsToast(int n) {
    return 'New city stars: +$n';
  }

  @override
  String get decor_tree_pack_name => 'Tree pack';

  @override
  String get decor_fountain_name => 'Fountain';

  @override
  String get decor_flag_pack_name => 'Flag pack';

  @override
  String get decor_garden_arch_name => 'Garden arch';

  @override
  String get decor_golden_statue_name => 'Golden statue';

  @override
  String cityDisasterSurvived(String state, int n) {
    return '$state ($n survived)';
  }

  @override
  String councilRowSemantics(String name, int n, int max) {
    return 'Council upgrade $name, level $n of $max';
  }

  @override
  String get autoCollectActivateShort => 'Unlock';

  @override
  String get offlineGateText =>
      'No internet connection. Connect to play your city.';

  @override
  String get offlineGateRetry => 'Retry';

  @override
  String get hubTabChallenges => 'Challenges';

  @override
  String get hubTabLandmarks => 'Landmarks';

  @override
  String get challengeTitle => 'Daily challenges';

  @override
  String challengeStreak(int n) {
    return 'Streak: $n days';
  }

  @override
  String get challengeStreakHint =>
      'Finish all three each day. Bonus at 3 and 7 days in a row.';

  @override
  String get challengeClaim => 'Claim';

  @override
  String get challengeClaimed => 'Claimed';

  @override
  String challengeDoubleAd(String reward) {
    return 'Double: $reward';
  }

  @override
  String challengeRewardGems(int n) {
    return '$n gems';
  }

  @override
  String challengeRewardCoinHours(int n) {
    return '$n h of income';
  }

  @override
  String challengeRewardDecor(String name) {
    return 'Decor: $name';
  }

  @override
  String challengeStreakBonus(String reward) {
    return 'Streak bonus: $reward';
  }

  @override
  String challengeProgress(String a, String b) {
    return '$a / $b';
  }

  @override
  String challengeChip(String text) {
    return 'Daily: $text';
  }

  @override
  String get challengeNone => 'New challenges arrive tomorrow.';

  @override
  String challengeDaily_collect_bubbles(int n) {
    return 'Collect $n bubbles';
  }

  @override
  String challengeDaily_play_minutes(int n) {
    return 'Play for $n minutes';
  }

  @override
  String challengeDaily_finish_quests(int n) {
    return 'Finish $n goals';
  }

  @override
  String challengeDaily_upgrade_buildings(int n) {
    return 'Upgrade buildings $n times';
  }

  @override
  String challengeDaily_place_buildings(int n) {
    return 'Build $n new buildings';
  }

  @override
  String challengeDaily_good_adjacency(int n) {
    return 'Place $n buildings next to good neighbours';
  }

  @override
  String challengeDaily_move_buildings(int n) {
    return 'Move $n buildings to a better spot';
  }

  @override
  String challengeDaily_answer_requests(int n) {
    return 'Answer $n citizen requests';
  }

  @override
  String challengeDaily_reach_satisfaction(int n) {
    return 'Reach $n satisfaction';
  }

  @override
  String challengeDaily_happy_streak(int n) {
    return 'Make $n wise choices in requests';
  }

  @override
  String challengeDaily_fix_incidents(int n) {
    return 'Fix $n incidents with your crews';
  }

  @override
  String challengeDaily_dispatch_crews(int n) {
    return 'Send crews out $n times';
  }

  @override
  String challengeDaily_clear_alerts(int n) {
    return 'Clear $n city alerts';
  }

  @override
  String challengeDaily_earn_coin_hours(int n) {
    return 'Earn $n hours of income';
  }

  @override
  String challengeDaily_build_services(int n) {
    return 'Build $n service buildings';
  }

  @override
  String get challengeWeeklyTitle => 'Weekly sprint';

  @override
  String get challengeWeekly_small_village => 'Small village week';

  @override
  String get challengeWeekly_no_factories => 'Clean air week';

  @override
  String get challengeWeekly_tight_budget => 'Tight budget week';

  @override
  String get challengeWeekly_rainy_week => 'Rainy week';

  @override
  String get challengeWeekly_services_first => 'Services first';

  @override
  String get challengeWeekly_neighbors_matter => 'Good neighbours week';

  @override
  String get challengeWeekly_hill_town => 'Hill town week';

  @override
  String get challengeWeekly_market_town => 'Market town week';

  @override
  String challengeSprintGoal_population(String n) {
    return 'Grow to $n residents';
  }

  @override
  String challengeSprintGoal_happiness(String n) {
    return 'Raise happiness to $n';
  }

  @override
  String challengeSprintGoal_income_per_sec(String n) {
    return 'Reach $n coins per second';
  }

  @override
  String challengeSprintGoal_service_coverage_pct(String n) {
    return 'Raise service coverage to $n%';
  }

  @override
  String challengeSprintGoal_good_adjacency_count(String n) {
    return 'Have $n buildings with good neighbours';
  }

  @override
  String challengeSprintIdle(int m) {
    return 'Reach the week\'s goal within $m minutes of play. The goal is set when you start.';
  }

  @override
  String get challengeSprintStart => 'Start sprint';

  @override
  String challengeSprintTimeLeft(String t) {
    return 'Time left $t';
  }

  @override
  String challengeSprintWon(int n) {
    return 'Sprint won: $n of 3 stars!';
  }

  @override
  String get challengeSprintLost => 'Time is up. Try again.';

  @override
  String challengeSprintBest(int n) {
    return 'Best this week: $n of 3 stars';
  }

  @override
  String get challengeSprintOk => 'OK';

  @override
  String get challengeDecorTitle => 'Decor collection';

  @override
  String get challengeDecorEmpty => 'Win weekly sprints to collect decor.';

  @override
  String get decor_oak_grove_name => 'Oak grove';

  @override
  String get decor_rose_garden_name => 'Rose garden';

  @override
  String get decor_lantern_row_name => 'Lantern row';

  @override
  String get decor_pond_name => 'Pond';

  @override
  String get decor_clock_post_name => 'Clock post';

  @override
  String get decor_kite_flags_name => 'Kite flags';

  @override
  String get decor_bandstand_name => 'Bandstand';

  @override
  String get decor_bench_set_name => 'Bench set';

  @override
  String get landmark_town_clock_tower_name => 'Clock tower';

  @override
  String get landmark_town_clock_tower_aura =>
      'Residents everywhere are a little happier.';

  @override
  String get landmark_grand_fountain_name => 'Grand fountain';

  @override
  String get landmark_grand_fountain_aura =>
      'Good answers to requests pay more.';

  @override
  String get landmark_lighthouse_name => 'Lighthouse';

  @override
  String get landmark_lighthouse_aura =>
      'Every disaster warning comes earlier.';

  @override
  String get landmark_old_library_name => 'Old library';

  @override
  String get landmark_old_library_aura =>
      'Cheaper upgrades and bigger challenge rewards.';

  @override
  String get landmark_botanical_garden_name => 'Botanical garden';

  @override
  String get landmark_botanical_garden_aura =>
      'Happier residents and faster recovery after a disaster.';

  @override
  String get landmark_observatory_name => 'Observatory';

  @override
  String get landmark_observatory_aura =>
      'Bigger collections and longer earnings while you are away.';

  @override
  String get landmark_central_station_name => 'Central station';

  @override
  String get landmark_central_station_aura =>
      'Smoother traffic and more income.';

  @override
  String get landmark_science_museum_name => 'Science museum';

  @override
  String get landmark_science_museum_aura => 'New buildings cost less.';

  @override
  String get landmark_sky_bridge_name => 'Sky bridge';

  @override
  String get landmark_sky_bridge_aura => 'Services reach farther.';

  @override
  String get landmark_solar_tower_name => 'Solar tower';

  @override
  String get landmark_solar_tower_aura => 'Lower upkeep and more income.';

  @override
  String get landmark_harbor_monument_name => 'Harbor monument';

  @override
  String get landmark_harbor_monument_aura => 'More income in every city.';

  @override
  String get landmark_wind_garden_name => 'Wind garden';

  @override
  String get landmark_wind_garden_aura => 'Disasters do less damage.';

  @override
  String get landmark_grand_market_hall_name => 'Grand market hall';

  @override
  String get landmark_grand_market_hall_aura =>
      'Finished cities pay more to the region.';

  @override
  String get landmark_mayors_hall_name => 'Mayor\'s hall';

  @override
  String get landmark_mayors_hall_aura =>
      'Crews work faster and requests pay more.';

  @override
  String get landmark_star_plaza_name => 'Star plaza';

  @override
  String get landmark_star_plaza_aura => 'Every new term earns extra stars.';

  @override
  String get landmark_eternal_arch_name => 'Eternal arch';

  @override
  String get landmark_eternal_arch_aura =>
      'Good neighbours count more and landmarks cost less.';

  @override
  String get landmarksTitle => 'Landmarks';

  @override
  String get landmarksIntro =>
      'Great buildings for the whole region. Their bonus works in every city and stays across new terms.';

  @override
  String landmarkStage(int n, int m) {
    return 'Stage $n of $m';
  }

  @override
  String landmarkBuilding(String t) {
    return 'Building, $t left';
  }

  @override
  String landmarkLockedStars(int n) {
    return 'Needs $n stars';
  }

  @override
  String landmarkStart(int n) {
    return 'Build stage $n';
  }

  @override
  String landmarkCostCoins(String coins) {
    return '$coins coins';
  }

  @override
  String landmarkCostBoth(String coins, int gems) {
    return '$coins coins + $gems gems';
  }

  @override
  String landmarkBuildTime(String t) {
    return 'Takes $t of play';
  }

  @override
  String get landmarkComplete => 'Complete';

  @override
  String landmarkSpeedGems(int n) {
    return 'Finish now: $n gems';
  }

  @override
  String landmarkSpeedAd(int m) {
    return 'Skip $m min';
  }

  @override
  String get landmarkNeedGems => 'Not enough gems';

  @override
  String get landmarkBusy => 'Two projects at a time. Finish one first.';

  @override
  String landmarkStageToast(String name, int n) {
    return '$name: stage $n finished!';
  }

  @override
  String landmarkCompleteToast(String name) {
    return '$name is complete!';
  }

  @override
  String get landmarkRegionStrip => 'Landmarks of the region';

  @override
  String get landmarkRegionNone =>
      'No landmark yet. Build one from the Landmarks tab.';

  @override
  String get newTermCardTitle => 'New term';

  @override
  String get newTermCardLocked => 'Finish every city to open a new term.';

  @override
  String get newTermCardReady =>
      'Every city is done. Start a new term and keep what you earned.';

  @override
  String newTermCardTerms(String pct, int n) {
    return 'Terms completed: $n, permanent income $pct';
  }

  @override
  String get newTermOpen => 'Plan the new term';

  @override
  String get newTermTitle => 'A new term';

  @override
  String get newTermKeepsTitle => 'You keep';

  @override
  String get newTermKeepsBody =>
      'Council levels, stars, gems, decor, landmarks, achievements and your history.';

  @override
  String get newTermResetsTitle => 'Starts over';

  @override
  String get newTermResetsBody =>
      'Coins, the cities and their buildings, quests and records.';

  @override
  String newTermStars(int stars, int region, int bonus) {
    return 'This term banks $stars stars ($region from the cities, $bonus for finishing).';
  }

  @override
  String newTermPermanent(String before, String after) {
    return 'Permanent income: $before now, $after after this term.';
  }

  @override
  String get newTermCharterTitle => 'Choose conditions (optional)';

  @override
  String get newTermCharterHint =>
      'Harder conditions pay more stars at the end of the term.';

  @override
  String newTermCharterSlots(int used, int max) {
    return 'Conditions: $used of $max';
  }

  @override
  String newTermCharterReward(String pct) {
    return 'Bonus stars: $pct';
  }

  @override
  String newTermCharterRewardChip(String pct) {
    return '$pct';
  }

  @override
  String get newTermConflict =>
      'Cannot be combined with another chosen condition.';

  @override
  String get newTermFull => 'All condition slots are used.';

  @override
  String get newTermStart => 'Start the new term';

  @override
  String get newTermCancel => 'Not now';

  @override
  String get newTermConfirmTitle => 'Start over?';

  @override
  String get newTermConfirmBody =>
      'Your cities and coins reset. What you keep stays. This cannot be undone.';

  @override
  String newTermStartedToast(int stars) {
    return 'New term started. +$stars stars banked.';
  }

  @override
  String get charter_scarce_water_name => 'Scarce water';

  @override
  String charter_scarce_water_desc(String pct) {
    return 'Water plants give $pct% less.';
  }

  @override
  String get charter_fewer_plots_name => 'Fewer plots';

  @override
  String charter_fewer_plots_desc(String pct) {
    return 'Land costs $pct% more.';
  }

  @override
  String get charter_more_incidents_name => 'More incidents';

  @override
  String charter_more_incidents_desc(String pct) {
    return 'Incidents appear $pct% faster.';
  }

  @override
  String get charter_stormy_season_name => 'Stormy season';

  @override
  String charter_stormy_season_desc(String pct) {
    return 'Disasters hurt $pct% more.';
  }

  @override
  String get charter_pricey_materials_name => 'Pricey materials';

  @override
  String charter_pricey_materials_desc(String pct) {
    return 'Building costs $pct% more.';
  }

  @override
  String get charter_slow_economy_name => 'Slow economy';

  @override
  String charter_slow_economy_desc(String pct) {
    return 'Income is $pct% lower.';
  }

  @override
  String get charter_picky_residents_name => 'Picky residents';

  @override
  String charter_picky_residents_desc(String pct) {
    return 'Thanks for answered requests pay $pct% less.';
  }

  @override
  String get charter_power_shortage_name => 'Power shortage';

  @override
  String charter_power_shortage_desc(String pct) {
    return 'Power plants give $pct% less.';
  }

  @override
  String get charter_tight_budget_name => 'Tight budget';

  @override
  String charter_tight_budget_desc(String pct) {
    return 'Each city starts with $pct% fewer coins.';
  }

  @override
  String get charter_slow_crews_name => 'Slow crews';

  @override
  String charter_slow_crews_desc(String pct) {
    return 'Crews work $pct% slower.';
  }

  @override
  String get charter_grumpy_city_name => 'Grumpy city';

  @override
  String charter_grumpy_city_desc(String pct) {
    return 'Each city starts $pct% less happy.';
  }

  @override
  String get charter_no_helpers_name => 'No helpers';

  @override
  String charter_no_helpers_desc(String pct) {
    return 'Managers give no income boost.';
  }

  @override
  String get charter_short_warning_name => 'Short warning';

  @override
  String charter_short_warning_desc(String pct) {
    return 'Disaster warnings are $pct% shorter.';
  }

  @override
  String get charter_costly_upkeep_name => 'Costly upkeep';

  @override
  String charter_costly_upkeep_desc(String pct) {
    return 'Service upkeep costs $pct% more.';
  }

  @override
  String get districtMgrTitle => 'District managers';

  @override
  String districtMgrSeats(int used, int max) {
    return 'Seats: $used of $max';
  }

  @override
  String districtMgrEffect(String pct) {
    return 'A seated manager makes the shops of his district earn $pct% more and its services reach $pct% further.';
  }

  @override
  String get districtMgrEmptySeat => 'Empty. Tap to seat a manager.';

  @override
  String districtMgrPick(String district) {
    return 'Seat a manager in $district';
  }

  @override
  String get districtMgrRemove => 'Empty the seat';

  @override
  String get districtMgrFull => 'All seats are used. Empty one first.';

  @override
  String districtMgrElsewhere(String district) {
    return 'Sits in $district';
  }

  @override
  String challengeDecorSpots(int used, int max, String pct) {
    return 'Decor spots: $used of $max. Each shown piece adds $pct% happiness.';
  }

  @override
  String get challengeDecorHint =>
      'Tap a piece to show it on a spot, tap again to take it off.';

  @override
  String get challengeDecorFull => 'All spots are used. Take one off first.';

  @override
  String finaleRetryBonusAd(int n) {
    return 'Watch an ad: retry with $n extra preparation pick';
  }

  @override
  String finaleRetryBonusReady(int n) {
    return 'Retry bonus ready: $n extra preparation pick on the next try.';
  }

  @override
  String offlineDoubleReward(String amount) {
    return 'Watch an ad: get $amount more';
  }

  @override
  String get mayorAch_builder_name => 'Master Builder';

  @override
  String mayorAch_builder_desc(String target) {
    return 'Build $target buildings.';
  }

  @override
  String get mayorAch_upgrader_name => 'Upgrader';

  @override
  String mayorAch_upgrader_desc(String target) {
    return 'Upgrade buildings $target times.';
  }

  @override
  String get mayorAch_bubbles_name => 'Bubble Catcher';

  @override
  String mayorAch_bubbles_desc(String target) {
    return 'Tap $target coin bubbles.';
  }

  @override
  String get mayorAch_flawless_name => 'Flawless Rescue';

  @override
  String mayorAch_flawless_desc(String target) {
    return 'Finish $target disasters with 3 stars.';
  }

  @override
  String get mayorAch_survivor_name => 'Storm Veteran';

  @override
  String mayorAch_survivor_desc(String target) {
    return 'Get through $target disasters.';
  }

  @override
  String get mayorAch_founder_name => 'City Founder';

  @override
  String mayorAch_founder_desc(String target) {
    return 'Finish $target cities.';
  }

  @override
  String get mayorAch_landmarks_name => 'Landmark Lover';

  @override
  String mayorAch_landmarks_desc(String target) {
    return 'Complete $target landmarks.';
  }

  @override
  String get mayorAch_habit_name => 'Daily Habit';

  @override
  String mayorAch_habit_desc(String target) {
    return 'Reach a $target-day challenge streak.';
  }

  @override
  String get mayorAch_challenger_name => 'Challenger';

  @override
  String mayorAch_challenger_desc(String target) {
    return 'Complete $target daily challenges.';
  }

  @override
  String get mayorAch_weekly_name => 'Weekly Champion';

  @override
  String mayorAch_weekly_desc(String target) {
    return 'Complete $target weekly challenges.';
  }

  @override
  String get mayorAch_neighbours_name => 'Good Neighbours';

  @override
  String mayorAch_neighbours_desc(String target) {
    return 'Make $target neighbour bonuses.';
  }

  @override
  String get mayorAch_reelected_name => 'Re-elected';

  @override
  String mayorAch_reelected_desc(String target) {
    return 'Serve $target terms.';
  }

  @override
  String get mayorAch_happytown_name => 'Happy Town';

  @override
  String mayorAch_happytown_desc(String target) {
    return 'Keep satisfaction high for $target minutes.';
  }

  @override
  String get mayorAch_crowd_name => 'Growing Crowd';

  @override
  String mayorAch_crowd_desc(String target) {
    return 'Reach a population of $target.';
  }

  @override
  String get mayorAch_stars_name => 'Star Collector';

  @override
  String mayorAch_stars_desc(String target) {
    return 'Earn $target stars.';
  }

  @override
  String get mayorAch_council_name => 'Council Voice';

  @override
  String mayorAch_council_desc(String target) {
    return 'Buy $target council levels.';
  }

  @override
  String get mayorAch_host_name => 'Host With Style';

  @override
  String mayorAch_host_desc(String target) {
    return 'Serve $target VIP guests.';
  }

  @override
  String get mayorAch_goldrush_name => 'Gold Rush';

  @override
  String mayorAch_goldrush_desc(String target) {
    return 'Collect $target golden bubbles.';
  }

  @override
  String get mayorAch_combo_name => 'Combo Master';

  @override
  String mayorAch_combo_desc(String target) {
    return 'Reach a combo of $target.';
  }

  @override
  String get mayorAch_dedicated_name => 'Dedicated Mayor';

  @override
  String mayorAch_dedicated_desc(String target) {
    return 'Play for $target minutes.';
  }

  @override
  String get mayorAch_regular_name => 'Regular';

  @override
  String mayorAch_regular_desc(String target) {
    return 'Play on $target different days.';
  }

  @override
  String get mayorAch_neverMiss_name => 'Never Miss a Day';

  @override
  String mayorAch_neverMiss_desc(String target) {
    return 'Reach a $target-day calendar streak.';
  }

  @override
  String get mayorAch_keeper_name => 'Calendar Keeper';

  @override
  String mayorAch_keeper_desc(String target) {
    return 'Claim $target calendar days.';
  }

  @override
  String get mayorAch_welcome_name => 'Welcome Committee';

  @override
  String mayorAch_welcome_desc(String target) {
    return 'Greet $target city visitors.';
  }

  @override
  String get mayorAch_solver_name => 'Problem Solver';

  @override
  String mayorAch_solver_desc(String target) {
    return 'Solve $target city problems.';
  }

  @override
  String get mayorAch_districts_name => 'District Chief';

  @override
  String mayorAch_districts_desc(String target) {
    return 'Open $target districts.';
  }

  @override
  String get mayorAch_decorator_name => 'Decorator';

  @override
  String mayorAch_decorator_desc(String target) {
    return 'Show $target decor pieces.';
  }

  @override
  String get mayorAch_beloved_name => 'Beloved Mayor';

  @override
  String mayorAch_beloved_desc(String target) {
    return 'Reach $target points of satisfaction.';
  }

  @override
  String get mayorAch_homes_name => 'Home Sweet Home';

  @override
  String mayorAch_homes_desc(String target) {
    return 'Finish $target house levels.';
  }

  @override
  String get mayorAch_money_name => 'Money Machine';

  @override
  String mayorAch_money_desc(String target) {
    return 'Reach $target digits of income per second.';
  }

  @override
  String get mayorAch_stone_name => 'Stone by Stone';

  @override
  String mayorAch_stone_desc(String target) {
    return 'Finish $target landmark stages.';
  }

  @override
  String get mayorAch_responder_name => 'First Responder';

  @override
  String mayorAch_responder_desc(String target) {
    return 'Call emergency help $target times.';
  }

  @override
  String get mayorRank_newcomer => 'Newcomer';

  @override
  String get mayorRank_volunteer => 'Volunteer';

  @override
  String get mayorRank_clerk => 'Town Clerk';

  @override
  String get mayorRank_councillor => 'Councillor';

  @override
  String get mayorRank_planner => 'City Planner';

  @override
  String get mayorRank_builder => 'Chief Builder';

  @override
  String get mayorRank_steward => 'Steward';

  @override
  String get mayorRank_treasurer => 'Treasurer';

  @override
  String get mayorRank_deputy => 'Deputy Mayor';

  @override
  String get mayorRank_mayor => 'Mayor';

  @override
  String get mayorRank_seniormayor => 'Senior Mayor';

  @override
  String get mayorRank_governor => 'Governor';

  @override
  String get mayorRank_grandmayor => 'Grand Mayor';

  @override
  String get mayorRank_legend => 'Living Legend';

  @override
  String get visitor_inspector_name => 'Inspector';

  @override
  String get visitor_inspector_text =>
      'A city inspector admires your streets and offers a reward.';

  @override
  String get visitor_tourists_name => 'Tourist Group';

  @override
  String get visitor_tourists_text =>
      'A bus of tourists wants to spend money in your town.';

  @override
  String get visitor_foodtruck_name => 'Food Truck';

  @override
  String get visitor_foodtruck_text =>
      'A food truck parks by the square and the smell fills the air.';

  @override
  String get visitor_schooltrip_name => 'School Trip';

  @override
  String get visitor_schooltrip_text =>
      'A class of cheerful children visits the town hall.';

  @override
  String get visitor_band_name => 'Street Band';

  @override
  String get visitor_band_text =>
      'A street band starts playing and the whole town hums along.';

  @override
  String get visitor_filmcrew_name => 'Film Crew';

  @override
  String get visitor_filmcrew_text =>
      'A film crew wants your town as their set.';

  @override
  String get visitor_gardenclub_name => 'Garden Club';

  @override
  String get visitor_gardenclub_text =>
      'The garden club offers to plant flowers along the road.';

  @override
  String get visitor_cyclists_name => 'Cycling Tour';

  @override
  String get visitor_cyclists_text =>
      'A cycling tour rolls in and needs a place to rest.';

  @override
  String get visitor_balloons_name => 'Balloon Seller';

  @override
  String get visitor_balloons_text =>
      'A balloon seller fills the square with colour.';

  @override
  String get mayorTierBronze => 'Bronze';

  @override
  String get mayorTierSilver => 'Silver';

  @override
  String get mayorTierGold => 'Gold';

  @override
  String get mayorAchTitle => 'Achievements';

  @override
  String get mayorRankTitle => 'Mayor rank';

  @override
  String mayorRankUp(String rank) {
    return 'New rank: $rank';
  }

  @override
  String mayorRankPoints(int points) {
    return '$points rank points';
  }

  @override
  String mayorPerkIncome(String mult) {
    return 'Permanent income bonus: $mult';
  }

  @override
  String get mayorPerkSlot => 'Extra daily challenge slot';

  @override
  String mayorPerkOffline(String hours) {
    return 'Longer time away earns income: +$hours h';
  }

  @override
  String get mayorAchClaim => 'Claim';

  @override
  String get mayorAchDouble => 'Double with an ad';

  @override
  String get calendarTitle => 'Mayor\'s calendar';

  @override
  String calendarDay(int day) {
    return 'Day $day';
  }

  @override
  String get calendarClaim => 'Claim today\'s gift';

  @override
  String get calendarClaimed => 'Come back tomorrow';

  @override
  String calendarStreak(int streak) {
    return 'Streak: $streak days';
  }

  @override
  String calendarFreeze(int count) {
    return 'Freeze saved: $count';
  }

  @override
  String get calendarFreezeUsed => 'A freeze kept your streak safe.';

  @override
  String get calendarDropped => 'Your streak dropped a step.';

  @override
  String get calendarRepairAd => 'Save my streak with an ad';

  @override
  String get calendarDouble => 'Double today\'s gift with an ad';

  @override
  String calendarChest(int day) {
    return 'Track chest: day $day';
  }

  @override
  String get calendarTrackTitle => '28-day track';

  @override
  String get visitorChoose => 'Choose a reward';

  @override
  String visitorOptCoins(int minutes) {
    return 'Take $minutes minutes of income now';
  }

  @override
  String visitorOptBoost(String mult, int minutes) {
    return 'Income x$mult for $minutes minutes';
  }

  @override
  String visitorOptSatisfaction(int points) {
    return 'City happiness +$points';
  }

  @override
  String visitorOptGems(int gems) {
    return '$gems gems';
  }

  @override
  String visitorOptStars(int stars) {
    return '$stars council star';
  }

  @override
  String get visitorDouble => 'Double with an ad';

  @override
  String get visitorLater => 'Not now';

  @override
  String get visitorLeft => 'The visitor moved on.';

  @override
  String get hubTabDaily => 'Daily';

  @override
  String get hubTabRank => 'Rank';

  @override
  String get calendarToday => 'Today';

  @override
  String calendarTomorrow(int day) {
    return 'Tomorrow: day $day';
  }

  @override
  String calendarStreakBest(int streak) {
    return 'Best streak: $streak';
  }

  @override
  String calendarMissedDays(int count) {
    return 'Days missed: $count';
  }

  @override
  String get calendarMissedCovered =>
      'A saved freeze covers it. Your streak is safe.';

  @override
  String calendarStreakAfter(int streak) {
    return 'Streak after claiming: $streak';
  }

  @override
  String get calendarRepairHint =>
      'An ad can forgive the missed days. Once every 7 days.';

  @override
  String get calendarRepairDone => 'Missed days forgiven. Streak saved!';

  @override
  String calendarRepairWait(int days) {
    return 'Repair is ready again in $days d';
  }

  @override
  String get calendarChestOpened => 'Track chest opened!';

  @override
  String get calendarFixedNote =>
      'A fixed schedule: the same every week, nothing random.';

  @override
  String calendarDayLabel(int day) {
    return '$day';
  }

  @override
  String retMinutes(int minutes) {
    return '$minutes min of income';
  }

  @override
  String retGotCoins(String amount) {
    return '+$amount coins';
  }

  @override
  String retGotGems(int gems) {
    return '+$gems gems';
  }

  @override
  String retGotStars(int stars) {
    return '+$stars star';
  }

  @override
  String mayorRankNext(String rank) {
    return 'Next rank: $rank';
  }

  @override
  String get mayorRankMax => 'Top rank reached!';

  @override
  String mayorRankPointsLeft(int points) {
    return '$points points to go';
  }

  @override
  String get mayorPerksTitle => 'Rank perks';

  @override
  String get mayorPerkNone => 'No perks yet. Claim medals to rise.';

  @override
  String get mayorAchDone => 'All medals earned';

  @override
  String get mayorClaimAll => 'Claim all';

  @override
  String get mayorMedalsTitle => 'Medals';

  @override
  String get visitorTitle => 'A visitor is here';

  @override
  String visitorStay(int seconds) {
    return 'Leaves in $seconds s';
  }

  @override
  String visitorChip(String name) {
    return 'Visitor: $name';
  }

  @override
  String visitorSecs(int seconds) {
    return '${seconds}s';
  }

  @override
  String get visitorThanks => 'The visitor thanks you!';

  @override
  String get calendarClockBack =>
      'Your phone clock is behind. The calendar waits until the date catches up.';

  @override
  String get shopWatch => 'Watch';

  @override
  String shopToastCoins(String amount) {
    return '+$amount coins!';
  }

  @override
  String shopToastGems(int n) {
    return '+$n gems!';
  }

  @override
  String shopToastDaily(String coins, int gems) {
    return '+$coins coins & +$gems gems!';
  }

  @override
  String get shopWheelBoost => 'Double income (5m)!';

  @override
  String shopDayLabel(int n) {
    return 'D$n';
  }

  @override
  String get buildFreeUpgradeDone => 'All buildings upgraded!';

  @override
  String get buildFreeUpgradeCounted => 'Watch counted';

  @override
  String get momentDistrictTitle => 'New district!';

  @override
  String get momentDistrictBody => 'More room to build and grow.';

  @override
  String get momentLandmarkTitle => 'Landmark complete!';

  @override
  String get momentLandmarkBody => 'Your city has something to be proud of.';

  @override
  String get momentRankTitle => 'New rank!';

  @override
  String get momentRankBody => 'Your medals made you a bigger mayor.';

  @override
  String get tapToContinue => 'Tap to continue';

  @override
  String get termSumTitle => 'Your term in numbers';

  @override
  String get termSumTime => 'Time played';

  @override
  String get termSumCities => 'Cities finished';

  @override
  String get termSumStars => 'Stars earned';

  @override
  String get termSumResidents => 'Most residents';

  @override
  String get termSumRequests => 'Requests answered';

  @override
  String get termSumStorms => 'Storms weathered';

  @override
  String termDurationHm(int h, int m) {
    return '$h h $m min';
  }

  @override
  String termDurationM(int m) {
    return '$m min';
  }

  @override
  String termNextCity(String name) {
    return 'Next term starts in $name';
  }

  @override
  String get termNextHint =>
      'A fresh start, with your council, stars and a lasting income bonus.';

  @override
  String get adNotReadyToast =>
      'That ad is not ready yet. Nothing was lost, try again in a moment.';

  @override
  String get offlineGateHint =>
      'The game needs the internet to run. Check Wi-Fi or mobile data, then tap Retry.';

  @override
  String get offlineGateChecking => 'Checking...';

  @override
  String get offlineGateStill => 'Still no connection. We will keep trying.';

  @override
  String get loadingFailed =>
      'Something went wrong while loading. Please close the game and open it again.';

  @override
  String get termCompleteTitle => 'Term complete!';
}
