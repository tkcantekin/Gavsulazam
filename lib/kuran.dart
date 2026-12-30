Düzenlemeleri yaptım. Kodun tamamını aşağıda güncellenmiş haliyle veriyorum; doğrudan GitHub'daki dosyanın yerine yapıştırıp derleyebilirsin.

### Yapılan Düzenlemeler
1. **Saçma Satır Sonu Boşlukları Tamamen Düzeltildi (`_buildMushafPage` & `_groupMushafSegments`):**
   - Önceki kodda sayfadaki tüm ayetler ve sûre başlığı kutusu **tek bir `Text.rich(..., textAlign: TextAlign.justify)`** içine `WidgetSpan` olarak konduğu için, sûre başlığından hemen önceki son satır (`أَحَدٍ أَوْ تَسْمَعُ لَهُمْ رِكْزًا ٩٨`) Flutter tarafından orta satır sanılıp iki yana aşırı açılıyordu.
   - Artık sayfa, sûre başlıklarından bölünerek ayrı paragraflar halinde çiziliyor. Böylece sûre başlığı öncesindeki son satır normal sağa yaslı kalıyor ve kelimeler arası boşluklar tamamen düzeliyor.
2. **Durak / Vakıf İşaretleri Kırmızı Yapıldı (`_buildHighlightedArabicSpans`):**
   - `الله` ve `رب` lafızlarının yanında, satır üstündeki tüm vakıf/durak işaretleri (`ۖ`, `ۗ`, `ۘ`, `ۙ`, `ۚ`, `ۛ`, `ۜ`, `۞`, `۩`) artık kırmızı (`_accentRose`) renklendiriliyor (Arapça harf birleşimini bozmaması için önceki boşlukla birlikte tek span içinde işleniyor).
3. **Sayfa Yoğunluğu, Boşluklar, Rozet ve Başlık Örnek Ekrana Benzetildi:**
   - Mushaf satır aralığı (`_mushafLineH`), yan boşluklar (`20px`), sûre başlığı kutusu ve besmele dikey boşlukları örnek ekrandaki Mushaf dengesine çekildi.
   - Ayet sonu yeşil daire rozetleri (`_buildAyahBadge`) tam yuvarlak ve daha dengeli hale getirildi; font boyutunu hesaplayan `_fitMushafFontSize` da yeni bölünmüş yapıya göre güncellendi.
   - Üst başlık örnek ekrandaki gibi (`19. Meryem (8/8)`) sayfanın başladığı sûreyi gösterecek şekilde güncellendi.

> **Önemli Bilgi (Yazı Hattı Hakkında):**
> Senin uygulaman metinleri `api.alquran.cloud` üzerinden **Medine/Osmanî hattıyla (`quran-uthmani`)** çekiyor (`طه`, `ٱللَّهُ`, `ۖ` gibi). Örnek ekrandaki uygulama ise **Türkiye/Diyanet hattı** veritabanı ve özel fontu kullanıyor (`طٰهٰ`, `اَللّٰهُ` ve kırmızı `ط، لا، ج، قصر` işaretleri oradan geliyor). `api.alquran.cloud` üzerinde Diyanet hattı bulunmadığı için harf yazımı Osmanî hattında kalır; ancak üstteki durak işaretlerinin kırmızı olması, sayfa yerleşimi, boşluklar ve başlık görünümü örnek ekrana birebir yakın hale getirilmiştir. *(Ayrıca harf üstündeki birleşik uzatma işaretleri `ٓ` ve `ٰ`, Flutter'ın Arapça harf birleştirme motoru bozulup `◌` çıkarmaması için harfle aynı renkte tutulmuştur; zaten örnek ekranda da siyah olanlar onlardır.)*

---

### Güncellenmiş Dosya (`KuranScreen`)

```dart
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar.dart';
import 'kuran_veri.dart';

enum KuranOkumaModu { mushaf, arapca, kuranMeal, kelimeMeali, kelimeMeal, yalnizMeal }
enum KuranTema { yumusakAydinlik, kagit, beyaz, turkuaz, karanlik }

class _MealKaynak {
  final String id, ad;
  const _MealKaynak(this.id, this.ad);
}

const List<_MealKaynak> _turkceMealler = [
  _MealKaynak('tr.vakfi', 'Türkiye Diyanet Vakfı'),
  _MealKaynak('tr.diyanet', 'Diyanet İşleri Başkanlığı'),
  _MealKaynak('tr.yazir', 'Elmalılı Hamdi Yazır'),
  _MealKaynak('tr.ates', 'Süleyman Ateş'),
  _MealKaynak('tr.golpinarli', 'Abdulbakî Gölpınarlı'),
];

class _KelimeParcasi {
  final String arabic, tr;
  const _KelimeParcasi({required this.arabic, required this.tr});
}

class _KuranAyet {
  final int globalNo, noInSurah, surahNo;
  final String surahName, arabic, turkish, transliteration;
  final bool hasSajda;
  const _KuranAyet({
    required this.globalNo, required this.noInSurah, required this.surahNo,
    required this.surahName, required this.arabic, required this.turkish,
    required this.transliteration, required this.hasSajda,
  });
}

class _MushafSegment {
  final SureBilgi? bannerSure;
  final bool showBismillah;
  final List<_KuranAyet> ayahs;
  const _MushafSegment({this.bannerSure, this.showBismillah = false, required this.ayahs});
}

class KuranScreen extends StatefulWidget {
  final AppSettings settings;
  final String? initialSheet;
  const KuranScreen({super.key, required this.settings, this.initialSheet});

  @override
  State<KuranScreen> createState() => _KuranScreenState();
}

class _KuranScreenState extends State<KuranScreen> {
  static const int _totalPages = 603;
  static final RegExp _harakatRegex = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');
  static final RegExp _vakifTokenRegex = RegExp(r'^[\u06D6-\u06DC\u06DE\u06E9]+$');
  final AudioPlayer _player = AudioPlayer();

  late PageController _pageCtrl;
  final ScrollController _verticalCtrl = ScrollController();

  int _currentPage = 1;
  KuranOkumaModu _okumaModu = KuranOkumaModu.mushaf;
  KuranTema _tema = KuranTema.yumusakAydinlik;
  String _mealId = 'tr.vakfi', _hafizId = 'ar.alafasy';
  bool _showTranslit = false, _dikeyAkis = false, _kelimeTakibi = true;
  bool _otoHatim = false, _secdeIkaz = true, _isFullscreen = false;
  bool _autoScrollActive = false, _isPlaying = false, _isAudioLoading = false, _downloadingJuz = false;
  double _autoScrollSpeed = 1.0, _arabicSize = 22.0;
  int? _playingAyahGlobalNo;
  List<_KuranAyet> _playingPageAyahs = [];
  int _playingPageIndex = 0, _tapCount = 0;
  Map<int, String> _pageAudioUrls = {};
  Timer? _autoScrollTimer, _tapResetTimer;
  StreamSubscription<void>? _completeSub;

  final Map<int, List<_KuranAyet>> _pageCache = {};
  final Map<int, Map<String, List<_KelimeParcasi>>> _wbwCache = {};
  final Set<int> _loadingPages = {}, _loadingWbwPages = {};
  List<int> _bookmarks = [];
  Set<int> _hatimPages = {};
  List<Map<String, dynamic>> _tags = [], _notes = [];

  AppSettings get _s => widget.settings;

  int _toDisplayPage(int apiPage) => apiPage <= 2 ? 1 : apiPage - 1;
  int _toApiPage(int displayPage) => displayPage <= 1 ? 1 : displayPage + 1;
  double get _mushafLineH => _s.arabicFont == 'Amiri Quran' ? 1.80 : 1.70;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
    _completeSub = _player.onPlayerComplete.listen((_) => _playNextAyah());
    _loadPrefs();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _tapResetTimer?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    _pageCtrl.dispose();
    _verticalCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    final savedPage = (p.getInt('kuran_last_page') ?? 1).clamp(1, _totalPages);
    final bmRaw = p.getString('kuran_bookmarks');
    final hatimRaw = p.getString('kuran_hatim_pages');
    final tagsRaw = p.getString('kuran_etiketler');
    final notesRaw = p.getString('kuran_notlar');
    final modIdx = (p.getInt('kuran_okuma_modu') ?? 0).clamp(0, KuranOkumaModu.values.length - 1);
    final temaIdx = (p.getInt('kuran_tema') ?? 0).clamp(0, KuranTema.values.length - 1);

    if (mounted) {
      setState(() {
        _currentPage = savedPage;
        _okumaModu = KuranOkumaModu.values[modIdx];
        _tema = KuranTema.values[temaIdx];
        _mealId = p.getString('kuran_meal_id') ?? 'tr.vakfi';
        _showTranslit = p.getBool('kuran_translit') ?? false;
        _dikeyAkis = p.getBool('kuran_dikey_akis') ?? false;
        _kelimeTakibi = p.getBool('kuran_kelime_takibi') ?? true;
        _otoHatim = p.getBool('kuran_oto_hatim') ?? false;
        _secdeIkaz = p.getBool('kuran_secde_ikaz') ?? true;
        _arabicSize = p.getDouble('kuran_arabic_size') ?? 22.0;
        _hafizId = p.getString('kuran_hafiz') ?? 'ar.alafasy';
        if (bmRaw != null) _bookmarks = List<int>.from(jsonDecode(bmRaw));
        if (hatimRaw != null) _hatimPages = Set<int>.from(jsonDecode(hatimRaw));
        if (tagsRaw != null) _tags = List<Map<String, dynamic>>.from(jsonDecode(tagsRaw));
        if (notesRaw != null) _notes = List<Map<String, dynamic>>.from(jsonDecode(notesRaw));
      });
      if (savedPage > 1) {
        _pageCtrl.dispose();
        _pageCtrl = PageController(initialPage: savedPage - 1);
        setState(() {});
      }
    }

    await p.setInt('kuran_last_read_ts', DateTime.now().millisecondsSinceEpoch);
    _fetchPage(savedPage);
    if (_needsWbw(_okumaModu)) _fetchWordByWordPage(savedPage);

    if (widget.initialSheet != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.initialSheet == 'bookmarks') _openBookmarksSheet();
        if (widget.initialSheet == 'tags') _openTagsSheet();
        if (widget.initialSheet == 'fihrist') _openFihristSheet();
      });
    }
  }

  Future<void> _saveSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('kuran_last_page', _currentPage);
    await p.setInt('kuran_last_read_ts', DateTime.now().millisecondsSinceEpoch);
    await p.setInt('kuran_okuma_modu', _okumaModu.index);
    await p.setInt('kuran_tema', _tema.index);
    await p.setString('kuran_meal_id', _mealId);
    await p.setBool('kuran_translit', _showTranslit);
    await p.setBool('kuran_dikey_akis', _dikeyAkis);
    await p.setBool('kuran_kelime_takibi', _kelimeTakibi);
    await p.setBool('kuran_oto_hatim', _otoHatim);
    await p.setBool('kuran_secde_ikaz', _secdeIkaz);
    await p.setDouble('kuran_arabic_size', _arabicSize);
    await p.setString('kuran_hafiz', _hafizId);
  }

  bool _needsWbw(KuranOkumaModu m) => m == KuranOkumaModu.kelimeMeali || m == KuranOkumaModu.kelimeMeal;

  String _modAdi(KuranOkumaModu m) => const [
        'Mushaf', 'Arapça', 'Kur’an + Meâl', 'Kelime Meâli', 'Kelime + Meâl', 'Yalnız Meâl'
      ][m.index];

  String _temaAdi(KuranTema t) => const [
        'Yumuşak Aydınlık', 'Kâğıt', 'Beyaz', 'Turkuaz', 'Karanlık Mod'
      ][t.index];

  String get _selectedMealName =>
      _turkceMealler.firstWhere((e) => e.id == _mealId, orElse: () => _turkceMealler.first).ad;

  bool get _isDark => _tema == KuranTema.karanlik;
  Color get _bgColor => const [
        Color(0xFFF6F5F3), Color(0xFFF3ECE0), Color(0xFFFFFFFF), Color(0xFFEAF5F4), Color(0xFF161817)
      ][_tema.index];
  Color get _surfaceColor => const [
        Color(0xFFECEAE6), Color(0xFFE9E0CF), Color(0xFFF3F3F3), Color(0xFFDCECEB), Color(0xFF222624)
      ][_tema.index];
  Color get _sheetBg => _isDark ? const Color(0xFF1E2120) : Colors.white;
  Color get _textColor => _isDark ? const Color(0xFFEAE7E1) : const Color(0xFF1F1C18);
  Color get _subTextColor => _isDark ? const Color(0xFFA7A29A) : const Color(0xFF6B655E);
  Color get _accentRose => _isDark ? const Color(0xFFE06C7D) : const Color(0xFF9E2A3B);
  Color get _accentGreen => _isDark ? const Color(0xFF39A984) : const Color(0xFF157A5E);

  CuzBilgi _cuzForPage(int displayPage) =>
      kuranCuzleri.lastWhere((c) => _toDisplayPage(c.baslangicSayfa) <= displayPage, orElse: () => kuranCuzleri.first);

  SureBilgi _sureForPage(int displayPage) =>
      kuranSureleri.lastWhere((s) => _toDisplayPage(s.baslangicSayfa) <= displayPage, orElse: () => kuranSureleri.first);

  (int, int) _cuzProgress(int displayPage) {
    final idx = kuranCuzleri.lastIndexWhere((c) => _toDisplayPage(c.baslangicSayfa) <= displayPage).clamp(0, kuranCuzleri.length - 1);
    final start = _toDisplayPage(kuranCuzleri[idx].baslangicSayfa);
    final next = idx + 1 < kuranCuzleri.length ? _toDisplayPage(kuranCuzleri[idx + 1].baslangicSayfa) : (_totalPages + 1);
    final total = math.max(1, next - start);
    return ((displayPage - start + 1).clamp(1, total), total);
  }

  (int, int) _sureProgressFor(int surahNo, int displayPage) {
    final idx = (surahNo - 1).clamp(0, kuranSureleri.length - 1);
    final start = _toDisplayPage(kuranSureleri[idx].baslangicSayfa);
    final next = idx + 1 < kuranSureleri.length ? _toDisplayPage(kuranSureleri[idx + 1].baslangicSayfa) : (_totalPages + 1);
    final endInclusive = math.max(displayPage, next - 1);
    final total = math.max(1, endInclusive - start + 1);
    return ((displayPage - start + 1).clamp(1, total), total);
  }

  String _sureTrAd(int surahNo) => (surahNo >= 1 && surahNo <= kuranSureleri.length) ? kuranSureleri[surahNo - 1].ad : 'Sûre $surahNo';

  Future<List<_KuranAyet>> _fetchRawApiPage(int apiPage) async {
    final prefs = await SharedPreferences.getInstance();
    String? arRaw = prefs.getString('kuran_ar_p$apiPage');
    final trCacheKey = 'kuran_${_mealId}_p$apiPage';
    String? trRaw = prefs.getString(trCacheKey) ?? (_mealId == 'tr.diyanet' ? prefs.getString('kuran_tr_p$apiPage') : null);
    String? tlRaw = _showTranslit ? prefs.getString('kuran_translit_p$apiPage') : null;

    if (arRaw == null) {
      final r = await http.get(Uri.parse('https://api.alquran.cloud/v1/page/$apiPage/quran-uthmani')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) { arRaw = r.body; await prefs.setString('kuran_ar_p$apiPage', arRaw); }
    }
    if (trRaw == null) {
      final r = await http.get(Uri.parse('https://api.alquran.cloud/v1/page/$apiPage/$_mealId')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) { trRaw = r.body; await prefs.setString(trCacheKey, trRaw); }
    }
    if (_showTranslit && tlRaw == null) {
      try {
        final r = await http.get(Uri.parse('https://api.alquran.cloud/v1/page/$apiPage/tr.transliteration')).timeout(const Duration(seconds: 10));
        if (r.statusCode == 200) { tlRaw = r.body; await prefs.setString('kuran_translit_p$apiPage', tlRaw); }
      } catch (_) {}
    }
    if (arRaw == null) return [];

    final List arAyahs = jsonDecode(arRaw)['data']['ayahs'] as List;
    final List trAyahs = trRaw != null ? (jsonDecode(trRaw)['data']['ayahs'] as List) : [];
    final List tlAyahs = tlRaw != null ? (jsonDecode(tlRaw)['data']['ayahs'] as List) : [];
    final parsed = <_KuranAyet>[];
    for (int i = 0; i < arAyahs.length; i++) {
      final a = arAyahs[i];
      final sNo = (a['surah']?['number'] as int?) ?? 1;
      var text = (a['text'] ?? '').toString().trim();
      final noInSurah = (a['numberInSurah'] as int?) ?? 1;
      if (noInSurah == 1 && sNo != 1 && sNo != 9) {
        const b1 = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ', b2 = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
        if (text.startsWith(b1)) text = text.substring(b1.length).trim();
        else if (text.startsWith(b2)) text = text.substring(b2.length).trim();
      }
      final sv = a['sajda'];
      parsed.add(_KuranAyet(
        globalNo: (a['number'] as int?) ?? 1, noInSurah: noInSurah, surahNo: sNo,
        surahName: _sureTrAd(sNo), arabic: text,
        turkish: i < trAyahs.length ? (trAyahs[i]['text'] ?? '').toString().trim() : '',
        transliteration: i < tlAyahs.length ? (tlAyahs[i]['text'] ?? '').toString().trim() : '',
        hasSajda: sv is Map || sv == true,
      ));
    }
    return parsed;
  }

  Future<List<_KuranAyet>> _fetchPage(int displayPage, {bool forceRefresh = false}) async {
    if (!forceRefresh && _pageCache.containsKey(displayPage)) return _pageCache[displayPage]!;
    if (_loadingPages.contains(displayPage)) return [];
    _loadingPages.add(displayPage);
    try {
      List<_KuranAyet> parsed;
      if (displayPage == 1) {
        final p1 = await _fetchRawApiPage(1);
        final p2 = await _fetchRawApiPage(2);
        parsed = [...p1, ...p2];
      } else {
        parsed = await _fetchRawApiPage(_toApiPage(displayPage));
      }
      if (parsed.isNotEmpty) {
        _pageCache[displayPage] = parsed;
        if (mounted) setState(() {});
        return parsed;
      }
    } catch (_) {} finally { _loadingPages.remove(displayPage); }
    return [];
  }

  Future<Map<String, List<_KelimeParcasi>>> _fetchRawWbwApiPage(int apiPage) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'kuran_wbw_tr_p$apiPage';
    String? raw = prefs.getString(key);
    if (raw == null) {
      final r = await http.get(Uri.parse('https://api.quran.com/api/v4/verses/by_page/$apiPage?language=tr&words=true&word_fields=text_uthmani')).timeout(const Duration(seconds: 14));
      if (r.statusCode == 200) { raw = r.body; await prefs.setString(key, raw); }
    }
    if (raw == null) return {};
    final map = <String, List<_KelimeParcasi>>{};
    for (final v in (jsonDecode(raw)['verses'] as List? ?? [])) {
      final list = <_KelimeParcasi>[];
      for (final w in (v['words'] as List? ?? [])) {
        if ((w['char_type_name'] ?? '').toString() == 'end') continue;
        final ar = (w['text_uthmani'] ?? w['text'] ?? '').toString().trim();
        final tr = (w['translation']?['text'] ?? '').toString().trim();
        if (ar.isNotEmpty) list.add(_KelimeParcasi(arabic: ar, tr: tr));
      }
      map[(v['verse_key'] ?? '').toString()] = list;
    }
    return map;
  }

  Future<Map<String, List<_KelimeParcasi>>> _fetchWordByWordPage(int displayPage) async {
    if (_wbwCache.containsKey(displayPage)) return _wbwCache[displayPage]!;
    if (_loadingWbwPages.contains(displayPage)) return {};
    _loadingWbwPages.add(displayPage);
    try {
      final map = <String, List<_KelimeParcasi>>{};
      if (displayPage == 1) {
        map.addAll(await _fetchRawWbwApiPage(1));
        map.addAll(await _fetchRawWbwApiPage(2));
      } else {
        map.addAll(await _fetchRawWbwApiPage(_toApiPage(displayPage)));
      }
      if (map.isNotEmpty) {
        _wbwCache[displayPage] = map;
        if (mounted) setState(() {});
        return map;
      }
    } catch (_) {} finally { _loadingWbwPages.remove(displayPage); }
    return {};
  }

  void _goToPage(int page) {
    final p = page.clamp(1, _totalPages);
    if (_dikeyAkis) { if (_verticalCtrl.hasClients) _verticalCtrl.jumpTo(0); }
    else if (_pageCtrl.hasClients) { _pageCtrl.jumpToPage(p - 1); }
    setState(() => _currentPage = p);
    _fetchPage(p);
    if (_needsWbw(_okumaModu)) _fetchWordByWordPage(p);
    _saveSettings();
  }

  Future<void> _onPageChanged(int index) async {
    final page = index + 1;
    setState(() => _currentPage = page);
    _fetchPage(page);
    if (page < _totalPages) _fetchPage(page + 1);
    if (_needsWbw(_okumaModu)) {
      _fetchWordByWordPage(page);
      if (page < _totalPages) _fetchWordByWordPage(page + 1);
    }
    if (_otoHatim) _markHatim(page, silent: true);
    await _saveSettings();
  }

  void _handleReaderTap() {
    _tapCount++;
    _tapResetTimer?.cancel();
    _tapResetTimer = Timer(const Duration(milliseconds: 340), () {
      if (!mounted) return;
      if (_tapCount == 2) setState(() => _isFullscreen = !_isFullscreen);
      else if (_tapCount >= 3) _toggleAutoScroll();
      _tapCount = 0;
    });
  }

  void _toggleAutoScroll() {
    if (_autoScrollActive) { _autoScrollTimer?.cancel(); setState(() => _autoScrollActive = false); return; }
    if (!_dikeyAkis) { setState(() => _dikeyAkis = true); _saveSettings(); }
    setState(() => _autoScrollActive = true);
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      if (!mounted || !_autoScrollActive || !_verticalCtrl.hasClients) return;
      final next = _verticalCtrl.offset + (0.85 * _autoScrollSpeed);
      if (next >= _verticalCtrl.position.maxScrollExtent) {
        if (_currentPage < _totalPages) _goToPage(_currentPage + 1); else _toggleAutoScroll();
      } else { _verticalCtrl.jumpTo(next); }
    });
  }

  Future<void> _toggleBookmark(int page) async {
    setState(() => _bookmarks.contains(page) ? _bookmarks.remove(page) : (_bookmarks..add(page)).sort());
    await (await SharedPreferences.getInstance()).setString('kuran_bookmarks', jsonEncode(_bookmarks));
  }

  Future<void> _saveTags() async => (await SharedPreferences.getInstance()).setString('kuran_etiketler', jsonEncode(_tags));
  Future<void> _saveNotes() async => (await SharedPreferences.getInstance()).setString('kuran_notlar', jsonEncode(_notes));

  Future<void> _markHatim(int page, {bool silent = false}) async {
    final already = _hatimPages.contains(page);
    setState(() => (already && !silent) ? _hatimPages.remove(page) : _hatimPages.add(page));
    await (await SharedPreferences.getInstance()).setString('kuran_hatim_pages', jsonEncode(_hatimPages.toList()));
    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(already ? 'Sayfa $page hatimden çıkarıldı (${_hatimPages.length}/$_totalPages).' : 'Sayfa $page hatime işlendi (${_hatimPages.length}/$_totalPages).'),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  Future<void> _startAudioFromAyah(_KuranAyet startAyah, int page) async {
    final ayahs = await _fetchPage(page);
    if (ayahs.isEmpty) return;
    setState(() {
      _isAudioLoading = true;
      _playingPageAyahs = ayahs;
      _playingPageIndex = ayahs.indexWhere((a) => a.globalNo == startAyah.globalNo).clamp(0, ayahs.length - 1);
    });
    await _loadAudioUrlsForPage(page);
    await _playCurrentIndex();
  }

  Future<void> _loadAudioUrlsForPage(int displayPage) async {
    final apiPages = displayPage == 1 ? [1, 2] : [_toApiPage(displayPage)];
    final map = <int, String>{};
    for (final ap in apiPages) {
      try {
        final res = await http.get(Uri.parse('https://api.alquran.cloud/v1/page/$ap/$_hafizId')).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          for (final a in (jsonDecode(res.body)['data']['ayahs'] as List)) {
            final gNo = a['number'] as int?; final url = (a['audio'] ?? '').toString();
            if (gNo != null && url.isNotEmpty) map[gNo] = url;
          }
        }
      } catch (_) {}
    }
    if (map.isNotEmpty) _pageAudioUrls = map;
  }

  Future<void> _playCurrentIndex() async {
    if (_playingPageIndex < 0 || _playingPageIndex >= _playingPageAyahs.length) { await _stopAudio(); return; }
    final ayet = _playingPageAyahs[_playingPageIndex];
    final url = _pageAudioUrls[ayet.globalNo] ?? 'https://cdn.islamic.network/quran/audio/128/$_hafizId/${ayet.globalNo}.mp3';
    setState(() { _playingAyahGlobalNo = ayet.globalNo; _isPlaying = true; _isAudioLoading = true; });
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
      if (mounted) setState(() => _isAudioLoading = false);
    } catch (_) {
      if (mounted) {
        setState(() { _isPlaying = false; _isAudioLoading = false; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ses oynatılamadı. İnternet bağlantınızı kontrol edin.')));
      }
    }
  }

  Future<void> _playNextAyah() async {
    if (!_isPlaying) return;
    if (_playingPageIndex + 1 < _playingPageAyahs.length) {
      setState(() => _playingPageIndex++); await _playCurrentIndex();
    } else if (_currentPage < _totalPages) {
      final next = _currentPage + 1; _goToPage(next);
      final nextAyahs = await _fetchPage(next);
      if (nextAyahs.isNotEmpty && _isPlaying) {
        setState(() { _playingPageAyahs = nextAyahs; _playingPageIndex = 0; });
        await _loadAudioUrlsForPage(next); await _playCurrentIndex();
      } else { await _stopAudio(); }
    } else { await _stopAudio(); }
  }

  Future<void> _playPrevAyah() async { if (_playingPageIndex > 0) { setState(() => _playingPageIndex--); await _playCurrentIndex(); } }
  Future<void> _stopAudio() async { await _player.stop(); if (mounted) setState(() { _isPlaying = false; _isAudioLoading = false; _playingAyahGlobalNo = null; }); }

  String _toArabicDigits(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  bool _isHighlightedHolyWord(String word) {
    final clean = word.replaceAll(_harakatRegex, '').replaceAll('ٱ', 'ا').replaceAll(RegExp(r'[^\u0621-\u064A]'), '');
    return const {
      'الله', 'لله', 'بالله', 'تالله', 'والله', 'فالله', 'ءالله', 'االله', 'ابالله', 'اولله',
      'رب', 'ربك', 'ربكم', 'ربكما', 'ربه', 'ربها', 'ربهم', 'ربهن', 'ربي', 'ربنا',
      'لرب', 'لربك', 'لربكم', 'لربه', 'لربي', 'لربنا', 'لربهم',
      'برب', 'بربك', 'بربكم', 'بربه', 'بربي', 'بربنا', 'بربهم',
      'وربك', 'وربكم', 'وربه', 'وربي', 'وربنا', 'وربهم', 'فربك', 'فربنا', 'فربه',
    }.contains(clean);
  }

  List<InlineSpan> _buildHighlightedArabicSpans({
    required String text,
    required TextStyle baseStyle,
    required Color lafzColor,
    VoidCallback? onTap,
  }) {
    final words = text.split(' ');
    final rec = onTap != null ? (TapGestureRecognizer()..onTap = onTap) : null;
    final spans = <InlineSpan>[];

    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      if (w.isEmpty) continue;

      final nextIsVakif = i + 1 < words.length && _vakifTokenRegex.hasMatch(words[i + 1]);
      final isVakif = _vakifTokenRegex.hasMatch(w);

      if (isVakif) {
        final prefix = i > 0 ? ' ' : '';
        final suffix = i == words.length - 1 ? '' : ' ';
        spans.add(TextSpan(
          text: '$prefix$w$suffix',
          recognizer: rec,
          style: baseStyle.copyWith(color: lafzColor),
        ));
      } else {
        final suffix = (i == words.length - 1 || nextIsVakif) ? '' : ' ';
        spans.add(TextSpan(
          text: '$w$suffix',
          recognizer: rec,
          style: _isHighlightedHolyWord(w) ? baseStyle.copyWith(color: lafzColor) : baseStyle,
        ));
      }
    }
    return spans;
  }

  Widget _buildAyahBadge(int noInSurah, {bool highlighted = false, double size = 10.0}) {
    final d = size * 1.9;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      constraints: BoxConstraints(minWidth: d, minHeight: d),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(color: highlighted ? _accentRose : _accentGreen, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(_toArabicDigits(noInSurah), style: _s.getLatinStyle(size: size, weight: FontWeight.w700, color: Colors.white)),
    );
  }

  Widget _cornerDiamond({double? top, double? bottom, double? left, double? right}) => Positioned(
        top: top, bottom: bottom, left: left, right: right,
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(width: 5.5, height: 5.5, decoration: BoxDecoration(color: _accentRose.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(1))),
        ),
      );

  Widget _buildSureBanner(SureBilgi sure, {bool showBismillah = true, double bsmSize = 18.0}) {
    final borderColor = _accentRose.withValues(alpha: 0.45);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(color: _surfaceColor.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(11), border: Border.all(color: borderColor, width: 1.0)),
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: borderColor.withValues(alpha: 0.65), width: 0.75)),
            child: Column(children: [
              Text('سُورَةُ ${sure.arapca}', textDirection: TextDirection.rtl, style: _s.getArabicStyle(size: 17.5, height: 1.45, color: _textColor)),
              const SizedBox(height: 3),
              Text('${sure.ad} Sûresi  •  ${sure.tur}  •  ${sure.ayetSayisi} ayet', style: _s.getLatinStyle(size: 10.5, weight: FontWeight.w600, color: _subTextColor)),
            ]),
          ),
          _cornerDiamond(top: -3.5, left: -3.5), _cornerDiamond(top: -3.5, right: -3.5),
          _cornerDiamond(bottom: -3.5, left: -3.5), _cornerDiamond(bottom: -3.5, right: -3.5),
        ]),
      ),
      if (showBismillah)
        Padding(
          padding: const EdgeInsets.only(top: 1, bottom: 5),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Text.rich(
              TextSpan(children: _buildHighlightedArabicSpans(
                text: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
                baseStyle: _s.getArabicStyle(size: bsmSize, height: 1.55, color: _textColor),
                lafzColor: _accentRose,
              )),
              textAlign: TextAlign.center,
            ),
          ),
        ),
    ]);
  }

  Widget _buildPageDividerPill(int page) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 14),
        child: Row(children: [
          Expanded(child: Divider(color: _subTextColor.withValues(alpha: 0.2), thickness: 1)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(20)),
            child: Text('Sayfa $page', style: _s.getLatinStyle(size: 12, weight: FontWeight.w700, color: _subTextColor)),
          ),
          Expanded(child: Divider(color: _subTextColor.withValues(alpha: 0.2), thickness: 1)),
        ]),
      );

  List<_MushafSegment> _groupMushafSegments(List<_KuranAyet> ayahs) {
    final segments = <_MushafSegment>[];
    SureBilgi? pendingBanner;
    bool pendingBsm = false;
    var currentAyahs = <_KuranAyet>[];

    for (final a in ayahs) {
      if (a.noInSurah == 1) {
        if (currentAyahs.isNotEmpty) {
          segments.add(_MushafSegment(
            bannerSure: pendingBanner,
            showBismillah: pendingBsm,
            ayahs: currentAyahs,
          ));
          currentAyahs = <_KuranAyet>[];
        }
        pendingBanner = kuranSureleri[(a.surahNo - 1).clamp(0, 113)];
        pendingBsm = a.surahNo != 1 && a.surahNo != 9;
      }
      currentAyahs.add(a);
    }
    if (currentAyahs.isNotEmpty) {
      segments.add(_MushafSegment(
        bannerSure: pendingBanner,
        showBismillah: pendingBsm,
        ayahs: currentAyahs,
      ));
    }
    return segments;
  }

  double _measureMushafHeight(List<_MushafSegment> segments, double fontSize, double maxW) {
    final lineH = _mushafLineH;
    final badgeSize = math.max(9.0, fontSize * 0.45);
    final badgeBoxW = badgeSize * 1.9 + 5.0;
    double totalH = 0;

    for (int sIdx = 0; sIdx < segments.length; sIdx++) {
      final seg = segments[sIdx];
      if (seg.bannerSure != null) {
        final bsmSize = math.max(14.5, fontSize - 1.0);
        totalH += 74.0;
        if (seg.showBismillah) {
          totalH += bsmSize * 1.55 + 6.0;
        }
      }
      final spans = <InlineSpan>[];
      final dims = <PlaceholderDimensions>[];
      for (int i = 0; i < seg.ayahs.length; i++) {
        final a = seg.ayahs[i];
        spans.add(TextSpan(text: a.arabic, style: _s.getArabicStyle(size: fontSize, height: lineH)));
        spans.add(const WidgetSpan(child: SizedBox.shrink()));
        dims.add(PlaceholderDimensions(size: Size(badgeBoxW, fontSize * 1.05), alignment: PlaceholderAlignment.middle));
        if (i < seg.ayahs.length - 1) spans.add(const TextSpan(text: ' '));
      }
      final tp = TextPainter(
        text: TextSpan(children: spans),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
      )
        ..setPlaceholderDimensions(dims)
        ..layout(maxWidth: maxW);
      totalH += tp.height;
      if (sIdx < segments.length - 1) totalH += 2.0;
    }
    return totalH;
  }

  double _fitMushafFontSize(List<_KuranAyet> ayahs, double maxW, double maxH) {
    final hasSajda = _secdeIkaz && ayahs.any((a) => a.hasSajda);
    final availH = hasSajda ? (maxH - 32).clamp(100.0, maxH) : maxH;
    final segments = _groupMushafSegments(ayahs);
    double lo = 12.0;
    double hi = (_arabicSize + 2.0).clamp(16.0, 26.5);
    if (hi < lo) hi = lo;
    double best = lo;

    for (int step = 0; step < 10; step++) {
      final mid = (lo + hi) / 2;
      if (_measureMushafHeight(segments, mid, maxW) <= availH) {
        best = mid;
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return best;
  }

  Widget _buildMushafPage(int page, List<_KuranAyet> ayahs, {double? fontSize}) {
    final fs = fontSize ?? _arabicSize;
    final lineH = fontSize != null ? _mushafLineH : 1.9;
    final badgeSize = math.max(9.0, fs * 0.45);
    final hasSajda = ayahs.any((a) => a.hasSajda);
    final segments = _groupMushafSegments(ayahs);

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_secdeIkaz && hasSajda)
        Center(
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(color: _accentGreen.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text('Bu sayfada Secde Âyeti bulunmaktadır', style: _s.getLatinStyle(size: 11, weight: FontWeight.w700, color: _accentGreen)),
          ),
        ),
      ...segments.map((seg) {
        final spans = <InlineSpan>[];
        for (int i = 0; i < seg.ayahs.length; i++) {
          final a = seg.ayahs[i];
          final hi = _kelimeTakibi && _playingAyahGlobalNo == a.globalNo;
          spans.addAll(_buildHighlightedArabicSpans(
            text: a.arabic,
            baseStyle: _s.getArabicStyle(
              size: fs,
              height: lineH,
              color: _textColor,
              backgroundColor: hi ? const Color(0xFFD6B872).withValues(alpha: 0.45) : null,
            ),
            lafzColor: _accentRose,
            onTap: () => _showAyahMealDialog(a, page),
          ));
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: () => _showAyahMealDialog(a, page),
              child: _buildAyahBadge(a.noInSurah, highlighted: hi, size: badgeSize),
            ),
          ));
          if (i < seg.ayahs.length - 1) spans.add(const TextSpan(text: ' '));
        }

        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (seg.bannerSure != null)
            _buildSureBanner(
              seg.bannerSure!,
              showBismillah: seg.showBismillah,
              bsmSize: math.max(14.5, fs - 1.0),
            ),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text.rich(TextSpan(children: spans), textAlign: TextAlign.justify),
          ),
        ]);
      }),
    ]);
  }

  Widget _buildArapcaPage(int page, List<_KuranAyet> ayahs) => Column(children: [
        _buildPageDividerPill(page),
        ...ayahs.map((a) {
          final hi = _kelimeTakibi && _playingAyahGlobalNo == a.globalNo;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (a.noInSurah == 1) _buildSureBanner(kuranSureleri[(a.surahNo - 1).clamp(0, 113)], showBismillah: a.surahNo != 1 && a.surahNo != 9),
            InkWell(
              onTap: () => _showAyahMealDialog(a, page),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(color: hi ? const Color(0xFFD6B872).withValues(alpha: 0.3) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text.rich(TextSpan(children: [
                    ..._buildHighlightedArabicSpans(text: '${a.arabic} ', baseStyle: _s.getArabicStyle(size: _arabicSize + 1, height: 2.05, color: _textColor), lafzColor: _accentRose),
                    WidgetSpan(alignment: PlaceholderAlignment.middle, child: _buildAyahBadge(a.noInSurah, highlighted: hi)),
                  ])),
                ),
              ),
            ),
            Divider(height: 16, color: _subTextColor.withValues(alpha: 0.14)),
          ]);
        }),
      ]);

  Widget _buildKuranMealPage(int page, List<_KuranAyet> ayahs, {bool onlyMeal = false}) => Column(children: [
        _buildPageDividerPill(page),
        ...ayahs.map((a) {
          final hi = _kelimeTakibi && _playingAyahGlobalNo == a.globalNo;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (a.noInSurah == 1) _buildSureBanner(kuranSureleri[(a.surahNo - 1).clamp(0, 113)], showBismillah: !onlyMeal && a.surahNo != 1 && a.surahNo != 9),
            InkWell(
              onTap: () => _showAyahMealDialog(a, page),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: hi ? const Color(0xFFD6B872).withValues(alpha: 0.28) : _surfaceColor.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: hi ? _accentRose : _subTextColor.withValues(alpha: 0.15)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${a.surahName} • ${a.noInSurah}', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w700, color: _accentRose)),
                    InkWell(onTap: () => _startAudioFromAyah(a, page), child: Icon(hi ? Icons.volume_up_rounded : Icons.play_circle_outline_rounded, size: 21, color: _accentGreen)),
                  ]),
                  if (!onlyMeal) ...[
                    const SizedBox(height: 8),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text.rich(TextSpan(children: [
                        ..._buildHighlightedArabicSpans(text: '${a.arabic} ', baseStyle: _s.getArabicStyle(size: _arabicSize, height: 2.0, color: _textColor), lafzColor: _accentRose),
                        WidgetSpan(alignment: PlaceholderAlignment.middle, child: _buildAyahBadge(a.noInSurah, highlighted: hi)),
                      ])),
                    ),
                  ],
                  if (_showTranslit && a.transliteration.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(a.transliteration, style: _s.getLatinStyle(size: 13.5, color: _accentGreen, height: 1.45)),
                  ],
                  if (a.turkish.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(a.turkish, style: _s.getLatinStyle(size: 14.5, height: 1.55, color: _textColor)),
                  ],
                ]),
              ),
            ),
          ]);
        }),
      ]);

  Widget _buildKelimeMealiPage(int page, List<_KuranAyet> ayahs, {bool withFullMeal = false}) {
    final wbwMap = _wbwCache[page];
    if (wbwMap == null) _fetchWordByWordPage(page);
    return Column(children: [
      _buildPageDividerPill(page),
      if (wbwMap == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Column(children: [
            CircularProgressIndicator(color: _accentRose, strokeWidth: 2.5),
            const SizedBox(height: 10),
            Text('Kelime meâli yükleniyor...', style: _s.getLatinStyle(size: 13, color: _subTextColor)),
          ]),
        )
      else
        ...ayahs.map((a) {
          final words = wbwMap['${a.surahNo}:${a.noInSurah}'] ?? [];
          final hi = _kelimeTakibi && _playingAyahGlobalNo == a.globalNo;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (a.noInSurah == 1) _buildSureBanner(kuranSureleri[(a.surahNo - 1).clamp(0, 113)], showBismillah: a.surahNo != 1 && a.surahNo != 9),
            InkWell(
              onTap: () => _showAyahMealDialog(a, page),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                decoration: BoxDecoration(color: hi ? const Color(0xFFD6B872).withValues(alpha: 0.25) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Wrap(
                      alignment: WrapAlignment.start,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 14,
                      runSpacing: 16,
                      children: [
                        ...List.generate(words.length, (idx) {
                          final w = words[idx];
                          final c = (idx.isEven || _isHighlightedHolyWord(w.arabic)) ? _accentRose : _textColor;
                          return Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(w.arabic, textDirection: TextDirection.rtl, style: _s.getArabicStyle(size: _arabicSize + 3, height: 1.55, color: c)),
                            const SizedBox(height: 2),
                            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 135), child: _buildFormattedWordMeaning(w.tr, c)),
                          ]);
                        }),
                        _buildAyahBadge(a.noInSurah, highlighted: hi),
                      ],
                    ),
                  ),
                  if (_showTranslit && a.transliteration.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(a.transliteration, style: _s.getLatinStyle(size: 13, color: _accentGreen)),
                  ],
                  if (withFullMeal && a.turkish.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: _surfaceColor.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(10)),
                      child: Text('${a.noInSurah}. ${a.turkish}', style: _s.getLatinStyle(size: 13.5, height: 1.45, color: _textColor)),
                    ),
                  ],
                ]),
              ),
            ),
            Divider(height: 18, color: _subTextColor.withValues(alpha: 0.16)),
          ]);
        }),
    ]);
  }

  Widget _buildFormattedWordMeaning(String meaning, Color baseColor) {
    if (meaning.isEmpty) return const SizedBox.shrink();
    final m = RegExp(r'^(.*?)(\(.*?\))(.*)$').firstMatch(meaning);
    if (m == null) return Text(meaning, textAlign: TextAlign.center, style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w500, color: baseColor));
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: m.group(1) ?? '', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w500, color: baseColor)),
        TextSpan(text: m.group(2) ?? '', style: _s.getLatinStyle(size: 11, color: baseColor.withValues(alpha: 0.8)).copyWith(fontStyle: FontStyle.italic)),
        TextSpan(text: m.group(3) ?? '', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w500, color: baseColor)),
      ]),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildPageContent(int page, List<_KuranAyet> ayahs) {
    switch (_okumaModu) {
      case KuranOkumaModu.mushaf: return _buildMushafPage(page, ayahs);
      case KuranOkumaModu.arapca: return _buildArapcaPage(page, ayahs);
      case KuranOkumaModu.kuranMeal: return _buildKuranMealPage(page, ayahs);
      case KuranOkumaModu.kelimeMeali: return _buildKelimeMealiPage(page, ayahs);
      case KuranOkumaModu.kelimeMeal: return _buildKelimeMealiPage(page, ayahs, withFullMeal: true);
      case KuranOkumaModu.yalnizMeal: return _buildKuranMealPage(page, ayahs, onlyMeal: true);
    }
  }

  Widget _sheetHandle() => Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: _subTextColor.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))));

  Widget _closeBtn(BuildContext ctx) => Container(
        decoration: BoxDecoration(color: _surfaceColor, shape: BoxShape.circle),
        child: IconButton(icon: Icon(Icons.close, color: _textColor, size: 20), onPressed: () => Navigator.pop(ctx)),
      );

  void _openOkumaModuSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sheetHandle(), const SizedBox(height: 12),
              Row(children: [
                Icon(Icons.menu_book_rounded, color: _accentRose, size: 22), const SizedBox(width: 10),
                Expanded(child: Text('Okuma Modu', style: _s.getLatinStyle(size: 21, weight: FontWeight.w800, color: _textColor))),
                _closeBtn(ctx),
              ]),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.78, mainAxisSpacing: 10, crossAxisSpacing: 10,
                children: KuranOkumaModu.values.map((m) {
                  final active = _okumaModu == m;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _okumaModu = m;
                        if (m == KuranOkumaModu.mushaf) _dikeyAkis = false;
                      });
                      setModal(() {});
                      if (_needsWbw(m)) _fetchWordByWordPage(_currentPage);
                      _saveSettings();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: active ? _accentRose.withValues(alpha: 0.08) : _surfaceColor.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: active ? _accentRose : _subTextColor.withValues(alpha: 0.12), width: active ? 2 : 1),
                      ),
                      child: Column(children: [
                        Expanded(
                          child: Container(
                            width: double.infinity, padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: _isDark ? const Color(0xFF2B2E2C) : Colors.white, borderRadius: BorderRadius.circular(9)),
                            child: _buildModeWireframe(m),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_modAdi(m), textAlign: TextAlign.center, maxLines: 2,
                            style: _s.getLatinStyle(size: 12.5, weight: active ? FontWeight.w700 : FontWeight.w500, color: active ? _accentRose : _textColor)),
                      ]),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text('Mealler', style: _s.getLatinStyle(size: 16, weight: FontWeight.w800, color: _textColor)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      setState(() => _showTranslit = !_showTranslit); setModal(() {});
                      _pageCache.remove(_currentPage); await _saveSettings(); _fetchPage(_currentPage, forceRefresh: true);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _showTranslit ? _accentRose.withValues(alpha: 0.08) : _surfaceColor.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: _showTranslit ? Border.all(color: _accentRose, width: 1.5) : null,
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Icon(Icons.text_fields_rounded, color: _showTranslit ? _accentRose : _textColor, size: 20),
                          Icon(Icons.help_outline_rounded, color: _subTextColor, size: 18),
                        ]),
                        const SizedBox(height: 10),
                        Text('Türkçe Okunuş', style: _s.getLatinStyle(size: 13.5, weight: FontWeight.w700, color: _textColor)),
                        Text(_showTranslit ? 'Açık' : 'Kapalı', style: _s.getLatinStyle(size: 12, color: _showTranslit ? _accentRose : _subTextColor)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () { Navigator.pop(ctx); _openMealSeciciSheet(); },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: _surfaceColor.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(14)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.notes_rounded, color: _textColor, size: 20),
                        const SizedBox(height: 10),
                        Text('1 meal seçili', style: _s.getLatinStyle(size: 13.5, weight: FontWeight.w700, color: _textColor)),
                        Text(_selectedMealName, maxLines: 1, overflow: TextOverflow.ellipsis, style: _s.getLatinStyle(size: 12, color: _subTextColor)),
                      ]),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  Widget _buildModeWireframe(KuranOkumaModu m) {
    final g = _subTextColor.withValues(alpha: 0.45), r = _accentRose.withValues(alpha: 0.65);
    Widget bar(Color c, {double w = double.infinity, double h = 2.6}) =>
        Container(width: w, height: h, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)));
    switch (m) {
      case KuranOkumaModu.mushaf:
        return Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(border: Border.all(color: g), borderRadius: BorderRadius.circular(4)),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(6, (_) => bar(g))));
      case KuranOkumaModu.arapca:
        return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.end, children: [bar(g), bar(g, w: 48), bar(g), bar(g, w: 54), bar(g)]);
      case KuranOkumaModu.kuranMeal:
        return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Align(alignment: Alignment.centerRight, child: bar(g)), bar(r, w: 52), const SizedBox(height: 2),
          Align(alignment: Alignment.centerRight, child: bar(g)), bar(r, w: 46),
        ]);
      case KuranOkumaModu.kelimeMeali:
        return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(3, (_) => Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [bar(g, w: 15), bar(g, w: 18), bar(g, w: 15)]),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [bar(r, w: 14, h: 2), bar(r, w: 16, h: 2), bar(r, w: 14, h: 2)]),
        ])));
      case KuranOkumaModu.kelimeMeal:
        return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [bar(g, w: 15), bar(g, w: 18), bar(g, w: 15)]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [bar(r, w: 14, h: 2), bar(r, w: 16, h: 2), bar(r, w: 14, h: 2)]),
          bar(r),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [bar(g, w: 15), bar(g, w: 18), bar(g, w: 15)]),
        ]);
      case KuranOkumaModu.yalnizMeal:
        return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: List.generate(6, (_) => bar(r)));
    }
  }

  void _openMealSeciciSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Meâl Seçin', style: _s.getLatinStyle(size: 20, weight: FontWeight.w800, color: _textColor)),
            const SizedBox(height: 10),
            ..._turkceMealler.map((m) {
              final sel = m.id == _mealId;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: sel ? _accentRose : _subTextColor),
                title: Text(m.ad, style: _s.getLatinStyle(size: 15.5, weight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? _accentRose : _textColor)),
                onTap: () async {
                  setState(() { _mealId = m.id; _pageCache.clear(); });
                  await _saveSettings();
                  if (ctx.mounted) Navigator.pop(ctx);
                  _fetchPage(_currentPage, forceRefresh: true);
                },
              );
            }),
          ]),
        ),
      ),
    );
  }

  void _openAraclarSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Araçlar', style: _s.getLatinStyle(size: 21, weight: FontWeight.w700, color: _textColor)),
            const SizedBox(height: 14),
            _aracItem(_isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, _isFullscreen ? 'Tam Ekrandan Çık' : 'Tam Ekrana Geç', 'Ekrana çift dokunarak da geçebilirsiniz', () { Navigator.pop(ctx); setState(() => _isFullscreen = !_isFullscreen); }),
            _aracItem(Icons.keyboard_double_arrow_down_rounded, _autoScrollActive ? 'Otomatik Kaydırmayı Durdur' : 'Otomatik Kaydır', 'Ekrana üç kez dokunarak da açıp kapatabilirsiniz', () { Navigator.pop(ctx); _toggleAutoScroll(); }),
            _aracItem(Icons.ondemand_video_outlined, 'Kur’an Seyri', 'Tam ekran, mealli tilavet', () { Navigator.pop(ctx); _openKuranSeyriDialog(); }),
            _aracItem(Icons.cloud_download_outlined, _downloadingJuz ? 'Cüz İndiriliyor...' : '${_cuzForPage(_currentPage).no}. Cüzü Çevrimdışı İndir', 'İnternetsiz okuma için sayfaları kaydeder', () { Navigator.pop(ctx); _downloadCurrentJuzOffline(); }),
          ]),
        ),
      ),
    );
  }

  Widget _aracItem(IconData icon, String title, String sub, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero, leading: Icon(icon, color: _textColor, size: 24),
        title: Text(title, style: _s.getLatinStyle(size: 15.5, weight: FontWeight.w700, color: _textColor)),
        subtitle: Text(sub, style: _s.getLatinStyle(size: 12.5, color: _subTextColor)),
        onTap: onTap,
      );

  void _openAyarlarSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
        void upd(VoidCallback fn) { setState(fn); setModal(() {}); _saveSettings(); }
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sheetHandle(), const SizedBox(height: 12),
              Row(children: [
                Icon(Icons.settings_outlined, color: _accentRose, size: 24), const SizedBox(width: 10),
                Expanded(child: Text('Ayarlar', style: _s.getLatinStyle(size: 21, weight: FontWeight.w800, color: _textColor))),
                _closeBtn(ctx),
              ]),
              const SizedBox(height: 16),
              Text('Okuma Seçenekleri', style: _s.getLatinStyle(size: 15, weight: FontWeight.w800, color: _textColor)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _ayarKart(Icons.menu_book_outlined, 'Okuma Modu', _modAdi(_okumaModu), false, () { Navigator.pop(ctx); _openOkumaModuSheet(); })),
                const SizedBox(width: 10),
                Expanded(child: _ayarKart(Icons.swap_vert_rounded, 'Sayfa yönü', _dikeyAkis ? 'Dikey akış' : 'Yatay sayfa', false, () {
                  upd(() => _dikeyAkis = !_dikeyAkis);
                  if (!_dikeyAkis) WidgetsBinding.instance.addPostFrameCallback((_) { if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(_currentPage - 1); });
                })),
              ]),
              const SizedBox(height: 18),
              Text('Dinleme Seçenekleri', style: _s.getLatinStyle(size: 15, weight: FontWeight.w800, color: _textColor)),
              const SizedBox(height: 10),
              _ayarKart(Icons.subtitles_outlined, 'Kelime takibi', _kelimeTakibi ? 'Açık' : 'Kapalı', _kelimeTakibi, () => upd(() => _kelimeTakibi = !_kelimeTakibi)),
              const SizedBox(height: 18),
              Text('Görünüm Seçenekleri', style: _s.getLatinStyle(size: 15, weight: FontWeight.w800, color: _textColor)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _ayarKart(Icons.palette_outlined, 'Tema', _temaAdi(_tema), false, () => upd(() => _tema = KuranTema.values[(_tema.index + 1) % KuranTema.values.length]))),
                const SizedBox(width: 10),
                Expanded(child: _ayarKart(Icons.text_fields_rounded, 'Yazı boyutu', '${_arabicSize.round()}', false, () {})),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Text('Yazı Boyutu', style: _s.getLatinStyle(size: 13, weight: FontWeight.w600, color: _subTextColor)),
                Expanded(child: Slider(min: 18, max: 32, activeColor: _accentRose, value: _arabicSize.clamp(18, 32), onChanged: (v) => upd(() => _arabicSize = v))),
              ]),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Otomatik hatime işle', style: _s.getLatinStyle(size: 14.5, weight: FontWeight.w700, color: _textColor)), activeThumbColor: Colors.white, activeTrackColor: _accentGreen, value: _otoHatim, onChanged: (v) => upd(() => _otoHatim = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Secde âyeti ikazı', style: _s.getLatinStyle(size: 14.5, weight: FontWeight.w700, color: _textColor)), activeThumbColor: Colors.white, activeTrackColor: _accentGreen, value: _secdeIkaz, onChanged: (v) => upd(() => _secdeIkaz = v)),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _textColor), onPressed: () { Navigator.pop(ctx); _openOkumaDuasiDialog(); }, icon: const Icon(Icons.menu_book_outlined, size: 18), label: const Text('Okuma Duâsı'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _textColor), onPressed: () { Navigator.pop(ctx); _openHafizSheet(); }, icon: const Icon(Icons.headphones_outlined, size: 18), label: const Text('Hafız Seç'))),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  Widget _ayarKart(IconData icon, String title, String value, bool active, VoidCallback onTap) => InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity, padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: active ? _accentRose.withValues(alpha: 0.08) : _surfaceColor.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? _accentRose : _subTextColor.withValues(alpha: 0.12), width: active ? 1.6 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: active ? _accentRose : _textColor, size: 22),
            const SizedBox(height: 12),
            Text(title, style: _s.getLatinStyle(size: 14, weight: FontWeight.w700, color: active ? _accentRose : _textColor)),
            const SizedBox(height: 2),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: _s.getLatinStyle(size: 12.5, color: _subTextColor)),
          ]),
        ),
      );

  void _openBookmarksSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
        final saved = _bookmarks.contains(_currentPage), hatim = _hatimPages.contains(_currentPage);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Ayraçlar & Hatim', style: _s.getLatinStyle(size: 20, weight: FontWeight.w800, color: _textColor)),
                Text('Hatim: ${_hatimPages.length}/$_totalPages', style: _s.getLatinStyle(size: 13, weight: FontWeight.w700, color: _accentGreen)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: _accentRose, foregroundColor: Colors.white), onPressed: () async { await _toggleBookmark(_currentPage); setModal(() {}); }, icon: Icon(saved ? Icons.bookmark_remove : Icons.bookmark_add), label: Text(saved ? 'Sayfa $_currentPage Çıkar' : 'Sayfa $_currentPage Kaydet'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _textColor), onPressed: () async { await _markHatim(_currentPage); setModal(() {}); }, icon: Icon(hatim ? Icons.done_all : Icons.done, color: _accentGreen), label: Text(hatim ? 'Hatimde' : 'Hatime İşle'))),
              ]),
              const SizedBox(height: 14),
              if (_bookmarks.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Row(children: [
                  Icon(Icons.info_outline, color: _subTextColor), const SizedBox(width: 12),
                  Expanded(child: Text('(Henüz herhangi bir ayracınız bulunmuyor.)', style: _s.getLatinStyle(size: 14.5, color: _textColor))),
                ]))
              else
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.4),
                  child: ListView.builder(
                    shrinkWrap: true, itemCount: _bookmarks.length,
                    itemBuilder: (_, i) {
                      final p = _bookmarks[i], s = _sureForPage(p);
                      return ListTile(
                        leading: Icon(Icons.bookmark, color: _accentRose),
                        title: Text('Sayfa $p • ${s.ad} Sûresi', style: _s.getLatinStyle(weight: FontWeight.w700, color: _textColor)),
                        trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async { await _toggleBookmark(p); setModal(() {}); }),
                        onTap: () { Navigator.pop(ctx); _goToPage(p); },
                      );
                    },
                  ),
                ),
            ]),
          ),
        );
      }),
    );
  }

  void _openTagsSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Etiketlerim', style: _s.getLatinStyle(size: 20, weight: FontWeight.w800, color: _textColor)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(
                controller: ctrl, style: _s.getLatinStyle(color: _textColor),
                decoration: InputDecoration(hintText: 'Sayfa $_currentPage için etiket', hintStyle: _s.getLatinStyle(size: 13, color: _subTextColor), filled: true, fillColor: _surfaceColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              )),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _accentRose, foregroundColor: Colors.white),
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) return;
                  setState(() => _tags.add({'label': ctrl.text.trim(), 'page': _currentPage, 'sure': _sureForPage(_currentPage).ad}));
                  ctrl.clear(); await _saveTags(); setModal(() {});
                },
                child: const Text('Ekle'),
              ),
            ]),
            const SizedBox(height: 12),
            if (_tags.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text('(Henüz herhangi bir etiketiniz bulunmuyor.)', style: _s.getLatinStyle(size: 14, color: _subTextColor)))
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.35),
                child: ListView.builder(shrinkWrap: true, itemCount: _tags.length, itemBuilder: (_, i) {
                  final t = _tags[i];
                  return ListTile(
                    leading: Icon(Icons.label_outline, color: _accentGreen),
                    title: Text(t['label'].toString(), style: _s.getLatinStyle(weight: FontWeight.w700, color: _textColor)),
                    subtitle: Text('Sayfa ${t['page']} • ${t['sure']} Sûresi', style: _s.getLatinStyle(size: 12, color: _subTextColor)),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async { setState(() => _tags.removeAt(i)); await _saveTags(); setModal(() {}); }),
                    onTap: () { Navigator.pop(ctx); _goToPage((t['page'] as int?) ?? 1); },
                  );
                }),
              ),
          ]),
        ),
      )),
    );
  }

  void _openNotesSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Notlarım', style: _s.getLatinStyle(size: 20, weight: FontWeight.w800, color: _textColor)),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl, maxLines: 2, style: _s.getLatinStyle(color: _textColor),
              decoration: InputDecoration(hintText: 'Sayfa $_currentPage hakkında not yaz...', hintStyle: _s.getLatinStyle(size: 13, color: _subTextColor), filled: true, fillColor: _surfaceColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: _accentRose, foregroundColor: Colors.white),
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) return;
                  setState(() => _notes.add({'text': ctrl.text.trim(), 'page': _currentPage, 'sure': _sureForPage(_currentPage).ad}));
                  ctrl.clear(); await _saveNotes(); setModal(() {});
                },
                icon: const Icon(Icons.add, size: 18), label: const Text('Not Kaydet'),
              ),
            ),
            const SizedBox(height: 8),
            if (_notes.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text('(Henüz herhangi bir notunuz bulunmuyor.)', style: _s.getLatinStyle(size: 14, color: _subTextColor)))
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.35),
                child: ListView.builder(shrinkWrap: true, itemCount: _notes.length, itemBuilder: (_, i) {
                  final n = _notes[i];
                  return ListTile(
                    leading: Icon(Icons.edit_note_rounded, color: _accentRose),
                    title: Text(n['text'].toString(), style: _s.getLatinStyle(size: 14, color: _textColor)),
                    subtitle: Text('Sayfa ${n['page']} • ${n['sure']} Sûresi', style: _s.getLatinStyle(size: 12, color: _subTextColor)),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async { setState(() => _notes.removeAt(i)); await _saveNotes(); setModal(() {}); }),
                    onTap: () { Navigator.pop(ctx); _goToPage((n['page'] as int?) ?? 1); },
                  );
                }),
              ),
          ]),
        ),
      )),
    );
  }

  Future<void> _openKuranSeyriDialog() async {
    final ayahs = await _fetchPage(_currentPage);
    if (!mounted || ayahs.isEmpty) return;
    int idx = _playingAyahGlobalNo != null ? ayahs.indexWhere((a) => a.globalNo == _playingAyahGlobalNo).clamp(0, ayahs.length - 1) : 0;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDlg) {
        final a = ayahs[idx];
        return Dialog.fullscreen(
          backgroundColor: const Color(0xFF0E291F),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('${a.surahName} Sûresi • ${a.noInSurah}. Âyet', style: _s.getLatinStyle(size: 15, weight: FontWeight.w700, color: const Color(0xFFF3DE9A))),
                  IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
                ]),
                const Spacer(),
                SingleChildScrollView(child: Column(children: [
                  Text(a.arabic, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _s.getArabicStyle(size: _arabicSize + 5, height: 1.9, color: Colors.white)),
                  const SizedBox(height: 20),
                  if (a.turkish.isNotEmpty) Text(a.turkish, textAlign: TextAlign.center, style: _s.getLatinStyle(size: 16, height: 1.6, color: const Color(0xFFE0EAE4))),
                ])),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  IconButton(iconSize: 34, color: Colors.white, icon: const Icon(Icons.skip_previous_rounded), onPressed: idx > 0 ? () => setDlg(() => idx--) : null),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF3DE9A), foregroundColor: const Color(0xFF102A1E), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                    onPressed: () => _startAudioFromAyah(a, _currentPage),
                    icon: Icon(_isPlaying ? Icons.graphic_eq : Icons.play_arrow_rounded),
                    label: Text(_isPlaying ? 'Çalıyor' : 'Dinle'),
                  ),
                  IconButton(iconSize: 34, color: Colors.white, icon: const Icon(Icons.skip_next_rounded), onPressed: idx + 1 < ayahs.length ? () => setDlg(() => idx++) : null),
                ]),
              ]),
            ),
          ),
        );
      }),
    );
  }

  void _openHafizSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.72,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 10), _sheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Kur’an Okuyucu • Hafız Seç', style: _s.getLatinStyle(size: 19, weight: FontWeight.w800, color: _textColor)),
              if (_isPlaying) TextButton.icon(onPressed: () { _stopAudio(); Navigator.pop(ctx); }, icon: const Icon(Icons.stop_circle_outlined, color: Colors.red), label: const Text('Durdur', style: TextStyle(color: Colors.red))),
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), itemCount: kuranHafizlari.length,
              itemBuilder: (_, i) {
                final h = kuranHafizlari[i], sel = h.id == _hafizId;
                return ListTile(
                  onTap: () async {
                    setState(() => _hafizId = h.id); await _saveSettings();
                    if (ctx.mounted) Navigator.pop(ctx);
                    final ayahs = await _fetchPage(_currentPage);
                    if (ayahs.isNotEmpty) await _startAudioFromAyah(ayahs.first, _currentPage);
                  },
                  leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: sel ? _accentGreen : _subTextColor, size: 24),
                  title: Text(h.ad, style: _s.getLatinStyle(size: 16, weight: FontWeight.w700, color: sel ? _accentGreen : _textColor)),
                  subtitle: Text(h.altBilgi, style: _s.getLatinStyle(size: 13, color: _subTextColor)),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _openFihristSheet() {
    String query = '';
    int tabIdx = 0;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
        final q = query.trim().toLowerCase();
        final currentCuz = _cuzForPage(_currentPage).no, currentSure = _sureForPage(_currentPage).no;
        final pageMatch = RegExp(r'(?:sayfa\s*)?(\d+)').firstMatch(q);
        final pageNum = pageMatch != null ? int.tryParse(pageMatch.group(1)!) : null;
        final cuzMatch = RegExp(r'(\d+)\.\s*cüz').firstMatch(q);
        final cuzNum = cuzMatch != null ? int.tryParse(cuzMatch.group(1)!) : null;
        final colonMatch = RegExp(r'^(\d+):(\d+)$').firstMatch(q);

        final cachedMatches = <_KuranAyet>[];
        if (tabIdx == 2 && q.length >= 2) {
          for (final entry in _pageCache.entries) {
            for (final a in entry.value) {
              if (a.turkish.toLowerCase().contains(q) || a.surahName.toLowerCase().contains(q)) {
                cachedMatches.add(a);
                if (cachedMatches.length >= 40) break;
              }
            }
            if (cachedMatches.length >= 40) break;
          }
        }

        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.88,
          child: Column(children: [
            const SizedBox(height: 10), _sheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 14, 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Kur’ân-ı Kerîm', style: _s.getLatinStyle(size: 22, weight: FontWeight.w800, color: _textColor)),
                IconButton(icon: Icon(Icons.close, color: _textColor), onPressed: () => Navigator.pop(ctx)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                style: _s.getLatinStyle(color: _textColor),
                decoration: InputDecoration(
                  hintText: 'Ayete git... (örn: 7. Cüz, Sayfa 15)', hintStyle: _s.getLatinStyle(size: 13.5, color: _subTextColor),
                  prefixIcon: Icon(Icons.search, color: _subTextColor), filled: true, fillColor: _surfaceColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
                onChanged: (v) => setModal(() => query = v),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                _fihristTabBtn('Sûreler', Icons.format_list_numbered_rounded, tabIdx == 0, () => setModal(() => tabIdx = 0)),
                _fihristTabBtn('Cüzler', Icons.layers_outlined, tabIdx == 1, () => setModal(() => tabIdx = 1)),
                _fihristTabBtn('Metin', Icons.search_rounded, tabIdx == 2, () => setModal(() => tabIdx = 2)),
              ]),
            ),
            if (cuzNum != null && cuzNum >= 1 && cuzNum <= 30)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: ListTile(
                  tileColor: _accentGreen.withValues(alpha: 0.1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: Icon(Icons.layers_outlined, color: _accentGreen),
                  title: Text('$cuzNum. Cüz (Sayfa ${_toDisplayPage(kuranCuzleri[cuzNum - 1].baslangicSayfa)})', style: _s.getLatinStyle(weight: FontWeight.w700, color: _accentGreen)),
                  onTap: () { Navigator.pop(ctx); _goToPage(_toDisplayPage(kuranCuzleri[cuzNum - 1].baslangicSayfa)); },
                ),
              )
            else if (pageNum != null && pageNum >= 1 && pageNum <= _totalPages && colonMatch == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: ListTile(
                  tileColor: _accentGreen.withValues(alpha: 0.1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: Icon(Icons.menu_book, color: _accentGreen),
                  title: Text('Sayfa $pageNum sayfasına git', style: _s.getLatinStyle(weight: FontWeight.w700, color: _accentGreen)),
                  onTap: () { Navigator.pop(ctx); _goToPage(pageNum); },
                ),
              ),
            if (colonMatch != null)
              Builder(builder: (_) {
                final sNo = int.tryParse(colonMatch.group(1)!) ?? 1;
                if (sNo < 1 || sNo > 114) return const SizedBox.shrink();
                final s = kuranSureleri[sNo - 1], dp = _toDisplayPage(s.baslangicSayfa);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: ListTile(
                    tileColor: _accentGreen.withValues(alpha: 0.1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: Icon(Icons.bookmark, color: _accentGreen),
                    title: Text('${s.ad} Sûresi (Sayfa $dp)', style: _s.getLatinStyle(weight: FontWeight.w700, color: _accentGreen)),
                    onTap: () { Navigator.pop(ctx); _goToPage(dp); },
                  ),
                );
              }),
            const SizedBox(height: 6),
            Expanded(
              child: tabIdx == 0
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
                      children: kuranSureleri
                          .where((s) => q.isEmpty || s.ad.toLowerCase().contains(q) || '${s.no}'.contains(q))
                          .map((s) => _fihristSureRow(s, s.no == currentSure, () { Navigator.pop(ctx); _goToPage(_toDisplayPage(s.baslangicSayfa)); }))
                          .toList(),
                    )
                  : tabIdx == 1
                      ? ListView.builder(
                          padding: const EdgeInsets.fromLTRB(0, 4, 0, 24), itemCount: kuranCuzleri.length,
                          itemBuilder: (_, idx) {
                            final c = kuranCuzleri[idx];
                            final startDp = _toDisplayPage(c.baslangicSayfa);
                            final endDp = idx + 1 < kuranCuzleri.length ? _toDisplayPage(kuranCuzleri[idx + 1].baslangicSayfa) - 1 : _totalPages;
                            final active = c.no == currentCuz;
                            final sStr = startDp.toString().padLeft(3, '0'), eStr = endDp.toString().padLeft(3, '0');
                            return InkWell(
                              onTap: () { Navigator.pop(ctx); _goToPage(startDp); },
                              child: Container(
                                color: active ? _surfaceColor.withValues(alpha: 0.7) : Colors.transparent,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                child: Row(children: [
                                  Icon(Icons.menu_book_rounded, color: _accentRose, size: 22),
                                  const SizedBox(width: 16),
                                  Expanded(child: Text('${c.no}. Cüz', style: _s.getLatinStyle(size: 16, weight: FontWeight.w600, color: _textColor))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                    decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(14)),
                                    child: Text('sy. $sStr-$eStr', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w600, color: _subTextColor)),
                                  ),
                                ]),
                              ),
                            );
                          },
                        )
                      : q.length < 2
                          ? Center(child: Text('Açılmış sayfalardaki meallerde aramak için\nen az 2 harf yazın.', textAlign: TextAlign.center, style: _s.getLatinStyle(size: 14, color: _subTextColor)))
                          : cachedMatches.isEmpty
                              ? Center(child: Text('Açılan sayfalarda eşleşme bulunamadı.', style: _s.getLatinStyle(size: 14, color: _subTextColor)))
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), itemCount: cachedMatches.length,
                                  itemBuilder: (_, i) {
                                    final a = cachedMatches[i];
                                    return ListTile(
                                      title: Text('${a.surahName} • ${a.noInSurah}. Âyet', style: _s.getLatinStyle(size: 13.5, weight: FontWeight.w700, color: _accentRose)),
                                      subtitle: Text(a.turkish, maxLines: 2, overflow: TextOverflow.ellipsis, style: _s.getLatinStyle(size: 13, color: _textColor)),
                                      onTap: () { Navigator.pop(ctx); _goToPage(_toDisplayPage(kuranSureleri[a.surahNo - 1].baslangicSayfa)); },
                                    );
                                  },
                                ),
            ),
          ]),
        );
      }),
    );
  }

  Widget _fihristTabBtn(String label, IconData icon, bool active, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: active ? _sheetBg : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: active ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4)] : null,
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 16, color: active ? _textColor : _subTextColor),
              const SizedBox(width: 5),
              Text(label, style: _s.getLatinStyle(size: 13, weight: active ? FontWeight.w700 : FontWeight.w500, color: active ? _textColor : _subTextColor)),
            ]),
          ),
        ),
      );

  Widget _fihristSureRow(SureBilgi s, bool active, VoidCallback onTap) {
    final dpStr = _toDisplayPage(s.baslangicSayfa).toString().padLeft(3, '0');
    final isMekki = s.tur == 'Mekkî';
    return InkWell(
      onTap: onTap,
      child: Container(
        color: active ? _surfaceColor.withValues(alpha: 0.7) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(children: [
          Icon(isMekki ? Icons.view_in_ar_rounded : Icons.mosque_outlined, color: _accentRose, size: 22),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.no}. ${s.ad} Sûresi', style: _s.getLatinStyle(size: 15.5, weight: FontWeight.w600, color: _textColor)),
            Text('${s.tur} • ${s.ayetSayisi} ayet', style: _s.getLatinStyle(size: 12.5, color: _subTextColor)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(14)),
            child: Text('sy. $dpStr', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w600, color: _subTextColor)),
          ),
        ]),
      ),
    );
  }

  Future<void> _downloadCurrentJuzOffline() async {
    if (_downloadingJuz) return;
    final cuz = _cuzForPage(_currentPage);
    final idx = kuranCuzleri.indexWhere((c) => c.no == cuz.no);
    final startDp = _toDisplayPage(cuz.baslangicSayfa);
    final endDp = idx + 1 < kuranCuzleri.length ? _toDisplayPage(kuranCuzleri[idx + 1].baslangicSayfa) - 1 : _totalPages;
    setState(() => _downloadingJuz = true);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${cuz.no}. Cüz ($startDp-$endDp) çevrimdışı için indiriliyor...')));
    for (int p = startDp; p <= endDp; p++) { await _fetchPage(p); }
    if (mounted) {
      setState(() => _downloadingJuz = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${cuz.no}. Cüz indirildi! İnternetsiz okuyabilirsiniz.')));
    }
  }

  void _openOkumaDuasiDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _sheetBg,
        title: Text('Kur\'an-ı Kerim Okuma Duâsı', style: _s.getLatinStyle(size: 18, weight: FontWeight.w700, color: _textColor)),
        content: SingleChildScrollView(child: Text(
          'Okumaya Başlarken:\n"Eûzü billâhi mineş-şeytânir-racîm. Bismillâhir-rahmânir-rahîm.\n'
          'Allâhümme bil-hakkı enzeltehû ve bil-hakkı nezel. Allâhümme azzim rağbetî fîhi vec’alhu nûran libasarî ve şifâen lisadrî..."\n\n'
          'Hatim / Okuma Bitirince:\n"Sadakallâhül-azîm. Allâhümme’rhamnî bil-Kur’ân vec’alhü lî imâmen ve nûran ve hüden ve rahmeh."',
          style: _s.getLatinStyle(size: 14, height: 1.55, color: _textColor),
        )),
        actions: [ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _accentGreen, foregroundColor: Colors.white), onPressed: () => Navigator.pop(ctx), child: const Text('Âmin'))],
      ),
    );
  }

  void _showAyahMealDialog(_KuranAyet a, int page) {
    showModalBottomSheet(
      context: context, backgroundColor: _sheetBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${a.surahName} Sûresi • ${a.noInSurah}. Âyet', style: _s.getLatinStyle(size: 15, weight: FontWeight.w700, color: _accentRose)),
              IconButton(icon: Icon(_bookmarks.contains(page) ? Icons.bookmark : Icons.bookmark_border, color: _accentRose), onPressed: () => _toggleBookmark(page)),
            ]),
            const SizedBox(height: 10),
            Text(a.arabic, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: _s.getArabicStyle(size: 23, color: _textColor)),
            if (a.turkish.isNotEmpty) ...[const SizedBox(height: 12), Text(a.turkish, style: _s.getLatinStyle(size: 14.5, height: 1.5, color: _textColor))],
            const SizedBox(height: 16),
            ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: _accentGreen, foregroundColor: Colors.white), onPressed: () { Navigator.pop(ctx); _startAudioFromAyah(a, page); }, icon: const Icon(Icons.play_arrow), label: const Text('Bu Âyetten Dinle')),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cuz = _cuzForPage(_currentPage), cuzProg = _cuzProgress(_currentPage);
    final cachedAyahs = _pageCache[_currentPage];
    final sure = (cachedAyahs != null && cachedAyahs.isNotEmpty)
        ? kuranSureleri[(cachedAyahs.first.surahNo - 1).clamp(0, kuranSureleri.length - 1)]
        : _sureForPage(_currentPage);
    final sureProg = _sureProgressFor(sure.no, _currentPage);
    final titleText = (sure.no == 1 && _currentPage == 1)
        ? '1. ${sure.ad}'
        : '${sure.no}. ${sure.ad} (${sureProg.$1}/${sureProg.$2})';

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(children: [
          Column(children: [
            if (!_isFullscreen)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                child: Row(children: [
                  IconButton(icon: Icon(Icons.arrow_back_rounded, color: _textColor), onPressed: () { _stopAudio(); Navigator.pop(context); }),
                  Expanded(
                    child: InkWell(
                      onTap: _openFihristSheet,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(titleText, maxLines: 1, overflow: TextOverflow.ellipsis, style: _s.getLatinStyle(size: 15.5, weight: FontWeight.w700, color: _textColor)),
                        Text('Sayfa $_currentPage • ${cuz.no}. Cüz (${cuzProg.$1}/${cuzProg.$2})', style: _s.getLatinStyle(size: 12, color: _subTextColor)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: _openOkumaModuSheet, borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: _surfaceColor, borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(_modAdi(_okumaModu), style: _s.getLatinStyle(size: 13, weight: FontWeight.w600, color: _textColor)),
                        const SizedBox(width: 2), Icon(Icons.arrow_drop_down_rounded, size: 19, color: _textColor),
                      ]),
                    ),
                  ),
                ]),
              ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent, onTap: _handleReaderTap,
                child: _dikeyAkis
                    ? ListView.builder(
                        controller: _verticalCtrl, padding: const EdgeInsets.fromLTRB(16, 4, 16, 60),
                        itemCount: _totalPages - _currentPage + 1,
                        itemBuilder: (_, offset) {
                          final p = _currentPage + offset, ayahs = _pageCache[p];
                          if (ayahs == null) { _fetchPage(p); return Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: _accentRose))); }
                          return _buildPageContent(p, ayahs);
                        },
                      )
                    : PageView.builder(
                        controller: _pageCtrl, itemCount: _totalPages, onPageChanged: _onPageChanged,
                        itemBuilder: (_, idx) {
                          final p = idx + 1, ayahs = _pageCache[p];
                          if (ayahs == null) { _fetchPage(p); return Center(child: CircularProgressIndicator(color: _accentRose)); }
                          if (_okumaModu == KuranOkumaModu.mushaf) {
                            return LayoutBuilder(builder: (ctx, box) {
                              final maxW = math.max(120.0, box.maxWidth - 40);
                              final maxH = math.max(160.0, box.maxHeight - 60);
                              final fitted = _fitMushafFontSize(ayahs, maxW, maxH);
                              return SizedBox(
                                width: box.maxWidth,
                                height: box.maxHeight,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 56),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.center,
                                    child: SizedBox(width: maxW, child: _buildMushafPage(p, ayahs, fontSize: fitted)),
                                  ),
                                ),
                              );
                            });
                          }
                          return SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 64), child: _buildPageContent(p, ayahs));
                        },
                      ),
              ),
            ),
            if (!_isFullscreen)
              Container(
                decoration: BoxDecoration(color: _surfaceColor.withValues(alpha: 0.92), border: Border(top: BorderSide(color: _subTextColor.withValues(alpha: 0.14)))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  InkWell(
                    onTap: _openHafizSheet,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 11, 80, 6),
                      child: Row(children: [
                        if (_isAudioLoading) SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: _accentGreen))
                        else Icon(Icons.music_note_rounded, color: _accentGreen, size: 19),
                        const SizedBox(width: 8),
                        Expanded(child: Text(
                          _isPlaying ? kuranHafizlari.firstWhere((h) => h.id == _hafizId, orElse: () => kuranHafizlari.first).ad : 'Kur’an Okuyucu',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: _s.getLatinStyle(size: 14.5, weight: FontWeight.w700, color: _accentGreen),
                        )),
                        if (_isPlaying) ...[
                          InkWell(onTap: _playPrevAyah, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.skip_previous_rounded, color: _textColor, size: 22))),
                          InkWell(onTap: _playNextAyah, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.skip_next_rounded, color: _textColor, size: 22))),
                          InkWell(onTap: _stopAudio, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.stop_circle_outlined, color: Colors.red, size: 22))),
                        ],
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 18, 10),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      _bottomIconBtn(Icons.menu_rounded, null, _openFihristSheet),
                      _bottomIconBtn(_bookmarks.contains(_currentPage) ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, _bookmarks.length, _openBookmarksSheet),
                      _bottomIconBtn(Icons.folder_outlined, _tags.length, _openTagsSheet),
                      _bottomIconBtn(Icons.edit_note_rounded, _notes.length, _openNotesSheet),
                      _bottomIconBtn(Icons.grid_view_outlined, null, _openAraclarSheet),
                      _bottomIconBtn(Icons.settings_outlined, null, _openAyarlarSheet),
                    ]),
                  ),
                ]),
              ),
          ]),
          if (!_isFullscreen)
            Positioned(
              right: 16, bottom: 84,
              child: Material(
                color: _isDark ? const Color(0xFF2B2F2D) : const Color(0xFFE7E4DF),
                elevation: 3, borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _openOkumaModuSheet, onLongPress: _openFihristSheet, borderRadius: BorderRadius.circular(16),
                  child: SizedBox(width: 52, height: 52, child: Icon(Icons.menu_book_rounded, color: _textColor, size: 24)),
                ),
              ),
            ),
          if (_autoScrollActive)
            Positioned(
              top: _isFullscreen ? 14 : 64, right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: _accentGreen, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8)]),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  InkWell(
                    onTap: () => setState(() => _autoScrollSpeed = _autoScrollSpeed == 1.0 ? 1.8 : (_autoScrollSpeed == 1.8 ? 0.6 : 1.0)),
                    child: Text('${_autoScrollSpeed}x', style: _s.getLatinStyle(size: 12.5, weight: FontWeight.w800, color: Colors.white)),
                  ),
                  const SizedBox(width: 8),
                  InkWell(onTap: _toggleAutoScroll, child: const Icon(Icons.close, color: Colors.white, size: 18)),
                ]),
              ),
            ),
          if (_isFullscreen)
            Positioned(
              top: 10, right: 12,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: 0.35)),
                icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
                onPressed: () => setState(() => _isFullscreen = false),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _bottomIconBtn(IconData icon, int? badgeCount, VoidCallback onTap) => InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Stack(clipBehavior: Clip.none, children: [
            Icon(icon, size: 24, color: _textColor),
            if (badgeCount != null)
              Positioned(
                top: -5, right: -7,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: _subTextColor, borderRadius: BorderRadius.circular(10)),
                  child: Text('$badgeCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        ),
      );
}
```

Deneyip sonucu (özellikle 311. sayfadaki boşluk ve üst işaretlerin görünümünü) paylaşırsan, ince ayar gerekirse hemen yaparız.
