import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar.dart';

class NamazSurahInfo {
  final String key;
  final int id;
  final String name;
  final int ayetCount;
  final String revelation;
  final int page;
  final int juz;
  final int? startAyet;
  final int? endAyet;
  final String? sureNote;

  const NamazSurahInfo({
    required this.key,
    required this.id,
    required this.name,
    required this.ayetCount,
    required this.revelation,
    required this.page,
    required this.juz,
    this.startAyet,
    this.endAyet,
    this.sureNote,
  });

  String get shortSubtitle {
    final sNo = sureNote != null ? '$id. Sûre ($sureNote)' : '$id. Sûre';
    if (startAyet != null && endAyet != null) {
      return '$sNo • $startAyet-$endAyet. Âyet';
    }
    return sNo;
  }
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
  NamazSurahInfo(key: '1', id: 1, name: 'Fâtiha Sûresi', ayetCount: 7, revelation: 'Mekkî', page: 1, juz: 1),
  NamazSurahInfo(key: '2_285_286', id: 2, name: 'Âmenerrasûlü', ayetCount: 2, revelation: 'Medenî', page: 49, juz: 3, startAyet: 285, endAyet: 286, sureNote: 'Bakara'),
  NamazSurahInfo(key: '3_18_19', id: 3, name: 'Âl-i İmrân Sûresi', ayetCount: 2, revelation: 'Medenî', page: 52, juz: 3, startAyet: 18, endAyet: 19),
  NamazSurahInfo(key: '9_128_129', id: 9, name: 'Tevbe Sûresi', ayetCount: 2, revelation: 'Medenî', page: 207, juz: 11, startAyet: 128, endAyet: 129),
  NamazSurahInfo(key: '36', id: 36, name: 'Yâsîn Sûresi', ayetCount: 83, revelation: 'Mekkî', page: 440, juz: 22),
  NamazSurahInfo(key: '59_20_24', id: 59, name: 'Haşr Sûresi', ayetCount: 5, revelation: 'Medenî', page: 548, juz: 28, startAyet: 20, endAyet: 24),
  NamazSurahInfo(key: '93', id: 93, name: 'Duhâ Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 596, juz: 30),
  NamazSurahInfo(key: '94', id: 94, name: 'İnşirâh Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 596, juz: 30),
  NamazSurahInfo(key: '95', id: 95, name: 'Tîn Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 597, juz: 30),
  NamazSurahInfo(key: '96', id: 96, name: 'Alak Sûresi', ayetCount: 19, revelation: 'Mekkî', page: 597, juz: 30),
  NamazSurahInfo(key: '97', id: 97, name: 'Kadir Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 598, juz: 30),
  NamazSurahInfo(key: '98', id: 98, name: 'Beyyine Sûresi', ayetCount: 8, revelation: 'Medenî', page: 598, juz: 30),
  NamazSurahInfo(key: '99', id: 99, name: 'Zilzâl Sûresi', ayetCount: 8, revelation: 'Medenî', page: 599, juz: 30),
  NamazSurahInfo(key: '100', id: 100, name: 'Âdiyât Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 599, juz: 30),
  NamazSurahInfo(key: '101', id: 101, name: 'Kâria Sûresi', ayetCount: 11, revelation: 'Mekkî', page: 600, juz: 30),
  NamazSurahInfo(key: '102', id: 102, name: 'Tekâsür Sûresi', ayetCount: 8, revelation: 'Mekkî', page: 600, juz: 30),
  NamazSurahInfo(key: '103', id: 103, name: 'Asr Sûresi', ayetCount: 3, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(key: '104', id: 104, name: 'Hümeze Sûresi', ayetCount: 9, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(key: '105', id: 105, name: 'Fîl Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 601, juz: 30),
  NamazSurahInfo(key: '106', id: 106, name: 'Kureyş Sûresi', ayetCount: 4, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(key: '107', id: 107, name: 'Mâûn Sûresi', ayetCount: 7, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(key: '108', id: 108, name: 'Kevser Sûresi', ayetCount: 3, revelation: 'Mekkî', page: 602, juz: 30),
  NamazSurahInfo(key: '109', id: 109, name: 'Kâfirûn Sûresi', ayetCount: 6, revelation: 'Mekkî', page: 603, juz: 30),
  NamazSurahInfo(key: '110', id: 110, name: 'Nasr Sûresi', ayetCount: 3, revelation: 'Medenî', page: 603, juz: 30),
  NamazSurahInfo(key: '111', id: 111, name: 'Tebbet Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 603, juz: 30),
  NamazSurahInfo(key: '112', id: 112, name: 'İhlâs Sûresi', ayetCount: 4, revelation: 'Mekkî', page: 604, juz: 30),
  NamazSurahInfo(key: '113', id: 113, name: 'Felak Sûresi', ayetCount: 5, revelation: 'Mekkî', page: 604, juz: 30),
  NamazSurahInfo(key: '114', id: 114, name: 'Nâs Sûresi', ayetCount: 6, revelation: 'Mekkî', page: 604, juz: 30),
];

class NamazSureleriStorage {
  static const String _lastKey = 'namaz_sure_last_key_v2';
  static const String _lastTsKey = 'namaz_sure_last_ts_v2';
  static const String _bookmarksKey = 'namaz_sure_bookmarks_v2';
  static const String _tagsKey = 'namaz_sure_tags_v2';
  static const String _cachePrefix = 'namaz_sure_cache_v8_';

  static final ValueNotifier<int> cachedCountNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<bool> syncingNotifier = ValueNotifier<bool>(false);
  static bool _isSyncing = false;

  static NamazSurahInfo findByKey(String key) {
    return namazSureleriListesi.firstWhere(
      (s) => s.key == key,
      orElse: () => namazSureleriListesi.first,
    );
  }

  static Future<void> setLastSurah(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastKey, key);
    await prefs.setInt(_lastTsKey, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<({NamazSurahInfo surah, String timeAgo})> getLastSurah() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_lastKey) ?? namazSureleriListesi.first.key;
    final ts = prefs.getInt(_lastTsKey);
    return (surah: findByKey(key), timeAgo: formatTimeAgo(ts));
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

  static Future<List<String>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_bookmarksKey) ?? [];
  }

  static Future<void> toggleBookmark(String surahKey) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(await getBookmarks());
    if (list.contains(surahKey)) {
      list.remove(surahKey);
    } else {
      list.add(surahKey);
    }
    await prefs.setStringList(_bookmarksKey, list);
  }

  static Future<Map<String, List<String>>> getAllTags() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_tagsKey);
    if (raw == null) return {};
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw));
      final map = <String, List<String>>{};
      for (final e in decoded.entries) {
        if (e.value is List) {
          final tags = (e.value as List).map((x) => x.toString()).toList();
          if (tags.isNotEmpty) map[e.key] = tags;
        }
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveTagsForSurah(String surahKey, List<String> tags) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAllTags();
    final clean = tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (clean.isEmpty) {
      all.remove(surahKey);
    } else {
      all[surahKey] = clean;
    }
    await prefs.setString(_tagsKey, jsonEncode(all));
  }

  static String stripLeadingBesmele(String arabic, int surahId, int verseNum) {
    var out = arabic.trim().replaceAll('\uFEFF', '');
    if (surahId == 1 || verseNum != 1) return out;
    final plain = out
        .replaceAll('\u0671', '\u0627')
        .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (plain.startsWith('بسم الله الرحمن الرحيم')) {
      out = out.replaceFirst(RegExp(r'^\s*\S+\s+\S+\s+\S+\s+\S+\s*'), '').trim();
    }
    return out;
  }

  static bool _isArabicDiacritic(int code) {
    return (code >= 0x064B && code <= 0x065F) ||
        code == 0x0670 ||
        (code >= 0x06D6 && code <= 0x06ED) ||
        code == 0x0640;
  }

  static String _wordSkeleton(String word) {
    return word
        .replaceAll('\u0671', '\u0627')
        .replaceAll('\u0623', '\u0627')
        .replaceAll('\u0625', '\u0627')
        .replaceAll('\u0622', '\u0627')
        .replaceAll('\u0649', '\u064A')
        .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
  }

  static String _determineVasilHarakah(String word) {
    final plain = _wordSkeleton(word);
    const kasraExceptions = ['امشوا', 'اقضوا', 'ابنوا', 'ائتوا', 'امضوا'];
    for (final ex in kasraExceptions) {
      if (plain.startsWith(ex)) return '\u0650';
    }

    int consonantCount = 0;
    final units = word.runes.toList();
    for (int i = 0; i < units.length; i++) {
      final c = units[i];
      if (_isArabicDiacritic(c)) {
        if (c == 0x0651 && consonantCount == 2) {
          consonantCount = 3;
        }
        continue;
      }
      consonantCount++;
      if (consonantCount == 3) {
        for (int j = i + 1; j < units.length && _isArabicDiacritic(units[j]); j++) {
          if (units[j] == 0x064F) return '\u064F';
          if (units[j] == 0x064E || units[j] == 0x0650) return '\u0650';
        }
        return '\u0650';
      }
    }
    return '\u0650';
  }

  static String _insertMaddahLikeUthmani(String simpleWord, String uthmaniWord) {
    if (simpleWord.contains('\u0653') || simpleWord.contains('\u0622')) {
      return simpleWord;
    }
    final uRunes = uthmaniWord.runes.toList();
    int? medTargetChar;
    for (int i = 0; i < uRunes.length; i++) {
      if (uRunes[i] == 0x06E4) {
        for (int j = i - 1; j >= 0; j--) {
          final prev = uRunes[j];
          if (prev == 0x0627 ||
              prev == 0x0648 ||
              prev == 0x0649 ||
              prev == 0x064A ||
              prev == 0x0670) {
            medTargetChar = prev;
            break;
          }
        }
        break;
      }
    }
    if (medTargetChar == null) return simpleWord;

    final sRunes = simpleWord.runes.toList();
    for (int i = sRunes.length - 1; i >= 0; i--) {
      final ch = sRunes[i];
      final matches = ch == medTargetChar ||
          (medTargetChar == 0x0670 && (ch == 0x0670 || ch == 0x0627)) ||
          (medTargetChar == 0x0649 && (ch == 0x0649 || ch == 0x064A));
      if (matches) {
        final out = <int>[...sRunes];
        out.insert(i + 1, 0x0653);
        return String.fromCharCodes(out);
      }
    }
    return simpleWord;
  }

  static String toDiyanetImla(String simpleText, {String? uthmaniText}) {
    var s = simpleText.trim().replaceAll('\uFEFF', '');
    if (s.isEmpty) return s;

    final sWords = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final uWords = (uthmaniText ?? '')
        .trim()
        .replaceAll('\uFEFF', '')
        .split(RegExp(r'\s+'))
        .where((w) =>
            w.isNotEmpty &&
            w.replaceAll(RegExp(r'[\u06D6-\u06ED]'), '').isNotEmpty)
        .toList();

    if (sWords.isNotEmpty) {
      final firstS = sWords[0];
      final firstU = uWords.isNotEmpty ? uWords[0] : '';
      final startsWithVasil = firstU.startsWith('\u0671') ||
          RegExp(r'^\u0627[^\u064B-\u065F\u0670]').hasMatch(firstS);
      if (startsWithVasil && firstS.startsWith('\u0627')) {
        final isDefiniteArticle = firstU.startsWith('\u0671\u0644') ||
            (firstU.isEmpty &&
                RegExp(r'^\u0627\u0644[\u0652\u0640-\u06ED]?').hasMatch(firstS));
        final harakah = isDefiniteArticle ? '\u064E' : _determineVasilHarakah(firstS);
        sWords[0] = '\u0627$harakah${firstS.substring(1)}';
      }
    }

    if (uWords.isNotEmpty) {
      if (sWords.length == uWords.length) {
        for (int i = 0; i < sWords.length; i++) {
          if (uWords[i].contains('\u06E4')) {
            sWords[i] = _insertMaddahLikeUthmani(sWords[i], uWords[i]);
          }
        }
      } else {
        for (final uw in uWords) {
          if (!uw.contains('\u06E4')) continue;
          final uSkel = _wordSkeleton(uw);
          for (int i = 0; i < sWords.length; i++) {
            if (_wordSkeleton(sWords[i]) == uSkel) {
              sWords[i] = _insertMaddahLikeUthmani(sWords[i], uw);
            }
          }
        }
      }
    }

    var out = sWords.join(' ');
    out = out.replaceAll('يَا أَيُّهَا', 'يَآ اَيُّهَا');
    out = out.replaceAll('\u0625\u0650', '\u0627\u0650');
    out = out.replaceAll('\u0625', '\u0627');
    out = out.replaceAllMapped(
      RegExp(
          r'(^|\s)((?:[\u0648\u0641\u0628\u0644\u0643\u0633][\u064E\u064F\u0650]?){0,2})\u0623([\u064E\u064F])'),
      (m) => '${m.group(1) ?? ''}${m.group(2) ?? ''}\u0627${m.group(3) ?? ''}',
    );

    return out;
  }

  static String _turkishLower(String input) =>
      input.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  static String _turkishUpperChar(String ch) {
    if (ch == 'i') return 'İ';
    if (ch == 'ı') return 'I';
    return ch.toUpperCase();
  }

  static String formatTurkishOkunus(String raw) {
    var t = raw
        .replaceAll(r'$1', ' ')
        .replaceAll('ḳ', 'k')
        .replaceAll('Ḳ', 'K')
        .replaceAll('ṣ', 's')
        .replaceAll('Ṣ', 'S')
        .replaceAll('ŝ', 's')
        .replaceAll('Ŝ', 'S')
        .replaceAll('ḍ', 'd')
        .replaceAll('Ḍ', 'D')
        .replaceAll('ṭ', 't')
        .replaceAll('Ṭ', 'T')
        .replaceAll('ẓ', 'z')
        .replaceAll('Ẓ', 'Z')
        .replaceAll('ẕ', 'z')
        .replaceAll('Ẕ', 'Z')
        .replaceAll('ḫ', 'h')
        .replaceAll('Ḫ', 'H')
        .replaceAll('ḥ', 'h')
        .replaceAll('Ḥ', 'H')
        .replaceAll('ġ', 'ğ')
        .replaceAll('Ġ', 'Ğ')
        .replaceAll('s̱', 's')
        .replaceAll('S̱', 'S')
        .replaceAll('ʿ', '\'')
        .replaceAll('ʾ', '\'')
        .replaceAll('`', '\'')
        .replaceAll('’', '\'')
        .replaceAll('‘', '\'')
        .replaceAll(RegExp(r'[\u0323\u0331\u032E]'), '');

    t = _turkishLower(t).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty) return '';

    t = t.replaceAllMapped(
      RegExp(r"(^|\s)'"),
      (m) => m.group(1) ?? '',
    );
    t = t.replaceAll('-llâh', 'llâh');
    t = t.replaceAll('-llez', 'llez');
    t = t.replaceAll('-llet', 'llet');
    t = t.replaceAllMapped(
      RegExp(r"-l[-']?([a-zâîûğşçöüı])"),
      (m) => "'l-${m.group(1)}",
    );
    t = t.replaceAllMapped(
      RegExp(r'(^|\s)el(melik|hamd|kuddûs|azîz|hakîm|kebîr|kâri|tebb|mülk|kâfir)'),
      (m) => '${m.group(1)}el-${m.group(2)}',
    );
    t = t.replaceAllMapped(
      RegExp(r'-([rnsztşd])\1-?([a-zâîûğşçöüı])'),
      (m) => "'${m.group(1)}-${m.group(1)}${m.group(2)}",
    );

    final buf = StringBuffer();
    bool capNext = true;
    bool afterApostropheInWord = false;

    for (int i = 0; i < t.length; i++) {
      final ch = t[i];
      if (ch == ' ' || ch == '-') {
        buf.write(ch);
        capNext = true;
        afterApostropheInWord = false;
      } else if (ch == '\'') {
        buf.write(ch);
        if (!capNext) {
          afterApostropheInWord = true;
        }
      } else {
        if (capNext && !afterApostropheInWord) {
          buf.write(_turkishUpperChar(ch));
          capNext = false;
        } else {
          buf.write(ch);
          capNext = false;
        }
        afterApostropheInWord = false;
      }
    }
    return buf.toString();
  }

  static List<NamazVerse> decodeVerses(String raw, int surahId) {
    try {
      final List list = jsonDecode(raw) as List;
      final out = list.map((e) {
        final num = (e['n'] as int?) ?? 1;
        return NamazVerse(
          number: num,
          arabic: stripLeadingBesmele((e['a'] ?? '').toString(), surahId, num),
          transcription: formatTurkishOkunus((e['t'] ?? '').toString()),
          meal: (e['m'] ?? '').toString(),
        );
      }).toList();
      out.sort((a, b) => a.number.compareTo(b.number));
      return out;
    } catch (_) {
      return [];
    }
  }

  static Future<int> refreshCachedCount() async {
    final prefs = await SharedPreferences.getInstance();
    int count = 0;
    for (final s in namazSureleriListesi) {
      if (prefs.containsKey('$_cachePrefix${s.key}')) count++;
    }
    cachedCountNotifier.value = count;
    return count;
  }

  static Future<List<NamazVerse>> fetchAndCacheSurah(
    NamazSurahInfo surah, {
    bool forceRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    for (int v = 2; v <= 7; v++) {
      await prefs.remove('namaz_sure_cache_v${v}_${surah.key}');
    }

    final cacheKey = '$_cachePrefix${surah.key}';
    if (!forceRefresh) {
      final cached = prefs.getString(cacheKey);
      if (cached != null) {
        final list = decodeVerses(cached, surah.id);
        if (list.isNotEmpty) return list;
      }
    }

    List<NamazVerse> fetched = [];
    for (final mealEdition in ['tr.vakfi', 'tr.yazir']) {
      try {
        final res = await http
            .get(Uri.parse(
                'https://api.alquran.cloud/v1/surah/${surah.id}/editions/quran-simple,quran-uthmani,tr.transliteration,$mealEdition'))
            .timeout(const Duration(seconds: 22));
        if (res.statusCode == 200) {
          final List editions = jsonDecode(res.body)['data'] as List;
          if (editions.length >= 4) {
            final List arAyahs = editions[0]['ayahs'] as List;
            final List utAyahs = editions[1]['ayahs'] as List;
            final List okAyahs = editions[2]['ayahs'] as List;
            final List trAyahs = editions[3]['ayahs'] as List;
            for (int i = 0; i < arAyahs.length; i++) {
              final ar = arAyahs[i];
              final ut = i < utAyahs.length ? utAyahs[i] : null;
              final ok = i < okAyahs.length ? okAyahs[i] : null;
              final tr = i < trAyahs.length ? trAyahs[i] : null;
              final num = (ar['numberInSurah'] as int?) ?? (i + 1);
              final simpleStripped = stripLeadingBesmele(
                (ar['text'] ?? '').toString(),
                surah.id,
                num,
              );
              final uthmaniStripped = ut != null
                  ? stripLeadingBesmele(
                      (ut['text'] ?? '').toString(),
                      surah.id,
                      num,
                    )
                  : null;
              fetched.add(NamazVerse(
                number: num,
                arabic: toDiyanetImla(
                  simpleStripped,
                  uthmaniText: uthmaniStripped,
                ),
                transcription: ok != null
                    ? formatTurkishOkunus((ok['text'] ?? '').toString())
                    : '',
                meal: tr != null
                    ? (tr['text'] ?? '')
                        .toString()
                        .replaceAll(RegExp(r'\[\d+\]'), '')
                        .trim()
                    : '',
              ));
            }
          }
        }
      } catch (_) {}
      if (fetched.isNotEmpty) break;
    }

    if (fetched.isNotEmpty) {
      fetched.sort((a, b) => a.number.compareTo(b.number));
      if (surah.startAyet != null && surah.endAyet != null) {
        fetched = fetched
            .where((v) =>
                v.number >= surah.startAyet! && v.number <= surah.endAyet!)
            .toList();
      }
      final encoded = jsonEncode(fetched
          .map((e) => {
                'n': e.number,
                'a': e.arabic,
                't': e.transcription,
                'm': e.meal,
              })
          .toList());
      await prefs.setString(cacheKey, encoded);
      await refreshCachedCount();
    }
    return fetched;
  }

  static Future<bool> syncAllOffline({bool force = false}) async {
    if (_isSyncing) return false;
    _isSyncing = true;
    syncingNotifier.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final missing = <NamazSurahInfo>[];
      for (final s in namazSureleriListesi) {
        if (force || !prefs.containsKey('$_cachePrefix${s.key}')) {
          missing.add(s);
        }
      }
      await refreshCachedCount();
      if (missing.isEmpty) return true;

      for (int i = 0; i < missing.length; i += 4) {
        final batch = missing.sublist(
          i,
          (i + 4 > missing.length) ? missing.length : i + 4,
        );
        await Future.wait(
          batch.map((s) => fetchAndCacheSurah(s, forceRefresh: force)),
        );
      }
      final finalCount = await refreshCachedCount();
      return finalCount == namazSureleriListesi.length;
    } finally {
      _isSyncing = false;
      syncingNotifier.value = false;
    }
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
  List<String> _bookmarks = [];
  Map<String, List<String>> _tagsMap = {};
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
    NamazSureleriStorage.syncAllOffline();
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
    await NamazSureleriStorage.refreshCachedCount();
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
    final existing = List<String>.from(_tagsMap[surah.key] ?? []);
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
                await NamazSureleriStorage.saveTagsForSurah(surah.key, existing);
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
    final total = namazSureleriListesi.length;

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
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: NamazSureleriStorage.syncingNotifier,
            builder: (_, isSyncing, __) {
              return ValueListenableBuilder<int>(
                valueListenable: NamazSureleriStorage.cachedCountNotifier,
                builder: (_, cachedCount, __) {
                  final allDone = cachedCount >= total;
                  if (isSyncing) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Text(
                            '$cachedCount/$total',
                            style: s.getLatinStyle(
                                size: 12,
                                weight: FontWeight.w700,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return IconButton(
                    tooltip: allDone
                        ? 'Çevrimdışı Kullanıma Hazır ($cachedCount/$total)'
                        : 'Tümünü Çevrimdışı İndir ($cachedCount/$total)',
                    icon: Icon(
                      allDone
                          ? Icons.offline_pin_rounded
                          : Icons.cloud_download_outlined,
                      color: allDone ? s.secondaryColor : Colors.white,
                    ),
                    onPressed: () async {
                      final ok = await NamazSureleriStorage.syncAllOffline(
                          force: allDone);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Tüm sûreler ($total/$total) Diyanet imlâsıyla çevrimdışı kaydedildi.'
                                : 'İnternet bağlantısı kurulunca otomatik indirilecektir.'),
                          ),
                        );
                      }
                    },
                  );
                },
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: s.secondaryColor,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: s.getLatinStyle(size: 13.5, weight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(Icons.article_outlined, size: 19), text: 'Fihrist'),
            Tab(icon: Icon(Icons.bookmark_border_rounded, size: 19), text: 'Okumalar'),
            Tab(icon: Icon(Icons.label_outline_rounded, size: 19), text: 'Etiketlerim'),
          ],
        ),
      ),
      body: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: NamazSureleriStorage.syncingNotifier,
            builder: (_, isSyncing, __) {
              if (!isSyncing) return const SizedBox.shrink();
              return LinearProgressIndicator(
                color: s.secondaryColor,
                backgroundColor: s.primaryColor.withValues(alpha: 0.15),
              );
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildFihristTab(s),
                _buildOkumalarimTab(s),
                _buildEtiketlerimTab(s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFihristTab(AppSettings s) {
    final q = _lowerTr(_query.trim());
    final filtered = q.isEmpty
        ? namazSureleriListesi
        : namazSureleriListesi.where((item) {
            return _lowerTr(item.name).contains(q) ||
                _lowerTr(item.sureNote ?? '').contains(q) ||
                '${item.id}' == q;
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
        .where((e) => _bookmarks.contains(e.key))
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
                        size: 18,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_lastSurah.shortSubtitle} • $_lastTimeAgo',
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
      final tags = _tagsMap[surah.key] ?? [];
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
    final isLast = _lastSurah.key == surah.key;
    final isBookmarked = _bookmarks.contains(surah.key);
    final tags = _tagsMap[surah.key] ?? [];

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
                          size: 15.5,
                          weight: FontWeight.w700,
                          color: s.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        surah.shortSubtitle,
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
                  tooltip: isBookmarked ? 'Okumalardan Kaldır' : 'Okumalara Ekle',
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: isBookmarked ? s.primaryColor : s.textSecondary,
                    size: 22,
                  ),
                  onPressed: () async {
                    await NamazSureleriStorage.toggleBookmark(surah.key);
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
    widget.settings.ensureDiyanetFontLoaded();
    _loadSurah(_currentSurah);
  }

  TextStyle _getAnadoluArabicStyle(AppSettings s, {double? size, Color? color}) {
    final sz = size ?? s.arabicFontSize.clamp(22.0, 34.0);
    return s.getArabicStyle(
      size: sz,
      height: 2.05,
      color: color ?? s.textPrimary,
    );
  }

  String _toArabicIndicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }

  Future<void> _loadSurah(NamazSurahInfo surah) async {
    setState(() {
      _currentSurah = surah;
      _loading = true;
      _hasError = false;
    });

    await NamazSureleriStorage.setLastSurah(surah.key);
    final bms = await NamazSureleriStorage.getBookmarks();
    final allTags = await NamazSureleriStorage.getAllTags();
    if (mounted) {
      setState(() {
        _isBookmarked = bms.contains(surah.key);
        _tags = List<String>.from(allTags[surah.key] ?? []);
      });
    }

    final fetched = await NamazSureleriStorage.fetchAndCacheSurah(surah);
    if (mounted) {
      setState(() {
        _verses = fetched;
        _loading = false;
        _hasError = fetched.isEmpty;
      });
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
                    _currentSurah.key, existing);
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
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        final currentIdx =
            namazSureleriListesi.indexWhere((e) => e.key == _currentSurah.key);
        final hasPrev = currentIdx > 0;
        final hasNext =
            currentIdx >= 0 && currentIdx < namazSureleriListesi.length - 1;
        final showTopBesmele = _currentSurah.id != 1 && _currentSurah.id != 9;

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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: s.getLatinStyle(
                    size: 16,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _currentSurah.shortSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                tooltip: _isBookmarked ? 'Okumalardan Kaldır' : 'Okumalara Ekle',
                icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () async {
                  await NamazSureleriStorage.toggleBookmark(_currentSurah.key);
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
                                    'Bu sûre henüz cihaza indirilmemiş. İnternete bağlanıp tekrar deneyin; bir kez indirildiğinde internetsiz de açılacaktır.',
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
                            itemCount: _verses.length + (showTopBesmele ? 1 : 0),
                            itemBuilder: (_, idx) {
                              if (showTopBesmele && idx == 0) {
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
                                    style: _getAnadoluArabicStyle(
                                      s,
                                      color: s.primaryColor,
                                    ),
                                  ),
                                );
                              }

                              final v = _verses[showTopBesmele ? idx - 1 : idx];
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
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: v.arabic,
                                            style: _getAnadoluArabicStyle(s),
                                          ),
                                          const TextSpan(text: '  '),
                                          WidgetSpan(
                                            alignment: PlaceholderAlignment.middle,
                                            child: Container(
                                              width: 26,
                                              height: 26,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: s.secondaryColor
                                                    .withValues(alpha: 0.35),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: s.primaryColor
                                                      .withValues(alpha: 0.55),
                                                  width: 1.2,
                                                ),
                                              ),
                                              child: Text(
                                                _toArabicIndicDigits(v.number),
                                                style: s.getLatinStyle(
                                                  size: 12.5,
                                                  weight: FontWeight.w800,
                                                  color: s.primaryColor,
                                                  height: 1.0,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      textAlign: TextAlign.right,
                                      textDirection: TextDirection.rtl,
                                    ),
                                    if (_showOkunus && v.transcription.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        v.transcription,
                                        style: s.getLatinStyle(
                                          size: s.latinFontSize + 0.5,
                                          weight: FontWeight.w700,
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
                                          size: s.latinFontSize - 0.5,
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
      },
    );
  }
}
