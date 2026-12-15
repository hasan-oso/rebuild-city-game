# Rebuild City

**English** · [العربية](#العربية) · [Türkçe](#türkçe)

An idle city-building game for Android, written in Flutter. You play a mayor who rebuilds three cities one after another: place buildings where their neighbours help them, answer citizen requests, run a city council, finish landmarks and get the city through cartoon emergencies.

Published on Google Play as `com.rebuildcity.mayorgame`:
<https://play.google.com/store/apps/details?id=com.rebuildcity.mayorgame>

This repository is a public snapshot of the source at version **1.1.5 (build 126)**, kept as a record of the work.

<p>
  <img src="docs/store/screens/en/01_adjacency.png" width="180" alt="Neighbour bonuses on the map">
  <img src="docs/store/screens/en/02_request.png" width="180" alt="A citizen request">
  <img src="docs/store/screens/en/04_city_done.png" width="180" alt="City finished">
  <img src="docs/store/screens/en/05_challenges.png" width="180" alt="Daily challenges">
</p>

## What is in the game

- **Three cities** (village, town, city), each with its own map, buildings, quests and finale.
- **Neighbour bonuses**: where a building stands changes what it earns.
- **Citizen requests** with real trade-offs, and a **city council** whose seats change the rules.
- **Landmarks**, a **daily calendar**, **daily challenges**, medals and mayor ranks.
- **Emergencies** (flood, storm, fire) in four phases: warning, preparation, impact, recovery. Cartoon only, no victims.
- **Three languages**: Arabic (right-to-left), English and Turkish, switchable in the settings.
- **Ads**: optional rewarded ads plus paced full-screen ads (AdMob), with no ad of any kind in the first five minutes of play. No in-app purchases.
- The game needs an internet connection to run.

## How it is built

| Area | Where | Notes |
|---|---|---|
| Game logic | `lib/game/` | Pure Dart: engine, city, quests, requests, council, saves and save migration |
| Map and camera | `lib/stage/` | Isometric map drawn with `CustomPainter`, pre-rendered sprites |
| Interface | `lib/ui/` | HUD, sheets, mayor hub, celebrations; one small design system in `design.dart` |
| Ads | `lib/ads/`, `lib/config/ads_config.dart` | State machine, pacing rules, test/live switch |
| Audio | `lib/audio/`, `tool/gen_music.dart`, `tool/gen_sounds.dart` | Music and cues are synthesised by code in this repo |
| Balance numbers | `assets/config/*.json` | Every price, time and reward lives in data, not in code |
| Texts | `lib/l10n/app_{ar,en,tr}.arb` | Every string in all three languages |
| Tests | `test/` | Unit, widget, map, ads and long simulation tests |

- **Flutter 3.38 / Dart 3.10**, Android only (target SDK 36).
- **Balance is tested by simulation**: bots with different play styles (ideal, ad watcher, no ads, casual and others) play each city on several seeds, and the tests fail if a city becomes too fast, too slow, repetitive, or impossible to finish.
- **Layout is tested on small screens**: widget tests check for overlap, clipped text and touch targets in three languages down to 320x568.
- At this snapshot the full suite was 1633 passing tests.
- **World art** is rendered with Blender from CC0 models by Kenney; see [ASSETS.md](ASSETS.md). The font is Cairo (SIL Open Font License).

## Running it

```
flutter pub get
flutter test test/unit
flutter run
```

The build uses Google's public **test** ad units by default. The live ad unit ids and the signing key are not in this repository (the ids are replaced by zeros), so a store build cannot be made from it.

## Rights

Copyright © Hasan Oso. All rights reserved. The source is published for reading and reference; it is not licensed for reuse or republishing as a game. Third-party assets keep their own licences (see [ASSETS.md](ASSETS.md)).

Developed with AI-assisted tooling (Claude Code).

---

<div dir="rtl">

## العربية

**Rebuild City** لعبة بناء مدن من نوع «الألعاب الخاملة» لنظام أندرويد، مكتوبة بـ Flutter. تلعب دور العمدة الذي يعيد بناء ثلاث مدن واحدة بعد الأخرى: تضع المباني حيث يفيدها جيرانها، تجيب طلبات السكان، تدير مجلس المدينة، تُكمل المعالم، وتعبر بالمدينة حالات الطوارئ.

منشورة على Google Play بالمعرّف `com.rebuildcity.mayorgame`:
<https://play.google.com/store/apps/details?id=com.rebuildcity.mayorgame>

هذا المستودع نسخة علنية من الشيفرة عند الإصدار **1.1.5 (البناء 126)**، محفوظة كسجل للعمل.

<p>
  <img src="docs/store/screens/ar/01_adjacency.png" width="180" alt="مكافآت الجيران على الخريطة">
  <img src="docs/store/screens/ar/02_request.png" width="180" alt="طلب من السكان">
  <img src="docs/store/screens/ar/04_city_done.png" width="180" alt="اكتمال المدينة">
  <img src="docs/store/screens/ar/05_challenges.png" width="180" alt="التحديات اليومية">
</p>

### ما في اللعبة

- **ثلاث مدن** (قرية، بلدة، مدينة)، لكل واحدة خريطتها ومبانيها ومهامها وخاتمتها.
- **مكافآت الجيران**: مكان المبنى يغيّر ما يكسبه.
- **طلبات السكان** بخيارات لها ثمن، و**مجلس مدينة** تغيّر مقاعده القواعد.
- **المعالم**، **التقويم اليومي**، **التحديات اليومية**، الأوسمة ورتب العمدة.
- **طوارئ** (فيضان، عاصفة، حريق) بأربع مراحل: إنذار، استعداد، وقوع، تعافٍ. كرتونية فقط وبلا ضحايا.
- **ثلاث لغات**: العربية (من اليمين إلى اليسار)، الإنجليزية، والتركية، تُبدَّل من الإعدادات.
- **الإعلانات**: إعلانات مكافأة اختيارية وإعلانات بملء الشاشة بإيقاع محدّد (AdMob)، ولا إعلان من أي نوع في أول خمس دقائق من اللعب. لا مشتريات داخل التطبيق.
- اللعبة تحتاج اتصالاً بالإنترنت لتعمل.

### كيف بُنيت

| الجزء | المكان | ملاحظات |
|---|---|---|
| منطق اللعبة | `lib/game/` | Dart خالص: المحرك، المدينة، المهام، الطلبات، المجلس، الحفظ وترحيل الحفظ |
| الخريطة والكاميرا | `lib/stage/` | خريطة متساوية القياس مرسومة بـ `CustomPainter` وصور مُعدّة مسبقاً |
| الواجهة | `lib/ui/` | الشاشة الرئيسية، النوافذ، مركز العمدة، الاحتفالات؛ نظام تصميم صغير في `design.dart` |
| الإعلانات | `lib/ads/` و`lib/config/ads_config.dart` | آلة حالات، قواعد الإيقاع، مفتاح تجريبي/حقيقي |
| الصوت | `lib/audio/` و`tool/gen_music.dart` و`tool/gen_sounds.dart` | الموسيقى والمؤثرات مولّدة بشيفرة في هذا المستودع |
| أرقام التوازن | `assets/config/*.json` | كل سعر ووقت ومكافأة في ملفات بيانات لا في الشيفرة |
| النصوص | `lib/l10n/app_{ar,en,tr}.arb` | كل نص باللغات الثلاث |
| الاختبارات | `test/` | وحدات، واجهة، خريطة، إعلانات، ومحاكاات طويلة |

- **Flutter 3.38 / Dart 3.10**، أندرويد فقط (المستوى المستهدف 36).
- **التوازن مختبَر بالمحاكاة**: روبوتات بأساليب لعب مختلفة (مثالي، مشاهد إعلانات، بلا إعلانات، عادي وغيرها) تلعب كل مدينة على عدة بذور، وتفشل الاختبارات إن صارت المدينة أسرع أو أبطأ من اللازم، أو مكررة، أو مستحيلة الإنهاء.
- **التخطيط مختبَر على الشاشات الصغيرة**: اختبارات الواجهة تفحص التداخل والنص المقصوص ومساحات اللمس باللغات الثلاث حتى مقاس 320×568.
- عند هذه النسخة كانت المجموعة الكاملة 1633 اختباراً ناجحاً.
- **رسوم العالم** مُخرجة ببرنامج Blender من نماذج Kenney برخصة CC0؛ انظر [ASSETS.md](ASSETS.md). الخط هو Cairo (رخصة SIL Open Font).

### التشغيل

```
flutter pub get
flutter test test/unit
flutter run
```

البناء يستخدم افتراضياً معرّفات Google **التجريبية** العلنية للإعلانات. معرّفات الإعلانات الحقيقية ومفتاح التوقيع ليست في هذا المستودع (المعرّفات مستبدلة بأصفار)، فلا يمكن بناء نسخة متجر منه.

### الحقوق

حقوق النشر © Hasan Oso. جميع الحقوق محفوظة. الشيفرة منشورة للقراءة والمرجعية، وليست مرخّصة لإعادة الاستخدام أو إعادة النشر كلعبة. الأصول الخارجية تحتفظ برخصها (انظر [ASSETS.md](ASSETS.md)).

طُوّرت بأدوات مدعومة بالذكاء الاصطناعي (Claude Code).

</div>

---

## Türkçe

**Rebuild City**, Flutter ile yazılmış bir Android boşta (idle) şehir kurma oyunudur. Üç şehri art arda yeniden kuran belediye başkanını oynarsınız: binaları komşularının işine yarayacağı yere koyar, halkın isteklerini yanıtlar, şehir meclisini yönetir, simge yapıları tamamlar ve şehri acil durumlardan geçirirsiniz.

Google Play'de `com.rebuildcity.mayorgame` kimliğiyle yayında:
<https://play.google.com/store/apps/details?id=com.rebuildcity.mayorgame>

Bu depo, kaynağın **1.1.5 (derleme 126)** sürümündeki herkese açık bir kopyasıdır ve yapılan işin kaydı olarak tutulur.

<p>
  <img src="docs/store/screens/tr/01_adjacency.png" width="180" alt="Haritada komşu bonusları">
  <img src="docs/store/screens/tr/02_request.png" width="180" alt="Bir halk isteği">
  <img src="docs/store/screens/tr/04_city_done.png" width="180" alt="Şehir tamamlandı">
  <img src="docs/store/screens/tr/05_challenges.png" width="180" alt="Günlük görevler">
</p>

### Oyunda neler var

- **Üç şehir** (köy, kasaba, şehir); her birinin kendi haritası, binaları, görevleri ve finali var.
- **Komşu bonusları**: bir binanın durduğu yer kazancını değiştirir.
- Gerçek bedeli olan **halk istekleri** ve koltukları kuralları değiştiren bir **şehir meclisi**.
- **Simge yapılar**, **günlük takvim**, **günlük görevler**, madalyalar ve başkanlık rütbeleri.
- Dört aşamalı **acil durumlar** (sel, fırtına, yangın): uyarı, hazırlık, etki, toparlanma. Yalnızca çizgi film tarzında, can kaybı yok.
- **Üç dil**: Arapça (sağdan sola), İngilizce ve Türkçe; ayarlardan değiştirilir.
- **Reklamlar**: isteğe bağlı ödüllü reklamlar ve belirli aralıklı tam ekran reklamlar (AdMob); oyunun ilk beş dakikasında hiçbir reklam yok. Uygulama içi satın alma yok.
- Oyunun çalışması için internet bağlantısı gerekir.

### Nasıl yapıldı

| Bölüm | Konum | Notlar |
|---|---|---|
| Oyun mantığı | `lib/game/` | Saf Dart: motor, şehir, görevler, istekler, meclis, kayıt ve kayıt geçişi |
| Harita ve kamera | `lib/stage/` | `CustomPainter` ile çizilen izometrik harita, önceden işlenmiş görseller |
| Arayüz | `lib/ui/` | Ana ekran, pencereler, başkanlık merkezi, kutlamalar; `design.dart` içinde küçük bir tasarım sistemi |
| Reklamlar | `lib/ads/`, `lib/config/ads_config.dart` | Durum makinesi, aralık kuralları, test/canlı anahtarı |
| Ses | `lib/audio/`, `tool/gen_music.dart`, `tool/gen_sounds.dart` | Müzik ve efektler bu depodaki kodla üretilir |
| Denge sayıları | `assets/config/*.json` | Her fiyat, süre ve ödül kodda değil veride durur |
| Metinler | `lib/l10n/app_{ar,en,tr}.arb` | Her metin üç dilde |
| Testler | `test/` | Birim, arayüz, harita, reklam ve uzun simülasyon testleri |

- **Flutter 3.38 / Dart 3.10**, yalnızca Android (hedef SDK 36).
- **Denge simülasyonla test edilir**: farklı oyun tarzlarına sahip botlar (ideal, reklam izleyen, reklamsız, sıradan ve diğerleri) her şehri birkaç tohumla oynar; şehir fazla hızlı, fazla yavaş, tekrarlı ya da bitirilemez hale gelirse testler başarısız olur.
- **Yerleşim küçük ekranlarda test edilir**: arayüz testleri üç dilde 320x568 boyutuna kadar üst üste binmeyi, kesilen metni ve dokunma alanlarını denetler.
- Bu kopyada tüm paket 1633 başarılı testten oluşuyordu.
- **Dünya görselleri**, Kenney'nin CC0 modellerinden Blender ile işlenmiştir; bkz. [ASSETS.md](ASSETS.md). Yazı tipi Cairo'dur (SIL Open Font License).

### Çalıştırma

```
flutter pub get
flutter test test/unit
flutter run
```

Derleme varsayılan olarak Google'ın herkese açık **test** reklam birimlerini kullanır. Canlı reklam kimlikleri ve imzalama anahtarı bu depoda yoktur (kimlikler sıfırlarla değiştirilmiştir); bu yüzden buradan mağaza sürümü derlenemez.

### Haklar

Telif hakkı © Hasan Oso. Tüm hakları saklıdır. Kaynak, okunması ve başvurulması için yayımlanmıştır; yeniden kullanım ya da oyun olarak yeniden yayımlama için lisanslanmamıştır. Üçüncü taraf varlıklar kendi lisanslarını korur (bkz. [ASSETS.md](ASSETS.md)).

Yapay zekâ destekli araçlarla geliştirildi (Claude Code).
