// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Rebuild City';

  @override
  String get hapticsLabel => 'الاهتزاز';

  @override
  String adBreakHeadline(String amount) {
    return 'استراحة مكافأة: $amount عملة';
  }

  @override
  String adBreakStarts(int n) {
    return 'يبدأ إعلان قصير بعد $n ث';
  }

  @override
  String get adBreakSkip => 'تخطَّ';

  @override
  String adBreakCelebrate(String amount) {
    return '$amount';
  }

  @override
  String durHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ساعة',
      few: '$n ساعات',
      two: 'ساعتان',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String durMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دقيقة',
      few: '$n دقائق',
      two: 'دقيقتان',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String durSeconds(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ثانية',
      few: '$n ثوان',
      two: 'ثانيتان',
      one: 'ثانية',
    );
    return '$_temp0';
  }

  @override
  String durJoin(String a, String b) {
    return '$a و$b';
  }

  @override
  String get adCoinsLabel => 'مال مجاني';

  @override
  String adCoinsAmount(String amount) {
    return '+$amount';
  }

  @override
  String adCoinsTooltip(String amount) {
    return 'شاهد إعلانًا قصيرًا واحصل على $amount عملة مجانًا';
  }

  @override
  String get adCoinsLoading => 'جارٍ تحميل الإعلان…';

  @override
  String get cameraHint => 'اسحب لتتجول في الخريطة وقرّب بإصبعين';

  @override
  String get buildingBakery => 'مخبز';

  @override
  String get buildingMarket => 'سوق';

  @override
  String get buildingWell => 'بئر';

  @override
  String get buildingSchool => 'مدرسة';

  @override
  String get buildingHospital => 'مستشفى';

  @override
  String stageLabel(int n, int total) {
    return 'المرحلة $n/$total';
  }

  @override
  String levelLabel(int level, int cap) {
    return 'مستوى $level/$cap';
  }

  @override
  String levelShort(int level) {
    return 'مستوى $level';
  }

  @override
  String lockedStage(int n) {
    return 'المرحلة $n';
  }

  @override
  String get buildButton => 'بناء';

  @override
  String get upgradeButton => 'ترقية';

  @override
  String get maxLevel => 'المستوى الأقصى';

  @override
  String get buyOne => '×1';

  @override
  String get buyTen => '×10';

  @override
  String get buyMax => 'الأقصى';

  @override
  String incomePerCoin(String amount) {
    return '+$amount لكل عملة';
  }

  @override
  String get tapToBuild => 'اضغط «بناء» لإعادة بناء أول مبنى!';

  @override
  String get guideBuild => 'ابنِ منزلاً: اضغط على قطعة فارغة';

  @override
  String get guidePark => 'ضع حديقة بجوار منزلك مباشرة';

  @override
  String get guideRequest => 'جارٌ يحتاجك: اضغط على علامة !';

  @override
  String get guideFire => 'حريق! اضغط على اللهب لإرسال فريقك';

  @override
  String get guideGoal => 'استلم هدفك الأول من الأعلى';

  @override
  String get guideSkip => 'تخطّي';

  @override
  String get tapToCollect => 'اضغط على فقاعة المال فوق المبنى لجمعها';

  @override
  String lockedHint(int n) {
    return 'تُفتح في المرحلة $n';
  }

  @override
  String lowMoneyNeed(String amount) {
    return 'ينقصك $amount';
  }

  @override
  String lowMoneyWatch(String amount) {
    return 'شاهد إعلانًا لتحصل على $amount';
  }

  @override
  String get halfPriceUpgrade => 'طوّر بنصف السعر - شاهد إعلانًا';

  @override
  String get halfPriceTooltip => 'شاهد إعلانًا لتصبح تكلفة هذه الترقية النصف';

  @override
  String get manager => 'مدير المدينة';

  @override
  String get managerHired => 'تم التوظيف';

  @override
  String get maxed => 'الأقصى';

  @override
  String questUpgrade(String building, int level) {
    return 'رقِّ $building إلى المستوى $level';
  }

  @override
  String questBuild(String building) {
    return 'ابنِ $building';
  }

  @override
  String questCollect(int count) {
    return 'اجمع العملات: $count';
  }

  @override
  String questVip(int count) {
    return 'اخدم عملاء VIP: $count';
  }

  @override
  String questTotal(String amount) {
    return 'اربح $amount عملة إجمالاً';
  }

  @override
  String questFinal(int cap) {
    return 'رقِّ كل المباني إلى المستوى $cap';
  }

  @override
  String get questFinalTop => 'رقِّ كل المباني إلى أعلى مستوى';

  @override
  String get questFinalLocked => 'المهمة الأخيرة: أنجز المهام الأخرى أولاً';

  @override
  String get questsAllDone => 'اكتملت كل المهام';

  @override
  String get claim => 'استلم';

  @override
  String claimAmount(String amount) {
    return 'استلم $amount';
  }

  @override
  String get adBadge => 'إعلان';

  @override
  String adDouble(String mult) {
    return '×$mult';
  }

  @override
  String get adTriple => '×3';

  @override
  String boostTooltip(String mult, String minutes) {
    return 'شاهد إعلانًا لدخل ×$mult لمدة $minutes دقائق';
  }

  @override
  String get questAdTooltip => 'شاهد إعلانًا لمضاعفة هذه المكافأة';

  @override
  String get goldAdTooltip => 'شاهد إعلانًا لمضاعفة قطعة الذهب ثلاث مرات';

  @override
  String goldBonus(String amount) {
    return 'قطعة ذهبية! +$amount';
  }

  @override
  String vipBonus(String amount) {
    return 'تمت خدمة VIP! +$amount';
  }

  @override
  String get vipHint => 'عميل VIP! اضغط لخدمته';

  @override
  String comboLabel(int n) {
    return 'كومبو ×$n';
  }

  @override
  String get dailyTitle => 'المكافأة اليومية';

  @override
  String dailyDay(int n) {
    return 'اليوم $n';
  }

  @override
  String get dailyClaim => 'استلم';

  @override
  String get dailyTomorrow => 'عُد غدًا لمكافأة أكبر!';

  @override
  String get dailyClaimedToday =>
      'استلمتَ مكافأة اليوم بالفعل. عُد غدًا لمكافأة أكبر!';

  @override
  String get dailyFirstTomorrow => 'هديتك اليومية الأولى تصلك غدًا. عُد حينها!';

  @override
  String get dailyButtonTooltip => 'المكافأة اليومية';

  @override
  String get offlineTitle => 'أهلاً بعودتك!';

  @override
  String offlineBody(String amount, String duration) {
    return 'ربحت مدينتك $amount أثناء غيابك ($duration).';
  }

  @override
  String get offlineCollect => 'رائع!';

  @override
  String get offlineDouble => 'ضاعفها';

  @override
  String get promptTitle => 'مكافأة سريعة؟';

  @override
  String get promptBody =>
      'شاهد إعلانًا قصيرًا لتحصل على ضعف الدخل لمدة 5 دقائق.';

  @override
  String get promptWatch => 'شاهد الإعلان';

  @override
  String get promptNo => 'لا، شكرًا';

  @override
  String stageCompleteTitle(int n) {
    return 'اكتملت المرحلة $n!';
  }

  @override
  String stageCompleteBody(int cap) {
    return 'مدينتك تنمو! يمكن للمباني الآن بلوغ المستوى $cap.';
  }

  @override
  String stageNewBuilding(String building) {
    return 'تم فتح مبنى جديد: $building';
  }

  @override
  String get stageContinue => 'متابعة';

  @override
  String get gameCompleteTitle => 'أُعيد بناء المدينة!';

  @override
  String get gameCompleteBody =>
      'أعدت بناء المدينة بأكملها. مراحل جديدة قادمة قريبًا!';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languageAuto => 'تلقائي';

  @override
  String get languageNameEn => 'English';

  @override
  String get languageNameAr => 'العربية';

  @override
  String get languageNameTr => 'Türkçe';

  @override
  String get sound => 'الصوت';

  @override
  String get music => 'الموسيقى';

  @override
  String get privacyOptions => 'خيارات الخصوصية';

  @override
  String get shareButtonTooltip => 'شارك مدينتك';

  @override
  String shareText(String appName) {
    return 'انظر إلى المدينة التي أعدت بناءها في $appName!';
  }

  @override
  String get settingsTooltip => 'الإعدادات';

  @override
  String get close => 'إغلاق';

  @override
  String get ok => 'حسنًا';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get automationTooltip => 'المحاسبون والمدراء';

  @override
  String get boostWord => 'الدخل';

  @override
  String get buildingLibrary => 'مكتبة';

  @override
  String get buildingBank => 'بنك';

  @override
  String get buildingHotel => 'فندق';

  @override
  String get buildingMall => 'مركز تسوق';

  @override
  String get buildingFactory => 'مصنع';

  @override
  String get buildingStadium => 'ملعب';

  @override
  String get buildingTower => 'برج مكاتب';

  @override
  String get stageName1 => 'قرية';

  @override
  String get stageName2 => 'بلدة';

  @override
  String get stageName3 => 'مدينة';

  @override
  String get nextStage => 'المرحلة التالية';

  @override
  String stageCompleteNext(String name) {
    return 'الخريطة التالية: $name';
  }

  @override
  String upgradeLevelLabel(String name, int level, int max) {
    return '$name $level/$max';
  }

  @override
  String questGold(int count) {
    return 'اجمع عملات ذهبية: $count';
  }

  @override
  String questCombo(int count) {
    return 'بلوغ كومبو ×$count';
  }

  @override
  String incomePerSec(String amount) {
    return '$amount/ث';
  }

  @override
  String get storyT_intro => 'بعد الفيضان';

  @override
  String get story_intro_1 =>
      'اجتاح فيضان عظيم وادي الشروق. وحين انحسر الماء، أخذ معه كل شيء تقريبًا.';

  @override
  String get story_intro_2 =>
      'هذا أنت! المختار سالم ينتظرك عند البوابة الموحلة، بقبعته القشية وإبريق الشاي الجاهز وكثير من النصائح المجانية.';

  @override
  String get storyT_intro_later => 'قبل أن تصل';

  @override
  String get story_intro_later_1 =>
      'حين انحسر الماء لم يبقَ سوى الطين وبعض الطوب ومزارع عجوز عنيد. ذلك المزارع هو أنا.';

  @override
  String get story_intro_later_2 =>
      'أزرع هذا الوادي منذ ستين عامًا. واليوم تبدأ له صفحة جديدة، وتبدأ أنت معه أيها العمدة.';

  @override
  String get storySkip => 'تخطَّ';

  @override
  String sheetGives(String amount) {
    return '+$amount/ث';
  }

  @override
  String sheetAffordableIn(String time) {
    return 'متاح بعد $time';
  }

  @override
  String get storyT_s1_start => 'أهلًا بك أيها العمدة';

  @override
  String get story_s1_start_1 =>
      'المخبز هدية مني. اضغط على فقاعته لجمع العملات، ثم أنفقها لتطويره. الناس الجائعون يدفعون بسخاء!';

  @override
  String get storyT_s1_market => 'سوق حقيقي';

  @override
  String get story_s1_market_1 =>
      'سوق! الآن نتاجر ونتسامر ونشكو من الطقس. هذا كل ما تحتاجه قرية حقيقية.';

  @override
  String get storyT_first_gold => 'شيء لامع';

  @override
  String get story_first_gold_1 =>
      'فقاعة ذهبية! خجولة وتختفي بسرعة، فاضغط عليها فورًا. القطع الذهبية تساوي أكثر بكثير من العادية.';

  @override
  String get storyT_first_auto => 'يد العون';

  @override
  String get story_first_auto_1 =>
      'أخيرًا، بعض المساعدة! المساعدون يجمعون عملاتك وحدهم، لكن العادية فقط.';

  @override
  String get story_first_auto_2 =>
      'الكومبو والذهب وضيوف VIP ما زالوا ينتظرون إصبعك. اعتبرها تمرينًا صغيرًا ومجزيًا جدًا.';

  @override
  String get storyT_s1_oven => 'فرن دافئ';

  @override
  String get story_s1_oven_1 =>
      'انظر إلى المخبز! فرن جديد وسقف جديد ورائحة جديدة. حتى العصافير تقف في الطابور عند الباب.';

  @override
  String get storyT_s1_q3 => 'بداية طيبة أيها العمدة';

  @override
  String get story_s1_q3_1 =>
      'ثلاث مهام انتهت ولم يهرب أحد بعد. هذا أفضل من عمدتنا السابق، فقد كان تيسًا.';

  @override
  String get story_s1_q3_2 =>
      'واصل. أهل الوادي لا ينسون المعروف، والبطن الشبعانة تصنع صديقًا وفيًا.';

  @override
  String get storyT_first_vip => 'ضيف مهم جدًا';

  @override
  String get story_first_vip_1 =>
      'ضيف VIP يتمشى بحذاء أنيق جدًا! اضغط عليه لتنال إكرامية كبيرة قبل أن يبتعد.';

  @override
  String get storyT_combo_4 => 'انطلاقة رائعة';

  @override
  String get story_combo_4_1 =>
      'كومبو ×4! اضغط على الفقاعات بسرعة واحدة تلو الأخرى فتواصل المكافأة النمو. ما أسرع أصابعك!';

  @override
  String get storyT_s1_well => 'ماء نظيف';

  @override
  String get story_s1_well_1 =>
      'البئر تعمل! ماء بارد وصافٍ. لا شيء يفرح القرية مثل ألا نشرب من البرك.';

  @override
  String get story_s1_well_2 =>
      'خبز وماء أيها العمدة. عدنا قرية رسميًا. هيا نواصل البناء.';

  @override
  String get storyT_s1_ready => 'النهر ينادي';

  @override
  String get story_s1_ready_1 =>
      'انظر إلى وادي الشروق الآن! دخان من المداخن وضحكات في الأزقة. هذا من صنعك أيها العمدة.';

  @override
  String get story_s1_ready_2 =>
      'النهر يهمس منذ أيام. في أسفل مجراه، بلدة منعطف النهر بلا من يقودها.';

  @override
  String get story_s1_ready_3 =>
      'أنا أكبر من أن أرحل، أما أنت فلا. اذهب حين تكون مستعدًا، وسنُبقي مكانك دافئًا.';

  @override
  String get storyT_s2_start => 'أهلًا بك في منعطف النهر';

  @override
  String get story_s2_start_1 =>
      'أهلًا أيها العمدة! أنا لينا، المعلمة. بل المعلمة الوحيدة، وعاملة النظافة والجرس أيضًا.';

  @override
  String get story_s2_start_2 =>
      'فقد منعطف النهر مدرسته أولًا، لذا نبدأ منها. طوّرها وستتعلم البلدة بسرعة.';

  @override
  String get storyT_s2_hospital => 'العيادة مفتوحة';

  @override
  String get story_s2_hospital_1 =>
      'مستشفى! الآن الركبة المخدوشة تنال لاصق جروح لا محاضرة. حسنًا، محاضرة قصيرة، فأنا معلمة في النهاية.';

  @override
  String get storyT_s2_school => 'مدرسة أعلى';

  @override
  String get story_s2_school_1 =>
      'صار للمدرسة طابق ثانٍ! الأطفال يركضون على الدرج والمعلمون يركضون خلفهم. جميل جدًا.';

  @override
  String get storyT_s2_library => 'المكتبة';

  @override
  String get story_s2_library_1 =>
      'كتب! مئات منها، وكلها جافة. أرجوك لا تخبر النهر أنني قلت ذلك.';

  @override
  String get story_s2_library_2 =>
      'المعرفة أضمن ادخار في الدنيا أيها العمدة. لا تفقد قيمتها أبدًا، وثمنها قليل من الصمت فقط.';

  @override
  String get storyT_s2_q6 => 'الدرجة الكاملة';

  @override
  String get story_s2_q6_1 =>
      'ست مهام انتهت! الصف كله يمنحك الدرجة الكاملة. فقط لا تدع الغرور يصعد إلى رأسك.';

  @override
  String get story_s2_q6_2 =>
      'منعطف النهر يؤمن بك أيها العمدة. حتى الصامتون في الصف الأخير.';

  @override
  String get storyT_s2_bank => 'البنك';

  @override
  String get story_s2_bank_1 =>
      'البنك مفتوح! اترك جانبًا قليلًا من المال كل يوم. العملات الصغيرة تكبر بهدوء مثل الأشجار الصبورة.';

  @override
  String get storyT_s2_ready => 'إشاعة عن سكة حديد';

  @override
  String get story_s2_ready_1 =>
      'أيها العمدة، جاء مسافر بخبر: المهندسون يمدون سكة حديد حتى الساحل كله.';

  @override
  String get story_s2_ready_2 =>
      'حيث تنتهي القضبان، تنتظر مدينة كبيرة من يبنيها. هواء البحر وأبراج عالية وعمل لا ينتهي.';

  @override
  String get story_s2_ready_3 =>
      'سيبقى منعطف النهر بيتنا دائمًا، لكن أظن أن المدينة تحتاجك الآن. اذهب، واكتب لي!';

  @override
  String get storyT_s3_start => 'أهلًا بك في عمّرها';

  @override
  String get story_s3_start_1 =>
      'أيها العمدة! أنا عمر، كبير المهندسين. انتبه للخوذة، وانتبه للغبار، وأرجوك انتبه للرافعات.';

  @override
  String get story_s3_start_2 =>
      'السكة جاءت بنا إلى هنا. الآن نبني مدينة من الصفر. ابدأ بفندق، فالزوار يحتاجون إلى أسرّة!';

  @override
  String get storyT_s3_mall => 'متاجر وأضواء';

  @override
  String get story_s3_mall_1 =>
      'مركز تسوق! متاجر وأضواء ونافورة لم يطلبها أحد. والجميع يحب النافورة.';

  @override
  String get storyT_s3_factory => 'المصنع';

  @override
  String get story_s3_factory_1 =>
      'المصنع يدندن! عمل شريف وأجر شريف، وصافرة تخبر الجميع متى موعد الغداء.';

  @override
  String get storyT_s3_stadium => 'يوم المباراة';

  @override
  String get story_s3_stadium_1 =>
      'ملعب! التشجيع لفريق واحد هو أسرع طريق لتحويل الغرباء إلى جيران.';

  @override
  String get storyT_s3_tower => 'ملامسة السماء';

  @override
  String get story_s3_tower_1 =>
      'البرج يطاول الغيوم! من القمة ترى أفق المدينة كله أيها العمدة. أفقك أنت.';

  @override
  String get story_s3_tower_2 =>
      'قستُه مرتين. إنه عالٍ. عالٍ جدًا. أرجوك لا تجعلني أصعده مرة أخرى.';

  @override
  String get storyT_s3_q9 => 'اقتربنا';

  @override
  String get story_s3_q9_1 =>
      'تسع مهام انتهت وكادت المخططات تفرغ. لم أر عمدة يعمل بهذه السرعة.';

  @override
  String get story_s3_q9_2 =>
      'قريبًا يقف كل مبنى شامخًا وتتوهج هذه المدينة. أراهن بخوذتي على ذلك.';

  @override
  String get storyT_s3_ready => 'الليلة الكبرى';

  @override
  String get story_s3_ready_1 =>
      'كل برج وكل شارع وكل مصباح... أيها العمدة، مدينة عمّرها جاهزة لليلتها الكبرى.';

  @override
  String get story_s3_ready_2 =>
      'اضغط الزر حين تكون مستعدًا، وسأمسك أنا الشريط. المقص موجود في مكان ما. على الأرجح.';

  @override
  String get storyT_finale => 'عمدة عمّرها';

  @override
  String get story_finale_1 =>
      'غمر الفيضان الوادي ذات يوم. والآن تتوهج الأضواء من القرية حتى البحر.';

  @override
  String get story_finale_2 =>
      'وادي الشروق يخبز، ومنعطف النهر يتعلم، ومدينة عمّرها تلمع. ثلاثة بيوت وعمدة واحد.';

  @override
  String get story_finale_3 =>
      'سالم ولينا وعمر يرفعون قبعاتهم لك. الجميع يعرف اسمك. شكرًا لأنك أعدت بناء كل شيء.';

  @override
  String get achName_collect50 => 'أول خمسين';

  @override
  String get achDesc_collect50 => 'اجمع 50 فقاعة مال.';

  @override
  String get achName_collect500 => 'جامع الفقاعات';

  @override
  String get achDesc_collect500 => 'اجمع 500 فقاعة مال.';

  @override
  String get achName_collect5000 => 'قطب الفقاعات';

  @override
  String get achDesc_collect5000 => 'اجمع 5000 فقاعة مال.';

  @override
  String get achName_vip3 => 'مضيف ودود';

  @override
  String get achDesc_vip3 => 'اخدم 3 عملاء VIP.';

  @override
  String get achName_vip25 => 'السجادة الحمراء';

  @override
  String get achDesc_vip25 => 'اخدم 25 عميلًا من فئة VIP.';

  @override
  String get achName_gold5 => 'صائد الذهب';

  @override
  String get achDesc_gold5 => 'اجمع 5 قطع ذهبية.';

  @override
  String get achName_gold30 => 'حمى الذهب';

  @override
  String get achDesc_gold30 => 'اجمع 30 قطعة ذهبية.';

  @override
  String get achName_combo4 => 'أصابع سريعة';

  @override
  String get achDesc_combo4 => 'حقق كومبو ×4.';

  @override
  String get achName_combo8 => 'سيد الكومبو';

  @override
  String get achDesc_combo8 => 'حقق كومبو ×8.';

  @override
  String get achName_stage1 => 'تعمير القرية';

  @override
  String get achDesc_stage1 => 'أعد بناء وادي الشروق وانتقل إلى منعطف النهر.';

  @override
  String get achName_stage2 => 'تعمير البلدة';

  @override
  String get achDesc_stage2 => 'أعد بناء منعطف النهر وانتقل إلى مدينة عمّرها.';

  @override
  String get achName_stage3 => 'تعمير المدينة';

  @override
  String get achDesc_stage3 => 'أكمل بناء مدينة عمّرها لتختم القصة.';

  @override
  String get achName_build12 => 'معلم البناء';

  @override
  String get achDesc_build12 => 'ابنِ جميع المباني الـ12 في المراحل الثلاث.';

  @override
  String get achName_upgrade100 => 'العمدة الماهر';

  @override
  String get achDesc_upgrade100 => 'اشترِ 100 مستوى من ترقيات المباني.';

  @override
  String get achName_upgrade1000 => 'لا يتوقف عن البناء';

  @override
  String get achDesc_upgrade1000 => 'اشترِ 1000 مستوى من ترقيات المباني.';

  @override
  String get achName_days3 => 'زائر منتظم';

  @override
  String get achDesc_days3 => 'العب في 3 أيام مختلفة.';

  @override
  String get achName_days7 => 'عمدة وفي';

  @override
  String get achDesc_days7 => 'العب في 7 أيام مختلفة.';

  @override
  String get speakerElder => 'المختار سالم';

  @override
  String get speakerTeacher => 'المعلمة لينا';

  @override
  String get speakerEngineer => 'المهندس عمر';

  @override
  String get storyNext => 'التالي';

  @override
  String get storyContinue => 'متابعة';

  @override
  String get chronicleTitle => 'سجل القصة';

  @override
  String get chronicleTooltip => 'سجل القصة';

  @override
  String chronicleCount(int n, int total) {
    return '$n/$total فصل';
  }

  @override
  String get chronicleLocked => '???';

  @override
  String get chronicleHint => 'اضغط على فصل لقراءته مجددًا';

  @override
  String get trophiesTitle => 'الكؤوس';

  @override
  String get trophiesTooltip => 'الكؤوس';

  @override
  String trophiesCount(int n, int total) {
    return 'تم فتح $n/$total';
  }

  @override
  String get trophyClaim => 'استلم';

  @override
  String trophyUnlockedToast(String name) {
    return 'كأس جديد: $name';
  }

  @override
  String milestoneBanner(String building, int level, String mult) {
    return '$building المستوى $level: الدخل ×$mult!';
  }

  @override
  String get guideTip1_1 =>
      'اضغط على الفقاعات واحدة تلو الأخرى فيكبر الكومبو. الأصابع السريعة تربح عملات إضافية!';

  @override
  String get guideTip1_2 =>
      'رأيت قطعة ذهبية؟ التقطها بسرعة، فهي تبقى ثوانيَ قليلة فقط.';

  @override
  String get guideTip1_3 =>
      'ضيف VIP يمرّ من هنا! اضغط عليه لتنال إكرامية كبيرة.';

  @override
  String get guideTip1_4 =>
      'المساعدون يجمعون العملات العادية عنك. زر الآلة الحاسبة يوظّفهم.';

  @override
  String get guideTip1_5 =>
      'عُد كل يوم لتنال المكافأة اليومية. سبعة أيام متتالية هي الأفضل.';

  @override
  String get guideTip1_6 => 'كل مستوى يزيد دخل المبنى، وبعض المستويات تضاعفه!';

  @override
  String get guideTip2_1 =>
      'الكومبو هو الضغط بإيقاع منتظم. أبقِ السلسلة مستمرة وستواصل المكافأة النمو.';

  @override
  String get guideTip2_2 =>
      'القطع الذهبية نادرة وسريعة. إذا رأيت واحدة فاضغط عليها قبل أن تختفي.';

  @override
  String get guideTip2_3 => 'زوار VIP يدفعون بسخاء. لا تدعهم يغادرون دون ضغطة.';

  @override
  String get guideTip2_4 =>
      'المدراء يعملون حتى وأنت مرتاح. تفقّد الترقيات في زر الآلة الحاسبة.';

  @override
  String get guideTip2_5 =>
      'مكافأتك اليومية تنتظرك في صندوق الهدية. قليل من العملات كل يوم يتجمع ليصير كثيرًا!';

  @override
  String get guideTip2_6 =>
      'المستويات الخاصة تمنح دفعة كبيرة للدخل. واصل الترقية وستراها.';

  @override
  String get guideTip3_1 =>
      'سلسل عمليات الجمع لتبني كومبو. المهندس الجيد يحب الكفاءة.';

  @override
  String get guideTip3_2 =>
      'قطعة ذهبية على الخريطة! اضغط عليها قبل أن تنتهي حلقة المؤقت.';

  @override
  String get guideTip3_3 => 'ضيوف VIP يجلبون مالًا وفيرًا. انتبه للتاج واضغط.';

  @override
  String get guideTip3_4 =>
      'الأتمتة تتولى العملات العادية. أما الكومبو والذهب وضيوف VIP فما زالوا يحتاجونك.';

  @override
  String get guideTip3_5 =>
      'لا تنسَ المكافأة اليومية. عملات مجانية بلا حاجة إلى هندسة.';

  @override
  String get guideTip3_6 =>
      'المستويات المميزة تضاعف دخل المبنى. اطمح إلى التالي!';

  @override
  String get storyT_s1_house => 'سقف فوق رؤوسنا';

  @override
  String get story_s1_house_1 =>
      'بيت جديد! ظلّت العائلات تنام في الخيام منذ الفيضان. الليلة ستنام تحت سقف حقيقي.';

  @override
  String get story_s1_house_2 =>
      'بيوت أكثر تعني جيرانًا أكثر، والجيران يدفعون إيجارًا صغيرًا. ابنِ حيث تقول اللافتات «للإيجار».';

  @override
  String get storyT_s1_worry => 'أول قلق';

  @override
  String get story_s1_worry_1 =>
      'أيها العمدة، الناس قلقون! أترى اللافتة الحمراء على الخريطة؟ هذه مشكلة تنتظرك.';

  @override
  String get story_s1_worry_2 =>
      'اضغط عليها لتعرف ما الخطب. ادفع الآن للإصلاح، أو ابنِ المشروع المناسب ليدوم الحل.';

  @override
  String get storyT_s1_project => 'شيء للجميع';

  @override
  String get story_s1_project_1 =>
      'أول مشروع خدمي لنا! لا يربح عملات، لكن الناس يشعرون به. والناس السعداء يعملون بجدّ أكبر، كما تعلم.';

  @override
  String get story_s1_project_2 =>
      'راقب الأشرطة في لوحة العمدة: التعليم والصحة ونظافة الشوارع والبيوت. والعملات تأتي بعدها.';

  @override
  String get storyT_s1_people => 'قرية تكبر';

  @override
  String get story_s1_people_1 =>
      'ستون نسمة يعيشون هنا الآن! أذكر حين كنا أنا وتيس وقبعة مبللة جدًا فقط.';

  @override
  String get storyT_s2_blackout => 'انطفأت الأنوار';

  @override
  String get story_s2_blackout_1 =>
      'انطفأت الأنوار! انقطاع الكهرباء يخفض دخل المبنى إلى النصف. ادفع للكهربائيين أو انتظر.';

  @override
  String get story_s2_blackout_2 =>
      'سأواصل التدريس على ضوء الشموع. رومانسي جدًا، لكن قراءة السبورة صعبة جدًا.';

  @override
  String get storyT_s2_night => 'المدرسة الليلية';

  @override
  String get story_s2_night_1 =>
      'المدرسة الليلية مفتوحة! الخبازون والحراس والجدّات يتعلمون القراءة. منعطف النهر لا ينام الآن.';

  @override
  String get storyT_s2_stars => 'أربعة نجوم';

  @override
  String get story_s2_stars_1 =>
      'أربعة نجوم لمنعطف النهر! تقدير جيد جدًا أيها العمدة. لا أمنح الدرجة الكاملة من أول محاولة.';

  @override
  String get storyT_s3_university => 'الجامعة';

  @override
  String get story_s3_university_1 =>
      'جامعة! مهندسون شبان مثلي، لكن أذكى. أرجوك لا تخبرهم أنني قلت ذلك.';

  @override
  String get story_s3_university_2 =>
      'الأذكياء يجدون حلولًا ذكية. يبقى التعليم مرتفعًا ويعود المتسربون إلى الصف.';

  @override
  String get storyT_s3_people => 'ثلاثمئة نسمة';

  @override
  String get story_s3_people_1 =>
      'ثلاثمئة نسمة يعدّون عمّرها بيتهم! القطارات ممتلئة والشوارع مزدحمة. انتبه للزحام.';

  @override
  String get storyT_s3_stars => 'خمسة نجوم';

  @override
  String get story_s3_stars_1 =>
      'خمسة نجوم! شوارع نظيفة وناس أصحاء وبيوت للجميع. مخططاتي لم تبدُ بهذا الجمال قط.';

  @override
  String get story_s3_stars_2 =>
      'هكذا يجب أن تكون المدينة أيها العمدة. سأعلّق صورتك في غرفة التحكم.';

  @override
  String get achName_houses5 => 'صاحب العقار';

  @override
  String get achDesc_houses5 => 'ابنِ أو طوّر 5 بيوت.';

  @override
  String get achName_houses30 => 'قطب العقارات';

  @override
  String get achDesc_houses30 => 'ابنِ أو طوّر 30 بيتًا.';

  @override
  String get achName_solve5 => 'حلّال المشكلات';

  @override
  String get achDesc_solve5 => 'عالج 5 مشكلات في المدينة.';

  @override
  String get achName_solve40 => 'عمدة موثوق';

  @override
  String get achDesc_solve40 => 'عالج 40 مشكلة في المدينة.';

  @override
  String get achName_projects10 => 'باني الخدمات';

  @override
  String get achDesc_projects10 => 'ابنِ 10 مستويات من المشاريع الخدمية.';

  @override
  String get achName_pop300 => 'مدينة كبيرة';

  @override
  String get achDesc_pop300 => 'اجعل عدد السكان 300 نسمة.';

  @override
  String get achName_stars5 => 'مدينة الخمس نجوم';

  @override
  String get achDesc_stars5 => 'احصل على تقييم خمس نجوم لمدينتك.';

  @override
  String get proj_well_pipes_name => 'أنابيب المياه';

  @override
  String get proj_well_pipes_desc =>
      'ماء نظيف عند كل باب. صحة أفضل وشوارع أنظف.';

  @override
  String get proj_compost_name => 'ساحة السماد';

  @override
  String get proj_compost_desc =>
      'تحوّل بقايا المطبخ إلى تربة. تُبقي القرية نظيفة.';

  @override
  String get proj_schoolhouse_name => 'مدرسة صغيرة';

  @override
  String get proj_schoolhouse_desc =>
      'غرفة واحدة ومعلمة واحدة وأطفال فضوليون كثر. ترفع التعليم.';

  @override
  String get proj_clinic_name => 'عيادة القرية';

  @override
  String get proj_clinic_desc => 'ممرضة وسرير دافئ وكثير من الشاي. ترفع الصحة.';

  @override
  String get proj_park_name => 'حديقة';

  @override
  String get proj_park_desc => 'أشجار ومقاعد وهواء نقي. هواء أنظف وناس أسعد.';

  @override
  String get proj_recycling_name => 'مركز التدوير';

  @override
  String get proj_recycling_desc => 'يفرز النفايات لتبقى الشوارع نظيفة.';

  @override
  String get proj_vaccination_name => 'حملة التطعيم';

  @override
  String get proj_vaccination_desc =>
      'لقاح للجميع. يمنع تفشّي الأمراض ويرفع الصحة.';

  @override
  String get proj_night_school_name => 'المدرسة الليلية';

  @override
  String get proj_night_school_desc => 'دروس مسائية للكبار. ترفع التعليم.';

  @override
  String get proj_university_name => 'الجامعة';

  @override
  String get proj_university_desc =>
      'قاعات محاضرات ومختبرات. دفعة كبيرة للتعليم.';

  @override
  String get proj_metro_name => 'خط المترو';

  @override
  String get proj_metro_desc =>
      'قطارات سريعة تحت المدينة. ازدحام أقل وناس أسعد.';

  @override
  String get proj_clinics_name => 'عيادات الأحياء';

  @override
  String get proj_clinics_desc => 'عيادة في كل حي. ترفع الصحة.';

  @override
  String get prob_housing_name => 'نقص الإسكان';

  @override
  String get prob_housing_desc =>
      'لا يجد الناس مكانًا يسكنون فيه. ابنِ بيوتًا أو طوّرها.';

  @override
  String get prob_garbage_name => 'تراكم القمامة';

  @override
  String get prob_garbage_desc => 'القمامة تتكدس والشوارع تتسخ.';

  @override
  String get prob_outbreak_name => 'تفشّي مرض';

  @override
  String get prob_outbreak_desc => 'الناس يمرضون والصحة في تراجع مستمر.';

  @override
  String get prob_dropout_name => 'التسرب من المدرسة';

  @override
  String get prob_dropout_desc =>
      'الأطفال يتغيبون عن المدرسة والتعليم في تراجع مستمر.';

  @override
  String get prob_blackout_name => 'انقطاع الكهرباء';

  @override
  String get prob_blackout_desc =>
      'الكهرباء مقطوعة. يربح هذا المبنى نصف دخله حتى يُصلَح.';

  @override
  String get cityEducation => 'التعليم';

  @override
  String get cityHealth => 'الصحة';

  @override
  String get cityClean => 'النظافة';

  @override
  String cityHappiness(int val) {
    return 'السعادة: $val%';
  }

  @override
  String get cityHousing => 'الإسكان';

  @override
  String get cityPopulation => 'السكان';

  @override
  String get rentCheap => 'إيجار رخيص';

  @override
  String get rentFair => 'إيجار عادل';

  @override
  String get rentHigh => 'إيجار مرتفع';

  @override
  String cityLockLane(String building, int level) {
    return 'يتطلب $building بمستوى $level';
  }

  @override
  String cityLockIndicator(String indicator, int value) {
    return 'يتطلب $indicator $value فأكثر';
  }

  @override
  String get mayorTitle => 'لوحة العمدة';

  @override
  String get mayorTabCity => 'المدينة';

  @override
  String get mayorTabProjects => 'المشاريع';

  @override
  String cityStarsLabel(int stars) {
    return '$stars من 5 نجوم';
  }

  @override
  String cityIncomeMult(String mult) {
    return 'الدخل ×$mult';
  }

  @override
  String get cityCapacity => 'تتّسع لـ';

  @override
  String get cityDemand => 'يريدون السكن هنا';

  @override
  String get cityProblemsTitle => 'المشكلات';

  @override
  String get cityNoProblems => 'كل شيء على ما يرام أيها العمدة!';

  @override
  String get citySolve => 'حلّ';

  @override
  String cityFixedBy(String project) {
    return 'أو ابنِ: $project';
  }

  @override
  String cityShortage(int n) {
    return 'ينتظرون بيتًا: $n';
  }

  @override
  String cityVacancy(int n) {
    return 'بيوت فارغة: $n';
  }

  @override
  String get cityBalanced => 'البيوت تكفي السكان';

  @override
  String cityRentPerSec(String amount) {
    return 'الإيجار $amount/ث';
  }

  @override
  String get cityRentPolicy => 'سياسة الإيجار';

  @override
  String cityPolicyEffect(String mult, String happy) {
    return 'الإيجار ×$mult، الرضا ‎$happy';
  }

  @override
  String cityLotTitle(int n) {
    return 'القطعة $n';
  }

  @override
  String get cityLotEmpty => 'قطعة فارغة: ابنِ بيتًا!';

  @override
  String cityLotRoom(int n) {
    return 'يتّسع لـ $n';
  }

  @override
  String cityLotNext(int n) {
    return 'المستوى التالي: يتّسع لـ $n';
  }

  @override
  String cityGainLine(String gains) {
    return 'في كل مستوى: $gains';
  }

  @override
  String cityGainItem(String value, String indicator) {
    return '+$value $indicator';
  }

  @override
  String get cityOnMap => 'يظهر على الخريطة';

  @override
  String get cityThanks => 'شكرًا أيها العمدة!';

  @override
  String cityToastHouse(int n) {
    return 'بُني البيت! سعة إضافية: $n';
  }

  @override
  String cityToastProject(String name, int level) {
    return 'تم بناء $name (المستوى $level)';
  }

  @override
  String cityBannerProblem(String name) {
    return 'مشكلة: $name';
  }

  @override
  String cityBannerPopulation(int population) {
    return 'بلغ عدد السكان $population!';
  }

  @override
  String cityBannerStars(int stars) {
    return 'تقييم المدينة: $stars من 5 نجوم!';
  }

  @override
  String get bld_house_name => 'بيت';

  @override
  String get bld_house_desc =>
      'بيوت للسكان الجدد. كلما ارتفع المستوى سكنت عائلات أكثر وزاد الإيجار.';

  @override
  String get bld_school_name => 'مدرسة';

  @override
  String get bld_school_desc =>
      'صفوف دراسية للأطفال. ترفع التعليم لأكبر عدد من السكان تستطيع خدمتهم.';

  @override
  String get bld_clinic_name => 'عيادة';

  @override
  String get bld_clinic_desc =>
      'أطباء وممرضون يحفظون صحة الناس ويوقفون تفشّي الأمراض.';

  @override
  String get bld_waste_name => 'محطة النفايات';

  @override
  String get bld_waste_desc => 'شاحنات القمامة والتدوير تُبقي الشوارع نظيفة.';

  @override
  String get bld_park_name => 'حديقة';

  @override
  String get bld_park_desc =>
      'أشجار ومقاعد ونوافير: المساحات الخضراء تُسعد الناس.';

  @override
  String get bld_university_name => 'جامعة';

  @override
  String get bld_university_desc =>
      'خطوة كبيرة للتعليم. تحتاج إلى قطعة أرض واسعة.';

  @override
  String get bld_power_name => 'محطة الكهرباء';

  @override
  String get bld_power_desc =>
      'ألواح شمسية وتوربينات تُبقي الأنوار مضاءة والآلات تعمل.';

  @override
  String get bld_water_name => 'محطة المياه';

  @override
  String get bld_water_desc =>
      'آبار وخزانات وأنابيب توصل الماء النظيف إلى كل شارع.';

  @override
  String get bld_police_name => 'مركز الشرطة';

  @override
  String get bld_police_desc => 'الدوريات تحفظ أمن الشوارع وتُطمئن السكان.';

  @override
  String get bld_firestation_name => 'مركز الإطفاء';

  @override
  String get bld_firestation_desc => 'سيارات إطفاء وفريق سريع جاهز لأي حريق.';

  @override
  String get need_housing => 'الإسكان';

  @override
  String get need_education => 'التعليم';

  @override
  String get need_health => 'الصحة';

  @override
  String get need_clean => 'النظافة';

  @override
  String get need_parks => 'الحدائق';

  @override
  String get need_power => 'الكهرباء';

  @override
  String get need_water => 'المياه';

  @override
  String get need_safety => 'الأمن';

  @override
  String get need_fire => 'الحماية من الحريق';

  @override
  String get zone_housing => 'السكن';

  @override
  String get zone_care => 'التعليم والصحة';

  @override
  String get zone_utility => 'الخدمات والمرافق';

  @override
  String get mood_0 => 'غاضبون: الناس يحزمون حقائبهم!';

  @override
  String get mood_1 => 'غير راضين: السكان يتذمرون.';

  @override
  String get mood_2 => 'عادي: الناس يتدبرون أمورهم لا أكثر.';

  @override
  String get mood_3 => 'راضون: الأهالي يحبون عمدتهم.';

  @override
  String get mood_4 => 'سعداء جدًا: الناس يثنون عليك!';

  @override
  String get district_core => 'المركز';

  @override
  String get district_north => 'الشمال';

  @override
  String get district_south => 'الجنوب';

  @override
  String get district_east => 'الشرق';

  @override
  String get district_west => 'الغرب';

  @override
  String advice_build_1(int count) {
    return '$count من الناس يريدون السكن هنا ولا يجدون بيتًا. ابنِ بيوتًا أو طوّرها.';
  }

  @override
  String advice_build_2(int pct, String building) {
    return '$pct% فقط من الأطفال لديهم صف دراسي. ابنِ أو طوّر $building.';
  }

  @override
  String advice_build_3(int pct, String building) {
    return 'يستطيع الأطباء علاج $pct% فقط من السكان. ابنِ أو طوّر $building.';
  }

  @override
  String advice_build_4(int pct, String building) {
    return 'يُجمع $pct% فقط من القمامة. ابنِ أو طوّر $building.';
  }

  @override
  String advice_build_5(int pct, String building) {
    return 'المساحات الخضراء تكفي $pct% فقط من السكان. ابنِ أو طوّر $building.';
  }

  @override
  String advice_need_power(int pct, String building) {
    return 'الكهرباء تغطي $pct% فقط من البلدة فتنخفض أرباح المباني. ابنِ أو طوّر $building.';
  }

  @override
  String advice_need_water(int pct, String building) {
    return 'المياه تصل إلى $pct% فقط من البلدة فتنخفض أرباح المباني. ابنِ أو طوّر $building.';
  }

  @override
  String advice_need_safety(int pct, String building) {
    return 'تستطيع الشرطة حماية $pct% فقط من السكان. ابنِ أو طوّر $building.';
  }

  @override
  String advice_need_fire(int pct, String building) {
    return 'يستطيع رجال الإطفاء تغطية $pct% فقط من البلدة. ابنِ أو طوّر $building.';
  }

  @override
  String advice_build_6(String building) {
    return 'تتطلب الخطة $building. اختر قطعة أرض وابدأ البناء.';
  }

  @override
  String advice_upgrade_1(String building) {
    return 'لا توجد قطعة أرض فارغة: طوّر $building لخدمة المزيد من الناس.';
  }

  @override
  String advice_upgrade_2(String building, int level) {
    return 'تتطلب الخطة $building بمستوى $level. طوّر المبنى.';
  }

  @override
  String advice_district_1(String building, String district) {
    return 'لا توجد مساحة لإضافة $building. اشترِ حي $district.';
  }

  @override
  String advice_district_2(String district) {
    return 'تتطلب الخطة حي $district. اشتره لتحصل على قطع أرض جديدة.';
  }

  @override
  String get advice_problem_1 =>
      'الناس ينامون في الخيام! ابنِ بيوتًا أو ادفع ثمن مأوى الآن.';

  @override
  String get advice_problem_2 =>
      'القمامة تتكدس في الشوارع! ادفع ثمن حملة تنظيف أو ابنِ محطة نفايات.';

  @override
  String get advice_problem_3 =>
      'الناس مرضى! ادفع أجر الأطباء الآن أو ابنِ عيادة.';

  @override
  String get advice_problem_4 =>
      'الأطفال يتغيبون عن المدرسة! ادفع أجر معلمين خصوصيين أو ابنِ المزيد من الصفوف.';

  @override
  String get advice_problem_5 =>
      'الكهرباء مقطوعة! ادفع أجر الكهربائيين أو انتظر الإصلاح.';

  @override
  String get advice_policy_1 =>
      'الإيجارات المرتفعة تُنقص رضا الناس. جرّب الإيجار العادل.';

  @override
  String get advice_policy_2 =>
      'تكاليف الصيانة أعلى مما تجلبه الإيجارات: الميزانية في عجز.';

  @override
  String get advice_policy_3 =>
      'الخدمات بلا تمويل كافٍ وتعمل بنصف قوتها! احتفظ ببعض العملات وخفّض التكاليف.';

  @override
  String quest_build(String building, int count) {
    return 'ابنِ $building: $count';
  }

  @override
  String quest_level(String building, int level) {
    return 'طوّر $building إلى المستوى $level';
  }

  @override
  String quest_population(int count) {
    return 'ارفع عدد السكان إلى $count';
  }

  @override
  String quest_disasterDamage(int max) {
    return 'أنهِ الكارثة الكبرى بضرر $max أو أقل';
  }

  @override
  String get finaleReplay => 'أعد الكارثة الختامية';

  @override
  String get finaleReplayHint =>
      'نجوم أكثر تعني مكافأة، وأفضل نتيجة هي المحسوبة';

  @override
  String quest_satisfaction(int min, int seconds) {
    return 'حافظ على الرضا عند $min% فأكثر لمدة $seconds ث';
  }

  @override
  String quest_coverage(String need, int min) {
    return '$need: اخدم $min% من السكان';
  }

  @override
  String quest_district(String district) {
    return 'اشترِ حي $district';
  }

  @override
  String lock_quests(int count) {
    return 'يُفتح بعد إنجاز مهام أخرى: $count';
  }

  @override
  String get storyT_s1_hub => 'كيف يشعر الناس';

  @override
  String get story_s1_hub_1 =>
      'هل ترى الزر المستدير ذا الوجه؟ هذا ما يشعر به أهلك. اضغط عليه لترى ما يحتاجون إليه أيها العمدة.';

  @override
  String get story_s1_hub_2 =>
      'السعداء يكسبون أكثر. وغير الراضين يحزمون عرباتهم ويرحلون. رأيت ذلك بنفسي. غالبًا مع الماعز.';

  @override
  String get storyT_s1_homes => 'سقف حقيقي';

  @override
  String get story_s1_homes_1 =>
      'ارتفع أول بيت! البنّاؤون سريعون هنا، والبيوت الجديدة تمتلئ بالجيران فورًا.';

  @override
  String get story_s1_homes_2 =>
      'البيوت تجلب الجيران، والجيران يدفعون إيجارًا صغيرًا. بيوت أكثر، ناس أكثر، حاجات أكثر.';

  @override
  String get storyT_s1_sick => 'حمّى في القرية';

  @override
  String get story_s1_sick_1 =>
      'أيها العمدة، الناس مرضى! المعالج العجوز لا يلحق بهم. ادفع لطبيب الآن، والأفضل أن تبني عيادة.';

  @override
  String get storyT_s1_clinic => 'افتتاح العيادة';

  @override
  String get story_s1_clinic_1 =>
      'عيادة! كل مبنى يخدم عددًا محدودًا من الناس. راقب شريط الصحة مع نمو القرية.';

  @override
  String get story_s1_clinic_2 =>
      'حين تزدحم، ارفع مستوى العيادة أو ابنِ أخرى. الأصحاء يعملون بجد أكبر.';

  @override
  String get storyT_s1_school => 'طباشير ومقاعد';

  @override
  String get story_s1_school_1 =>
      'مدرستنا الخاصة! لا دروس تحت شجرة الزيتون بعد اليوم. الأطفال يتعلمون في الصفوف لا من زر.';

  @override
  String get storyT_s1_land => 'الحقول الشرقية';

  @override
  String get story_s1_land_1 =>
      'الحقول الشرقية صارت لنا! قطع أرض أكثر للبيوت والخدمات. القرية تتمدد خارج أسوارها.';

  @override
  String get storyT_s1_happy => 'جيران راضون';

  @override
  String get story_s1_happy_1 =>
      'اسمع أيها العمدة: الناس يدندنون في الشوارع. الراضون يبقون، ويخبرون أبناء عمومتهم.';

  @override
  String get storyT_s2_classes => 'بدء الدروس';

  @override
  String get story_s2_classes_1 =>
      'المدرسة مفتوحة والجرس يعمل! كل عائلة جديدة تحتاج إلى مقاعد، فراقب التعليم.';

  @override
  String get storyT_s2_land => 'مساحة للنمو';

  @override
  String get story_s2_land_1 =>
      'أرض جديدة لمنعطف النهر! خطط لها جيدًا: بيوت قرب المدارس وحدائق قرب البيوت. كأنها خريطة جلوس الصف.';

  @override
  String get storyT_s2_waste => 'شوارع نظيفة';

  @override
  String get story_s2_waste_1 =>
      'محطة النفايات تعمل. شاحنات عند الفجر وشوارع نظيفة قبل الفطور. حتى القطط راضية.';

  @override
  String get storyT_s2_budget => 'درس: الميزانية';

  @override
  String get story_s2_budget_1 =>
      'درس صغير أيها العمدة. لكل خدمة تكلفة صيانة في كل ثانية، وإيجار البيوت يغطيها أولًا.';

  @override
  String get story_s2_budget_2 =>
      'إن أنفقت أكثر مما تجلبه الإيجارات خُصم الباقي من دخلك. ابنِ ما يحتاجه الناس لا أكثر.';

  @override
  String get storyT_s3_land => 'حيّان جديدان';

  @override
  String get story_s3_land_1 =>
      'تم شراء حيّين! الأفق يمتد في كل اتجاه. أحتاج إلى خريطة أكبر. والمزيد من القهوة.';

  @override
  String get storyT_s3_parks => 'رئات خضراء';

  @override
  String get story_s3_parks_1 =>
      'ثلاث حدائق! أشجار بين الأبراج ومقاعد عند النوافير. حتى عمال المصنع يبتسمون الآن.';

  @override
  String get storyT_s3_goal => 'المدينة تدندن';

  @override
  String get story_s3_goal_1 =>
      'الرضا مرتفع والقطارات في موعدها. حافظ على ذلك أيها العمدة: المدينة السعيدة مدينة غنية.';

  @override
  String get achName_city10 => 'بنّاء';

  @override
  String get achDesc_city10 => 'أتمّ بناء أو ترقية 10 مبانٍ في المدينة.';

  @override
  String get achName_city60 => 'معلم البناء';

  @override
  String get achDesc_city60 => 'أتمّ بناء أو ترقية 60 مبنى في المدينة.';

  @override
  String get achName_land1 => 'آفاق جديدة';

  @override
  String get achDesc_land1 => 'اشترِ أول حي لك.';

  @override
  String get achName_land8 => 'قطب الأراضي';

  @override
  String get achDesc_land8 => 'اشترِ 8 أحياء.';

  @override
  String get achName_happy80 => 'مدينة راضية';

  @override
  String get achDesc_happy80 => 'ارفع الرضا إلى 80% فأكثر.';

  @override
  String get achName_happy95 => 'عمدة محبوب';

  @override
  String get achDesc_happy95 => 'ارفع الرضا إلى 95% فأكثر.';

  @override
  String get hubTabStatus => 'الحالة';

  @override
  String get hubTabBuildings => 'المباني';

  @override
  String get hubTabLand => 'الأراضي';

  @override
  String get hubTabPolicy => 'السياسة';

  @override
  String get hubTabGoals => 'الأهداف';

  @override
  String get hubSatisfaction => 'الرضا';

  @override
  String hubSatisfactionPct(int pct) {
    return 'الرضا $pct%';
  }

  @override
  String hubResidents(int pop, int cap) {
    return 'السكان $pop، والبيوت تتّسع لـ $cap';
  }

  @override
  String get hubDevelopTitle => 'ماذا نطوّر؟';

  @override
  String get hubShowMe => 'أرني';

  @override
  String get hubNothingToDo => 'لا شيء عاجل. الناس بخير!';

  @override
  String get hubNeedsTitle => 'الاحتياجات';

  @override
  String hubServed(int served, int total) {
    return 'تمت خدمة $served من $total';
  }

  @override
  String get hubNoFreeParcel => 'لا توجد قطعة أرض فارغة. اشترِ أرضًا أولًا.';

  @override
  String hubBuilt(int count) {
    return 'تم بناء: $count';
  }

  @override
  String hubFreeParcels(int count) {
    return 'قطع الأرض الفارغة: $count';
  }

  @override
  String bldServes(int n) {
    return 'يخدم $n';
  }

  @override
  String bldUpkeepPerSec(String amount) {
    return 'الصيانة $amount/ث';
  }

  @override
  String get bldCapacityLabel => 'السعة';

  @override
  String bldBudgetPerSec(String amount) {
    return 'الميزانية ‎$amount/ث';
  }

  @override
  String get buildHereTitle => 'ابنِ هنا';

  @override
  String get buildSizeS => 'قطعة صغيرة';

  @override
  String get buildSizeL => 'قطعة كبيرة';

  @override
  String get buildNoTypes => 'لا يمكن بناء شيء على هذه القطعة بعد.';

  @override
  String upgradeToLevel(int level) {
    return 'طوّر إلى المستوى $level';
  }

  @override
  String get parcelBuilding => 'قيد الإنشاء';

  @override
  String parcelUpgrading(int level) {
    return 'يُطوَّر إلى المستوى $level';
  }

  @override
  String get landIntro => 'اشترِ أرضًا لتحصل على قطع جديدة للبناء.';

  @override
  String landParcels(int count) {
    return 'قطع الأرض: $count';
  }

  @override
  String get landBuy => 'اشترِ';

  @override
  String get landOwned => 'ملكك';

  @override
  String get budgetTitle => 'ميزانية المدينة';

  @override
  String budgetBalance(String amount) {
    return 'الرصيد ‎$amount/ث';
  }

  @override
  String get budgetDeficitNote =>
      'تكاليف الصيانة أعلى من الإيجار: يُخصم الباقي من دخلك.';

  @override
  String get budgetSurplusNote =>
      'الإيجار يغطي كل تكاليف الصيانة. والباقي يذهب إلى محفظتك.';

  @override
  String get budgetUnderfunded =>
      'التمويل ناقص! تعمل الخدمات بنصف قوتها حتى تتعافى الميزانية.';

  @override
  String get goalsStepsTitle => 'الخطة';

  @override
  String get goalsFinalTitle => 'الأهداف النهائية';

  @override
  String get goalsCurrent => 'الآن';

  @override
  String toastBuildStarted(String name) {
    return 'بدأ بناء $name';
  }

  @override
  String toastUpgradeStarted(String name, int level) {
    return 'جارٍ تطوير $name إلى المستوى $level';
  }

  @override
  String bannerBuilt(String name) {
    return 'اكتمل بناء $name!';
  }

  @override
  String bannerUpgraded(String name, int level) {
    return '$name الآن في المستوى $level!';
  }

  @override
  String bannerDistrict(String district) {
    return 'حي $district صار لك!';
  }

  @override
  String get bannerUnderfunded => 'الميزانية فارغة! الخدمات بنصف قوتها';

  @override
  String get bannerFunded => 'تعافت الميزانية. عادت الخدمات';

  @override
  String get guideTipCity1 =>
      'الزر المستدير ذو الوجه يعرض شعور الناس. اضغط عليه لترى ما تبنيه تاليًا.';

  @override
  String get guideTipCity2 =>
      'تعمل المباني فور شرائها. اضغط على قطعة فارغة لترى أثر كل مبنى قبل أن تدفع.';

  @override
  String get guideTipCity3 =>
      'كل خدمة تصل إلى عدد محدود من الناس. طوّرها أو ابنِ أخرى حين ينخفض شريطها.';

  @override
  String get achName_ads10 => 'عمدة برعاية الإعلانات';

  @override
  String get achDesc_ads10 => 'شاهد 10 إعلانات للعملات المجانية.';

  @override
  String get bld_shelter_name => 'ملجأ طوارئ';

  @override
  String get bld_shelter_desc =>
      'يحمي السكان ويوفر الإغاثة أثناء الكوارث الطبيعية وحالات الطوارئ.';

  @override
  String get disaster_flood_name => 'فيضان';

  @override
  String get disaster_storm_name => 'عاصفة';

  @override
  String get disaster_fire_name => 'حريق';

  @override
  String get disaster_incident_name => 'حادث';

  @override
  String get disaster_warning_flood =>
      'تحذير من الفيضان: رصد ارتفاع منسوب المياه!';

  @override
  String get disaster_warning_storm => 'تحذير من العاصفة: رياح عاتية تقترب!';

  @override
  String get disaster_warning_fire => 'تحذير من الحريق: النيران تنتشر بسرعة!';

  @override
  String get disaster_warning_incident =>
      'تحذير من حادث: تم الإبلاغ عن حالة طوارئ!';

  @override
  String get disaster_phase_warning => 'تحذير';

  @override
  String get disaster_phase_preparation => 'استعداد';

  @override
  String get disaster_phase_impact => 'الذروة';

  @override
  String get disaster_phase_incident => 'حادث';

  @override
  String get disaster_phase_recovery => 'تعافي';

  @override
  String get disaster_help_ad => 'مساعدة الطوارئ';

  @override
  String get barCity => 'المدينة';

  @override
  String get barShop => 'المتجر';

  @override
  String get barBuild => 'البناء';

  @override
  String get barUpgrades => 'الترقيات';

  @override
  String get hubTabOverview => 'نظرة عامة';

  @override
  String get hubTabIndicators => 'المؤشرات';

  @override
  String get hubTabNeeds => 'الاحتياجات';

  @override
  String get hubSecCity => 'المدينة';

  @override
  String get hubSecGoals => 'الأهداف';

  @override
  String get hubSecCollection => 'المجموعة';

  @override
  String get hubSubIndicators => 'مدى رضا كل جزء من المدينة.';

  @override
  String get hubSubNeeds => 'ما يطلبه الناس وأي مبنى يلبّيه.';

  @override
  String get hubSubChallenges => 'مهام صغيرة بهدايا. أنهِها لتطيل سلسلتك.';

  @override
  String get hubSubCalendar => 'افتح اللعبة كل يوم لهدية أكبر.';

  @override
  String get hubSubLandmarks => 'ابنِ معالم عظيمة للإقليم كله.';

  @override
  String get hubSubRank => 'الأوسمة ترفع رتبتك وتفتح المزايا.';

  @override
  String get hubSubRegion => 'خمس مدن ونجومها ومكافآتها.';

  @override
  String cityPopCap(int pop, int cap) {
    return 'السكان: $pop / $cap';
  }

  @override
  String cityNetIncomeSec(String val) {
    return 'صافي الدخل: $val/ث';
  }

  @override
  String cityStageProgress(int val) {
    return 'تقدم المرحلة: $val%';
  }

  @override
  String cityDisasterState(String status) {
    return 'الكارثة: $status';
  }

  @override
  String get cityDisasterCalm => 'مستقرة وجاهزة';

  @override
  String cityDisasterActive(String name, int pct) {
    return 'نشطة: $name (خصم $pct%)';
  }

  @override
  String get needStatusCovered => 'مغطى';

  @override
  String needStatusDeficit(int amount) {
    return 'النقص: $amount';
  }

  @override
  String needFixedBy(String name) {
    return 'يغطيه: $name';
  }

  @override
  String get needActionBuild => 'ابنِ';

  @override
  String get needActionUpgrade => 'رقِّ';

  @override
  String get boostMaxed => 'مضاعف الدخل مكتمل (30 د)!';

  @override
  String get autoCollect => 'الجمع التلقائي';

  @override
  String get autoCollectActive => 'مفعَّل';

  @override
  String get autoCollectInactive => 'غير مفعَّل';

  @override
  String get autoCollectAlwaysManual => 'يدوي دائماً';

  @override
  String get autoCollectActivate => 'فعّل الجمع التلقائي';

  @override
  String get autoCollectNeedsManager => 'عيّن مديراً أولاً';

  @override
  String get shopTitle => 'المتجر';

  @override
  String get shopTabShop => 'المتجر';

  @override
  String get shopDailyGift => 'الهدية اليومية';

  @override
  String shopDailyStreak(int n) {
    return 'أيام متتالية: $n';
  }

  @override
  String get shopDailyClaim => 'استلم الهدية';

  @override
  String get shopDailyClaimed => 'تم الاستلام';

  @override
  String get shopDailyComeBack => 'عد غداً';

  @override
  String get shopDailyForgive => 'سلسلتك تبقى إن فاتك يوم واحد';

  @override
  String get shopWheelTitle => 'عجلة الحظ';

  @override
  String get shopWheelSpin => 'أدِر العجلة';

  @override
  String shopWheelPrizeWon(String prize) {
    return 'حصلت على: $prize';
  }

  @override
  String get shopSectionFree => 'عروض مجانية وإعلانات';

  @override
  String get shopSectionGems => 'سوق الجواهر';

  @override
  String get shopAdGems => '+2 جوهرة';

  @override
  String get shopAdCoins => '10 دقائق دخل';

  @override
  String get shopCoinsTier1 => '3 دقائق دخل';

  @override
  String get shopCoinsTier2 => '9 دقائق دخل';

  @override
  String get shopCoinsTier3 => '24 دقيقة دخل';

  @override
  String get offline4x => 'مضاعفة 4× بالجواهر';

  @override
  String shopRemainingDaily(int n) {
    return 'المتبقي اليوم: $n';
  }

  @override
  String shopCooldown(String time) {
    return 'تبريد: $time';
  }

  @override
  String get shopNotEnoughGems => 'لا تملك جواهر كافية';

  @override
  String get shopGems => 'جواهر';

  @override
  String mgrIncomeBoost(int pct) {
    return 'دخل المبنى +$pct%';
  }

  @override
  String get assignManager => 'تعيين مدير';

  @override
  String get changeManager => 'تغيير';

  @override
  String get unassignManager => 'إلغاء التعيين';

  @override
  String get managerAssignedHere => 'معيّن هنا';

  @override
  String managerAssignedTo(String building) {
    return 'معيّن في $building';
  }

  @override
  String get managerFree => 'حر';

  @override
  String get managerPickerTitle => 'اختيار مدير';

  @override
  String get swapManager => 'تبديل';

  @override
  String get noManagerAssigned => 'لا يوجد مدير';

  @override
  String get managerAssignedToast => 'تم تعيين المدير بنجاح';

  @override
  String get managerUnassignedToast => 'تم إلغاء تعيين المدير';

  @override
  String get buildFreeUpgradeTitle => 'ترقية مجانية للجميع';

  @override
  String get buildFreeUpgradeSubtitle =>
      'شاهد 3 إعلانات لترقية جميع المباني مستوى واحداً';

  @override
  String buildFreeUpgradeWatch(Object cur) {
    return 'شاهد إعلان ($cur/3)';
  }

  @override
  String get buildFreeUpgradeMaxCap => 'جميع المباني في الحد الأقصى';

  @override
  String get buildDialogTitle => 'البناء والتطوير';

  @override
  String get buildTabBuildings => 'المباني';

  @override
  String get buildTabParcels => 'القطع الفارغة';

  @override
  String get buildUpgradeBtn => 'ترقية';

  @override
  String get buildMaxLevel => 'الحد الأقصى';

  @override
  String get buildEmptyParcelReady => 'قطعة فارغة - جاهزة للبناء';

  @override
  String get buildParcelLocked => 'مقفل - يتطلب مستوى أعلى';

  @override
  String get buildZoneHousing => 'حي سكني';

  @override
  String get buildZoneCare => 'حي خدمات';

  @override
  String get buildZoneUtility => 'حي مرافق';

  @override
  String get buildNoEmptyParcels => 'لا توجد قطع فارغة حالياً';

  @override
  String get bld_shop_name => 'متجر';

  @override
  String get bld_shop_desc =>
      'يبيع للجيران: يحب البيوت والحدائق المجاورة ويكره متجراً منافساً بجانبه.';

  @override
  String get bld_workshop_name => 'ورشة';

  @override
  String get bld_workshop_desc =>
      'دخل كبير، لكن الضجيج والدخان يزعجان البيوت المجاورة. تحب المتاجر والورش الأخرى.';

  @override
  String get need_trade => 'الدخل';

  @override
  String get zone_commerce => 'التجارة';

  @override
  String get placeCancel => 'إلغاء';

  @override
  String get placePickLot => 'اختر قطعة: الرقم هو أثرها على جيرانها';

  @override
  String placeBuildHere(String cost) {
    return 'ابنِ هنا · $cost';
  }

  @override
  String placeMoveHere(String cost) {
    return 'انقل إلى هنا · $cost';
  }

  @override
  String get placeNoLot => 'لا توجد قطعة فارغة لهذا المبنى';

  @override
  String get placeReserve => 'اترك مكاناً للمباني التي تحتاجها أهدافك أولاً';

  @override
  String get placeMove => 'نقل';

  @override
  String get placeMoveHint => 'اختر القطعة الجديدة لهذا المبنى';

  @override
  String get palTitle => 'ماذا تريد أن تبني؟';

  @override
  String get palLocked => 'مقفل';

  @override
  String palFree(int n) {
    return '$n متاحة';
  }

  @override
  String get faceTooltip => 'مزاج المدينة';

  @override
  String get barCouncil => 'المجلس';

  @override
  String get goalDoneTitle => 'اكتمل الهدف!';

  @override
  String get goalDoubleAd => 'ضاعفها';

  @override
  String get goalDoubleHint => 'شاهد إعلاناً قصيراً لتنال ضعف المكافأة';

  @override
  String get req_night_market_text =>
      'صاحب المتجر يريد أن يبقى مفتوحاً في الليل.';

  @override
  String get req_night_market_a => 'افتح متأخراً';

  @override
  String get req_night_market_b => 'حافظ على الهدوء';

  @override
  String get req_bakery_queue_text => 'طابور طويل أمام المخبز.';

  @override
  String get req_bakery_queue_a => 'وزّع خبزاً مجانياً';

  @override
  String get req_bakery_queue_b => 'دعهم ينتظرون';

  @override
  String get req_park_bench_text => 'الجيران يطلبون مقاعد أكثر في الحديقة.';

  @override
  String get req_park_bench_a => 'اشترِ مقاعد';

  @override
  String get req_park_bench_b => 'وفّر المال';

  @override
  String get req_school_trip_text => 'المدرسة تخطط لرحلة إلى الحقول.';

  @override
  String get req_school_trip_a => 'ادفع ثمن الحافلة';

  @override
  String get req_school_trip_b => 'ابقَ في الصف';

  @override
  String get req_school_trip_thanks_text => 'الأطفال يشكرونك بأغنية.';

  @override
  String get req_school_trip_thanks_a => 'صفّق معهم';

  @override
  String get req_school_trip_thanks_b => 'لوّح من النافذة';

  @override
  String get req_clinic_night_text => 'العيادة تحتاج ممرضة ليلية.';

  @override
  String get req_clinic_night_a => 'وظّف واحدة';

  @override
  String get req_clinic_night_b => 'وزّع المناوبات';

  @override
  String get req_garbage_smell_text => 'رائحة تنتشر في الشارع.';

  @override
  String get req_garbage_smell_a => 'نظّف اليوم';

  @override
  String get req_garbage_smell_b => 'افتح النوافذ';

  @override
  String get req_market_day_text => 'المزارعون يريدون يوم سوق في الساحة.';

  @override
  String get req_market_day_a => 'اسمح به';

  @override
  String get req_market_day_b => 'اعتذر بلطف';

  @override
  String get req_lost_cat_text => 'طفل أضاع قطته قرب البيوت.';

  @override
  String get req_lost_cat_a => 'ساعد في البحث';

  @override
  String get req_lost_cat_b => 'علّق إعلاناً';

  @override
  String get req_power_flicker_text => 'الأضواء ترتجف في المساء.';

  @override
  String get req_power_flicker_a => 'أصلح الخط';

  @override
  String get req_power_flicker_b => 'استخدم الشموع الليلة';

  @override
  String get req_water_leak_text => 'أنبوب يتسرب تحت الطريق.';

  @override
  String get req_water_leak_a => 'احفر الآن';

  @override
  String get req_water_leak_b => 'رقّعه لاحقاً';

  @override
  String get req_new_neighbour_text => 'عائلة تريد السكن في الجوار.';

  @override
  String get req_new_neighbour_a => 'رحّب بهم';

  @override
  String get req_new_neighbour_b => 'اطلب عربوناً';

  @override
  String get req_street_music_text => 'عازف يعزف عند الزاوية.';

  @override
  String get req_street_music_a => 'دعه يعزف';

  @override
  String get req_street_music_b => 'اطلب منه المغادرة';

  @override
  String get req_tool_shed_text => 'الورشة تعرض بناء مخزن أدوات.';

  @override
  String get req_tool_shed_a => 'اقبل';

  @override
  String get req_tool_shed_b => 'اترك الساحة مفتوحة';

  @override
  String get req_festival_lights_text => 'القرية تريد فوانيس لليلة الحصاد.';

  @override
  String get req_festival_lights_a => 'اشترِ فوانيس';

  @override
  String get req_festival_lights_b => 'استخدم القديمة';

  @override
  String get req_festival_crowd_text => 'حشد يتجمع تحت الفوانيس.';

  @override
  String get req_festival_crowd_a => 'بع الوجبات الخفيفة';

  @override
  String get req_festival_crowd_b => 'استمتع بالليل';

  @override
  String get req_shelter_drill_text => 'الملجأ يطلب تدريباً على السلامة.';

  @override
  String get req_shelter_drill_a => 'نفّذ التدريب';

  @override
  String get req_shelter_drill_b => 'علّق إرشادات';

  @override
  String get req_crow_fields_text => 'الغربان تأكل البذور في الحقول الشرقية.';

  @override
  String get req_crow_fields_a => 'اصنع فزاعة';

  @override
  String get req_crow_fields_b => 'تقاسم الخسارة';

  @override
  String get req_too_noisy_text => 'الجيران يشتكون من ضجيج الورشة.';

  @override
  String get req_too_noisy_a => 'ابنِ جداراً';

  @override
  String get req_too_noisy_b => 'ساعات أقل';

  @override
  String get req_dry_well_text => 'البئر القديم يشحّ هذا الأسبوع.';

  @override
  String get req_dry_well_a => 'احفر أعمق';

  @override
  String get req_dry_well_b => 'قنّن الماء';

  @override
  String get req_bridge_toll_text => 'تاجر يقترح رسماً صغيراً على الجسر.';

  @override
  String get req_bridge_toll_a => 'وافق';

  @override
  String get req_bridge_toll_b => 'أبقِه مجانياً';

  @override
  String get req_garden_club_text => 'نادي البستنة يريد حوض زهور.';

  @override
  String get req_garden_club_a => 'ازرع زهوراً';

  @override
  String get req_garden_club_b => 'ازرع خضاراً';

  @override
  String get req_stray_dogs_text => 'كلاب ضالة تتبع الأطفال إلى البيت.';

  @override
  String get req_stray_dogs_a => 'ابنِ مأوى';

  @override
  String get req_stray_dogs_b => 'أطعمهم';

  @override
  String get req_old_clock_text => 'برج الساعة القديم توقف.';

  @override
  String get req_old_clock_a => 'أصلحه';

  @override
  String get req_old_clock_b => 'اتركه';

  @override
  String get req_rainy_roofs_text => 'المطر قادم والأسقف تحتاج ترقيعاً.';

  @override
  String get req_rainy_roofs_a => 'رقّع الأسقف';

  @override
  String get req_rainy_roofs_b => 'وزّع دلاءً';

  @override
  String get req_trade_fair_text => 'قرى مجاورة تدعوك إلى معرض تجاري.';

  @override
  String get req_trade_fair_a => 'اذهب وتاجر';

  @override
  String get req_trade_fair_b => 'أرسل سلة هدايا';

  @override
  String get req_library_corner_text => 'المدرسة تطلب ركن قراءة.';

  @override
  String get req_library_corner_a => 'موّله';

  @override
  String get req_library_corner_b => 'اجمع كتباً قديمة';

  @override
  String get req_fire_safety_text => 'شخص ترك نار موقد مشتعلة ليلاً.';

  @override
  String get req_fire_safety_a => 'أقم حديث سلامة';

  @override
  String get req_fire_safety_b => 'علّق لافتة تحذير';

  @override
  String get req_c2_power_lines_text =>
      'خطوط الكهرباء القديمة تطنّ فوق شارع المدرسة.';

  @override
  String get req_c2_power_lines_a => 'ادفن الكابلات';

  @override
  String get req_c2_power_lines_b => 'رقّعها مؤقتاً';

  @override
  String get req_c2_spare_generator_text =>
      'محطة الكهرباء تعرض مولداً احتياطياً ليوم واحد.';

  @override
  String get req_c2_spare_generator_a => 'شغّل المحلات';

  @override
  String get req_c2_spare_generator_b => 'أضئ البيوت';

  @override
  String get req_c2_storm_shutters_text =>
      'غيوم داكنة تقترب، والمصاريع معروضة للبيع.';

  @override
  String get req_c2_storm_shutters_a => 'مصاريع للجميع';

  @override
  String get req_c2_storm_shutters_b => 'وفّر نقودك';

  @override
  String get req_c2_night_crew_text => 'الأضواء ظلّت ترتعش طوال المساء.';

  @override
  String get req_c2_night_crew_a => 'أجر طاقماً ليلياً';

  @override
  String get req_c2_night_crew_b => 'وزّع الشموع';

  @override
  String get req_c2_reading_hour_text => 'المكتبة تريد ساعة قراءة للأطفال.';

  @override
  String get req_c2_reading_hour_a => 'ابدأ ساعة القراءة';

  @override
  String get req_c2_reading_hour_b => 'بِع الكتب القديمة';

  @override
  String get req_c2_bank_line_text => 'طابور طويل يمتدّ خارج البنك.';

  @override
  String get req_c2_bank_line_a => 'افتح شباكاً ثانياً';

  @override
  String get req_c2_bank_line_b => 'قدّم الشاي في الخارج';

  @override
  String get req_c2_school_bus_text => 'بعض التلاميذ يمشون طويلاً إلى المدرسة.';

  @override
  String get req_c2_school_bus_a => 'شغّل حافلة مدرسية';

  @override
  String get req_c2_school_bus_b => 'دعهم يمشون';

  @override
  String get req_c2_quiet_ward_text => 'المستشفى يريد جناحاً جديداً هادئاً.';

  @override
  String get req_c2_quiet_ward_a => 'ابنِ الجناح';

  @override
  String get req_c2_quiet_ward_b => 'أجّر الغرفة';

  @override
  String get req_c2_flu_week_text =>
      'موسم الإنفلونزا يقترب والعيادة تطلب العون.';

  @override
  String get req_c2_flu_week_a => 'موّل أسبوع التطعيم';

  @override
  String get req_c2_flu_week_b => 'تجاوزه هذا العام';

  @override
  String get req_c2_police_scooter_text =>
      'الشرطة تطلب دراجة نارية لدوريات السوق.';

  @override
  String get req_c2_police_scooter_a => 'اشترِ الدراجة';

  @override
  String get req_c2_police_scooter_b => 'أبقِ الدراجات القديمة';

  @override
  String get req_c2_two_squares_text => 'حيّان يريدان النافورة الجديدة.';

  @override
  String get req_c2_two_squares_a => 'ساحة في الشرق';

  @override
  String get req_c2_two_squares_b => 'زقاق محلات في الغرب';

  @override
  String get req_c2_clogged_gutters_text => 'المطر قادم والمزاريب مسدودة.';

  @override
  String get req_c2_clogged_gutters_a => 'استأجر طاقماً';

  @override
  String get req_c2_clogged_gutters_b => 'الجيران ينظّفون';

  @override
  String get req_c2_water_tower_text => 'خزّان المياه يحتاج إلى طلاء جديد.';

  @override
  String get req_c2_water_tower_a => 'اطلِه بلون زاهٍ';

  @override
  String get req_c2_water_tower_b => 'اتركه صدئاً';

  @override
  String get req_c2_storm_closing_text =>
      'عاصفة قادمة، والمحلات تطلب الإغلاق مبكراً.';

  @override
  String get req_c2_storm_closing_a => 'ابقَ مفتوحاً';

  @override
  String get req_c2_storm_closing_b => 'أغلق وأمّن';

  @override
  String get req_c2_siren_order_text =>
      'الورشة تعرض صنع صفّارات إنذار للعواصف.';

  @override
  String get req_c2_siren_order_a => 'اطلب الصفّارات';

  @override
  String get req_c2_siren_order_b => 'احتفظ بالنقود';

  @override
  String get req_c2_park_lanterns_text =>
      'الأهالي يريدون فوانيس للتنزّه مساءً.';

  @override
  String get req_c2_park_lanterns_a => 'علّق الفوانيس';

  @override
  String get req_c2_park_lanterns_b => 'اسمح بأكشاك الليل';

  @override
  String get req_c2_school_leak_text => 'سقف المدرسة يتسرّب بعد كل مطر.';

  @override
  String get req_c2_school_leak_a => 'أصلح السقف';

  @override
  String get req_c2_school_leak_b => 'درّس في المكتبة';

  @override
  String get req_c2_sorting_bins_text => 'مكبّ النفايات يقترح حاويات للفرز.';

  @override
  String get req_c2_sorting_bins_a => 'اشترِ حاويات الفرز';

  @override
  String get req_c2_sorting_bins_b => 'بِع الخردة';

  @override
  String get req_c2_harvest_stage_text => 'البلدة تريد منصة للحصاد في الساحة.';

  @override
  String get req_c2_harvest_stage_a => 'ابنِ المنصة';

  @override
  String get req_c2_harvest_stage_b => 'نزهة بسيطة فقط';

  @override
  String get req_c2_storm_watch_text =>
      'متطوعون يريدون التدرّب على مراقبة العاصفة.';

  @override
  String get req_c2_storm_watch_a => 'نفّذ التدريب';

  @override
  String get req_c2_storm_watch_b => 'علّق إعلاناً';

  @override
  String get req_c3_filter_chimney_text => 'دخان يتصاعد من مدخنة المصنع.';

  @override
  String get req_c3_filter_chimney_a => 'ركّب مرشحات جديدة';

  @override
  String get req_c3_filter_chimney_b => 'أضف ورديات إضافية';

  @override
  String get req_c3_night_match_text => 'المشجعون يملؤون الملعب لمباراة ليلية.';

  @override
  String get req_c3_night_match_a => 'بِع تذاكر أكثر';

  @override
  String get req_c3_night_match_b => 'مقاعد مجانية للأطفال';

  @override
  String get req_c3_weekend_sale_text =>
      'المجمّع التجاري يخطط لتخفيضات نهاية الأسبوع.';

  @override
  String get req_c3_weekend_sale_a => 'شارك في التخفيضات';

  @override
  String get req_c3_weekend_sale_b => 'أبقِ الأسعار';

  @override
  String get req_c3_tour_group_text => 'فوج سياحي كبير يحتاج غرفاً في الفندق.';

  @override
  String get req_c3_tour_group_a => 'افتح كل الغرف';

  @override
  String get req_c3_tour_group_b => 'حافظ على هدوء الليل';

  @override
  String get req_c3_tower_lift_text => 'مصعد البرج يتوقف عند الظهر.';

  @override
  String get req_c3_tower_lift_a => 'استدعِ فريق الصيانة';

  @override
  String get req_c3_tower_lift_b => 'استخدموا الدرج';

  @override
  String get req_c3_new_lab_text => 'الجامعة تطلب مختبراً جديداً.';

  @override
  String get req_c3_new_lab_a => 'موّل المختبر';

  @override
  String get req_c3_new_lab_b => 'ليس هذا العام';

  @override
  String get req_c3_student_beds_text =>
      'الطلاب يحتاجون سكناً قرب الحرم الجامعي.';

  @override
  String get req_c3_student_beds_a => 'حوّل البيوت القديمة';

  @override
  String get req_c3_student_beds_b => 'دعهم يتنقّلون';

  @override
  String get req_c3_campus_fair_text => 'الطلاب يخططون لمعرض شارع قرب الجامعة.';

  @override
  String get req_c3_campus_fair_a => 'أغلق الشارع';

  @override
  String get req_c3_campus_fair_b => 'بِع أماكن البسطات';

  @override
  String get req_c3_hydrants_text =>
      'رجال الإطفاء وجدوا صنابير حريق صدئة في الشوارع القديمة.';

  @override
  String get req_c3_hydrants_a => 'استبدل الصنابير';

  @override
  String get req_c3_hydrants_b => 'افحصها لاحقاً';

  @override
  String get req_c3_school_drill_text =>
      'المدرسة تريد تدريب إخلاء مع شاحنة إطفاء حقيقية.';

  @override
  String get req_c3_school_drill_a => 'ادعُ شاحنة الإطفاء';

  @override
  String get req_c3_school_drill_b => 'تدرّب بالصفّارات';

  @override
  String get req_c3_old_wiring_text => 'أسلاك قديمة تطقطق في أقدم شارع.';

  @override
  String get req_c3_old_wiring_a => 'أعد تمديد الأسلاك';

  @override
  String get req_c3_old_wiring_b => 'علّق تحذيراً';

  @override
  String get req_c3_dry_lawn_text => 'عشب الحديقة جاف كالقشّ.';

  @override
  String get req_c3_dry_lawn_a => 'اسقِ المروج';

  @override
  String get req_c3_dry_lawn_b => 'قصّه وبِع التبن';

  @override
  String get req_c3_grill_spots_text => 'العائلات تريد الشواء في الحديقة.';

  @override
  String get req_c3_grill_spots_a => 'اسمح بمواقد الشواء';

  @override
  String get req_c3_grill_spots_b => 'لا نار مكشوفة';

  @override
  String get req_c3_brass_band_text =>
      'فرقة الشرطة الموسيقية تريد المسير في الشارع الكبير.';

  @override
  String get req_c3_brass_band_a => 'أغلق الشارع';

  @override
  String get req_c3_brass_band_b => 'اعزف في الساحة';

  @override
  String get req_c3_rush_hour_text => 'ازدحام ساعة الذروة يخنق الشارع كل مساء.';

  @override
  String get req_c3_rush_hour_a => 'ركّب إشارات مرور';

  @override
  String get req_c3_rush_hour_b => 'وظّف شرطي مرور';

  @override
  String get req_c3_peak_power_text =>
      'استهلاك الكهرباء في المدينة يبلغ ذروة جديدة.';

  @override
  String get req_c3_peak_power_a => 'خفّف إنارة الشوارع';

  @override
  String get req_c3_peak_power_b => 'اشترِ كهرباء إضافية';

  @override
  String get req_c3_water_pumps_text => 'ضغط المياه ينخفض في الطوابق العليا.';

  @override
  String get req_c3_water_pumps_a => 'ركّب مضخّات';

  @override
  String get req_c3_water_pumps_b => 'قنّن الماء ليلاً';

  @override
  String get req_c3_shelter_shelves_text =>
      'ملجأ الطوارئ ينقصه الأغطية والمصابيح.';

  @override
  String get req_c3_shelter_shelves_a => 'املأ الرفوف';

  @override
  String get req_c3_shelter_shelves_b => 'اطلب التبرعات';

  @override
  String get req_c3_roof_gardens_text => 'السكان يحلمون بحدائق على الأسطح.';

  @override
  String get req_c3_roof_gardens_a => 'موّل حدائق الأسطح';

  @override
  String get req_c3_roof_gardens_b => 'أجّر الأسطح للمحلات';

  @override
  String get req_c3_extra_truck_text =>
      'قائد الإطفاء يريد شاحنة إضافية قبل موسم الجفاف.';

  @override
  String get req_c3_extra_truck_a => 'اشترِ الشاحنة';

  @override
  String get req_c3_extra_truck_b => 'انتظر موسماً';

  @override
  String get req_c3_old_quarter_text =>
      'الحيّ القديم والأبراج الجديدة يطلبان المال.';

  @override
  String get req_c3_old_quarter_a => 'رمّم الحيّ القديم';

  @override
  String get req_c3_old_quarter_b => 'وسّع الأبراج';

  @override
  String get reqTitle => 'جار يطلب منك';

  @override
  String reqEffectCoins(String n) {
    return '+$n عملة';
  }

  @override
  String reqEffectGems(String n) {
    return '+$n جوهرة';
  }

  @override
  String reqEffectMood(String n) {
    return 'الرضا +$n';
  }

  @override
  String reqEffectBoost(String pct, String min) {
    return 'الدخل $pct لمدة $min دقيقة';
  }

  @override
  String reqCostCoins(String n) {
    return 'يكلّف $n عملة';
  }

  @override
  String get reqMarker => 'جار يريد التحدث';

  @override
  String levelGateNeeds(int n) {
    return 'ابنِ $n أخرى في القرية';
  }

  @override
  String get incident_fire => 'حريق';

  @override
  String get incident_leak => 'تسرّب ماء';

  @override
  String get incident_blackout => 'انقطاع كهرباء';

  @override
  String get incident_sickness => 'مرضى في الحي';

  @override
  String get crew_general => 'فريق';

  @override
  String get crew_fire => 'فريق إطفاء';

  @override
  String get crew_repair => 'فريق صيانة';

  @override
  String get crew_medical => 'فريق طبي';

  @override
  String emgIncident(String kind) {
    return '$kind: أرسل فريقاً';
  }

  @override
  String get emgCrewsBusy => 'كل الفرق مشغولة';

  @override
  String get emgSendCrew => 'أرسل فريقاً';

  @override
  String emgIncidentLost(String kind, String coins) {
    return 'لم يُوقَف: $kind ‎-$coins';
  }

  @override
  String emgIncidentSaved(String kind, String coins) {
    return 'تمت المعالجة: $kind ‎+$coins';
  }

  @override
  String finaleWave(String n, String total) {
    return 'الموجة $n/$total';
  }

  @override
  String finalePrep(String n, String picked) {
    return 'استعدّ: اختر $n من 4 ($picked/$n)';
  }

  @override
  String get finalePickParcel => 'المس مبنى';

  @override
  String get finaleOptBarrier => 'حواجز';

  @override
  String get finaleOptGenerator => 'مولّد';

  @override
  String get finaleOptCrew => 'فريق';

  @override
  String get finaleOptShelter => 'ملجأ';

  @override
  String get finaleDescBarrier =>
      'مبنى وجيرانه: الضربات هناك تسبّب ضرراً خفيفاً فقط.';

  @override
  String get finaleDescGenerator => 'مبنى واحد آمن: لا شيء يصيبه.';

  @override
  String get finaleDescCrew => 'فريق إضافي طوال الموجات.';

  @override
  String get finaleDescShelter =>
      'السكان في أمان: نصف خسارة الرضا وإصلاح أسرع.';

  @override
  String get finaleDescDefault => 'اختر استعدادين ثم اضغط جاهز.';

  @override
  String get finaleReady => 'جاهز';

  @override
  String get finaleResultTitle => 'انتهت الكارثة';

  @override
  String finaleResultSaved(String saved, String total) {
    return 'تم إيقاف $saved من $total ضربة';
  }

  @override
  String finaleResultReward(String coins) {
    return 'المكافأة: $coins';
  }

  @override
  String get finaleResultOk => 'متابعة';

  @override
  String finaleStars(String n) {
    return '$n نجوم';
  }

  @override
  String get councilBranch_economy => 'الاقتصاد';

  @override
  String get councilBranch_building => 'البناء';

  @override
  String get councilBranch_services => 'الخدمات';

  @override
  String get councilBranch_crisis => 'الطوارئ';

  @override
  String get councilBranch_people => 'الناس';

  @override
  String get councilBranch_legacy => 'الإرث';

  @override
  String get councilNode_eco_income_1_name => 'أيام السوق';

  @override
  String councilNode_eco_income_1_desc(String v) {
    return 'الدخل +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_eco_income_2_name => 'معرض التجارة';

  @override
  String councilNode_eco_income_2_desc(String v) {
    return 'الدخل +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_eco_income_3_name => 'الدفتر الذهبي';

  @override
  String councilNode_eco_income_3_desc(String v) {
    return 'الدخل +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_eco_offline_name => 'المناوبة الليلية';

  @override
  String councilNode_eco_offline_desc(String v) {
    return 'تستمر أرباح غيابك $v ساعة إضافية مع كل مستوى.';
  }

  @override
  String get councilNode_eco_collect_name => 'حصّالة البقشيش';

  @override
  String councilNode_eco_collect_desc(String v) {
    return 'كل فقاعة تجمعها تدفع +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_eco_start_name => 'رأس المال الأول';

  @override
  String councilNode_eco_start_desc(String v) {
    return 'كل مدينة جديدة تبدأ بعملات أكثر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_discount_1_name => 'طوب بالجملة';

  @override
  String councilNode_bld_discount_1_desc(String v) {
    return 'تكلفة المباني الجديدة أقل بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_discount_2_name => 'بنّاؤون ودودون';

  @override
  String councilNode_bld_discount_2_desc(String v) {
    return 'تكلفة المباني الجديدة أقل بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_adjacency_1_name => 'جيران طيبون';

  @override
  String councilNode_bld_adjacency_1_desc(String v) {
    return 'فائدة الجيران الجيدين أكبر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_adjacency_2_name => 'شوارع الحدائق';

  @override
  String councilNode_bld_adjacency_2_desc(String v) {
    return 'فائدة الجيران الجيدين أكبر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_upgrade_name => 'قروض التجديد';

  @override
  String councilNode_bld_upgrade_desc(String v) {
    return 'تكلفة الترقيات أقل بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_bld_relocate_name => 'يوم الانتقال';

  @override
  String councilNode_bld_relocate_desc(String v) {
    return 'نقل مبنى مجانًا $v مرة يوميًا مع كل مستوى.';
  }

  @override
  String get councilNode_svc_range_1_name => 'أنابيب أطول';

  @override
  String councilNode_svc_range_1_desc(String v) {
    return 'كل خدمة تغطي $v% أكثر مع كل مستوى.';
  }

  @override
  String get councilNode_svc_range_2_name => 'شبكة واسعة';

  @override
  String councilNode_svc_range_2_desc(String v) {
    return 'كل خدمة تغطي $v% أكثر مع كل مستوى.';
  }

  @override
  String get councilNode_svc_upkeep_name => 'صيانة مقتصدة';

  @override
  String councilNode_svc_upkeep_desc(String v) {
    return 'صيانة الخدمات أرخص بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_svc_transport_name => 'مسارات سريعة';

  @override
  String councilNode_svc_transport_desc(String v) {
    return 'تخفّ الازدحامات المرورية بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_svc_districts_name => 'مكاتب الأحياء';

  @override
  String councilNode_svc_districts_desc(String v) {
    return 'مقعد إضافي لمدير حيّ مع كل مستوى.';
  }

  @override
  String get councilNode_svc_managers_name => 'مديرون محنّكون';

  @override
  String councilNode_svc_managers_desc(String v) {
    return 'يمنح المديرون $v% أكثر مع كل مستوى.';
  }

  @override
  String get councilNode_cr_warning_name => 'صافرات مبكرة';

  @override
  String councilNode_cr_warning_desc(String v) {
    return 'يطول إنذار الكوارث $v ثوانٍ مع كل مستوى.';
  }

  @override
  String get councilNode_cr_damage_1_name => 'مصاريع العواصف';

  @override
  String councilNode_cr_damage_1_desc(String v) {
    return 'تقلّ أضرار الكوارث بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_cr_damage_2_name => 'أسقف مقوّاة';

  @override
  String councilNode_cr_damage_2_desc(String v) {
    return 'تقلّ أضرار الكوارث بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_cr_crews_name => 'فِرق سريعة';

  @override
  String councilNode_cr_crews_desc(String v) {
    return 'تتحرك الفرق وتعمل أسرع بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_cr_free_fix_name => 'استجابة فورية';

  @override
  String councilNode_cr_free_fix_desc(String v) {
    return 'إصلاح $v حادث فورًا كل يوم مع كل مستوى.';
  }

  @override
  String get councilNode_cr_recovery_name => 'تعافٍ سريع';

  @override
  String councilNode_cr_recovery_desc(String v) {
    return 'تتعافى المباني المتضررة أسرع بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_requests_name => 'الباب المفتوح';

  @override
  String councilNode_ppl_requests_desc(String v) {
    return 'هدايا شكر الجيران أكبر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_patience_name => 'آذان صاغية';

  @override
  String councilNode_ppl_patience_desc(String v) {
    return 'يزورك الجيران أبكر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_satisfaction_name => 'روح المهرجان';

  @override
  String councilNode_ppl_satisfaction_desc(String v) {
    return 'رضا السكان +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_decor_name => 'أحواض الزهور';

  @override
  String councilNode_ppl_decor_desc(String v) {
    return '$v مكانان إضافيان للزينة مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_region_name => 'مدن شقيقة';

  @override
  String councilNode_ppl_region_desc(String v) {
    return 'مكافأة دخل الإقليم أكبر بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilNode_ppl_challenge_name => 'حماس يومي';

  @override
  String councilNode_ppl_challenge_desc(String v) {
    return 'مكافآت التحديات +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_leg_stars_name => 'سجل المدينة';

  @override
  String councilNode_leg_stars_desc(String v) {
    return 'نجوم الولاية المنتهية +$v% مع كل مستوى.';
  }

  @override
  String get councilNode_leg_charter_name => 'ميثاق التأسيس';

  @override
  String councilNode_leg_charter_desc(String v) {
    return 'خانة ميثاق إضافية مع كل مستوى.';
  }

  @override
  String get councilNode_leg_landmark_name => 'كبير البنّائين';

  @override
  String councilNode_leg_landmark_desc(String v) {
    return 'المعالم أرخص بنسبة $v% مع كل مستوى.';
  }

  @override
  String get councilTitle => 'مجلس المدينة';

  @override
  String councilStarsAvailable(int n) {
    return '$n نجمة للإنفاق';
  }

  @override
  String get councilStarsHint => 'اكسب النجوم بإنهاء المدن وتحقيق أهدافها.';

  @override
  String councilLevel(int n, int max) {
    return 'المستوى $n من $max';
  }

  @override
  String get councilBuy => 'اشترِ';

  @override
  String get councilMaxed => 'اكتمل';

  @override
  String get councilGift => 'هدية من ترقياتك القديمة';

  @override
  String councilLockedPrereq(String name, int n) {
    return 'يتطلب $name بالمستوى $n';
  }

  @override
  String councilLockedTerm(int n) {
    return 'يتطلب $n ولايات منتهية';
  }

  @override
  String get councilLockedLater => 'يُفتح في تحديث لاحق';

  @override
  String councilNeedStars(int n) {
    return 'ينقصك $n نجمة';
  }

  @override
  String councilBoughtToast(String name, int n) {
    return 'أصبح «$name» بالمستوى $n';
  }

  @override
  String get councilRespec => 'استرجاع نجومي';

  @override
  String councilRespecAsk(int n) {
    return 'استرجاع $n نجمة وإعادة مشترياتك؟ المستويات المجانية من حفظك القديم تبقى.';
  }

  @override
  String get councilRespecYes => 'استرجاع';

  @override
  String get councilRespecNo => 'إبقاء';

  @override
  String councilRespecDone(int n) {
    return 'تم استرجاع $n نجمة';
  }

  @override
  String get councilNothingToRefund => 'لا شيء لاسترجاعه بعد';

  @override
  String get hubTabRegion => 'الإقليم';

  @override
  String get regionTitle => 'الإقليم';

  @override
  String regionStarsTotal(int n, int max) {
    return '$n من $max نجمة';
  }

  @override
  String regionIncomeBonus(String pct) {
    return 'زيادة الدخل $pct% في كل مدينة';
  }

  @override
  String get regionCity_village_name => 'القرية';

  @override
  String get regionCity_town_name => 'البلدة';

  @override
  String get regionCity_city_name => 'المدينة';

  @override
  String get regionCity_harbor_name => 'الميناء';

  @override
  String get regionCity_green_city_name => 'الوادي الأخضر';

  @override
  String get regionMastery_village_finale_3 => 'احصل على 3 نجوم في الفيضان';

  @override
  String get regionMastery_town_finale_3 => 'احصل على 3 نجوم في العاصفة';

  @override
  String get regionMastery_city_no_factory_beside_home => 'لا مصنع بجوار منزل';

  @override
  String get regionMastery_harbor_contracts_on_time => 'سلّم كل عقد في موعده';

  @override
  String get regionMastery_green_city_carbon_neutral => 'أنهِ برصيد كربون نظيف';

  @override
  String get regionStarFinish => 'أنهِ المدينة';

  @override
  String get regionStarGoals => 'حقّق كل أهداف المدينة';

  @override
  String get regionStarMastery => 'الإتقان';

  @override
  String regionUnlockNeeds(int n) {
    return 'ينقصك $n نجمة';
  }

  @override
  String get regionNeedsPrev => 'أنهِ المدينة التي قبلها أولًا';

  @override
  String get regionComingSoon => 'قريبًا';

  @override
  String get regionHere => 'أنت هنا';

  @override
  String get regionFinished => 'منجزة';

  @override
  String get regionLocked => 'مقفلة';

  @override
  String get regionMilestonesTitle => 'مكافآت الإقليم';

  @override
  String regionMilestoneStars(int n) {
    return '$n نجمة';
  }

  @override
  String regionMilestoneGems(int n) {
    return '$n جوهرة';
  }

  @override
  String get regionClaim => 'استلم';

  @override
  String get regionClaimed => 'تم الاستلام';

  @override
  String regionClaimToast(int n) {
    return 'حصلت على $n جوهرة';
  }

  @override
  String regionStarsToast(int n) {
    return 'حصلت مدينتك على $n نجمة جديدة';
  }

  @override
  String get decor_tree_pack_name => 'حزمة أشجار';

  @override
  String get decor_fountain_name => 'نافورة';

  @override
  String get decor_flag_pack_name => 'حزمة أعلام';

  @override
  String get decor_garden_arch_name => 'قوس الحديقة';

  @override
  String get decor_golden_statue_name => 'تمثال ذهبي';

  @override
  String cityDisasterSurvived(String state, int n) {
    return '$state (نجت المدينة من $n)';
  }

  @override
  String councilRowSemantics(String name, int n, int max) {
    return 'ترقية المجلس $name، المستوى $n من $max';
  }

  @override
  String get autoCollectActivateShort => 'افتح';

  @override
  String get offlineGateText =>
      'لا يوجد اتصال بالإنترنت. اتصل لتكمل بناء مدينتك.';

  @override
  String get offlineGateRetry => 'إعادة المحاولة';

  @override
  String get hubTabChallenges => 'التحديات';

  @override
  String get hubTabLandmarks => 'المعالم';

  @override
  String get challengeTitle => 'تحديات اليوم';

  @override
  String challengeStreak(int n) {
    return 'السلسلة: $n أيام';
  }

  @override
  String get challengeStreakHint =>
      'أنجز الثلاثة كل يوم. مكافأة عند 3 و7 أيام متتالية.';

  @override
  String get challengeClaim => 'استلم';

  @override
  String get challengeClaimed => 'تم الاستلام';

  @override
  String challengeDoubleAd(String reward) {
    return 'ضاعفها: $reward';
  }

  @override
  String challengeRewardGems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n جوهرة',
      few: '$n جواهر',
      two: 'جوهرتان',
      one: 'جوهرة',
    );
    return '$_temp0';
  }

  @override
  String challengeRewardCoinHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'دخل $n ساعة',
      few: 'دخل $n ساعات',
      two: 'دخل ساعتين',
      one: 'دخل ساعة',
    );
    return '$_temp0';
  }

  @override
  String challengeRewardDecor(String name) {
    return 'زينة: $name';
  }

  @override
  String challengeStreakBonus(String reward) {
    return 'مكافأة السلسلة: $reward';
  }

  @override
  String challengeProgress(String a, String b) {
    return '$a / $b';
  }

  @override
  String challengeChip(String text) {
    return 'يومي: $text';
  }

  @override
  String get challengeNone => 'تصل تحديات جديدة غدًا.';

  @override
  String challengeDaily_collect_bubbles(int n) {
    return 'اجمع $n فقاعة';
  }

  @override
  String challengeDaily_play_minutes(int n) {
    return 'العب $n دقيقة';
  }

  @override
  String challengeDaily_finish_quests(int n) {
    return 'أنجز $n أهداف';
  }

  @override
  String challengeDaily_upgrade_buildings(int n) {
    return 'رقِّ المباني $n مرات';
  }

  @override
  String challengeDaily_place_buildings(int n) {
    return 'ابنِ $n مباني جديدة';
  }

  @override
  String challengeDaily_good_adjacency(int n) {
    return 'ضع $n مباني بجوار جيران مناسبين';
  }

  @override
  String challengeDaily_move_buildings(int n) {
    return 'انقل $n مباني إلى مكان أفضل';
  }

  @override
  String challengeDaily_answer_requests(int n) {
    return 'أجب عن $n طلبات من السكان';
  }

  @override
  String challengeDaily_reach_satisfaction(int n) {
    return 'بلّغ الرضا $n';
  }

  @override
  String challengeDaily_happy_streak(int n) {
    return 'اتخذ $n قرارات حكيمة في طلبات السكان';
  }

  @override
  String challengeDaily_fix_incidents(int n) {
    return 'عالج $n حوادث بفرقك';
  }

  @override
  String challengeDaily_dispatch_crews(int n) {
    return 'أرسل الفرق $n مرات';
  }

  @override
  String challengeDaily_clear_alerts(int n) {
    return 'أزل $n تنبيهات من المدينة';
  }

  @override
  String challengeDaily_earn_coin_hours(int n) {
    return 'اكسب دخل $n ساعات';
  }

  @override
  String challengeDaily_build_services(int n) {
    return 'ابنِ $n مباني خدمات';
  }

  @override
  String get challengeWeeklyTitle => 'سباق الأسبوع';

  @override
  String get challengeWeekly_small_village => 'أسبوع القرية الصغيرة';

  @override
  String get challengeWeekly_no_factories => 'أسبوع الهواء النقي';

  @override
  String get challengeWeekly_tight_budget => 'أسبوع الميزانية الضيقة';

  @override
  String get challengeWeekly_rainy_week => 'أسبوع المطر';

  @override
  String get challengeWeekly_services_first => 'الخدمات أولاً';

  @override
  String get challengeWeekly_neighbors_matter => 'أسبوع الجيران الطيبين';

  @override
  String get challengeWeekly_hill_town => 'أسبوع مدينة التلال';

  @override
  String get challengeWeekly_market_town => 'أسبوع مدينة السوق';

  @override
  String challengeSprintGoal_population(String n) {
    return 'انمُ إلى $n ساكنًا';
  }

  @override
  String challengeSprintGoal_happiness(String n) {
    return 'ارفع الرضا إلى $n';
  }

  @override
  String challengeSprintGoal_income_per_sec(String n) {
    return 'بلّغ الدخل $n عملة في الثانية';
  }

  @override
  String challengeSprintGoal_service_coverage_pct(String n) {
    return 'ارفع تغطية الخدمات إلى $n%';
  }

  @override
  String challengeSprintGoal_good_adjacency_count(String n) {
    return 'اجعل $n مباني بجيران مناسبين';
  }

  @override
  String challengeSprintIdle(int m) {
    return 'حقق هدف الأسبوع خلال $m دقائق من اللعب. يُحدَّد الهدف عند البدء.';
  }

  @override
  String get challengeSprintStart => 'ابدأ السباق';

  @override
  String challengeSprintTimeLeft(String t) {
    return 'الوقت المتبقي $t';
  }

  @override
  String challengeSprintWon(int n) {
    return 'فزت بالسباق: $n من 3 نجوم!';
  }

  @override
  String get challengeSprintLost => 'انتهى الوقت. حاول مجددًا.';

  @override
  String challengeSprintBest(int n) {
    return 'الأفضل هذا الأسبوع: $n من 3 نجوم';
  }

  @override
  String get challengeSprintOk => 'حسنًا';

  @override
  String get challengeDecorTitle => 'مجموعة الزينة';

  @override
  String get challengeDecorEmpty => 'افز بسباقات الأسبوع لتجمع الزينة.';

  @override
  String get decor_oak_grove_name => 'بستان السنديان';

  @override
  String get decor_rose_garden_name => 'حديقة الورود';

  @override
  String get decor_lantern_row_name => 'صف الفوانيس';

  @override
  String get decor_pond_name => 'بركة';

  @override
  String get decor_clock_post_name => 'عمود الساعة';

  @override
  String get decor_kite_flags_name => 'أعلام الطائرات الورقية';

  @override
  String get decor_bandstand_name => 'منصة الموسيقى';

  @override
  String get decor_bench_set_name => 'مقاعد الحديقة';

  @override
  String get landmark_town_clock_tower_name => 'برج الساعة';

  @override
  String get landmark_town_clock_tower_aura => 'السكان في كل مكان أسعد قليلًا.';

  @override
  String get landmark_grand_fountain_name => 'النافورة الكبرى';

  @override
  String get landmark_grand_fountain_aura =>
      'الإجابات الجيدة عن الطلبات تدفع أكثر.';

  @override
  String get landmark_lighthouse_name => 'المنارة';

  @override
  String get landmark_lighthouse_aura => 'كل تحذير من كارثة يصل أبكر.';

  @override
  String get landmark_old_library_name => 'المكتبة القديمة';

  @override
  String get landmark_old_library_aura => 'ترقيات أرخص ومكافآت تحديات أكبر.';

  @override
  String get landmark_botanical_garden_name => 'الحديقة النباتية';

  @override
  String get landmark_botanical_garden_aura =>
      'سكان أسعد وتعافٍ أسرع بعد الكارثة.';

  @override
  String get landmark_observatory_name => 'المرصد';

  @override
  String get landmark_observatory_aura => 'تحصيل أكبر وأرباح أطول أثناء غيابك.';

  @override
  String get landmark_central_station_name => 'المحطة المركزية';

  @override
  String get landmark_central_station_aura => 'حركة مرور أسلس ودخل أكبر.';

  @override
  String get landmark_science_museum_name => 'متحف العلوم';

  @override
  String get landmark_science_museum_aura => 'المباني الجديدة أرخص.';

  @override
  String get landmark_sky_bridge_name => 'الجسر المعلّق';

  @override
  String get landmark_sky_bridge_aura => 'الخدمات تصل أبعد.';

  @override
  String get landmark_solar_tower_name => 'البرج الشمسي';

  @override
  String get landmark_solar_tower_aura => 'صيانة أقل ودخل أكبر.';

  @override
  String get landmark_harbor_monument_name => 'نصب الميناء';

  @override
  String get landmark_harbor_monument_aura => 'دخل أكبر في كل مدينة.';

  @override
  String get landmark_wind_garden_name => 'حديقة الرياح';

  @override
  String get landmark_wind_garden_aura => 'الكوارث تسبب ضررًا أقل.';

  @override
  String get landmark_grand_market_hall_name => 'قاعة السوق الكبرى';

  @override
  String get landmark_grand_market_hall_aura =>
      'المدن المكتملة تدفع للإقليم أكثر.';

  @override
  String get landmark_mayors_hall_name => 'قاعة العمدة';

  @override
  String get landmark_mayors_hall_aura => 'الفرق تعمل أسرع والطلبات تدفع أكثر.';

  @override
  String get landmark_star_plaza_name => 'ساحة النجوم';

  @override
  String get landmark_star_plaza_aura => 'كل ولاية جديدة تكسب نجومًا إضافية.';

  @override
  String get landmark_eternal_arch_name => 'القوس الخالد';

  @override
  String get landmark_eternal_arch_aura =>
      'الجيران الجيدون يُحسبون أكثر والمعالم أرخص.';

  @override
  String get landmarksTitle => 'المعالم';

  @override
  String get landmarksIntro =>
      'مبانٍ عظيمة للإقليم كله. تعمل مكافأتها في كل مدينة وتبقى عبر الولايات الجديدة.';

  @override
  String landmarkStage(int n, int m) {
    return 'المرحلة $n من $m';
  }

  @override
  String landmarkBuilding(String t) {
    return 'قيد البناء، المتبقي $t';
  }

  @override
  String landmarkLockedStars(int n) {
    return 'يحتاج $n نجوم';
  }

  @override
  String landmarkStart(int n) {
    return 'ابنِ المرحلة $n';
  }

  @override
  String landmarkCostCoins(String coins) {
    return '$coins عملة';
  }

  @override
  String landmarkCostBoth(String coins, int gems) {
    return '$coins عملة + $gems جوهرة';
  }

  @override
  String landmarkBuildTime(String t) {
    return 'يستغرق $t من اللعب';
  }

  @override
  String get landmarkComplete => 'مكتمل';

  @override
  String landmarkSpeedGems(int n) {
    return 'أنهِ الآن: $n جوهرة';
  }

  @override
  String landmarkSpeedAd(int m) {
    return 'اختصر $m دقائق';
  }

  @override
  String get landmarkNeedGems => 'الجواهر غير كافية';

  @override
  String get landmarkBusy => 'مشروعان في وقت واحد. أنهِ أحدهما أولًا.';

  @override
  String landmarkStageToast(String name, int n) {
    return '$name: انتهت المرحلة $n!';
  }

  @override
  String landmarkCompleteToast(String name) {
    return '$name اكتمل!';
  }

  @override
  String get landmarkRegionStrip => 'معالم الإقليم';

  @override
  String get landmarkRegionNone =>
      'لا يوجد معلم بعد. ابنِ واحدًا من تبويب المعالم.';

  @override
  String get newTermCardTitle => 'فترة جديدة';

  @override
  String get newTermCardLocked => 'أنهِ كل المدن لتفتح فترة جديدة.';

  @override
  String get newTermCardReady =>
      'أنهيت كل المدن. ابدأ فترة جديدة واحتفظ بما كسبته.';

  @override
  String newTermCardTerms(String pct, int n) {
    return 'الفترات المنجزة: $n، دخل دائم $pct';
  }

  @override
  String get newTermOpen => 'خطّط للفترة الجديدة';

  @override
  String get newTermTitle => 'فترة جديدة';

  @override
  String get newTermKeepsTitle => 'تحتفظ بـ';

  @override
  String get newTermKeepsBody =>
      'مستويات المجلس والنجوم والجواهر والزينة والمعالم والإنجازات وسجلّك.';

  @override
  String get newTermResetsTitle => 'يبدأ من جديد';

  @override
  String get newTermResetsBody => 'العملات والمدن ومبانيها والمهام والسجلات.';

  @override
  String newTermStars(int stars, int region, int bonus) {
    return 'هذه الفترة تُضيف $stars نجمة ($region من المدن و$bonus لإتمامها).';
  }

  @override
  String newTermPermanent(String before, String after) {
    return 'الدخل الدائم: $before الآن، و$after بعد هذه الفترة.';
  }

  @override
  String get newTermCharterTitle => 'اختر شروطًا (اختياري)';

  @override
  String get newTermCharterHint =>
      'الشروط الأصعب تمنح نجومًا أكثر في نهاية الفترة.';

  @override
  String newTermCharterSlots(int used, int max) {
    return 'الشروط: $used من $max';
  }

  @override
  String newTermCharterReward(String pct) {
    return 'نجوم إضافية: $pct';
  }

  @override
  String newTermCharterRewardChip(String pct) {
    return '$pct';
  }

  @override
  String get newTermConflict => 'لا يمكن جمعه مع شرط آخر مختار.';

  @override
  String get newTermFull => 'كل خانات الشروط مستخدمة.';

  @override
  String get newTermStart => 'ابدأ الفترة الجديدة';

  @override
  String get newTermCancel => 'ليس الآن';

  @override
  String get newTermConfirmTitle => 'أنبدأ من جديد؟';

  @override
  String get newTermConfirmBody =>
      'ستُعاد مدنك وعملاتك. ما تحتفظ به يبقى. لا يمكن التراجع.';

  @override
  String newTermStartedToast(int stars) {
    return 'بدأت فترة جديدة. أُضيفت $stars نجمة.';
  }

  @override
  String get charter_scarce_water_name => 'ندرة المياه';

  @override
  String charter_scarce_water_desc(String pct) {
    return 'محطات المياه تعطي أقل بـ $pct%.';
  }

  @override
  String get charter_fewer_plots_name => 'أراضٍ أقل';

  @override
  String charter_fewer_plots_desc(String pct) {
    return 'الأرض أغلى بـ $pct%.';
  }

  @override
  String get charter_more_incidents_name => 'حوادث أكثر';

  @override
  String charter_more_incidents_desc(String pct) {
    return 'الحوادث تظهر أسرع بـ $pct%.';
  }

  @override
  String get charter_stormy_season_name => 'موسم عواصف';

  @override
  String charter_stormy_season_desc(String pct) {
    return 'الكوارث أشد بـ $pct%.';
  }

  @override
  String get charter_pricey_materials_name => 'مواد غالية';

  @override
  String charter_pricey_materials_desc(String pct) {
    return 'البناء أغلى بـ $pct%.';
  }

  @override
  String get charter_slow_economy_name => 'اقتصاد بطيء';

  @override
  String charter_slow_economy_desc(String pct) {
    return 'الدخل أقل بـ $pct%.';
  }

  @override
  String get charter_picky_residents_name => 'سكان متطلبون';

  @override
  String charter_picky_residents_desc(String pct) {
    return 'مكافأة الطلبات أقل بـ $pct%.';
  }

  @override
  String get charter_power_shortage_name => 'نقص الكهرباء';

  @override
  String charter_power_shortage_desc(String pct) {
    return 'محطات الكهرباء تعطي أقل بـ $pct%.';
  }

  @override
  String get charter_tight_budget_name => 'ميزانية ضيقة';

  @override
  String charter_tight_budget_desc(String pct) {
    return 'كل مدينة تبدأ بعملات أقل بـ $pct%.';
  }

  @override
  String get charter_slow_crews_name => 'فرق بطيئة';

  @override
  String charter_slow_crews_desc(String pct) {
    return 'الفرق أبطأ بـ $pct%.';
  }

  @override
  String get charter_grumpy_city_name => 'مدينة متذمرة';

  @override
  String charter_grumpy_city_desc(String pct) {
    return 'كل مدينة تبدأ أقل سعادة بـ $pct%.';
  }

  @override
  String get charter_no_helpers_name => 'بلا مساعدين';

  @override
  String charter_no_helpers_desc(String pct) {
    return 'المديرون لا يزيدون الدخل.';
  }

  @override
  String get charter_short_warning_name => 'إنذار قصير';

  @override
  String charter_short_warning_desc(String pct) {
    return 'إنذار الكوارث أقصر بـ $pct%.';
  }

  @override
  String get charter_costly_upkeep_name => 'صيانة مكلفة';

  @override
  String charter_costly_upkeep_desc(String pct) {
    return 'صيانة الخدمات أغلى بـ $pct%.';
  }

  @override
  String get districtMgrTitle => 'مديرو الأحياء';

  @override
  String districtMgrSeats(int used, int max) {
    return 'المقاعد: $used من $max';
  }

  @override
  String districtMgrEffect(String pct) {
    return 'المدير الجالس يزيد دخل متاجر حيّه $pct% ويوسّع مدى خدماته $pct%.';
  }

  @override
  String get districtMgrEmptySeat => 'فارغ. اضغط لتعيين مدير.';

  @override
  String districtMgrPick(String district) {
    return 'عيّن مديرًا في $district';
  }

  @override
  String get districtMgrRemove => 'أخلِ المقعد';

  @override
  String get districtMgrFull => 'كل المقاعد مستخدمة. أخلِ أحدها أولًا.';

  @override
  String districtMgrElsewhere(String district) {
    return 'يجلس في $district';
  }

  @override
  String challengeDecorSpots(int used, int max, String pct) {
    return 'أماكن الزينة: $used من $max. كل قطعة معروضة تزيد السعادة $pct%.';
  }

  @override
  String get challengeDecorHint =>
      'اضغط قطعة لعرضها في مكان، واضغطها ثانية لإزالتها.';

  @override
  String get challengeDecorFull => 'كل الأماكن مستخدمة. أزل قطعة أولًا.';

  @override
  String finaleRetryBonusAd(int n) {
    return 'شاهد إعلانًا: أعد المحاولة بخيار تحضير إضافي $n';
  }

  @override
  String finaleRetryBonusReady(int n) {
    return 'مكافأة الإعادة جاهزة: خيار تحضير إضافي $n في المحاولة القادمة.';
  }

  @override
  String offlineDoubleReward(String amount) {
    return 'شاهد إعلانًا: احصل على $amount إضافية';
  }

  @override
  String get mayorAch_builder_name => 'البنّاء الماهر';

  @override
  String mayorAch_builder_desc(String target) {
    return 'ابنِ $target مبنى.';
  }

  @override
  String get mayorAch_upgrader_name => 'المطوّر';

  @override
  String mayorAch_upgrader_desc(String target) {
    return 'طوّر المباني $target مرة.';
  }

  @override
  String get mayorAch_bubbles_name => 'صائد الفقاعات';

  @override
  String mayorAch_bubbles_desc(String target) {
    return 'المس $target فقاعة نقود.';
  }

  @override
  String get mayorAch_flawless_name => 'إنقاذ بلا خدش';

  @override
  String mayorAch_flawless_desc(String target) {
    return 'أنهِ $target كارثة بثلاث نجوم.';
  }

  @override
  String get mayorAch_survivor_name => 'محارب العواصف';

  @override
  String mayorAch_survivor_desc(String target) {
    return 'اجتز $target كارثة.';
  }

  @override
  String get mayorAch_founder_name => 'مؤسس المدن';

  @override
  String mayorAch_founder_desc(String target) {
    return 'أنهِ $target مدن.';
  }

  @override
  String get mayorAch_landmarks_name => 'محب المعالم';

  @override
  String mayorAch_landmarks_desc(String target) {
    return 'أكمل $target معلماً.';
  }

  @override
  String get mayorAch_habit_name => 'عادة يومية';

  @override
  String mayorAch_habit_desc(String target) {
    return 'حقق سلسلة تحديات $target يوماً.';
  }

  @override
  String get mayorAch_challenger_name => 'المتحدّي';

  @override
  String mayorAch_challenger_desc(String target) {
    return 'أنجز $target تحدياً يومياً.';
  }

  @override
  String get mayorAch_weekly_name => 'بطل الأسبوع';

  @override
  String mayorAch_weekly_desc(String target) {
    return 'أنجز $target تحدياً أسبوعياً.';
  }

  @override
  String get mayorAch_neighbours_name => 'جيران طيبون';

  @override
  String mayorAch_neighbours_desc(String target) {
    return 'اصنع $target مكافأة جوار.';
  }

  @override
  String get mayorAch_reelected_name => 'أُعيد انتخابك';

  @override
  String mayorAch_reelected_desc(String target) {
    return 'أتمم $target ولايات.';
  }

  @override
  String get mayorAch_happytown_name => 'مدينة سعيدة';

  @override
  String mayorAch_happytown_desc(String target) {
    return 'أبقِ الرضا مرتفعاً $target دقيقة.';
  }

  @override
  String get mayorAch_crowd_name => 'حشد متنامٍ';

  @override
  String mayorAch_crowd_desc(String target) {
    return 'بلغ عدد سكان $target.';
  }

  @override
  String get mayorAch_stars_name => 'جامع النجوم';

  @override
  String mayorAch_stars_desc(String target) {
    return 'اكسب $target نجمة.';
  }

  @override
  String get mayorAch_council_name => 'صوت المجلس';

  @override
  String mayorAch_council_desc(String target) {
    return 'اشترِ $target مستوى من المجلس.';
  }

  @override
  String get mayorAch_host_name => 'مضيف أنيق';

  @override
  String mayorAch_host_desc(String target) {
    return 'استقبل $target ضيفاً مميزاً.';
  }

  @override
  String get mayorAch_goldrush_name => 'حمّى الذهب';

  @override
  String mayorAch_goldrush_desc(String target) {
    return 'اجمع $target فقاعة ذهبية.';
  }

  @override
  String get mayorAch_combo_name => 'سيد التتابع';

  @override
  String mayorAch_combo_desc(String target) {
    return 'حقق تتابعاً قدره $target.';
  }

  @override
  String get mayorAch_dedicated_name => 'عمدة مخلص';

  @override
  String mayorAch_dedicated_desc(String target) {
    return 'العب $target دقيقة.';
  }

  @override
  String get mayorAch_regular_name => 'زائر دائم';

  @override
  String mayorAch_regular_desc(String target) {
    return 'العب في $target يوماً مختلفاً.';
  }

  @override
  String get mayorAch_neverMiss_name => 'لا يفوتك يوم';

  @override
  String mayorAch_neverMiss_desc(String target) {
    return 'بلغ سلسلة تقويم $target يوماً.';
  }

  @override
  String get mayorAch_keeper_name => 'حارس التقويم';

  @override
  String mayorAch_keeper_desc(String target) {
    return 'استلم $target يوماً من التقويم.';
  }

  @override
  String get mayorAch_welcome_name => 'لجنة الاستقبال';

  @override
  String mayorAch_welcome_desc(String target) {
    return 'رحّب بـ$target زائراً للمدينة.';
  }

  @override
  String get mayorAch_solver_name => 'حلّال المشاكل';

  @override
  String mayorAch_solver_desc(String target) {
    return 'احلل $target مشكلة في المدينة.';
  }

  @override
  String get mayorAch_districts_name => 'رئيس الأحياء';

  @override
  String mayorAch_districts_desc(String target) {
    return 'افتح $target أحياء.';
  }

  @override
  String get mayorAch_decorator_name => 'المزخرِف';

  @override
  String mayorAch_decorator_desc(String target) {
    return 'اعرض $target قطعة ديكور.';
  }

  @override
  String get mayorAch_beloved_name => 'عمدة محبوب';

  @override
  String mayorAch_beloved_desc(String target) {
    return 'بلغ $target نقطة من الرضا.';
  }

  @override
  String get mayorAch_homes_name => 'البيت الحبيب';

  @override
  String mayorAch_homes_desc(String target) {
    return 'أنهِ $target مستوى بيوت.';
  }

  @override
  String get mayorAch_money_name => 'آلة النقود';

  @override
  String mayorAch_money_desc(String target) {
    return 'بلغ دخلاً من $target خانات في الثانية.';
  }

  @override
  String get mayorAch_stone_name => 'حجراً حجراً';

  @override
  String mayorAch_stone_desc(String target) {
    return 'أنهِ $target مرحلة من المعالم.';
  }

  @override
  String get mayorAch_responder_name => 'المستجيب الأول';

  @override
  String mayorAch_responder_desc(String target) {
    return 'استدعِ مساعدة الطوارئ $target مرة.';
  }

  @override
  String get mayorRank_newcomer => 'وافد جديد';

  @override
  String get mayorRank_volunteer => 'متطوّع';

  @override
  String get mayorRank_clerk => 'كاتب البلدية';

  @override
  String get mayorRank_councillor => 'عضو مجلس';

  @override
  String get mayorRank_planner => 'مخطّط المدينة';

  @override
  String get mayorRank_builder => 'كبير البنّائين';

  @override
  String get mayorRank_steward => 'أمين المدينة';

  @override
  String get mayorRank_treasurer => 'أمين الخزينة';

  @override
  String get mayorRank_deputy => 'نائب العمدة';

  @override
  String get mayorRank_mayor => 'عمدة';

  @override
  String get mayorRank_seniormayor => 'عمدة أول';

  @override
  String get mayorRank_governor => 'محافظ';

  @override
  String get mayorRank_grandmayor => 'العمدة الأكبر';

  @override
  String get mayorRank_legend => 'أسطورة حيّة';

  @override
  String get visitor_inspector_name => 'المفتّش';

  @override
  String get visitor_inspector_text =>
      'مفتّش المدينة معجب بشوارعك ويعرض مكافأة.';

  @override
  String get visitor_tourists_name => 'مجموعة سياح';

  @override
  String get visitor_tourists_text => 'حافلة سياح تريد إنفاق المال في مدينتك.';

  @override
  String get visitor_foodtruck_name => 'شاحنة طعام';

  @override
  String get visitor_foodtruck_text =>
      'شاحنة طعام تركن قرب الساحة والرائحة تملأ الأجواء.';

  @override
  String get visitor_schooltrip_name => 'رحلة مدرسية';

  @override
  String get visitor_schooltrip_text =>
      'صف من الأطفال المرحين يزور مبنى البلدية.';

  @override
  String get visitor_band_name => 'فرقة الشارع';

  @override
  String get visitor_band_text =>
      'فرقة شارع تبدأ العزف والمدينة كلها تدندن معها.';

  @override
  String get visitor_filmcrew_name => 'طاقم تصوير';

  @override
  String get visitor_filmcrew_text => 'طاقم تصوير يريد مدينتك موقعاً للتصوير.';

  @override
  String get visitor_gardenclub_name => 'نادي الحدائق';

  @override
  String get visitor_gardenclub_text =>
      'نادي الحدائق يعرض زراعة الزهور على الطريق.';

  @override
  String get visitor_cyclists_name => 'جولة دراجات';

  @override
  String get visitor_cyclists_text => 'جولة دراجات تصل وتحتاج مكاناً للراحة.';

  @override
  String get visitor_balloons_name => 'بائع البالونات';

  @override
  String get visitor_balloons_text => 'بائع بالونات يملأ الساحة بالألوان.';

  @override
  String get mayorTierBronze => 'برونزي';

  @override
  String get mayorTierSilver => 'فضي';

  @override
  String get mayorTierGold => 'ذهبي';

  @override
  String get mayorAchTitle => 'الإنجازات';

  @override
  String get mayorRankTitle => 'رتبة العمدة';

  @override
  String mayorRankUp(String rank) {
    return 'رتبة جديدة: $rank';
  }

  @override
  String mayorRankPoints(int points) {
    return '$points نقطة رتبة';
  }

  @override
  String mayorPerkIncome(String mult) {
    return 'مكافأة دخل دائمة: $mult';
  }

  @override
  String get mayorPerkSlot => 'خانة تحدٍّ يومي إضافية';

  @override
  String mayorPerkOffline(String hours) {
    return 'غياب أطول يكسب دخلاً: +$hours ساعة';
  }

  @override
  String get mayorAchClaim => 'استلم';

  @override
  String get mayorAchDouble => 'ضاعف بإعلان';

  @override
  String get calendarTitle => 'تقويم العمدة';

  @override
  String calendarDay(int day) {
    return 'اليوم $day';
  }

  @override
  String get calendarClaim => 'استلم هدية اليوم';

  @override
  String get calendarClaimed => 'عُد غداً';

  @override
  String calendarStreak(int streak) {
    return 'السلسلة: $streak يوماً';
  }

  @override
  String calendarFreeze(int count) {
    return 'تجميد محفوظ: $count';
  }

  @override
  String get calendarFreezeUsed => 'حمى التجميد سلسلتك.';

  @override
  String get calendarDropped => 'نزلت سلسلتك درجة واحدة.';

  @override
  String get calendarRepairAd => 'أنقذ سلسلتي بإعلان';

  @override
  String get calendarDouble => 'ضاعف هدية اليوم بإعلان';

  @override
  String calendarChest(int day) {
    return 'صندوق المسار: اليوم $day';
  }

  @override
  String get calendarTrackTitle => 'مسار 28 يوماً';

  @override
  String get visitorChoose => 'اختر مكافأة';

  @override
  String visitorOptCoins(int minutes) {
    return 'خذ دخل $minutes دقيقة الآن';
  }

  @override
  String visitorOptBoost(String mult, int minutes) {
    return 'الدخل ×$mult لمدة $minutes دقيقة';
  }

  @override
  String visitorOptSatisfaction(int points) {
    return 'سعادة المدينة +$points';
  }

  @override
  String visitorOptGems(int gems) {
    return '$gems جواهر';
  }

  @override
  String visitorOptStars(int stars) {
    return '$stars نجمة مجلس';
  }

  @override
  String get visitorDouble => 'ضاعف بإعلان';

  @override
  String get visitorLater => 'ليس الآن';

  @override
  String get visitorLeft => 'مضى الزائر في طريقه.';

  @override
  String get hubTabDaily => 'يومي';

  @override
  String get hubTabRank => 'الرتبة';

  @override
  String get calendarToday => 'اليوم';

  @override
  String calendarTomorrow(int day) {
    return 'غداً: اليوم $day';
  }

  @override
  String calendarStreakBest(int streak) {
    return 'أفضل سلسلة: $streak';
  }

  @override
  String calendarMissedDays(int count) {
    return 'أيام فائتة: $count';
  }

  @override
  String get calendarMissedCovered => 'لديك تجميد محفوظ يغطي ذلك. سلسلتك آمنة.';

  @override
  String calendarStreakAfter(int streak) {
    return 'السلسلة بعد الاستلام: $streak';
  }

  @override
  String get calendarRepairHint =>
      'يمكن لإعلان أن يسامح الأيام الفائتة. مرة كل 7 أيام.';

  @override
  String get calendarRepairDone => 'سُمحت الأيام الفائتة. سلسلتك محفوظة!';

  @override
  String calendarRepairWait(int days) {
    return 'الإصلاح متاح مجدداً بعد $days يوم';
  }

  @override
  String get calendarChestOpened => 'فُتح صندوق المسار!';

  @override
  String get calendarFixedNote => 'جدول ثابت: نفسه كل أسبوع، ولا شيء عشوائي.';

  @override
  String calendarDayLabel(int day) {
    return '$day';
  }

  @override
  String retMinutes(int minutes) {
    return 'دخل $minutes دقيقة';
  }

  @override
  String retGotCoins(String amount) {
    return '+$amount عملة';
  }

  @override
  String retGotGems(int gems) {
    return '+$gems جوهرة';
  }

  @override
  String retGotStars(int stars) {
    return '+$stars نجمة';
  }

  @override
  String mayorRankNext(String rank) {
    return 'الرتبة التالية: $rank';
  }

  @override
  String get mayorRankMax => 'بلغتَ أعلى رتبة!';

  @override
  String mayorRankPointsLeft(int points) {
    return 'باقٍ $points نقطة';
  }

  @override
  String get mayorPerksTitle => 'مزايا الرتبة';

  @override
  String get mayorPerkNone => 'لا مزايا بعد. استلم الميداليات لترتقي.';

  @override
  String get mayorAchDone => 'نلتَ كل الميداليات';

  @override
  String get mayorClaimAll => 'استلم الكل';

  @override
  String get mayorMedalsTitle => 'الميداليات';

  @override
  String get visitorTitle => 'وصل زائر إلى المدينة';

  @override
  String visitorStay(int seconds) {
    return 'يغادر بعد $seconds ث';
  }

  @override
  String visitorChip(String name) {
    return 'زائر: $name';
  }

  @override
  String visitorSecs(int seconds) {
    return '$secondsث';
  }

  @override
  String get visitorThanks => 'الزائر يشكرك!';

  @override
  String get calendarClockBack =>
      'ساعة هاتفك متأخرة. ينتظر التقويم حتى يلحق التاريخ.';

  @override
  String get shopWatch => 'شاهد';

  @override
  String shopToastCoins(String amount) {
    return '+$amount عملة!';
  }

  @override
  String shopToastGems(int n) {
    return '+$n جوهرة!';
  }

  @override
  String shopToastDaily(String coins, int gems) {
    return '+$coins عملة و +$gems جوهرة!';
  }

  @override
  String get shopWheelBoost => 'دخل مضاعف (5 د)!';

  @override
  String shopDayLabel(int n) {
    return 'ي$n';
  }

  @override
  String get buildFreeUpgradeDone => 'تمت ترقية جميع المباني!';

  @override
  String get buildFreeUpgradeCounted => 'تم تسجيل المشاهدة';

  @override
  String get momentDistrictTitle => 'حيّ جديد!';

  @override
  String get momentDistrictBody => 'مساحة أكبر للبناء والنمو.';

  @override
  String get momentLandmarkTitle => 'اكتمل المَعلم!';

  @override
  String get momentLandmarkBody => 'صار لمدينتك ما تفخر به.';

  @override
  String get momentRankTitle => 'رتبة جديدة!';

  @override
  String get momentRankBody => 'أوسمتك جعلت منك عمدة أكبر.';

  @override
  String get tapToContinue => 'المس للمتابعة';

  @override
  String get termSumTitle => 'فترتك بالأرقام';

  @override
  String get termSumTime => 'وقت اللعب';

  @override
  String get termSumCities => 'المدن المنجزة';

  @override
  String get termSumStars => 'النجوم المكتسبة';

  @override
  String get termSumResidents => 'أكبر عدد من السكان';

  @override
  String get termSumRequests => 'طلبات تمت الاستجابة لها';

  @override
  String get termSumStorms => 'عواصف تجاوزتها';

  @override
  String termDurationHm(int h, int m) {
    return '$h س $m د';
  }

  @override
  String termDurationM(int m) {
    return '$m د';
  }

  @override
  String termNextCity(String name) {
    return 'تبدأ الفترة التالية في $name';
  }

  @override
  String get termNextHint => 'بداية جديدة مع مجلسك ونجومك وعلاوة دخل دائمة.';

  @override
  String get adNotReadyToast =>
      'الإعلان ليس جاهزًا بعد. لم تخسر شيئًا، حاول بعد لحظة.';

  @override
  String get offlineGateHint =>
      'تحتاج اللعبة إلى الإنترنت لتعمل. تحقق من الواي فاي أو بيانات الجوال ثم اضغط إعادة المحاولة.';

  @override
  String get offlineGateChecking => 'جارٍ التحقق...';

  @override
  String get offlineGateStill => 'ما زال الاتصال غير متوفر. سنواصل المحاولة.';

  @override
  String get loadingFailed =>
      'حدث خطأ أثناء التحميل. أغلق اللعبة وافتحها من جديد.';

  @override
  String get termCompleteTitle => 'اكتملت الفترة!';
}
