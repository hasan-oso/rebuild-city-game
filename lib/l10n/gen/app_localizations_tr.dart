// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Rebuild City';

  @override
  String get hapticsLabel => 'Titreşim';

  @override
  String adBreakHeadline(String amount) {
    return 'Bonus molası: $amount jeton';
  }

  @override
  String adBreakStarts(int n) {
    return 'Kısa bir reklam $n sn sonra başlıyor';
  }

  @override
  String get adBreakSkip => 'Atla';

  @override
  String adBreakCelebrate(String amount) {
    return '$amount';
  }

  @override
  String durHours(int n) {
    return '$n sa';
  }

  @override
  String durMinutes(int n) {
    return '$n dk';
  }

  @override
  String durSeconds(int n) {
    return '$n sn';
  }

  @override
  String durJoin(String a, String b) {
    return '$a $b';
  }

  @override
  String get adCoinsLabel => 'Bedava para';

  @override
  String adCoinsAmount(String amount) {
    return '+$amount';
  }

  @override
  String adCoinsTooltip(String amount) {
    return 'Kısa bir reklam izle, $amount bedava para kazan';
  }

  @override
  String get adCoinsLoading => 'Reklam yükleniyor…';

  @override
  String get cameraHint =>
      'Gezinmek için sürükle, yakınlaştırmak için iki parmakla yakınlaştır';

  @override
  String get buildingBakery => 'Fırın';

  @override
  String get buildingMarket => 'Pazar';

  @override
  String get buildingWell => 'Kuyu';

  @override
  String get buildingSchool => 'Okul';

  @override
  String get buildingHospital => 'Hastane';

  @override
  String stageLabel(int n, int total) {
    return 'Aşama $n/$total';
  }

  @override
  String levelLabel(int level, int cap) {
    return 'Sv $level/$cap';
  }

  @override
  String levelShort(int level) {
    return 'Sv $level';
  }

  @override
  String lockedStage(int n) {
    return 'Aşama $n';
  }

  @override
  String get buildButton => 'İnşa Et';

  @override
  String get upgradeButton => 'Yükselt';

  @override
  String get maxLevel => 'Maks. seviye';

  @override
  String get buyOne => '×1';

  @override
  String get buyTen => '×10';

  @override
  String get buyMax => 'Maks';

  @override
  String incomePerCoin(String amount) {
    return 'Para başına +$amount';
  }

  @override
  String get tapToBuild =>
      'İlk binanı yeniden inşa etmek için İnşa Et düğmesine dokun!';

  @override
  String get guideBuild => 'Ev yap: boş bir araziye dokun';

  @override
  String get guidePark => 'Parkı evinin hemen yanına koy';

  @override
  String get guideRequest => 'Bir komşun seni bekliyor: ! işaretine dokun';

  @override
  String get guideFire => 'Yangın! Ekibini göndermek için alevlere dokun';

  @override
  String get guideGoal => 'İlk hedefini yukarıdan al';

  @override
  String get guideSkip => 'Geç';

  @override
  String get tapToCollect =>
      'Toplamak için binanın üstündeki para balonuna dokun';

  @override
  String lockedHint(int n) {
    return '$n. aşamada açılır';
  }

  @override
  String lowMoneyNeed(String amount) {
    return '$amount daha lazım';
  }

  @override
  String lowMoneyWatch(String amount) {
    return 'Reklam izle, $amount kazan';
  }

  @override
  String get halfPriceUpgrade => 'Yarı fiyatına yükselt - reklam izle';

  @override
  String get halfPriceTooltip =>
      'Reklam izle, bu yükseltme yarı fiyatına olsun';

  @override
  String get manager => 'Şehir Müdürü';

  @override
  String get managerHired => 'İşe alındı';

  @override
  String get maxed => 'Maks';

  @override
  String questUpgrade(String building, int level) {
    return '$building binasını $level. seviyeye yükselt';
  }

  @override
  String questBuild(String building) {
    return '$building binasını inşa et';
  }

  @override
  String questCollect(int count) {
    return 'Para topla: $count';
  }

  @override
  String questVip(int count) {
    return 'VIP müşterilere hizmet et: $count';
  }

  @override
  String questTotal(String amount) {
    return 'Toplam $amount para kazan';
  }

  @override
  String questFinal(int cap) {
    return 'Tüm binaları $cap. seviyeye yükselt';
  }

  @override
  String get questFinalTop => 'Tüm binaları en üst seviyeye yükselt';

  @override
  String get questFinalLocked => 'Son görev: önce diğer görevleri tamamla';

  @override
  String get questsAllDone => 'Tüm görevler tamamlandı';

  @override
  String get claim => 'Al';

  @override
  String claimAmount(String amount) {
    return 'Al $amount';
  }

  @override
  String get adBadge => 'REKLAM';

  @override
  String adDouble(String mult) {
    return '×$mult';
  }

  @override
  String get adTriple => '×3';

  @override
  String boostTooltip(String mult, String minutes) {
    return '$minutes dakika boyunca ×$mult gelir için reklam izle';
  }

  @override
  String get questAdTooltip => 'Bu ödülü ikiye katlamak için reklam izle';

  @override
  String get goldAdTooltip =>
      'Bu altın parayı üç katına çıkarmak için reklam izle';

  @override
  String goldBonus(String amount) {
    return 'Altın para! +$amount';
  }

  @override
  String vipBonus(String amount) {
    return 'VIP müşteriye hizmet edildi! +$amount';
  }

  @override
  String get vipHint => 'VIP müşteri! Hizmet etmek için dokun';

  @override
  String comboLabel(int n) {
    return 'Kombo ×$n';
  }

  @override
  String get dailyTitle => 'Günlük ödül';

  @override
  String dailyDay(int n) {
    return '$n. gün';
  }

  @override
  String get dailyClaim => 'Al';

  @override
  String get dailyTomorrow => 'Daha büyük ödül için yarın tekrar gel!';

  @override
  String get dailyClaimedToday =>
      'Bugünkü ödülü zaten aldın. Daha büyük ödül için yarın tekrar gel!';

  @override
  String get dailyFirstTomorrow =>
      'İlk günlük hediyen yarın geliyor. O zaman tekrar gel!';

  @override
  String get dailyButtonTooltip => 'Günlük ödül';

  @override
  String get offlineTitle => 'Tekrar hoş geldin!';

  @override
  String offlineBody(String amount, String duration) {
    return 'Sen yokken şehrin $amount kazandı ($duration).';
  }

  @override
  String get offlineCollect => 'Harika!';

  @override
  String get offlineDouble => 'İkiye katla';

  @override
  String get promptTitle => 'Hızlı bonus?';

  @override
  String get promptBody =>
      '5 dakika boyunca iki kat gelir için kısa bir reklam izle.';

  @override
  String get promptWatch => 'Reklam izle';

  @override
  String get promptNo => 'Hayır, teşekkürler';

  @override
  String stageCompleteTitle(int n) {
    return '$n. aşama tamamlandı!';
  }

  @override
  String stageCompleteBody(int cap) {
    return 'Şehrin büyüyor! Binalar artık $cap. seviyeye ulaşabilir.';
  }

  @override
  String stageNewBuilding(String building) {
    return 'Yeni bina açıldı: $building';
  }

  @override
  String get stageContinue => 'Devam';

  @override
  String get gameCompleteTitle => 'Şehir yeniden inşa edildi!';

  @override
  String get gameCompleteBody =>
      'Tüm şehri yeniden inşa ettin. Yakında yeni aşamalar geliyor!';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get language => 'Dil';

  @override
  String get languageAuto => 'Otomatik';

  @override
  String get languageNameEn => 'English';

  @override
  String get languageNameAr => 'العربية';

  @override
  String get languageNameTr => 'Türkçe';

  @override
  String get sound => 'Ses';

  @override
  String get music => 'Müzik';

  @override
  String get privacyOptions => 'Gizlilik seçenekleri';

  @override
  String get shareButtonTooltip => 'Şehrini paylaş';

  @override
  String shareText(String appName) {
    return '$appName uygulamasında yeniden inşa ettiğim şehre bak!';
  }

  @override
  String get settingsTooltip => 'Ayarlar';

  @override
  String get close => 'Kapat';

  @override
  String get ok => 'Tamam';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get automationTooltip => 'Muhasebeciler ve müdürler';

  @override
  String get boostWord => 'gelir';

  @override
  String get buildingLibrary => 'Kütüphane';

  @override
  String get buildingBank => 'Banka';

  @override
  String get buildingHotel => 'Otel';

  @override
  String get buildingMall => 'AVM';

  @override
  String get buildingFactory => 'Fabrika';

  @override
  String get buildingStadium => 'Stadyum';

  @override
  String get buildingTower => 'İş Kulesi';

  @override
  String get stageName1 => 'Köy';

  @override
  String get stageName2 => 'Kasaba';

  @override
  String get stageName3 => 'Şehir';

  @override
  String get nextStage => 'Sonraki aşama';

  @override
  String stageCompleteNext(String name) {
    return 'Sonraki harita: $name';
  }

  @override
  String upgradeLevelLabel(String name, int level, int max) {
    return '$name $level/$max';
  }

  @override
  String questGold(int count) {
    return 'Altın para topla: $count';
  }

  @override
  String questCombo(int count) {
    return '×$count kombo yap';
  }

  @override
  String incomePerSec(String amount) {
    return '$amount/sn';
  }

  @override
  String get storyT_intro => 'Selden Sonra';

  @override
  String get story_intro_1 =>
      'Gündoğumu Vadisi\'ni büyük bir sel bastı. Sular çekilirken neredeyse her şeyi de beraberinde götürdü.';

  @override
  String get story_intro_2 =>
      'O kişi sensin. Muhtar Salem çamurlu kapıda bekliyor: hasır şapkası başında, çaydanlığı hazır, bir sürü de bedava öğüdü var.';

  @override
  String get storyT_intro_later => 'Sen Gelmeden Önce';

  @override
  String get story_intro_later_1 =>
      'Sular çekilince geriye yalnızca çamur, birkaç tuğla ve inatçı yaşlı bir çiftçi kaldı. O çiftçi bendim.';

  @override
  String get story_intro_later_2 =>
      'Bu vadide altmış yıldır çiftçilik yapıyorum. Bugün vadi yeni bir başlangıç yapıyor, sen de Başkanım.';

  @override
  String get storySkip => 'Geç';

  @override
  String sheetGives(String amount) {
    return '+$amount/sn';
  }

  @override
  String sheetAffordableIn(String time) {
    return '$time sonra alınabilir';
  }

  @override
  String get storyT_s1_start => 'Hoş Geldin, Başkanım';

  @override
  String get story_s1_start_1 =>
      'Fırın bizden hediye. Balonuna dokunup parayı topla, sonra geliştirmek için harca. Aç insanlar iyi öder!';

  @override
  String get storyT_s1_market => 'Gerçek Bir Pazar';

  @override
  String get story_s1_market_1 =>
      'Bir pazar! Artık alışveriş yapar, dedikodu eder, havadan şikâyet ederiz. Düzgün bir köyün ihtiyacı olan her şey.';

  @override
  String get storyT_first_gold => 'Parlak Bir Şey';

  @override
  String get story_first_gold_1 =>
      'Altın bir balon! Utangaçtır, çabuk kaybolur, hemen dokun. Altın paralar sıradan olanlardan çok daha değerli.';

  @override
  String get storyT_first_auto => 'Yardım Eli';

  @override
  String get story_first_auto_1 =>
      'Sonunda biraz yardım! Yardımcılar paranı kendiliğinden toplar, ama yalnızca sıradan olanları.';

  @override
  String get story_first_auto_2 =>
      'Kombo, altın ve VIP\'ler hâlâ parmağını bekler. Küçük ama çok ödüllendirici bir spor say.';

  @override
  String get storyT_s1_oven => 'Sıcacık Fırın';

  @override
  String get story_s1_oven_1 =>
      'Şu fırına bak! Yeni fırın, yeni çatı, yeni koku. Kuşlar bile kapıda sıraya girdi.';

  @override
  String get storyT_s1_q3 => 'İyi Başlangıç Başkanım';

  @override
  String get story_s1_q3_1 =>
      'Üç iş bitti ve henüz kimse kaçmadı. Bu, önceki başkanımızdan iyi. O bir keçiydi.';

  @override
  String get story_s1_q3_2 =>
      'Devam et. Buranın insanı iyiliği unutmaz, karnı tok olan da sadık bir dost olur.';

  @override
  String get storyT_first_vip => 'Çok Önemli Bir Misafir';

  @override
  String get story_first_vip_1 =>
      'Çok şık ayakkabılarıyla bir VIP geziniyor! Uzaklaşmadan dokun, büyük bir bahşiş kap.';

  @override
  String get storyT_combo_4 => 'Tam Gaz';

  @override
  String get story_combo_4_1 =>
      'Kombo ×4! Balonlara art arda hızlıca dokun, bonus büyümeye devam eder. Parmakların çok hızlı!';

  @override
  String get storyT_s1_well => 'Temiz Su';

  @override
  String get story_s1_well_1 =>
      'Kuyu çalışıyor! Soğuk, tertemiz su. Su birikintisinden içmemek kadar köyü güldüren bir şey yok.';

  @override
  String get story_s1_well_2 =>
      'Ekmek ve su, Başkanım. Resmen yeniden bir köyüz. Hadi inşa etmeye devam edelim.';

  @override
  String get storyT_s1_ready => 'Nehir Çağırıyor';

  @override
  String get story_s1_ready_1 =>
      'Şu Gündoğumu Vadisi\'ne bak! Bacalarda duman, sokaklarda kahkaha. Hepsi senin eserin Başkanım.';

  @override
  String get story_s1_ready_2 =>
      'Nehir bir süredir fısıldıyor. Aşağıda, Nehir Kıvrımı kasabasını yönetecek kimse yok.';

  @override
  String get story_s1_ready_3 =>
      'Ben yerimden kımıldayamayacak kadar yaşlıyım, sen değilsin. Hazır olunca git. Yerini sıcak tutarız.';

  @override
  String get storyT_s2_start => 'Nehir Kıvrımı\'na Hoş Geldin';

  @override
  String get story_s2_start_1 =>
      'Merhaba Başkanım! Ben Lina, öğretmen. Yani tek öğretmen. Aynı zamanda hizmetli ve okul zili.';

  @override
  String get story_s2_start_2 =>
      'Nehir Kıvrımı önce okulunu kaybetti, biz de oradan başlıyoruz. Okulu geliştir, bu kasaba hızla öğrenir.';

  @override
  String get storyT_s2_hospital => 'Klinik Açıldı';

  @override
  String get story_s2_hospital_1 =>
      'Bir hastane! Artık sıyrılan diz nasihat değil, yara bandı alıyor. Tamam, kısa bir nasihat de var. Ne de olsa öğretmenim.';

  @override
  String get storyT_s2_school => 'Daha Yüksek Okul';

  @override
  String get story_s2_school_1 =>
      'Okulun ikinci katı var! Çocuklar merdivenden koşuyor, öğretmenler peşlerinden. Çok güzel.';

  @override
  String get storyT_s2_library => 'Kütüphane';

  @override
  String get story_s2_library_1 =>
      'Kitaplar! Yüzlercesi var ve hepsi kupkuru. Nehre söylediğimi sakın anlatma.';

  @override
  String get story_s2_library_2 =>
      'Bilgi en güvenli birikimdir Başkanım. Değeri hiç düşmez, bedeli de biraz sessizlik.';

  @override
  String get storyT_s2_q6 => 'Tam Not';

  @override
  String get story_s2_q6_1 =>
      'Altı iş bitti! Bütün sınıf sana tam not veriyor. Sakın başına vurmasın.';

  @override
  String get story_s2_q6_2 =>
      'Nehir Kıvrımı sana inanıyor Başkanım. Arka sıradaki sessizler bile.';

  @override
  String get storyT_s2_bank => 'Banka';

  @override
  String get story_s2_bank_1 =>
      'Banka açık! Her gün biraz kenara koy. Küçük paralar sabırlı ağaçlar gibi sessizce büyür.';

  @override
  String get storyT_s2_ready => 'Demiryolu Söylentisi';

  @override
  String get story_s2_ready_1 =>
      'Başkanım, bir yolcu haber getirdi: Mühendisler ta kıyıya kadar demiryolu döşüyor.';

  @override
  String get story_s2_ready_2 =>
      'Rayların bittiği yerde kurulmayı bekleyen büyük bir şehir var. Deniz havası, yüksek kuleler, bitmeyen iş.';

  @override
  String get story_s2_ready_3 =>
      'Nehir Kıvrımı hep evimiz olacak. Ama sanırım şehir artık sana ihtiyaç duyuyor. Git ve bana yaz!';

  @override
  String get storyT_s3_start => 'Omranha\'ya Hoş Geldin';

  @override
  String get story_s3_start_1 =>
      'Başkanım! Ben Omar, başmühendis. Bareta dikkat, toza dikkat, lütfen vinçlere de dikkat.';

  @override
  String get story_s3_start_2 =>
      'Raylar bizi buraya getirdi. Şimdi sıfırdan bir şehir kuruyoruz. Otelle başla, ziyaretçilerin yatağa ihtiyacı var!';

  @override
  String get storyT_s3_mall => 'Dükkânlar ve Işıklar';

  @override
  String get story_s3_mall_1 =>
      'Bir AVM! Dükkânlar, ışıklar ve kimsenin istemediği bir fıskiye. Herkes fıskiyeyi seviyor.';

  @override
  String get storyT_s3_factory => 'Fabrika';

  @override
  String get story_s3_factory_1 =>
      'Fabrika vızıldıyor! Dürüst iş, dürüst maaş ve öğle arasını herkese duyuran bir düdük.';

  @override
  String get storyT_s3_stadium => 'Maç Günü';

  @override
  String get story_s3_stadium_1 =>
      'Bir stadyum! Aynı takımı tutmak, yabancıları komşuya çevirmenin en hızlı yolu.';

  @override
  String get storyT_s3_tower => 'Göğe Dokun';

  @override
  String get story_s3_tower_1 =>
      'Kule bulutlara değiyor! Tepeden tüm siluet görünüyor Başkanım. Senin siluetin.';

  @override
  String get story_s3_tower_2 =>
      'İki kere ölçtüm. Yüksek. Çok yüksek. Lütfen beni bir daha çıkarma.';

  @override
  String get storyT_s3_q9 => 'Az Kaldı';

  @override
  String get story_s3_q9_1 =>
      'Dokuz iş bitti, planlar neredeyse boşaldı. Bu kadar hızlı çalışan bir başkan görmedim.';

  @override
  String get story_s3_q9_2 =>
      'Yakında her bina dimdik duracak, bu şehir ışıl ışıl olacak. Bareti bahse koyarım.';

  @override
  String get storyT_s3_ready => 'Büyük Gece';

  @override
  String get story_s3_ready_1 =>
      'Her kule, her sokak, her lamba... Başkanım, Omranha Şehri büyük gecesine hazır.';

  @override
  String get story_s3_ready_2 =>
      'Hazır olunca düğmeye bas. Kurdeleyi ben tutarım. Makas bir yerlerde. Herhalde.';

  @override
  String get storyT_finale => 'Omranha\'nın Başkanı';

  @override
  String get story_finale_1 =>
      'Vadiyi bir zamanlar sel bastı. Şimdi köyden denize kadar ışıklar parlıyor.';

  @override
  String get story_finale_2 =>
      'Gündoğumu ekmek pişiriyor, Nehir Kıvrımı öğreniyor, Omranha Şehri parlıyor. Üç yuva, tek Başkan.';

  @override
  String get story_finale_3 =>
      'Salem, Lina ve Omar sana şapka çıkarıyor. Herkes adını biliyor. Hepsini yeniden inşa ettiğin için teşekkürler.';

  @override
  String get achName_collect50 => 'İlk Elli';

  @override
  String get achDesc_collect50 => '50 para balonu topla.';

  @override
  String get achName_collect500 => 'Balon Koleksiyoncusu';

  @override
  String get achDesc_collect500 => '500 para balonu topla.';

  @override
  String get achName_collect5000 => 'Balon Patronu';

  @override
  String get achDesc_collect5000 => '5000 para balonu topla.';

  @override
  String get achName_vip3 => 'Güler Yüzlü Ev Sahibi';

  @override
  String get achDesc_vip3 => '3 VIP müşteriye hizmet et.';

  @override
  String get achName_vip25 => 'Kırmızı Halı';

  @override
  String get achDesc_vip25 => '25 VIP müşteriye hizmet et.';

  @override
  String get achName_gold5 => 'Altın Avcısı';

  @override
  String get achDesc_gold5 => '5 altın para topla.';

  @override
  String get achName_gold30 => 'Altına Hücum';

  @override
  String get achDesc_gold30 => '30 altın para topla.';

  @override
  String get achName_combo4 => 'Çevik Parmaklar';

  @override
  String get achDesc_combo4 => '×4 kombo yap.';

  @override
  String get achName_combo8 => 'Kombo Ustası';

  @override
  String get achDesc_combo8 => '×8 kombo yap.';

  @override
  String get achName_stage1 => 'Köy Yeniden Kuruldu';

  @override
  String get achDesc_stage1 =>
      'Gündoğumu Vadisi\'ni yeniden inşa et ve Nehir Kıvrımı\'na geç.';

  @override
  String get achName_stage2 => 'Kasaba Yeniden Kuruldu';

  @override
  String get achDesc_stage2 =>
      'Nehir Kıvrımı\'nı yeniden inşa et ve Omranha Şehri\'ne geç.';

  @override
  String get achName_stage3 => 'Şehir Yeniden Kuruldu';

  @override
  String get achDesc_stage3 => 'Omranha Şehri\'ni bitir ve hikâyeyi tamamla.';

  @override
  String get achName_build12 => 'Usta İnşaatçı';

  @override
  String get achDesc_build12 => 'Üç aşamadaki 12 binanın hepsini inşa et.';

  @override
  String get achName_upgrade100 => 'Becerikli Başkan';

  @override
  String get achDesc_upgrade100 => '100 bina seviyesi satın al.';

  @override
  String get achName_upgrade1000 => 'Durmak Bilmez';

  @override
  String get achDesc_upgrade1000 => '1000 bina seviyesi satın al.';

  @override
  String get achName_days3 => 'Müdavim';

  @override
  String get achDesc_days3 => '3 farklı günde oyna.';

  @override
  String get achName_days7 => 'Sadık Başkan';

  @override
  String get achDesc_days7 => '7 farklı günde oyna.';

  @override
  String get speakerElder => 'Muhtar Salem';

  @override
  String get speakerTeacher => 'Öğretmen Lina';

  @override
  String get speakerEngineer => 'Mühendis Omar';

  @override
  String get storyNext => 'Sonraki';

  @override
  String get storyContinue => 'Devam';

  @override
  String get chronicleTitle => 'Hikâye Defteri';

  @override
  String get chronicleTooltip => 'Hikâye Defteri';

  @override
  String chronicleCount(int n, int total) {
    return '$n/$total bölüm';
  }

  @override
  String get chronicleLocked => '???';

  @override
  String get chronicleHint => 'Tekrar okumak için bir bölüme dokun';

  @override
  String get trophiesTitle => 'Kupalar';

  @override
  String get trophiesTooltip => 'Kupalar';

  @override
  String trophiesCount(int n, int total) {
    return '$n/$total açıldı';
  }

  @override
  String get trophyClaim => 'Al';

  @override
  String trophyUnlockedToast(String name) {
    return 'Kupa açıldı: $name';
  }

  @override
  String milestoneBanner(String building, int level, String mult) {
    return '$building $level. seviye: gelir ×$mult!';
  }

  @override
  String get guideTip1_1 =>
      'Balonlara art arda dokun, kombon büyür. Çevik parmaklar bonus para kazanır!';

  @override
  String get guideTip1_2 =>
      'Altın para mı gördün? Hemen kap, yalnızca birkaç saniye kalır.';

  @override
  String get guideTip1_3 => 'Bir VIP geçiyor! Dokun, büyük bir bahşiş kap.';

  @override
  String get guideTip1_4 =>
      'Yardımcılar sıradan paraları senin yerine toplar. Hesap makinesi düğmesi onları işe alır.';

  @override
  String get guideTip1_5 =>
      'Her gün gel, günlük ödülünü al. Art arda yedi gün en iyisi.';

  @override
  String get guideTip1_6 =>
      'Her seviye binanın gelirini artırır, bazıları ise ikiye katlar!';

  @override
  String get guideTip2_1 =>
      'Kombo, ritim tutarak dokunmaktır. Zinciri sürdür, bonus büyümeye devam etsin.';

  @override
  String get guideTip2_2 =>
      'Altın paralar nadir ve hızlıdır. Birini görürsen kaybolmadan dokun.';

  @override
  String get guideTip2_3 =>
      'VIP ziyaretçiler cömert öder. Dokunmadan gitmelerine izin verme.';

  @override
  String get guideTip2_4 =>
      'Müdürler sen dinlenirken de çalışır. Yükseltmeler için hesap makinesi düğmesine göz at.';

  @override
  String get guideTip2_5 =>
      'Günlük ödülün hediye kutusunda seni bekliyor. Her gün biraz para, zamanla çok olur!';

  @override
  String get guideTip2_6 =>
      'Özel seviyeler geliri büyük ölçüde artırır. Yükseltmeye devam et, göreceksin.';

  @override
  String get guideTip3_1 =>
      'Toplamaları art arda yap, kombo kur. İyi bir mühendis verimliliği sever.';

  @override
  String get guideTip3_2 =>
      'Haritada altın para var! Zamanlayıcı halkası bitmeden dokun.';

  @override
  String get guideTip3_3 =>
      'VIP\'ler ciddi para getirir. Tacı fark et ve dokun.';

  @override
  String get guideTip3_4 =>
      'Otomasyon sıradan paraları halleder. Kombo, altın ve VIP\'ler hâlâ sana muhtaç.';

  @override
  String get guideTip3_5 =>
      'Günlük ödülü unutma. Bedava para, mühendislik gerekmez.';

  @override
  String get guideTip3_6 =>
      'Kilometre taşı seviyeleri bina gelirini katlar. Bir sonrakini hedefle!';

  @override
  String get storyT_s1_house => 'Başımızın Üstünde Bir Çatı';

  @override
  String get story_s1_house_1 =>
      'Yeni bir ev! Aileler selden beri çadırda yatıyordu. Bu gece gerçek bir çatının altında uyuyacaklar.';

  @override
  String get story_s1_house_2 =>
      'Daha çok ev, daha çok komşu demek; komşular da biraz kira öder. \'Kiralık\' tabelası olan yere inşa et.';

  @override
  String get storyT_s1_worry => 'İlk Dert';

  @override
  String get story_s1_worry_1 =>
      'Başkanım, halk endişeli! Haritadaki kırmızı tabelayı görüyor musun? Seni bekleyen bir sorun var.';

  @override
  String get story_s1_worry_2 =>
      'Neyin yanlış olduğunu görmek için dokun. Hemen parayla çöz ya da doğru projeyi kur, çözüm kalıcı olsun.';

  @override
  String get storyT_s1_project => 'Herkese Bir Şey';

  @override
  String get story_s1_project_1 =>
      'İlk kamu projemiz! Para kazandırmaz ama insanlar farkı hisseder. Mutlu insan daha çok çalışır, bilirsin.';

  @override
  String get story_s1_project_2 =>
      'Başkan panosundaki çubuklara bak: eğitim, sağlık, temiz sokaklar ve evler. Paralar peşinden gelir.';

  @override
  String get storyT_s1_people => 'Büyüyen Köy';

  @override
  String get story_s1_people_1 =>
      'Burada artık altmış kişi yaşıyor! Bir zamanlar yalnızca ben, bir keçi ve çok ıslak bir şapka vardık.';

  @override
  String get storyT_s2_blackout => 'Işıklar Söndü';

  @override
  String get story_s2_blackout_1 =>
      'Işıklar söndü! Elektrik kesintisi bir binanın gelirini yarıya indirir. Elektrikçilere öde ya da bekle.';

  @override
  String get story_s2_blackout_2 =>
      'Ben mum ışığında ders vermeye devam ederim. Çok romantik. Tahtayı okumak çok zor.';

  @override
  String get storyT_s2_night => 'Gece Okulu';

  @override
  String get story_s2_night_1 =>
      'Gece okulu açıldı! Fırıncılar, bekçiler ve nineler okuma öğreniyor. Nehir Kıvrımı artık uyumuyor.';

  @override
  String get storyT_s2_stars => 'Dört Yıldız';

  @override
  String get story_s2_stars_1 =>
      'Nehir Kıvrımı\'na dört yıldız! Bu pekiyi eksi Başkanım. İlk seferde asla tam not vermem.';

  @override
  String get storyT_s3_university => 'Üniversite';

  @override
  String get story_s3_university_1 =>
      'Bir üniversite! Benim gibi genç mühendisler, ama daha akıllı. Lütfen onlara söylediğimi anlatma.';

  @override
  String get story_s3_university_2 =>
      'Akıllı insanlar akıllı çözümler bulur. Eğitim yüksek kalır, okulu bırakanlar sınıfa döner.';

  @override
  String get storyT_s3_people => 'Üç Yüz Kişi';

  @override
  String get story_s3_people_1 =>
      'Üç yüz kişi artık Omranha\'yı yuvası sayıyor! Trenler dolu, sokaklar hareketli. Trafiğe dikkat.';

  @override
  String get storyT_s3_stars => 'Beş Yıldız';

  @override
  String get story_s3_stars_1 =>
      'Beş yıldız! Temiz sokaklar, sağlıklı insanlar, herkese bir ev. Planlarım hiç bu kadar güzel görünmemişti.';

  @override
  String get story_s3_stars_2 =>
      'Bir şehir böyle olmalı Başkanım. Fotoğrafını kontrol odasına asıyorum.';

  @override
  String get achName_houses5 => 'Mülk Sahibi';

  @override
  String get achDesc_houses5 => '5 ev inşa et veya yükselt.';

  @override
  String get achName_houses30 => 'Emlak Patronu';

  @override
  String get achDesc_houses30 => '30 ev inşa et veya yükselt.';

  @override
  String get achName_solve5 => 'Sorun Çözücü';

  @override
  String get achDesc_solve5 => 'Şehirde 5 sorunu çöz.';

  @override
  String get achName_solve40 => 'Güvenilir Başkan';

  @override
  String get achDesc_solve40 => 'Şehirde 40 sorunu çöz.';

  @override
  String get achName_projects10 => 'Kamu İnşaatçısı';

  @override
  String get achDesc_projects10 =>
      'Kamu projelerinde toplam 10 seviye inşa et.';

  @override
  String get achName_pop300 => 'Büyük Şehir';

  @override
  String get achDesc_pop300 => '300 nüfusa ulaş.';

  @override
  String get achName_stars5 => 'Beş Yıldızlı Şehir';

  @override
  String get achDesc_stars5 => 'Şehrin için beş yıldızlı puan kazan.';

  @override
  String get proj_well_pipes_name => 'Su Boruları';

  @override
  String get proj_well_pipes_desc =>
      'Her kapıya temiz su. Daha iyi sağlık, daha temiz sokaklar.';

  @override
  String get proj_compost_name => 'Kompost Alanı';

  @override
  String get proj_compost_desc =>
      'Mutfak artıklarını toprağa çevirir. Köyü temiz tutar.';

  @override
  String get proj_schoolhouse_name => 'Küçük Okul';

  @override
  String get proj_schoolhouse_desc =>
      'Tek oda, tek öğretmen, bir sürü meraklı çocuk. Eğitimi artırır.';

  @override
  String get proj_clinic_name => 'Köy Kliniği';

  @override
  String get proj_clinic_desc =>
      'Bir hemşire, sıcak bir yatak ve bol çay. Sağlığı artırır.';

  @override
  String get proj_park_name => 'Park';

  @override
  String get proj_park_desc =>
      'Ağaçlar, banklar ve temiz hava. Daha temiz hava, daha mutlu insanlar.';

  @override
  String get proj_recycling_name => 'Geri Dönüşüm Merkezi';

  @override
  String get proj_recycling_desc => 'Çöpü ayırır, sokaklar temiz kalır.';

  @override
  String get proj_vaccination_name => 'Aşı Kampanyası';

  @override
  String get proj_vaccination_desc =>
      'Herkese bir aşı. Salgınları uzak tutar, sağlığı artırır.';

  @override
  String get proj_night_school_name => 'Gece Okulu';

  @override
  String get proj_night_school_desc =>
      'Yetişkinler için akşam dersleri. Eğitimi artırır.';

  @override
  String get proj_university_name => 'Üniversite';

  @override
  String get proj_university_desc =>
      'Amfiler ve laboratuvarlar. Eğitime büyük destek.';

  @override
  String get proj_metro_name => 'Metro Hattı';

  @override
  String get proj_metro_desc =>
      'Şehrin altında hızlı trenler. Daha az trafik, daha mutlu insanlar.';

  @override
  String get proj_clinics_name => 'Mahalle Klinikleri';

  @override
  String get proj_clinics_desc =>
      'Her sokak başında bir klinik. Sağlığı artırır.';

  @override
  String get prob_housing_name => 'Konut Sıkıntısı';

  @override
  String get prob_housing_desc =>
      'İnsanların yaşayacak yeri yok. Ev inşa et veya yükselt.';

  @override
  String get prob_garbage_name => 'Çöp Yığını';

  @override
  String get prob_garbage_desc => 'Çöpler birikiyor, sokaklar kirleniyor.';

  @override
  String get prob_outbreak_name => 'Salgın';

  @override
  String get prob_outbreak_desc =>
      'İnsanlar hastalanıyor, sağlık düşmeye devam ediyor.';

  @override
  String get prob_dropout_name => 'Okulu Bırakma';

  @override
  String get prob_dropout_desc =>
      'Çocuklar okula gitmiyor, eğitim düşmeye devam ediyor.';

  @override
  String get prob_blackout_name => 'Elektrik Kesintisi';

  @override
  String get prob_blackout_desc =>
      'Elektrik yok. Bu bina düzelene kadar yarı gelir kazanır.';

  @override
  String get cityEducation => 'Eğitim';

  @override
  String get cityHealth => 'Sağlık';

  @override
  String get cityClean => 'Temizlik';

  @override
  String cityHappiness(int val) {
    return 'Mutluluk: %$val';
  }

  @override
  String get cityHousing => 'Konut';

  @override
  String get cityPopulation => 'Nüfus';

  @override
  String get rentCheap => 'Ucuz kira';

  @override
  String get rentFair => 'Adil kira';

  @override
  String get rentHigh => 'Yüksek kira';

  @override
  String cityLockLane(String building, int level) {
    return '$building seviye $level olmalı';
  }

  @override
  String cityLockIndicator(String indicator, int value) {
    return '$indicator en az $value olmalı';
  }

  @override
  String get mayorTitle => 'Başkan Paneli';

  @override
  String get mayorTabCity => 'Şehir';

  @override
  String get mayorTabProjects => 'Projeler';

  @override
  String cityStarsLabel(int stars) {
    return '5 yıldızdan $stars';
  }

  @override
  String cityIncomeMult(String mult) {
    return 'Gelir ×$mult';
  }

  @override
  String get cityCapacity => 'Kapasite';

  @override
  String get cityDemand => 'Burada yaşamak isteyenler';

  @override
  String get cityProblemsTitle => 'Sorunlar';

  @override
  String get cityNoProblems => 'Her şey yolunda Başkanım!';

  @override
  String get citySolve => 'Çöz';

  @override
  String cityFixedBy(String project) {
    return 'Ya da inşa et: $project';
  }

  @override
  String cityShortage(int n) {
    return 'Ev bekleyenler: $n';
  }

  @override
  String cityVacancy(int n) {
    return 'Boş evler: $n';
  }

  @override
  String get cityBalanced => 'Evler nüfusa yetiyor';

  @override
  String cityRentPerSec(String amount) {
    return 'Kira $amount/sn';
  }

  @override
  String get cityRentPolicy => 'Kira politikası';

  @override
  String cityPolicyEffect(String mult, String happy) {
    return 'Kira ×$mult, memnuniyet $happy';
  }

  @override
  String cityLotTitle(int n) {
    return 'Parsel $n';
  }

  @override
  String get cityLotEmpty => 'Boş parsel: bir ev inşa et!';

  @override
  String cityLotRoom(int n) {
    return '$n kişilik yer';
  }

  @override
  String cityLotNext(int n) {
    return 'Sonraki seviye: $n kişilik yer';
  }

  @override
  String cityGainLine(String gains) {
    return 'Her seviye: $gains';
  }

  @override
  String cityGainItem(String value, String indicator) {
    return '+$value $indicator';
  }

  @override
  String get cityOnMap => 'Haritada görünür';

  @override
  String get cityThanks => 'Teşekkürler Başkanım!';

  @override
  String cityToastHouse(int n) {
    return 'Ev inşa edildi! $n kişilik yer daha';
  }

  @override
  String cityToastProject(String name, int level) {
    return '$name inşa edildi (seviye $level)';
  }

  @override
  String cityBannerProblem(String name) {
    return 'Sorun: $name';
  }

  @override
  String cityBannerPopulation(int population) {
    return 'Nüfus $population oldu!';
  }

  @override
  String cityBannerStars(int stars) {
    return 'Şehir puanı: $stars yıldız!';
  }

  @override
  String get bld_house_name => 'Ev';

  @override
  String get bld_house_desc =>
      'Yeni sakinler için evler. Yüksek seviyeler daha çok aileyi barındırır ve daha çok kira öder.';

  @override
  String get bld_school_name => 'Okul';

  @override
  String get bld_school_desc =>
      'Çocuklar için sınıflar. Hizmet verebildiği kadar sakinin eğitimini artırır.';

  @override
  String get bld_clinic_name => 'Klinik';

  @override
  String get bld_clinic_desc =>
      'Doktorlar ve hemşireler insanları sağlıklı tutar, salgınları durdurur.';

  @override
  String get bld_waste_name => 'Atık Tesisi';

  @override
  String get bld_waste_desc =>
      'Çöp kamyonları ve geri dönüşüm sokakları temiz tutar.';

  @override
  String get bld_park_name => 'Park';

  @override
  String get bld_park_desc =>
      'Ağaçlar, banklar ve fıskiyeler: yeşil alan insanları mutlu eder.';

  @override
  String get bld_university_name => 'Üniversite';

  @override
  String get bld_university_desc =>
      'Eğitim için büyük bir adım. Geniş bir parsel ister.';

  @override
  String get bld_power_name => 'Enerji Santrali';

  @override
  String get bld_power_desc =>
      'Güneş panelleri ve türbinler ışıkları yanık, makineleri çalışır tutar.';

  @override
  String get bld_water_name => 'Su Tesisi';

  @override
  String get bld_water_desc =>
      'Kuyular, depolar ve borular her sokağa temiz su taşır.';

  @override
  String get bld_police_name => 'Polis Karakolu';

  @override
  String get bld_police_desc =>
      'Devriyeler sokakları güvende, sakinleri huzurlu tutar.';

  @override
  String get bld_firestation_name => 'İtfaiye';

  @override
  String get bld_firestation_desc =>
      'İtfaiye araçları ve hızlı ekip her yangına hazır bekler.';

  @override
  String get need_housing => 'Konut';

  @override
  String get need_education => 'Eğitim';

  @override
  String get need_health => 'Sağlık';

  @override
  String get need_clean => 'Temizlik';

  @override
  String get need_parks => 'Parklar';

  @override
  String get need_power => 'Elektrik';

  @override
  String get need_water => 'Su';

  @override
  String get need_safety => 'Güvenlik';

  @override
  String get need_fire => 'Yangın güvenliği';

  @override
  String get zone_housing => 'Konut';

  @override
  String get zone_care => 'Eğitim ve sağlık';

  @override
  String get zone_utility => 'Hizmetler';

  @override
  String get mood_0 => 'Çok öfkeli: insanlar bavullarını topluyor!';

  @override
  String get mood_1 => 'Mutsuz: sakinler söyleniyor.';

  @override
  String get mood_2 => 'Şöyle böyle: insanlar idare ediyor, o kadar.';

  @override
  String get mood_3 => 'Memnun: halk başkanını seviyor.';

  @override
  String get mood_4 => 'Çok mutlu: herkes seni övüyor!';

  @override
  String get district_core => 'Merkez';

  @override
  String get district_north => 'Kuzey';

  @override
  String get district_south => 'Güney';

  @override
  String get district_east => 'Doğu';

  @override
  String get district_west => 'Batı';

  @override
  String advice_build_1(int count) {
    return '$count kişi taşınmak istiyor ama yaşayacak yeri yok. Ev inşa et veya yükselt.';
  }

  @override
  String advice_build_2(int pct, String building) {
    return 'Çocukların yalnızca %$pct kadarının sınıfı var. $building inşa et veya yükselt.';
  }

  @override
  String advice_build_3(int pct, String building) {
    return 'Doktorlar sakinlerin yalnızca %$pct kadarını tedavi edebiliyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_build_4(int pct, String building) {
    return 'Çöpün yalnızca %$pct kadarı toplanıyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_build_5(int pct, String building) {
    return 'Yeşil alan sakinlerin yalnızca %$pct kadarına yetiyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_need_power(int pct, String building) {
    return 'Elektrik kasabanın yalnızca %$pct kadarına yetiyor, binalar daha az kazanıyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_need_water(int pct, String building) {
    return 'Su kasabanın yalnızca %$pct kadarına ulaşıyor, binalar daha az kazanıyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_need_safety(int pct, String building) {
    return 'Polis sakinlerin yalnızca %$pct kadarını kollayabiliyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_need_fire(int pct, String building) {
    return 'İtfaiye kasabanın yalnızca %$pct kadarını koruyabiliyor. $building inşa et veya yükselt.';
  }

  @override
  String advice_build_6(String building) {
    return 'Plan için $building gerekli. Bir parsel seç ve inşa et.';
  }

  @override
  String advice_upgrade_1(String building) {
    return 'Boş parsel yok: daha çok kişiye hizmet için $building yükselt.';
  }

  @override
  String advice_upgrade_2(String building, int level) {
    return 'Plan için $building seviye $level olmalı. Yükselt.';
  }

  @override
  String advice_district_1(String building, String district) {
    return '$building için yer kalmadı. $district mahallesini satın al.';
  }

  @override
  String advice_district_2(String district) {
    return 'Plan için $district mahallesi gerekli. Yeni parseller için satın al.';
  }

  @override
  String get advice_problem_1 =>
      'İnsanlar çadırda yatıyor! Ev inşa et ya da şimdi barınak için öde.';

  @override
  String get advice_problem_2 =>
      'Sokaklarda çöp birikiyor! Temizlik için öde ya da bir atık tesisi inşa et.';

  @override
  String get advice_problem_3 =>
      'İnsanlar hasta! Şimdi doktorlar için öde ya da bir klinik inşa et.';

  @override
  String get advice_problem_4 =>
      'Çocuklar okula gitmiyor! Özel öğretmenler için öde ya da daha fazla sınıf inşa et.';

  @override
  String get advice_problem_5 =>
      'Elektrik kesik! Elektrikçilere öde ya da onarımı bekle.';

  @override
  String get advice_policy_1 =>
      'Yüksek kira insanları mutsuz eder. Adil kirayı dene.';

  @override
  String get advice_policy_2 =>
      'Bakım gideri kira gelirinden fazla: bütçe açık veriyor.';

  @override
  String get advice_policy_3 =>
      'Hizmetlerin parası yetmiyor, yarı güçte çalışıyorlar! Elinde biraz para tut ve giderleri kıs.';

  @override
  String quest_build(String building, int count) {
    return '$building inşa et: $count';
  }

  @override
  String quest_level(String building, int level) {
    return '$building seviyesini $level yap';
  }

  @override
  String quest_population(int count) {
    return '$count nüfusa ulaş';
  }

  @override
  String quest_disasterDamage(int max) {
    return 'Büyük afeti $max veya daha az hasarla bitir';
  }

  @override
  String get finaleReplay => 'Finali tekrar oyna';

  @override
  String get finaleReplayHint =>
      'Daha çok yıldız bonus verir, en iyi sonuç sayılır';

  @override
  String quest_satisfaction(int min, int seconds) {
    return 'Memnuniyeti $seconds sn boyunca en az %$min seviyesinde tut';
  }

  @override
  String quest_coverage(String need, int min) {
    return '$need: sakinlerin %$min kadarına hizmet ver';
  }

  @override
  String quest_district(String district) {
    return '$district mahallesini satın al';
  }

  @override
  String lock_quests(int count) {
    return '$count görev daha tamamlanınca açılır';
  }

  @override
  String get storyT_s1_hub => 'Halkın Ruh Hali';

  @override
  String get story_s1_hub_1 =>
      'Yüzü olan yuvarlak düğmeyi görüyor musun? İnsanlarının ruh hali o. Dokun, neye ihtiyaçları olduğunu gör Başkanım.';

  @override
  String get story_s1_hub_2 =>
      'Mutlu insan daha çok kazanır. Mutsuzlar arabalarını toplayıp gider. Gördüm. Çoğunlukla keçilerde.';

  @override
  String get storyT_s1_homes => 'Gerçek Bir Çatı';

  @override
  String get story_s1_homes_1 =>
      'İlk ev yükseldi! Buradaki ustalar hızlıdır, yeni evler hemen komşularla dolar.';

  @override
  String get story_s1_homes_2 =>
      'Evler komşu getirir, komşular da biraz kira öder. Daha çok ev, daha çok insan, daha çok ihtiyaç.';

  @override
  String get storyT_s1_sick => 'Köyde Humma';

  @override
  String get story_s1_sick_1 =>
      'Başkanım, insanlar hasta! Yaşlı şifacı yetişemiyor. Şimdilik bir doktora öde, daha iyisi bir klinik inşa et.';

  @override
  String get storyT_s1_clinic => 'Klinik Hizmete Girdi';

  @override
  String get story_s1_clinic_1 =>
      'Bir klinik! Her bina yalnızca belli sayıda insana hizmet verir. Köy büyürken sağlık çubuğuna göz at.';

  @override
  String get story_s1_clinic_2 =>
      'Kalabalıklaşınca kliniği bir seviye yükselt ya da bir tane daha inşa et. Sağlıklı insan daha çok çalışır.';

  @override
  String get storyT_s1_school => 'Tebeşir ve Sıralar';

  @override
  String get story_s1_school_1 =>
      'Kendi okulumuz! Artık dersler zeytin ağacının altında değil. Çocuklar sınıfta öğrenir, düğmeden değil.';

  @override
  String get storyT_s1_land => 'Doğu Tarlaları';

  @override
  String get story_s1_land_1 =>
      'Doğu tarlaları bizim! Evler ve hizmetler için daha çok parsel. Köy, sınırlarını aşıyor.';

  @override
  String get storyT_s1_happy => 'Memnun Komşular';

  @override
  String get story_s1_happy_1 =>
      'Dinle Başkanım: sokaklarda insanlar mırıldanıyor. Memnun olan kalır, kuzenlerine de anlatır.';

  @override
  String get storyT_s2_classes => 'Dersler Başlıyor';

  @override
  String get story_s2_classes_1 =>
      'Okul açık ve zil çalışıyor! Her yeni aileye sıra lazım, eğitime göz kulak ol.';

  @override
  String get storyT_s2_land => 'Büyümeye Yer Var';

  @override
  String get story_s2_land_1 =>
      'Nehir Kıvrımı\'na yeni arazi! İyi planla: evler okulların, parklar evlerin yanında. Sınıf oturma düzeni gibi.';

  @override
  String get storyT_s2_waste => 'Temiz Sokaklar';

  @override
  String get story_s2_waste_1 =>
      'Atık tesisi çalışıyor. Şafakta kamyonlar, kahvaltıya kadar temiz sokaklar. Kediler bile onaylıyor.';

  @override
  String get storyT_s2_budget => 'Ders: Bütçe';

  @override
  String get story_s2_budget_1 =>
      'Küçük bir ders Başkanım. Her hizmetin saniyede bir bakım gideri var, önce evlerin kirası bunu öder.';

  @override
  String get story_s2_budget_2 =>
      'Kiradan fazlasını harcarsan kalanı gelirinden çıkar. İnsanların ihtiyacı kadar inşa et, fazlasını değil.';

  @override
  String get storyT_s3_land => 'İki Yeni Mahalle';

  @override
  String get story_s3_land_1 =>
      'İki mahalle satın alındı! Siluet her yöne yayılıyor. Daha büyük bir harita lazım. Bir de daha çok kahve.';

  @override
  String get storyT_s3_parks => 'Yeşil Akciğerler';

  @override
  String get story_s3_parks_1 =>
      'Üç park! Kulelerin arasında ağaçlar, fıskiyelerin yanında banklar. Fabrika işçileri bile gülümsüyor.';

  @override
  String get storyT_s3_goal => 'Şehir Vızıldıyor';

  @override
  String get story_s3_goal_1 =>
      'Memnuniyet yüksek, trenler tam saatinde. Hep böyle tut Başkanım: mutlu şehir zengin şehirdir.';

  @override
  String get achName_city10 => 'İnşaatçı';

  @override
  String get achDesc_city10 => 'Şehirde 10 bina ya da yükseltme tamamla.';

  @override
  String get achName_city60 => 'Usta İnşaatçı';

  @override
  String get achDesc_city60 => 'Şehirde 60 bina ya da yükseltme tamamla.';

  @override
  String get achName_land1 => 'Yeni Ufuklar';

  @override
  String get achDesc_land1 => 'İlk mahalleni satın al.';

  @override
  String get achName_land8 => 'Toprak Baronu';

  @override
  String get achDesc_land8 => '8 mahalle satın al.';

  @override
  String get achName_happy80 => 'Memnun Şehir';

  @override
  String get achDesc_happy80 => '%80 memnuniyete ulaş.';

  @override
  String get achName_happy95 => 'Sevilen Başkan';

  @override
  String get achDesc_happy95 => '%95 memnuniyete ulaş.';

  @override
  String get hubTabStatus => 'Durum';

  @override
  String get hubTabBuildings => 'Binalar';

  @override
  String get hubTabLand => 'Arazi';

  @override
  String get hubTabPolicy => 'Politika';

  @override
  String get hubTabGoals => 'Hedefler';

  @override
  String get hubSatisfaction => 'Memnuniyet';

  @override
  String hubSatisfactionPct(int pct) {
    return 'Memnuniyet %$pct';
  }

  @override
  String hubResidents(int pop, int cap) {
    return '$pop sakin, evlerde $cap kişilik yer';
  }

  @override
  String get hubDevelopTitle => 'Neyi geliştirmeli?';

  @override
  String get hubShowMe => 'Göster';

  @override
  String get hubNothingToDo => 'Acil bir şey yok. İnsanların gayet iyi!';

  @override
  String get hubNeedsTitle => 'İhtiyaçlar';

  @override
  String hubServed(int served, int total) {
    return '$total kişiden $served kişi hizmet alıyor';
  }

  @override
  String get hubNoFreeParcel => 'Boş parsel yok. Önce arazi satın al.';

  @override
  String hubBuilt(int count) {
    return 'İnşa edilen: $count';
  }

  @override
  String hubFreeParcels(int count) {
    return 'Boş parseller: $count';
  }

  @override
  String bldServes(int n) {
    return '$n kişiye hizmet';
  }

  @override
  String bldUpkeepPerSec(String amount) {
    return 'Bakım $amount/sn';
  }

  @override
  String get bldCapacityLabel => 'Kapasite';

  @override
  String bldBudgetPerSec(String amount) {
    return 'Bütçe $amount/sn';
  }

  @override
  String get buildHereTitle => 'Buraya inşa et';

  @override
  String get buildSizeS => 'Küçük parsel';

  @override
  String get buildSizeL => 'Büyük parsel';

  @override
  String get buildNoTypes => 'Bu parsele henüz bir şey inşa edilemez.';

  @override
  String upgradeToLevel(int level) {
    return '$level. seviyeye yükselt';
  }

  @override
  String get parcelBuilding => 'İnşa ediliyor';

  @override
  String parcelUpgrading(int level) {
    return '$level. seviyeye yükseltiliyor';
  }

  @override
  String get landIntro => 'İnşa edeceğin yeni parseller için arazi satın al.';

  @override
  String landParcels(int count) {
    return 'Parseller: $count';
  }

  @override
  String get landBuy => 'Satın al';

  @override
  String get landOwned => 'Senin';

  @override
  String get budgetTitle => 'Şehir bütçesi';

  @override
  String budgetBalance(String amount) {
    return 'Bakiye $amount/sn';
  }

  @override
  String get budgetDeficitNote =>
      'Bakım gideri kiradan fazla: kalanı gelirinden çıkar.';

  @override
  String get budgetSurplusNote =>
      'Kira tüm bakım giderini karşılıyor. Kalanı cüzdanına girer.';

  @override
  String get budgetUnderfunded =>
      'Para yetmiyor! Bütçe toparlanana kadar hizmetler yarı güçte çalışır.';

  @override
  String get goalsStepsTitle => 'Plan';

  @override
  String get goalsFinalTitle => 'Son hedefler';

  @override
  String get goalsCurrent => 'Şimdi';

  @override
  String toastBuildStarted(String name) {
    return 'İnşaat başladı: $name';
  }

  @override
  String toastUpgradeStarted(String name, int level) {
    return '$name $level. seviyeye yükseltiliyor';
  }

  @override
  String bannerBuilt(String name) {
    return '$name hazır!';
  }

  @override
  String bannerUpgraded(String name, int level) {
    return '$name artık $level. seviye!';
  }

  @override
  String bannerDistrict(String district) {
    return '$district mahallesi artık senin!';
  }

  @override
  String get bannerUnderfunded => 'Bütçe boş! Hizmetler yarı güçte';

  @override
  String get bannerFunded => 'Bütçe toparlandı. Hizmetler geri döndü';

  @override
  String get guideTipCity1 =>
      'Yüzlü yuvarlak düğme insanların ruh halini gösterir. Sırada ne inşa edeceğini görmek için dokun.';

  @override
  String get guideTipCity2 =>
      'Binalar satın alınır alınmaz çalışır. Ödemeden önce her birinin neyi değiştireceğini görmek için boş bir parsele dokun.';

  @override
  String get guideTipCity3 =>
      'Her hizmet yalnızca belli sayıda insana ulaşır. Çubuğu düşünce yükselt ya da bir tane daha inşa et.';

  @override
  String get achName_ads10 => 'Sponsorlu Başkan';

  @override
  String get achDesc_ads10 => '10 bedava para reklamı izle.';

  @override
  String get bld_shelter_name => 'Acil Durum Sığınağı';

  @override
  String get bld_shelter_desc =>
      'Doğal afetler ve acil durumlarda sakinleri korur ve yardım sağlar.';

  @override
  String get disaster_flood_name => 'Sel';

  @override
  String get disaster_storm_name => 'Fırtına';

  @override
  String get disaster_fire_name => 'Yangın';

  @override
  String get disaster_incident_name => 'Kaza';

  @override
  String get disaster_warning_flood =>
      'Sel Uyarısı: Yükselen sular tespit edildi!';

  @override
  String get disaster_warning_storm =>
      'Fırtına Uyarısı: Şiddetli fırtına yaklaşıyor!';

  @override
  String get disaster_warning_fire =>
      'Yangın Uyarısı: Alevler hızla yayılıyor!';

  @override
  String get disaster_warning_incident =>
      'Olay Uyarısı: Acil durum bildirildi!';

  @override
  String get disaster_phase_warning => 'Uyarı';

  @override
  String get disaster_phase_preparation => 'Hazırlık';

  @override
  String get disaster_phase_impact => 'Vuruş';

  @override
  String get disaster_phase_incident => 'Olay';

  @override
  String get disaster_phase_recovery => 'Toparlanma';

  @override
  String get disaster_help_ad => 'Acil Yardım';

  @override
  String get barCity => 'Şehir';

  @override
  String get barShop => 'Dükkân';

  @override
  String get barBuild => 'İnşaat';

  @override
  String get barUpgrades => 'Geliştirmeler';

  @override
  String get hubTabOverview => 'Genel Bakış';

  @override
  String get hubTabIndicators => 'Göstergeler';

  @override
  String get hubTabNeeds => 'İhtiyaçlar';

  @override
  String get hubSecCity => 'Şehir';

  @override
  String get hubSecGoals => 'Hedefler';

  @override
  String get hubSecCollection => 'Koleksiyon';

  @override
  String get hubSubIndicators => 'Şehrin her bölümü ne kadar memnun.';

  @override
  String get hubSubNeeds => 'Halkın istedikleri ve hangi yapı karşılar.';

  @override
  String get hubSubChallenges => 'Hediyeli küçük görevler. Bitir, serini uzat.';

  @override
  String get hubSubCalendar => 'Her gün gir, daha büyük hediye kazan.';

  @override
  String get hubSubLandmarks => 'Tüm bölge için büyük anıtlar inşa et.';

  @override
  String get hubSubRank => 'Madalyalar rütbeni yükseltir, ayrıcalık açar.';

  @override
  String get hubSubRegion => 'Beş şehir, yıldızları ve ödülleri.';

  @override
  String cityPopCap(int pop, int cap) {
    return 'Nüfus: $pop / $cap';
  }

  @override
  String cityNetIncomeSec(String val) {
    return 'Net Gelir: $val/sn';
  }

  @override
  String cityStageProgress(int val) {
    return 'Aşama İlerlemesi: %$val';
  }

  @override
  String cityDisasterState(String status) {
    return 'Afet: $status';
  }

  @override
  String get cityDisasterCalm => 'Sakin ve Hazır';

  @override
  String cityDisasterActive(String name, int pct) {
    return 'Aktif: $name (-%$pct hasar)';
  }

  @override
  String get needStatusCovered => 'Karşılandı';

  @override
  String needStatusDeficit(int amount) {
    return 'Eksik: $amount';
  }

  @override
  String needFixedBy(String name) {
    return 'Karşılayan: $name';
  }

  @override
  String get needActionBuild => 'İnşa Et';

  @override
  String get needActionUpgrade => 'Yükselt';

  @override
  String get boostMaxed => 'Gelir artışı maksimumda (30 dk)!';

  @override
  String get autoCollect => 'Otomatik toplama';

  @override
  String get autoCollectActive => 'Etkin';

  @override
  String get autoCollectInactive => 'Devre dışı';

  @override
  String get autoCollectAlwaysManual => 'Her zaman manuel';

  @override
  String get autoCollectActivate => 'Otomatik toplamayı etkinleştir';

  @override
  String get autoCollectNeedsManager => 'Önce bir müdür ata';

  @override
  String get shopTitle => 'Dükkân';

  @override
  String get shopTabShop => 'Dükkân';

  @override
  String get shopDailyGift => 'Günlük Hediye';

  @override
  String shopDailyStreak(int n) {
    return 'Gün serisi: $n';
  }

  @override
  String get shopDailyClaim => 'Hediyeyi Al';

  @override
  String get shopDailyClaimed => 'Alındı';

  @override
  String get shopDailyComeBack => 'Yarın gel';

  @override
  String get shopDailyForgive => 'Bir gün kaçırırsan serin korunur';

  @override
  String get shopWheelTitle => 'Şans Çarkı';

  @override
  String get shopWheelSpin => 'Çarkı Çevir';

  @override
  String shopWheelPrizeWon(String prize) {
    return 'Kazandın: $prize';
  }

  @override
  String get shopSectionFree => 'Ücretsiz ve Reklam Fırsatları';

  @override
  String get shopSectionGems => 'Elmas Pazarı';

  @override
  String get shopAdGems => '+2 Elmas';

  @override
  String get shopAdCoins => '10 dk Gelir';

  @override
  String get shopCoinsTier1 => '3 dk Gelir';

  @override
  String get shopCoinsTier2 => '9 dk Gelir';

  @override
  String get shopCoinsTier3 => '24 dk Gelir';

  @override
  String get offline4x => 'Elmaslarla 4x';

  @override
  String shopRemainingDaily(int n) {
    return 'Bugün kalan: $n';
  }

  @override
  String shopCooldown(String time) {
    return 'Bekleme: $time';
  }

  @override
  String get shopNotEnoughGems => 'Yeterli elmas yok';

  @override
  String get shopGems => 'Elmaslar';

  @override
  String mgrIncomeBoost(int pct) {
    return 'Bina geliri +%$pct';
  }

  @override
  String get assignManager => 'Yönetici Ata';

  @override
  String get changeManager => 'Değiştir';

  @override
  String get unassignManager => 'Ayrıl';

  @override
  String get managerAssignedHere => 'Burada görevli';

  @override
  String managerAssignedTo(String building) {
    return '$building görevli';
  }

  @override
  String get managerFree => 'Boşta';

  @override
  String get managerPickerTitle => 'Yönetici Seç';

  @override
  String get swapManager => 'Değiştir';

  @override
  String get noManagerAssigned => 'Yönetici yok';

  @override
  String get managerAssignedToast => 'Yönetici başarıyla atandı';

  @override
  String get managerUnassignedToast => 'Yönetici ayrıldı';

  @override
  String get buildFreeUpgradeTitle => 'Herkes İçin Ücretsiz Yükseltme';

  @override
  String get buildFreeUpgradeSubtitle =>
      'Tüm binaları 1 seviye yükseltmek için 3 reklam izle';

  @override
  String buildFreeUpgradeWatch(Object cur) {
    return 'Reklam İzle ($cur/3)';
  }

  @override
  String get buildFreeUpgradeMaxCap => 'Tüm binalar azami seviyede';

  @override
  String get buildDialogTitle => 'İnşaat ve Yükseltmeler';

  @override
  String get buildTabBuildings => 'Binalar';

  @override
  String get buildTabParcels => 'Boş Parseller';

  @override
  String get buildUpgradeBtn => 'Yükselt';

  @override
  String get buildMaxLevel => 'Azami Seviye';

  @override
  String get buildEmptyParcelReady => 'Boş arsa - İnşaya hazır';

  @override
  String get buildParcelLocked => 'Kilitli - Daha yüksek seviye gerekli';

  @override
  String get buildZoneHousing => 'Konut Bölgesi';

  @override
  String get buildZoneCare => 'Hizmet Bölgesi';

  @override
  String get buildZoneUtility => 'Tesis Bölgesi';

  @override
  String get buildNoEmptyParcels => 'Şu anda boş parsel yok';

  @override
  String get bld_shop_name => 'Dükkân';

  @override
  String get bld_shop_desc =>
      'Komşulara satar: yanındaki ev ve parkı sever, rakip dükkândan nefret eder.';

  @override
  String get bld_workshop_name => 'Atölye';

  @override
  String get bld_workshop_desc =>
      'Büyük gelir, ama gürültü ve duman yandaki evleri rahatsız eder. Dükkânları ve diğer atölyeleri sever.';

  @override
  String get need_trade => 'Gelir';

  @override
  String get zone_commerce => 'Ticaret';

  @override
  String get placeCancel => 'İptal';

  @override
  String get placePickLot => 'Bir parsel seç: sayı komşulara etkisidir';

  @override
  String placeBuildHere(String cost) {
    return 'Burada inşa et · $cost';
  }

  @override
  String placeMoveHere(String cost) {
    return 'Buraya taşı · $cost';
  }

  @override
  String get placeNoLot => 'Bu bina için boş parsel yok';

  @override
  String get placeReserve => 'Önce hedeflerin istediği binalara yer bırak';

  @override
  String get placeMove => 'Taşı';

  @override
  String get placeMoveHint => 'Bu bina için yeni parseli seç';

  @override
  String get palTitle => 'Ne inşa edeceksin?';

  @override
  String get palLocked => 'Kilitli';

  @override
  String palFree(int n) {
    return '$n boş';
  }

  @override
  String get faceTooltip => 'Şehrin ruh hali';

  @override
  String get barCouncil => 'Meclis';

  @override
  String get goalDoneTitle => 'Hedef tamam!';

  @override
  String get goalDoubleAd => 'İkiye katla';

  @override
  String get goalDoubleHint => 'Kısa bir reklam izle, ödül iki katı olsun';

  @override
  String get req_night_market_text =>
      'Dükkan sahibi geceleri açık kalmak istiyor.';

  @override
  String get req_night_market_a => 'Geç açık kal';

  @override
  String get req_night_market_b => 'Huzuru koru';

  @override
  String get req_bakery_queue_text => 'Fırının önünde uzun bir kuyruk var.';

  @override
  String get req_bakery_queue_a => 'Bedava ekmek dağıt';

  @override
  String get req_bakery_queue_b => 'Beklesinler';

  @override
  String get req_park_bench_text => 'Komşular parka daha fazla bank istiyor.';

  @override
  String get req_park_bench_a => 'Bank al';

  @override
  String get req_park_bench_b => 'Parayı biriktir';

  @override
  String get req_school_trip_text => 'Okul tarlalara bir gezi planlıyor.';

  @override
  String get req_school_trip_a => 'Otobüsü öde';

  @override
  String get req_school_trip_b => 'Sınıfta kal';

  @override
  String get req_school_trip_thanks_text =>
      'Çocuklar sana bir şarkıyla teşekkür ediyor.';

  @override
  String get req_school_trip_thanks_a => 'Alkışla';

  @override
  String get req_school_trip_thanks_b => 'Pencereden el salla';

  @override
  String get req_clinic_night_text => 'Klinik bir gece hemşiresi arıyor.';

  @override
  String get req_clinic_night_a => 'İşe al';

  @override
  String get req_clinic_night_b => 'Vardiyaları paylaştır';

  @override
  String get req_garbage_smell_text => 'Sokakta kötü bir koku var.';

  @override
  String get req_garbage_smell_a => 'Bugün temizle';

  @override
  String get req_garbage_smell_b => 'Pencereleri aç';

  @override
  String get req_market_day_text => 'Çiftçiler meydanda pazar günü istiyor.';

  @override
  String get req_market_day_a => 'İzin ver';

  @override
  String get req_market_day_b => 'Kibarca reddet';

  @override
  String get req_lost_cat_text =>
      'Bir çocuk evlerin yakınında kedisini kaybetti.';

  @override
  String get req_lost_cat_a => 'Aramaya yardım et';

  @override
  String get req_lost_cat_b => 'İlan as';

  @override
  String get req_power_flicker_text => 'Akşamları ışıklar titriyor.';

  @override
  String get req_power_flicker_a => 'Hattı onar';

  @override
  String get req_power_flicker_b => 'Bu gece mum kullan';

  @override
  String get req_water_leak_text => 'Yolun altında bir boru sızdırıyor.';

  @override
  String get req_water_leak_a => 'Şimdi kaz';

  @override
  String get req_water_leak_b => 'Sonra yamala';

  @override
  String get req_new_neighbour_text => 'Bir aile yan eve taşınmak istiyor.';

  @override
  String get req_new_neighbour_a => 'Hoş geldin de';

  @override
  String get req_new_neighbour_b => 'Depozito iste';

  @override
  String get req_street_music_text => 'Bir müzisyen köşede çalıyor.';

  @override
  String get req_street_music_a => 'Çalsın';

  @override
  String get req_street_music_b => 'Gitmesini iste';

  @override
  String get req_tool_shed_text => 'Atölye bir alet kulübesi yapmayı öneriyor.';

  @override
  String get req_tool_shed_a => 'Kabul et';

  @override
  String get req_tool_shed_b => 'Avluyu açık bırak';

  @override
  String get req_festival_lights_text => 'Köy hasat gecesi için fener istiyor.';

  @override
  String get req_festival_lights_a => 'Fener al';

  @override
  String get req_festival_lights_b => 'Eskileri kullan';

  @override
  String get req_festival_crowd_text =>
      'Fenerlerin altında kalabalık toplanıyor.';

  @override
  String get req_festival_crowd_a => 'Atıştırmalık sat';

  @override
  String get req_festival_crowd_b => 'Geceyi yaşa';

  @override
  String get req_shelter_drill_text =>
      'Sığınak bir güvenlik tatbikatı istiyor.';

  @override
  String get req_shelter_drill_a => 'Tatbikat yap';

  @override
  String get req_shelter_drill_b => 'Rehber as';

  @override
  String get req_crow_fields_text =>
      'Kargalar doğu tarlalarındaki tohumları yiyor.';

  @override
  String get req_crow_fields_a => 'Korkuluk yap';

  @override
  String get req_crow_fields_b => 'Kaybı paylaş';

  @override
  String get req_too_noisy_text =>
      'Komşular atölyenin gürültülü olduğunu söylüyor.';

  @override
  String get req_too_noisy_a => 'Duvar ekle';

  @override
  String get req_too_noisy_b => 'Daha kısa saatler';

  @override
  String get req_dry_well_text => 'Eski kuyu bu hafta azaldı.';

  @override
  String get req_dry_well_a => 'Daha derin kaz';

  @override
  String get req_dry_well_b => 'Suyu kıs';

  @override
  String get req_bridge_toll_text =>
      'Bir tüccar köprüde küçük bir geçiş ücreti öneriyor.';

  @override
  String get req_bridge_toll_a => 'Kabul et';

  @override
  String get req_bridge_toll_b => 'Ücretsiz kalsın';

  @override
  String get req_garden_club_text => 'Bir bahçe kulübü çiçek tarhı istiyor.';

  @override
  String get req_garden_club_a => 'Çiçek ek';

  @override
  String get req_garden_club_b => 'Sebze ek';

  @override
  String get req_stray_dogs_text =>
      'Başıboş köpekler çocukları eve kadar takip ediyor.';

  @override
  String get req_stray_dogs_a => 'Barınak yap';

  @override
  String get req_stray_dogs_b => 'Besle';

  @override
  String get req_old_clock_text => 'Eski saat kulesi durdu.';

  @override
  String get req_old_clock_a => 'Onar';

  @override
  String get req_old_clock_b => 'Bırak';

  @override
  String get req_rainy_roofs_text => 'Yağmur geliyor, çatılar yamanmalı.';

  @override
  String get req_rainy_roofs_a => 'Çatıları yama';

  @override
  String get req_rainy_roofs_b => 'Kova dağıt';

  @override
  String get req_trade_fair_text =>
      'Komşu köyler seni bir ticaret fuarına çağırıyor.';

  @override
  String get req_trade_fair_a => 'Git ve ticaret yap';

  @override
  String get req_trade_fair_b => 'Hediye sepeti gönder';

  @override
  String get req_library_corner_text => 'Okul bir okuma köşesi istiyor.';

  @override
  String get req_library_corner_a => 'Destekle';

  @override
  String get req_library_corner_b => 'Eski kitap topla';

  @override
  String get req_fire_safety_text => 'Biri geceleri ateşi yanık bırakmış.';

  @override
  String get req_fire_safety_a => 'Güvenlik konuşması yap';

  @override
  String get req_fire_safety_b => 'Uyarı levhası as';

  @override
  String get req_c2_power_lines_text =>
      'Okul Caddesi\'nin üstünde eski elektrik hatları vızıldıyor.';

  @override
  String get req_c2_power_lines_a => 'Kabloları gömelim';

  @override
  String get req_c2_power_lines_b => 'Şimdilik yamala';

  @override
  String get req_c2_spare_generator_text =>
      'Santral bir günlüğüne yedek jeneratör ödünç verebilir.';

  @override
  String get req_c2_spare_generator_a => 'Dükkânları çalıştır';

  @override
  String get req_c2_spare_generator_b => 'Evleri aydınlat';

  @override
  String get req_c2_storm_shutters_text =>
      'Kara bulutlar geliyor. Panjurlar indirimde.';

  @override
  String get req_c2_storm_shutters_a => 'Herkese panjur';

  @override
  String get req_c2_storm_shutters_b => 'Parayı biriktir';

  @override
  String get req_c2_night_crew_text => 'Işıklar bütün akşam titredi.';

  @override
  String get req_c2_night_crew_a => 'Gece ekibi tut';

  @override
  String get req_c2_night_crew_b => 'Mum dağıt';

  @override
  String get req_c2_reading_hour_text =>
      'Kütüphane çocuklar için okuma saati istiyor.';

  @override
  String get req_c2_reading_hour_a => 'Okuma saati başlat';

  @override
  String get req_c2_reading_hour_b => 'Eski kitapları sat';

  @override
  String get req_c2_bank_line_text => 'Bankanın önünde uzun bir kuyruk var.';

  @override
  String get req_c2_bank_line_a => 'İkinci gişeyi aç';

  @override
  String get req_c2_bank_line_b => 'Dışarıda çay ikram et';

  @override
  String get req_c2_school_bus_text =>
      'Bazı öğrenciler okula çok uzaktan yürüyor.';

  @override
  String get req_c2_school_bus_a => 'Okul servisi başlat';

  @override
  String get req_c2_school_bus_b => 'Yürüsünler';

  @override
  String get req_c2_quiet_ward_text =>
      'Hastane yeni, sessiz bir koğuş istiyor.';

  @override
  String get req_c2_quiet_ward_a => 'Koğuşu inşa et';

  @override
  String get req_c2_quiet_ward_b => 'Odayı kiraya ver';

  @override
  String get req_c2_flu_week_text =>
      'Grip mevsimi yaklaşıyor. Klinik yardım istiyor.';

  @override
  String get req_c2_flu_week_a => 'Aşı haftasını destekle';

  @override
  String get req_c2_flu_week_b => 'Bu yıl geç';

  @override
  String get req_c2_police_scooter_text =>
      'Polis pazarı gezmek için bir scooter istiyor.';

  @override
  String get req_c2_police_scooter_a => 'Scooter satın al';

  @override
  String get req_c2_police_scooter_b => 'Eski bisikletler kalsın';

  @override
  String get req_c2_two_squares_text => 'İki mahalle yeni çeşmeyi istiyor.';

  @override
  String get req_c2_two_squares_a => 'Doğuda meydan';

  @override
  String get req_c2_two_squares_b => 'Batıda dükkân sokağı';

  @override
  String get req_c2_clogged_gutters_text => 'Yağmur geliyor, oluklar tıkalı.';

  @override
  String get req_c2_clogged_gutters_a => 'Ekip tut';

  @override
  String get req_c2_clogged_gutters_b => 'Komşular temizlesin';

  @override
  String get req_c2_water_tower_text => 'Su kulesinin boyası dökülüyor.';

  @override
  String get req_c2_water_tower_a => 'Canlı renge boya';

  @override
  String get req_c2_water_tower_b => 'Paslı kalsın';

  @override
  String get req_c2_storm_closing_text =>
      'Fırtına geliyor. Dükkânlar erken kapanmak istiyor.';

  @override
  String get req_c2_storm_closing_a => 'Açık kal';

  @override
  String get req_c2_storm_closing_b => 'Kapat ve sağlamlaştır';

  @override
  String get req_c2_siren_order_text =>
      'Atölye fırtına sirenleri yapmayı öneriyor.';

  @override
  String get req_c2_siren_order_a => 'Sirenleri sipariş et';

  @override
  String get req_c2_siren_order_b => 'Parayı tut';

  @override
  String get req_c2_park_lanterns_text =>
      'Aileler akşam yürüyüşleri için fener istiyor.';

  @override
  String get req_c2_park_lanterns_a => 'Fener as';

  @override
  String get req_c2_park_lanterns_b => 'Gece tezgâhı aç';

  @override
  String get req_c2_school_leak_text => 'Okulun çatısı her yağmurda akıyor.';

  @override
  String get req_c2_school_leak_a => 'Çatıyı onar';

  @override
  String get req_c2_school_leak_b => 'Kütüphanede ders';

  @override
  String get req_c2_sorting_bins_text =>
      'Çöp deposu ayrıştırma kutuları öneriyor.';

  @override
  String get req_c2_sorting_bins_a => 'Kutuları satın al';

  @override
  String get req_c2_sorting_bins_b => 'Hurdayı sat';

  @override
  String get req_c2_harvest_stage_text =>
      'Kasaba meydanda bir hasat sahnesi istiyor.';

  @override
  String get req_c2_harvest_stage_a => 'Sahneyi kur';

  @override
  String get req_c2_harvest_stage_b => 'Sadece piknik';

  @override
  String get req_c2_storm_watch_text =>
      'Gönüllüler fırtına nöbeti tatbikatı istiyor.';

  @override
  String get req_c2_storm_watch_a => 'Tatbikat yap';

  @override
  String get req_c2_storm_watch_b => 'İlan as';

  @override
  String get req_c3_filter_chimney_text =>
      'Fabrika bacasından duman yükseliyor.';

  @override
  String get req_c3_filter_chimney_a => 'Yeni filtre tak';

  @override
  String get req_c3_filter_chimney_b => 'Ek vardiya çalıştır';

  @override
  String get req_c3_night_match_text =>
      'Taraftarlar gece maçı için stadı dolduruyor.';

  @override
  String get req_c3_night_match_a => 'Daha çok bilet sat';

  @override
  String get req_c3_night_match_b => 'Çocuklara bedava yer';

  @override
  String get req_c3_weekend_sale_text =>
      'AVM büyük bir hafta sonu indirimi planlıyor.';

  @override
  String get req_c3_weekend_sale_a => 'İndirime katıl';

  @override
  String get req_c3_weekend_sale_b => 'Fiyatları koru';

  @override
  String get req_c3_tour_group_text =>
      'Büyük bir tur grubu otelde oda istiyor.';

  @override
  String get req_c3_tour_group_a => 'Tüm odaları aç';

  @override
  String get req_c3_tour_group_b => 'Geceler sakin kalsın';

  @override
  String get req_c3_tower_lift_text => 'Kulenin asansörü öğlen duruyor.';

  @override
  String get req_c3_tower_lift_a => 'Tamir ekibini çağır';

  @override
  String get req_c3_tower_lift_b => 'Merdiven kullansınlar';

  @override
  String get req_c3_new_lab_text => 'Üniversite yeni bir laboratuvar istiyor.';

  @override
  String get req_c3_new_lab_a => 'Laboratuvarı destekle';

  @override
  String get req_c3_new_lab_b => 'Bu yıl olmaz';

  @override
  String get req_c3_student_beds_text =>
      'Öğrenciler kampüse yakın yatak istiyor.';

  @override
  String get req_c3_student_beds_a => 'Eski evleri çevir';

  @override
  String get req_c3_student_beds_b => 'Gidip gelsinler';

  @override
  String get req_c3_campus_fair_text =>
      'Öğrenciler kampüs yakınında sokak fuarı planlıyor.';

  @override
  String get req_c3_campus_fair_a => 'Caddeyi kapat';

  @override
  String get req_c3_campus_fair_b => 'Tezgâh yeri sat';

  @override
  String get req_c3_hydrants_text =>
      'İtfaiyeciler eski sokaklarda paslı hidrant buldu.';

  @override
  String get req_c3_hydrants_a => 'Hidrantları yenile';

  @override
  String get req_c3_hydrants_b => 'Sonra kontrol et';

  @override
  String get req_c3_school_drill_text =>
      'Okul gerçek bir itfaiye aracıyla tatbikat istiyor.';

  @override
  String get req_c3_school_drill_a => 'İtfaiyeyi çağır';

  @override
  String get req_c3_school_drill_b => 'Düdükle tatbikat';

  @override
  String get req_c3_old_wiring_text =>
      'En eski sokakta eski tesisat çıtırdıyor.';

  @override
  String get req_c3_old_wiring_a => 'Tesisatı yenile';

  @override
  String get req_c3_old_wiring_b => 'Uyarı as';

  @override
  String get req_c3_dry_lawn_text => 'Park çimleri saman gibi kurudu.';

  @override
  String get req_c3_dry_lawn_a => 'Çimleri sula';

  @override
  String get req_c3_dry_lawn_b => 'Biç, samanı sat';

  @override
  String get req_c3_grill_spots_text => 'Aileler parkta mangal yakmak istiyor.';

  @override
  String get req_c3_grill_spots_a => 'Mangal alanı aç';

  @override
  String get req_c3_grill_spots_b => 'Açık ateş yasak';

  @override
  String get req_c3_brass_band_text => 'Polis bandosu caddede yürümek istiyor.';

  @override
  String get req_c3_brass_band_a => 'Caddeyi kapat';

  @override
  String get req_c3_brass_band_b => 'Meydanda çalsın';

  @override
  String get req_c3_rush_hour_text => 'Her akşam trafik caddeyi kilitliyor.';

  @override
  String get req_c3_rush_hour_a => 'Trafik ışığı koy';

  @override
  String get req_c3_rush_hour_b => 'Trafik görevlisi tut';

  @override
  String get req_c3_peak_power_text => 'Şehrin elektrik tüketimi rekor kırdı.';

  @override
  String get req_c3_peak_power_a => 'Sokak lambalarını kıs';

  @override
  String get req_c3_peak_power_b => 'Fazladan enerji al';

  @override
  String get req_c3_water_pumps_text => 'Üst katlarda su basıncı düşüyor.';

  @override
  String get req_c3_water_pumps_a => 'Pompa kur';

  @override
  String get req_c3_water_pumps_b => 'Geceleri kıs';

  @override
  String get req_c3_shelter_shelves_text =>
      'Sığınakta battaniye ve lamba azaldı.';

  @override
  String get req_c3_shelter_shelves_a => 'Rafları doldur';

  @override
  String get req_c3_shelter_shelves_b => 'Bağış iste';

  @override
  String get req_c3_roof_gardens_text =>
      'Sakinler çatılarda bahçe hayal ediyor.';

  @override
  String get req_c3_roof_gardens_a => 'Çatı bahçesi kur';

  @override
  String get req_c3_roof_gardens_b => 'Çatıları kirala';

  @override
  String get req_c3_extra_truck_text =>
      'İtfaiye şefi kurak mevsimden önce bir araç daha istiyor.';

  @override
  String get req_c3_extra_truck_a => 'Aracı satın al';

  @override
  String get req_c3_extra_truck_b => 'Bir sezon bekle';

  @override
  String get req_c3_old_quarter_text =>
      'Eski mahalle ve yeni kuleler para istiyor.';

  @override
  String get req_c3_old_quarter_a => 'Eski mahalleyi onar';

  @override
  String get req_c3_old_quarter_b => 'Kuleleri büyüt';

  @override
  String get reqTitle => 'Bir komşu soruyor';

  @override
  String reqEffectCoins(String n) {
    return '+$n jeton';
  }

  @override
  String reqEffectGems(String n) {
    return '+$n elmas';
  }

  @override
  String reqEffectMood(String n) {
    return 'Mutluluk +$n';
  }

  @override
  String reqEffectBoost(String pct, String min) {
    return '$min dk gelir $pct';
  }

  @override
  String reqCostCoins(String n) {
    return '$n jeton tutar';
  }

  @override
  String get reqMarker => 'Bir komşu konuşmak istiyor';

  @override
  String levelGateNeeds(int n) {
    return 'Köyde $n yapı daha kur';
  }

  @override
  String get incident_fire => 'Yangın';

  @override
  String get incident_leak => 'Su kaçağı';

  @override
  String get incident_blackout => 'Elektrik kesintisi';

  @override
  String get incident_sickness => 'Hasta sakinler';

  @override
  String get crew_general => 'Ekip';

  @override
  String get crew_fire => 'İtfaiye ekibi';

  @override
  String get crew_repair => 'Onarım ekibi';

  @override
  String get crew_medical => 'Sağlık ekibi';

  @override
  String emgIncident(String kind) {
    return '$kind: ekip gönder';
  }

  @override
  String get emgCrewsBusy => 'Tüm ekipler meşgul';

  @override
  String get emgSendCrew => 'Ekip gönder';

  @override
  String emgIncidentLost(String kind, String coins) {
    return '$kind durdurulamadı: -$coins';
  }

  @override
  String emgIncidentSaved(String kind, String coins) {
    return '$kind halledildi: +$coins';
  }

  @override
  String finaleWave(String n, String total) {
    return 'Dalga $n/$total';
  }

  @override
  String finalePrep(String n, String picked) {
    return 'Hazırlan: 4 seçenekten $n seç ($picked/$n)';
  }

  @override
  String get finalePickParcel => 'Bir binaya dokun';

  @override
  String get finaleOptBarrier => 'Bariyer';

  @override
  String get finaleOptGenerator => 'Jeneratör';

  @override
  String get finaleOptCrew => 'Ekip';

  @override
  String get finaleOptShelter => 'Sığınak';

  @override
  String get finaleDescBarrier =>
      'Bir bina ve komşuları: oradaki darbeler sadece hafif hasar verir.';

  @override
  String get finaleDescGenerator =>
      'Tek bir bina güvende: hiçbir şey ona zarar vermez.';

  @override
  String get finaleDescCrew => 'Dalgalar için bir ekip daha.';

  @override
  String get finaleDescShelter =>
      'Sakinler güvende: moral kaybı yarıya iner, onarım hızlanır.';

  @override
  String get finaleDescDefault => '2 hazırlık seç, sonra Hazır\'a bas.';

  @override
  String get finaleReady => 'Hazır';

  @override
  String get finaleResultTitle => 'Afet sona erdi';

  @override
  String finaleResultSaved(String saved, String total) {
    return '$total darbenin $saved tanesi durduruldu';
  }

  @override
  String finaleResultReward(String coins) {
    return 'Ödül: $coins';
  }

  @override
  String get finaleResultOk => 'Devam';

  @override
  String finaleStars(String n) {
    return '$n yıldız';
  }

  @override
  String get councilBranch_economy => 'Ekonomi';

  @override
  String get councilBranch_building => 'İnşaat';

  @override
  String get councilBranch_services => 'Hizmetler';

  @override
  String get councilBranch_crisis => 'Kriz';

  @override
  String get councilBranch_people => 'Halk';

  @override
  String get councilBranch_legacy => 'Miras';

  @override
  String get councilNode_eco_income_1_name => 'Pazar Günleri';

  @override
  String councilNode_eco_income_1_desc(String v) {
    return 'Her seviyede gelir +%$v.';
  }

  @override
  String get councilNode_eco_income_2_name => 'Ticaret Fuarı';

  @override
  String councilNode_eco_income_2_desc(String v) {
    return 'Her seviyede gelir +%$v.';
  }

  @override
  String get councilNode_eco_income_3_name => 'Altın Defter';

  @override
  String councilNode_eco_income_3_desc(String v) {
    return 'Her seviyede gelir +%$v.';
  }

  @override
  String get councilNode_eco_offline_name => 'Gece Vardiyası';

  @override
  String councilNode_eco_offline_desc(String v) {
    return 'Çevrimdışı kazanç her seviyede $v saat daha uzun sürer.';
  }

  @override
  String get councilNode_eco_collect_name => 'Bahşiş Kutusu';

  @override
  String councilNode_eco_collect_desc(String v) {
    return 'Topladığın her balon seviye başına %$v daha fazla öder.';
  }

  @override
  String get councilNode_eco_start_name => 'Tohum Para';

  @override
  String councilNode_eco_start_desc(String v) {
    return 'Her yeni şehir seviye başına %$v fazla parayla başlar.';
  }

  @override
  String get councilNode_bld_discount_1_name => 'Toplu Tuğla';

  @override
  String councilNode_bld_discount_1_desc(String v) {
    return 'Yeni binalar seviye başına %$v daha ucuz.';
  }

  @override
  String get councilNode_bld_discount_2_name => 'Dost Ustalar';

  @override
  String councilNode_bld_discount_2_desc(String v) {
    return 'Yeni binalar seviye başına %$v daha ucuz.';
  }

  @override
  String get councilNode_bld_adjacency_1_name => 'İyi Komşular';

  @override
  String councilNode_bld_adjacency_1_desc(String v) {
    return 'İyi komşuluk seviye başına %$v daha fazla yardım eder.';
  }

  @override
  String get councilNode_bld_adjacency_2_name => 'Bahçeli Sokaklar';

  @override
  String councilNode_bld_adjacency_2_desc(String v) {
    return 'İyi komşuluk seviye başına %$v daha fazla yardım eder.';
  }

  @override
  String get councilNode_bld_upgrade_name => 'Yenileme Kredisi';

  @override
  String councilNode_bld_upgrade_desc(String v) {
    return 'Yükseltmeler seviye başına %$v daha ucuz.';
  }

  @override
  String get councilNode_bld_relocate_name => 'Taşınma Günü';

  @override
  String councilNode_bld_relocate_desc(String v) {
    return 'Seviye başına günde $v ücretsiz bina taşıma.';
  }

  @override
  String get councilNode_svc_range_1_name => 'Uzun Borular';

  @override
  String councilNode_svc_range_1_desc(String v) {
    return 'Her hizmet seviye başına %$v daha fazla kapsar.';
  }

  @override
  String get councilNode_svc_range_2_name => 'Geniş Ağ';

  @override
  String councilNode_svc_range_2_desc(String v) {
    return 'Her hizmet seviye başına %$v daha fazla kapsar.';
  }

  @override
  String get councilNode_svc_upkeep_name => 'Tutumlu Bakım';

  @override
  String councilNode_svc_upkeep_desc(String v) {
    return 'Hizmet bakım giderleri seviye başına %$v azalır.';
  }

  @override
  String get councilNode_svc_transport_name => 'Hızlı Şeritler';

  @override
  String councilNode_svc_transport_desc(String v) {
    return 'Trafik sıkışıklığı seviye başına %$v azalır.';
  }

  @override
  String get councilNode_svc_districts_name => 'Mahalle Ofisleri';

  @override
  String councilNode_svc_districts_desc(String v) {
    return 'Seviye başına $v ek mahalle müdürü koltuğu.';
  }

  @override
  String get councilNode_svc_managers_name => 'Deneyimli Müdürler';

  @override
  String councilNode_svc_managers_desc(String v) {
    return 'Müdürler seviye başına %$v daha fazla kazandırır.';
  }

  @override
  String get councilNode_cr_warning_name => 'Erken Sirenler';

  @override
  String councilNode_cr_warning_desc(String v) {
    return 'Afet uyarısı seviye başına $v sn uzar.';
  }

  @override
  String get councilNode_cr_damage_1_name => 'Fırtına Panjurları';

  @override
  String councilNode_cr_damage_1_desc(String v) {
    return 'Afetler seviye başına %$v daha az hasar verir.';
  }

  @override
  String get councilNode_cr_damage_2_name => 'Güçlendirilmiş Çatılar';

  @override
  String councilNode_cr_damage_2_desc(String v) {
    return 'Afetler seviye başına %$v daha az hasar verir.';
  }

  @override
  String get councilNode_cr_crews_name => 'Hızlı Ekipler';

  @override
  String councilNode_cr_crews_desc(String v) {
    return 'Ekipler seviye başına %$v daha hızlı gider ve çalışır.';
  }

  @override
  String get councilNode_cr_free_fix_name => 'Anında Müdahale';

  @override
  String councilNode_cr_free_fix_desc(String v) {
    return 'Seviye başına günde $v olay anında çözülür.';
  }

  @override
  String get councilNode_cr_recovery_name => 'Hızlı Toparlanma';

  @override
  String councilNode_cr_recovery_desc(String v) {
    return 'Hasarlı binalar seviye başına %$v daha hızlı toparlanır.';
  }

  @override
  String get councilNode_ppl_requests_name => 'Açık Kapı';

  @override
  String councilNode_ppl_requests_desc(String v) {
    return 'Komşuların teşekkür hediyeleri seviye başına %$v daha büyük.';
  }

  @override
  String get councilNode_ppl_patience_name => 'Açık Kulaklar';

  @override
  String councilNode_ppl_patience_desc(String v) {
    return 'Komşular seviye başına %$v daha erken uğrar.';
  }

  @override
  String get councilNode_ppl_satisfaction_name => 'Festival Ruhu';

  @override
  String councilNode_ppl_satisfaction_desc(String v) {
    return 'Memnuniyet seviye başına +%$v.';
  }

  @override
  String get councilNode_ppl_decor_name => 'Çiçeklikler';

  @override
  String councilNode_ppl_decor_desc(String v) {
    return 'Seviye başına $v ek süs yeri.';
  }

  @override
  String get councilNode_ppl_region_name => 'Kardeş Şehirler';

  @override
  String councilNode_ppl_region_desc(String v) {
    return 'Bölge gelir bonusu seviye başına %$v büyür.';
  }

  @override
  String get councilNode_ppl_challenge_name => 'Günlük Neşe';

  @override
  String councilNode_ppl_challenge_desc(String v) {
    return 'Görev ödülleri seviye başına +%$v.';
  }

  @override
  String get councilNode_leg_stars_name => 'Şehir Yıllığı';

  @override
  String councilNode_leg_stars_desc(String v) {
    return 'Biten dönemin yıldızları seviye başına +%$v.';
  }

  @override
  String get councilNode_leg_charter_name => 'Kuruluş Fermanı';

  @override
  String councilNode_leg_charter_desc(String v) {
    return 'Seviye başına $v ek ferman yuvası.';
  }

  @override
  String get councilNode_leg_landmark_name => 'Usta Taşçı';

  @override
  String councilNode_leg_landmark_desc(String v) {
    return 'Anıtlar seviye başına %$v daha ucuz.';
  }

  @override
  String get councilTitle => 'Şehir Meclisi';

  @override
  String councilStarsAvailable(int n) {
    return 'Harcanacak $n yıldız';
  }

  @override
  String get councilStarsHint =>
      'Yıldızları şehirleri ve hedeflerini bitirerek kazan.';

  @override
  String councilLevel(int n, int max) {
    return 'Seviye $n / $max';
  }

  @override
  String get councilBuy => 'Satın al';

  @override
  String get councilMaxed => 'Tamam';

  @override
  String get councilGift => 'Eski yükseltmelerinden hediye';

  @override
  String councilLockedPrereq(String name, int n) {
    return '$name seviye $n gerekir';
  }

  @override
  String councilLockedTerm(int n) {
    return '$n biten dönem gerekir';
  }

  @override
  String get councilLockedLater => 'Sonraki güncellemede açılır';

  @override
  String councilNeedStars(int n) {
    return '$n yıldız daha gerekir';
  }

  @override
  String councilBoughtToast(String name, int n) {
    return '$name artık seviye $n';
  }

  @override
  String get councilRespec => 'Yıldızlarımı geri al';

  @override
  String councilRespecAsk(int n) {
    return '$n yıldız iade edilsin ve satın alımların sıfırlansın mı? Eski kaydından gelen ücretsiz seviyeler kalır.';
  }

  @override
  String get councilRespecYes => 'İade et';

  @override
  String get councilRespecNo => 'Vazgeç';

  @override
  String councilRespecDone(int n) {
    return '$n yıldız iade edildi';
  }

  @override
  String get councilNothingToRefund => 'Henüz iade edilecek bir şey yok';

  @override
  String get hubTabRegion => 'Bölge';

  @override
  String get regionTitle => 'Bölge';

  @override
  String regionStarsTotal(int n, int max) {
    return '$n / $max yıldız';
  }

  @override
  String regionIncomeBonus(String pct) {
    return 'Her şehirde +%$pct gelir';
  }

  @override
  String get regionCity_village_name => 'Köy';

  @override
  String get regionCity_town_name => 'Kasaba';

  @override
  String get regionCity_city_name => 'Şehir';

  @override
  String get regionCity_harbor_name => 'Liman';

  @override
  String get regionCity_green_city_name => 'Yeşil Vadi';

  @override
  String get regionMastery_village_finale_3 => 'Selde 3 yıldız al';

  @override
  String get regionMastery_town_finale_3 => 'Fırtınada 3 yıldız al';

  @override
  String get regionMastery_city_no_factory_beside_home =>
      'Evin yanında fabrika olmasın';

  @override
  String get regionMastery_harbor_contracts_on_time =>
      'Her sözleşmeyi zamanında teslim et';

  @override
  String get regionMastery_green_city_carbon_neutral =>
      'Karbon dengesi temiz bitir';

  @override
  String get regionStarFinish => 'Şehri bitir';

  @override
  String get regionStarGoals => 'Tüm şehir hedeflerine ulaş';

  @override
  String get regionStarMastery => 'Ustalık';

  @override
  String regionUnlockNeeds(int n) {
    return '$n yıldız daha gerekir';
  }

  @override
  String get regionNeedsPrev => 'Önce bir önceki şehri bitir';

  @override
  String get regionComingSoon => 'Yakında';

  @override
  String get regionHere => 'Buradasın';

  @override
  String get regionFinished => 'Bitti';

  @override
  String get regionLocked => 'Kilitli';

  @override
  String get regionMilestonesTitle => 'Bölge ödülleri';

  @override
  String regionMilestoneStars(int n) {
    return '$n yıldız';
  }

  @override
  String regionMilestoneGems(int n) {
    return '+$n elmas';
  }

  @override
  String get regionClaim => 'Al';

  @override
  String get regionClaimed => 'Alındı';

  @override
  String regionClaimToast(int n) {
    return '+$n elmas';
  }

  @override
  String regionStarsToast(int n) {
    return 'Yeni şehir yıldızı: +$n';
  }

  @override
  String get decor_tree_pack_name => 'Ağaç paketi';

  @override
  String get decor_fountain_name => 'Çeşme';

  @override
  String get decor_flag_pack_name => 'Bayrak paketi';

  @override
  String get decor_garden_arch_name => 'Bahçe kemeri';

  @override
  String get decor_golden_statue_name => 'Altın heykel';

  @override
  String cityDisasterSurvived(String state, int n) {
    return '$state ($n atlatıldı)';
  }

  @override
  String councilRowSemantics(String name, int n, int max) {
    return 'Meclis yükseltmesi $name, seviye $n / $max';
  }

  @override
  String get autoCollectActivateShort => 'Aç';

  @override
  String get offlineGateText =>
      'İnternet bağlantısı yok. Şehrine devam etmek için bağlan.';

  @override
  String get offlineGateRetry => 'Tekrar dene';

  @override
  String get hubTabChallenges => 'Görevler';

  @override
  String get hubTabLandmarks => 'Anıtlar';

  @override
  String get challengeTitle => 'Günlük görevler';

  @override
  String challengeStreak(int n) {
    return 'Seri: $n gün';
  }

  @override
  String get challengeStreakHint =>
      'Her gün üçünü de bitir. Üst üste 3 ve 7 günde ödül var.';

  @override
  String get challengeClaim => 'Al';

  @override
  String get challengeClaimed => 'Alındı';

  @override
  String challengeDoubleAd(String reward) {
    return 'İkiye katla: $reward';
  }

  @override
  String challengeRewardGems(int n) {
    return '$n elmas';
  }

  @override
  String challengeRewardCoinHours(int n) {
    return '$n saatlik gelir';
  }

  @override
  String challengeRewardDecor(String name) {
    return 'Dekor: $name';
  }

  @override
  String challengeStreakBonus(String reward) {
    return 'Seri ödülü: $reward';
  }

  @override
  String challengeProgress(String a, String b) {
    return '$a / $b';
  }

  @override
  String challengeChip(String text) {
    return 'Günlük: $text';
  }

  @override
  String get challengeNone => 'Yeni görevler yarın geliyor.';

  @override
  String challengeDaily_collect_bubbles(int n) {
    return '$n baloncuk topla';
  }

  @override
  String challengeDaily_play_minutes(int n) {
    return '$n dakika oyna';
  }

  @override
  String challengeDaily_finish_quests(int n) {
    return '$n hedef tamamla';
  }

  @override
  String challengeDaily_upgrade_buildings(int n) {
    return 'Binaları $n kez yükselt';
  }

  @override
  String challengeDaily_place_buildings(int n) {
    return '$n yeni bina yap';
  }

  @override
  String challengeDaily_good_adjacency(int n) {
    return '$n binayı iyi komşuların yanına yerleştir';
  }

  @override
  String challengeDaily_move_buildings(int n) {
    return '$n binayı daha iyi bir yere taşı';
  }

  @override
  String challengeDaily_answer_requests(int n) {
    return '$n vatandaş talebini yanıtla';
  }

  @override
  String challengeDaily_reach_satisfaction(int n) {
    return 'Memnuniyeti $n seviyesine çıkar';
  }

  @override
  String challengeDaily_happy_streak(int n) {
    return 'Taleplerde $n akıllı seçim yap';
  }

  @override
  String challengeDaily_fix_incidents(int n) {
    return 'Ekiplerinle $n olayı çöz';
  }

  @override
  String challengeDaily_dispatch_crews(int n) {
    return 'Ekipleri $n kez gönder';
  }

  @override
  String challengeDaily_clear_alerts(int n) {
    return '$n şehir uyarısını gider';
  }

  @override
  String challengeDaily_earn_coin_hours(int n) {
    return '$n saatlik gelir kazan';
  }

  @override
  String challengeDaily_build_services(int n) {
    return '$n hizmet binası yap';
  }

  @override
  String get challengeWeeklyTitle => 'Haftalık sprint';

  @override
  String get challengeWeekly_small_village => 'Küçük köy haftası';

  @override
  String get challengeWeekly_no_factories => 'Temiz hava haftası';

  @override
  String get challengeWeekly_tight_budget => 'Dar bütçe haftası';

  @override
  String get challengeWeekly_rainy_week => 'Yağmurlu hafta';

  @override
  String get challengeWeekly_services_first => 'Önce hizmetler';

  @override
  String get challengeWeekly_neighbors_matter => 'İyi komşular haftası';

  @override
  String get challengeWeekly_hill_town => 'Tepe kasabası haftası';

  @override
  String get challengeWeekly_market_town => 'Pazar kasabası haftası';

  @override
  String challengeSprintGoal_population(String n) {
    return '$n sakine ulaş';
  }

  @override
  String challengeSprintGoal_happiness(String n) {
    return 'Memnuniyeti $n yap';
  }

  @override
  String challengeSprintGoal_income_per_sec(String n) {
    return 'Saniyede $n altına ulaş';
  }

  @override
  String challengeSprintGoal_service_coverage_pct(String n) {
    return 'Hizmet kapsamını %$n yap';
  }

  @override
  String challengeSprintGoal_good_adjacency_count(String n) {
    return '$n binayı iyi komşularla çevrele';
  }

  @override
  String challengeSprintIdle(int m) {
    return 'Haftanın hedefine $m dakikalık oyunda ulaş. Hedef başlarken belirlenir.';
  }

  @override
  String get challengeSprintStart => 'Sprinti başlat';

  @override
  String challengeSprintTimeLeft(String t) {
    return 'Kalan süre $t';
  }

  @override
  String challengeSprintWon(int n) {
    return 'Sprint kazanıldı: 3 yıldızdan $n!';
  }

  @override
  String get challengeSprintLost => 'Süre doldu. Tekrar dene.';

  @override
  String challengeSprintBest(int n) {
    return 'Bu haftanın en iyisi: 3 yıldızdan $n';
  }

  @override
  String get challengeSprintOk => 'Tamam';

  @override
  String get challengeDecorTitle => 'Dekor koleksiyonu';

  @override
  String get challengeDecorEmpty =>
      'Dekor toplamak için haftalık sprintleri kazan.';

  @override
  String get decor_oak_grove_name => 'Meşe koruluğu';

  @override
  String get decor_rose_garden_name => 'Gül bahçesi';

  @override
  String get decor_lantern_row_name => 'Fener sırası';

  @override
  String get decor_pond_name => 'Gölet';

  @override
  String get decor_clock_post_name => 'Saat direği';

  @override
  String get decor_kite_flags_name => 'Uçurtma bayrakları';

  @override
  String get decor_bandstand_name => 'Müzik kiosku';

  @override
  String get decor_bench_set_name => 'Bank takımı';

  @override
  String get landmark_town_clock_tower_name => 'Saat kulesi';

  @override
  String get landmark_town_clock_tower_aura =>
      'Her yerdeki sakinler biraz daha mutlu.';

  @override
  String get landmark_grand_fountain_name => 'Büyük çeşme';

  @override
  String get landmark_grand_fountain_aura =>
      'Taleplere verilen iyi yanıtlar daha çok kazandırır.';

  @override
  String get landmark_lighthouse_name => 'Deniz feneri';

  @override
  String get landmark_lighthouse_aura => 'Her afet uyarısı daha erken gelir.';

  @override
  String get landmark_old_library_name => 'Eski kütüphane';

  @override
  String get landmark_old_library_aura =>
      'Daha ucuz yükseltmeler ve daha büyük görev ödülleri.';

  @override
  String get landmark_botanical_garden_name => 'Botanik bahçesi';

  @override
  String get landmark_botanical_garden_aura =>
      'Daha mutlu sakinler ve afetten sonra daha hızlı toparlanma.';

  @override
  String get landmark_observatory_name => 'Gözlemevi';

  @override
  String get landmark_observatory_aura =>
      'Daha büyük toplamalar ve yokluğunda daha uzun kazanç.';

  @override
  String get landmark_central_station_name => 'Merkez istasyon';

  @override
  String get landmark_central_station_aura =>
      'Daha akıcı trafik ve daha çok gelir.';

  @override
  String get landmark_science_museum_name => 'Bilim müzesi';

  @override
  String get landmark_science_museum_aura => 'Yeni binalar daha ucuz.';

  @override
  String get landmark_sky_bridge_name => 'Gökyüzü köprüsü';

  @override
  String get landmark_sky_bridge_aura => 'Hizmetler daha uzağa ulaşır.';

  @override
  String get landmark_solar_tower_name => 'Güneş kulesi';

  @override
  String get landmark_solar_tower_aura =>
      'Daha düşük bakım gideri ve daha çok gelir.';

  @override
  String get landmark_harbor_monument_name => 'Liman anıtı';

  @override
  String get landmark_harbor_monument_aura => 'Her şehirde daha çok gelir.';

  @override
  String get landmark_wind_garden_name => 'Rüzgar bahçesi';

  @override
  String get landmark_wind_garden_aura => 'Afetler daha az hasar verir.';

  @override
  String get landmark_grand_market_hall_name => 'Büyük pazar salonu';

  @override
  String get landmark_grand_market_hall_aura =>
      'Tamamlanan şehirler bölgeye daha çok öder.';

  @override
  String get landmark_mayors_hall_name => 'Belediye başkanlığı salonu';

  @override
  String get landmark_mayors_hall_aura =>
      'Ekipler daha hızlı çalışır, talepler daha çok kazandırır.';

  @override
  String get landmark_star_plaza_name => 'Yıldız meydanı';

  @override
  String get landmark_star_plaza_aura =>
      'Her yeni dönem fazladan yıldız kazandırır.';

  @override
  String get landmark_eternal_arch_name => 'Ebedi kemer';

  @override
  String get landmark_eternal_arch_aura =>
      'İyi komşular daha çok sayılır, anıtlar daha ucuz.';

  @override
  String get landmarksTitle => 'Anıtlar';

  @override
  String get landmarksIntro =>
      'Tüm bölge için büyük yapılar. Ödülleri her şehirde geçerlidir ve yeni dönemlerde kalır.';

  @override
  String landmarkStage(int n, int m) {
    return 'Aşama $n / $m';
  }

  @override
  String landmarkBuilding(String t) {
    return 'İnşa ediliyor, $t kaldı';
  }

  @override
  String landmarkLockedStars(int n) {
    return '$n yıldız gerekir';
  }

  @override
  String landmarkStart(int n) {
    return '$n. aşamayı inşa et';
  }

  @override
  String landmarkCostCoins(String coins) {
    return '$coins altın';
  }

  @override
  String landmarkCostBoth(String coins, int gems) {
    return '$coins altın + $gems elmas';
  }

  @override
  String landmarkBuildTime(String t) {
    return '$t oyun süresi sürer';
  }

  @override
  String get landmarkComplete => 'Tamamlandı';

  @override
  String landmarkSpeedGems(int n) {
    return 'Şimdi bitir: $n elmas';
  }

  @override
  String landmarkSpeedAd(int m) {
    return '$m dk atla';
  }

  @override
  String get landmarkNeedGems => 'Yeterli elmas yok';

  @override
  String get landmarkBusy => 'Aynı anda iki proje. Önce birini bitir.';

  @override
  String landmarkStageToast(String name, int n) {
    return '$name: $n. aşama bitti!';
  }

  @override
  String landmarkCompleteToast(String name) {
    return '$name tamamlandı!';
  }

  @override
  String get landmarkRegionStrip => 'Bölgenin anıtları';

  @override
  String get landmarkRegionNone =>
      'Henüz anıt yok. Anıtlar sekmesinden bir tane yap.';

  @override
  String get newTermCardTitle => 'Yeni dönem';

  @override
  String get newTermCardLocked => 'Yeni dönem için tüm şehirleri bitir.';

  @override
  String get newTermCardReady =>
      'Tüm şehirler bitti. Yeni dönemi başlat, kazandıklarını koru.';

  @override
  String newTermCardTerms(String pct, int n) {
    return 'Biten dönem: $n, kalıcı gelir $pct';
  }

  @override
  String get newTermOpen => 'Yeni dönemi planla';

  @override
  String get newTermTitle => 'Yeni dönem';

  @override
  String get newTermKeepsTitle => 'Sende kalanlar';

  @override
  String get newTermKeepsBody =>
      'Meclis seviyeleri, yıldızlar, elmaslar, süsler, anıtlar, başarılar ve geçmişin.';

  @override
  String get newTermResetsTitle => 'Baştan başlar';

  @override
  String get newTermResetsBody =>
      'Para, şehirler ve binaları, görevler ve kayıtlar.';

  @override
  String newTermStars(int stars, int region, int bonus) {
    return 'Bu dönem $stars yıldız ekler ($region şehirlerden, $bonus bitirme için).';
  }

  @override
  String newTermPermanent(String before, String after) {
    return 'Kalıcı gelir: şimdi $before, bu dönemden sonra $after.';
  }

  @override
  String get newTermCharterTitle => 'Koşul seç (isteğe bağlı)';

  @override
  String get newTermCharterHint =>
      'Zor koşullar dönem sonunda daha çok yıldız verir.';

  @override
  String newTermCharterSlots(int used, int max) {
    return 'Koşul: $used / $max';
  }

  @override
  String newTermCharterReward(String pct) {
    return 'Ek yıldız: $pct';
  }

  @override
  String newTermCharterRewardChip(String pct) {
    return '$pct';
  }

  @override
  String get newTermConflict => 'Seçili başka bir koşulla birlikte olmaz.';

  @override
  String get newTermFull => 'Tüm koşul yuvaları dolu.';

  @override
  String get newTermStart => 'Yeni dönemi başlat';

  @override
  String get newTermCancel => 'Şimdi değil';

  @override
  String get newTermConfirmTitle => 'Baştan başlansın mı?';

  @override
  String get newTermConfirmBody =>
      'Şehirlerin ve paran sıfırlanır. Sendeki kalanlar durur. Geri alınamaz.';

  @override
  String newTermStartedToast(int stars) {
    return 'Yeni dönem başladı. $stars yıldız eklendi.';
  }

  @override
  String get charter_scarce_water_name => 'Kıt su';

  @override
  String charter_scarce_water_desc(String pct) {
    return 'Su tesisleri %$pct daha az verir.';
  }

  @override
  String get charter_fewer_plots_name => 'Az arsa';

  @override
  String charter_fewer_plots_desc(String pct) {
    return 'Arsa %$pct daha pahalı.';
  }

  @override
  String get charter_more_incidents_name => 'Daha çok olay';

  @override
  String charter_more_incidents_desc(String pct) {
    return 'Olaylar %$pct daha sık çıkar.';
  }

  @override
  String get charter_stormy_season_name => 'Fırtınalı mevsim';

  @override
  String charter_stormy_season_desc(String pct) {
    return 'Afetler %$pct daha çok zarar verir.';
  }

  @override
  String get charter_pricey_materials_name => 'Pahalı malzeme';

  @override
  String charter_pricey_materials_desc(String pct) {
    return 'İnşaat %$pct daha pahalı.';
  }

  @override
  String get charter_slow_economy_name => 'Yavaş ekonomi';

  @override
  String charter_slow_economy_desc(String pct) {
    return 'Gelir %$pct düşük.';
  }

  @override
  String get charter_picky_residents_name => 'Titiz sakinler';

  @override
  String charter_picky_residents_desc(String pct) {
    return 'Yanıtlanan isteklerin ödülü %$pct az.';
  }

  @override
  String get charter_power_shortage_name => 'Elektrik kıtlığı';

  @override
  String charter_power_shortage_desc(String pct) {
    return 'Elektrik santralleri %$pct daha az verir.';
  }

  @override
  String get charter_tight_budget_name => 'Dar bütçe';

  @override
  String charter_tight_budget_desc(String pct) {
    return 'Her şehir %$pct daha az parayla başlar.';
  }

  @override
  String get charter_slow_crews_name => 'Yavaş ekipler';

  @override
  String charter_slow_crews_desc(String pct) {
    return 'Ekipler %$pct daha yavaş.';
  }

  @override
  String get charter_grumpy_city_name => 'Huysuz şehir';

  @override
  String charter_grumpy_city_desc(String pct) {
    return 'Her şehir %$pct daha mutsuz başlar.';
  }

  @override
  String get charter_no_helpers_name => 'Yardımcı yok';

  @override
  String charter_no_helpers_desc(String pct) {
    return 'Yöneticiler gelir artırmaz.';
  }

  @override
  String get charter_short_warning_name => 'Kısa uyarı';

  @override
  String charter_short_warning_desc(String pct) {
    return 'Afet uyarısı %$pct daha kısa.';
  }

  @override
  String get charter_costly_upkeep_name => 'Pahalı bakım';

  @override
  String charter_costly_upkeep_desc(String pct) {
    return 'Hizmet bakımı %$pct daha pahalı.';
  }

  @override
  String get districtMgrTitle => 'Mahalle yöneticileri';

  @override
  String districtMgrSeats(int used, int max) {
    return 'Koltuk: $used / $max';
  }

  @override
  String districtMgrEffect(String pct) {
    return 'Oturan yönetici mahallesinin dükkanlarını %$pct daha çok kazandırır, hizmetlerini %$pct daha uzağa ulaştırır.';
  }

  @override
  String get districtMgrEmptySeat => 'Boş. Yönetici oturtmak için dokun.';

  @override
  String districtMgrPick(String district) {
    return '$district için yönetici seç';
  }

  @override
  String get districtMgrRemove => 'Koltuğu boşalt';

  @override
  String get districtMgrFull => 'Tüm koltuklar dolu. Önce birini boşalt.';

  @override
  String districtMgrElsewhere(String district) {
    return '$district içinde oturuyor';
  }

  @override
  String challengeDecorSpots(int used, int max, String pct) {
    return 'Süs yeri: $used / $max. Gösterilen her parça mutluluğu %$pct artırır.';
  }

  @override
  String get challengeDecorHint =>
      'Bir parçaya dokun, yerine koy; tekrar dokun, kaldır.';

  @override
  String get challengeDecorFull => 'Tüm yerler dolu. Önce birini kaldır.';

  @override
  String finaleRetryBonusAd(int n) {
    return 'Reklam izle: denemede $n ek hazırlık seçimi';
  }

  @override
  String finaleRetryBonusReady(int n) {
    return 'Deneme bonusu hazır: sonraki denemede $n ek hazırlık seçimi.';
  }

  @override
  String offlineDoubleReward(String amount) {
    return 'Reklam izle: $amount daha kazan';
  }

  @override
  String get mayorAch_builder_name => 'Usta Yapımcı';

  @override
  String mayorAch_builder_desc(String target) {
    return '$target bina inşa et.';
  }

  @override
  String get mayorAch_upgrader_name => 'Geliştirici';

  @override
  String mayorAch_upgrader_desc(String target) {
    return 'Binaları $target kez geliştir.';
  }

  @override
  String get mayorAch_bubbles_name => 'Balon Avcısı';

  @override
  String mayorAch_bubbles_desc(String target) {
    return '$target jeton balonuna dokun.';
  }

  @override
  String get mayorAch_flawless_name => 'Kusursuz Kurtarma';

  @override
  String mayorAch_flawless_desc(String target) {
    return '$target afeti 3 yıldızla bitir.';
  }

  @override
  String get mayorAch_survivor_name => 'Fırtına Gazisi';

  @override
  String mayorAch_survivor_desc(String target) {
    return '$target afeti atlat.';
  }

  @override
  String get mayorAch_founder_name => 'Şehir Kurucusu';

  @override
  String mayorAch_founder_desc(String target) {
    return '$target şehri tamamla.';
  }

  @override
  String get mayorAch_landmarks_name => 'Simge Sever';

  @override
  String mayorAch_landmarks_desc(String target) {
    return '$target simgeyi tamamla.';
  }

  @override
  String get mayorAch_habit_name => 'Günlük Alışkanlık';

  @override
  String mayorAch_habit_desc(String target) {
    return '$target günlük meydan okuma serisi yap.';
  }

  @override
  String get mayorAch_challenger_name => 'Meydan Okuyucu';

  @override
  String mayorAch_challenger_desc(String target) {
    return '$target günlük meydan okumayı bitir.';
  }

  @override
  String get mayorAch_weekly_name => 'Haftanın Şampiyonu';

  @override
  String mayorAch_weekly_desc(String target) {
    return '$target haftalık meydan okumayı bitir.';
  }

  @override
  String get mayorAch_neighbours_name => 'İyi Komşular';

  @override
  String mayorAch_neighbours_desc(String target) {
    return '$target komşuluk bonusu yap.';
  }

  @override
  String get mayorAch_reelected_name => 'Yeniden Seçildi';

  @override
  String mayorAch_reelected_desc(String target) {
    return '$target dönem görev yap.';
  }

  @override
  String get mayorAch_happytown_name => 'Mutlu Kasaba';

  @override
  String mayorAch_happytown_desc(String target) {
    return 'Memnuniyeti $target dakika yüksek tut.';
  }

  @override
  String get mayorAch_crowd_name => 'Büyüyen Kalabalık';

  @override
  String mayorAch_crowd_desc(String target) {
    return '$target nüfusa ulaş.';
  }

  @override
  String get mayorAch_stars_name => 'Yıldız Toplayıcı';

  @override
  String mayorAch_stars_desc(String target) {
    return '$target yıldız kazan.';
  }

  @override
  String get mayorAch_council_name => 'Meclis Sesi';

  @override
  String mayorAch_council_desc(String target) {
    return '$target meclis seviyesi satın al.';
  }

  @override
  String get mayorAch_host_name => 'Şık Ev Sahibi';

  @override
  String mayorAch_host_desc(String target) {
    return '$target VIP misafire hizmet et.';
  }

  @override
  String get mayorAch_goldrush_name => 'Altın Hücumu';

  @override
  String mayorAch_goldrush_desc(String target) {
    return '$target altın balon topla.';
  }

  @override
  String get mayorAch_combo_name => 'Kombo Ustası';

  @override
  String mayorAch_combo_desc(String target) {
    return '$target kombosuna ulaş.';
  }

  @override
  String get mayorAch_dedicated_name => 'Kararlı Başkan';

  @override
  String mayorAch_dedicated_desc(String target) {
    return '$target dakika oyna.';
  }

  @override
  String get mayorAch_regular_name => 'Müdavim';

  @override
  String mayorAch_regular_desc(String target) {
    return '$target farklı günde oyna.';
  }

  @override
  String get mayorAch_neverMiss_name => 'Hiç Aksatma';

  @override
  String mayorAch_neverMiss_desc(String target) {
    return '$target günlük takvim serisine ulaş.';
  }

  @override
  String get mayorAch_keeper_name => 'Takvim Bekçisi';

  @override
  String mayorAch_keeper_desc(String target) {
    return 'Takvimden $target gün al.';
  }

  @override
  String get mayorAch_welcome_name => 'Karşılama Komitesi';

  @override
  String mayorAch_welcome_desc(String target) {
    return '$target şehir ziyaretçisini karşıla.';
  }

  @override
  String get mayorAch_solver_name => 'Sorun Çözücü';

  @override
  String mayorAch_solver_desc(String target) {
    return '$target şehir sorununu çöz.';
  }

  @override
  String get mayorAch_districts_name => 'Mahalle Şefi';

  @override
  String mayorAch_districts_desc(String target) {
    return '$target mahalle aç.';
  }

  @override
  String get mayorAch_decorator_name => 'Dekoratör';

  @override
  String mayorAch_decorator_desc(String target) {
    return '$target dekor parçası sergile.';
  }

  @override
  String get mayorAch_beloved_name => 'Sevilen Başkan';

  @override
  String mayorAch_beloved_desc(String target) {
    return 'Memnuniyette $target puana ulaş.';
  }

  @override
  String get mayorAch_homes_name => 'Tatlı Yuva';

  @override
  String mayorAch_homes_desc(String target) {
    return '$target ev seviyesi tamamla.';
  }

  @override
  String get mayorAch_money_name => 'Para Makinesi';

  @override
  String mayorAch_money_desc(String target) {
    return 'Saniyede $target basamaklı gelire ulaş.';
  }

  @override
  String get mayorAch_stone_name => 'Taş Taş';

  @override
  String mayorAch_stone_desc(String target) {
    return '$target simge aşaması bitir.';
  }

  @override
  String get mayorAch_responder_name => 'İlk Müdahale';

  @override
  String mayorAch_responder_desc(String target) {
    return '$target kez acil yardım çağır.';
  }

  @override
  String get mayorRank_newcomer => 'Yeni Gelen';

  @override
  String get mayorRank_volunteer => 'Gönüllü';

  @override
  String get mayorRank_clerk => 'Belediye Katibi';

  @override
  String get mayorRank_councillor => 'Meclis Üyesi';

  @override
  String get mayorRank_planner => 'Şehir Planlamacı';

  @override
  String get mayorRank_builder => 'Başyapıcı';

  @override
  String get mayorRank_steward => 'Kâhya';

  @override
  String get mayorRank_treasurer => 'Veznedar';

  @override
  String get mayorRank_deputy => 'Başkan Yardımcısı';

  @override
  String get mayorRank_mayor => 'Belediye Başkanı';

  @override
  String get mayorRank_seniormayor => 'Kıdemli Başkan';

  @override
  String get mayorRank_governor => 'Vali';

  @override
  String get mayorRank_grandmayor => 'Büyük Başkan';

  @override
  String get mayorRank_legend => 'Yaşayan Efsane';

  @override
  String get visitor_inspector_name => 'Müfettiş';

  @override
  String get visitor_inspector_text =>
      'Şehir müfettişi sokaklarına hayran kaldı ve bir ödül sunuyor.';

  @override
  String get visitor_tourists_name => 'Turist Grubu';

  @override
  String get visitor_tourists_text =>
      'Bir otobüs dolusu turist kasabanda para harcamak istiyor.';

  @override
  String get visitor_foodtruck_name => 'Yemek Kamyonu';

  @override
  String get visitor_foodtruck_text =>
      'Bir yemek kamyonu meydana park etti, koku her yere yayıldı.';

  @override
  String get visitor_schooltrip_name => 'Okul Gezisi';

  @override
  String get visitor_schooltrip_text =>
      'Neşeli bir sınıf çocuk belediyeyi ziyaret ediyor.';

  @override
  String get visitor_band_name => 'Sokak Orkestrası';

  @override
  String get visitor_band_text =>
      'Bir sokak orkestrası çalmaya başladı, tüm kasaba eşlik ediyor.';

  @override
  String get visitor_filmcrew_name => 'Film Ekibi';

  @override
  String get visitor_filmcrew_text =>
      'Bir film ekibi kasabanı set olarak kullanmak istiyor.';

  @override
  String get visitor_gardenclub_name => 'Bahçe Kulübü';

  @override
  String get visitor_gardenclub_text =>
      'Bahçe kulübü yol boyuna çiçek dikmeyi öneriyor.';

  @override
  String get visitor_cyclists_name => 'Bisiklet Turu';

  @override
  String get visitor_cyclists_text =>
      'Bir bisiklet turu geldi ve dinlenecek yer arıyor.';

  @override
  String get visitor_balloons_name => 'Balon Satıcısı';

  @override
  String get visitor_balloons_text =>
      'Bir balon satıcısı meydanı renklerle doldurdu.';

  @override
  String get mayorTierBronze => 'Bronz';

  @override
  String get mayorTierSilver => 'Gümüş';

  @override
  String get mayorTierGold => 'Altın';

  @override
  String get mayorAchTitle => 'Başarılar';

  @override
  String get mayorRankTitle => 'Başkanlık rütbesi';

  @override
  String mayorRankUp(String rank) {
    return 'Yeni rütbe: $rank';
  }

  @override
  String mayorRankPoints(int points) {
    return '$points rütbe puanı';
  }

  @override
  String mayorPerkIncome(String mult) {
    return 'Kalıcı gelir bonusu: $mult';
  }

  @override
  String get mayorPerkSlot => 'Ek günlük meydan okuma yuvası';

  @override
  String mayorPerkOffline(String hours) {
    return 'Daha uzun yokluk gelir kazandırır: +$hours sa';
  }

  @override
  String get mayorAchClaim => 'Al';

  @override
  String get mayorAchDouble => 'Reklamla ikiye katla';

  @override
  String get calendarTitle => 'Başkanın takvimi';

  @override
  String calendarDay(int day) {
    return '$day. gün';
  }

  @override
  String get calendarClaim => 'Bugünün hediyesini al';

  @override
  String get calendarClaimed => 'Yarın tekrar gel';

  @override
  String calendarStreak(int streak) {
    return 'Seri: $streak gün';
  }

  @override
  String calendarFreeze(int count) {
    return 'Saklı dondurma: $count';
  }

  @override
  String get calendarFreezeUsed => 'Bir dondurma serini korudu.';

  @override
  String get calendarDropped => 'Serin bir basamak düştü.';

  @override
  String get calendarRepairAd => 'Seriyi reklamla kurtar';

  @override
  String get calendarDouble => 'Bugünün hediyesini reklamla ikiye katla';

  @override
  String calendarChest(int day) {
    return 'Yol sandığı: $day. gün';
  }

  @override
  String get calendarTrackTitle => '28 günlük yol';

  @override
  String get visitorChoose => 'Bir ödül seç';

  @override
  String visitorOptCoins(int minutes) {
    return 'Şimdi $minutes dakikalık gelir al';
  }

  @override
  String visitorOptBoost(String mult, int minutes) {
    return 'Gelir x$mult, $minutes dakika';
  }

  @override
  String visitorOptSatisfaction(int points) {
    return 'Şehir mutluluğu +$points';
  }

  @override
  String visitorOptGems(int gems) {
    return '$gems elmas';
  }

  @override
  String visitorOptStars(int stars) {
    return '$stars meclis yıldızı';
  }

  @override
  String get visitorDouble => 'Reklamla ikiye katla';

  @override
  String get visitorLater => 'Şimdi değil';

  @override
  String get visitorLeft => 'Ziyaretçi yoluna devam etti.';

  @override
  String get hubTabDaily => 'Günlük';

  @override
  String get hubTabRank => 'Rütbe';

  @override
  String get calendarToday => 'Bugün';

  @override
  String calendarTomorrow(int day) {
    return 'Yarın: $day. gün';
  }

  @override
  String calendarStreakBest(int streak) {
    return 'En iyi seri: $streak';
  }

  @override
  String calendarMissedDays(int count) {
    return 'Kaçırılan gün: $count';
  }

  @override
  String get calendarMissedCovered =>
      'Biriken bir dondurma bunu karşılıyor. Serin güvende.';

  @override
  String calendarStreakAfter(int streak) {
    return 'Aldıktan sonra seri: $streak';
  }

  @override
  String get calendarRepairHint =>
      'Bir reklam kaçırılan günleri affedebilir. 7 günde bir.';

  @override
  String get calendarRepairDone =>
      'Kaçırılan günler affedildi. Serin kurtuldu!';

  @override
  String calendarRepairWait(int days) {
    return 'Onarım $days gün sonra tekrar hazır';
  }

  @override
  String get calendarChestOpened => 'Yol sandığı açıldı!';

  @override
  String get calendarFixedNote =>
      'Sabit bir takvim: her hafta aynı, rastgele hiçbir şey yok.';

  @override
  String calendarDayLabel(int day) {
    return '$day';
  }

  @override
  String retMinutes(int minutes) {
    return '$minutes dk gelir';
  }

  @override
  String retGotCoins(String amount) {
    return '+$amount jeton';
  }

  @override
  String retGotGems(int gems) {
    return '+$gems elmas';
  }

  @override
  String retGotStars(int stars) {
    return '+$stars yıldız';
  }

  @override
  String mayorRankNext(String rank) {
    return 'Sonraki rütbe: $rank';
  }

  @override
  String get mayorRankMax => 'En yüksek rütbeye ulaştın!';

  @override
  String mayorRankPointsLeft(int points) {
    return '$points puan kaldı';
  }

  @override
  String get mayorPerksTitle => 'Rütbe ayrıcalıkları';

  @override
  String get mayorPerkNone => 'Henüz ayrıcalık yok. Yükselmek için madalya al.';

  @override
  String get mayorAchDone => 'Tüm madalyalar alındı';

  @override
  String get mayorClaimAll => 'Tümünü al';

  @override
  String get mayorMedalsTitle => 'Madalyalar';

  @override
  String get visitorTitle => 'Şehre bir ziyaretçi geldi';

  @override
  String visitorStay(int seconds) {
    return '$seconds sn sonra gider';
  }

  @override
  String visitorChip(String name) {
    return 'Ziyaretçi: $name';
  }

  @override
  String visitorSecs(int seconds) {
    return '${seconds}sn';
  }

  @override
  String get visitorThanks => 'Ziyaretçi sana teşekkür ediyor!';

  @override
  String get calendarClockBack =>
      'Telefonunun saati geride. Takvim tarih yetişene kadar bekler.';

  @override
  String get shopWatch => 'İzle';

  @override
  String shopToastCoins(String amount) {
    return '+$amount altın!';
  }

  @override
  String shopToastGems(int n) {
    return '+$n elmas!';
  }

  @override
  String shopToastDaily(String coins, int gems) {
    return '+$coins altın ve +$gems elmas!';
  }

  @override
  String get shopWheelBoost => 'Çift gelir (5 dk)!';

  @override
  String shopDayLabel(int n) {
    return 'G$n';
  }

  @override
  String get buildFreeUpgradeDone => 'Tüm binalar yükseltildi!';

  @override
  String get buildFreeUpgradeCounted => 'İzleme kaydedildi';

  @override
  String get momentDistrictTitle => 'Yeni mahalle!';

  @override
  String get momentDistrictBody => 'Kurmak ve büyümek için daha çok yer.';

  @override
  String get momentLandmarkTitle => 'Simge yapı tamamlandı!';

  @override
  String get momentLandmarkBody =>
      'Şehrinin artık gurur duyacağı bir yapısı var.';

  @override
  String get momentRankTitle => 'Yeni rütbe!';

  @override
  String get momentRankBody =>
      'Madalyaların seni daha büyük bir belediye başkanı yaptı.';

  @override
  String get tapToContinue => 'Devam için dokun';

  @override
  String get termSumTitle => 'Dönemin rakamlarla';

  @override
  String get termSumTime => 'Oynama süresi';

  @override
  String get termSumCities => 'Biten şehirler';

  @override
  String get termSumStars => 'Kazanılan yıldızlar';

  @override
  String get termSumResidents => 'En yüksek nüfus';

  @override
  String get termSumRequests => 'Yanıtlanan istekler';

  @override
  String get termSumStorms => 'Atlatılan fırtınalar';

  @override
  String termDurationHm(int h, int m) {
    return '$h sa $m dk';
  }

  @override
  String termDurationM(int m) {
    return '$m dk';
  }

  @override
  String termNextCity(String name) {
    return 'Yeni dönem $name ile başlıyor';
  }

  @override
  String get termNextHint =>
      'Meclisin, yıldızların ve kalıcı gelir bonusunla yeni bir başlangıç.';

  @override
  String get adNotReadyToast =>
      'Reklam henüz hazır değil. Hiçbir şey kaybetmedin, birazdan tekrar dene.';

  @override
  String get offlineGateHint =>
      'Oyunun çalışması için internet gerekir. Wi-Fi\'yi veya mobil veriyi kontrol et, sonra Tekrar dene\'ye dokun.';

  @override
  String get offlineGateChecking => 'Kontrol ediliyor...';

  @override
  String get offlineGateStill => 'Bağlantı hâlâ yok. Denemeye devam edeceğiz.';

  @override
  String get loadingFailed =>
      'Yüklenirken bir sorun oldu. Oyunu kapatıp yeniden aç.';

  @override
  String get termCompleteTitle => 'Dönem tamamlandı!';
}
