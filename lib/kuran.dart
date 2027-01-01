import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar.dart';
import 'kuran_veri.dart';

class _KuranAyet {
  final int globalNo;
  final int noInSurah;
  final int surahNo;
  final String surahName;
  final String arabic;
  final String turkish;
  final bool hasSajda;

  const _KuranAyet({
    required this.globalNo,
    required this.noInSurah,
    required this.surahNo,
    required this.surahName,
    required this.arabic,
    required this.turkish,
    required this.hasSajda,
  });
}

class KuranScreen extends StatefulWidget {
  final AppSettings settings;
  final String? initialSheet;
  const KuranScreen({super.key, required this.settings, this.initialSheet});

  @override
  State<KuranScreen> createState() => _KuranScreenState();
}

class _KuranScreenState extends State<KuranScreen> {
  static const int _totalPages = 604;
  static const String _diyanetFontFamily = 'DiyanetShaikhHamdullah';
  static const String _diyanetFontUrl =
      'https://kuran.diyanet.gov.tr/fonts/ShaikhHamdullahMushaf.ttf';
  static bool _fontLoadedGlobally = false;

  static final RegExp _lafzatullahReg = RegExp(
    r'^[وفبتأك]*[ال]ل[َّٰ]+ه[َُِ]?(?:مَّ)?[ۖۗۚۛۘۙۜ]*$',
  );
  static final RegExp _secavendOnlyReg = RegExp(r'^[ۖۗۚۛۘۙۜ]+$');

  final AudioPlayer _player = AudioPlayer();

  late PageController _pageCtrl;
  int _currentPage = 1;
  bool _isDinamik = false;
  String _zemin = 'beyaz';
  bool _otoHatim = false;
  bool _secdeIkaz = true;
  bool _ekranAcik = true;
  double _arabicSize = 26.0;
  bool _diyanetFontLoaded = _fontLoadedGlobally;

  String _hafizId = 'ar.alafasy';
  bool _isPlaying = false;
  bool _isAudioLoading = false;
  int? _playingAyahGlobalNo;
  List<_KuranAyet> _playingPageAyahs = [];
  int _playingPageIndex = 0;
  Map<int, String> _pageAudioUrls = {};
  StreamSubscription<void>? _completeSub;

  final Map<int, List<_KuranAyet>> _pageCache = {};
  final Set<int> _loadingPages = {};
  List<int> _bookmarks = [];
  Set<int> _hatimPages = {};
  bool _downloadingJuz = false;

  AppSettings get _s => widget.settings;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
    _completeSub = _player.onPlayerComplete.listen((_) => _playNextAyah());
    _loadDiyanetFont();
    _loadPrefs().then((_) {
      if (!mounted) return;
      if (widget.initialSheet == 'fihrist') {
        WidgetsBinding.instance.addPostFrameCallback((_) => _openFihristSheet());
      } else if (widget.initialSheet == 'hafiz') {
        WidgetsBinding.instance.addPostFrameCallback((_) => _openHafizSheet());
      }
    });
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _player.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDiyanetFont() async {
    if (_fontLoadedGlobally) {
      if (mounted) setState(() => _diyanetFontLoaded = true);
      return;
    }
    try {
      final loader = FontLoader(_diyanetFontFamily);

      // 1. Yerel asset varsa önce oradan yükle
      try {
        final assetData =
            await rootBundle.load('assets/fonts/ShaikhHamdullahMushaf.ttf');
        loader.addFont(Future.value(assetData));
        await loader.load();
        _fontLoadedGlobally = true;
        if (mounted) setState(() => _diyanetFontLoaded = true);
        return;
      } catch (_) {}

      // 2. Cihaz önbelleğinden veya Diyanet sunucusundan yükle
      final prefs = await SharedPreferences.getInstance();
      final cachedB64 = prefs.getString('diyanet_shaikh_hamdullah_ttf_b64');
      Uint8List? bytes;

      if (cachedB64 != null && cachedB64.isNotEmpty) {
        bytes = base64Decode(cachedB64);
      } else {
        final res = await http
            .get(Uri.parse(_diyanetFontUrl))
            .timeout(const Duration(seconds: 15));
        if (res.statusCode == 200 && res.bodyBytes.length > 10000) {
          bytes = res.bodyBytes;
          await prefs.setString(
            'diyanet_shaikh_hamdullah_ttf_b64',
            base64Encode(bytes),
          );
        }
      }

      if (bytes != null) {
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        _fontLoadedGlobally = true;
        if (mounted) setState(() => _diyanetFontLoaded = true);
      }
    } catch (_) {}
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    final savedPage = (p.getInt('kuran_last_page') ?? 1).clamp(1, _totalPages);
    final bmRaw = p.getString('kuran_bookmarks');
    final hatimRaw = p.getString('kuran_hatim_pages');

    if (mounted) {
      setState(() {
        _currentPage = savedPage;
        _isDinamik = p.getBool('kuran_dinamik') ?? false;
        _zemin = p.getString('kuran_zemin_v2') ?? 'beyaz';
        _otoHatim = p.getBool('kuran_oto_hatim') ?? false;
        _secdeIkaz = p.getBool('kuran_secde_ikaz') ?? true;
        _ekranAcik = p.getBool('kuran_ekran_acik') ?? true;
        _arabicSize = (p.getDouble('kuran_arabic_size') ?? 26.0).clamp(20, 34);
        _hafizId = p.getString('kuran_hafiz') ?? 'ar.alafasy';
        if (bmRaw != null) _bookmarks = List<int>.from(jsonDecode(bmRaw));
        if (hatimRaw != null) {
          _hatimPages = Set<int>.from(jsonDecode(hatimRaw));
        }
      });
      if (savedPage > 1 && _pageCtrl.hasClients) {
        _pageCtrl.jumpToPage(savedPage - 1);
      } else {
        _pageCtrl.dispose();
        _pageCtrl = PageController(initialPage: savedPage - 1);
        setState(() {});
      }
    }
    await _fetchPage(savedPage);
  }

  Future<void> _saveSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('kuran_last_page', _currentPage);
    await p.setBool('kuran_dinamik', _isDinamik);
    await p.setString('kuran_zemin_v2', _zemin);
    await p.setBool('kuran_oto_hatim', _otoHatim);
    await p.setBool('kuran_secde_ikaz', _secdeIkaz);
    await p.setBool('kuran_ekran_acik', _ekranAcik);
    await p.setDouble('kuran_arabic_size', _arabicSize);
    await p.setString('kuran_hafiz', _hafizId);
  }

  Color get _bgColor {
    switch (_zemin) {
      case 'kagit':
        return const Color(0xFFF6F1E7);
      case 'turkuaz':
        return const Color(0xFFEDF5F4);
      case 'bordo':
        return const Color(0xFFFAF3F4);
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  Color get _cardColor {
    switch (_zemin) {
      case 'kagit':
        return const Color(0xFFECE4D5);
      case 'turkuaz':
        return const Color(0xFFDFECEA);
      case 'bordo':
        return const Color(0xFFF2E6E8);
      default:
        return const Color(0xFFF3F4F2);
    }
  }

  Color get _borderColor {
    switch (_zemin) {
      case 'kagit':
        return const Color(0xFFD9CEBA);
      case 'turkuaz':
        return const Color(0xFFC8DDD9);
      case 'bordo':
        return const Color(0xFFE2CFD2);
      default:
        return const Color(0xFFE3E5E1);
    }
  }

  Color get _textColor => const Color(0xFF181818);
  Color get _mutedColor => const Color(0xFF666666);
  Color get _accentColor =>
      _zemin == 'bordo' ? const Color(0xFF7D2933) : const Color(0xFF0E7C61);
  Color get _lafzatullahColor => const Color(0xFFA31D36);
  Color get _secavendColor => const Color(0xFFC62828);
  Color get _surahBorderColor => const Color(0xFFD5A0B3);

  TextStyle _diyanetArabicStyle({
    required double size,
    double height = 2.05,
    Color? color,
    Color? backgroundColor,
  }) {
    return _s
        .getArabicStyle(
          size: size,
          height: height,
          color: color ?? _textColor,
          backgroundColor: backgroundColor,
        )
        .copyWith(
          fontFamily: _diyanetFontLoaded ? _diyanetFontFamily : null,
          fontFamilyFallback: const [
            'Lateef',
            'Scheherazade New',
            'Noto Naskh Arabic',
            'Amiri Quran',
            'Geeza Pro',
            'sans-serif',
          ],
          wordSpacing: 2.0,
          letterSpacing: 0.0,
        );
  }

  CuzBilgi _cuzForPage(int page) {
    CuzBilgi res = kuranCuzleri.first;
    for (final c in kuranCuzleri) {
      if (c.baslangicSayfa <= page) res = c;
    }
    return res;
  }

  SureBilgi _sureForPage(int page) {
    SureBilgi res = kuranSureleri.first;
    for (final s in kuranSureleri) {
      if (s.baslangicSayfa <= page) res = s;
    }
    return res;
  }

  String _sureTrAd(int surahNo) {
    if (surahNo >= 1 && surahNo <= kuranSureleri.length) {
      return kuranSureleri[surahNo - 1].ad;
    }
    return 'Sûre $surahNo';
  }

  String _stripLeadingBasmala(String text) {
    const basmalalar = [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
      'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
    ];
    for (final b in basmalalar) {
      if (text.startsWith(b)) {
        return text.substring(b.length).trim();
      }
    }
    return text;
  }

  Future<List<_KuranAyet>> _fetchPage(int page) async {
    if (_pageCache.containsKey(page)) return _pageCache[page]!;
    if (_loadingPages.contains(page)) return [];
    _loadingPages.add(page);

    try {
      final prefs = await SharedPreferences.getInstance();
      String? arRaw = prefs.getString('kuran_ar_simple_p$page');
      String? trRaw = prefs.getString('kuran_tr_p$page');

      if (arRaw == null) {
        final res = await http
            .get(Uri.parse(
                'https://api.alquran.cloud/v1/page/$page/quran-simple'))
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          arRaw = res.body;
          await prefs.setString('kuran_ar_simple_p$page', arRaw);
        }
      }

      if (trRaw == null) {
        final res = await http
            .get(Uri.parse('https://api.alquran.cloud/v1/page/$page/tr.diyanet'))
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          trRaw = res.body;
          await prefs.setString('kuran_tr_p$page', trRaw);
        }
      }

      if (arRaw != null) {
        final List arAyahs = jsonDecode(arRaw)['data']['ayahs'] as List;
        final List trAyahs =
            trRaw != null ? (jsonDecode(trRaw)['data']['ayahs'] as List) : [];

        final parsed = <_KuranAyet>[];
        for (int i = 0; i < arAyahs.length; i++) {
          final a = arAyahs[i];
          final trText =
              i < trAyahs.length ? (trAyahs[i]['text'] ?? '').toString() : '';
          final sNo = (a['surah']?['number'] as int?) ?? 1;
          var text = (a['text'] ?? '').toString().trim();
          final noInSurah = (a['numberInSurah'] as int?) ?? 1;

          if (noInSurah == 1 && sNo != 1 && sNo != 9) {
            text = _stripLeadingBasmala(text);
          }

          final sajdaVal = a['sajda'];
          final hasSajda = sajdaVal is Map || sajdaVal == true;

          parsed.add(_KuranAyet(
            globalNo: (a['number'] as int?) ?? 1,
            noInSurah: noInSurah,
            surahNo: sNo,
            surahName: _sureTrAd(sNo),
            arabic: text,
            turkish: trText.trim(),
            hasSajda: hasSajda,
          ));
        }
        _pageCache[page] = parsed;
        if (mounted) setState(() {});
        return parsed;
      }
    } catch (_) {
    } finally {
      _loadingPages.remove(page);
    }
    return [];
  }

  void _goToPage(int page) {
    final p = page.clamp(1, _totalPages);
    if (_pageCtrl.hasClients) {
      _pageCtrl.jumpToPage(p - 1);
    }
    setState(() => _currentPage = p);
    _fetchPage(p);
    _saveSettings();
  }

  Future<void> _onPageChanged(int index) async {
    final page = index + 1;
    setState(() => _currentPage = page);
    _fetchPage(page);
    if (page < _totalPages) _fetchPage(page + 1);
    if (_otoHatim) {
      _markHatim(page, silent: true);
    }
    await _saveSettings();
  }

  Future<void> _toggleBookmark() async {
    setState(() {
      if (_bookmarks.contains(_currentPage)) {
        _bookmarks.remove(_currentPage);
      } else {
        _bookmarks.add(_currentPage);
        _bookmarks.sort();
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setString('kuran_bookmarks', jsonEncode(_bookmarks));
  }

  Future<void> _markHatim(int page, {bool silent = false}) async {
    final already = _hatimPages.contains(page);
    setState(() {
      if (already && !silent) {
        _hatimPages.remove(page);
      } else {
        _hatimPages.add(page);
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setString('kuran_hatim_pages', jsonEncode(_hatimPages.toList()));

    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            already
                ? 'Sayfa $page hatimden çıkarıldı (${_hatimPages.length}/604).'
                : 'Sayfa $page hatime işlendi (${_hatimPages.length}/604).',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _startAudioFromAyah(_KuranAyet startAyah, int page) async {
    final ayahs = await _fetchPage(page);
    if (ayahs.isEmpty) return;

    setState(() {
      _isAudioLoading = true;
      _playingPageAyahs = ayahs;
      _playingPageIndex =
          ayahs.indexWhere((a) => a.globalNo == startAyah.globalNo);
      if (_playingPageIndex < 0) _playingPageIndex = 0;
    });

    await _loadAudioUrlsForPage(page);
    await _playCurrentIndex();
  }

  Future<void> _loadAudioUrlsForPage(int page) async {
    try {
      final res = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/page/$page/$_hafizId'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final List ayahs = jsonDecode(res.body)['data']['ayahs'] as List;
        final map = <int, String>{};
        for (final a in ayahs) {
          final gNo = a['number'] as int?;
          final url = (a['audio'] ?? '').toString();
          if (gNo != null && url.isNotEmpty) {
            map[gNo] = url;
          }
        }
        _pageAudioUrls = map;
      }
    } catch (_) {}
  }

  Future<void> _playCurrentIndex() async {
    if (_playingPageIndex < 0 ||
        _playingPageIndex >= _playingPageAyahs.length) {
      await _stopAudio();
      return;
    }

    final ayet = _playingPageAyahs[_playingPageIndex];
    final url = _pageAudioUrls[ayet.globalNo] ??
        'https://cdn.islamic.network/quran/audio/128/$_hafizId/${ayet.globalNo}.mp3';

    setState(() {
      _playingAyahGlobalNo = ayet.globalNo;
      _isPlaying = true;
      _isAudioLoading = true;
    });

    try {
      await _player.stop();
      await _player.play(UrlSource(url));
      if (mounted) setState(() => _isAudioLoading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _isAudioLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Ses oynatılamadı. İnternet bağlantınızı kontrol edin.'),
          ),
        );
      }
    }
  }

  Future<void> _playNextAyah() async {
    if (!_isPlaying) return;
    if (_playingPageIndex + 1 < _playingPageAyahs.length) {
      setState(() => _playingPageIndex++);
      await _playCurrentIndex();
    } else if (_currentPage < _totalPages) {
      final nextPage = _currentPage + 1;
      _goToPage(nextPage);
      final nextAyahs = await _fetchPage(nextPage);
      if (nextAyahs.isNotEmpty && _isPlaying) {
        setState(() {
          _playingPageAyahs = nextAyahs;
          _playingPageIndex = 0;
        });
        await _loadAudioUrlsForPage(nextPage);
        await _playCurrentIndex();
      } else {
        await _stopAudio();
      }
    } else {
      await _stopAudio();
    }
  }

  Future<void> _playPrevAyah() async {
    if (_playingPageIndex > 0) {
      setState(() => _playingPageIndex--);
      await _playCurrentIndex();
    }
  }

  Future<void> _stopAudio() async {
    await _player.stop();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _isAudioLoading = false;
        _playingAyahGlobalNo = null;
      });
    }
  }

  String _toArabicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => digits[int.parse(c)]).join();
  }

  /// Lafzatullah ve durak işaretlerini kırmızıya boyayan kelime bazlı ayrıştırıcı
  List<InlineSpan> _buildColoredArabicSpans(
    String text, {
    required double size,
    required double height,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) {
    final tokens = text.split(RegExp(r'\s+'));
    final spans = <InlineSpan>[];
    final recognizer = onTap != null ? (TapGestureRecognizer()..onTap = onTap) : null;

    for (int i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (token.isEmpty) continue;

      Color tokenColor = _textColor;
      if (_secavendOnlyReg.hasMatch(token)) {
        tokenColor = _secavendColor;
      } else if (_lafzatullahReg.hasMatch(token)) {
        tokenColor = _lafzatullahColor;
      }

      spans.add(
        TextSpan(
          text: i < tokens.length - 1 ? '$token ' : token,
          recognizer: recognizer,
          style: _diyanetArabicStyle(
            size: size,
            height: height,
            color: tokenColor,
            backgroundColor: backgroundColor,
          ),
        ),
      );
    }
    return spans;
  }

  Widget _buildSurahBanner(int surahNo) {
    final info = (surahNo >= 1 && surahNo <= kuranSureleri.length)
        ? kuranSureleri[surahNo - 1]
        : kuranSureleri.first;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: _bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _surahBorderColor, width: 1.4),
            ),
            child: Column(
              children: [
                Text(
                  'سُورَةُ ${info.arapca}',
                  textDirection: TextDirection.rtl,
                  style: _diyanetArabicStyle(
                    size: (_arabicSize - 2).clamp(20, 28),
                    height: 1.45,
                    color: _textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${info.ad} Sûresi  •  ${info.tur}  •  ${info.ayetSayisi} ayet',
                  style: _s.getLatinStyle(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: _mutedColor,
                  ),
                ),
              ],
            ),
          ),
          // Köşe baklavaları
          Positioned(top: -3, left: -3, child: _cornerDiamond()),
          Positioned(top: -3, right: -3, child: _cornerDiamond()),
          Positioned(bottom: -3, left: -3, child: _cornerDiamond()),
          Positioned(bottom: -3, right: -3, child: _cornerDiamond()),
        ],
      ),
    );
  }

  Widget _cornerDiamond() {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 7,
        height: 7,
        color: _surahBorderColor,
      ),
    );
  }

  Widget _buildBasmalaBanner() {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Center(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Text.rich(
            TextSpan(
              children: _buildColoredArabicSpans(
                'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                size: (_arabicSize - 3).clamp(18, 28),
                height: 1.65,
              ),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildAyahRozet(int noInSurah, bool isHighlighted, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        width: 28,
        height: 28,
        child: CustomPaint(
          painter: _ScallopedRosettePainter(
            color: isHighlighted ? _lafzatullahColor : _accentColor,
          ),
          child: Center(
            child: Text(
              _toArabicDigits(noInSurah),
              style: _s.getLatinStyle(
                size: noInSurah >= 100 ? 9.5 : 11,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openHafizSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: _borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hafız Seç',
                    style: _s.getLatinStyle(
                      size: 20,
                      weight: FontWeight.w700,
                      color: _textColor,
                    ),
                  ),
                  if (_isPlaying)
                    TextButton.icon(
                      onPressed: () {
                        _stopAudio();
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.stop_circle_outlined,
                          color: Colors.red),
                      label: const Text('Durdur',
                          style: TextStyle(color: Colors.red)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                itemCount: kuranHafizlari.length,
                itemBuilder: (_, i) {
                  final h = kuranHafizlari[i];
                  final selected = h.id == _hafizId;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    tileColor: selected
                        ? _accentColor.withValues(alpha: 0.08)
                        : Colors.transparent,
                    onTap: () async {
                      setState(() => _hafizId = h.id);
                      await _saveSettings();
                      if (ctx.mounted) Navigator.pop(ctx);
                      final ayahs = await _fetchPage(_currentPage);
                      if (ayahs.isNotEmpty) {
                        await _startAudioFromAyah(ayahs.first, _currentPage);
                      }
                    },
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected ? _accentColor : _mutedColor,
                      size: 22,
                    ),
                    title: Text(
                      h.ad,
                      style: _s.getLatinStyle(
                        size: 15.5,
                        weight: FontWeight.w700,
                        color: selected ? _accentColor : _textColor,
                      ),
                    ),
                    subtitle: Text(
                      h.altBilgi,
                      style: _s.getLatinStyle(size: 12.5, color: _mutedColor),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fihristSureRow(SureBilgi s, bool isCurrent, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isCurrent
              ? _accentColor.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${s.no}',
                style: _s.getLatinStyle(
                  size: 13,
                  weight: FontWeight.w700,
                  color: isCurrent ? _accentColor : _mutedColor,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.ad,
                    style: _s.getLatinStyle(
                      size: 15,
                      weight: FontWeight.w700,
                      color: isCurrent ? _accentColor : _textColor,
                    ),
                  ),
                  Text(
                    '${s.tur} • ${s.ayetSayisi} âyet',
                    style: _s.getLatinStyle(size: 12, color: _mutedColor),
                  ),
                ],
              ),
            ),
            Text(
              s.arapca,
              style: _diyanetArabicStyle(
                size: 19,
                height: 1.3,
                color: isCurrent ? _accentColor : _textColor,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              's. ${s.baslangicSayfa}',
              style: _s.getLatinStyle(size: 12.5, color: _mutedColor),
            ),
          ],
        ),
      ),
    );
  }

  void _openFihristSheet() {
    String query = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = query.trim().toLowerCase();
          final currentCuz = _cuzForPage(_currentPage).no;
          final currentSure = _sureForPage(_currentPage).no;

          final pageDirect = int.tryParse(q);
          final colonMatch = RegExp(r'^(\d+):(\d+)$').firstMatch(q);

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.86,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fihrist',
                        style: _s.getLatinStyle(
                          size: 22,
                          weight: FontWeight.w700,
                          color: _textColor,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: _textColor),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Sûre, cüz, sayfa ya da 2:255',
                      prefixIcon: Icon(Icons.search, color: _mutedColor),
                      filled: true,
                      fillColor: _cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                if (pageDirect != null &&
                    pageDirect >= 1 &&
                    pageDirect <= _totalPages)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                    child: ListTile(
                      tileColor: _accentColor.withValues(alpha: 0.1),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      leading: Icon(Icons.menu_book, color: _accentColor),
                      title: Text('Sayfa $pageDirect sayfasına git',
                          style: _s.getLatinStyle(
                              weight: FontWeight.w700, color: _accentColor)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _goToPage(pageDirect);
                      },
                    ),
                  ),
                if (colonMatch != null)
                  Builder(builder: (_) {
                    final sNo = int.tryParse(colonMatch.group(1)!) ?? 1;
                    if (sNo >= 1 && sNo <= 114) {
                      final s = kuranSureleri[sNo - 1];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                        child: ListTile(
                          tileColor: _accentColor.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          leading: Icon(Icons.bookmark, color: _accentColor),
                          title: Text(
                              '${s.ad} Sûresi (Sayfa ${s.baslangicSayfa})',
                              style: _s.getLatinStyle(
                                  weight: FontWeight.w700,
                                  color: _accentColor)),
                          onTap: () {
                            Navigator.pop(ctx);
                            _goToPage(s.baslangicSayfa);
                          },
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                const SizedBox(height: 8),
                Expanded(
                  child: q.isNotEmpty
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                          children: kuranSureleri
                              .where((s) =>
                                  s.ad.toLowerCase().contains(q) ||
                                  '${s.no}'.contains(q))
                              .map((s) =>
                                  _fihristSureRow(s, s.no == currentSure, () {
                                    Navigator.pop(ctx);
                                    _goToPage(s.baslangicSayfa);
                                  }))
                              .toList(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                          itemCount: kuranCuzleri.length,
                          itemBuilder: (_, idx) {
                            final c = kuranCuzleri[idx];
                            final nextStart = idx + 1 < kuranCuzleri.length
                                ? kuranCuzleri[idx + 1].baslangicSayfa
                                : 605;
                            final surahsInCuz = kuranSureleri
                                .where((s) =>
                                    s.baslangicSayfa >= c.baslangicSayfa &&
                                    s.baslangicSayfa < nextStart)
                                .toList();
                            final isCurrentCuz = c.no == currentCuz;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _goToPage(c.baslangicSayfa);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Row(
                                      children: [
                                        Text(
                                          '${c.no}. CÜZ',
                                          style: _s.getLatinStyle(
                                            size: 12,
                                            weight: FontWeight.w700,
                                            color: isCurrentCuz
                                                ? _accentColor
                                                : _mutedColor,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Container(
                                            height: 1,
                                            color: _borderColor,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Sayfa ${c.baslangicSayfa}',
                                          style: _s.getLatinStyle(
                                              size: 12, color: _mutedColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (surahsInCuz.isEmpty)
                                  InkWell(
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _goToPage(c.baslangicSayfa);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                          left: 12, bottom: 10),
                                      child: Text(
                                        c.aciklama,
                                        style: _s.getLatinStyle(
                                            size: 13.5, color: _mutedColor),
                                      ),
                                    ),
                                  )
                                else
                                  ...surahsInCuz.map(
                                    (s) => _fihristSureRow(
                                      s,
                                      s.no == currentSure,
                                      () {
                                        Navigator.pop(ctx);
                                        _goToPage(s.baslangicSayfa);
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _downloadCurrentJuzOffline() async {
    if (_downloadingJuz) return;
    final cuz = _cuzForPage(_currentPage);
    final nextIdx = kuranCuzleri.indexWhere((c) => c.no == cuz.no) + 1;
    final endPage = nextIdx < kuranCuzleri.length
        ? kuranCuzleri[nextIdx].baslangicSayfa - 1
        : 604;

    setState(() => _downloadingJuz = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${cuz.no}. Cüz (${cuz.baslangicSayfa}-$endPage) indiriliyor...'),
        ),
      );
    }
    for (int p = cuz.baslangicSayfa; p <= endPage; p++) {
      await _fetchPage(p);
    }
    if (mounted) {
      setState(() => _downloadingJuz = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('${cuz.no}. Cüz indirildi. İnternetsiz okuyabilirsiniz.')),
      );
    }
  }

  void _openOkumaDuasiDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Kur\'an-ı Kerim Okuma Duâsı',
          style: _s.getLatinStyle(size: 17.5, weight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Okumaya Başlarken:\n'
            '"Eûzü billâhi mineş-şeytânir-racîm. Bismillâhir-rahmânir-rahîm. '
            'Allâhümme bil-hakkı enzeltehû ve bil-hakkı nezel."\n\n'
            'Bitirince:\n'
            '"Sadakallâhül-azîm. Allâhümme’rhamnî bil-Kur’ân vec’alhü lî imâmen ve nûran ve hüden ve rahmeh."',
            style: _s.getLatinStyle(size: 14, height: 1.6),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Âmin'),
          ),
        ],
      ),
    );
  }

  void _openOkumaAyarlariSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void upd(VoidCallback fn) {
            setState(fn);
            setModalState(() {});
            _saveSettings();
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Okuma ayarları',
                      style: _s.getLatinStyle(
                        size: 20,
                        weight: FontWeight.w700,
                        color: _textColor,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: _textColor),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _zeminSecenek('beyaz', 'Beyaz', const Color(0xFFFFFFFF),
                        () => upd(() => _zemin = 'beyaz')),
                    _zeminSecenek('kagit', 'Kâğıt', const Color(0xFFF6F1E7),
                        () => upd(() => _zemin = 'kagit')),
                    _zeminSecenek('turkuaz', 'Turkuaz', const Color(0xFFEDF5F4),
                        () => upd(() => _zemin = 'turkuaz')),
                    _zeminSecenek('bordo', 'Bordo', const Color(0xFFFAF3F4),
                        () => upd(() => _zemin = 'bordo')),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _modKart(
                        icon: Icons.menu_book_outlined,
                        title: 'Mushaf',
                        sub: 'Sayfa akışı',
                        active: !_isDinamik,
                        onTap: () => upd(() => _isDinamik = false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _modKart(
                        icon: Icons.article_outlined,
                        title: 'Dinamik',
                        sub: 'Meal + âyet',
                        active: _isDinamik,
                        onTap: () => upd(() => _isDinamik = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _cardColor.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Text('Yazı Boyutu',
                          style: _s.getLatinStyle(
                              size: 13.5, weight: FontWeight.w700)),
                      Expanded(
                        child: Slider(
                          min: 20,
                          max: 34,
                          activeColor: _accentColor,
                          inactiveColor: _borderColor,
                          value: _arabicSize,
                          onChanged: (v) => upd(() => _arabicSize = v),
                        ),
                      ),
                      Text('${_arabicSize.round()}',
                          style: _s.getLatinStyle(
                              size: 13.5, weight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Otomatik hatime işle',
                      style: _s.getLatinStyle(
                          size: 14.5, weight: FontWeight.w600)),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _otoHatim,
                  onChanged: (v) => upd(() => _otoHatim = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Secde âyeti ikazı',
                      style: _s.getLatinStyle(
                          size: 14.5, weight: FontWeight.w600)),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _secdeIkaz,
                  onChanged: (v) => upd(() => _secdeIkaz = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Ekran açık kalsın',
                      style: _s.getLatinStyle(
                          size: 14.5, weight: FontWeight.w600)),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _ekranAcik,
                  onChanged: (v) => upd(() => _ekranAcik = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _textColor,
                          side: BorderSide(color: _borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _downloadCurrentJuzOffline();
                        },
                        icon: const Icon(Icons.cloud_download_outlined, size: 19),
                        label: Text(
                            _downloadingJuz ? 'İndiriliyor...' : 'Cüzü İndir'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _textColor,
                          side: BorderSide(color: _borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openOkumaDuasiDialog();
                        },
                        icon: const Icon(Icons.menu_book_outlined, size: 19),
                        label: const Text('Okuma Duası'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _zeminSecenek(
      String key, String label, Color color, VoidCallback onTap) {
    final active = _zemin == key;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? _accentColor : _borderColor,
                width: active ? 2.2 : 1,
              ),
            ),
            child: active ? Icon(Icons.check, size: 20, color: _accentColor) : null,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: _s.getLatinStyle(
              size: 12.5,
              weight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? _accentColor : _textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modKart({
    required IconData icon,
    required String title,
    required String sub,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: active ? _accentColor.withValues(alpha: 0.08) : _cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? _accentColor : _borderColor,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: active ? _accentColor : _mutedColor),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _s.getLatinStyle(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: active ? _accentColor : _textColor,
                  ),
                ),
                Text(
                  sub,
                  style: _s.getLatinStyle(size: 11.5, color: _mutedColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAyahMealDialog(_KuranAyet a) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${a.surahName} Sûresi • ${a.noInSurah}. Âyet',
              style: _s.getLatinStyle(
                size: 14.5,
                weight: FontWeight.w700,
                color: _accentColor,
              ),
            ),
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text.rich(
                TextSpan(
                  children: _buildColoredArabicSpans(
                    a.arabic,
                    size: 24,
                    height: 1.9,
                  ),
                ),
                textAlign: TextAlign.right,
              ),
            ),
            if (a.turkish.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                a.turkish,
                style:
                    _s.getLatinStyle(size: 14.5, height: 1.55, color: _textColor),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _startAudioFromAyah(a, _currentPage);
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Bu Âyetten Dinle'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMushafPage(int page, List<_KuranAyet> ayahs) {
    final hasSajda = ayahs.any((a) => a.hasSajda);
    final spans = <InlineSpan>[];

    for (final a in ayahs) {
      final isHighlighted = _playingAyahGlobalNo == a.globalNo;
      if (a.noInSurah == 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _buildSurahBanner(a.surahNo),
          ),
        );
        if (a.surahNo != 1 && a.surahNo != 9) {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _buildBasmalaBanner(),
            ),
          );
        }
      }

      spans.addAll(
        _buildColoredArabicSpans(
          a.arabic,
          size: _arabicSize,
          height: 2.08,
          backgroundColor:
              isHighlighted ? _accentColor.withValues(alpha: 0.14) : null,
          onTap: () => _showAyahMealDialog(a),
        ),
      );
      spans.add(const TextSpan(text: ' '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _buildAyahRozet(
            a.noInSurah,
            isHighlighted,
            () => _showAyahMealDialog(a),
          ),
        ),
      );
      spans.add(const TextSpan(text: ' '));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        children: [
          if (_secdeIkaz && hasSajda)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _accentColor.withValues(alpha: 0.25)),
              ),
              child: Text(
                'Secde âyeti',
                style: _s.getLatinStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: _accentColor,
                ),
              ),
            ),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text.rich(
              TextSpan(children: spans),
              textAlign: TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDinamikPage(int page, List<_KuranAyet> ayahs) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
      itemCount: ayahs.length,
      itemBuilder: (_, i) {
        final a = ayahs[i];
        final isHighlighted = _playingAyahGlobalNo == a.globalNo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (a.noInSurah == 1) ...[
              _buildSurahBanner(a.surahNo),
              if (a.surahNo != 1 && a.surahNo != 9) _buildBasmalaBanner(),
            ],
            InkWell(
              onTap: () => _startAudioFromAyah(a, page),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? _accentColor.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: _buildColoredArabicSpans(
                                  a.arabic,
                                  size: _arabicSize,
                                  height: 1.95,
                                ),
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildAyahRozet(
                            a.noInSurah,
                            isHighlighted,
                            () => _startAudioFromAyah(a, page),
                          ),
                        ],
                      ),
                    ),
                    if (a.turkish.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${a.noInSurah}. ',
                              style: _s.getLatinStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: _textColor,
                              ),
                            ),
                            TextSpan(
                              text: a.turkish,
                              style: _s.getLatinStyle(
                                size: 14.5,
                                height: 1.55,
                                color: _textColor.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: _borderColor.withValues(alpha: 0.7)),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cuz = _cuzForPage(_currentPage);
    final sure = _sureForPage(_currentPage);
    final isBookmarked = _bookmarks.contains(_currentPage);
    final isHatim = _hatimPages.contains(_currentPage);

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: _textColor),
                    onPressed: () {
                      _stopAudio();
                      Navigator.pop(context);
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sure.ad} Sûresi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _s.getLatinStyle(
                            size: 17,
                            weight: FontWeight.w700,
                            color: _textColor,
                          ),
                        ),
                        Text(
                          'Cüz ${cuz.no} • Sayfa $_currentPage',
                          style:
                              _s.getLatinStyle(size: 12, color: _mutedColor),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() => _isDinamik = false);
                            _saveSettings();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color:
                                  !_isDinamik ? _bgColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(Icons.menu_book_outlined,
                                size: 18,
                                color: !_isDinamik ? _accentColor : _mutedColor),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() => _isDinamik = true);
                            _saveSettings();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color:
                                  _isDinamik ? _bgColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(Icons.article_outlined,
                                size: 18,
                                color: _isDinamik ? _accentColor : _mutedColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Okuma Duâsı',
                    icon: Icon(Icons.school_outlined, color: _textColor),
                    onPressed: _openOkumaDuasiDialog,
                  ),
                  IconButton(
                    tooltip: 'Okuma Ayarları',
                    icon: Icon(Icons.tune_rounded, color: _textColor),
                    onPressed: _openOkumaAyarlariSheet,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: _borderColor),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _totalPages,
                onPageChanged: _onPageChanged,
                itemBuilder: (_, idx) {
                  final p = idx + 1;
                  final ayahs = _pageCache[p];
                  if (ayahs == null) {
                    _fetchPage(p);
                    return Center(
                      child: CircularProgressIndicator(color: _accentColor),
                    );
                  }
                  return _isDinamik
                      ? _buildDinamikPage(p, ayahs)
                      : _buildMushafPage(p, ayahs);
                },
              ),
            ),
            if (_isPlaying)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    if (_isAudioLoading)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _accentColor),
                      )
                    else
                      Icon(Icons.graphic_eq, color: _accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        kuranHafizlari
                            .firstWhere((h) => h.id == _hafizId,
                                orElse: () => kuranHafizlari.first)
                            .ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _s.getLatinStyle(
                            size: 13, weight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous),
                      onPressed: _playPrevAyah,
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next),
                      onPressed: _playNextAyah,
                    ),
                    IconButton(
                      icon: const Icon(Icons.stop_circle_outlined,
                          color: Colors.red),
                      onPressed: _stopAudio,
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                ),
                child: Slider(
                  min: 1,
                  max: _totalPages.toDouble(),
                  activeColor: _accentColor,
                  inactiveColor: _borderColor,
                  value: _currentPage.toDouble(),
                  onChanged: (v) => _goToPage(v.round()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _altButon(Icons.list, 'Fihrist', false, _openFihristSheet),
                  _altButon(
                    _isPlaying ? Icons.graphic_eq : Icons.headphones_outlined,
                    'Dinle',
                    _isPlaying,
                    _openHafizSheet,
                  ),
                  _altButon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    'Yer İmi',
                    isBookmarked,
                    _toggleBookmark,
                  ),
                  _altButon(
                    isHatim ? Icons.done_all : Icons.done,
                    'Hatime İşle',
                    isHatim,
                    () => _markHatim(_currentPage),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _altButon(
      IconData icon, String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: active ? _accentColor : _textColor),
            const SizedBox(height: 3),
            Text(
              label,
              style: _s.getLatinStyle(
                size: 12,
                weight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? _accentColor : _mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScallopedRosettePainter extends CustomPainter {
  final Color color;
  const _ScallopedRosettePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = size.width / 2;
    final innerR = outerR * 0.80;
    const lobes = 10;

    final path = Path();
    for (int i = 0; i < lobes * 2; i++) {
      final angle = (i * math.pi) / lobes - math.pi / 2;
      final r = i.isEven ? outerR : innerR;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScallopedRosettePainter oldDelegate) =>
      oldDelegate.color != color;
}
