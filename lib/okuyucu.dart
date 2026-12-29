import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:epub_view/epub_view.dart' hide Image;

class _OkumaAyarlari {
  bool toolbarSabit = false;
  bool ekranAcik = true;
  String metinDuzeni = 'both'; // 'both', 'arabic', 'turkish'
  String sayfaZemini = 'tema'; // 'tema', 'fildisi', 'saman', 'kontrast'
  bool tamYasli = true;
  String arapcaYaziTipi = 'Scheherazade New';
  double arapcaBoyut = 22.0;
  String arapcaSatirAraligi = 'rahat'; // 'sik', 'rahat', 'genis'
  bool harekeli = true;
  String turkceYaziTipi = 'sade'; // 'kitap', 'sade', 'yumusak'
  double turkceBoyut = 16.0;

  Color get pageBg {
    switch (sayfaZemini) {
      case 'fildisi':
        return const Color(0xFFFBF7EE);
      case 'saman':
        return const Color(0xFFEDE0C4);
      case 'kontrast':
        return const Color(0xFFFFFFFF);
      default:
        return const Color(0xFFF3ECE0);
    }
  }

  Color get pageText => sayfaZemini == 'kontrast'
      ? const Color(0xFF141414)
      : const Color(0xFF2B251E);

  double get arabicHeight {
    if (arapcaSatirAraligi == 'sik') return 1.55;
    if (arapcaSatirAraligi == 'genis') return 2.25;
    return 1.85;
  }

  TextStyle getTurkceStyle({
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? size,
  }) {
    final s = size ?? turkceBoyut;
    final c = color ?? pageText;
    switch (turkceYaziTipi) {
      case 'kitap':
        return GoogleFonts.lora(
            fontSize: s, fontWeight: weight, height: 1.65, color: c);
      case 'yumusak':
        return GoogleFonts.nunito(
            fontSize: s, fontWeight: weight, height: 1.62, color: c);
      default:
        return GoogleFonts.inter(
            fontSize: s, fontWeight: weight, height: 1.62, color: c);
    }
  }

  TextStyle getArapcaStyle({Color? color, double? size}) {
    final s = size ?? arapcaBoyut;
    final c = color ?? pageText;
    switch (arapcaYaziTipi) {
      case 'Noto Naskh Arabic':
        return GoogleFonts.notoNaskhArabic(
            fontSize: s, height: arabicHeight, color: c);
      case 'Lateef':
        return GoogleFonts.lateef(
            fontSize: s + 2, height: arabicHeight, color: c);
      default:
        return GoogleFonts.scheherazadeNew(
            fontSize: s, height: arabicHeight, color: c);
    }
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    toolbarSabit = p.getBool('okuma_toolbar_sabit') ?? false;
    ekranAcik = p.getBool('okuma_ekran_acik') ?? true;
    metinDuzeni = p.getString('okuma_metin_duzeni') ?? 'both';
    sayfaZemini = p.getString('okuma_sayfa_zemini') ?? 'tema';
    tamYasli = p.getBool('okuma_tam_yasli') ?? true;
    arapcaYaziTipi = p.getString('okuma_arapca_font') ?? 'Scheherazade New';
    arapcaBoyut = p.getDouble('okuma_arapca_boyut') ?? 22.0;
    arapcaSatirAraligi = p.getString('okuma_arapca_aralik') ?? 'rahat';
    harekeli = p.getBool('okuma_harekeli') ?? true;
    turkceYaziTipi = p.getString('okuma_turkce_font') ?? 'sade';
    turkceBoyut = p.getDouble('okuma_turkce_boyut') ?? 16.0;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('okuma_toolbar_sabit', toolbarSabit);
    await p.setBool('okuma_ekran_acik', ekranAcik);
    await p.setString('okuma_metin_duzeni', metinDuzeni);
    await p.setString('okuma_sayfa_zemini', sayfaZemini);
    await p.setBool('okuma_tam_yasli', tamYasli);
    await p.setString('okuma_arapca_font', arapcaYaziTipi);
    await p.setDouble('okuma_arapca_boyut', arapcaBoyut);
    await p.setString('okuma_arapca_aralik', arapcaSatirAraligi);
    await p.setBool('okuma_harekeli', harekeli);
    await p.setString('okuma_turkce_font', turkceYaziTipi);
    await p.setDouble('okuma_turkce_boyut', turkceBoyut);
  }
}

class _ReaderBlock {
  final String text;
  final bool isHeading;
  final bool isArabic;

  const _ReaderBlock({
    required this.text,
    required this.isHeading,
    required this.isArabic,
  });
}

class _FlatBlockItem {
  final int flatIndex;
  final int chapterIndex;
  final int blockIndex;
  final _ReaderBlock block;

  const _FlatBlockItem({
    required this.flatIndex,
    required this.chapterIndex,
    required this.blockIndex,
    required this.block,
  });
}

class _TrackedItem extends StatefulWidget {
  final int flatIndex;
  final Map<int, BuildContext> registry;
  final Widget child;

  const _TrackedItem({
    super.key,
    required this.flatIndex,
    required this.registry,
    required this.child,
  });

  @override
  State<_TrackedItem> createState() => _TrackedItemState();
}

class _TrackedItemState extends State<_TrackedItem> {
  @override
  void initState() {
    super.initState();
    widget.registry[widget.flatIndex] = context;
  }

  @override
  void didUpdateWidget(covariant _TrackedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flatIndex != widget.flatIndex) {
      oldWidget.registry.remove(oldWidget.flatIndex);
    }
    widget.registry[widget.flatIndex] = context;
  }

  @override
  void dispose() {
    if (widget.registry[widget.flatIndex] == context) {
      widget.registry.remove(widget.flatIndex);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class KitapBolum {
  final int index;
  final String title;
  final List<_ReaderBlock> blocks;

  const KitapBolum({
    required this.index,
    required this.title,
    required this.blocks,
  });
}

class EpubYuklemeSonucu {
  final String? title;
  final String? author;
  final List<KitapBolum> chapters;
  final Uint8List? coverBytes;

  const EpubYuklemeSonucu({
    this.title,
    this.author,
    required this.chapters,
    this.coverBytes,
  });
}

String _stripHarekeler(String text) {
  return text.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
}

String _decodeHtmlEntities(String input) {
  var out = input
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&rsquo;', '’')
      .replaceAll('&lsquo;', '‘')
      .replaceAll('&ldquo;', '“')
      .replaceAll('&rdquo;', '”')
      .replaceAll('&ndash;', '–')
      .replaceAll('&mdash;', '—');
  out = out.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final code = int.tryParse(m.group(1) ?? '');
    if (code != null && code > 0 && code <= 0x10FFFF) {
      return String.fromCharCode(code);
    }
    return '';
  });
  out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
    final code = int.tryParse(m.group(1) ?? '', radix: 16);
    if (code != null && code > 0 && code <= 0x10FFFF) {
      return String.fromCharCode(code);
    }
    return '';
  });
  return out;
}

bool _isPredominantlyArabic(String text) {
  final arabicMatches = RegExp(r'[\u0600-\u06FF]').allMatches(text).length;
  final latinMatches =
      RegExp(r'[a-zA-ZçğıöşüÇĞİÖŞÜ]').allMatches(text).length;
  return arabicMatches > 0 && arabicMatches >= latinMatches;
}

int _naturalCompare(String a, String b) {
  final reg = RegExp(r'(\d+|\D+)');
  final ma = reg.allMatches(a).map((m) => m.group(0)!).toList();
  final mb = reg.allMatches(b).map((m) => m.group(0)!).toList();
  final len = ma.length < mb.length ? ma.length : mb.length;
  for (int i = 0; i < len; i++) {
    final na = int.tryParse(ma[i]);
    final nb = int.tryParse(mb[i]);
    if (na != null && nb != null) {
      final c = na.compareTo(nb);
      if (c != 0) return c;
    } else {
      final c = ma[i].compareTo(mb[i]);
      if (c != 0) return c;
    }
  }
  return ma.length.compareTo(mb.length);
}

List<_ReaderBlock> _parseEpubHtmlToBlocks(String html) {
  if (html.trim().isEmpty) return [];
  var cleaned = html
      .replaceAll(
          RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '')
      .replaceAll(
          RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false), '')
      .replaceAll(
          RegExp(r'<head[^>]*>[\s\S]*?</head>', caseSensitive: false), '');

  cleaned = cleaned.replaceAllMapped(
    RegExp(r'<h[1-4][^>]*>([\s\S]*?)</h[1-4]>', caseSensitive: false),
    (m) => '\n[[HEADING]]${m.group(1) ?? ''}[[/HEADING]]\n',
  );
  cleaned = cleaned
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
          RegExp(r'</(p|div|li|blockquote|tr|section|article|h[1-6])>',
              caseSensitive: false),
          '\n\n')
      .replaceAll(RegExp(r'<[^>]+>'), ' ');

  cleaned = _decodeHtmlEntities(cleaned);

  final blocks = <_ReaderBlock>[];
  for (final rawLine
      in cleaned.split(RegExp(r'\n\s*\n|\n(?=\[\[HEADING\]\])'))) {
    var s = rawLine.replaceAll(RegExp(r'[ \t\r\n]+'), ' ').trim();
    if (s.isEmpty) continue;
    bool isHeading = false;
    if (s.contains('[[HEADING]]')) {
      isHeading = true;
      s = s.replaceAll('[[HEADING]]', '').replaceAll('[[/HEADING]]', '').trim();
    }
    if (s.isEmpty) continue;
    blocks.add(_ReaderBlock(
      text: s,
      isHeading: isHeading,
      isArabic: _isPredominantlyArabic(s),
    ));
  }
  return blocks;
}

List<KitapBolum> extractEpubChapters(EpubBook book) {
  final rawList = <Map<String, String>>[];

  void collect(List<EpubChapter>? chapters) {
    if (chapters == null) return;
    for (final ch in chapters) {
      final html = ch.HtmlContent ?? '';
      final title = (ch.Title ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (html.trim().isNotEmpty) {
        rawList.add({'title': title, 'html': html});
      }
      if (ch.SubChapters != null && ch.SubChapters!.isNotEmpty) {
        collect(ch.SubChapters);
      }
    }
  }

  collect(book.Chapters);

  if (rawList.isEmpty && book.Content?.Html != null) {
    final entries = book.Content!.Html!.entries.toList()
      ..sort((a, b) => _naturalCompare(a.key, b.key));
    for (final e in entries) {
      final html = e.value.Content ?? '';
      if (html.trim().isNotEmpty) {
        rawList.add({'title': '', 'html': html});
      }
    }
  }

  final chapters = <KitapBolum>[];
  for (int i = 0; i < rawList.length; i++) {
    final blocks = _parseEpubHtmlToBlocks(rawList[i]['html'] ?? '');
    if (blocks.isEmpty) continue;
    var title = rawList[i]['title'] ?? '';
    if (title.isEmpty) {
      final h = blocks.where((b) => b.isHeading).toList();
      title = h.isNotEmpty ? h.first.text : 'Bölüm ${chapters.length + 1}';
    }
    chapters.add(KitapBolum(
      index: chapters.length,
      title: title,
      blocks: blocks,
    ));
  }
  return chapters;
}

String _resolveZipPath(String baseDir, String href) {
  var clean = href.split('#').first.split('?').first.trim();
  try {
    clean = Uri.decodeComponent(clean);
  } catch (_) {}
  final combined = baseDir.isEmpty || clean.startsWith('/')
      ? clean.replaceFirst(RegExp(r'^/+'), '')
      : '$baseDir$clean';
  final parts = <String>[];
  for (final seg in combined.split('/')) {
    if (seg.isEmpty || seg == '.') continue;
    if (seg == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

String? _attrVal(String tag, String attrName) {
  final m = RegExp(
    '''\\b$attrName\\s*=\\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
  ).firstMatch(tag);
  return m?.group(1) ?? m?.group(2);
}

EpubYuklemeSonucu _parseEpubFromZipBytes(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final fileMap = <String, ArchiveFile>{};
  for (final f in archive) {
    if (f.isFile) {
      final norm = f.name.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');
      fileMap[norm.toLowerCase()] = f;
    }
  }

  String? opfPath;
  final container = fileMap['meta-inf/container.xml'];
  if (container != null) {
    final cXml = utf8.decode(container.content as List<int>, allowMalformed: true);
    final m = RegExp(r'''full-path\s*=\s*["']([^"']+)["']''',
            caseSensitive: false)
        .firstMatch(cXml);
    if (m != null) opfPath = m.group(1)?.replaceAll('\\', '/');
  }
  if (opfPath == null || !fileMap.containsKey(opfPath.toLowerCase())) {
    for (final k in fileMap.keys) {
      if (k.endsWith('.opf')) {
        opfPath = k;
        break;
      }
    }
  }

  String? title;
  String? author;
  Uint8List? coverBytes;
  final orderedHtmlPaths = <String>[];

  if (opfPath != null && fileMap.containsKey(opfPath.toLowerCase())) {
    final opfFile = fileMap[opfPath.toLowerCase()]!;
    final opfXml =
        utf8.decode(opfFile.content as List<int>, allowMalformed: true);
    final slashIdx = opfPath.lastIndexOf('/');
    final opfDir = slashIdx >= 0 ? opfPath.substring(0, slashIdx + 1) : '';

    final tMatch = RegExp(r'<dc:title[^>]*>([\s\S]*?)</dc:title>',
            caseSensitive: false)
        .firstMatch(opfXml);
    if (tMatch != null) {
      title = _decodeHtmlEntities(
          tMatch.group(1)!.replaceAll(RegExp(r'<[^>]+>'), '').trim());
    }

    final aMatch = RegExp(r'<dc:creator[^>]*>([\s\S]*?)</dc:creator>',
            caseSensitive: false)
        .firstMatch(opfXml);
    if (aMatch != null) {
      author = _decodeHtmlEntities(
          aMatch.group(1)!.replaceAll(RegExp(r'<[^>]+>'), '').trim());
    }

    final manifestHrefs = <String, String>{};
    final manifestMedia = <String, String>{};
    String? coverHref;

    for (final m
        in RegExp(r'<item\b[^>]*>', caseSensitive: false).allMatches(opfXml)) {
      final tag = m.group(0)!;
      final id = _attrVal(tag, 'id');
      final href = _attrVal(tag, 'href');
      final media = (_attrVal(tag, 'media-type') ?? '').toLowerCase();
      final props = (_attrVal(tag, 'properties') ?? '').toLowerCase();
      if (id != null && href != null) {
        final resolved = _resolveZipPath(opfDir, href);
        manifestHrefs[id] = resolved;
        manifestMedia[id] = media;
        if (props.contains('cover-image') ||
            (media.startsWith('image/') &&
                (id.toLowerCase().contains('cover') ||
                    href.toLowerCase().contains('cover')))) {
          coverHref ??= resolved;
        }
      }
    }

    if (coverHref != null && fileMap.containsKey(coverHref.toLowerCase())) {
      coverBytes =
          Uint8List.fromList(fileMap[coverHref.toLowerCase()]!.content as List<int>);
    }

    for (final m in RegExp(r'<itemref\b[^>]*>', caseSensitive: false)
        .allMatches(opfXml)) {
      final idref = _attrVal(m.group(0)!, 'idref');
      if (idref != null && manifestHrefs.containsKey(idref)) {
        final p = manifestHrefs[idref]!;
        final media = manifestMedia[idref] ?? '';
        if (media.contains('html') ||
            p.toLowerCase().endsWith('.html') ||
            p.toLowerCase().endsWith('.xhtml') ||
            p.toLowerCase().endsWith('.htm')) {
          orderedHtmlPaths.add(p);
        }
      }
    }
  }

  if (orderedHtmlPaths.isEmpty) {
    final allHtml = fileMap.keys
        .where((k) =>
            k.endsWith('.xhtml') || k.endsWith('.html') || k.endsWith('.htm'))
        .toList()
      ..sort(_naturalCompare);
    final nonNav = allHtml
        .where((k) => !k.endsWith('nav.xhtml') && !k.endsWith('toc.xhtml'))
        .toList();
    orderedHtmlPaths.addAll(nonNav.isNotEmpty ? nonNav : allHtml);
  }

  final chapters = <KitapBolum>[];
  for (final p in orderedHtmlPaths) {
    final f = fileMap[p.toLowerCase()];
    if (f == null) continue;
    final html = utf8.decode(f.content as List<int>, allowMalformed: true);
    final blocks = _parseEpubHtmlToBlocks(html);
    if (blocks.isEmpty) continue;

    String chTitle = '';
    final headingBlocks = blocks.where((b) => b.isHeading).toList();
    if (headingBlocks.isNotEmpty) {
      chTitle = headingBlocks.first.text;
    } else {
      final headTitle =
          RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false)
              .firstMatch(html);
      if (headTitle != null) {
        chTitle = _decodeHtmlEntities(
            headTitle.group(1)!.replaceAll(RegExp(r'<[^>]+>'), '').trim());
      }
    }
    if (chTitle.isEmpty || chTitle == title) {
      chTitle = 'Bölüm ${chapters.length + 1}';
    }

    chapters.add(KitapBolum(
      index: chapters.length,
      title: chTitle,
      blocks: blocks,
    ));
  }

  return EpubYuklemeSonucu(
    title: title,
    author: author,
    chapters: chapters,
    coverBytes: coverBytes,
  );
}

Future<EpubYuklemeSonucu> parseEpubFileSafe(String path) async {
  final file = File(path);
  final bytes = await file.readAsBytes();

  try {
    final book = await EpubDocument.openData(bytes);
    final extracted = extractEpubChapters(book);
    if (extracted.isNotEmpty) {
      Uint8List? coverBytes;
      final imgs = book.Content?.Images;
      if (imgs != null && imgs.isNotEmpty) {
        final coverEntry = imgs.entries.firstWhere(
          (e) => e.key.toLowerCase().contains('cover'),
          orElse: () => imgs.entries.first,
        );
        final c = coverEntry.value.Content;
        if (c != null && c.isNotEmpty) coverBytes = Uint8List.fromList(c);
      }
      return EpubYuklemeSonucu(
        title: book.Title?.trim(),
        author: book.Author?.trim(),
        chapters: extracted,
        coverBytes: coverBytes,
      );
    }
  } catch (_) {}

  return _parseEpubFromZipBytes(bytes);
}

Future<void> _updateBookProgressInStorage(
  String bookId, {
  int? currentChapter,
  int? totalChapters,
  String? author,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString('kutuphane_books');
  if (raw == null) return;
  final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
  bool changed = false;
  for (int i = 0; i < list.length; i++) {
    if (list[i]['id'] == bookId) {
      if (currentChapter != null) list[i]['currentChapter'] = currentChapter;
      if (totalChapters != null) list[i]['totalChapters'] = totalChapters;
      if (author != null && author.isNotEmpty) list[i]['author'] = author;
      list[i]['lastOpened'] = DateTime.now().millisecondsSinceEpoch;
      changed = true;
      break;
    }
  }
  if (changed) {
    await prefs.setString('kutuphane_books', jsonEncode(list));
  }
}

class PdfReaderPage extends StatefulWidget {
  final String? bookId;
  final String title;
  final String pdfPath;
  final VoidCallback onGoHome;

  const PdfReaderPage({
    super.key,
    this.bookId,
    required this.title,
    required this.pdfPath,
    required this.onGoHome,
  });

  @override
  State<PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<PdfReaderPage> {
  final PdfViewerController _pdfCtrl = PdfViewerController();
  final _OkumaAyarlari _okuma = _OkumaAyarlari();
  int _currentPage = 1;
  int _totalPages = 1;
  List<int> _bookmarks = [];
  bool _showBars = true;

  @override
  void initState() {
    super.initState();
    _initPdf();
  }

  Future<void> _initPdf() async {
    await _okuma.load();
    if (widget.bookId != null) {
      final prefs = await SharedPreferences.getInstance();
      final savedPage = prefs.getInt('pdf_page_${widget.bookId}') ?? 1;
      final bmRaw = prefs.getString('pdf_bm_${widget.bookId}');
      if (bmRaw != null) {
        _bookmarks = List<int>.from(jsonDecode(bmRaw));
      }
      if (mounted) {
        setState(() => _currentPage = savedPage);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (savedPage > 1) _pdfCtrl.jumpToPage(savedPage);
        });
      }
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _savePage(int page) async {
    if (widget.bookId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pdf_page_${widget.bookId}', page);
    await _updateBookProgressInStorage(
      widget.bookId!,
      currentChapter: page,
      totalChapters: _totalPages,
    );
  }

  Future<void> _toggleBookmark() async {
    if (widget.bookId == null) return;
    setState(() {
      if (_bookmarks.contains(_currentPage)) {
        _bookmarks.remove(_currentPage);
      } else {
        _bookmarks.add(_currentPage);
        _bookmarks.sort();
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pdf_bm_${widget.bookId}', jsonEncode(_bookmarks));
  }

  @override
  void dispose() {
    _pdfCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBookmarked = _bookmarks.contains(_currentPage);
    return Scaffold(
      backgroundColor: _okuma.pageBg,
      appBar: _showBars
          ? AppBar(
              backgroundColor: _okuma.pageBg,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: _okuma.pageText),
                onPressed: () => Navigator.pop(context),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _okuma.pageText,
                    ),
                  ),
                  Text(
                    'Sayfa $_currentPage / $_totalPages',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF6B6257),
                    ),
                  ),
                ],
              ),
              actions: [
                if (widget.bookId != null)
                  IconButton(
                    tooltip: 'Yer işareti',
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked
                          ? const Color(0xFF1F4E37)
                          : _okuma.pageText,
                    ),
                    onPressed: _toggleBookmark,
                  ),
                IconButton(
                  tooltip: 'Tam ekran',
                  icon: Icon(Icons.fullscreen, color: _okuma.pageText),
                  onPressed: () => setState(() => _showBars = false),
                ),
                IconButton(
                  tooltip: 'Ana Sayfa',
                  icon:
                      const Icon(Icons.home_rounded, color: Color(0xFF1F4E37)),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onGoHome();
                  },
                ),
              ],
            )
          : null,
      floatingActionButton: !_showBars
          ? FloatingActionButton.small(
              backgroundColor: const Color(0xFF1F4E37),
              foregroundColor: Colors.white,
              onPressed: () => setState(() => _showBars = true),
              child: const Icon(Icons.fullscreen_exit),
            )
          : null,
      body: SfPdfViewer.file(
        File(widget.pdfPath),
        controller: _pdfCtrl,
        onDocumentLoaded: (details) {
          setState(() => _totalPages = details.document.pages.count);
          _savePage(_currentPage);
        },
        onPageChanged: (details) {
          setState(() => _currentPage = details.newPageNumber);
          _savePage(details.newPageNumber);
        },
      ),
    );
  }
}

class EpubReaderPage extends StatefulWidget {
  final String bookId;
  final String title;
  final String epubPath;
  final VoidCallback onGoHome;

  const EpubReaderPage({
    super.key,
    required this.bookId,
    required this.title,
    required this.epubPath,
    required this.onGoHome,
  });

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> {
  final _OkumaAyarlari _okuma = _OkumaAyarlari();
  final ScrollController _scrollCtrl = ScrollController();
  final Map<int, BuildContext> _mountedItemContexts = {};

  bool _loading = true;
  String? _errorMsg;
  List<KitapBolum> _chapters = [];
  int _currentChapter = 0;
  int _currentFlatIndex = 0;
  double _lastScrollOffset = 0.0;
  bool _showBars = true;
  bool _restoringPosition = false;
  Timer? _saveDebounce;

  List<Map<String, dynamic>> _bookmarks = [];
  List<Map<String, dynamic>> _notes = [];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _initReader();
  }

  List<_FlatBlockItem> _buildFlatBlocks() {
    final flat = <_FlatBlockItem>[];
    for (int cIdx = 0; cIdx < _chapters.length; cIdx++) {
      final visible = _chapters[cIdx].blocks.where((b) {
        if (_okuma.metinDuzeni == 'arabic') return b.isArabic || b.isHeading;
        if (_okuma.metinDuzeni == 'turkish') return !b.isArabic || b.isHeading;
        return true;
      }).toList();
      for (int bIdx = 0; bIdx < visible.length; bIdx++) {
        flat.add(_FlatBlockItem(
          flatIndex: flat.length,
          chapterIndex: cIdx,
          blockIndex: bIdx,
          block: visible[bIdx],
        ));
      }
    }
    return flat;
  }

  int _detectTopVisibleFlatIndex(List<_FlatBlockItem> flatItems) {
    if (_mountedItemContexts.isEmpty || flatItems.isEmpty) {
      return _currentFlatIndex.clamp(0, flatItems.isEmpty ? 0 : flatItems.length - 1);
    }
    final topThreshold =
        (mounted ? MediaQuery.of(context).padding.top : 0.0) + (_showBars ? 64.0 : 16.0);

    final sortedIndices = _mountedItemContexts.keys.toList()..sort();
    int? bestIdx;
    for (final idx in sortedIndices) {
      final ctx = _mountedItemContexts[idx];
      if (ctx == null || !ctx.mounted) continue;
      final ro = ctx.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final top = ro.localToGlobal(Offset.zero).dy;
        final bottom = top + ro.size.height;
        if (bottom > topThreshold) {
          bestIdx = idx;
          break;
        }
      }
    }
    bestIdx ??= sortedIndices.first;
    return bestIdx.clamp(0, flatItems.length - 1);
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    _lastScrollOffset = _scrollCtrl.offset;

    if (!_restoringPosition &&
        !_okuma.toolbarSabit &&
        _showBars &&
        _scrollCtrl.offset > 60) {
      setState(() => _showBars = false);
    }

    final flat = _buildFlatBlocks();
    if (flat.isNotEmpty) {
      final topFlat = _detectTopVisibleFlatIndex(flat);
      final newChapter = flat[topFlat].chapterIndex;
      if (topFlat != _currentFlatIndex || newChapter != _currentChapter) {
        if (newChapter != _currentChapter) {
          setState(() {
            _currentFlatIndex = topFlat;
            _currentChapter = newChapter;
          });
        } else {
          _currentFlatIndex = topFlat;
        }
      }
    }

    if (!_restoringPosition) {
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(milliseconds: 450), () {
        _saveReadingPosition();
      });
    }
  }

  Future<void> _saveReadingPosition() async {
    if (_chapters.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('epub_ch_${widget.bookId}', _currentChapter);
    await prefs.setDouble('epub_scroll_${widget.bookId}', _lastScrollOffset);
    await _updateBookProgressInStorage(
      widget.bookId,
      currentChapter: _currentChapter + 1,
      totalChapters: _chapters.length,
    );
  }

  Future<void> _initReader() async {
    await _okuma.load();
    final prefs = await SharedPreferences.getInstance();
    final savedChapter = prefs.getInt('epub_ch_${widget.bookId}') ?? 0;
    final savedScroll = prefs.getDouble('epub_scroll_${widget.bookId}');
    final bmRaw = prefs.getString('epub_bm_${widget.bookId}');
    final notesRaw = prefs.getString('epub_notes_${widget.bookId}');

    if (bmRaw != null) {
      _bookmarks = List<Map<String, dynamic>>.from(jsonDecode(bmRaw));
    }
    if (notesRaw != null) {
      _notes = List<Map<String, dynamic>>.from(jsonDecode(notesRaw));
    }

    try {
      final parsed = await parseEpubFileSafe(widget.epubPath);
      if (!mounted) return;
      final extracted = parsed.chapters;
      final safeIndex =
          extracted.isEmpty ? 0 : savedChapter.clamp(0, extracted.length - 1);

      setState(() {
        _chapters = extracted;
        _currentChapter = safeIndex;
        _loading = false;
      });

      await _updateBookProgressInStorage(
        widget.bookId,
        currentChapter: safeIndex + 1,
        totalChapters: extracted.isEmpty ? 1 : extracted.length,
        author: parsed.author,
      );

      if (extracted.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || !_scrollCtrl.hasClients) return;
          _restoringPosition = true;
          if (savedScroll != null && savedScroll > 0) {
            _scrollCtrl.jumpTo(
              savedScroll.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
            );
            _lastScrollOffset = _scrollCtrl.offset;
          } else if (safeIndex > 0) {
            await _scrollToChapterAndBlock(safeIndex);
          }
          _restoringPosition = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = 'EPUB dosyası okunamadı: $e';
        _loading = false;
      });
    }
  }

  double _estimateOffsetForFlatIndex(
      List<_FlatBlockItem> flat, int targetFlatIndex) {
    double offset = _showBars ? 72.0 : 24.0;
    final lineHeight = _okuma.turkceBoyut * 1.65;
    for (int i = 0; i < targetFlatIndex && i < flat.length; i++) {
      final b = flat[i].block;
      if (b.isHeading) {
        offset += 54.0;
      } else {
        final lines = (b.text.length / 34).ceil().clamp(1, 35);
        offset += lines * lineHeight + 14.0;
      }
    }
    return offset;
  }

  Future<void> _scrollToFlatIndex(int targetFlatIndex,
      {double? savedOffset}) async {
    final flat = _buildFlatBlocks();
    if (flat.isEmpty || !_scrollCtrl.hasClients) return;
    final clamped = targetFlatIndex.clamp(0, flat.length - 1);

    _restoringPosition = true;
    try {
      if (savedOffset != null && savedOffset >= 0) {
        _scrollCtrl.jumpTo(
          savedOffset.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
        );
        _lastScrollOffset = _scrollCtrl.offset;
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        setState(() {
          _currentFlatIndex = _detectTopVisibleFlatIndex(flat);
          _currentChapter = flat[_currentFlatIndex].chapterIndex;
        });
        await _saveReadingPosition();
        return;
      }

      if (!_mountedItemContexts.containsKey(clamped)) {
        double guess = _estimateOffsetForFlatIndex(flat, clamped);
        _scrollCtrl.jumpTo(
          guess.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
        );
        await WidgetsBinding.instance.endOfFrame;

        for (int attempt = 0; attempt < 5; attempt++) {
          if (!mounted || !_scrollCtrl.hasClients) return;
          if (_mountedItemContexts.containsKey(clamped)) break;
          if (_mountedItemContexts.isEmpty) break;
          final keys = _mountedItemContexts.keys.toList()..sort();
          final minIdx = keys.first;
          final maxIdx = keys.last;
          final currentPx = _scrollCtrl.offset;
          if (clamped < minIdx) {
            final avg = minIdx > 0 ? (currentPx / minIdx).clamp(20.0, 200.0) : 60.0;
            final delta = (minIdx - clamped) * avg;
            _scrollCtrl.jumpTo(
              (currentPx - delta).clamp(0.0, _scrollCtrl.position.maxScrollExtent),
            );
          } else if (clamped > maxIdx) {
            final avg = maxIdx > 0 ? (currentPx / maxIdx).clamp(20.0, 200.0) : 60.0;
            final delta = (clamped - maxIdx) * avg;
            _scrollCtrl.jumpTo(
              (currentPx + delta).clamp(0.0, _scrollCtrl.position.maxScrollExtent),
            );
          }
          await WidgetsBinding.instance.endOfFrame;
        }
      }

      if (!mounted) return;
      final ctx = _mountedItemContexts[clamped];
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.08,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
      if (!mounted || !_scrollCtrl.hasClients) return;
      _lastScrollOffset = _scrollCtrl.offset;
      setState(() {
        _currentFlatIndex = clamped;
        _currentChapter = flat[clamped].chapterIndex;
      });
      await _saveReadingPosition();
    } finally {
      _restoringPosition = false;
    }
  }

  Future<void> _scrollToChapterAndBlock(
    int chapterIdx, {
    int blockIdx = 0,
    double? savedOffset,
  }) async {
    final flat = _buildFlatBlocks();
    if (flat.isEmpty) return;

    if (savedOffset != null) {
      await _scrollToFlatIndex(0, savedOffset: savedOffset);
      return;
    }

    int target = flat.indexWhere(
      (item) => item.chapterIndex == chapterIdx && item.blockIndex == blockIdx,
    );
    if (target < 0) {
      target = flat.indexWhere((item) => item.chapterIndex >= chapterIdx);
    }
    if (target < 0) target = 0;
    await _scrollToFlatIndex(target);
  }

  bool get _isCurrentBookmarked {
    return _bookmarks.any((b) {
      if (b['flatIndex'] != null) {
        return ((b['flatIndex'] as int) - _currentFlatIndex).abs() <= 2;
      }
      return b['chapter'] == _currentChapter;
    });
  }

  Future<void> _toggleBookmark() async {
    final flat = _buildFlatBlocks();
    if (flat.isEmpty) return;
    final currentIdx = _detectTopVisibleFlatIndex(flat);
    final item = flat[currentIdx];
    final ch = _chapters[item.chapterIndex];
    final excerpt = item.block.text;

    setState(() {
      final existingIdx = _bookmarks.indexWhere((b) {
        if (b['flatIndex'] != null) {
          return ((b['flatIndex'] as int) - currentIdx).abs() <= 2;
        }
        return b['chapter'] == item.chapterIndex;
      });
      if (existingIdx >= 0) {
        _bookmarks.removeAt(existingIdx);
      } else {
        _bookmarks.add({
          'chapter': item.chapterIndex,
          'block': item.blockIndex,
          'flatIndex': currentIdx,
          'scrollOffset': _scrollCtrl.hasClients ? _scrollCtrl.offset : 0.0,
          'title': ch.title,
          'excerpt':
              excerpt.length > 90 ? '${excerpt.substring(0, 90)}...' : excerpt,
          'time': DateTime.now().millisecondsSinceEpoch,
        });
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('epub_bm_${widget.bookId}', jsonEncode(_bookmarks));
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('epub_notes_${widget.bookId}', jsonEncode(_notes));
  }

  void _openParagraphAction(_ReaderBlock block, int chapterIndex, int blockIndex) {
    final existingIdx = _notes.indexWhere(
      (n) => n['chapter'] == chapterIndex && n['block'] == blockIndex,
    );
    final noteCtrl = TextEditingController(
      text: existingIdx >= 0 ? (_notes[existingIdx]['note'] ?? '') : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF3ECE0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Metin İşaretle / Not Ekle',
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF2B251E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              block.text.length > 140
                  ? '${block.text.substring(0, 140)}...'
                  : block.text,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF6B6257),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Notunuzu yazın (isteğe bağlı)...',
                filled: true,
                fillColor: const Color(0xFFFBF7EE),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2D8C5)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (existingIdx >= 0)
                  TextButton.icon(
                    onPressed: () async {
                      setState(() => _notes.removeAt(existingIdx));
                      await _saveNotes();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text('Kaldır',
                        style: TextStyle(color: Colors.red)),
                  ),
                const Spacer(),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F4E37),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final item = {
                      'chapter': chapterIndex,
                      'block': blockIndex,
                      'chapterTitle': _chapters[chapterIndex].title,
                      'excerpt': block.text.length > 100
                          ? '${block.text.substring(0, 100)}...'
                          : block.text,
                      'note': noteCtrl.text.trim(),
                      'time': DateTime.now().millisecondsSinceEpoch,
                    };
                    setState(() {
                      if (existingIdx >= 0) {
                        _notes[existingIdx] = item;
                      } else {
                        _notes.add(item);
                      }
                    });
                    await _saveNotes();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Vurgula ve Kaydet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openSearchSheet() {
    String query = '';
    final flat = _buildFlatBlocks();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF3ECE0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final results = <Map<String, dynamic>>[];
          if (query.trim().length >= 2) {
            final q = query.trim().toLowerCase();
            for (final item in flat) {
              if (item.block.text.toLowerCase().contains(q)) {
                results.add({
                  'flatIndex': item.flatIndex,
                  'chapter': item.chapterIndex,
                  'title': _chapters[item.chapterIndex].title,
                  'text': item.block.text,
                });
                if (results.length >= 40) break;
              }
            }
          }
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Kitap İçi Arama',
                          style: GoogleFonts.inter(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Kelime veya ibare ara...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFFFBF7EE),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: query.trim().length < 2
                        ? Center(
                            child: Text(
                              'Aramak için en az 2 harf yazın.',
                              style: GoogleFonts.inter(
                                  color: const Color(0xFF6B6257)),
                            ),
                          )
                        : results.isEmpty
                            ? Center(
                                child: Text('Sonuç bulunamadı.',
                                    style: GoogleFonts.inter(
                                        color: const Color(0xFF6B6257))),
                              )
                            : ListView.separated(
                                itemCount: results.length,
                                separatorBuilder: (_, __) => const Divider(),
                                itemBuilder: (_, i) {
                                  final r = results[i];
                                  return ListTile(
                                    title: Text(
                                      'Bölüm ${r['chapter'] + 1} • ${r['title']}',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF1F4E37),
                                      ),
                                    ),
                                    subtitle: Text(
                                      r['text'],
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(fontSize: 13.5),
                                    ),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _scrollToFlatIndex(r['flatIndex'] as int);
                                    },
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openYerIsaretleriSheet({int initialTab = 0}) {
    int tab = initialTab.clamp(0, 1);
    bool sortAsc = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF3ECE0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final sortedBookmarks = List<Map<String, dynamic>>.from(_bookmarks);
          if (sortAsc) {
            sortedBookmarks.sort((a, b) {
              final fa = a['flatIndex'] as int?;
              final fb = b['flatIndex'] as int?;
              if (fa != null && fb != null) return fa.compareTo(fb);
              return (a['chapter'] as int).compareTo(b['chapter'] as int);
            });
          } else {
            sortedBookmarks.sort((a, b) =>
                (b['time'] as int? ?? 0).compareTo(a['time'] as int? ?? 0));
          }

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC9BEAA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tab == 0 ? 'Yer işaretleri' : 'Notlarım',
                              style: GoogleFonts.inter(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF2B251E),
                              ),
                            ),
                            Text(
                              widget.title,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: const Color(0xFF6B6257),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon:
                            const Icon(Icons.close, color: Color(0xFF2B251E)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7DEC9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      _modalTabBtn('İşaretler', tab == 0,
                          () => setModalState(() => tab = 0)),
                      _modalTabBtn('Notlarım', tab == 1,
                          () => setModalState(() => tab = 1)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: tab == 0
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${sortedBookmarks.length} yer işareti',
                                    style: GoogleFonts.inter(
                                        color: const Color(0xFF6B6257)),
                                  ),
                                  InkWell(
                                    onTap: () =>
                                        setModalState(() => sortAsc = !sortAsc),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.swap_vert,
                                            size: 18,
                                            color: Color(0xFF1F4E37)),
                                        const SizedBox(width: 4),
                                        Text(
                                          sortAsc ? 'Kitap sırası' : 'En yeni',
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF1F4E37),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              Expanded(
                                child: sortedBookmarks.isEmpty
                                    ? Center(
                                        child: Text(
                                          'Henüz yer işareti eklenmedi.\nOkuma ekranında sağ üstteki bayrağa dokunun.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.inter(
                                              color: const Color(0xFF6B6257)),
                                        ),
                                      )
                                    : ListView.builder(
                                        itemCount: sortedBookmarks.length,
                                        itemBuilder: (_, i) {
                                          final bm = sortedBookmarks[i];
                                          final chIdx = bm['chapter'] as int;
                                          final blockIdx =
                                              (bm['block'] as int?) ?? 0;
                                          final savedOffset =
                                              (bm['scrollOffset'] as num?)
                                                  ?.toDouble();
                                          return ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: const Icon(Icons.bookmark,
                                                color: Color(0xFFE6B422)),
                                            title: Text(
                                              'Bölüm ${chIdx + 1}',
                                              style: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w700),
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(bm['title'] ?? ''),
                                                Text(
                                                  bm['excerpt'] ?? '',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                      fontSize: 12,
                                                      color: const Color(
                                                          0xFF6B6257)),
                                                ),
                                              ],
                                            ),
                                            trailing: IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 20),
                                              onPressed: () async {
                                                setState(() => _bookmarks
                                                    .remove(bm));
                                                final prefs =
                                                    await SharedPreferences
                                                        .getInstance();
                                                await prefs.setString(
                                                    'epub_bm_${widget.bookId}',
                                                    jsonEncode(_bookmarks));
                                                setModalState(() {});
                                              },
                                            ),
                                            onTap: () {
                                              Navigator.pop(ctx);
                                              if (bm['flatIndex'] != null) {
                                                _scrollToFlatIndex(
                                                  bm['flatIndex'] as int,
                                                  savedOffset: savedOffset,
                                                );
                                              } else {
                                                _scrollToChapterAndBlock(
                                                  chIdx,
                                                  blockIdx: blockIdx,
                                                  savedOffset: savedOffset,
                                                );
                                              }
                                            },
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _notes.isEmpty
                              ? Center(
                                  child: Text(
                                    'Henüz not veya vurgu eklenmedi.\nHerhangi bir paragrafa basılı tutarak not ekleyebilirsiniz.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                        color: const Color(0xFF6B6257)),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: _notes.length,
                                  separatorBuilder: (_, __) => const Divider(),
                                  itemBuilder: (_, i) {
                                    final n = _notes[i];
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(Icons.edit_note,
                                          color: Color(0xFF1F4E37)),
                                      title: Text(
                                        (n['note'] ?? '').isNotEmpty
                                            ? n['note']
                                            : 'Vurgulanmış Metin',
                                        style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: Text(
                                        'Bölüm ${(n['chapter'] as int) + 1} • ${n['excerpt'] ?? ''}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            size: 20),
                                        onPressed: () async {
                                          setState(() => _notes.removeAt(i));
                                          await _saveNotes();
                                          setModalState(() {});
                                        },
                                      ),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _scrollToChapterAndBlock(
                                          n['chapter'] as int,
                                          blockIdx: (n['block'] as int?) ?? 0,
                                        );
                                      },
                                    );
                                  },
                                ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _modalTabBtn(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFCF9F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: const Color(0xFF2B251E),
            ),
          ),
        ),
      ),
    );
  }

  void _openOkumaGorunumuSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF3ECE0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void update(VoidCallback fn) {
            setState(fn);
            setModalState(() {});
            _okuma.save();
          }

          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.85,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC9BEAA),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Okuma görünümü',
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF2B251E),
                        ),
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFFE7DEC9),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.close,
                              color: Color(0xFF2B251E), size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Araç çubuğunu sabit tut',
                          style: GoogleFonts.inter(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Kapalıyken metne veya boş kenara dokunarak açabilirsiniz. Kaydırınca gizlenir.',
                          style: GoogleFonts.inter(
                              fontSize: 12.5, color: const Color(0xFF6B6257)),
                        ),
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFF1F4E37),
                        value: _okuma.toolbarSabit,
                        onChanged: (v) => update(() {
                          _okuma.toolbarSabit = v;
                          if (v) _showBars = true;
                        }),
                      ),
                      const Divider(color: Color(0xFFE2D8C5)),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Ekran açık kalsın',
                          style: GoogleFonts.inter(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFF1F4E37),
                        value: _okuma.ekranAcik,
                        onChanged: (v) => update(() => _okuma.ekranAcik = v),
                      ),
                      const SizedBox(height: 16),
                      _sectionHeader('METİN DÜZENİ'),
                      const SizedBox(height: 8),
                      _segmentedPill(
                        options: const {
                          'both': 'Karşılıklı',
                          'arabic': 'Arapça',
                          'turkish': 'Türkçe',
                        },
                        selected: _okuma.metinDuzeni,
                        onSelect: (k) => update(() => _okuma.metinDuzeni = k),
                      ),
                      const SizedBox(height: 20),
                      _sectionHeader('SAYFA ZEMİNİ'),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: [
                          _paperCard('tema', 'Tema', 'Seçili temayla uyumlu',
                              const Color(0xFFF3ECE0), () {
                            update(() => _okuma.sayfaZemini = 'tema');
                          }),
                          _paperCard('fildisi', 'Fildişi', 'Sıcak ve sakin',
                              const Color(0xFFFBF7EE), () {
                            update(() => _okuma.sayfaZemini = 'fildisi');
                          }),
                          _paperCard('saman', 'Saman', 'Klasik kâğıt',
                              const Color(0xFFEDE0C4), () {
                            update(() => _okuma.sayfaZemini = 'saman');
                          }),
                          _paperCard('kontrast', 'Kontrast', 'Net ve yalın',
                              const Color(0xFFFFFFFF), () {
                            update(() => _okuma.sayfaZemini = 'kontrast');
                          }),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _sectionHeader('METİN HİZASI'),
                      const SizedBox(height: 8),
                      _segmentedPill(
                        options: const {
                          'true': 'Tam yaslı',
                          'false': 'Doğal',
                        },
                        selected: _okuma.tamYasli ? 'true' : 'false',
                        onSelect: (k) =>
                            update(() => _okuma.tamYasli = (k == 'true')),
                      ),
                      const SizedBox(height: 20),
                      _sectionHeader('ARAPÇA YAZI TİPİ'),
                      const SizedBox(height: 8),
                      _segmentedPill(
                        options: const {
                          'Scheherazade New': 'Hamdullah',
                          'Noto Naskh Arabic': 'Nesih',
                          'Lateef': 'Lâtif',
                        },
                        selected: _okuma.arapcaYaziTipi,
                        onSelect: (k) =>
                            update(() => _okuma.arapcaYaziTipi = k),
                      ),
                      const SizedBox(height: 16),
                      _sectionHeader('ARAPÇA YAZI BOYUTU'),
                      const SizedBox(height: 8),
                      _sizeStepper(
                        value: _okuma.arapcaBoyut.round(),
                        subtitle: 'Arapça metin',
                        onMinus: () => update(() => _okuma.arapcaBoyut =
                            (_okuma.arapcaBoyut - 2).clamp(16, 38)),
                        onPlus: () => update(() => _okuma.arapcaBoyut =
                            (_okuma.arapcaBoyut + 2).clamp(16, 38)),
                      ),
                      const SizedBox(height: 16),
                      _sectionHeader('ARAPÇA SATIR ARALIĞI'),
                      const SizedBox(height: 8),
                      _segmentedPill(
                        options: const {
                          'sik': 'Sık',
                          'rahat': 'Rahat',
                          'genis': 'Geniş',
                        },
                        selected: _okuma.arapcaSatirAraligi,
                        onSelect: (k) =>
                            update(() => _okuma.arapcaSatirAraligi = k),
                      ),
                      const SizedBox(height: 16),
                      _sectionHeader('HAREKE GÖRÜNÜMÜ'),
                      const SizedBox(height: 8),
                      _segmentedPill(
                        options: const {
                          'true': 'Harekeli',
                          'false': 'Harekesiz',
                        },
                        selected: _okuma.harekeli ? 'true' : 'false',
                        onSelect: (k) =>
                            update(() => _okuma.harekeli = (k == 'true')),
                      ),
                      const SizedBox(height: 20),
                      _sectionHeader('TÜRKÇE YAZI TİPİ'),
                      const SizedBox(height: 8),
                      _fontStyleCard(
                        keyName: 'kitap',
                        title: 'Kitap',
                        desc: 'Uzun okumalar için zarif serif görünüm',
                        sampleStyle: GoogleFonts.lora(fontSize: 15),
                        onTap: () =>
                            update(() => _okuma.turkceYaziTipi = 'kitap'),
                      ),
                      const SizedBox(height: 8),
                      _fontStyleCard(
                        keyName: 'sade',
                        title: 'Sade',
                        desc: 'Temiz ve yüksek okunabilirlik',
                        sampleStyle: GoogleFonts.inter(fontSize: 15),
                        onTap: () =>
                            update(() => _okuma.turkceYaziTipi = 'sade'),
                      ),
                      const SizedBox(height: 8),
                      _fontStyleCard(
                        keyName: 'yumusak',
                        title: 'Yumuşak',
                        desc: 'Yuvarlak ve çağdaş görünüm',
                        sampleStyle: GoogleFonts.nunito(fontSize: 15),
                        onTap: () =>
                            update(() => _okuma.turkceYaziTipi = 'yumusak'),
                      ),
                      const SizedBox(height: 18),
                      _sectionHeader('TÜRKÇE YAZI BOYUTU'),
                      const SizedBox(height: 8),
                      _sizeStepper(
                        value: _okuma.turkceBoyut.round(),
                        subtitle: 'Okuma boyutu',
                        onMinus: () => update(() => _okuma.turkceBoyut =
                            (_okuma.turkceBoyut - 1).clamp(12, 24)),
                        onPlus: () => update(() => _okuma.turkceBoyut =
                            (_okuma.turkceBoyut + 1).clamp(12, 24)),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _okuma.pageBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFD9CFBC)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Okuma görünümü değişiklikleri anında uygulanır.',
                              textAlign: _okuma.tamYasli
                                  ? TextAlign.justify
                                  : TextAlign.start,
                              style: _okuma.getTurkceStyle(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _okuma.harekeli
                                  ? 'اَلْقِرَاءَةُ حَيَاةُ الْقَلْبِ'
                                  : _stripHarekeler(
                                      'اَلْقِرَاءَةُ حَيَاةُ الْقَلْبِ'),
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              style: _okuma.getArapcaStyle(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 12,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF6B6257),
      ),
    );
  }

  Widget _segmentedPill({
    required Map<String, String> options,
    required String selected,
    required Function(String) onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7DEC9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: options.entries.map((e) {
          final isSel = e.key == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(e.key),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSel ? const Color(0xFFFCF9F2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  e.value,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                    color: isSel
                        ? const Color(0xFF1F4E37)
                        : const Color(0xFF4F473E),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _paperCard(
    String keyName,
    String title,
    String sub,
    Color bg,
    VoidCallback onTap,
  ) {
    final active = _okuma.sayfaZemini == keyName;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF3ECE0),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? const Color(0xFF1F4E37) : const Color(0xFFDCD1BE),
            width: active ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD8CEBC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                      height: 3, width: 85, color: const Color(0xFFC3B8A5)),
                  Container(
                      height: 3, width: 65, color: const Color(0xFFC3B8A5)),
                ],
              ),
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color:
                    active ? const Color(0xFF1F4E37) : const Color(0xFF2B251E),
              ),
            ),
            Text(
              sub,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: const Color(0xFF6B6257),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sizeStepper({
    required int value,
    required String subtitle,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Row(
      children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xFFFBF7EE),
            side: const BorderSide(color: Color(0xFFDCD1BE)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          onPressed: onMinus,
          child: Text('A−',
              style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF4F473E))),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                '$value',
                style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF2B251E)),
              ),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                    fontSize: 12, color: const Color(0xFF6B6257)),
              ),
            ],
          ),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xFFFBF7EE),
            side: const BorderSide(color: Color(0xFFDCD1BE)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          onPressed: onPlus,
          child: Text('A+',
              style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1F4E37))),
        ),
      ],
    );
  }

  Widget _fontStyleCard({
    required String keyName,
    required String title,
    required String desc,
    required TextStyle sampleStyle,
    required VoidCallback onTap,
  }) {
    final active = _okuma.turkceYaziTipi == keyName;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE7EDE3) : const Color(0xFFF5EFE2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? const Color(0xFF1F4E37) : const Color(0xFFDCD1BE),
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? const Color(0xFF1F4E37)
                              : const Color(0xFF2B251E),
                        ),
                      ),
                      if (active) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.check_circle,
                            size: 18, color: Color(0xFF1F4E37)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: const Color(0xFF6B6257),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Okumak,\ndüşünmektir.',
              textAlign: TextAlign.right,
              style: sampleStyle.copyWith(color: const Color(0xFF2B251E)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _saveReadingPosition();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chapter = _chapters.isNotEmpty
        ? _chapters[_currentChapter.clamp(0, _chapters.length - 1)]
        : null;
    final flatBlocks = _buildFlatBlocks();

    return Scaffold(
      backgroundColor: _okuma.pageBg,
      body: SafeArea(
        child: Stack(
          children: [
            if (_loading)
              const Center(
                child: CircularProgressIndicator(color: Color(0xFF1F4E37)),
              )
            else if (_errorMsg != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _errorMsg!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: Colors.red),
                  ),
                ),
              )
            else if (_chapters.isEmpty || flatBlocks.isEmpty)
              Center(
                child: Text(
                  'Bu EPUB dosyasında okunabilir metin bölümü bulunamadı.',
                  style: GoogleFonts.inter(color: const Color(0xFF6B6257)),
                ),
              )
            else
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (!_okuma.toolbarSabit) {
                    setState(() => _showBars = !_showBars);
                  }
                },
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: EdgeInsets.fromLTRB(
                    22,
                    _showBars ? 72 : 24,
                    22,
                    110,
                  ),
                  itemCount: flatBlocks.length,
                  itemBuilder: (_, idx) {
                    final item = flatBlocks[idx];
                    final b = item.block;
                    final isHighlighted = _notes.any((n) =>
                        n['chapter'] == item.chapterIndex &&
                        n['block'] == item.blockIndex);
                    final displayText = (b.isArabic && !_okuma.harekeli)
                        ? _stripHarekeler(b.text)
                        : b.text;

                    return _TrackedItem(
                      key: ValueKey('flat_$idx'),
                      flatIndex: idx,
                      registry: _mountedItemContexts,
                      child: GestureDetector(
                        onLongPress: () => _openParagraphAction(
                          b,
                          item.chapterIndex,
                          item.blockIndex,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: isHighlighted
                              ? const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4)
                              : EdgeInsets.zero,
                          decoration: isHighlighted
                              ? BoxDecoration(
                                  color: const Color(0xFFF6E39C),
                                  borderRadius: BorderRadius.circular(8),
                                )
                              : null,
                          child: b.isArabic
                              ? SelectableText(
                                  displayText,
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  style: _okuma.getArapcaStyle(),
                                )
                              : SelectableText(
                                  displayText,
                                  textAlign: b.isHeading
                                      ? TextAlign.center
                                      : (_okuma.tamYasli
                                          ? TextAlign.justify
                                          : TextAlign.start),
                                  style: b.isHeading
                                      ? _okuma.getTurkceStyle(
                                          weight: FontWeight.w700,
                                          size: _okuma.turkceBoyut + 2,
                                        )
                                      : _okuma.getTurkceStyle(),
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            if (_showBars)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: _okuma.pageBg.withValues(alpha: 0.96),
                    border: const Border(
                      bottom: BorderSide(color: Color(0xFFE2D8C5), width: 0.8),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back, color: _okuma.pageText),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _okuma.pageText,
                              ),
                            ),
                            if (chapter != null)
                              Text(
                                chapter.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: const Color(0xFF6B6257),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Yer işareti',
                        icon: Icon(
                          _isCurrentBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: _isCurrentBookmarked
                              ? const Color(0xFF1F4E37)
                              : _okuma.pageText,
                        ),
                        onPressed: _toggleBookmark,
                      ),
                      IconButton(
                        tooltip: 'Okuma görünümü',
                        icon: Icon(Icons.settings_outlined,
                            color: _okuma.pageText),
                        onPressed: _openOkumaGorunumuSheet,
                      ),
                      IconButton(
                        tooltip: 'Tam ekran',
                        icon: Icon(Icons.fullscreen, color: _okuma.pageText),
                        onPressed: () => setState(() => _showBars = false),
                      ),
                    ],
                  ),
                ),
              ),

            if (_showBars && !_loading && _chapters.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF7EE).withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFDCD1BE)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Bölüm ${_currentChapter + 1} / ${_chapters.length}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B6257),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _bottomNavAction(
                              Icons.search, 'Ara', _openSearchSheet),
                          _bottomNavAction(Icons.bookmarks_outlined, 'İşaretler',
                              () => _openYerIsaretleriSheet(initialTab: 0)),
                          _bottomNavAction(Icons.edit_note, 'Notlar',
                              () => _openYerIsaretleriSheet(initialTab: 1)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: const Color(0xFF2B251E)),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2B251E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
