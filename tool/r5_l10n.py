"""Rework R5 strings (except the citizen cards, which live next to their numbers in r5_data.py): key -> {en, ar, tr}.
Natural wording, not word for word.  No upper-casing of Turkish text anywhere.  Placeholders: {count} {max} {seconds} {min} {pct} {good} {amount}."""

S = {}


def add(key, en, ar, tr):
    assert key not in S, key
    S[key] = {'en': en, 'ar': ar, 'tr': tr}


# ---- cities and lane buildings ------------------------------------------------------------------------------
add('stageName4', 'Harbour', 'الميناء', 'Liman')
add('stageName5', 'Green Valley', 'الوادي الأخضر', 'Yeşil Vadi')
add('stageTag4', 'Make it, store it, ship it before the tide turns.', 'أنتج وخزّن واشحن قبل أن ينقلب المدّ.', 'Üret, depola, gelgit dönmeden gönder.')
add('stageTag5', 'Power the valley without choking it.', 'شغّل الوادي دون أن تخنقه.', 'Vadiyi boğmadan aydınlat.')

add('buildingFishery', 'Fish Wharf', 'رصيف السمك', 'Balık İskelesi')
add('buildingTradehouse', 'Trading House', 'بيت التجارة', 'Ticaret Evi')
add('buildingShipyard', 'Shipyard', 'حوض السفن', 'Tersane')
add('buildingFerry', 'Ferry Terminal', 'محطة العبّارات', 'Vapur İskelesi')
add('buildingHarbour', 'Grand Harbour', 'الميناء الكبير', 'Büyük Liman')
add('buildingGreenhouse', 'Greenhouse', 'الدفيئة', 'Sera')
add('buildingEcomarket', 'Eco Market', 'السوق الأخضر', 'Eko Pazar')
add('buildingSolarfarm', 'Solar Farm', 'مزرعة الشمس', 'Güneş Çiftliği')
add('buildingTechlab', 'Tech Lab', 'مختبر التقنية', 'Teknoloji Laboratuvarı')
add('buildingEcotower', 'Eco Tower', 'البرج البيئي', 'Eko Kule')

# ---- new city building types (bld_<id>_name / _desc) -------------------------------------------------------------
add('bld_dock_name', 'Dock', 'رصيف شحن', 'Rıhtım')
add('bld_dock_desc', 'Ships load and unload here. Earns more next to a warehouse or a lighthouse; ships need a berth to take a contract.',
    'تُحمَّل السفن وتُفرَّغ هنا. يربح أكثر بجوار مستودع أو منارة، والسفينة تحتاج رصيفاً لتأخذ العقد.',
    'Gemiler burada yüklenir ve boşaltılır. Depo ya da fenerin yanında daha çok kazanır; sözleşme için gemiye iskele gerekir.')
add('bld_warehouse_name', 'Warehouse', 'مستودع', 'Depo')
add('bld_warehouse_desc', 'Stores goods until a ship comes. Works best right next to a dock. Trucks bother nearby houses.',
    'يخزّن البضائع حتى تصل السفينة. يعمل بأفضل شكل بجوار الرصيف، لكن شاحناته تزعج البيوت القريبة.',
    'Gemi gelene kadar malları saklar. İskelenin hemen yanında en iyi çalışır; kamyonlar yakın evleri rahatsız eder.')
add('bld_cannery_name', 'Cannery', 'مصنع التعليب', 'Konserve Fabrikası')
add('bld_cannery_desc', 'Turns the catch into tins of fish for the contracts. Smelly: keep it away from houses and shops.',
    'يحوّل الصيد إلى علب سمك للعقود. رائحته قوية، فأبعده عن البيوت والمتاجر.',
    'Avı sözleşmeler için konserveye çevirir. Kokar: evlerden ve dükkânlardan uzak tut.')
add('bld_lighthouse_name', 'Lighthouse', 'منارة', 'Deniz Feneri')
add('bld_lighthouse_desc', 'Guides ships through fog and keeps the coast safe. Docks nearby earn more and fog does less harm.',
    'ترشد السفن في الضباب وتحمي الساحل. الأرصفة القريبة تربح أكثر والضباب يضرّ أقل.',
    'Gemilere sisli havada yol gösterir, kıyıyı güvende tutar. Yakındaki rıhtımlar daha çok kazanır, sis daha az zarar verir.')
add('bld_terminal_name', 'Cargo Terminal', 'محطة الشحن', 'Kargo Terminali')
add('bld_terminal_desc', 'A big harbour for liners and mixed cargo. Needs a large parcel; loud, so keep houses away.',
    'ميناء كبير للسفن الضخمة والبضائع المختلطة. يحتاج قطعة كبيرة، وهو صاخب فأبعد البيوت عنه.',
    'Büyük gemiler ve karışık yükler için geniş bir liman. Büyük parsel ister; gürültülüdür, evleri uzak tut.')

add('bld_gasplant_name', 'Gas Plant', 'محطة غاز', 'Gaz Santrali')
add('bld_gasplant_desc', 'Cheap and strong power, but it adds carbon and smoke. Keep it far from houses and parks.',
    'طاقة رخيصة وقوية، لكنها تضيف كربوناً ودخاناً. أبعدها عن البيوت والحدائق.',
    'Ucuz ve güçlü enerji, ama karbon ve duman ekler. Evlerden ve parklardan uzak tut.')
add('bld_solar_name', 'Solar Field', 'حقل شمسي', 'Güneş Tarlası')
add('bld_solar_desc', 'Clean power from the sun. Weaker at night, so pair it with a battery. Neighbours like it.',
    'طاقة نظيفة من الشمس. تضعف ليلاً، فاقرنها ببطارية. الجيران يحبونها.',
    'Güneşten temiz enerji. Geceleri zayıflar, bu yüzden bir bataryayla eşle. Komşular sever.')
add('bld_wind_name', 'Wind Turbines', 'توربينات الرياح', 'Rüzgâr Türbinleri')
add('bld_wind_desc', 'Steady clean power on the ridge. A little noisy for houses next door.',
    'طاقة نظيفة ثابتة على التلّة. فيها ضجيج خفيف للبيوت المجاورة.',
    'Tepede düzenli temiz enerji. Yan evler için biraz gürültülü.')
add('bld_battery_name', 'Battery Bank', 'بنك البطاريات', 'Batarya Bankası')
add('bld_battery_desc', 'Stores sunny-day power for the night. Best beside a solar field.',
    'يخزّن طاقة النهار المشمس لليل. الأفضل بجوار حقل شمسي.',
    'Güneşli günün enerjisini geceye saklar. En iyisi güneş tarlasının yanı.')
add('bld_recycling_name', 'Recycling Centre', 'مركز إعادة التدوير', 'Geri Dönüşüm Merkezi')
add('bld_recycling_desc', 'Handles more garbage than a dump and soaks up carbon. Workshops next door get cheap material.',
    'يعالج نفايات أكثر من المكبّ ويمتصّ الكربون. الورش المجاورة تحصل على مواد رخيصة.',
    'Çöplükten daha fazla atık işler ve karbonu emer. Yandaki atölyeler ucuz malzeme bulur.')
add('bld_solarpark_name', 'Solar Park', 'متنزه الطاقة الشمسية', 'Güneş Parkı')
add('bld_solarpark_desc', 'A huge field of panels on a large parcel: the cleanest power in the valley.',
    'حقل ضخم من الألواح على قطعة كبيرة: أنظف طاقة في الوادي.',
    'Büyük bir parselde devasa panel tarlası: vadinin en temiz enerjisi.')

# ---- incidents and finales ------------------------------------------------------------------------------------
add('incident_fog', 'Fog bank', 'ضباب كثيف', 'Sis bankı')
add('incident_crane_jam', 'Crane jam', 'عطل في الرافعة', 'Vinç arızası')
add('incident_fish_spill', 'Fish spill', 'انسكاب أسماك', 'Balık dökülmesi')
add('incident_overheat', 'Overheating', 'ارتفاع حرارة', 'Aşırı ısınma')
add('incident_pump_fail', 'Pump failure', 'تعطّل المضخّة', 'Pompa arızası')
add('incident_grass_fire', 'Grass fire', 'حريق عشب', 'Ot yangını')

add('p4_finale_title', 'Fog and sea storm', 'ضباب وعاصفة بحرية', 'Sis ve deniz fırtınası')
add('p4_finale_warn', 'Thick fog and a storm are rolling in from the sea. Get the harbour ready!',
    'ضباب كثيف وعاصفة قادمان من البحر. جهّز الميناء!', 'Denizden yoğun sis ve fırtına geliyor. Limanı hazırla!')
add('p4_opt_seawall', 'Sea wall', 'جدار بحري', 'Deniz seti')
add('p4_opt_seawall_desc', 'Shields a district from the waves.', 'يحمي حيّاً من الأمواج.', 'Bir mahalleyi dalgalardan korur.')
add('p4_opt_beacons', 'Fog beacons', 'منارات الضباب', 'Sis fenerleri')
add('p4_opt_beacons_desc', 'Keeps one building working through the fog.', 'يُبقي مبنى واحداً يعمل وسط الضباب.', 'Bir binayı sis boyunca çalışır tutar.')
add('p4_opt_tugs', 'Extra tugboats', 'قاطرات إضافية', 'Ek römorkörler')
add('p4_opt_tugs_desc', 'One more crew for the whole storm.', 'فريق إضافي طوال العاصفة.', 'Fırtına boyunca bir ekip daha.')
add('p4_opt_harbourhall', 'Harbour hall', 'قاعة الميناء', 'Liman salonu')
add('p4_opt_harbourhall_desc', 'A shelter that keeps people safe.', 'مأوى يحمي الناس.', 'İnsanları güvende tutan bir sığınak.')
add('p4_star3_name', 'Clean quays', 'أرصفة نظيفة', 'Temiz rıhtımlar')
add('p4_star3_desc', 'Finish the harbour with no industrial building next to a house.', 'أنهِ الميناء دون أي مبنى صناعي بجوار بيت.',
    'Limanı, hiçbir sanayi binası bir evin yanında olmadan bitir.')

add('p5_finale_title', 'Heat wave and drought', 'موجة حرّ وجفاف', 'Sıcak hava dalgası ve kuraklık')
add('p5_finale_warn', 'A heat wave is coming and the rivers are low. Get the valley ready!',
    'موجة حرّ قادمة والأنهار منخفضة. جهّز الوادي!', 'Sıcak hava dalgası geliyor, nehirler çekildi. Vadiyi hazırla!')
add('p5_opt_shade', 'Shade sails', 'مظلات ظل', 'Gölgelikler')
add('p5_opt_shade_desc', 'Cools a district under big sails.', 'تبرّد حيّاً تحت مظلات كبيرة.', 'Bir mahalleyi büyük gölgeliklerle serinletir.')
add('p5_opt_reserve', 'Reserve power', 'طاقة احتياطية', 'Yedek enerji')
add('p5_opt_reserve_desc', 'Keeps one building running during a blackout.', 'يُبقي مبنى واحداً يعمل أثناء انقطاع الكهرباء.', 'Elektrik kesilirken bir binayı çalışır tutar.')
add('p5_opt_waterteam', 'Water team', 'فريق المياه', 'Su ekibi')
add('p5_opt_waterteam_desc', 'One more crew for the whole drought.', 'فريق إضافي طوال الجفاف.', 'Kuraklık boyunca bir ekip daha.')
add('p5_opt_coolhall', 'Cooling hall', 'قاعة تبريد', 'Serinleme salonu')
add('p5_opt_coolhall_desc', 'A cool place that keeps people safe.', 'مكان بارد يحمي الناس.', 'İnsanları güvende tutan serin bir yer.')
add('p5_star3_name', 'Gas-free valley', 'وادٍ بلا غاز', 'Gazsız vadi')
add('p5_star3_desc', 'Finish the valley with no gas plant left standing.', 'أنهِ الوادي دون أن تبقى أي محطة غاز.', 'Vadiyi, tek bir gaz santrali kalmadan bitir.')

# ---- twist UI: contracts (city 4) ---------------------------------------------------------------------------------
add('good_fish', 'Tinned fish', 'سمك معلّب', 'Konserve balık')
add('good_tools', 'Tools', 'أدوات', 'Aletler')
add('good_any', 'Mixed cargo', 'بضائع مختلطة', 'Karışık yük')
add('contract_title', 'Trade contracts', 'عقود التجارة', 'Ticaret sözleşmeleri')
add('contract_offer', 'A ship wants {amount} x {good} before it sails.', 'سفينة تريد {amount} × {good} قبل أن تبحر.', 'Bir gemi yola çıkmadan önce {amount} adet {good} istiyor.')
add('contract_accept', 'Accept contract', 'اقبل العقد', 'Sözleşmeyi kabul et')
add('contract_skip', 'Not this time', 'ليس هذه المرة', 'Bu sefer olmaz')
add('contract_progress', '{amount} of {max} loaded', 'تم تحميل {amount} من {max}', '{amount} / {max} yüklendi')
add('contract_done', 'Delivered on time!', 'سُلِّمت في الوقت المحدد!', 'Zamanında teslim edildi!')
add('contract_late', 'Late: the reward is halved.', 'تأخّر التسليم: المكافأة النصف.', 'Geç kaldı: ödül yarıya indi.')
add('contract_full', 'Warehouse full', 'المستودع ممتلئ', 'Depo dolu')
add('contract_fish_small_name', 'Small fish order', 'طلب سمك صغير', 'Küçük balık siparişi')
add('contract_fish_big_name', 'Big fish order', 'طلب سمك كبير', 'Büyük balık siparişi')
add('contract_tools_small_name', 'Small tool order', 'طلب أدوات صغير', 'Küçük alet siparişi')
add('contract_tools_big_name', 'Big tool order', 'طلب أدوات كبير', 'Büyük alet siparişi')
add('contract_mixed_liner_name', 'Liner cargo', 'شحنة السفينة الكبيرة', 'Yolcu gemisi yükü')
add('quest_contractsDone', 'Deliver {count} trade contracts', 'سلّم {count} عقود تجارية', '{count} ticaret sözleşmesi teslim et')

# ---- twist UI: carbon (city 5) ---------------------------------------------------------------------------------
add('carbon_title', 'Carbon budget', 'ميزانية الكربون', 'Karbon bütçesi')
add('carbon_meter', 'Carbon {pct}%', 'الكربون {pct}%', 'Karbon %{pct}')
add('carbon_smog', 'Smog is cutting your income and mood.', 'الضباب الدخاني يقلّل دخلك ومزاج الناس.', 'Smog gelirini ve halkın keyfini düşürüyor.')
add('carbon_clean', 'Clean air: bonus income and a happier town.', 'هواء نظيف: دخل إضافي وبلدة أسعد.', 'Temiz hava: ek gelir ve daha mutlu bir kasaba.')
add('carbon_tip', 'Gas plants emit carbon. Parks, recycling and solar park take it back.', 'محطات الغاز تنفث الكربون، والحدائق وإعادة التدوير والطاقة الشمسية تعيده.',
    'Gaz santralleri karbon salar; parklar, geri dönüşüm ve güneş parkı onu geri alır.')
add('carbon_power_share', 'Clean power {pct}%', 'الطاقة النظيفة {pct}%', 'Temiz enerji %{pct}')
add('quest_carbonBelow', 'Keep carbon under {max}% for {seconds} s', 'أبقِ الكربون تحت {max}% لمدة {seconds} ث', 'Karbonu {seconds} sn boyunca %{max} altında tut')
add('quest_cleanPowerShare', 'Get {min}% of your power from clean sources', 'احصل على {min}% من طاقتك من مصادر نظيفة', 'Enerjinin %{min} kadarını temiz kaynaklardan al')

STRINGS = S
