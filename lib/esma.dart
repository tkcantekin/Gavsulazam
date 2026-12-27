import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'esma_veri.dart';

class EsmaListeEkrani extends StatefulWidget {
  final String baslik;
  final List<EsmaModel> items;
  final String storageKey;
  final bool yanYanaDuzen; // true: Esmaül Hüsna stili, false: 1001 Esma stili
  final Color accentColor;

  const EsmaListeEkrani({
    super.key,
    required this.baslik,
    required this.items,
    required this.storageKey,
    required this.yanYanaDuzen,
    required this.accentColor,
  });

  @override
  State<EsmaListeEkrani> createState() => _EsmaListeEkraniState();
}

class _EsmaListeEkraniState extends State<EsmaListeEkrani> {
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int? _bookmarkedSira;

  @override
  void initState() {
    super.initState();
    _loadBookmark();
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
    final idx = widget.items.indexWhere((e) => e.sira == _bookmarkedSira);
    if (idx < 0 || !_scrollCtrl.hasClients) return;

    final estimatedOffset = idx * (widget.yanYanaDuzen ? 88.0 : 122.0);
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    _scrollCtrl.animateTo(
      estimatedOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.items
        : widget.items.where((e) {
            return e.turkce.toLowerCase().contains(q) ||
                e.anlam.toLowerCase().contains(q) ||
                e.arapca.contains(q) ||
                '${e.sira}' == q;
          }).toList();

    EsmaModel? bookmarkedItem;
    if (_bookmarkedSira != null) {
      for (final e in widget.items) {
        if (e.sira == _bookmarkedSira) {
          bookmarkedItem = e;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.baslik,
          style: GoogleFonts.inter(fontSize: 19, fontWeight: FontWeight.w600),
        ),
        actions: [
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
          // Üst Arama Kutusu (Resimdeki gibi ince alt çizgili)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Ara',
                hintStyle: GoogleFonts.inter(
                  fontSize: 16,
                  color: const Color(0xFF757575),
                ),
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
                  borderSide: BorderSide(color: Color(0xFF757575), width: 1.2),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide:
                      BorderSide(color: widget.accentColor, width: 1.8),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),

          // Kaldığım Yer Çubuğu (İşaretli Esma Varsa)
          if (bookmarkedItem != null)
            InkWell(
              onTap: _jumpToBookmark,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: widget.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bookmark, color: widget.accentColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kaldığın Yer: ${bookmarkedItem.sira}. ${bookmarkedItem.turkce}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: widget.accentColor,
                        ),
                      ),
                    ),
                    Text(
                      'Git →',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: widget.accentColor,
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
                  const Divider(height: 1, color: Color(0xFFE0E0E0)),
              itemBuilder: (_, i) {
                final item = filtered[i];
                final isMarked = _bookmarkedSira == item.sira;
                return widget.yanYanaDuzen
                    ? _buildEsmaHusnaRow(item, isMarked)
                    : _build1001EsmaRow(item, isMarked);
              },
            ),
          ),
        ],
      ),
    );
  }

  // Esmâ'ül Hüsna Düzeni (3. resimdeki gibi: Solda Arapça, Ortada İsim+Anlam, Sağda Sıra + İşaret)
  Widget _buildEsmaHusnaRow(EsmaModel item, bool isMarked) {
    return Container(
      color: isMarked
          ? widget.accentColor.withValues(alpha: 0.08)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              item.arapca,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.notoNaskhArabic(
                fontSize: 23,
                color: const Color(0xFF2B2B2B),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.turkce,
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.anlam,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: const Color(0xFF616161),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.sira}',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF616161),
            ),
          ),
          IconButton(
            tooltip: isMarked ? 'İşareti Kaldır' : 'Kaldığım Yer İşaretle',
            icon: Icon(
              isMarked ? Icons.bookmark : Icons.bookmark_border,
              color: isMarked ? widget.accentColor : const Color(0xFF9E9E9E),
            ),
            onPressed: () => _toggleBookmark(item.sira),
          ),
        ],
      ),
    );
  }

  // 1001 Esmâ Düzeni (1. ve 2. resimdeki gibi: Üstte Arapça, Altında Büyük Türkçe, Altında Anlam, Sağda Sıra + İşaret)
  Widget _build1001EsmaRow(EsmaModel item, bool isMarked) {
    return Container(
      color: isMarked
          ? widget.accentColor.withValues(alpha: 0.08)
          : Colors.transparent,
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
                  style: GoogleFonts.notoNaskhArabic(
                    fontSize: 27,
                    color: const Color(0xFF2B2B2B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.turkce,
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.anlam,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: const Color(0xFF616161),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.sira}',
            style: GoogleFonts.inter(
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF616161),
            ),
          ),
          IconButton(
            tooltip: isMarked ? 'İşareti Kaldır' : 'Kaldığım Yer İşaretle',
            icon: Icon(
              isMarked ? Icons.bookmark : Icons.bookmark_border,
              color: isMarked ? widget.accentColor : const Color(0xFF9E9E9E),
            ),
            onPressed: () => _toggleBookmark(item.sira),
          ),
        ],
      ),
    );
  }
}
// ESMA EKRAN SONU
