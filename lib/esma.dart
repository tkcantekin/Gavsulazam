import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar.dart';
import 'esma_veri.dart';

class EsmaListeEkrani extends StatefulWidget {
  final AppSettings settings;
  final String baslik;
  final List<EsmaModel> items;
  final String storageKey;
  final bool yanYanaDuzen;
  final bool is1001Esma;

  const EsmaListeEkrani({
    super.key,
    required this.settings,
    required this.baslik,
    required this.items,
    required this.storageKey,
    required this.yanYanaDuzen,
    this.is1001Esma = false,
  });

  @override
  State<EsmaListeEkrani> createState() => _EsmaListeEkraniState();
}

class _EsmaListeEkraniState extends State<EsmaListeEkrani> {
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  late List<EsmaModel> _items;
  String _query = '';
  int? _bookmarkedSira;
  bool _loading1001 = false;

  @override
  void initState() {
    super.initState();
    _items = List<EsmaModel>.from(widget.items);
    _loadBookmark();
    if (widget.is1001Esma) {
      _loadOrFetch1001Esma();
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(widget.storageKey);
    if (mounted) {
      setState(() => _bookmarkedSira = saved);
    }
  }

  Future<void> _loadOrFetch1001Esma({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('esma_1001_full_cache_v1');

    if (!forceRefresh) {
      final cachedRaw = prefs.getString('esma_1001_full_cache_v2');
      if (cachedRaw != null) {
        final decoded = _decodeCachedList(cachedRaw);
        if (decoded.length > 200) {
          if (mounted) setState(() => _items = decoded);
          return;
        }
      }
    }

    if (mounted) setState(() => _loading1001 = true);
    try {
      final res = await http
          .get(Uri.parse(
              'https://raw.githubusercontent.com/alperenugus/Cevsen/main/Cevsen.json'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode == 200) {
        final parsed = _parseCevsenDataset(jsonDecode(res.body));
        if (parsed.length > 200) {
          final encoded = jsonEncode(parsed
              .map((e) => {
                    'sira': e.sira,
                    'arapca': e.arapca,
                    'turkce': e.turkce,
                    'anlam': e.anlam,
                  })
              .toList());
          await prefs.setString('esma_1001_full_cache_v2', encoded);
          if (mounted) setState(() => _items = parsed);
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading1001 = false);
    }
  }

  List<EsmaModel> _decodeCachedList(String raw) {
    try {
      final List list = jsonDecode(raw) as List;
      return list
          .map((e) => EsmaModel(
                sira: (e['sira'] as int?) ?? 1,
                arapca: (e['arapca'] ?? '').toString(),
                turkce: (e['turkce'] ?? '').toString(),
                anlam: (e['anlam'] ?? '').toString(),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  String _turkishUpper(String input) {
    return input.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  bool _isRefrainOrIntro(String tr, String ar, String mn) {
    final lt = tr.toLowerCase().trim();
    final lm = mn.toLowerCase().trim();
    final la = ar.trim();

    if (lt.startsWith('yâ ') ||
        lt.startsWith('ya ') ||
        la.startsWith('يَا') ||
        la.startsWith('يا')) {
      return false;
    }

    if (lt.contains('sübhâneke') ||
        lt.contains('subhaneke') ||
        lt.contains('es\'elüke') ||
        lt.contains('eselüke') ||
        lt.contains('allâhümme innî') ||
        lt.contains('allahümme inni') ||
        lt.contains('ve es\'elüke') ||
        lt.contains('hallisnâ') ||
        lt.contains('ecirnâ') ||
        lm.contains('istiyor ve yalvarıyorum') ||
        lm.contains('tenzih ederim')) {
      return true;
    }
    if (la.contains('سُبْحَانَكَ') ||
        la.contains('اَسْئَلُكَ') ||
        la.contains('أَسْأَلُكَ') ||
        la.contains('خَلِّصْنَا') ||
        la.contains('اَجِرْنَا')) {
      return true;
    }
    return false;
  }

  List<EsmaModel> _parseCevsenDataset(dynamic root) {
    final rawEntries = <Map<String, String>>[];

    void extractNode(dynamic node) {
      if (node is List) {
        for (final el in node) {
          extractNode(el);
        }
        return;
      }
      if (node is Map) {
        final arRaw = node['arabic'] ?? node['arapca'] ?? node['ar'];
        final trRaw = node['transliteration'] ??
            node['okunus'] ??
            node['okunusu'] ??
            node['latin'] ??
            node['turkish'] ??
            node['turkce'];
        final mnRaw = node['turkish_translation'] ??
            node['turkish_meaning'] ??
            node['meaning'] ??
            node['anlam'] ??
            node['anlami'] ??
            node['meal'] ??
            node['tr'];

        // 1) Bâb içindeki paralel listeler (arabic: [...], transliteration: [...], turkish_translation: [...])
        if (arRaw is List) {
          final trList = trRaw is List ? trRaw : const [];
          final mnList = mnRaw is List ? mnRaw : const [];
          for (int i = 0; i < arRaw.length; i++) {
            final aVal = arRaw[i].toString().trim();
            final tVal =
                i < trList.length ? trList[i].toString().trim() : '';
            final mVal =
                i < mnList.length ? mnList[i].toString().trim() : '';
            if (aVal.isNotEmpty || tVal.isNotEmpty) {
              rawEntries.add({'ar': aVal, 'tr': tVal, 'mn': mVal});
            }
          }
          return;
        }

        // 2) Tekil esma objesi (arRaw ve trRaw String ise)
        if (arRaw is String && (trRaw is String || mnRaw is String)) {
          final aVal = arRaw.trim();
          final tVal = trRaw is String ? trRaw.trim() : '';
          final mVal = mnRaw is String ? mnRaw.trim() : '';
          if (aVal.isNotEmpty || tVal.isNotEmpty) {
            rawEntries.add({'ar': aVal, 'tr': tVal, 'mn': mVal});
            return;
          }
        }

        // 3) Alt liste veya map alanlarını gez
        for (final v in node.values) {
          if (v is List || v is Map) extractNode(v);
        }
      }
    }

    extractNode(root);

    final result = <EsmaModel>[];
    for (final e in rawEntries) {
      final ar = (e['ar'] ?? '').trim();
      final tr = (e['tr'] ?? '').trim();
      final mn = (e['mn'] ?? '').trim();
      if (ar.isEmpty && tr.isEmpty) continue;
      if (_isRefrainOrIntro(tr, ar, mn)) continue;

      final cleanTr = tr
          .replaceAll(RegExp(r'^\d+[.\)]\s*'), '')
          .replaceAll(RegExp(r'[,،]+$'), '')
          .trim();
      final cleanMn = mn
          .replaceAll(RegExp(r'^\d+[.\)]\s*'), '')
          .replaceAll(RegExp(r'[,،]+$'), '')
          .trim();

      result.add(EsmaModel(
        sira: result.length + 1,
        arapca: ar,
        turkce: _turkishUpper(cleanTr),
        anlam: cleanMn,
      ));
    }
    return result;
  }

  Future<void> _toggleBookmark(int sira) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_bookmarkedSira == sira) {
        _bookmarkedSira = null;
      } else {
        _bookmarkedSira = sira;
      }
    });
    if (_bookmarkedSira == null) {
      await prefs.remove(widget.storageKey);
    } else {
      await prefs.setInt(widget.storageKey, _bookmarkedSira!);
    }
  }

  void _jumpToBookmark() {
    if (_bookmarkedSira == null) return;
    if (_query.isNotEmpty) {
      setState(() {
        _query = '';
        _searchCtrl.clear();
      });
    }
    final idx = _items.indexWhere((e) => e.sira == _bookmarkedSira);
    if (idx < 0 || !_scrollCtrl.hasClients) return;

    final estimatedOffset = idx * (widget.yanYanaDuzen ? 92.0 : 126.0);
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    _scrollCtrl.animateTo(
      estimatedOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _items
        : _items.where((e) {
            return e.turkce.toLowerCase().contains(q) ||
                e.anlam.toLowerCase().contains(q) ||
                e.arapca.contains(q) ||
                '${e.sira}' == q;
          }).toList();

    EsmaModel? bookmarkedItem;
    if (_bookmarkedSira != null) {
      for (final e in _items) {
        if (e.sira == _bookmarkedSira) {
          bookmarkedItem = e;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: s.backgroundColor,
      appBar: AppBar(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          '${widget.baslik} (${_items.length})',
          style: s.getLatinStyle(
              size: 18, weight: FontWeight.w700, color: Colors.white),
        ),
        actions: [
          if (widget.is1001Esma)
            IconButton(
              tooltip: '1001 Esmayı Yenile / İndir',
              icon: _loading1001
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_download_outlined),
              onPressed: _loading1001
                  ? null
                  : () => _loadOrFetch1001Esma(forceRefresh: true),
            ),
          if (_bookmarkedSira != null)
            IconButton(
              tooltip: 'Kaldığım Yere Git',
              icon: const Icon(Icons.bookmark),
              onPressed: _jumpToBookmark,
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: s.cardColor,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              style: s.getLatinStyle(size: 15),
              decoration: InputDecoration(
                hintText: 'Ara (isim, anlam veya sıra no)',
                hintStyle: s.getLatinStyle(size: 15, color: s.textSecondary),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF8C857B), width: 1.2),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: s.primaryColor, width: 1.8),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          if (_loading1001)
            LinearProgressIndicator(
              color: s.primaryColor,
              backgroundColor: s.primaryColor.withValues(alpha: 0.15),
            ),
          if (bookmarkedItem != null)
            InkWell(
              onTap: _jumpToBookmark,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: s.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: s.primaryColor.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bookmark, color: s.primaryColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kaldığın Yer: ${bookmarkedItem.sira}. ${bookmarkedItem.turkce}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: s.getLatinStyle(
                          size: 13.5,
                          weight: FontWeight.w700,
                          color: s.primaryColor,
                        ),
                      ),
                    ),
                    Text(
                      'Git →',
                      style: s.getLatinStyle(
                        size: 13,
                        weight: FontWeight.w700,
                        color: s.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              controller: _scrollCtrl,
              itemCount: filtered.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFFE5DFD3)),
              itemBuilder: (_, i) {
                final item = filtered[i];
                final isMarked = _bookmarkedSira == item.sira;
                return widget.yanYanaDuzen
                    ? _buildEsmaHusnaRow(s, item, isMarked)
                    : _build1001EsmaRow(s, item, isMarked);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEsmaHusnaRow(AppSettings s, EsmaModel item, bool isMarked) {
    return Container(
      color: isMarked
          ? s.primaryColor.withValues(alpha: 0.08)
          : s.cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              item.arapca,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: s.getArabicStyle(size: s.arabicFontSize - 2, height: 1.6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.turkce,
                  style: s.getLatinStyle(
                    size: s.latinFontSize + 2.5,
                    weight: FontWeight.w700,
                    color: s.primaryColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.anlam,
                  style: s.getLatinStyle(
                    size: s.latinFontSize - 1,
                    color: s.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.sira}',
            style: s.getLatinStyle(
              size: 14.5,
              weight: FontWeight.w600,
              color: s.textSecondary,
            ),
          ),
          IconButton(
            tooltip: isMarked ? 'İşareti Kaldır' : 'Kaldığım Yer İşaretle',
            icon: Icon(
              isMarked ? Icons.bookmark : Icons.bookmark_border,
              color: isMarked ? s.primaryColor : const Color(0xFF9E9E9E),
            ),
            onPressed: () => _toggleBookmark(item.sira),
          ),
        ],
      ),
    );
  }

  Widget _build1001EsmaRow(AppSettings s, EsmaModel item, bool isMarked) {
    return Container(
      color: isMarked
          ? s.primaryColor.withValues(alpha: 0.08)
          : s.cardColor,
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.arapca,
                  textDirection: TextDirection.rtl,
                  style: s.getArabicStyle(size: s.arabicFontSize, height: 1.6),
                ),
                const SizedBox(height: 4),
                Text(
                  item.turkce,
                  style: s.getLatinStyle(
                    size: s.latinFontSize + 2,
                    weight: FontWeight.w700,
                    color: s.primaryColor,
                  ),
                ),
                if (item.anlam.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.anlam,
                    style: s.getLatinStyle(
                      size: s.latinFontSize - 1,
                      color: s.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.sira}',
            style: s.getLatinStyle(
              size: 14.5,
              weight: FontWeight.w600,
              color: s.textSecondary,
            ),
          ),
          IconButton(
            tooltip: isMarked ? 'İşareti Kaldır' : 'Kaldığım Yer İşaretle',
            icon: Icon(
              isMarked ? Icons.bookmark : Icons.bookmark_border,
              color: isMarked ? s.primaryColor : const Color(0xFF9E9E9E),
            ),
            onPressed: () => _toggleBookmark(item.sira),
          ),
        ],
      ),
    );
  }
}
// ESMA EKRAN SONU
