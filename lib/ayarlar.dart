import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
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

  String themePreset = 'logo_tema';
  Color customPrimary = const Color(0xFF0E5A3D);
  Color customBg = const Color(0xFFF6F5F0);
  String? bgImagePath;

  String latinFont = 'Google Sans';
  String arabicFont = 'Amiri Quran';
  double latinFontSize = 15.0;
  double arabicFontSize = 26.0;
  bool persistentNotification = true;

  static const List<String> latinFontOptions = [
    'Google Sans',
    'Merriweather',
    'Arimo',
    'Nunito Sans',
    'Jost',
    'Montserrat',
    'Roboto',
    'Source Sans 3',
    'Open Sans',
  ];

  static const Map<String, String> latinFontLabels = {
    'Google Sans': 'Google Sans (Varsayılan / Ana Font)',
    'Merriweather': 'Merriweather (Diyanet Kitap & Meal)',
    'Arimo': 'Arimo (Helvetica Tarzı)',
    'Nunito Sans': 'Nunito Sans (Avenir Tarzı)',
    'Jost': 'Jost (Futura Tarzı)',
    'Montserrat': 'Montserrat (Proxima Nova Tarzı)',
    'Roboto': 'Roboto (Klasik Android)',
    'Source Sans 3': 'Source Sans 3 (Temiz Okuma)',
    'Open Sans': 'Open Sans (Dengeli & Açık)',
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

  static const List<String> islamicIconKeys = [
    'islamic_hilal_star',
    'islamic_kaaba',
    'islamic_dome',
    'islamic_rahle',
    'islamic_tesbih',
    'islamic_rub_el_hizb',
    'mosque',
    'menu_book',
    'auto_stories',
    'nights_stay',
    'bedtime',
    'auto_awesome',
    'stars',
    'brightness_7',
    'fingerprint',
    'volunteer_activism',
    'front_hand',
    'shield',
    'explore',
    'note_add',
  ];

  static const Map<String, IconData> materialIconMap = {
    'mosque': Icons.mosque_rounded,
    'menu_book': Icons.menu_book_rounded,
    'auto_stories': Icons.auto_stories_rounded,
    'nights_stay': Icons.nights_stay_rounded,
    'bedtime': Icons.bedtime_rounded,
    'auto_awesome': Icons.auto_awesome_rounded,
    'stars': Icons.stars_rounded,
    'brightness_7': Icons.brightness_7_rounded,
    'fingerprint': Icons.fingerprint_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'front_hand': Icons.front_hand_rounded,
    'shield': Icons.shield_rounded,
    'explore': Icons.explore_rounded,
    'note_add': Icons.note_add_rounded,
  };

  static const Map<String, Map<String, String>> defaultMenus = {
    'kuran': {'title': 'Kur\'an-ı Kerim', 'icon': 'islamic_rahle'},
    'dua': {'title': 'Duâ', 'icon': 'islamic_hilal_star'},
    'zikir': {'title': 'Zikir', 'icon': 'islamic_tesbih'},
    'salavat': {'title': 'Salavat-ı Şerife', 'icon': 'islamic_rub_el_hizb'},
    'kendin_ekle': {'title': 'Kendin Ekle', 'icon': 'note_add'},
    'esma_husna': {'title': 'Esmaül Hüsna', 'icon': 'islamic_dome'},
    'esma_1001': {'title': '1001 Esma', 'icon': 'islamic_kaaba'},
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
      menuIcons[key] ?? defaultMenus[key]?['icon'] ?? 'islamic_hilal_star';

  Widget buildIconByKey(String iconVal, {Color? color, double size = 24}) {
    final c = color ?? primaryColor;
    if (iconVal.startsWith('file:')) {
      final path = iconVal.substring(5);
      final f = File(path);
      if (f.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            f,
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
        );
      }
    }
    if (iconVal.startsWith('islamic_')) {
      return CustomPaint(
        size: Size(size, size),
        painter: _IslamicVectorPainter(iconVal, c),
      );
    }
    return Icon(
      materialIconMap[iconVal] ?? Icons.mosque_rounded,
      color: c,
      size: size,
    );
  }

  Widget buildMenuIcon(String menuKey, {Color? color, double size = 24}) {
    return buildIconByKey(getMenuIconKey(menuKey), color: color, size: size);
  }

  Future<void> setMenuCustom(String key, String title, String iconKey) async {
    menuTitles[key] = title.trim().isEmpty
        ? (defaultMenus[key]?['title'] ?? key)
        : title.trim();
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
    if (themePreset == 'krem_bordo') return const Color(0xFFF8F6F4);
    if (themePreset == 'kagit_yesil') return const Color(0xFFF1F5EE);
    if (themePreset == 'ozel') return customBg;
    return const Color(0xFFF6F5F0);
  }

  Color get cardColor => const Color(0xFFFFFFFF);

  Color get primaryColor {
    if (themePreset == 'krem_bordo') return const Color(0xFFB83232);
    if (themePreset == 'kagit_yesil') return const Color(0xFF2B5B45);
    if (themePreset == 'ozel') return customPrimary;
    return const Color(0xFF0E5A3D);
  }

  Color get secondaryColor {
    if (themePreset == 'krem_bordo') return const Color(0xFFD6B872);
    if (themePreset == 'kagit_yesil') return const Color(0xFFC8A951);
    return const Color(0xFFEBD077);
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
      case 'Merriweather':
        return GoogleFonts.merriweather(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Arimo':
        return GoogleFonts.arimo(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Nunito Sans':
        return GoogleFonts.nunitoSans(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Jost':
        return GoogleFonts.jost(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Montserrat':
        return GoogleFonts.montserrat(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Roboto':
        return GoogleFonts.roboto(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Source Sans 3':
        return GoogleFonts.sourceSans3(
            fontSize: s, fontWeight: weight, color: c, height: height);
      case 'Open Sans':
        return GoogleFonts.openSans(
            fontSize: s, fontWeight: weight, color: c, height: height);
      default:
        return GoogleFonts.googleSans(
            fontSize: s, fontWeight: weight, color: c, height: height);
    }
  }

  TextTheme getAppTextTheme() {
    switch (latinFont) {
      case 'Merriweather':
        return GoogleFonts.merriweatherTextTheme();
      case 'Arimo':
        return GoogleFonts.arimoTextTheme();
      case 'Nunito Sans':
        return GoogleFonts.nunitoSansTextTheme();
      case 'Jost':
        return GoogleFonts.jostTextTheme();
      case 'Montserrat':
        return GoogleFonts.montserratTextTheme();
      case 'Roboto':
        return GoogleFonts.robotoTextTheme();
      case 'Source Sans 3':
        return GoogleFonts.sourceSans3TextTheme();
      case 'Open Sans':
        return GoogleFonts.openSansTextTheme();
      default:
        return GoogleFonts.googleSansTextTheme();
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
    themePreset = prefs.getString('themePreset_v2') ?? 'logo_tema';
    customPrimary = Color(prefs.getInt('customPrimary') ?? 0xFF0E5A3D);
    customBg = Color(prefs.getInt('customBg') ?? 0xFFF6F5F0);
    bgImagePath = prefs.getString('bgImagePath');

    final lf = prefs.getString('latinFont_v2') ?? 'Google Sans';
    latinFont = latinFontOptions.contains(lf) ? lf : 'Google Sans';

    final af = prefs.getString('arabicFont') ?? 'Amiri Quran';
    arabicFont = arabicFontOptions.contains(af) ? af : 'Amiri Quran';

    latinFontSize = prefs.getDouble('latinFontSize') ?? 15.0;
    arabicFontSize = prefs.getDouble('arabicFontSize') ?? 26.0;
    persistentNotification = prefs.getBool('persistentNotification') ?? true;

    final mtRaw = prefs.getString('menu_titles_json');
    if (mtRaw != null) {
      menuTitles.addAll(Map<String, String>.from(jsonDecode(mtRaw)));
    }
    final miRaw = prefs.getString('menu_icons_json');
    if (miRaw != null) {
      menuIcons.addAll(Map<String, String>.from(jsonDecode(miRaw)));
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
    await prefs.setString('themePreset_v2', themePreset);
    await prefs.setInt('customPrimary', customPrimary.toARGB32());
    await prefs.setInt('customBg', customBg.toARGB32());
    if (bgImagePath != null) {
      await prefs.setString('bgImagePath', bgImagePath!);
    } else {
      await prefs.remove('bgImagePath');
    }
    await prefs.setString('latinFont_v2', latinFont);
    await prefs.setString('arabicFont', arabicFont);
    await prefs.setDouble('latinFontSize', latinFontSize);
    await prefs.setDouble('arabicFontSize', arabicFontSize);
    await prefs.setBool('persistentNotification', persistentNotification);
    await prefs.setString('menu_titles_json', jsonEncode(menuTitles));
    await prefs.setString('menu_icons_json', jsonEncode(menuIcons));
    notifyListeners();
  }
}

class _IslamicVectorPainter extends CustomPainter {
  final String type;
  final Color color;
  _IslamicVectorPainter(this.type, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (type == 'islamic_hilal_star') {
      final outer = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.45, h * 0.52), radius: w * 0.36));
      final inner = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.57, h * 0.47), radius: w * 0.29));
      canvas.drawPath(
          Path.combine(PathOperation.difference, outer, inner), fill);
      _drawStar(canvas, Offset(w * 0.72, h * 0.34), w * 0.13, fill);
    } else if (type == 'islamic_kaaba') {
      final body = Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.18, h * 0.16, w * 0.64, h * 0.68),
            Radius.circular(w * 0.07)));
      final band = Path()
        ..addRect(Rect.fromLTWH(w * 0.18, h * 0.31, w * 0.64, h * 0.11));
      final door = Path()
        ..addRect(Rect.fromLTWH(w * 0.56, h * 0.54, w * 0.13, h * 0.26));
      var kaaba = Path.combine(PathOperation.difference, body, band);
      kaaba = Path.combine(PathOperation.difference, kaaba, door);
      canvas.drawPath(kaaba, fill);
    } else if (type == 'islamic_tesbih') {
      const count = 10;
      for (int i = 0; i < count; i++) {
        final angle = (2 * math.pi * i) / count - math.pi / 2;
        final cx = w * 0.5 + math.cos(angle) * w * 0.29;
        final cy = h * 0.47 + math.sin(angle) * h * 0.29;
        canvas.drawCircle(Offset(cx, cy), w * 0.068, fill);
      }
      canvas.drawLine(
          Offset(w * 0.5, h * 0.76), Offset(w * 0.5, h * 0.90), stroke);
      canvas.drawCircle(Offset(w * 0.5, h * 0.90), w * 0.055, fill);
    } else if (type == 'islamic_rub_el_hizb') {
      final rect = Rect.fromCenter(
          center: Offset.zero, width: w * 0.54, height: h * 0.54);
      canvas.save();
      canvas.translate(w * 0.5, h * 0.5);
      canvas.drawRect(rect, stroke);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(rect, stroke);
      canvas.restore();
      canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.08, fill);
    } else if (type == 'islamic_dome') {
      final dome = Path()
        ..moveTo(w * 0.14, h * 0.84)
        ..lineTo(w * 0.14, h * 0.56)
        ..quadraticBezierTo(w * 0.14, h * 0.30, w * 0.42, h * 0.24)
        ..quadraticBezierTo(w * 0.70, h * 0.30, w * 0.70, h * 0.56)
        ..lineTo(w * 0.70, h * 0.84)
        ..close();
      canvas.drawPath(dome, fill);
      canvas.drawRect(
          Rect.fromLTWH(w * 0.76, h * 0.26, w * 0.10, h * 0.58), fill);
      canvas.drawLine(
          Offset(w * 0.42, h * 0.12), Offset(w * 0.42, h * 0.24), stroke);
      canvas.drawCircle(Offset(w * 0.42, h * 0.12), w * 0.045, fill);
    } else {
      final book = Path()
        ..moveTo(w * 0.14, h * 0.24)
        ..lineTo(w * 0.50, h * 0.38)
        ..lineTo(w * 0.86, h * 0.24)
        ..moveTo(w * 0.50, h * 0.38)
        ..lineTo(w * 0.50, h * 0.56)
        ..moveTo(w * 0.22, h * 0.84)
        ..lineTo(w * 0.72, h * 0.50)
        ..moveTo(w * 0.78, h * 0.84)
        ..lineTo(w * 0.28, h * 0.50);
      canvas.drawPath(book, stroke);
    }
  }

  void _drawStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.44;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p =
          Offset(center.dx + math.cos(a) * rad, center.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _IslamicVectorPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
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
    Color(0xFF0E5A3D),
    Color(0xFF0E3D37),
    Color(0xFF0B2239),
    Color(0xFFB83232),
    Color(0xFF2B5B45),
    Color(0xFF1E4E79),
    Color(0xFF6B4226),
    Color(0xFF4A3B69),
    Color(0xFF1F1F1F),
  ];

  static const List<Color> _bgOptions = [
    Color(0xFFF6F5F0),
    Color(0xFFF5F3EC),
    Color(0xFFF8F6F4),
    Color(0xFFF1F5EE),
    Color(0xFFEEF2F6),
  ];

  Future<String?> _pickIconFromFiles(
      BuildContext context, String menuKey) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    final lower = picked.name.toLowerCase();
    final isImg = lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');

    if (!isImg) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Lütfen PNG, JPG veya WEBP formatında ikon seçin.')),
        );
      }
      return null;
    }

    List<int>? bytes;
    if (picked.path != null && File(picked.path!).existsSync()) {
      bytes = await File(picked.path!).readAsBytes();
    } else if (picked.bytes != null) {
      bytes = picked.bytes;
    }
    if (bytes == null) return null;

    final dir = await getApplicationDocumentsDirectory();
    final ext = lower.endsWith('.png') ? 'png' : 'jpg';
    final dest =
        '${dir.path}/custom_icon_${menuKey}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(dest).writeAsBytes(bytes);
    return 'file:$dest';
  }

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
                  Text('İslami İkon Seç veya + ile Yükle:',
                      style: settings.getLatinStyle(
                          size: 13, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (chosenIcon.startsWith('file:'))
                        Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color:
                                settings.primaryColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: settings.primaryColor, width: 1.5),
                          ),
                          child: settings.buildIconByKey(chosenIcon, size: 28),
                        ),
                      ...AppSettings.islamicIconKeys.map((key) {
                        final active = key == chosenIcon;
                        return GestureDetector(
                          onTap: () => setDialogState(() => chosenIcon = key),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active
                                  ? settings.primaryColor
                                  : settings.primaryColor
                                      .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: settings.buildIconByKey(
                              key,
                              color:
                                  active ? Colors.white : settings.primaryColor,
                              size: 24,
                            ),
                          ),
                        );
                      }),
                      GestureDetector(
                        onTap: () async {
                          final customVal =
                              await _pickIconFromFiles(ctx, menuKey);
                          if (customVal != null) {
                            setDialogState(() => chosenIcon = customVal);
                          }
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color:
                                settings.secondaryColor.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: settings.primaryColor, width: 1.2),
                          ),
                          child: Icon(Icons.add,
                              color: settings.primaryColor, size: 26),
                        ),
                      ),
                    ],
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
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Tema ve Renkler',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: const Text('Risalet (Logo)'),
                          selected: s.themePreset == 'logo_tema',
                          onSelected: (_) {
                            s.themePreset = 'logo_tema';
                            s.save();
                          },
                        ),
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
                        runSpacing: 8,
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
                      key: ValueKey('latin_${s.latinFont}'),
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
                      title: const Text('Kalıcı Bildirim Çubuğu (Vakitler)'),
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
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Menü İsimleri ve İkonları',
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Düzenlemek için bir bölüme dokunun. İkon listesindeki + butonuyla dosyalarınızdan özel ikon yükleyebilirsiniz.',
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
                            child: s.buildMenuIcon(key,
                                color: s.primaryColor, size: 24),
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
