"""Rework R5 data tables used by tool/gen_r5_content.py: adjacency rules and citizen request cards of cities 4 and 5.

The cards are written once here (effects + en / ar / tr text) and produce both `requests_r5.json` (numbers, string keys)
and the `req_<id>_text|a|b` entries of `l10n_r5.json`.  `python tool/gen_r5_content.py` runs everything.
"""
import copy
import json
import os

import r5_l10n

HERE = os.path.dirname(os.path.abspath(__file__))


def _base():
    return json.load(open(os.path.join(HERE, '..', 'assets', 'config', 'adjacency.json'), encoding='utf8'))['stage1']


def _rule(a, b, onA=None, onB=None):
    r = {'a': a, 'b': b}
    if onA:
        r['onA'] = onA
    if onB:
        r['onB'] = onB
    return r


def adjacency():
    base = _base()
    out = {
        '_note': ("R5 neighbourhood rules of the new cities. `stage4` / `stage5` are complete overrides in the shape of adjacency.json -> stage1 "
                  "(merge with EconomyConfig._adjacencyOf: the block of the city replaces the shared keys). Effects: cap (fraction of a house's "
                  "capacity), yield (fraction of a trade building's income), sat (satisfaction points, capped by satCap). The extra key `carbon` "
                  "(city 5, carbon units per minute of the building that is hit) is ignored by today's parser. Tags used: industrial, green, "
                  "commerce, trade, port, storage, food, beacon, landmark (city 4); industrial, dirty, green, clean_energy, storage, circular (city 5)."),
        'version': 1,
    }
    common = [r for r in base['rules']]
    # ---- city 4 : harbour ----
    r4 = copy.deepcopy(common)
    r4 += [
        _rule('dock', 'warehouse', {'yield': 0.25}, {'yield': 0.30}),
        _rule('dock', 'cannery', {'yield': 0.20, 'sat': -1.0}, {'yield': 0.20}),
        _rule('dock', 'dock', {'yield': -0.30}, {'yield': -0.30}),
        _rule('dock', 'house', None, {'cap': -0.06, 'sat': -1.0}),
        _rule('warehouse', 'house', None, {'cap': -0.06, 'sat': -0.5}),
        _rule('warehouse', 'shop', None, {'yield': 0.15}),
        _rule('cannery', 'shop', None, {'yield': 0.10, 'sat': -1.0}),
        _rule('cannery', 'cannery', {'yield': -0.20}, {'yield': -0.20}),
        _rule('lighthouse', 'dock', None, {'yield': 0.20}),
        _rule('lighthouse', 'terminal', None, {'yield': 0.20}),
        _rule('lighthouse', 'house', None, {'sat': 1.0}),
        _rule('lighthouse', 'park', None, {'sat': 1.5}),
        _rule('terminal', 'dock', {'yield': 0.30}, {'yield': 0.30}),
        _rule('terminal', 'warehouse', {'yield': 0.25}, {'yield': 0.25}),
        _rule('terminal', 'house', None, {'cap': -0.20, 'sat': -3.0}),
        _rule('park', 'dock', None, {'sat': 1.0}),
        _rule('landmark', 'house', None, {'cap': 0.05, 'sat': 1.0}),
    ]
    out['stage4'] = dict(base, rules=r4, satCap=30, zoneMatchBonus=0.05)
    # ---- city 5 : green valley ----
    r5 = [r for r in copy.deepcopy(common) if not (r['a'] == 'industrial' and r['b'] in ('shop',))]
    r5 += [
        _rule('gasplant', 'house', None, {'cap': -0.30, 'sat': -9.0}),
        _rule('gasplant', 'park', None, {'sat': -4.0, 'carbon': 3}),
        _rule('gasplant', 'solar', None, {'sat': -0.5}),
        _rule('solar', 'house', None, {'sat': 1.0, 'cap': 0.03}),
        _rule('solar', 'battery', {'sat': 0.5, 'carbon': -1}, {'sat': 0.5}),
        _rule('solar', 'solar', {'sat': -0.3}, {'sat': -0.3}),
        _rule('wind', 'house', None, {'cap': -0.05, 'sat': -1.5}),
        _rule('wind', 'park', None, {'sat': 0.5}),
        _rule('wind', 'wind', {'sat': -0.5}, {'sat': -0.5}),
        _rule('battery', 'solar', None, {'sat': 0.5}),
        _rule('battery', 'house', None, {'sat': -0.5}),
        _rule('recycling', 'workshop', None, {'yield': 0.30, 'sat': 0.5}),
        _rule('recycling', 'shop', None, {'yield': 0.10}),
        _rule('recycling', 'house', None, {'cap': -0.05, 'sat': -1.0}),
        _rule('recycling', 'park', None, {'sat': 1.0, 'carbon': -1}),
        _rule('recycling', 'waste', None, {'sat': 0.5}),
        _rule('solarpark', 'house', None, {'sat': 1.5}),
        _rule('solarpark', 'workshop', None, {'yield': 0.20}),
        _rule('clean_energy', 'school', None, {'sat': 1.0}),
        _rule('park', 'solar', None, {'sat': 0.5}),
    ]
    out['stage5'] = dict(base, rules=r5, satCap=30, zoneMatchBonus=0.05)
    return out


# --------------------------------------------------------------------------------------------------------------
# citizen request cards.  effects: ('c', minutes) coins | ('b', points) satisfaction | ('m', pct, sec) income multiplier | ('g', n) gems
# --------------------------------------------------------------------------------------------------------------
def C(x):
    return {'k': 'c', 'min': x}


def B(x):
    return {'k': 'b', 'pts': x}


def M(pct, sec=300):
    return {'k': 'm', 'pct': pct, 'sec': sec}


def G(n):
    return {'k': 'g', 'n': n}


# (id, cond, effects a, effects b, followUp of a, text(en, ar, tr), a(en, ar, tr), b(en, ar, tr))
CARDS4 = [
    ('h_early_ship', {'min': 300}, [M(30)], [B(1.25)], None,
     ('A trading ship arrived a day early and wants a berth tonight.', 'وصلت سفينة تجارية قبل موعدها وتريد رصيفاً الليلة.', 'Bir ticaret gemisi bir gün erken geldi ve bu gece rıhtım istiyor.'),
     ('Keep the quay open all night', 'أبقِ الرصيف مفتوحاً طوال الليل', 'Rıhtımı gece boyu açık tut'),
     ('Keep the harbour quiet', 'حافظ على هدوء الميناء', 'Limanı sessiz tut')),
    ('h_fish_smell', {'types': ['cannery'], 'min': 420}, [C(-1.2), B(2.0)], [C(1.2)], None,
     ('The neighbours say the cannery smells fishy today.', 'يشكو الجيران من رائحة السمك القوية قرب المعلّبات.', 'Komşular konserve fabrikasının bugün balık koktuğunu söylüyor.'),
     ('Fit smell filters', 'ركّب مرشّحات للرائحة', 'Koku filtresi taktır'),
     ('Ask them to be patient', 'اطلب منهم الصبر', 'Sabır göstermelerini iste')),
    ('h_gulls', {'min': 360}, [C(-1.0), B(2.2)], [C(1.5)], None,
     ('Seagulls keep snatching fish from the stalls.', 'تخطف النوارس السمك من البسطات باستمرار.', 'Martılar tezgâhlardaki balıkları kapıp duruyor.'),
     ('Hire a bird scarer', 'استأجر من يطرد النوارس', 'Martıları kovacak birini tut'),
     ('Let the gulls feast', 'دع النوارس تأكل', 'Martılar doysun')),
    ('h_lamp_keeper', {'types': ['lighthouse'], 'min': 600}, [C(-1.5), B(3.0)], [C(1.0), B(0.8)], None,
     ('The lighthouse keeper would like a night off.', 'حارس المنارة يطلب ليلة إجازة.', 'Fener bekçisi bir gece izin istiyor.'),
     ('Pay a stand-in', 'ادفع لبديل عنه', 'Yerine birini görevlendir'),
     ('Let the lamp rest', 'دع المصباح يرتاح', 'Fener bu gece dinlensin')),
    ('h_ferry_queue', {'types': ['dock'], 'min': 420}, [M(35)], [B(1.5)], None,
     ('A long queue waits for the morning ferry.', 'طابور طويل ينتظر عبّارة الصباح.', 'Sabah vapuru için uzun bir kuyruk bekliyor.'),
     ('Add an extra sailing', 'أضف رحلة إضافية', 'Fazladan bir sefer ekle'),
     ('Hand out free tea', 'وزّع الشاي مجاناً', 'Bedava çay dağıt')),
    ('h_crates', {'types': ['warehouse'], 'min': 540}, [C(-1.5), B(2.5)], [C(1.5)], None,
     ('Crates are piling up in the street outside the warehouse.', 'تتكدّس الصناديق في الشارع أمام المستودع.', 'Depo önündeki sokakta sandıklar birikiyor.'),
     ('Build a loading yard', 'ابنِ ساحة تحميل', 'Yükleme alanı yaptır'),
     ('Stack them higher', 'كدّسها أعلى', 'Daha yüksek istifle')),
    ('h_fish_festival', {'types': ['cannery'], 'min': 720}, [C(-2.0), B(3.5)], [B(1.5)], 'h_festival_crowd',
     ('The town wants a fish festival on the quay.', 'تريد البلدة مهرجان سمك على الرصيف.', 'Kasaba rıhtımda bir balık festivali istiyor.'),
     ('Throw the festival', 'أقم المهرجان', 'Festivali düzenle'),
     ('Maybe next year', 'ربما في العام القادم', 'Belki seneye')),
    ('h_festival_crowd', {'after': 'h_fish_festival', 'min': 0}, [M(30)], [C(1.5)], None,
     ('The festival drew crowds from the next bay!', 'جذب المهرجان زواراً من الخليج المجاور!', 'Festival komşu körfezden bile kalabalık çekti!'),
     ('Open extra stalls', 'افتح بسطات إضافية', 'Ek tezgâh aç'),
     ('Count the donations', 'عُدّ التبرعات', 'Bağışları say')),
    ('h_night_shift', {'types': ['dock'], 'min': 600}, [M(40)], [C(1.0), B(0.8)], None,
     ('Dockers ask for a late shift to load before the tide turns.', 'يطلب العمال وردية متأخرة للتحميل قبل أن ينقلب المدّ.', 'Rıhtım işçileri gelgit dönmeden yüklemek için geç vardiya istiyor.'),
     ('Approve the late shift', 'وافق على الوردية المتأخرة', 'Geç vardiyayı onayla'),
     ('Send them home to rest', 'أرسلهم ليرتاحوا', 'Dinlenmeye gönder')),
    ('h_dark_clouds', {'min': 540}, [C(-1.5), B(2.2)], [C(1.2)], None,
     ('Dark clouds are rolling in from the sea.', 'غيوم داكنة تتجمع قادمة من البحر.', 'Denizden kara bulutlar geliyor.'),
     ('Tie down the boats and stalls', 'ثبّت القوارب والبسطات', 'Tekneleri ve tezgâhları bağla'),
     ('Trust the weather', 'ثق بالطقس', 'Havaya güven')),
    ('h_old_anchor', {'min': 900}, [C(-2.0), B(3.2)], [C(2.0)], None,
     ('Fishermen pulled up a huge old anchor and want it on display.', 'سحب الصيادون مرساة قديمة ضخمة ويريدون عرضها.', 'Balıkçılar çok eski, kocaman bir çapa çıkardı ve sergilenmesini istiyor.'),
     ('Put it on the square', 'ضعها في الساحة', 'Meydana koy'),
     ('Sell it as scrap metal', 'بِعها حديداً قديماً', 'Hurda olarak sat')),
    ('h_fish_stall', {'types': ['shop'], 'min': 480}, [M(30)], [B(1.2)], None,
     ('A fisherman wants to sell his catch in front of the shop.', 'صياد يريد بيع صيده أمام المتجر.', 'Bir balıkçı avını dükkânın önünde satmak istiyor.'),
     ('Let him set up a stall', 'دعه يفتح بسطة', 'Tezgâh kurmasına izin ver'),
     ('Keep the pavement free', 'أبقِ الرصيف خالياً', 'Kaldırımı boş tut')),
    ('h_tourist_boat', {'types': ['dock', 'shop'], 'min': 660}, [M(35)], [C(1.8)], None,
     ('A little tourist boat pulls into the harbour.', 'قارب سياحي صغير يدخل الميناء.', 'Küçük bir turist teknesi limana yanaşıyor.'),
     ('Roll out a welcome', 'استقبلهم بترحيب', 'Karşılama yap'),
     ('Charge a docking fee', 'اطلب رسم رصيف', 'İskele ücreti al')),
    ('h_tide_clock', {'min': 480}, [C(-1.0), B(2.0)], [C(1.5)], None,
     ('The kids want a big tide clock on the pier.', 'يريد الأطفال ساعة مدّ كبيرة على الرصيف.', 'Çocuklar iskeleye büyük bir gelgit saati istiyor.'),
     ('Build the clock', 'ابنِ الساعة', 'Saati yaptır'),
     ('Not this year', 'ليس هذا العام', 'Bu yıl olmaz')),
    ('h_ship_cat', {'types': ['warehouse'], 'min': 420}, [B(1.8)], [C(2.0)], None,
     ('A ship\'s cat has moved into the warehouse and refuses to leave.', 'قطة سفينة انتقلت إلى المستودع وترفض المغادرة.', 'Bir gemi kedisi depoya yerleşti ve çıkmak istemiyor.'),
     ('Adopt the cat', 'تبنَّ القطة', 'Kediyi sahiplen'),
     ('Sell the story to a magazine', 'بِع القصة لمجلة', 'Hikâyeyi bir dergiye sat')),
    ('h_new_lens', {'types': ['lighthouse'], 'min': 840}, [C(-2.5), B(4.0)], [C(2.0)], None,
     ('The lighthouse lamp is dim and needs a new lens.', 'مصباح المنارة خافت ويحتاج عدسة جديدة.', 'Fener lambası loşlaştı, yeni bir mercek gerekiyor.'),
     ('Order a new lens', 'اطلب عدسة جديدة', 'Yeni mercek sipariş et'),
     ('Polish the old one', 'لمّع القديمة', 'Eskisini parlat')),
    ('h_night_noise', {'types': ['warehouse'], 'min': 780}, [C(-1.5), B(3.0)], [M(-15), B(2.5)], None,
     ('Night loading is noisy for the houses nearby.', 'تحميل الليل مزعج للبيوت القريبة.', 'Gece yükleme yakındaki evleri rahatsız ediyor.'),
     ('Build a sound wall', 'ابنِ جداراً عازلاً للصوت', 'Ses duvarı ördür'),
     ('Stop loading after dark', 'أوقف التحميل بعد الغروب', 'Akşamdan sonra yüklemeyi durdur')),
    ('h_pier_planks', {'types': ['dock'], 'min': 960}, [C(-2.0), B(3.0)], [C(1.5)], None,
     ('The old pier planks creak louder every day.', 'ألواح الرصيف القديمة تصرّ أكثر كل يوم.', 'Eski iskele tahtaları her gün daha çok gıcırdıyor.'),
     ('Replace the planks', 'استبدل الألواح', 'Tahtaları değiştir'),
     ('Put up a warning sign', 'ضع لافتة تحذير', 'Uyarı levhası as')),
    ('h_chowder', {'types': ['cannery'], 'min': 660}, [B(2.0)], [C(2.4)], None,
     ('The cooks offer a pot of chowder for a crate of fish.', 'يعرض الطهاة قدر حساء مقابل صندوق سمك.', 'Aşçılar bir sandık balığa karşılık bir kazan çorba öneriyor.'),
     ('Share the chowder with everyone', 'وزّع الحساء على الجميع', 'Çorbayı herkesle paylaş'),
     ('Sell the fish for coins', 'بِع السمك بالنقود', 'Balığı paraya çevir')),
]

CARDS5 = [
    ('g_roof_panels', {'types': ['house'], 'min': 300}, [C(-1.5), B(2.5)], [C(1.5)], None,
     ('Residents ask for solar panels on their roofs.', 'يطلب السكان ألواحاً شمسية على أسطح بيوتهم.', 'Sakinler çatılarına güneş paneli istiyor.'),
     ('Fund the panels', 'موّل الألواح', 'Panelleri finanse et'),
     ('Keep the budget', 'احتفظ بالميزانية', 'Bütçeyi koru')),
    ('g_bike_lane', {'min': 360}, [C(-1.2), B(2.2)], [C(1.4)], None,
     ('Cyclists want a safe lane through the valley.', 'يريد راكبو الدراجات مساراً آمناً عبر الوادي.', 'Bisikletliler vadiden geçen güvenli bir şerit istiyor.'),
     ('Paint the bike lane', 'ارسم مسار الدراجات', 'Bisiklet şeridini çiz'),
     ('Keep the road as it is', 'أبقِ الطريق كما هو', 'Yolu olduğu gibi bırak')),
    ('g_smoke_day', {'types': ['gasplant'], 'min': 480}, [C(-1.5), B(2.8)], [C(1.5)], None,
     ('The air smells of smoke whenever the gas plant runs.', 'تفوح رائحة دخان كلما اشتغلت محطة الغاز.', 'Gaz santrali çalıştıkça hava duman kokuyor.'),
     ('Add smoke filters', 'ركّب مرشّحات للدخان', 'Duman filtresi taktır'),
     ('Run it only at night', 'شغّلها ليلاً فقط', 'Sadece geceleri çalıştır')),
    ('g_compost', {'types': ['park'], 'min': 420}, [C(-1.0), B(2.0)], [C(1.4)], None,
     ('The gardeners would like a compost heap in the park.', 'يرغب البستانيون بكومة سماد عضوي في الحديقة.', 'Bahçıvanlar parka bir kompost yığını istiyor.'),
     ('Build the compost corner', 'ابنِ ركن السماد', 'Kompost köşesi kur'),
     ('Skip it', 'تجاوز الأمر', 'Boş ver')),
    ('g_sun_day', {'types': ['solar'], 'min': 600}, [M(35)], [B(1.5)], None,
     ('A bright, cloudless day: the panels are overflowing with power.', 'يوم مشمس صافٍ: الألواح تفيض بالطاقة.', 'Güneşli, bulutsuz bir gün: paneller enerjiyle taşıyor.'),
     ('Sell the extra power', 'بِع الطاقة الزائدة', 'Fazla enerjiyi sat'),
     ('Light the whole valley', 'أضئ الوادي كله', 'Tüm vadiyi aydınlat')),
    ('g_wind_hum', {'types': ['wind'], 'min': 660}, [C(-1.5), B(3.0)], [M(-10), B(2.2)], None,
     ('A neighbour says the wind turbine hums at night.', 'يقول جار إن توربين الرياح يطنّ ليلاً.', 'Bir komşu rüzgâr türbininin geceleri vızıldadığını söylüyor.'),
     ('Fit quiet blades', 'ركّب شفرات هادئة', 'Sessiz kanatlar taktır'),
     ('Slow it down at night', 'أبطئه ليلاً', 'Geceleri yavaşlat')),
    ('g_battery_tune', {'types': ['battery'], 'min': 720}, [M(30)], [C(1.5)], None,
     ('A tech student offers to tune the battery bank.', 'طالب تقنية يعرض ضبط بطاريات التخزين.', 'Bir teknoloji öğrencisi batarya bankasını ayarlamayı teklif ediyor.'),
     ('Let her tune it', 'دعها تضبطها', 'Ayarlamasına izin ver'),
     ('Thank her and decline', 'اشكرها وارفض', 'Teşekkür et ve reddet')),
    ('g_recycle_day', {'types': ['recycling'], 'min': 540}, [C(-1.5), B(3.0)], [C(2.0)], None,
     ('School kids invite you to a recycling day.', 'يدعوك أطفال المدرسة إلى يوم إعادة التدوير.', 'Okul çocukları seni geri dönüşüm gününe çağırıyor.'),
     ('Join and bring snacks', 'شارك وأحضر وجبات خفيفة', 'Katıl, atıştırmalık götür'),
     ('Send the mayor\'s bike instead', 'أرسل دراجة العمدة بدلاً منك', 'Başkanın bisikletini gönder')),
    ('g_dry_gardens', {'min': 540}, [C(-1.5), B(2.5)], [C(1.5)], None,
     ('The gardens look thirsty after a dry week.', 'تبدو الحدائق عطشى بعد أسبوع جاف.', 'Kurak bir haftadan sonra bahçeler susamış görünüyor.'),
     ('Water the gardens', 'اسقِ الحدائق', 'Bahçeleri sula'),
     ('Save the water', 'وفّر الماء', 'Suyu biriktir')),
    ('g_shade_trees', {'min': 780}, [C(-2.0), B(3.5)], [B(1.5)], 'g_shade_thanks',
     ('People ask for shade trees on the market square.', 'يطلب الناس أشجار ظل في ساحة السوق.', 'İnsanlar pazar meydanına gölge ağaçları istiyor.'),
     ('Plant the trees', 'ازرع الأشجار', 'Ağaçları dik'),
     ('Put up a few umbrellas', 'ضع بضع مظلات', 'Birkaç şemsiye kur')),
    ('g_shade_thanks', {'after': 'g_shade_trees', 'min': 0}, [M(30)], [C(1.5)], None,
     ('The square is cool and busy: shoppers stay longer.', 'الساحة باردة ومزدحمة: يطيل المتسوقون البقاء.', 'Meydan serin ve hareketli: alışverişçiler daha uzun kalıyor.'),
     ('Open evening stalls', 'افتح بسطات المساء', 'Akşam tezgâhları aç'),
     ('Collect the market fees', 'اجمع رسوم السوق', 'Pazar harçlarını topla')),
    ('g_fountain', {'types': ['water'], 'min': 780}, [C(-1.0), B(2.0)], [C(1.4)], None,
     ('A drinking fountain would cool down the market.', 'نافورة شرب ستخفف الحرارة في السوق.', 'İçme çeşmesi pazarı serinletirdi.'),
     ('Build the fountain', 'ابنِ النافورة', 'Çeşmeyi yaptır'),
     ('Sell bottled water', 'بِع المياه المعبأة', 'Şişe suyu sat')),
    ('g_retire_gas', {'types': ['gasplant'], 'min': 900}, [C(-2.5), B(3.5)], [C(1.7)], None,
     ('An engineer offers a plan to retire the old gas plant early.', 'تقترح مهندسة خطة لإيقاف محطة الغاز القديمة مبكراً.', 'Bir mühendis eski gaz santralini erkenden emekli etmeyi öneriyor.'),
     ('Back the plan', 'ادعم الخطة', 'Planı destekle'),
     ('Keep the plant running', 'أبقِ المحطة تعمل', 'Santral çalışmaya devam etsin')),
    ('g_farm_market', {'types': ['shop'], 'min': 720}, [M(30)], [B(1.25)], None,
     ('Farmers want a weekly green market.', 'يريد المزارعون سوقاً أخضر أسبوعياً.', 'Çiftçiler haftalık bir yeşil pazar istiyor.'),
     ('Host the market', 'استضف السوق', 'Pazarı ağırla'),
     ('Keep the square calm', 'أبقِ الساحة هادئة', 'Meydanı sakin tut')),
    ('g_seed_library', {'types': ['school'], 'min': 600}, [C(-1.2), B(2.2)], [C(1.4)], None,
     ('The school would like a seed library for the kids.', 'تريد المدرسة مكتبة بذور للأطفال.', 'Okul çocuklar için bir tohum kütüphanesi istiyor.'),
     ('Start the seed library', 'ابدأ مكتبة البذور', 'Tohum kütüphanesini kur'),
     ('Not now', 'ليس الآن', 'Şimdi değil')),
    ('g_ev_points', {'min': 840}, [C(-2.0), B(3.2)], [C(1.8)], None,
     ('Drivers ask for charging points for electric carts.', 'يطلب السائقون نقاط شحن للعربات الكهربائية.', 'Sürücüler elektrikli arabalar için şarj noktası istiyor.'),
     ('Install charging points', 'ركّب نقاط الشحن', 'Şarj noktaları kur'),
     ('Wait for next year\'s budget', 'انتظر ميزانية العام القادم', 'Gelecek yılın bütçesini bekle')),
    ('g_owl', {'types': ['park'], 'min': 840}, [B(1.6)], [C(2.0)], None,
     ('An owl has nested in the old park tree.', 'بومة بنت عشها في شجرة الحديقة القديمة.', 'Parktaki yaşlı ağaca bir baykuş yuva yaptı.'),
     ('Fence off the tree', 'أحط الشجرة بسياج', 'Ağacı çitle koru'),
     ('Sell owl postcards', 'بِع بطاقات البومة', 'Baykuş kartpostalı sat')),
    ('g_hot_roofs', {'types': ['house'], 'min': 900}, [C(-1.5), B(3.0)], [B(1.7)], None,
     ('The roofs bake in the afternoon sun.', 'تسخن الأسطح تحت شمس العصر.', 'Çatılar öğleden sonra güneşinde kavruluyor.'),
     ('Paint the roofs white', 'اصبغ الأسطح بالأبيض', 'Çatıları beyaza boyat'),
     ('Hand out sun hats', 'وزّع قبعات الشمس', 'Güneş şapkası dağıt')),
    ('g_battery_night', {'types': ['battery', 'solar'], 'min': 960}, [M(35)], [C(1.7)], None,
     ('At dusk the batteries are full: the lights could stay on all night.', 'عند الغروب تمتلئ البطاريات: يمكن إبقاء الأنوار طوال الليل.', 'Akşam olunca bataryalar dolu: ışıklar bütün gece yanabilir.'),
     ('Light up the streets', 'أضئ الشوارع', 'Sokakları aydınlat'),
     ('Save the charge', 'احتفظ بالشحنة', 'Şarjı sakla')),
]


def _effects(e):
    return [dict(x) for x in e]


def _cards(cards):
    out = []
    for cid, cond, ea, eb, follow, _t, _a, _b in cards:
        a = {'id': 'a', 'effects': _effects(ea)}
        if follow:
            a['followUp'] = follow
        out.append({'id': cid, 'cond': cond, 'choices': [a, {'id': 'b', 'effects': _effects(eb)}]})
    return out


def requests():
    return {
        '_note': ("R5 citizen request cards of cities 4 (ids h_*) and 5 (ids g_*): same schema as requests.json (see its _note), same pacing / values "
                  "block. Merge: `cards` are appended to requests.json -> cards (ids are unique across both files); the picker shows only cards "
                  "whose `cond.types` stand in the CURRENT city, so cards of city 4 need a dock / cannery / warehouse / lighthouse and are never "
                  "eligible in city 5 (and the other way round); cards without types (h_early_ship, g_bike_lane, ...) carry `city` so the picker may "
                  "filter them (new optional key; today's parser ignores it). Texts: ARB req_<id>_text|_a|_b (l10n_r5.json)."),
        'version': 1,
        'pacing': {'minSeconds': 90, 'maxSeconds': 150, 'firstAfterSeconds': 240, 'followUpDelaySeconds': 120},
        'values': {'coinMinute': 1.0, 'gem': 6.0, 'bumpPoint': 1.2, 'maxGap': 0.45},
        'cards': [dict(c, city=4) for c in _cards(CARDS4)] + [dict(c, city=5) for c in _cards(CARDS5)],
    }


def card_strings():
    out = {}
    for cards in (CARDS4, CARDS5):
        for cid, _c, _a, _b, _f, t, a, b in cards:
            for k, tr in (('text', t), ('a', a), ('b', b)):
                out['req_%s_%s' % (cid, k)] = {'en': tr[0], 'ar': tr[1], 'tr': tr[2]}
    return out


def l10n():
    s = {'_note': ("R5 strings of cities 4 and 5: key -> {en, ar, tr}. To be merged into lib/l10n/app_{en,ar,tr}.arb by the l10n step (keys "
                   "starting with `_` are not strings). ICU placeholders keep the names of the existing keys ({count}, {max}, {seconds}, {min}, "
                   "{pct}, {good}, {amount}).")}
    s.update(r5_l10n.STRINGS)
    s.update(card_strings())
    return s
