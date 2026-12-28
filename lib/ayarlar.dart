import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  String selectedCity = 'İstanbul';
  String selectedDistrict = 'Fatih';
  double? gpsLat;
  double? gpsLng;

  String themePreset = 'krem_bordo';
  Color customPrimary = const Color(0xFFB83232);
  Color customBg = const Color(0xFFF8F6F4);
  String? bgImagePath;

  String latinFont = 'Merriweather';
  String arabicFont = 'Amiri Quran';
  double latinFontSize = 15.0;
  double arabicFontSize = 26.0;
  bool persistentNotification = true;

  static const List<String> latinFontOptions = [
    'Merriweather',
    'Lora',
    'EB Garamond',
    'Crimson Pro',
    'Inter',
    'Plus Jakarta Sans',
    'Nunito',
  ];

  static const Map<String, String> latinFontLabels = {
    'Merriweather': 'Merriweather (Diyanet Kitap & Meal)',
    'Lora': 'Lora (Klasik Kitap Serif)',
    'EB Garamond': 'EB Garamond (Klasik Baskı)',
    'Crimson Pro': 'Crimson Pro (Zarif Eser)',
    'Inter': 'Inter (Modern Sade)',
    'Plus Jakarta Sans': 'Plus Jakarta Sans (Modern Net)',
    'Nunito': 'Nunito (Yumuşak)',
  };

  static const List<String> arabicFontOptions = [
    'Amiri Quran',
    'Scheherazade New',
    'Amiri',
    'Noto Naskh Arabic',
    'Lateef',
  ];

  static const Map<String, String> arabicFontLabels = {
    'Amiri Quran': 'Amiri Quran (Diyanet / Mushaf Hattı)',
    'Scheherazade New': 'Scheherazade New (Hamdullah / Klasik Hat)',
    'Amiri': 'Amiri (Klasik Nesih Hat)',
    'Noto Naskh Arabic': 'Noto Naskh Arabic (Modern Nesih)',
    'Lateef': 'Lateef (Akıcı Hat)',
  };

  static const Map<String, IconData> menuIconOptions = {
    'menu_book': Icons.menu_book_rounded,
    'auto_stories': Icons.auto_stories_rounded,
    'fingerprint': Icons.fingerprint_rounded,
    'auto_awesome': Icons.auto_awesome_rounded,
    'note_add': Icons.note_add_rounded,
    'stars': Icons.stars_rounded,
    'format_list_numbered': Icons.format_list_numbered_rounded,
    'favorite': Icons.favorite_rounded,
    'mosque': Icons.mosque_rounded,
    'shield': Icons.shield_rounded,
    'edit_note': Icons.edit_note_rounded,
    'wb_sunny': Icons.wb_sunny_rounded,
    'nights_stay': Icons.nights_stay_rounded,
    'spa': Icons.spa_rounded,
    'explore': Icons.explore_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'bookmark': Icons.bookmark_rounded,
    'library_books': Icons.library_books_rounded,
    'verified': Icons.verified_rounded,
    'brightness_7': Icons.brightness_7_rounded,
  };

  static const Map<String, Map<String, String>> defaultMenus = {
    'kuran': {'title': 'Kur\'an-ı Kerim', 'icon': 'auto_stories'},
    'dua': {'title': 'Duâ', 'icon': 'menu_book'},
    'zikir': {'title': 'Zikir', 'icon': 'fingerprint'},
    'salavat': {'title': 'Salavat-ı Şerife', 'icon': 'auto_awesome'},
    'kendin_ekle': {'title': 'Kendin Ekle', 'icon': 'note_add'},
    'esma_husna': {'title': 'Esmaül Hüsna', 'icon': 'stars'},
    'esma_1001': {'title': '1001 Esma', 'icon': 'format_list_numbered'},
  };

  Map<String, String> menuTitles = {
    for (final e in defaultMenus.entries) e.key: e.value['title']!,
  };

  Map<String, String> menuIcons = {
    for (final e in defaultMenus.entries) e.key: e.value['icon']!,
  };

  String getMenuTitle(String key) =>
      menuTitles[key] ?? defaultMenus[key]?['title'] ?? key;

  String getMenuIconKey(String key) =>
      menuIcons[key] ?? defaultMenus[key]?['icon'] ?? 'menu_book';

  IconData getMenuIcon(String key) =>
      menuIconOptions[getMenuIconKey(key)] ?? Icons.menu_book_rounded;

  Future<void> setMenuCustom(String key, String title, String iconKey) async {
    menuTitles[key] =
        title.trim().isEmpty ? (defaultMenus[key]?['title'] ?? key) : title.trim();
    menuIcons[key] = iconKey;
    await save();
  }

  Future<void> resetMenus() async {
    for (final e in defaultMenus.entries) {
      menuTitles[e.key] = e.value['title']!;
      menuIcons[e.key] = e.value['icon']!;
    }
    await save();
  }

  String get locationLabel => selectedDistrict.isNotEmpty
      ? '$selectedDistrict, $selectedCity'
      : selectedCity;

  Color get backgroundColor {
    if (themePreset == 'kagit_yesil') return const Color(0xFFF1F5EE);
    if (themePreset == 'ozel') return customBg;
    return const Color(0xFFF8F6F4);
  }

  Color get cardColor => const Color(0xFFFFFFFF);

  Color get primaryColor {
    if (themePreset == 'kagit_yesil') return const Color(0xFF2B5B45);
    if (themePreset == 'ozel') return customPrimary;
    return const Color(0xFFB83232);
  }

  Color get secondaryColor {
    if (themePreset == 'kagit_yesil') return const Color(0xFFC8A951);
    return const Color(0xFFD6B872);
  }

  Color get textPrimary => const Color(0xFF1F1F1F);
  Color get textSecondary => const Color(0xFF6E6A66);

  TextStyle getLatinStyle({
    double? size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) {
    final s = size ?? latinFontSize;
    final c = color ?? textPrimary;
    switch (latinFont) {
      case 'Plus Jakarta Sans':
        return GoogleFonts.plusJakartaSans(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Lora':
        return GoogleFonts.lora(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Merriweather':
        return GoogleFonts.merriweather(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'EB Garamond':
        return GoogleFonts.ebGaramond(
            fontSize: s + 1.5, fontWeight: weight, color: c, height: height);
      case 'Crimson Pro':
        return GoogleFonts.crimsonPro(
            fontSize: s + 1.5, fontWeight: weight, color: c, height: height);
      case 'Nunito':
        return GoogleFonts.nunito(
            fontSize: s, fontWeight: weight, color: c, height: height);
      default:
        return GoogleFonts.inter(
            fontSize: s, fontWeight: weight, color: c, height: height);
    }
  }

  TextTheme getAppTextTheme() {
    switch (latinFont) {
      case 'Plus Jakarta Sans':
        return GoogleFonts.plusJakartaSansTextTheme();
      case 'Lora':
        return GoogleFonts.loraTextTheme();
      case 'Merriweather':
        return GoogleFonts.merriweatherTextTheme();
      case 'EB Garamond':
        return GoogleFonts.ebGaramondTextTheme();
      case 'Crimson Pro':
        return GoogleFonts.crimsonProTextTheme();
      case 'Nunito':
        return GoogleFonts.nunitoTextTheme();
      default:
        return GoogleFonts.interTextTheme();
    }
  }

  TextStyle getArabicStyle({
    double? size,
    Color? color,
    double? height,
    Color? backgroundColor,
  }) {
    final s = size ?? arabicFontSize;
    final c = color ?? textPrimary;
    final h = height ?? 1.9;
    switch (arabicFont) {
      case 'Amiri Quran':
        return GoogleFonts.amiriQuran(
            fontSize: s, height: h, color: c, backgroundColor: backgroundColor);
      case 'Amiri':
        return GoogleFonts.amiri(
            fontSize: s, height: h, color: c, backgroundColor: backgroundColor);
      case 'Noto Naskh Arabic':
        return GoogleFonts.notoNaskhArabic(
            fontSize: s, height: h, color: c, backgroundColor: backgroundColor);
      case 'Lateef':
        return GoogleFonts.lateef(
            fontSize: s + 2,
            height: h - 0.1,
            color: c,
            backgroundColor: backgroundColor);
      default:
        return GoogleFonts.scheherazadeNew(
            fontSize: s, height: h, color: c, backgroundColor: backgroundColor);
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    selectedCity = prefs.getString('city') ?? 'İstanbul';
    selectedDistrict = prefs.getString('district') ?? 'Fatih';
    gpsLat = prefs.getDouble('gpsLat');
    gpsLng = prefs.getDouble('gpsLng');
    themePreset = prefs.getString('themePreset') ?? 'krem_bordo';
    customPrimary = Color(prefs.getInt('customPrimary') ?? 0xFFB83232);
    customBg = Color(prefs.getInt('customBg') ?? 0xFFF8F6F4);
    bgImagePath = prefs.getString('bgImagePath');

    final lf = prefs.getString('latinFont') ?? 'Merriweather';
    latinFont = latinFontOptions.contains(lf) ? lf : 'Merriweather';

    final af = prefs.getString('arabicFont') ?? 'Amiri Quran';
    arabicFont = arabicFontOptions.contains(af) ? af : 'Amiri Quran';

    latinFontSize = prefs.getDouble('latinFontSize') ?? 15.0;
    arabicFontSize = prefs.getDouble('arabicFontSize') ?? 26.0;
    persistentNotification = prefs.getBool('persistentNotification') ?? true;

    final mtRaw = prefs.getString('menu_titles_json');
    if (mtRaw != null) {
      final map = Map<String, String>.from(jsonDecode(mtRaw));
      menuTitles.addAll(map);
    }
    final miRaw = prefs.getString('menu_icons_json');
    if (miRaw != null) {
      final map = Map<String, String>.from(jsonDecode(miRaw));
      menuIcons.addAll(map);
    }
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('city', selectedCity);
    await prefs.setString('district', selectedDistrict);
    if (gpsLat != null && gpsLng != null) {
      await prefs.setDouble('gpsLat', gpsLat!);
      await prefs.setDouble('gpsLng', gpsLng!);
    } else {
      await prefs.remove('gpsLat');
      await prefs.remove('gpsLng');
    }
    await prefs.setString('themePreset', themePreset);
    await prefs.setInt('customPrimary', customPrimary.toARGB32());
    await prefs.setInt('customBg', customBg.toARGB32());
    if (bgImagePath != null) {
      await prefs.setString('bgImagePath', bgImagePath!);
    } else {
      await prefs.remove('bgImagePath');
    }
    await prefs.setString('latinFont', latinFont);
    await prefs.setString('arabicFont', arabicFont);
    await prefs.setDouble('latinFontSize', latinFontSize);
    await prefs.setDouble('arabicFontSize', arabicFontSize);
    await prefs.setBool('persistentNotification', persistentNotification);
    await prefs.setString('menu_titles_json', jsonEncode(menuTitles));
    await prefs.setString('menu_icons_json', jsonEncode(menuIcons));
    notifyListeners();
  }
}

class AyarlarScreen extends StatelessWidget {
  final AppSettings settings;
  final Future<void> Function()? onCancelPersistent;
  const AyarlarScreen({
    super.key,
    required this.settings,
    this.onCancelPersistent,
  });

  static const List<Color> _paletteColors = [
    Color(0xFFB83232),
    Color(0xFF2B5B45),
    Color(0xFF1E4E79),
    Color(0xFF6B4226),
    Color(0xFF4A3B69),
    Color(0xFF1F1F1F),
  ];

  static const List<Color> _bgOptions = [
    Color(0xFFF8F6F4),
    Color(0xFFF1F5EE),
    Color(0xFFF3EFE6),
    Color(0xFFEEF2F6),
  ];

  void _openMenuEditor(BuildContext context, String menuKey) {
    final titleCtrl =
        TextEditingController(text: settings.getMenuTitle(menuKey));
    var chosenIcon = settings.getMenuIconKey(menuKey);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: settings.cardColor,
          title: Text(
            'Menü ve İkon Düzenle',
            style: settings.getLatinStyle(size: 17, weight: FontWeight.w700),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Menü İsmi'),
                  ),
                  const SizedBox(height: 14),
                  Text('İkon Seç:',
                      style: settings.getLatinStyle(
                          size: 13, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppSettings.menuIconOptions.entries.map((e) {
                      final active = e.key == chosenIcon;
                      return GestureDetector(
                        onTap: () => setDialogState(() => chosenIcon = e.key),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: active
                                ? settings.primaryColor
                                : settings.primaryColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? settings.primaryColor
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            e.value,
                            color:
                                active ? Colors.white : settings.primaryColor,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: settings.primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await settings.setMenuCustom(
                    menuKey, titleCtrl.text, chosenIcon);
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
    final s = settings;
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: s.cardColor,
            child: TabBar(
              labelColor: s.primaryColor,
              unselectedLabelColor: s.textSecondary,
              indicatorColor: s.primaryColor,
              tabs: const [
                Tab(icon: Icon(Icons.palette_outlined), text: 'Görünüm & Font'),
                Tab(icon: Icon(Icons.tune_rounded), text: 'Menü & İkonlar'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. SEKME: GÖRÜNÜM & DİYANET FONTLARI
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Tema ve Renkler',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Krem & Bordo'),
                          selected: s.themePreset == 'krem_bordo',
                          onSelected: (_) {
                            s.themePreset = 'krem_bordo';
                            s.save();
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Kağıt-Yeşil'),
                          selected: s.themePreset == 'kagit_yesil',
                          onSelected: (_) {
                            s.themePreset = 'kagit_yesil';
                            s.save();
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Özel Renk'),
                          selected: s.themePreset == 'ozel',
                          onSelected: (_) {
                            s.themePreset = 'ozel';
                            s.save();
                          },
                        ),
                      ],
                    ),
                    if (s.themePreset == 'ozel') ...[
                      const SizedBox(height: 10),
                      Text('Özel Vurgu Rengi Seç:',
                          style: s.getLatinStyle(size: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        children: _paletteColors.map((c) {
                          return GestureDetector(
                            onTap: () {
                              s.customPrimary = c;
                              s.save();
                            },
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: c,
                              child: s.customPrimary == c
                                  ? const Icon(Icons.check,
                                      color: Colors.white, size: 16)
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Text('Özel Arka Plan Rengi Seç:',
                          style: s.getLatinStyle(size: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        children: _bgOptions.map((c) {
                          return GestureDetector(
                            onTap: () {
                              s.customBg = c;
                              s.save();
                            },
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: s.customBg == c
                                      ? s.primaryColor
                                      : Colors.grey,
                                  width: s.customBg == c ? 2.5 : 1,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ListTile(
                      tileColor: s.cardColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      title: const Text('Temaya Kendi Resmini Yükle'),
                      subtitle: Text(
                          s.bgImagePath == null ? 'Seçili resim yok' : 'Aktif'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s.bgImagePath != null)
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                s.bgImagePath = null;
                                s.save();
                              },
                            ),
                          IconButton(
                            icon: const Icon(Icons.add_photo_alternate),
                            onPressed: () async {
                              final picked = await ImagePicker()
                                  .pickImage(source: ImageSource.gallery);
                              if (picked != null) {
                                final dir =
                                    await getApplicationDocumentsDirectory();
                                final dest =
                                    '${dir.path}/risalet_theme_bg.jpg';
                                await File(picked.path).copy(dest);
                                s.bgImagePath = dest;
                                s.save();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 28),
                    Text('Sistem Geneli Yazı Tipi ve Boyut',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Buradan seçtiğiniz fontlar Duâ, Zikir, Esmâ ve Kur\'an dahil tüm sistemde geçerli olur.',
                      style:
                          s.getLatinStyle(size: 12.5, color: s.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: s.latinFont,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Türkçe / Meal / Sistem Fontu'),
                      items: AppSettings.latinFontOptions
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(
                                    AppSettings.latinFontLabels[f] ?? f),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          s.latinFont = v;
                          s.save();
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: s.arabicFont,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Arapça / Diyanet & Mushaf Hattı'),
                      items: AppSettings.arabicFontOptions
                          .map((f) => DropdownMenuItem(
                                value: f,
                                child: Text(
                                    AppSettings.arabicFontLabels[f] ?? f),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          s.arabicFont = v;
                          s.save();
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: s.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE8E4DF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
                            textAlign: TextAlign.right,
                            textDirection: TextDirection.rtl,
                            style: s.getArabicStyle(),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Rahmân ve Rahîm olan Allah\'ın adıyla.',
                            style: s.getLatinStyle(),
                          ),
                        ],
                      ),
                    ),
                    Slider(
                      min: 12,
                      max: 22,
                      value: s.latinFontSize,
                      label: 'Latin: ${s.latinFontSize.round()}',
                      onChanged: (v) {
                        s.latinFontSize = v;
                        s.save();
                      },
                    ),
                    Slider(
                      min: 20,
                      max: 38,
                      value: s.arabicFontSize,
                      label: 'Arapça: ${s.arabicFontSize.round()}',
                      onChanged: (v) {
                        s.arabicFontSize = v;
                        s.save();
                      },
                    ),
                    const Divider(height: 28),
                    Text('Kalıcı Bildirim Çubuğu ve İzinler',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    SwitchListTile(
                      title:
                          const Text('Kalıcı Bildirim Çubuğu (Sıradaki Vakit)'),
                      value: s.persistentNotification,
                      onChanged: (v) async {
                        s.persistentNotification = v;
                        await s.save();
                        if (!v && onCancelPersistent != null) {
                          await onCancelPersistent!();
                        }
                      },
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await Permission.notification.request();
                        await Permission.locationWhenInUse.request();
                        await Permission.ignoreBatteryOptimizations.request();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('İzin istekleri cihazınıza gönderildi.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.verified_user),
                      label: const Text('Bildirim, Konum ve Pil İzinlerini Al'),
                    ),
                  ],
                ),

                // 2. SEKME: MENÜ İSİMLERİ VE İKONLARI
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Menü İsimleri ve İkonları',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Ana sayfadaki bölümlerin isimlerini ve ikonlarını değiştirmek için üzerine dokunun.',
                      style:
                          s.getLatinStyle(size: 12.5, color: s.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ...AppSettings.defaultMenus.keys.map((key) {
                      return Card(
                        color: s.cardColor,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: s.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child:
                                Icon(s.getMenuIcon(key), color: s.primaryColor),
                          ),
                          title: Text(
                            s.getMenuTitle(key),
                            style: s.getLatinStyle(
                                size: 15, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Varsayılan: ${AppSettings.defaultMenus[key]!['title']}',
                            style: s.getLatinStyle(
                                size: 12, color: s.textSecondary),
                          ),
                          trailing:
                              Icon(Icons.edit_outlined, color: s.primaryColor),
                          onTap: () => _openMenuEditor(context, key),
                        ),
                      );
                    }),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await s.resetMenus();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Menü isimleri ve ikonlar sıfırlandı.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.restore),
                      label: const Text('Menüleri Varsayılana Sıfırla'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// AYARLAR DOSYASI SONU
