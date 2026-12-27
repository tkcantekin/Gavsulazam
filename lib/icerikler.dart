class IcerikModel {
  final String id;
  final String baslik;
  final String arapca;
  final String okunusu;
  final String meal;

  const IcerikModel({
    required this.id,
    required this.baslik,
    this.arapca = '',
    this.okunusu = '',
    this.meal = '',
  });
}

const sampleDuas = [
  IcerikModel(
    id: 'dua_keep_ezan',
    baslik: 'Ezan Duâsı',
    okunusu:
        "Allâhümme rabbe hâzihi'd-da'veti't-tâmmeti ve's-salâti'l-kâimeh. Âti Muhammedeni'l-vesîlete ve'l-fadîlete ve'd-derecete'r-refîah. Veb'ashü mekâmen mahmûdeni'l-lezî ve'adteh. İnneke lâ tuhlifü'l-mîâd. Radîtü billâhi rabben, ve bi’l-İslâmi dînen, ve bi-Muhammedin (sallallâhu aleyhi ve sellem) nebiyyen ve resûlâ.",
  ),
  IcerikModel(
    id: 'dua_keep_nefis',
    baslik: 'Nefisle Baş Başa Bırakmama Duâsı',
    arapca: 'اللَّهُمَّ لَا تَكِلْنَا إِلَى أَنْفُسِنَا طَرْفَةَ عَيْنٍ أَبَدًا',
    okunusu: 'Allâhümme lâ tekilnâ ilâ enfüsinâ tarfete aynin ebedâ.',
    meal:
        '"Allah\'ım! Bizi göz açıp kapayıncaya kadar bile (asla) nefislerimizle baş başa bırakma."',
  ),
  IcerikModel(
    id: 'dua_keep_yusuf',
    baslik: 'Hz. Yusuf (a.s.) Duâsı',
    okunusu:
        'Vemâ uberri-u nefsî(c) inne-nnefse leemmâratun bi-ssû-i illâ mâ rahime rabbî(c) inne rabbî ġafûrun rahîm(un)',
    meal:
        '“Ben nefsimi temize çıkarmam, çünkü Rabbimin merhamet ettiği hariç, nefis aşırı derecede kötülüğü emreder. Şüphesiz Rabbim çok bağışlayandır, çok merhamet edendir” dedi.',
  ),
  IcerikModel(
    id: 'dua_keep_munciye',
    baslik: 'Salât-ı Münciye',
    okunusu:
        "Allâhümme salli alâ seyyidinâ Muhammedin ve alâ âli seyyidinâ Muhammed. Salâten tüncînâ bihâ min cemî'il-ehvâli ve'l-âfât. Ve takdî lenâ bihâ cemî'a'l-hâcât. Ve tütahhirunâ bihâ min cemî'is-seyyiât. Ve terfeunâ bihâ indeke a'le'd-derecât. Ve tübelliğunâ bihâ aksa'l-ğâyât. Min cemî'il-hayrâti fi'l-hayâti ve ba'de'l-memât.",
    meal:
        "Allah'ım! Efendimiz Muhammed'e ve âline öyle bir salât eyle ki, onunla bizi bütün korku ve âfetlerden kurtar, bütün ihtiyaçlarımızı gider, bütün günahlardan temizle, katındaki derecelerin en yükseğine çıkar ve hayatta ve ölümden sonra bütün hayırların nihâyetine ulaştır.",
  ),
  IcerikModel(
    id: 'dua_keep_borc',
    baslik: 'Borç ve Hayırlı Kapılar Duâsı',
    okunusu:
        'Rabbeneftah beynenâ vebeyne kavminâ bilhakki ve ente hayrul-fâtihîn.',
    meal:
        '"…Rabbimiz! Bizimle kavmimiz arasında adâletle hükmet! Sen hükmedenlerin en hayırlısısın."\n"Ey kapıları açan Allah’ım! Bize en hayırlı kapıyı aç!"',
  ),
  IcerikModel(
    id: 'dua_keep_yunus',
    baslik: 'Hz. Yunus (a.s.) Duâsı',
    okunusu: 'La ilahe illa ente Sübhaneke İnni küntü minezzalimin!',
    meal:
        'Senden başka ilah yoktur. Eksikliklerden uzak ve yücesin. Ben zalimlerden oldum!',
  ),
  IcerikModel(
    id: 'dua_keep_veccehtu',
    baslik: 'Veccehtu Duâsı',
    okunusu:
        'Veccehtu veccehî ilellazî fataras-semâvâti vel-arz hanîfen ve mâ ene minel-müşrikîn.',
    meal:
        '"Doğrusu ben yüzümü, gökleri ve yeri yaratana, doğruya yönelerek çevirdim, ben ortak koşanlardan değilim."',
  ),
  IcerikModel(
    id: 'dua_keep_ismi_azam',
    baslik: 'İsmi Azam Duası',
    okunusu:
        'Allâhümme innî es’elüke bi-ennî eşhedü enneke: Ente’llâhu lâilâhe illâ entel-ehadü’s-samed ellezî lem-yelid velem-yûled velem-yekun lehû küfüven ehad.',
    meal:
        'Allâh’ım! Şahâdet ettiğim şu hususlar sebebiyle Senden talep ediyorum: Sen, kendisinden başka ilâh olmayan Allâh’sın, birsin, samedsin (hiçbir şeye ihtiyacın yok, her şey sana muhtaç) doğurmadın, doğmadın, bir eşin ve benzerin yoktur.\n\nBunun üzerine Efendimiz (s.a.v.) buyurdular ki: "Nefsimi kudret elinde tutan Zât’a yemin olsun ki bu kimse Allâh’tan İsm-i A‘zam’ı adına talepte bulundu. Şunu bilin ki, kim İsm-i A‘zam ile duâ ederse Allâh ona icâbet eder, kim onunla talepte bulunursa (Allâh ona dilediğini mutlaka) verir."',
  ),
  IcerikModel(
    id: 'dua_keep_iki_secde',
    baslik: 'İki Secde Arası Duâsı',
    okunusu:
        'Rabbiğfir lî, Rabbiğfir li, Allahümmeğfir lî, verhamnî, vehdinî, vecburnî, ve âfinî, verzuknî, vesturni, verfa‘nî, ya ilahel alemin.',
    meal:
        '"Rabbim beni bağışla, Rabbim beni bağışla. Allah\'ım beni bağışla, bana merhamet et, beni doğru yola ilet, eksiklerimi tamamla (kırıklarımı onar), bana afiyet ver, beni rızıklandır, (ayıplarımı ve günahlarımı) ört ve derecemi yükselt, ey âlemlerin ilahı!"',
  ),
  IcerikModel(
    id: 'dua_keep_iman_nikah',
    baslik: 'İman ve Nikah Tazeleme Duâsı',
    okunusu:
        'Âmentü billah ve bi-mâ câe min indillah, alâ murâdillah, ve âmentü bi-Resûlillah ve bi-mâ câe min indi Resûlillah alâ murâd-i Resûlillah, âmentü billâhi ve Melâiketihi ve kütübihi ve Rüsülihi velyevmil-âhiri ve bilkaderi hayrihi ve şerrihi minallâhi teâlâ vel-ba’sü ba’delmevti hakkun eşhedü en lâ ilâhe illallah ve eşhedü enne Muhammeden abdühü ve resûlüh.\n\nAllahümme inni üridü en üceddidel-îmâne ven-nikâha tecdiden bi-kavli lâ-ilâhe illâllah Muhammedü’r-resûlûllah.',
  ),
  IcerikModel(
    id: 'dua_keep_rahmet_1',
    baslik: 'Rahmet Duâsı (Âl-i İmrân 26)',
    okunusu:
        "Allahümme Malikel’mülki tu’til’mülke men teşau ve tenziul’mülke mimmen teşaü ve tüizzü men teşaü ve tüzilu men teşau bi’yedikel’hayru, inneke ala külli şey’in kadir. Rahmened’dünya vel’ahireti tugdiha men teşau ve'temneuhe men teşeu irhamnî rahmeten tuğninî biha an rahmeti men sivak.",
    meal:
        '"Ey mülkün mâliki olan Allahım! Sen mülkü dilediğine verirsin, mülkü dilediğinden çeker alırsın. Dilediğini azîz kılarsın, dilediğini zelîl kılarsın. Hayır senin elindedir. Muhakkak sen her şeye kadirsin."\n\n"Ey dünyâ ve âhiretin Rahmanı! Sen onları dilediğine verirsin, dilediğine vermezsin. Beni, senden başkasının acımasından müstağnî kılacak bir rahmet ile bana rahmet eyle."\n(Al-i İmran sûresi-26 / Heysemi X 186)',
  ),
  IcerikModel(
    id: 'dua_keep_rahmet_2',
    baslik: 'Rahmet Duâsı (Müslim)',
    okunusu:
        "Allahümme e’ûzü bi rızâke min sehatike ve bi muâfâtike min ‘ukûbetike ve e’ûzü bike minke lâ uhsi senâen ‘aleyke ente kema esneyte ‘ala nefsike.",
    meal:
        '"Allah\'ım! Öfkenden rızana; cezandan affına sığınırım. Senden yine sana sığınırım. Sana övgüyü saymakla bitiremem. Sen kendini nasıl övdüysen öylesin."\n(Müslim, Salât 222)',
  ),
  IcerikModel(
    id: 'dua_keep_eyup',
    baslik: 'Hz. Eyüp (a.s.) Duâsı',
    okunusu: 'Rabbi innî messeniyedurru ve Ente Erhamurrâhimîn.',
    meal:
        '"Bana zarar dokundu, Ey Rabbim sen en merhametli ve en şefkatlisin."',
  ),
  IcerikModel(
    id: 'dua_keep_hern',
    baslik: 'Her Namaz Sonrası (HerN)',
    okunusu: 'Allahümme einnî ala zikrike ve şükrike ve hüsni ibadetik.',
    meal:
        '"Allah’ım! Seni zikretmek, nimetlerine şükretmek ve sana en güzel biçimde ibadet etmek konusunda bana yardım et."',
  ),
  IcerikModel(
    id: 'dua_keep_tevbe',
    baslik: 'Tevbe Duâsı',
    okunusu:
        "Yâ evvele'l-evvelîn yâ âhire'l-âhirîn\nSalli 'ale'l-Mustafâ ve seyyidi'l-mürselîn\nVa'fu 'annâ yevme'd-dîn vağfir lenâ ecma'în\nYâ Rahmânu yâ Rahîm yâ Latîfu yâ Kerîm\nİhdine'n-nehce'l-kavîm ve's-sırâta'l-müstakîm\nVağfirlenâ yâ Mevlâ Ente'l-Cevâdu'l-Kerîm\nNes'eluke'r-rıdvân ve'l-cennete ve'n-na'îm",
  ),
  IcerikModel(
    id: 'dua_keep_kuran_baslamadan',
    baslik: "Kur'an-ı Kerim'e Başlamadan Önce",
    okunusu:
        "Allahümme bil hakkı enzeltehü ve bil hakkı nezel. Allahümme azzim ragbetî fîhi vec’alhu nûran libasarî. Ve şifâen lisadrî. Allahümme zeyyin bihî lisânî ve cemmil bihî vechî ve kavvî bihî cesedî. Verzuknî tilâvetehu ala tâatike ânâel leyli ve etrafen nehâr. Vehşurnî mean nebiyyi Muhammedin sallallahu teala aleyhi ve selleme ve âlihil ahyâr.",
    meal:
        "\"Allah'ım, inzal ve nazil kıldığın Kur'an hakkı için, Allah’ım! Kur'an'a karşı rağbetimi arttır, gözlerime Kur'an'ı ışık yap, göğsüme Kur'an'ı şifa yap. Allah'ım, Kur'an'la dilimi zinetlendir, yüzümü güzelleştir ve vücudumu da Kur'an'la kuvvetleştir. Okumasını emrin üzerine rızıklandır, gece ve gündüz Kur'an okumamı nasip et ve beni Resulü Ekrem ile ve onun en seçkin âl ve ashabıyla birleştir.\"",
  ),
  IcerikModel(
    id: 'dua_keep_hayir_ser',
    baslik: 'Hayır ve Şer Duâsı',
    okunusu:
        'Allahümme inni es’elüke minelhayri küllihi âcilihi ve âcilihi mâ alimtü minhü ve mâ lem a’lem ve eûzü bike min şerri küllihi âcilihi mâ alimtü minhü ve mâ lem a’lem.',
    meal:
        'Allâh’ım! Ben hayrın her çeşidini; âcil olanını ve geç olanını, bildiğim ve bilmediğim her türlü iyiliği Sen’den istiyorum. Her türlü şerden; âcil olanından ve geç olanından, bildiğim ve bilmediğim bütün kötülüklerden de Sana sığınıyorum.',
  ),
  IcerikModel(
    id: 'dua_keep_hak_batil',
    baslik: 'Hak ve Batıl Duâsı',
    okunusu:
        "Allâhümme erne'l-hakka hakkan verzukne'l-ittibâ'a ileyh. Ve erine'l-bâtile bâtilen verzukne'l-ictinâbe 'anh.",
    meal:
        "Ey benim Allah'ım, bize hakkı hak olarak göster ve bizi hakka tâbi kıl; bâtılı bâtıl olarak göster ve ondan ictinab ettir, uzaklaştır.",
  ),
  IcerikModel(
    id: 'dua_keep_araba',
    baslik: 'Araba Sürmeden Önce (Yolculuk Duâsı)',
    okunusu:
        'Sübhânellezî sehhara lenâ hâzâ ve mâ künnâ lehû mukrinîn ve innâ ilâ Rabbinâ le münkalibûn.',
    meal:
        '"Bunu bizim hizmetimize veren Allah\'ı tesbih (ve tenzih) ederiz. O\'nun izni olmasaydı biz buna güç yetiremezdik. Şüphesiz biz Rabbimize döneceğiz."',
  ),
  IcerikModel(
    id: 'dua_keep_unutkanlik',
    baslik: 'Unutkanlık ve Gönül Mutmainliği',
    okunusu:
        "Allâhümme'c'al nefsî mutmainneten tü'minü bi-likâike ve tektau bi-'atâike ve terdâ bi-kazâike.",
  ),
  IcerikModel(
    id: 'dua_keep_tesbihat',
    baslik: 'Tesbihat Duâsı',
    okunusu:
        "Allâhumme salli salâten kâmileten ve sellim selâmen tâmmen alâ Seyyidinâ Muhammedinillezî tenhallü bihil ukadü ve tenfericu bihil-kürebü ve tukdâ bihil-havâicu ve tünâlü bihir-reğâibü ve hüsnül-havâtimi ve yustaskal ğamâmu bivechihil Kerîm ve alâ âlihî ve sahbihi fî külli lemhatin ve nefesin bi adedi külli maʼlûmin lek. Sübhânallâhi ve bi-hamdihî, Sübhânallâhi'l-Azîm adede halkıhî ve rıdâ nefsihî ve zînete arşihî ve midâde kelimâtihî ve müntehâ'l-ilmi ve minneti ve rahmeti mil'es-semâi vel-ardı ve mâ beynehumâ Ve hüves-semîu'l-alîm ilâ yevmi'l-haşri ve'l-karâr.\n\nYa Faal, Ya Mani, Ya Nafi, Ya Dafi, Ya Selam, Ya Gaffar, Ya Settar, Ya Rakib, Ya Mücib, Ya Hafız, Ya Vekil, Ya Hafid, Ya Seri, Ya Şedid, Ya Münzil, Ya Müntekim, Ya Cebbar, Ya Gabid, Ya Gahhar, Ya Darr, Ya Mümit, Ya Evvel, Ya Ahir, Ya Zahir, Ya Batin, Ya Latif, Ya Aziz, Ya Vedud, Ya Basit, Ya Fettah, Yâ Zel-Celâli ve'l-İkrâm (c.c.)\n\nHasbünallahü veni’mel vekil. Niğ’mel Mevla ve niğ’mel nasir gufraneke Rabbena ve ileykel masir, La Havle ve La Kuvvete illa billahil aliyil Azim ve selamün alel mürselin vel hamdülillahi Rabbil Alemin.",
  ),
  IcerikModel(
    id: 'dua_keep_selam_once',
    baslik: 'Namazda Selamdan Önce',
    okunusu:
        "Allahümme la tuhricna mineddünya, illa mea'ş-şehadeti vel-iman.",
    meal: "Allah'ım! Bizi dünyadan ancak kelime-i şehadet ve imanla çıkar.",
  ),
  IcerikModel(
    id: 'dua_keep_musa',
    baslik: 'Hz. Musa (a.s.) Duâsı',
    okunusu:
        'Rabbişrahli sadri ve yessirli emri. Vahlul ukdeten min lisani yefkahu kavli.',
    meal:
        '"Rabbim, benim göğsümü aç. İşimi kolaylaştır. Dilimden düğümü çöz ki söyleyeceklerimi kavrasınlar."',
  ),
  IcerikModel(
    id: 'dua_keep_sema_kapilari',
    baslik: 'Semanın Kapılarını Açan Duâ',
    okunusu:
        'Allahu ekber kebîrâ, velhamdülillâhi kesîrâ ve sübhânallâhi bukraten ve asîlâ.',
    meal:
        '(Allah en büyüktür, hem de pek büyük! Allah’a çok hamd olsun. Sabah akşam Allah’ı tesbih ederim.)',
  ),
  IcerikModel(
    id: 'dua_keep_koruma_kalkani',
    baslik: 'Koruma Kalkanı Duâsı',
    okunusu:
        'Allahümme innâ nec‘alüke fî nühûrihim ve ne‘ûzü bike min şürûrihim.',
    meal:
        'Allahım! Senin korumanı onlara karşı siper ediniyoruz. Onların şerlerinden sana sığınıyoruz.',
  ),
  IcerikModel(
    id: 'dua_keep_istikamet',
    baslik: 'İstikamet Duâsı',
    okunusu:
        "Rabbi e'innî ve lâ tuin aleyye, ve'nsurnî ve lâ tensur aleyye, ve'mkur lî ve lâ temkur aleyye, vehdinî ve yessir hudâ ileyye, ve'nsurnî alâ men beğâ aleyye.",
    meal:
        '(Rabbim! Bana yardım et ve aleyhimde (düşmanıma) yardım etme. Yardımını benden esirgeme ve aleyhimde (düşmanımı) destekleme. Düşmanımı cezalandır, beni cezalandırma. Beni hayırlı işlere yönelt ve hayır yolunda ilerlemeyi bana kolaylaştır. Zulüm ve haksızlık edene karşı bana yardım et.)',
  ),
  IcerikModel(
    id: 'dua_keep_sehidallahu',
    baslik: 'Şehidallahu Duâsı (Âl-i İmrân 18-19)',
    okunusu:
        'Bismillahirrahmanirrahim\n18- Şehidallâhu ennehû lâ ilâhe illâ huve, vel melâiketu ve ulûl ilmi kâimen bil kıst(kıstı), lâ ilâhe illâ huvel azîzul hakîm(hakîmu).\n19- İnned dîne indâllâhil islâm(islâmu), ve mâhtelefellezîne ûtûl kitâbe illâ min ba’di mâ câehumul ilmu bagyen beynehum, ve men yekfur bi âyâtillâhi fe innallâhe serîul hısâb(hısâbı).',
    meal: 'Ali İmran Suresi 18-19. Ayetler',
  ),
  IcerikModel(
    id: 'dua_keep_tevbe_128_129',
    baslik: 'Tevbe Sûresi 128-129. Ayetler',
    arapca:
        'لَقَدْ جَٓاءَكُمْ رَسُولٌ مِنْ اَنْفُسِكُمْ عَز۪يزٌ عَلَيْهِ مَا عَنِتُّمْ حَر۪يصٌ عَلَيْكُمْ بِالْمُؤْمِن۪ينَ رَؤُ۫فٌ رَح۪يمٌ ۝ فَاِنْ تَوَلَّوْا فَقُلْ حَسْبِىَ اللّٰهُ لَٓا اِلٰهَ اِلَّا هُوَۜ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظ۪يمُ',
    okunusu:
        'Tevbe 128: Lekad câekum resûlun min enfusikum azîz(azîzun), aleyhi mâ anittum harîsun aleykum bil mu’minîne raûfun rahîm(rahîmun).\n\nTevbe 129: Fe in tevellev fe kul hasbiyallâh (hasbiyallâhu), lâ ilâhe illâ hûve, aleyhi tevekkeltu ve huve rabbul arşil azîm (azîmi).',
    meal:
        'Tevbe 128: Andolsun ki; size, sizin içinizden azîz bir Resûl geldi. Sizin üzüldüğünüz şey, O’na ağır gelir (O’nu üzer). Size çok düşkün, mü’minlere şefkatli ve merhametlidir.\n\nTevbe 129: Eğer onlar yüz çevirirlerse de ki “Allah bana yeter. O’ndan başka ilah yoktur. Ben O’na tevekkül ettim ve O büyük arşın Rabbidir.”',
  ),
  IcerikModel(
    id: 'dua_keep_insirah',
    baslik: 'İnşirah Sûresi',
    arapca:
        'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ\nاَلَمْ نَشْرَحْ لَكَ صَدْرَكَ ﴿١﴾ وَوَضَعْنَا عَنْكَ وِزْرَكَ ﴿٢﴾ الَّذ۪ٓي اَنْقَضَ ظَهْرَكَ ﴿٣﴾ وَرَفَعْنَا لَكَ ذِكْرَكَ ﴿٤﴾ فَاِنَّ مَعَ الْعُسْرِ يُسْراً ﴿٥﴾ اِنَّ مَعَ الْعُسْرِ يُسْراً ﴿٦﴾ فَاِذَا فَرَغْتَ فَانْصَبْ ﴿٧﴾ وَاِلٰى رَبِّكَ فَارْغَبْ ﴿٨﴾',
    okunusu:
        "Bismillahirrahmanirrahim\n1. Elem neşrah leke sadrak\n2. Ve vada'na 'anke vizrak\n3. Ellezi enkada zahrak\n4. Ve refa'na leke zikrak\n5. Feinne me'al'usri yüsran\n6. İnne me'al'usri yüsra(n)\n7. Feiza ferağte fensab\n8. Ve ila rabbike ferğab",
    meal:
        '1. (Ey Muhammed!) Senin göğsünü açıp genişletmedik mi?\n2. Belini büken yükünü üzerinden kaldırmadık mı?\n3. Ki o yük, senin sırtını bükmüştü.\n4. Senin şânını yükseltmedik mi?\n5. Şüphesiz güçlükle beraber bir kolaylık vardır.\n6. Gerçekten, güçlükle beraber bir kolaylık vardır.\n7. Öyleyse, bir işi bitirince diğerine koyul.\n8. Ancak Rabbine yönel ve yalvar.',
  ),
  IcerikModel(
    id: 'dua_keep_amenerrasulu',
    baslik: 'Âmenerresûlü (Bakara 285-286)',
    arapca:
        'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ\nاٰمَنَ الرَّسُولُ بِمَٓا اُنْزِلَ اِلَيْهِ مِنْ رَبِّه۪ وَالْمُؤْمِنُونَۜ كُلٌّ اٰمَنَ بِاللّٰهِ وَمَلٰٓئِكَتِه۪ وَكُتُبِه۪ وَرُسُلِه۪ۜ لَا نُفَرِّقُ بَيْنَ اَحَدٍ مِنْ رُسُلِه۪۠ وَقَالُوا سَمِعْنَا وَاَطَعْنَا غُفْرَانَكَ رَبَّنَا وَاِلَيْكَ الْمَص۪يرُ ﴿٢٨٥﴾ لَا يُكَلِّفُ اللّٰهُ نَفْساً اِلَّا وُسْعَهَاۜ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْۜ رَبَّنَا لَا تُؤَاخِذْنَٓا اِنْ نَس۪ينَٓا اَوْ اَخْطَاْنَاۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَٓا اِصْراً كَمَا حَمَلْتَهُ عَلَى الَّذ۪ينَ مِنْ قَبْلِنَاۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِه۪ۚ وَاعْفُ عَنَّا۠ وَاغْفِرْ لَنَا۠ وَارْحَمْنَٓا۠ اَنْتَ مَوْلٰينَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِر۪ينَ ﴿٢٨٦﴾',
    okunusu:
        "Âmene-rrasûlu bimâ unzile ileyhi min rabbihi velmuminûn kullun âmene bi(A)llâhi ve melâ-iketihi ve kutubihi ve rusulihi lâ nuferriku beyne ehadin min rusulih ve kâlû semi'nâ ve ata'nâ ġufrâneke rabbenâ ve-ileyke-lmasîr. Lâ yukellifu(A)llâhu nefsen illâ vus'ahâ lehâ mâ kesebet ve'aleyhâ me-ktesebet rabbenâ lâ tu-âhiżnâ in nesînâ ev ahtanâ rabbenâ velâ tahmil 'aleynâ isran kemâ hameltehu 'ale-lleżîne min kablinâ(c) rabbenâ velâ tuhammilnâ mâ lâ tâkate lenâ bih(i) va'fu 'annâ vaġfir lenâ verhamnâ ente mevlânâ fensurnâ 'ale-lkavmi-lkâfirîn.",
    meal:
        'Resul, Rabbinden kendisine indirilene inanmıştır; müminler de. Hepsi; Allah\'a, onun meleklerine, kitaplarına, resullerine inanmışlardır. Allah\'ın resullerinden hiçbirini ötekinden ayırmayız. Şöyle demişlerdi: "Dinledik, boyun eğdik. Affet bizi, ey Rabbimiz. Dönüş yalnız sanadır." Allah hiçbir benliğe, yaratılış kapasitesinin üstünde bir yük yüklemez. Her benliğin yaptığı iyilik kendi lehine, işlediği kötülük kendi aleyhinedir. "Ey Rabbimiz! Unutur yahut hata edersek bizi hesaba çekme. Ey Rabbimiz! Bize, bizden öncekilere yüklediğin gibi ağır yük yükleme. Ey Rabbimiz! Bize, güç yetiremeyeceğimiz şeyleri de yükleme. Affet bizi, bağışla bizi, acı bize. Sen bizim Mevlâ\'mızsın. Gerçeği örten nankörler topluluğuna karşı yardım et bize!"',
  ),
  IcerikModel(
    id: 'dua_1',
    baslik: 'Rabbenâ Duâsı',
    arapca:
        'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    meal:
        'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
  ),
  IcerikModel(
    id: 'dua_2',
    baslik: 'İnşirâh / Kolaylık Duâsı',
    arapca: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    meal: 'Rabbim! Göğsümü genişlet ve işimi bana kolaylaştır.',
  ),
  IcerikModel(
    id: 'dua_3',
    baslik: 'Hidayet ve Takvâ Duâsı',
    arapca: 'اَللّٰهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
    meal:
        'Allah’ım! Senden hidayet, takvâ, iffet ve gönül zenginliği isterim.',
  ),
];

const sampleZikirs = [
  IcerikModel(
    id: 'zikir_keep_11x',
    baslik: '11x Hamd ve Şükür',
    okunusu: 'Elhamdülillah ve şükrülillah ve ala niâmillah',
  ),
  IcerikModel(
    id: 'zikir_keep_gece',
    baslik: 'Gece Uyandığında Okunacak Zikir',
    okunusu:
        "La ilahe illallah vahdehu la şerike leh, lehü'l-mülk ve lehü'l-hamd ve hüve ala külli şey'in Kadir; Sübhanallah velhamdülillah ve la ilahe illallah vallahu ekber ve la havle ve la kuvvete illa billah, Allahumme'ğfir lî",
  ),
  IcerikModel(
    id: 'zikir_keep_100x',
    baslik: '100x İstiğfar Zikri',
    okunusu: 'Rabbiğfir lî ve tüb aleyye inneke ente’t-tevvâbü’r-rahîm',
    meal:
        'Allahım! Beni bağışla ve tövbemi kabul eyle. Çünkü sen tövbeleri çok kabul eden ve çok merhamet edensin.',
  ),
  IcerikModel(
    id: 'zikir_keep_7x_sureler',
    baslik: '7x Sureler ve Zikir',
    okunusu:
        'Fatiha\nAyetel kürsi\nİhlas\nFelak-Nas\nNasr (İzâ câe)\nKafirun\nKureyş\nKevser\nRabbena Atina / Rabbena firli\nTebbet suresi\nİnşirah\nSubhanallah velhamdülillah vela ilâhe illallah vela havle vela kuvvete illa billahil aliyyül azim la ilahe illallâhü vahdehü la şerikeleh lehül mülk ve lehül hamd ve hüve ala külli şeyin Kadir.',
  ),
  IcerikModel(
    id: 'zikir_keep_evden_cikarken',
    baslik: 'Evden Çıkarken',
    okunusu:
        '"Bismillâh ve billah ve tevekkeltü alâllâh"\nBismillahi tevekkeltü alallah vela havle vela kuvvete illa billah',
    meal:
        '(Allah\'ın adıyla başlarım, Allah\'a tevekkül ettim, Güç ve kuvvet ancak Allah iledir) derse kendisine; "bu sana yeter, korundun ve doğru yolu buldun" denir ve şeytan ondan uzaklaşır.',
  ),
  IcerikModel(
    id: 'zikir_keep_10x_tesbih',
    baslik: '10x Tesbih ve Havkale',
    okunusu:
        'Sûbhânallâhi vel-hamdü lillâhi ve lâ ilâhe illallâhû vallâhu ekber ve lâ havle ve lâ kuvvete illâ billâhil-aliyyil-azim.',
  ),
  IcerikModel(
    id: 'zikir_keep_3x_geylani',
    baslik: '3x Abdülkadir Geylani (k.s.) Korunma Duâsı',
    okunusu:
        'Allahümme Sahhan Sahhan Sahhan Vehhan Behhan. Ha Mim La yünsarune ve cealna min beyni eydiyhim sedden ve min halfihim sedden fe ağşeynahüm fehüm la yubsirun. Kaf ha ya ayn sad ha mim ayn sin kaaf. La yüsaddaune anha vela yünzifun. Ya Rabbi Ya Rabbi Ya Rabbi Ve la havle ve la kuvvete illa billahil aliyyil azim.',
    meal:
        'Abdülkadir Geylani (K.S)\'nin korunma duasıdır; kendileri sabah ve akşam üçer kere okurlarmış. Ve buyuruyorlar ki bu şekilde okuyana hiçbir şey zarar vermez.',
  ),
  IcerikModel(
    id: 'zikir_keep_3x_sifa',
    baslik: '3x Şifa ve Korunma Zikri',
    okunusu:
        'Bismillâhişşâfî hu Allah\nBismillâhi kâfî hu Allah\nBismillâhi muâfi hu Allah\nBismillâhillezî lâ yedurru measmihî şey’ün fil erdı ve lâ fissemâi vehüvessemîul aliym. Hêzâ min ındillâh',
    meal:
        'Şifa veren Allah’ın ismi ile başlarım, kâfi olan Allah’ın ismi şerifi ile başlarım. Afiyet veren Allah’ın ismi ile başlarım. Ol bir Hz. Allah’ın ismi ile başlarım ki, onun ismi ile beraber semavaat ve arzdaki hiçbir şey zarar veremez! O Hz. Allah işitici ve bilicidir; şu taam Allah’ın ındindendir. Rahman ve rahım olan Allah’ın ismi ile başlarım.',
  ),
  IcerikModel(
    id: 'zikir_keep_7x_hasbiyallah',
    baslik: '7x Hasbiyallâhu',
    okunusu:
        "Hasbiyallahu la ilahe illa hû, aleyhi tevekkeltü ve hüve rabbü'l-arşi'l-azim",
    meal:
        'Allah bana yeter, ondan başka ilah yoktur, ona dayandım ve o yüce arşın rabbidir. Allah ona sıkıntı veren dünya ve ahiret işlerini hall-ü âsân eyler.',
  ),
  IcerikModel(
    id: 'zikir_keep_10x_havkale',
    baslik: '10x Havkale',
    okunusu: 'VeLâ Havle ve Lâ Kuvvete İllâ Billâhil Aliyyil Azîm.',
    meal:
        '"Güç ve kuvvet, sadece Yüce ve Büyük olan Allah Teâlâ’nın yardımıyladır."',
  ),
  IcerikModel(
    id: 'zikir_keep_hern',
    baslik: 'Her Namaz Sonrası (HerN)',
    okunusu: 'Allahümme einnî ala zikrike ve şükrike ve hüsni ibadetik.',
    meal:
        '"Allah’ım! Seni zikretmek, nimetlerine şükretmek ve sana en güzel biçimde ibadet etmek konusunda bana yardım et."',
  ),
  IcerikModel(
    id: 'zikir_1',
    baslik: 'Sübhânallâhi ve bihamdihî',
    arapca: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ',
    meal:
        'Allah’ı hamd ile tesbih ederim, yüce Allah’ı tüm noksanlardan tenzih ederim.',
  ),
  IcerikModel(
    id: 'zikir_2',
    baslik: 'Lâ ilâhe illallâh',
    arapca: 'لَا إِلٰهَ إِلَّا اللّٰهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    meal: 'Allah’tan başka ilâh yoktur, O birdir, ortağı yoktur.',
  ),
  IcerikModel(
    id: 'zikir_3',
    baslik: 'Estağfirullâh el-Azîm',
    arapca: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    meal: 'Yüce Allah’tan bağışlanma diler ve O’na tövbe ederim.',
  ),
];

const sampleSalavats = [
  IcerikModel(
    id: 'salavat_keep_edrikni',
    baslik: 'Salavat-ı Şerife (İstiğâse)',
    okunusu:
        '• Allahümme salli ve sellim ve bârik alâ seyyidinâ Muhammedin kad dâkat hîleti edriknî yâ Rasûlallâh.\n\n• Esselatü vesselamü biadedi ilmillahi aleyke ve ala alike Ya RasulAllah eğisni seria',
  ),
  IcerikModel(
    id: 'salavat_keep_nebiler',
    baslik: 'Salavat-ı Şerife (Nebîler ve Mürseller)',
    okunusu:
        "Allahümme salli alâ seyyidinâ Muhammedin Ve Âdeme ve Nûhin ve İbrâhîme ve Mûsâ ve İsâ Ve mâ beynehum minennebîyyîne ve'l-mürselin Salâvâtullahi ve Selâmuhu Tealâ aleyhim ecmaîn.",
  ),
  IcerikModel(
    id: 'salavat_keep_3x_gaznevi',
    baslik: '3x (60.000 Salavat)',
    okunusu:
        'Allâhümme Salli Alâ Seyyidinâ Muhammedin mahtelefel melevâni ve teâkabel asarâni ve kerrerel cedîdâni vestakbelel ferkadâni ve bellig rûhahü ve ervâha ehli beytihî, minnet tahiyyete vesselâm ve bârik ve sellim kesîrâ.',
    meal:
        'Mahmud Sebüktekin (Gaznevî) Hazretlerinin devam ettiği ve sabah ve akşam üçer defa okunması ile 60.000 salavat yerine geçtiğinin Resulullah Efendimiz tarafından da tasdik edildiği salavât-ı şerife.',
  ),
  IcerikModel(
    id: 'salavat_keep_3x_en_cok',
    baslik: '3x (En Çok Salât Okuyan Kişi Olmak İçin)',
    okunusu:
        'Allâhümme salli ve sellim ve barik alâ seyyidinâ Muhammedin ve ala ali seyyidina ve nebiyyina Muhammed adede mâ indellâhi minel adedi bi külli lemhati aynin minel ezeli ilel ebedi.',
    meal:
        "Rasûlüllâh ﷺ'e En Çok Salât Okuyan Kişi Olmak İçin Okunacak Salavat-ı Şerife",
  ),
  IcerikModel(
    id: 'salavat_keep_mesisiye',
    baslik: 'Salavat-ı Meşişiye',
    okunusu:
        'Eûzübillâhi mine’ş-şeytâni’r-racîm.\nBismillâhi’r-rahmâni’r-rahîm.\n'
        'Allahümme salli alâ men minhü’n-şekkati’l-esraru ve’l-felekati’l-envâru ve fîhi’r-tekati’l-hakâiku.\n'
        'Ve tenezzelet ulûmü âdeme fea’ceze’l-halâıka ve lehû tezâeleti’l-fühûmü.\n'
        'Felem yudrikhü minnâ sâbikun velâ lâhikun.\n'
        'Feriyâzu’l-melekûti bi-zehri cemâlihi mûnikatün.\n'
        'Ve hıyâzu’l-ceberûti bi-feyzi envârihi mütedeffikatün.\n'
        'Vela şey’e illâ vehüve bihi menûtun.\n'
        'İz levle’l-vâsitatü lezehebe kemâ kîle’l-mevsûtu.\n'
        'Salâten telîku bike minke ileyhi kemâ hüve ehlühü.\n'
        'Allahümme innehû sirruke’l-câmiu’d-dâllu aleyke.\n'
        'Ve hicâbüke’l-a’zemu’l-kâimu leke beyne yedeyke.\n'
        'Allahümme’l-hıknî bi-nesebihî ve hakkıknî bi-hasebihi.\n'
        'Ve arrifnî iyyâhü ma’rifeten eslemü bihâ min mevâridi’l-cehli ve ekrau bihâ min mevâridi’l-fazli.\n'
        'Vahmilnî alâ sebîlihi ilâ hazretike hamlen mahfûfen binusretike.\n'
        'Vakzif bî ale’l-bâtıli fe’edmeguhû.\n'
        'Ve zücce bî fî bihâri’l-ehadiyyeti.\n'
        'Venşulnî min evhâli’d-tevhîdi ve ağriknî fî ayni bahri’l-vahdeti hatta lâ erâ velâ esmea velâ ecide velâ uhisse illâ bihâ.\n'
        'Vec’ali’l-hicâbe’l-a’zeme hayâte rûhî ve rûhahû sirra hakîkatî ve hakîkatehü câmia avâlimî bi-tahkîkı’l-hakkı’l-evveli.\n'
        'Yâ Evvelü, Yâ Âhiru, Yâ Zâhiru, Yâ Bâtınü.\n'
        'İsme’ nidâî bimâ semi’te bihî nidâe abdike Zekeriyyâ.\n'
        'Vensurnî bike leke ve eyyidnî bike leke vecma’ beynî ve beynike ve hul beynî ve beyne gayrike.\n'
        'Allâh, Allâh, Allâh.\n'
        'İnnellezî feraza aleyke’l-Kur’âne lerâdduke ilâ meâd.\n'
        'Rabbenâ âtinâ min ledunke rahmeten ve heyyi’ lenâ min emrinâ reşedâ. (3 kere okunacak)\n'
        'İnnallâhe ve melâiketehû yüsallûne ale’n-nebiyyi yâ eyyühellezîne âmenû sallû aleyhi ve sellimû teslîmâ.',
    meal:
        'Meali: Allah’ım! Sırların ondan ortaya çıkıp yayıldığı, nurların ondan aydınlandığı, bütün hakikatlerin onda birleştiği, insana âit ilimlerin onun kalbine indiği ve böylece yaratılanları aciz bıraktığı, idraklerin onun karşısında çok küçük kaldığı, bizden gelmiş ve gelecek kimselerin idrakinin ona erişemediği, melekût bahçelerinin cemâlinin çiçekleri ile güzelleştiği, ceberutun havuzlarının, onun nurunun feyzi ile dolup taştığı, -vasıta olmasaydı, varlığı vasıtanın varlığına bağlı olan olmazdı denildiği şekliyle- varlığı onun varlığına bağlı olmayan hiçbir şeyin olmadığı kimseye salât eyle. Onun varlığına öyle salât eyle ki, o salât ancak Sana lâyık olsun. Senden ona ulaşan, O’nun mertebesine layık bir salât olsun.\n\n'
        'Allah’ım! O, tüm hakikatleri kendinde toplayan ve Sana ulaştıran sırrındır. Huzurunda her zaman var olan en büyük vâsıtandır.\n\n'
        'Allah’ım beni onun nesebine dâhil et, onun sahip olduğu ahlak ile ahlaklandır. Bana onu öyle bildir ki, ben cehâletin bütün uğraklarından kurtulayım ve fazilet pınarlarından yudumlayayım. Beni onun yolu üzere, Sen’in yardımınla çepeçevre bir şekilde yine Sen’in katına yönelt. Beni bâtıl üzerine öyle bir indir ki ben bâtılı hükümsüz kılayım.\n\n'
        'Beni ehadiyet denizleri içine daldır, tevhid hakkındaki beşeri zorluklardan ve varlık kayıtlarından kurtar, vahdet denizi içine daldır öyle ki, ben sâdece onunla göreyim, işiteyim, bulayım ve hissedeyim.\n\n'
        'Allah’ım! En büyük vasıtan olan Efendimizi ruhumun hayatı, ruhunu hakikatimin sırrı eyle. Hakikatini evvel olan Hakk’ın tahkikiyle âlemlerimi toplayıcı eyle.\n\n'
        'Ey Evvel, Âhir, Zâhir ve Bâtın olan Allah’ım! Kulun Zekeriyâ’ın duâsını işittiğin gibi, benim de duâmı işitip kabul eyle. Bana Seninle ve Senin için yardım et. Beni Seninle ve Senin için destekle. Benim ile Senin aranı birleştir. Benimle Sen’den gayrısının arasına gir. Allah! Allah! Allah! “Kur’ân’ı sana indirip, onunla amel etmeyi farz kılan Allah seni dönülecek yere tekrar döndürecektir.” (Kasas, 28/85) “Rabbimiz! Bize katından bir rahmet ihsan eyle ve işimizde bizi muvaffak eyle.” (Kehf, 18/10) “Allah ve melekleri, Peygamber’e çok salevât getirirler. Ey mü’minler! Siz de ona salevât getirin ve tam bir teslimiyetle selâm verin.” (el-Ahzâb, 56)',
  ),
  IcerikModel(
    id: 'salavat_1',
    baslik: 'Salavat-ı Şerife',
    arapca:
        'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ وَعَلٰى آلِ سَيِّدِنَا مُحَمَّدٍ',
    meal:
        'Allah’ım! Efendimiz Muhammed’e ve Efendimiz Muhammed’in âline salât eyle.',
  ),
  IcerikModel(
    id: 'salavat_2',
    baslik: 'Salât-ı Ümmiye',
    arapca:
        'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ النَّبِيِّ الْأُمِّيِّ وَعَلٰى آلِهِ وَصَحْبِهِ وَسَلِّمْ',
    meal:
        'Allah’ım! Ümmî Nebî Efendimiz Muhammed’e, âline ve ashâbına salât ve selâm eyle.',
  ),
];
