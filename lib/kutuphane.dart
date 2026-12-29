import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'ayarlar.dart';
import 'okuyucu.dart';

class KutuphaneScreen extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onGoHome;

  const KutuphaneScreen({
    super.key,
    required this.settings,
    required this.onGoHome,
  });

  @override
  State<KutuphaneScreen> createState() => _KutuphaneScreenState();
}

class _KutuphaneScreenState extends State<KutuphaneScreen> {
  final PageController _carouselCtrl = PageController(viewportFraction: 0.48);
  List<Map<String, dynamic>> _books = [];
  int _activeIndex = 0;
  int _selectedTab = 0;
  bool _gridMode = true;
  bool _showSearch = false;
  String _searchQuery = '';

  AppSettings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void dispose() {
    _carouselCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('kutuphane_books');
    if (raw != null && mounted) {
      setState(() {
        _books = List<Map<String, dynamic>>.from(jsonDecode(raw));
        if (_activeIndex >= _books.length) _activeIndex = 0;
      });
    }
  }

  Future<void> _saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kutuphane_books', jsonEncode(_books));
  }

  Future<String?> _detectFormat(List<int> headerBytes, String fileName) async {
    if (headerBytes.length >= 4 &&
        headerBytes[0] == 0x25 &&
        headerBytes[1] == 0x50 &&
        headerBytes[2] == 0x44 &&
        headerBytes[3] == 0x46) {
      return 'pdf';
    }
    if (headerBytes.length >= 2 &&
        headerBytes[0] == 0x50 &&
        headerBytes[1] == 0x4B) {
      return 'epub';
    }
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.epub')) return 'epub';
    if (lower.endsWith('.pdf')) return 'pdf';
    return null;
  }

  Future<void> _addBook() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;

    List<int> fileBytes;
    if (picked.path != null && File(picked.path!).existsSync()) {
      fileBytes = await File(picked.path!).readAsBytes();
    } else if (picked.bytes != null) {
      fileBytes = picked.bytes!;
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Dosya okunamadı, lütfen tekrar deneyin.')),
        );
      }
      return;
    }

    final ext = await _detectFormat(fileBytes, picked.name);
    if (ext == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Lütfen sadece .EPUB veya .PDF uzantılı bir kitap seçin.'),
          ),
        );
      }
      return;
    }

    var bookTitle = picked.name.replaceAll(
      RegExp(r'\.(pdf|epub)$', caseSensitive: false),
      '',
    );
    if (bookTitle.trim().isEmpty) bookTitle = 'Kitap';
    var bookAuthor = ext == 'epub' ? 'E-Kitap (EPUB)' : 'PDF Eser';
    int totalChapters = 1;
    String? coverPath;

    final dir = await getApplicationDocumentsDirectory();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final destPath = '${dir.path}/risalet_book_$id.$ext';
    await File(destPath).writeAsBytes(fileBytes);

    if (ext == 'epub') {
      try {
        final parsed = await parseEpubFileSafe(destPath);
        if ((parsed.title ?? '').trim().isNotEmpty) {
          bookTitle = parsed.title!.trim();
        }
        if ((parsed.author ?? '').trim().isNotEmpty) {
          bookAuthor = parsed.author!.trim();
        }
        if (parsed.chapters.isNotEmpty) {
          totalChapters = parsed.chapters.length;
        }
        if (parsed.coverBytes != null && parsed.coverBytes!.length > 15000) {
          final cPath = '${dir.path}/risalet_cover_${id}_0.jpg';
          await File(cPath).writeAsBytes(parsed.coverBytes!);
          coverPath = cPath;
        }
      } catch (_) {}
    }

    setState(() {
      _books.insert(0, {
        'id': id,
        'title': bookTitle,
        'author': bookAuthor,
        'path': destPath,
        'ext': ext,
        'coverPath': coverPath,
        'currentChapter': 1,
        'totalChapters': totalChapters,
        'lastOpened': DateTime.now().millisecondsSinceEpoch,
      });
      _activeIndex = 0;
    });
    await _saveBooks();
    if (_carouselCtrl.hasClients) {
      _carouselCtrl.animateToPage(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickCustomCover(int index) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 90,
    );
    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final bookId = _books[index]['id'] ?? DateTime.now().millisecondsSinceEpoch;
    final oldCover = _books[index]['coverPath'] as String?;
    if (oldCover != null && File(oldCover).existsSync()) {
      try {
        await File(oldCover).delete();
      } catch (_) {}
    }

    final newCover =
        '${dir.path}/risalet_cover_${bookId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(picked.path).copy(newCover);

    if (!mounted) return;
    setState(() => _books[index]['coverPath'] = newCover);
    await _saveBooks();
  }

  Future<void> _removeCustomCover(int index) async {
    final oldCover = _books[index]['coverPath'] as String?;
    if (oldCover != null && File(oldCover).existsSync()) {
      try {
        await File(oldCover).delete();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _books[index]['coverPath'] = null);
    await _saveBooks();
  }

  Future<void> _editBookInfo(int index) async {
    final titleCtrl =
        TextEditingController(text: _books[index]['title'] ?? '');
    final authorCtrl =
        TextEditingController(text: _books[index]['author'] ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final currentCover = _books[index]['coverPath'] as String?;
          final hasCover =
              currentCover != null && File(currentCover).existsSync();
          return AlertDialog(
            backgroundColor: s.cardColor,
            title: const Text('Kitap ve Kapak Düzenle'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _build3DBookCover(
                    _books[index],
                    index,
                    width: 100,
                    height: 142,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: s.primaryColor,
                            side: BorderSide(color: s.primaryColor),
                          ),
                          onPressed: () async {
                            await _pickCustomCover(index);
                            if (ctx.mounted) setDialogState(() {});
                          },
                          icon: const Icon(Icons.photo_library_outlined,
                              size: 18),
                          label: const Text('Kapak Seç'),
                        ),
                      ),
                      if (hasCover) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade700),
                            ),
                            onPressed: () async {
                              await _removeCustomCover(index);
                              if (ctx.mounted) setDialogState(() {});
                            },
                            icon: const Icon(Icons.auto_fix_high, size: 18),
                            label: const Text('Klasik Kapak'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Kitap Adı'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: authorCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Yazar / Alt Başlık'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('İptal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: s.primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (titleCtrl.text.trim().isNotEmpty) {
                    setState(() {
                      _books[index]['title'] = titleCtrl.text.trim();
                      _books[index]['author'] = authorCtrl.text.trim();
                    });
                    await _saveBooks();
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Kaydet'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteBook(int index) async {
    final book = _books[index];
    for (final key in ['path', 'coverPath']) {
      final p = book[key] as String?;
      if (p != null && File(p).existsSync()) {
        try {
          await File(p).delete();
        } catch (_) {}
      }
    }
    setState(() {
      _books.removeAt(index);
      if (_activeIndex >= _books.length && _books.isNotEmpty) {
        _activeIndex = _books.length - 1;
      }
    });
    await _saveBooks();
  }

  Future<void> _openBook(Map<String, dynamic> book) async {
    final path = book['path'] as String;
    final file = File(path);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kitap dosyası bulunamadı.')),
      );
      return;
    }

    String ext = (book['ext'] ?? 'pdf').toString();
    try {
      final header = await file.openRead(0, 4).fold<List<int>>(
          [], (prev, chunk) => prev..addAll(chunk));
      final detected = await _detectFormat(header, path);
      if (detected != null) ext = detected;
    } catch (_) {}

    if (!mounted) return;
    if (ext == 'epub') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EpubReaderPage(
            bookId: book['id'] ?? 'book',
            title: book['title'] ?? 'E-Kitap',
            epubPath: path,
            onGoHome: widget.onGoHome,
          ),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfReaderPage(
            bookId: book['id'],
            title: book['title'] ?? 'PDF Kitap',
            pdfPath: path,
            onGoHome: widget.onGoHome,
          ),
        ),
      );
    }
    await _loadBooks();
  }

  void _openMoreMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: s.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.upload_file, color: s.primaryColor),
              title: const Text('Yeni Kitap Yükle (.epub / .pdf)'),
              onTap: () {
                Navigator.pop(ctx);
                _addBook();
              },
            ),
            ListTile(
              leading: Icon(Icons.sort_by_alpha, color: s.primaryColor),
              title: const Text('İsme göre sırala (A-Z)'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _books.sort((a, b) => (a['title'] ?? '')
                      .toString()
                      .compareTo((b['title'] ?? '').toString()));
                });
                _saveBooks();
              },
            ),
            ListTile(
              leading: Icon(Icons.history, color: s.primaryColor),
              title: const Text('Son okunana göre sırala'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _books.sort((a, b) => (b['lastOpened'] as int? ?? 0)
                      .compareTo(a['lastOpened'] as int? ?? 0));
                });
                _saveBooks();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _build3DBookCover(Map<String, dynamic> book, int colorIdx,
      {double width = 148,
      double height = 210,
      bool showBookmarkRibbon = false}) {
    final palettes = [
      (s.primaryColor, s.secondaryColor, const Color(0xFFFBF7EE)),
      (const Color(0xFF0B2239), s.secondaryColor, const Color(0xFFF4E4B0)),
      (s.cardColor, s.primaryColor, s.textPrimary),
      (const Color(0xFF5D2126), s.secondaryColor, const Color(0xFFFBF7EE)),
    ];
    final palette = palettes[colorIdx % palettes.length];
    final coverPath = book['coverPath'] as String?;
    final hasCover = coverPath != null && File(coverPath).existsSync();
    final isLight = colorIdx % palettes.length == 2;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: palette.$1,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(5),
              bottomLeft: Radius.circular(5),
              topRight: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
            border: isLight ? Border.all(color: const Color(0xFFE0D9CC)) : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 16,
                offset: Offset(4, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(5),
              bottomLeft: Radius.circular(5),
              topRight: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasCover)
                  Image.file(File(coverPath), fit: BoxFit.cover)
                else
                  Container(
                    margin: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                    padding: EdgeInsets.fromLTRB(10, height * 0.1, 10, 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: palette.$2.withValues(alpha: 0.45),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          book['ext'] == 'epub'
                              ? Icons.auto_stories_rounded
                              : Icons.picture_as_pdf_rounded,
                          color: palette.$2,
                          size: width * 0.22,
                        ),
                        Column(
                          children: [
                            Text(
                              book['title'] ?? 'Kitap',
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: s.getLatinStyle(
                                size: width * 0.095,
                                weight: FontWeight.w700,
                                color: isLight ? palette.$3 : palette.$2,
                              ),
                            ),
                            if ((book['author'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                book['author'],
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: s.getLatinStyle(
                                  size: width * 0.065,
                                  color: palette.$3.withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Container(
                          width: 24,
                          height: 2,
                          color: palette.$2.withValues(alpha: 0.6),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.white.withValues(alpha: 0.12),
                          Colors.black.withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showBookmarkRibbon)
          Positioned(
            top: -3,
            right: 12,
            child: Container(
              width: 14,
              height: 22,
              decoration: BoxDecoration(
                color: s.primaryColor,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(3)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tabBtn(String label, int index) {
    final active = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Padding(
        padding: const EdgeInsets.only(right: 18),
        child: Column(
          children: [
            Text(
              label,
              style: s.getLatinStyle(
                size: 15,
                weight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? s.textPrimary : s.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 2.5,
              width: active ? 48 : 0,
              decoration: BoxDecoration(
                color: s.primaryColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PopupMenuEntry<String>> _bookMenuItems(Map<String, dynamic> book) {
    final hasCover = book['coverPath'] != null &&
        File(book['coverPath'] as String).existsSync();
    return [
      const PopupMenuItem(value: 'cover', child: Text('Kapak Resmi Seç')),
      if (hasCover)
        const PopupMenuItem(
            value: 'reset_cover', child: Text('Klasik Kapağa Dön')),
      const PopupMenuItem(value: 'edit', child: Text('Bilgileri Düzenle')),
      const PopupMenuItem(
        value: 'del',
        child: Text('Sil', style: TextStyle(color: Colors.red)),
      ),
    ];
  }

  void _handleBookMenu(String action, int origIndex) {
    if (action == 'cover') _pickCustomCover(origIndex);
    if (action == 'reset_cover') _removeCustomCover(origIndex);
    if (action == 'edit') _editBookInfo(origIndex);
    if (action == 'del') _deleteBook(origIndex);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _books.where((b) {
      if (_selectedTab == 1 && b['ext'] != 'epub') return false;
      if (_selectedTab == 2 && b['ext'] != 'pdf') return false;
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final t = (b['title'] ?? '').toString().toLowerCase();
        final a = (b['author'] ?? '').toString().toLowerCase();
        return t.contains(q) || a.contains(q);
      }
      return true;
    }).toList();

    final featured = _books.isNotEmpty
        ? _books[_activeIndex.clamp(0, _books.length - 1)]
        : null;
    final curCh = (featured?['currentChapter'] as int?) ?? 1;
    final totCh = ((featured?['totalChapters'] as int?) ?? 1).clamp(1, 9999);

    return Scaffold(
      backgroundColor: s.backgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        onPressed: _addBook,
        icon: const Icon(Icons.add),
        label: const Text('Kitap Ekle'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new,
                            size: 20, color: s.textPrimary),
                        onPressed: widget.onGoHome,
                      ),
                      Expanded(
                        child: Text(
                          'Kütüphane',
                          style: s.getLatinStyle(
                            size: 26,
                            weight: FontWeight.w700,
                            color: s.primaryColor,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _showSearch ? Icons.close : Icons.search,
                          size: 25,
                          color: s.textPrimary,
                        ),
                        onPressed: () => setState(() {
                          _showSearch = !_showSearch;
                          if (!_showSearch) _searchQuery = '';
                        }),
                      ),
                      IconButton(
                        icon: Icon(Icons.more_horiz,
                            size: 26, color: s.textPrimary),
                        onPressed: _openMoreMenu,
                      ),
                    ],
                  ),
                  if (_showSearch)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Kitap veya yazar ara...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: s.cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: Color(0xFFE8E4DF)),
                          ),
                        ),
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_books.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: s.cardColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                        color: s.secondaryColor.withValues(alpha: 0.6)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.menu_book_rounded,
                          size: 56, color: s.primaryColor),
                      const SizedBox(height: 14),
                      Text(
                        'Kütüphaneniz Henüz Boş',
                        style: s.getLatinStyle(
                          size: 21,
                          weight: FontWeight.w700,
                          color: s.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Cihazınızdaki .EPUB veya .PDF kitapları yükleyip rahlede okuyun; kaldığınız bölüm, yer işaretleri ve notlarınız otomatik kaydedilsin.',
                        textAlign: TextAlign.center,
                        style: s.getLatinStyle(
                          size: 13.5,
                          color: s.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: s.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28)),
                        ),
                        onPressed: _addBook,
                        icon: const Icon(Icons.add),
                        label: const Text('E-Kitap Yükle (.epub / .pdf)'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  Text(
                    'RAHLEDE  •  TÜM KİTAPLAR  ${_activeIndex + 1} / ${_books.length}',
                    style: s.getLatinStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: s.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 222,
                    child: PageView.builder(
                      controller: _carouselCtrl,
                      itemCount: _books.length,
                      onPageChanged: (idx) =>
                          setState(() => _activeIndex = idx),
                      itemBuilder: (_, idx) {
                        final isCurrent = idx == _activeIndex;
                        return Center(
                          child: AnimatedScale(
                            scale: isCurrent ? 1.0 : 0.86,
                            duration: const Duration(milliseconds: 220),
                            child: GestureDetector(
                              onTap: () => _openBook(_books[idx]),
                              onLongPress: () => _editBookInfo(idx),
                              child: _build3DBookCover(_books[idx], idx),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        Text(
                          featured!['title'] ?? 'Kitap',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: s.getLatinStyle(
                            size: 22,
                            weight: FontWeight.w700,
                            color: s.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          featured['author'] ?? '',
                          textAlign: TextAlign.center,
                          style: s.getLatinStyle(
                            size: 14.5,
                            color: s.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (curCh / totCh).clamp(0.05, 1.0),
                                  minHeight: 4,
                                  backgroundColor:
                                      s.secondaryColor.withValues(alpha: 0.25),
                                  color: s.primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '$curCh / $totCh ${featured['ext'] == 'epub' ? 'bölüm' : 'sayfa'}',
                              style: s.getLatinStyle(
                                size: 12.5,
                                color: s.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: s.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 28, vertical: 13),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28)),
                          ),
                          onPressed: () => _openBook(featured),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Devam et',
                                style: s.getLatinStyle(
                                    size: 15.5,
                                    weight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _tabBtn('Bütün eserler', 0),
                              _tabBtn('EPUB Kitaplar', 1),
                              _tabBtn('PDF Dosyalar', 2),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFE0D6C3)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              '${filtered.length} eser',
                              style: s.getLatinStyle(
                                size: 13.5,
                                color: s.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: Icon(
                                Icons.grid_view_outlined,
                                size: 21,
                                color: _gridMode
                                    ? s.primaryColor
                                    : s.textSecondary,
                              ),
                              onPressed: () => setState(() => _gridMode = true),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.view_agenda_outlined,
                                size: 21,
                                color: !_gridMode
                                    ? s.primaryColor
                                    : s.textSecondary,
                              ),
                              onPressed: () =>
                                  setState(() => _gridMode = false),
                            ),
                          ],
                        ),
                        Text(
                          'Cihazda',
                          style: s.getLatinStyle(
                            size: 24,
                            weight: FontWeight.w700,
                            color: s.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_gridMode)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.56,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final book = filtered[i];
                      final origIndex = _books.indexOf(book);
                      final ch = (book['currentChapter'] as int?) ?? 1;
                      final tot =
                          ((book['totalChapters'] as int?) ?? 1).clamp(1, 9999);
                      return GestureDetector(
                        onTap: () => _openBook(book),
                        onLongPress: () => _editBookInfo(origIndex),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Center(
                                child: _build3DBookCover(
                                  book,
                                  origIndex,
                                  width: 146,
                                  height: 204,
                                  showBookmarkRibbon: true,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    book['title'] ?? 'Kitap',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: s.getLatinStyle(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: s.textPrimary,
                                    ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  icon: Icon(Icons.more_vert,
                                      size: 18, color: s.textSecondary),
                                  onSelected: (v) =>
                                      _handleBookMenu(v, origIndex),
                                  itemBuilder: (_) => _bookMenuItems(book),
                                ),
                              ],
                            ),
                            Text(
                              '$ch / $tot ${book['ext'] == 'epub' ? 'bölüm' : 'sayfa'}',
                              style: s.getLatinStyle(
                                size: 12,
                                color: s.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final book = filtered[i];
                      final origIndex = _books.indexOf(book);
                      final ch = (book['currentChapter'] as int?) ?? 1;
                      final tot =
                          ((book['totalChapters'] as int?) ?? 1).clamp(1, 9999);
                      return Card(
                        color: s.cardColor,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE8E4DF)),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          onTap: () => _openBook(book),
                          onLongPress: () => _editBookInfo(origIndex),
                          leading: _build3DBookCover(
                            book,
                            origIndex,
                            width: 48,
                            height: 68,
                          ),
                          title: Text(
                            book['title'] ?? 'Kitap',
                            style: s.getLatinStyle(
                                size: 16, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${book['author'] ?? ''} • $ch / $tot ${book['ext'] == 'epub' ? 'bölüm' : 'sayfa'}',
                            style: s.getLatinStyle(
                                size: 12.5, color: s.textSecondary),
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) => _handleBookMenu(v, origIndex),
                            itemBuilder: (_) => _bookMenuItems(book),
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
// KUTUPHANE DOSYASI SONU
