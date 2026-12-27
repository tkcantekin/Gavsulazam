import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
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
  const KuranScreen({super.key});

  @override
  State<KuranScreen> createState() => _KuranScreenState();
}

class _KuranScreenState extends State<KuranScreen> {
  static const int _totalPages = 604;
  final AudioPlayer _player = AudioPlayer();

  late PageController _pageCtrl;
  int _currentPage = 1;
  bool _isDinamik = false; // false: Mushaf, true: Dinamik
  String _zemin = 'kagit'; // kagit, beyaz, turkuaz, bordo
  bool _otoHatim = false;
  bool _secdeIkaz = true;
  bool _ekranAcik = true;
  double _arabicSize = 25.0;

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

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 0);
    _completeSub = _player.onPlayerComplete.listen((_) => _playNextAyah());
    _loadPrefs();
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
        _arabicSize = p.getDouble('kuran_arabic_size') ?? 25.0;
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
    _fetchPage(savedPage);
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
        return const Color(0xFFFFFFFF);
      case 'turkuaz':
        return const Color(0xFFEAF5F4);
      case 'bordo':
        return const Color(0xFFFAF0F1);
      default:
        return const Color(0xFFF3ECE0);
    }
  }

  Color get _cardColor {
    switch (_zemin) {
      case 'beyaz':
        return const Color(0xFFF5F5F5);
      case 'turkuaz':
        return const Color(0xFFDCECEB);
      case 'bordo':
        return const Color(0xFFF2E1E3);
      default:
        return const Color(0xFFE9E0CF);
    }
  }

  Color get _textColor => const Color(0xFF1F1C18);
  Color get _accentColor =>
      _zemin == 'bordo' ? const Color(0xFF8C2D38) : const Color(0xFF1F4E37);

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

          // Sûre başındaki ekstra besmele tekrarını temizle (Fatiha hariç)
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
            content: Text('Ses oynatılamadı. İnternet bağlantınızı kontrol edin.'),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFC5BBA8),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hafız Seç',
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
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
                      color: selected ? _accentColor : const Color(0xFF776E62),
                      size: 26,
                    ),
                    title: Text(
                      h.ad,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: selected ? _accentColor : _textColor,
                      ),
                    ),
                    subtitle: Text(
                      h.altBilgi,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: const Color(0xFF6B6257),
                      ),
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

  void _openFihristSheet() {
    String query = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = query.trim().toLowerCase();
          final currentCuz = _cuzForPage(_currentPage).no;
          final currentSure = _sureForPage(_currentPage).no;

          // Sayfa numarası veya sure:ayet girişi kontrolü
          final pageDirect = int.tryParse(q);
          final colonMatch = RegExp(r'^(\d+):(\d+)$').firstMatch(q);

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.88,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC5BBA8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 14, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fihrist',
                        style: GoogleFonts.lora(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: _textColor,
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: _cardColor,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: Icon(Icons.close, color: _textColor),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Sûre, cüz, sayfa ya da 2:255',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: _cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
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
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: ListTile(
                      tileColor: _accentColor.withValues(alpha: 0.1),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      leading: Icon(Icons.menu_book, color: _accentColor),
                      title: Text('Sayfa $pageDirect sayfasına git',
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              color: _accentColor)),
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
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: ListTile(
                          tileColor: _accentColor.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          leading: Icon(Icons.bookmark, color: _accentColor),
                          title: Text(
                              '${s.ad} Sûresi (Sayfa ${s.baslangicSayfa})',
                              style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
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
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          children: kuranSureleri
                              .where((s) =>
                                  s.ad.toLowerCase().contains(q) ||
                                  '${s.no}'.contains(q))
                              .map((s) => _fihristSureRow(
                                  s, s.no == currentSure, () {
                                    Navigator.pop(ctx);
                                    _goToPage(s.baslangicSayfa);
                                  }))
                              .toList(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            letterSpacing: 0.8,
                                            fontWeight: FontWeight.w800,
                                            color: isCurrentCuz
                                                ? _accentColor
                                                : const Color(0xFF6B6257),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Container(
                                            height: 1,
                                            color: const Color(0xFFE0D6C3),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Sayfa ${c.baslangicSayfa}',
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            color: const Color(0xFF6B6257),
                                          ),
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
                                          left: 16, bottom: 10),
                                      child: Text(
                                        '↪  ${c.aciklama}',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: const Color(0xFF6B6257),
                                        ),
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

  Widget _fihristSureRow(SureBilgi s, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '${s.no}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: active ? _accentColor : const Color(0xFF7B7266),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.ad,
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: active ? _accentColor : _textColor,
                    ),
                  ),
                  Text(
                    '${s.tur} • ${s.ayetSayisi} âyet',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: const Color(0xFF6B6257),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              s.arapca,
              style: GoogleFonts.scheherazadeNew(
                fontSize: 22,
                color: const Color(0xFF5D544A),
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 30,
              child: Text(
                '${s.baslangicSayfa}',
                textAlign: TextAlign.right,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: const Color(0xFF7B7266),
                ),
              ),
            ),
          ],
        ),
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
              '${cuz.no}. Cüz (${cuz.baslangicSayfa}-$endPage) çevrimdışı için indiriliyor...'),
        ),
      );
    }
    for (int p = cuz.baslangicSayfa; p <= endPage; p++) {
      await _fetchPage(p);
    }
    if (mounted) {
      setState(() => _downloadingJuz = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${cuz.no}. Cüz indirildi! İnternetsiz okuyabilirsiniz.')),
      );
    }
  }

  void _openOkumaDuasiDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bgColor,
        title: Text(
          'Kur\'an-ı Kerim Okuma Duâsı',
          style: GoogleFonts.lora(fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Okumaya Başlarken:\n'
            '"Eûzü billâhi mineş-şeytânir-racîm. Bismillâhir-rahmânir-rahîm.\n'
            'Allâhümme bil-hakkı enzeltehû ve bil-hakkı nezel. Allâhümme azzim rağbetî fîhi vec’alhu nûran libasarî ve şifâen lisadrî..."\n\n'
            'Hatim / Okuma Bitirince:\n'
            '"Sadakallâhül-azîm. Allâhümme’rhamnî bil-Kur’ân vec’alhü lî imâmen ve nûran ve hüden ve rahmeh."',
            style: GoogleFonts.inter(fontSize: 14, height: 1.55),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void upd(VoidCallback fn) {
            setState(fn);
            setModalState(() {});
            _saveSettings();
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC5BBA8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Okuma ayarları',
                      style: GoogleFonts.lora(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: _textColor,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: _cardColor,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(Icons.close, color: _textColor),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _zeminSecenek('kagit', 'Kâğıt', const Color(0xFFF3ECE0),
                        () => upd(() => _zemin = 'kagit')),
                    _zeminSecenek('beyaz', 'Beyaz', const Color(0xFFFFFFFF),
                        () => upd(() => _zemin = 'beyaz')),
                    _zeminSecenek('turkuaz', 'Turkuaz', const Color(0xFFEAF5F4),
                        () => upd(() => _zemin = 'turkuaz')),
                    _zeminSecenek('bordo', 'Bordo', const Color(0xFFFAF0F1),
                        () => upd(() => _zemin = 'bordo')),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _modKart(
                        icon: Icons.menu_book_outlined,
                        title: 'Mushaf',
                        sub: 'Basılı sayfa',
                        active: !_isDinamik,
                        onTap: () => upd(() => _isDinamik = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _modKart(
                        icon: Icons.article_outlined,
                        title: 'Dinamik',
                        sub: 'Akan metin',
                        active: _isDinamik,
                        onTap: () => upd(() => _isDinamik = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('Yazı Boyutu',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                    Expanded(
                      child: Slider(
                        min: 18,
                        max: 34,
                        activeColor: _accentColor,
                        value: _arabicSize,
                        onChanged: (v) => upd(() => _arabicSize = v),
                      ),
                    ),
                    Text('${_arabicSize.round()}',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Otomatik hatime işle',
                      style: GoogleFonts.inter(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  subtitle: Text('Okunan sayfa kendiliğinden işlenir',
                      style: GoogleFonts.inter(
                          fontSize: 12.5, color: const Color(0xFF6B6257))),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _otoHatim,
                  onChanged: (v) => upd(() => _otoHatim = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Secde âyeti ikazı',
                      style: GoogleFonts.inter(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  subtitle: Text('Okurken kısa hatırlatma',
                      style: GoogleFonts.inter(
                          fontSize: 12.5, color: const Color(0xFF6B6257))),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _secdeIkaz,
                  onChanged: (v) => upd(() => _secdeIkaz = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Ekran açık kalsın',
                      style: GoogleFonts.inter(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _accentColor,
                  value: _ekranAcik,
                  onChanged: (v) => upd(() => _ekranAcik = v),
                ),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _yuvarlakAksiyon(
                      icon: Icons.cloud_download_outlined,
                      label: _downloadingJuz ? 'İndiriliyor...' : 'İndir (Cüz)',
                      onTap: () {
                        Navigator.pop(ctx);
                        _downloadCurrentJuzOffline();
                      },
                    ),
                    _yuvarlakAksiyon(
                      icon: Icons.menu_book_outlined,
                      label: 'Okuma duası',
                      onTap: () {
                        Navigator.pop(ctx);
                        _openOkumaDuasiDialog();
                      },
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? _textColor : const Color(0xFFD5CCB9),
                width: active ? 2.5 : 1,
              ),
            ),
            child: active ? Icon(Icons.check, color: _textColor) : null,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: _textColor,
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardColor.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? _accentColor : const Color(0xFFD5CCB9),
            width: active ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: active ? _accentColor : const Color(0xFF6B6257)),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: active ? _accentColor : _textColor,
                  ),
                ),
                Text(
                  sub,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF6B6257),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _yuvarlakAksiyon({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFCFC5B2)),
            ),
            child: Icon(icon, color: _textColor),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.inter(fontSize: 13)),
        ],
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
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${a.surahName} Sûresi • ${a.noInSurah}. Âyet',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _accentColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              a.arabic,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.amiriQuran(fontSize: 23, color: _textColor),
            ),
            if (a.turkish.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                a.turkish,
                style: GoogleFonts.inter(
                    fontSize: 14.5, height: 1.5, color: _textColor),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                foregroundColor: Colors.white,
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
      if (a.noInSurah == 1 && a.surahNo != 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFC8A951).withValues(alpha: 0.6)),
              ),
              child: Column(
                children: [
                  Text(
                    '${a.surahName} Sûresi',
                    style: GoogleFonts.lora(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _accentColor,
                    ),
                  ),
                  if (a.surahNo != 9)
                    Text(
                      'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.amiriQuran(
                        fontSize: _arabicSize - 2,
                        color: _textColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }

      spans.add(
        TextSpan(
          text: '${a.arabic} ',
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showAyahMealDialog(a),
          style: GoogleFonts.amiriQuran(
            fontSize: _arabicSize,
            height: 2.05,
            color: _textColor,
            backgroundColor: isHighlighted
                ? const Color(0xFFD6B872).withValues(alpha: 0.52)
                : null,
          ),
        ),
      );
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            onTap: () => _showAyahMealDialog(a),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isHighlighted
                    ? _accentColor
                    : const Color(0xFF9F8446).withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: Text(
                _toArabicDigits(a.noInSurah),
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      );
      spans.add(const TextSpan(text: ' '));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        children: [
          if (_secdeIkaz && hasSajda)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Bu sayfada Secde Âyeti bulunmaktadır',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: ayahs.length,
      itemBuilder: (_, i) {
        final a = ayahs[i];
        final isHighlighted = _playingAyahGlobalNo == a.globalNo;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isHighlighted
                ? const Color(0xFFD6B872).withValues(alpha: 0.32)
                : _cardColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHighlighted ? _accentColor : const Color(0xFFD8CEBC),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${a.surahName} • ${a.noInSurah}',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _accentColor,
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      isHighlighted
                          ? Icons.volume_up_rounded
                          : Icons.play_circle_outline,
                      color: _accentColor,
                      size: 22,
                    ),
                    onPressed: () => _startAudioFromAyah(a, page),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                a.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiriQuran(
                  fontSize: _arabicSize,
                  height: 1.9,
                  color: _textColor,
                ),
              ),
              if (a.turkish.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  a.turkish,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    height: 1.5,
                    color: const Color(0xFF4F473E),
                  ),
                ),
              ],
            ],
          ),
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
            // ÜST BAŞLIK
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 8, 4),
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
                          style: GoogleFonts.lora(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _textColor,
                          ),
                        ),
                        Text(
                          'Cüz ${cuz.no} • Sayfa $_currentPage',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: const Color(0xFF6B6257),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(12),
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
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: !_isDinamik
                                  ? _bgColor
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(Icons.menu_book_outlined,
                                size: 19, color: _textColor),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() => _isDinamik = true);
                            _saveSettings();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color:
                                  _isDinamik ? _bgColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(Icons.article_outlined,
                                size: 19, color: _textColor),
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
                    icon: Icon(Icons.settings_outlined, color: _textColor),
                    onPressed: _openOkumaAyarlariSheet,
                  ),
                ],
              ),
            ),

            // MUSHAF / DİNAMİK SAYFA GÖVDESİ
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

            // OYNATICI ÇUBUĞU (AKTİFSE)
            if (_isPlaying)
              Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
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
                        style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.w700),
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

            // SAYFA KAYDIRMA ÇUBUĞU
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7),
                      ),
                      child: Slider(
                        min: 1,
                        max: _totalPages.toDouble(),
                        activeColor: _accentColor,
                        inactiveColor: const Color(0xFFD5CCB9),
                        value: _currentPage.toDouble(),
                        onChanged: (v) => _goToPage(v.round()),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ALT MENÜ (FİHRİST / DİNLE / YER İMİ / HATİME İŞLE)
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
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? _accentColor : const Color(0xFF4F473E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// KURAN DOSYASI SONU
