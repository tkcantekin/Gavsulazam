import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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
  final AudioPlayer _player = AudioPlayer();

  late PageController _pageCtrl;
  int _currentPage = 1;
  bool _isDinamik = false;
  String _zemin = 'kagit';
  bool _otoHatim = false;
  bool _secdeIkaz = true;
  bool _ekranAcik = true;
  double _arabicSize = 26.0;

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

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    final savedPage = (p.getInt('kuran_last_page') ?? 1).clamp(1, _totalPages);
    final bmRaw = p.getString('kuran_bookmarks');
    final hatimRaw = p.getString('kuran_hatim_pages');

    if (mounted) {
      setState(() {
        _currentPage = savedPage;
        _isDinamik = p.getBool('kuran_dinamik') ?? false;
        _zemin = p.getString('kuran_zemin') ?? 'kagit';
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
    await p.setString('kuran_zemin', _zemin);
    await p.setBool('kuran_oto_hatim', _otoHatim);
    await p.setBool('kuran_secde_ikaz', _secdeIkaz);
    await p.setBool('kuran_ekran_acik', _ekranAcik);
    await p.setDouble('kuran_arabic_size', _arabicSize);
    await p.setString('kuran_hafiz', _hafizId);
  }

  Color get _bgColor {
    switch (_zemin) {
      case 'beyaz':
        return const Color(0xFFFCFCFA);
      case 'turkuaz':
        return const Color(0xFFEDF5F4);
      case 'bordo':
        return const Color(0xFFFAF3F4);
      default:
        return const Color(0xFFF6F1E7);
    }
  }

  Color get _cardColor {
    switch (_zemin) {
      case 'beyaz':
        return const Color(0xFFF2F3F0);
      case 'turkuaz':
        return const Color(0xFFDFECEA);
      case 'bordo':
        return const Color(0xFFF2E6E8);
      default:
        return const Color(0xFFECE4D5);
    }
  }

  Color get _borderColor {
    switch (_zemin) {
      case 'beyaz':
        return const Color(0xFFE0E2DC);
      case 'turkuaz':
        return const Color(0xFFC8DDD9);
      case 'bordo':
        return const Color(0xFFE2CFD2);
      default:
        return const Color(0xFFD9CEBA);
    }
  }

  Color get _textColor => const Color(0xFF1C1915);
  Color get _mutedColor => const Color(0xFF6B6257);
  Color get _accentColor =>
      _zemin == 'bordo' ? const Color(0xFF7D2933) : const Color(0xFF1B4D3E);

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

  Future<List<_KuranAyet>> _fetchPage(int page) async {
    if (_pageCache.containsKey(page)) return _pageCache[page]!;
    if (_loadingPages.contains(page)) return [];
    _loadingPages.add(page);

    try {
      final prefs = await SharedPreferences.getInstance();
      String? arRaw = prefs.getString('kuran_ar_p$page');
      String? trRaw = prefs.getString('kuran_tr_p$page');

      if (arRaw == null) {
        final res = await http
            .get(Uri.parse(
                'https://api.alquran.cloud/v1/page/$page/quran-uthmani'))
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          arRaw = res.body;
          await prefs.setString('kuran_ar_p$page', arRaw);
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
            const bsm1 = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
            const bsm2 = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
            if (text.startsWith(bsm1)) {
              text = text.substring(bsm1.length).trim();
            } else if (text.startsWith(bsm2)) {
              text = text.substring(bsm2.length).trim();
            }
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
                ? 'Sayfa $page hatimden çıkarıldı (${_hatimPages.length}/604).' : 'Sayfa$page hatime işlendi (${_hatimPages.length}/604).',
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
                    '${s.tur} •${s.ayetSayisi} âyet',
                    style: _s.getLatinStyle(size: 12, color: _mutedColor),
                  ),
                ],
              ),
            ),
            Text(
              s.arapca,
              style: _s.getArabicStyle(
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
                
