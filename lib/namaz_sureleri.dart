import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar.dart';

class NamazSurahInfo {
  final int id;
  final String name;
  final int ayetCount;
  final String revelation;
  final int page;
  final int juz;

  const NamazSurahInfo({
    required this.id,
    required this.name,
    required this.ayetCount,
    required this.revelation,
    required this.page,
    required this.juz,
  });
}

class NamazVerse {
  final int number;
  final String arabic;
  final String transcription;
  final String meal;

  const NamazVerse({
    required this.number,
    required this.arabic,
    required this.transcription,
    required this.meal,
  });
}

const List<NamazSurahInfo> namazSureleriListesi = [
  NamazSurahInfo(id: 1, name: 'Fâtiha Sûresi', ayetCount: 7, revelation: 'Mekkî', page: 1, juz: 1),
  NamazSurahInfo(id: 93, name: 'Duhâ Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 596, juz: 30),
  NamazSurahInfo(id: 94, name: 'İnşirâh Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 596, juz: 30),
  NamazSurahInfo(id: 95, name: 'Tîn Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 597, juz: 30),
  NamazSurahInfo(id: 96, name: 'Alak Sûresi', ayetCount: 19, revelation: 'Mekkî', page: 597, juz: 30),
  NamazSurahInfo(id: 97, name: 'Kadir Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 598, juz: 30),
  NamazSurahInfo(id: 98, name: 'Beyyine Sûresi', ayetCount: 8, revelation: 'Medenî', page: 598, juz: 30),
  NamazSurahInfo(id: 99, name: 'Zilzâl Sûresi', ayetCount: 8, revelation: 'Medenî', page: 599, juz: 30),
  NamazSurahInfo(id: 100, name: 'Âdiyât Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 599, juz: 30),
  NamazSurahInfo(id: 101, name: 'Kâria Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 600, juz: 30),
  NamazSurahInfo(id: 102, name: 'Tekâsür Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 600, juz: 30),
  NamazSurahInfo(id: 103, name: 'Asr Sûresi', ayetCount: 3, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(id: 104, name: 'Hümeze Sûresi', ayetCount: 9, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(id: 105, name: 'Fîl Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(id: 106, name: 'Kureyş Sûresi', ayetCount: 4, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(id: 107, name: 'Mâûn Sûresi', ayetCount: 7, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(id: 108, name: 'Kevser Sûresi', ayetCount: 3, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(id: 109, name: 'Kâfirûn Sûresi', ayetCount: 6, revelation: 'Mekkî', page: 603, juz: 30),
  NamazSurahInfo(id: 110, name: 'Nasr Sûresi', ayetCount: 3, revelation: 'Medenî', page: 603, juz: 30),
  NamazSurahInfo(id: 111, name: 'Tebbet Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 603, juz: 30),
  NamazSurahInfo(id: 112, name: 'İhlâs Sûresi', ayetCount: 4, revelation: 'Mekkî', page: 604, juz: 30),
  NamazSurahInfo(id: 113, name: 'Felak Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 604, juz: 30),
  NamazSurahInfo(id: 114, name: 'Nâs Sûresi', ayetCount: 6, revelation: 'Mekkî', page: 604, juz: 30),
];

class NamazSureleriStorage {
  static const String _lastIdKey = 'namaz_sure_last_id';
  static const String _lastTsKey = 'namaz_sure_last_ts';
  static const String _bookmarksKey = 'namaz_sure_bookmarks';
  static const String _tagsKey = 'namaz_sure_tags_json';

  static NamazSurahInfo findById(int id) {
    return namazSureleriListesi.firstWhere(
      (s) => s.id == id,
      orElse: () => namazSureleriListesi.first,
    );
  }

  static Future<void> setLastSurah(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastIdKey, id);
    await prefs.setInt(_lastTsKey, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<({NamazSurahInfo surah, String timeAgo})> getLastSurah() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_lastIdKey) ?? namazSureleriListesi.first.id;
    final ts = prefs.getInt(_lastTsKey);
    return (surah: findById(id), timeAgo: formatTimeAgo(ts));
  }

  static String formatTimeAgo(int? timestampMs) {
    if (timestampMs == null) return 'Başla';
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(timestampMs),
    );
    if (diff.inMinutes < 1) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} sa önce';
    return '${diff.inDays} gün önce';
  }

  static Future<List<int>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_bookmarksKey) ?? [];
    return raw.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0).toList();
  }

  static Future<void> toggleBookmark(int surahId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getBookmarks();
    if (list.contains(surahId)) {
      list.remove(surahId);
    } else {
      list.add(surahId);
    }
    await prefs.setStringList(
      _bookmarksKey,
      list.map((e) => e.toString()).toList(),
    );
  }

  static Future<Map<int, List<String>>> getAllTags() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tagsKey);
    if (raw == null) return {};
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      final map = <int, List<String>>{};
      for (final e in decoded.entries) {
        final id = int.tryParse(e.key);
        if (id != null && e.value is List) {
          final tags = (e.value as List).map((x) => x.toString()).toList();
          if (tags.isNotEmpty) map[id] = tags;
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveTagsForSurah(int surahId, List<String> tags) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAllTags();
    final clean = tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (clean.isEmpty) {
      all.remove(surahId);
    } else {
      all[surahId] = clean;
    }
    final jsonMap = {
      for (final e in all.entries) e.key.toString(): e.value,
    };
    await prefs.setString(_tagsKey, jsonEncode(jsonMap));
  }
}

class NamazSureleriEkrani extends StatefulWidget {
  final AppSettings settings;
  final int initialTab;

  const NamazSureleriEkrani({
    super.key,
    required this.settings,
    this.initialTab = 0,
  });

  @override
  State<NamazSureleriEkrani> createState() => _NamazSureleriEkraniState();
}

class _NamazSureleriEkraniState extends State<NamazSureleriEkrani>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  NamazSurahInfo _lastSurah = namazSureleriListesi.first;
  String _lastTimeAgo = 'Başla';
  List<int> _bookmarks = [];
  Map<int, List<String>> _tagsMap = {};
  String _selectedTagFilter = 'Tümü';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _reloadMeta();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reloadMeta() async {
    final last = await NamazSureleriStorage.getLastSurah();
    final bms = await NamazSureleriStorage.getBookmarks();
    final tags = await NamazSureleriStorage.getAllTags();
    if (mounted) {
      setState(() {
        _lastSurah = last.surah;
        _lastTimeAgo = last.timeAgo;
        _bookmarks = bms;
        _tagsMap = tags;
      });
    }
  }

  Future<void> _openSurah(NamazSurahInfo surah) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NamazSureOkumaEkrani(
          settings: widget.settings,
          surah: surah,
        ),
      ),
    );
    _reloadMeta();
  }

  Future<void> _openTagDialog(NamazSurahInfo surah) async {
    final existing = List<String>.from(_tagsMap[surah.id] ?? []);
    final customCtrl = TextEditingController();
    const presets = ['Ezberlenecek', 'Ezberledim', 'Namazda Okunan', 'Favori'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: widget.settings.cardColor,
          title: Text(
            '${surah.name} • Etiketler',
            style: widget.settings.getLatinStyle(size: 16.5, weight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: {...presets, ...existing}.map((tag) {
                    final selected = existing.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: selected,
                      selectedColor: widget.settings.secondaryColor,
                      onSelected: (val) {
                        setDialogState(() {
                          if (val) {
                            if (!existing.contains(tag)) existing.add(tag);
                          } else {
                            existing.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Yeni etiket yaz...',
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.add_circle,
                          color: widget.settings.primaryColor),
                      onPressed: () {
                        final t = customCtrl.text.trim();
                        if (t.isNotEmpty && !existing.contains(t)) {
                          setDialogState(() {
                            existing.add(t);
                            customCtrl.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.settings.primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await NamazSureleriStorage.saveTagsForSurah(surah.id, existing);
                if (ctx.mounted) Navigator.pop(ctx);
                _reloadMeta();
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  String _lowerTr(String input) =>
      input.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;

    return Scaffold(
      backgroundColor: s.backgroundColor,
      appBar: AppBar(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Namaz Sûreleri',
          style: s.getLatinStyle(
            size: 19,
            weight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: s.secondaryColor,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: s.getLatinStyle(size: 13.5, weight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(Icons.article_outlined, size: 19), text: 'Fihrist'),
            Tab(icon: Icon(Icons.bookmark_border_rounded, size: 19), text: 'Okumalarım'),
            Tab(icon: Icon(Icons.label_outline_rounded, size: 19), text: 'Etiketlerim'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildFihristTab(s),
          _buildOkumalarimTab(s),
          _buildEtiketlerimTab(s),
        ],
      ),
    );
  }

  Widget _buildFihristTab(AppSettings s) {
    final q = _lowerTr(_query.trim());
    final filtered = q.isEmpty
        ? namazSureleriListesi
        : namazSureleriListesi.where((item) {
            return _lowerTr(item.name).contains(q) || '${item.id}' == q;
          }).toList();

    return Column(
      children: [
        Container(
          color: s.cardColor,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            style: s.getLatinStyle(size: 15),
            decoration: InputDecoration(
              hintText: 'Sûre adı veya numarası ara...',
              hintStyle: s.getLatinStyle(size: 14.5, color: s.textSecondary),
              prefixIcon: Icon(Icons.search, color: s.primaryColor),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: s.backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _surahTile(s, filtered[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildOkumalarimTab(AppSettings s) {
    final bookmarkedSurahs = namazSureleriListesi
        .where((e) => _bookmarks.contains(e.id))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: s.primaryColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KALDIĞINIZ SÛRE',
                      style: s.getLatinStyle(
                        size: 11,
                        weight: FontWeight.w700,
                        color: s.secondaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _lastSurah.name,
                      style: s.getLatinStyle(
                        size: 19,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sayfa ${_lastSurah.page} • ${_lastSurah.juz}. Cüz • $_lastTimeAgo',
                      style: s.getLatinStyle(
                        size: 12.5,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: s.secondaryColor,
                  foregroundColor: const Color(0xFF1F241E),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _openSurah(_lastSurah),
                child: const Text('Devam et →',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Kaydettiğim Sûreler (${bookmarkedSurahs.length})',
          style: s.getLatinStyle(size: 15, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (bookmarkedSurahs.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: s.cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8E4DF)),
            ),
            child: Text(
              'Henüz okumalarınıza sûre eklemediniz.\nHerhangi bir sûrenin sağındaki yer imi ikonuna basarak ekleyebilirsiniz.',
              textAlign: TextAlign.center,
              style: s.getLatinStyle(color: s.textSecondary),
            ),
          )
        else
          ...bookmarkedSurahs.map((surah) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _surahTile(s, surah),
              )),
      ],
    );
  }

  Widget _buildEtiketlerimTab(AppSettings s) {
    final allUsedTags = <String>{};
    for (final list in _tagsMap.values) {
      allUsedTags.addAll(list);
    }
    final filterChips = ['Tümü', ...allUsedTags.toList()..sort()];
    if (!filterChips.contains(_selectedTagFilter)) {
      _selectedTagFilter = 'Tümü';
    }

    final taggedSurahs = namazSureleriListesi.where((surah) {
      final tags = _tagsMap[surah.id] ?? [];
      if (tags.isEmpty) return false;
      if (_selectedTagFilter == 'Tümü') return true;
      return tags.contains(_selectedTagFilter);
    }).toList();

    return Column(
      children: [
        if (allUsedTags.isNotEmpty)
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: filterChips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final chip = filterChips[i];
                final active = _selectedTagFilter == chip;
                return ChoiceChip(
                  label: Text(chip),
                  selected: active,
                  selectedColor: s.secondaryColor,
                  onSelected: (_) => setState(() => _selectedTagFilter = chip),
                );
              },
            ),
          ),
        Expanded(
          child: taggedSurahs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Henüz etiket eklenmiş sûre yok.\nFihrist veya okuma ekranından etiket simgesine basarak sûreleri etiketleyebilirsiniz.',
                      textAlign: TextAlign.center,
                      style: s.getLatinStyle(color: s.textSecondary),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: taggedSurahs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _surahTile(s, taggedSurahs[i]),
                ),
        ),
      ],
    );
  }

  Widget _surahTile(AppSettings s, NamazSurahInfo surah) {
    final isLast = _lastSurah.id == surah.id;
    final isBookmarked = _bookmarks.contains(surah.id);
    final tags = _tagsMap[surah.id] ?? [];

    return InkWell(
      onTap: () => _openSurah(surah),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: s.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isLast ? s.primaryColor : const Color(0xFFE8E4DF),
            width: isLast ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: s.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${surah.id}',
                    style: s.getLatinStyle(
                      size: 14,
                      weight: FontWeight.w800,
                      color: s.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah.name,
                        style: s.getLatinStyle(
                          size: 16,
                          weight: FontWeight.w700,
                          color: s.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${surah.ayetCount} Âyet • ${surah.revelation} • Sayfa ${surah.page}',
                        style: s.getLatinStyle(
                          size: 12.5,
                          color: s.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Etiket Ekle',
                  icon: Icon(
                    tags.isNotEmpty ? Icons.label : Icons.label_outline,
                    color: tags.isNotEmpty ? s.primaryColor : s.textSecondary,
                    size: 21,
                  ),
                  onPressed: () => _openTagDialog(surah),
                ),
                IconButton(
                  tooltip: isBookmarked ? 'Okumalarımdan Kaldır' : 'Okumalarıma Ekle',
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: isBookmarked ? s.primaryColor : s.textSecondary,
                    size: 22,
                  ),
                  onPressed: () async {
                    await NamazSureleriStorage.toggleBookmark(surah.id);
                    _reloadMeta();
                  },
                ),
              ],
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: tags
                    .map((t) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: s.secondaryColor.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            t,
                            style: s.getLatinStyle(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: s.primaryColor,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NamazSureOkumaEkrani extends StatefulWidget {
  final AppSettings settings;
  final NamazSurahInfo surah;

  const NamazSureOkumaEkrani({
    super.key,
    required this.settings,
    required this.surah,
  });

  @override
  State<NamazSureOkumaEkrani> createState() => _NamazSureOkumaEkraniState();
}

class _NamazSureOkumaEkraniState extends State<NamazSureOkumaEkrani> {
  late NamazSurahInfo _currentSurah;
  List<NamazVerse> _verses = [];
  bool _loading = true;
  bool _hasError = false;
  bool _showOkunus = true;
  bool _showMeal = true;
  bool _isBookmarked = false;
  List<String> _tags = [];

  @override
  void initState() {
    super.initState();
    _currentSurah = widget.surah;
    _loadSurah(_currentSurah);
  }

  Future<void> _loadSurah(NamazSurahInfo surah) async {
    setState(() {
      _currentSurah = surah;
      _loading = true;
      _hasError = false;
    });

    await NamazSureleriStorage.setLastSurah(surah.id);
    final bms = await NamazSureleriStorage.getBookmarks();
    final allTags = await NamazSureleriStorage.getAllTags();
    if (mounted) {
      setState(() {
        _isBookmarked = bms.contains(surah.id);
        _tags = List<String>.from(allTags[surah.id] ?? []);
      });
    }

    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'namaz_sure_cache_v1_${surah.id}';
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      final list = _decodeVerses(cached);
      if (list.isNotEmpty) {
        if (mounted) {
          setState(() {
            _verses = list;
            _loading = false;
          });
        }
        return;
      }
    }

    List<NamazVerse> fetched = [];
    try {
      final res = await http
          .get(Uri.parse('https://api.acikkuran.com/surah/${surah.id}'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        final List rawVerses = data['verses'] as List;
        fetched = rawVerses.map((v) {
          final trObj = v['translation'];
          final mealText = trObj is Map ? (trObj['text'] ?? '').toString() : '';
          return NamazVerse(
            number: (v['verse_number'] as int?) ?? 1,
            arabic: (v['verse'] ?? '').toString().trim(),
            transcription: (v['transcription'] ?? '').toString().trim(),
            meal: mealText.replaceAll(RegExp(r'\[\d+\]'), '').trim(),
          );
        }).toList();
      }
    } catch (_) {}

    if (fetched.isEmpty) {
      try {
        final res = await http
            .get(Uri.parse(
                'https://api.alquran.cloud/v1/surah/${surah.id}/editions/quran-uthmani,tr.diyanet'))
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final List editions = jsonDecode(res.body)['data'] as List;
          if (editions.length >= 2) {
            final List arAyahs = editions[0]['ayahs'] as List;
            final List trAyahs = editions[1]['ayahs'] as List;
            for (int i = 0; i < arAyahs.length; i++) {
              final ar = arAyahs[i];
              final tr = i < trAyahs.length ? trAyahs[i] : null;
              fetched.add(NamazVerse(
                number: (ar['numberInSurah'] as int?) ?? (i + 1),
                arabic: (ar['text'] ?? '').toString().trim(),
                transcription: '',
                meal: tr != null ? (tr['text'] ?? '').toString().trim() : '',
              ));
            }
          }
        }
      } catch (_) {}
    }

    if (fetched.isNotEmpty) {
      final encoded = jsonEncode(fetched
          .map((e) => {
                'n': e.number,
                'a': e.arabic,
                't': e.transcription,
                'm': e.meal,
              })
          .toList());
      await prefs.setString(cacheKey, encoded);
      if (mounted) {
        setState(() {
          _verses = fetched;
          _loading = false;
        });
      }
    } else if (mounted) {
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  List<NamazVerse> _decodeVerses(String raw) {
    try {
      final List list = jsonDecode(raw) as List;
      return list
          .map((e) => NamazVerse(
                number: (e['n'] as int?) ?? 1,
                arabic: (e['a'] ?? '').toString(),
                transcription: (e['t'] ?? '').toString(),
                meal: (e['m'] ?? '').toString(),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _openTagDialog() async {
    final existing = List<String>.from(_tags);
    final customCtrl = TextEditingController();
    const presets = ['Ezberlenecek', 'Ezberledim', 'Namazda Okunan', 'Favori'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: widget.settings.cardColor,
          title: Text(
            '${_currentSurah.name} • Etiketler',
            style: widget.settings.getLatinStyle(size: 16.5, weight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: {...presets, ...existing}.map((tag) {
                    final selected = existing.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: selected,
                      selectedColor: widget.settings.secondaryColor,
                      onSelected: (val) {
                        setDialogState(() {
                          if (val) {
                            if (!existing.contains(tag)) existing.add(tag);
                          } else {
                            existing.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Yeni etiket yaz...',
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.add_circle,
                          color: widget.settings.primaryColor),
                      onPressed: () {
                        final t = customCtrl.text.trim();
                        if (t.isNotEmpty && !existing.contains(t)) {
                          setDialogState(() {
                            existing.add(t);
                            customCtrl.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.settings.primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await NamazSureleriStorage.saveTagsForSurah(
                    _currentSurah.id, existing);
                if (mounted) setState(() => _tags = existing);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final currentIdx =
        namazSureleriListesi.indexWhere((e) => e.id == _currentSurah.id);
    final hasPrev = currentIdx > 0;
    final hasNext =
        currentIdx >= 0 && currentIdx < namazSureleriListesi.length - 1;

    return Scaffold(
      backgroundColor: s.backgroundColor,
      appBar: AppBar(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentSurah.name,
              style: s.getLatinStyle(
                size: 17.5,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              '${_currentSurah.id}. Sûre • ${_currentSurah.ayetCount} Âyet • ${_currentSurah.revelation}',
              style: s.getLatinStyle(size: 11.5, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Etiket Ekle',
            icon: Icon(_tags.isNotEmpty ? Icons.label : Icons.label_outline),
            onPressed: _openTagDialog,
          ),
          IconButton(
            tooltip: _isBookmarked ? 'Okumalarımdan Kaldır' : 'Okumalarıma Ekle',
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () async {
              await NamazSureleriStorage.toggleBookmark(_currentSurah.id);
              setState(() => _isBookmarked = !_isBookmarked);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: s.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Okunuş'),
                  selected: _showOkunus,
                  selectedColor: s.secondaryColor.withValues(alpha: 0.55),
                  onSelected: (v) => setState(() => _showOkunus = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Meal'),
                  selected: _showMeal,
                  selectedColor: s.secondaryColor.withValues(alpha: 0.55),
                  onSelected: (v) => setState(() => _showMeal = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(color: s.primaryColor),
                  )
                : _hasError
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sûre yüklenemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.',
                                textAlign: TextAlign.center,
                                style: s.getLatinStyle(color: s.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: s.primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => _loadSurah(_currentSurah),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Tekrar Dene'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _verses.length + (_currentSurah.id != 1 ? 1 : 0),
                        itemBuilder: (_, idx) {
                          if (_currentSurah.id != 1 && idx == 0) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: s.cardColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: s.secondaryColor.withValues(alpha: 0.7),
                                ),
                              ),
                              child: Text(
                                'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: s.getArabicStyle(
                                  size: s.arabicFontSize,
                                  color: s.primaryColor,
                                ),
                              ),
                            );
                          }

                          final v = _verses[_currentSurah.id != 1 ? idx - 1 : idx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: s.cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE8E4DF)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: s.primaryColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${v.number}. Âyet',
                                        style: s.getLatinStyle(
                                          size: 12.5,
                                          weight: FontWeight.w700,
                                          color: s.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  v.arabic,
                                  textAlign: TextAlign.right,
                                  textDirection: TextDirection.rtl,
                                  style: s.getArabicStyle(),
                                ),
                                if (_showOkunus && v.transcription.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    v.transcription,
                                    style: s.getLatinStyle(
                                      size: s.latinFontSize + 0.5,
                                      weight: FontWeight.w600,
                                      color: s.primaryColor,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                if (_showMeal && v.meal.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    v.meal,
                                    style: s.getLatinStyle(
                                      color: s.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
          ),
          Container(
            color: s.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasPrev
                          ? () => _loadSurah(namazSureleriListesi[currentIdx - 1])
                          : null,
                      icon: const Icon(Icons.arrow_back_ios_new, size: 15),
                      label: Text(
                        hasPrev ? namazSureleriListesi[currentIdx - 1].name : 'İlk Sûre',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: s.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: hasNext
                          ? () => _loadSurah(namazSureleriListesi[currentIdx + 1])
                          : null,
                      icon: const Icon(Icons.arrow_forward_ios, size: 15),
                      label: Text(
                        hasNext ? namazSureleriListesi[currentIdx + 1].name : 'Son Sûre',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
