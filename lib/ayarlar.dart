import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  static const String diyanetFontFamily = 'Shaikh Hamdullah Mushaf';
  static const String _diyanetFontUrl =
      'https://kuran.diyanet.gov.tr/fonts/ShaikhHamdullahMushaf.ttf';

  String selectedCity = 'İstanbul';
  String selectedDistrict = 'Fatih';
  double? gpsLat;
  double? gpsLng;

  String themePreset = 'logo_tema';
  Color customPrimary = const Color(0xFF0E5A3D);
  Color customBg = const Color(0xFFF6F5F0);
  String? bgImagePath;

  String latinFont = 'Google Sans';
  String arabicFont = diyanetFontFamily;
  double latinFontSize = 15.0;
  double arabicFontSize = 26.0;
  bool persistentNotification = true;

  bool _diyanetFontLoaded = false;
  bool _diyanetFontLoading = false;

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
    diyanetFontFamily,
    'Amiri Quran',
    'Scheherazade New',
    'Amiri',
    'Noto Naskh Arabic',
    'Lateef',
  ];

  static const Map<String, String> arabicFontLabels = {
    diyanetFontFamily: 'Shaikh Hamdullah (Türkiye / Diyanet Hattı)',
    'Amiri Quran': 'Amiri Quran (Mushaf Hattı)',
    'Scheherazade New': 'Scheherazade New (Klasik Hat)',
    'Amiri': 'Amiri (Klasik Nesih Hat)',
    'Noto Naskh Arabic': 'Noto Naskh Arabic (Modern Nesih)',
    'Lateef': 'Lateef (Akıcı Hat)',
  };

  static const List<String> islamicIconKeys = [
    'islamic_allah',
    'islamic_muhammed',
    'islamic_dua_hands',
    'islamic_tesbih',
    'islamic_person_add',
    'islamic_kaaba',
    'islamic_dome',
    'islamic_lantern_moon',
    'islamic_hilal_star',
    'islamic_rub_el_hizb',
    'islamic_rahle',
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
    'esma_husna': {'title': 'Esmaül Hüsna', 'icon': 'islamic_allah'},
    'esma_1001': {'title': '1001 Esma', 'icon': 'islamic_kaaba'},
    'salavat': {'title': 'Salavat-ı Şerife', 'icon': 'islamic_muhammed'},
    'zikir': {'title': 'Zikir', 'icon': 'islamic_tesbih'},
    'dua': {'title': 'Duâ', 'icon': 'islamic_dua_hands'},
    'kendin_ekle': {'title': 'Kendin Ekle', 'icon': 'islamic_person_add'},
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
      menuIcons[key] ?? defaultMenus[key]?['icon'] ?? 'islamic_dua_hands';

  Widget buildIconByKey(String iconVal, {Color? color, double size = 24}) {
    final c = color ?? primaryColor;
    if (iconVal.startsWith('file:')) {
      final f = File(iconVal.substring(5));
      if (f.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            f,
            width: size,
            height: size,
            fit: BoxFit.contain,
            color: c,
            colorBlendMode: BlendMode.srcIn,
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
    return Icon(materialIconMap[iconVal] ?? Icons.mosque_rounded,
        color: c, size: size);
  }

  Widget buildMenuIcon(String menuKey, {Color? color, double size = 24}) =>
      buildIconByKey(getMenuIconKey(menuKey), color: color, size: size);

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

  String get locationLabel =>
      selectedDistrict.isNotEmpty ? '$selectedDistrict, $selectedCity' : selectedCity;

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

  Future<void> ensureDiyanetFontLoaded() async {
    if (_diyanetFontLoaded || _diyanetFontLoading) return;
    _diyanetFontLoading = true;
    try {
      try {
        final assetData =
            await rootBundle.load('assets/fonts/ShaikhHamdullahMushaf.ttf');
        final loader = FontLoader(diyanetFontFamily);
        loader.addFont(Future.value(assetData));
        await loader.load();
        _diyanetFontLoaded = true;
        notifyListeners();
        return;
      } catch (_) {}

      final dir = await getApplicationDocumentsDirectory();
      final localFile = File('${dir.path}/ShaikhHamdullahMushaf.ttf');
      if (!await localFile.exists() || await localFile.length() < 50000) {
        final res = await http
            .get(Uri.parse(_diyanetFontUrl))
            .timeout(const Duration(seconds: 20));
        if (res.statusCode == 200 && res.bodyBytes.length > 50000) {
          await localFile.writeAsBytes(res.bodyBytes, flush: true);
        }
      }

      if (await localFile.exists() && await localFile.length() > 50000) {
        final bytes = await localFile.readAsBytes();
        final loader = FontLoader(diyanetFontFamily);
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        _diyanetFontLoaded = true;
        notifyListeners();
      }
    } catch (_) {
    } finally {
      _diyanetFontLoading = false;
    }
  }

  TextStyle getLatinStyle(
      {double? size,
      FontWeight weight = FontWeight.w400,
      Color? color,
      double? height}) {
    final s = size ?? latinFontSize, c = color ?? textPrimary;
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

  TextStyle getArabicStyle(
      {double? size, Color? color, double? height, Color? backgroundColor}) {
    final s = size ?? arabicFontSize, c = color ?? textPrimary, h = height ?? 1.9;
    switch (arabicFont) {
      case diyanetFontFamily:
        if (_diyanetFontLoaded) {
          return TextStyle(
            fontFamily: diyanetFontFamily,
            fontSize: s + 2,
            height: h + 0.1,
            color: c,
            backgroundColor: backgroundColor,
          );
        }
        return GoogleFonts.amiriQuran(
            fontSize: s, height: h, color: c, backgroundColor: backgroundColor);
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
    final af = prefs.getString('arabicFont_v2') ?? diyanetFontFamily;
    arabicFont = arabicFontOptions.contains(af) ? af : diyanetFontFamily;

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
    ensureDiyanetFontLoaded();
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
    await prefs.setString('arabicFont_v2', arabicFont);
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
    final w = size.width, h = size.height;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (type == 'islamic_allah') {
      _drawArabicGlyph(
          canvas, Offset(w * 0.5, h * 0.48), 'اَللّٰهُ', w * 0.64, color);
    } else if (type == 'islamic_muhammed') {
      final thin = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.026
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      canvas.drawPath(
        Path()
          ..moveTo(w * 0.46, h * 0.04)
          ..lineTo(w * 0.49, h * 0.11)
          ..lineTo(w * 0.54, h * 0.03)
          ..lineTo(w * 0.51, h * 0.04)
          ..lineTo(w * 0.49, h * 0.08)
          ..lineTo(w * 0.47, h * 0.03)
          ..close(),
        fill,
      );

      canvas.drawPath(
        Path()
          ..moveTo(w * 0.71, h * 0.10)
          ..quadraticBezierTo(w * 0.50, h * 0.16, w * 0.34, h * 0.28)
          ..quadraticBezierTo(w * 0.31, h * 0.32, w * 0.36, h * 0.35)
          ..quadraticBezierTo(w * 0.35, h * 0.31, w * 0.38, h * 0.28)
          ..quadraticBezierTo(w * 0.54, h * 0.18, w * 0.70, h * 0.12)
          ..close(),
        fill,
      );

      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.28, h * 0.16),
            width: w * 0.075,
            height: h * 0.065),
        thin,
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.31, h * 0.17)
          ..quadraticBezierTo(w * 0.25, h * 0.27, w * 0.13, h * 0.32)
          ..quadraticBezierTo(w * 0.24, h * 0.24, w * 0.30, h * 0.15)
          ..close(),
        fill,
      );

      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.84, h * 0.19),
            width: w * 0.065,
            height: h * 0.06),
        thin,
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.86, h * 0.21)
          ..quadraticBezierTo(w * 0.78, h * 0.27, w * 0.68, h * 0.31)
          ..quadraticBezierTo(w * 0.77, h * 0.25, w * 0.84, h * 0.20)
          ..close(),
        fill,
      );

      canvas.drawPath(
        Path()
          ..moveTo(w * 0.52, h * 0.25)
          ..lineTo(w * 0.53, h * 0.31)
          ..lineTo(w * 0.56, h * 0.26)
          ..lineTo(w * 0.59, h * 0.31)
          ..lineTo(w * 0.60, h * 0.24),
        thin..strokeWidth = w * 0.030,
      );
      canvas.drawLine(
        Offset(w * 0.67, h * 0.36),
        Offset(w * 0.53, h * 0.44),
        thin..strokeWidth = w * 0.030,
      );

      canvas.drawPath(
        Path()
          ..moveTo(w * 0.72, h * 0.45)
          ..cubicTo(w * 0.74, h * 0.37, w * 0.88, h * 0.38, w * 0.90, h * 0.49)
          ..lineTo(w * 0.95, h * 0.62)
          ..lineTo(w * 0.91, h * 0.64)
          ..quadraticBezierTo(w * 0.76, h * 0.63, w * 0.61, h * 0.68)
          ..quadraticBezierTo(w * 0.59, h * 0.77, w * 0.68, h * 0.86)
          ..lineTo(w * 0.66, h * 0.92)
          ..quadraticBezierTo(w * 0.52, h * 0.89, w * 0.50, h * 0.74)
          ..quadraticBezierTo(w * 0.50, h * 0.63, w * 0.66, h * 0.58)
          ..lineTo(w * 0.84, h * 0.54)
          ..cubicTo(w * 0.84, h * 0.46, w * 0.75, h * 0.45, w * 0.72, h * 0.49)
          ..close(),
        fill,
      );

      canvas.drawPath(
        Path()
          ..moveTo(w * 0.43, h * 0.36)
          ..quadraticBezierTo(w * 0.50, h * 0.54, w * 0.52, h * 0.73)
          ..cubicTo(w * 0.50, h * 0.88, w * 0.25, h * 0.96, w * 0.17, h * 0.84)
          ..quadraticBezierTo(w * 0.16, h * 0.76, w * 0.21, h * 0.68)
          ..lineTo(w * 0.25, h * 0.74)
          ..quadraticBezierTo(w * 0.22, h * 0.81, w * 0.28, h * 0.85)
          ..cubicTo(w * 0.37, h * 0.87, w * 0.46, h * 0.78, w * 0.46, h * 0.68)
          ..quadraticBezierTo(w * 0.45, h * 0.53, w * 0.40, h * 0.41)
          ..close(),
        fill,
      );

      final aleyhiStroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.024
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas.drawLine(
          Offset(w * 0.09, h * 0.48), Offset(w * 0.23, h * 0.36), aleyhiStroke);
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.05, h * 0.39)
          ..quadraticBezierTo(w * 0.09, h * 0.47, w * 0.11, h * 0.56)
          ..lineTo(w * 0.28, h * 0.55),
        aleyhiStroke,
      );
      canvas.drawLine(
          Offset(w * 0.14, h * 0.44), Offset(w * 0.14, h * 0.56), aleyhiStroke);
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.22, h * 0.39)
          ..quadraticBezierTo(w * 0.27, h * 0.47, w * 0.24, h * 0.56),
        aleyhiStroke,
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.35, h * 0.52)
          ..quadraticBezierTo(w * 0.29, h * 0.56, w * 0.37, h * 0.58)
          ..quadraticBezierTo(w * 0.26, h * 0.64, w * 0.10, h * 0.61),
        aleyhiStroke,
      );
      canvas.drawCircle(Offset(w * 0.24, h * 0.68), w * 0.013, fill);
      canvas.drawCircle(Offset(w * 0.27, h * 0.67), w * 0.013, fill);
      canvas.drawLine(
          Offset(w * 0.08, h * 0.69), Offset(w * 0.16, h * 0.66), aleyhiStroke);

      canvas.drawLine(
          Offset(w * 0.40, h * 0.92),
          Offset(w * 0.43, h * 0.96),
          thin..strokeWidth = w * 0.028);
      canvas.drawCircle(Offset(w * 0.47, h * 0.91), w * 0.016, fill);
    } else if (type == 'islamic_person_add') {
      canvas.saveLayer(Offset.zero & size, Paint());
      canvas.drawCircle(Offset(w * 0.41, h * 0.30), w * 0.19, fill);
      final body = Path()
        ..moveTo(w * 0.10, h * 0.80)
        ..lineTo(w * 0.10, h * 0.70)
        ..quadraticBezierTo(w * 0.10, h * 0.53, w * 0.41, h * 0.53)
        ..quadraticBezierTo(w * 0.72, h * 0.53, w * 0.72, h * 0.70)
        ..lineTo(w * 0.72, h * 0.80)
        ..quadraticBezierTo(w * 0.72, h * 0.83, w * 0.68, h * 0.83)
        ..lineTo(w * 0.14, h * 0.83)
        ..quadraticBezierTo(w * 0.10, h * 0.83, w * 0.10, h * 0.80)
        ..close();
      canvas.drawPath(body, fill);
      canvas.drawCircle(
        Offset(w * 0.71, h * 0.71),
        w * 0.24,
        Paint()..blendMode = BlendMode.clear,
      );
      final badgeStroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.055
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawCircle(Offset(w * 0.71, h * 0.71), w * 0.195, badgeStroke);
      canvas.drawLine(
          Offset(w * 0.62, h * 0.71), Offset(w * 0.80, h * 0.71), badgeStroke);
      canvas.drawLine(
          Offset(w * 0.71, h * 0.62), Offset(w * 0.71, h * 0.80), badgeStroke);
      canvas.restore();
    } else if (type == 'islamic_dua_hands') {
      final handStroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      final detailStroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.024
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      final leftHand = Path()
        ..moveTo(w * 0.13, h * 0.78)
        ..quadraticBezierTo(w * 0.06, h * 0.64, w * 0.08, h * 0.42)
        ..quadraticBezierTo(w * 0.09, h * 0.34, w * 0.15, h * 0.35)
        ..quadraticBezierTo(w * 0.18, h * 0.36, w * 0.19, h * 0.45)
        ..lineTo(w * 0.28, h * 0.18)
        ..quadraticBezierTo(w * 0.32, h * 0.12, w * 0.37, h * 0.15)
        ..quadraticBezierTo(w * 0.42, h * 0.12, w * 0.48, h * 0.18)
        ..quadraticBezierTo(w * 0.50, h * 0.24, w * 0.48, h * 0.34)
        ..quadraticBezierTo(w * 0.43, h * 0.54, w * 0.44, h * 0.62)
        ..quadraticBezierTo(w * 0.44, h * 0.72, w * 0.39, h * 0.85);
      canvas.drawPath(leftHand, handStroke);
      canvas.drawLine(
          Offset(w * 0.35, h * 0.16), Offset(w * 0.26, h * 0.42), detailStroke);
      canvas.drawLine(
          Offset(w * 0.42, h * 0.15), Offset(w * 0.33, h * 0.44), detailStroke);
      canvas.drawLine(
          Offset(w * 0.18, h * 0.44), Offset(w * 0.18, h * 0.62), detailStroke);

      final rightHand = Path()
        ..moveTo(w * 0.87, h * 0.78)
        ..quadraticBezierTo(w * 0.94, h * 0.64, w * 0.92, h * 0.42)
        ..quadraticBezierTo(w * 0.91, h * 0.34, w * 0.85, h * 0.35)
        ..quadraticBezierTo(w * 0.82, h * 0.36, w * 0.81, h * 0.45)
        ..lineTo(w * 0.72, h * 0.18)
        ..quadraticBezierTo(w * 0.68, h * 0.12, w * 0.63, h * 0.15)
        ..quadraticBezierTo(w * 0.58, h * 0.12, w * 0.52, h * 0.18)
        ..quadraticBezierTo(w * 0.50, h * 0.24, w * 0.52, h * 0.34)
        ..quadraticBezierTo(w * 0.57, h * 0.54, w * 0.56, h * 0.62)
        ..quadraticBezierTo(w * 0.56, h * 0.72, w * 0.61, h * 0.85);
      canvas.drawPath(rightHand, handStroke);
      canvas.drawLine(
          Offset(w * 0.65, h * 0.16), Offset(w * 0.74, h * 0.42), detailStroke);
      canvas.drawLine(
          Offset(w * 0.58, h * 0.15), Offset(w * 0.67, h * 0.44), detailStroke);
      canvas.drawLine(
          Offset(w * 0.82, h * 0.44), Offset(w * 0.82, h * 0.62), detailStroke);
    } else if (type == 'islamic_rub_el_hizb') {
      final r1 =
          Rect.fromCenter(center: Offset.zero, width: w * 0.64, height: h * 0.64);
      final r2 =
          Rect.fromCenter(center: Offset.zero, width: w * 0.48, height: h * 0.48);
      canvas.save();
      canvas.translate(w * 0.5, h * 0.5);
      canvas.drawRect(r1, fill);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(r1, fill);
      final innerStroke = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05
        ..isAntiAlias = true;
      canvas.drawRect(r2, innerStroke);
      canvas.rotate(-math.pi / 4);
      canvas.drawRect(r2, innerStroke);
      canvas.restore();
      _drawArabicGlyph(
          canvas, Offset(w * 0.5, h * 0.46), 'محمد', w * 0.25, Colors.white);
    } else if (type == 'islamic_hilal_star') {
      final outer = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.45, h * 0.52), radius: w * 0.37));
      final inner = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.57, h * 0.46), radius: w * 0.30));
      canvas.drawPath(
          Path.combine(PathOperation.difference, outer, inner), stroke);
      _drawStar(canvas, Offset(w * 0.72, h * 0.32), w * 0.14, stroke);
    } else if (type == 'islamic_lantern_moon') {
      final outer = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.44, h * 0.52), radius: w * 0.38));
      final inner = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(w * 0.58, h * 0.45), radius: w * 0.31));
      canvas.drawPath(
          Path.combine(PathOperation.difference, outer, inner), fill);
      canvas.drawLine(Offset(w * 0.57, h * 0.16), Offset(w * 0.57, h * 0.31),
          stroke..strokeWidth = w * 0.04);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.49, h * 0.31, w * 0.16, h * 0.26),
              Radius.circular(w * 0.05)),
          fill);
      canvas.drawCircle(Offset(w * 0.78, h * 0.24), w * 0.04, fill);
      canvas.drawCircle(Offset(w * 0.85, h * 0.44), w * 0.035, fill);
      canvas.drawCircle(Offset(w * 0.76, h * 0.62), w * 0.04, fill);
    } else if (type == 'islamic_kaaba') {
      final leftFace = Path()
        ..moveTo(w * 0.14, h * 0.27)
        ..lineTo(w * 0.49, h * 0.14)
        ..lineTo(w * 0.49, h * 0.84)
        ..lineTo(w * 0.14, h * 0.84)
        ..close();
      final rightFace = Path()
        ..moveTo(w * 0.51, h * 0.14)
        ..lineTo(w * 0.86, h * 0.27)
        ..lineTo(w * 0.86, h * 0.84)
        ..lineTo(w * 0.51, h * 0.84)
        ..close();
      canvas.drawPath(leftFace, fill);
      canvas.drawPath(rightFace, fill);
      final band = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045;
      canvas.drawLine(
          Offset(w * 0.14, h * 0.38), Offset(w * 0.49, h * 0.27), band);
      canvas.drawLine(
          Offset(w * 0.51, h * 0.27), Offset(w * 0.86, h * 0.38), band);
      canvas.drawRect(
          Rect.fromLTWH(w * 0.59, h * 0.58, w * 0.10, h * 0.24),
          band..strokeWidth = w * 0.035);
      canvas.drawLine(Offset(w * 0.08, h * 0.88), Offset(w * 0.92, h * 0.88),
          stroke..strokeWidth = w * 0.055);
    } else if (type == 'islamic_tesbih') {
      final topArc = Path()
        ..moveTo(w * 0.14, h * 0.44)
        ..cubicTo(w * 0.14, h * 0.24, w * 0.48, h * 0.20, w * 0.72, h * 0.51);
      final bottomArc = Path()
        ..moveTo(w * 0.14, h * 0.44)
        ..cubicTo(w * 0.14, h * 0.60, w * 0.34, h * 0.56, w * 0.44, h * 0.48)
        ..cubicTo(w * 0.54, h * 0.42, w * 0.64, h * 0.50, w * 0.70, h * 0.54);

      void drawBeadsAlong(Path p, int count, double radius) {
        for (final metric in p.computeMetrics()) {
          for (int i = 0; i < count; i++) {
            final t = count == 1 ? 0.5 : i / (count - 1);
            final pos =
                metric.getTangentForOffset(metric.length * t)?.position;
            if (pos != null) {
              canvas.drawCircle(pos, radius, fill);
            }
          }
        }
      }

      drawBeadsAlong(topArc, 13, w * 0.024);
      drawBeadsAlong(bottomArc, 10, w * 0.024);

      canvas.drawCircle(Offset(w * 0.74, h * 0.57), w * 0.048, fill);
      canvas.drawCircle(Offset(w * 0.75, h * 0.65), w * 0.032, fill);
      canvas.drawCircle(Offset(w * 0.79, h * 0.70), w * 0.032, fill);

      final tassel = Path()
        ..moveTo(w * 0.80, h * 0.71)
        ..quadraticBezierTo(w * 0.90, h * 0.66, w * 0.84, h * 0.46)
        ..lineTo(w * 0.88, h * 0.34)
        ..lineTo(w * 0.84, h * 0.42)
        ..lineTo(w * 0.85, h * 0.31)
        ..lineTo(w * 0.81, h * 0.44)
        ..quadraticBezierTo(w * 0.86, h * 0.64, w * 0.79, h * 0.70)
        ..close();
      canvas.drawPath(tassel, fill);
    } else if (type == 'islamic_dome') {
      canvas.drawRect(
          Rect.fromLTWH(w * 0.16, h * 0.28, w * 0.13, h * 0.60), fill);
      canvas.drawRect(
          Rect.fromLTWH(w * 0.13, h * 0.56, w * 0.19, h * 0.05), fill);
      canvas.drawRect(
          Rect.fromLTWH(w * 0.14, h * 0.38, w * 0.17, h * 0.04), fill);
      canvas.drawLine(Offset(w * 0.225, h * 0.10), Offset(w * 0.225, h * 0.28),
          stroke..strokeWidth = w * 0.04);
      final dome = Path()
        ..moveTo(w * 0.34, h * 0.74)
        ..quadraticBezierTo(w * 0.34, h * 0.44, w * 0.60, h * 0.36)
        ..quadraticBezierTo(w * 0.86, h * 0.44, w * 0.86, h * 0.74)
        ..close();
      canvas.drawPath(dome, fill);
      canvas.drawRect(
          Rect.fromLTWH(w * 0.32, h * 0.76, w * 0.56, h * 0.12), fill);
      canvas.drawLine(Offset(w * 0.60, h * 0.28), Offset(w * 0.60, h * 0.36),
          stroke..strokeWidth = w * 0.04);
      canvas.drawLine(Offset(w * 0.08, h * 0.88), Offset(w * 0.92, h * 0.88),
          stroke..strokeWidth = w * 0.055);
    } else {
      final leftPage = Path()
        ..moveTo(w * 0.14, h * 0.34)
        ..quadraticBezierTo(w * 0.32, h * 0.36, w * 0.49, h * 0.48)
        ..lineTo(w * 0.49, h * 0.62)
        ..lineTo(w * 0.14, h * 0.48)
        ..close();
      final rightPage = Path()
        ..moveTo(w * 0.86, h * 0.34)
        ..quadraticBezierTo(w * 0.68, h * 0.36, w * 0.51, h * 0.48)
        ..lineTo(w * 0.51, h * 0.62)
        ..lineTo(w * 0.86, h * 0.48)
        ..close();
      canvas.drawPath(leftPage, fill);
      canvas.drawPath(rightPage, fill);
      canvas.drawLine(Offset(w * 0.10, h * 0.52), Offset(w * 0.50, h * 0.68),
          stroke..strokeWidth = w * 0.065);
      canvas.drawLine(Offset(w * 0.90, h * 0.52), Offset(w * 0.50, h * 0.68),
          stroke..strokeWidth = w * 0.065);
      canvas.drawLine(Offset(w * 0.20, h * 0.84), Offset(w * 0.50, h * 0.68),
          stroke..strokeWidth = w * 0.065);
      canvas.drawLine(Offset(w * 0.80, h * 0.84), Offset(w * 0.50, h * 0.68),
          stroke..strokeWidth = w * 0.065);
    }
  }

  void _drawArabicGlyph(Canvas canvas, Offset center, String text,
      double fontSize, Color c) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: GoogleFonts.amiri(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: c,
              height: 1.0)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.44;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(
          center.dx + math.cos(a) * rad, center.dy + math.sin(a) * rad);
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
  const AyarlarScreen(
      {super.key, required this.settings, this.onCancelPersistent});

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
    final result =
        await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    final lower = picked.name.toLowerCase();
    final isImg = lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');
    if (!isImg) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Lütfen PNG, JPG veya WEBP formatında ikon seçin.')));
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
          title: Text('Menü ve İkon Düzenle',
              style:
                  settings.getLatinStyle(size: 17, weight: FontWeight.w700)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                      controller: titleCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Menü İsmi')),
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
                                  color: settings.primaryColor, width: 1.5)),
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
                                borderRadius: BorderRadius.circular(12)),
                            child: settings.buildIconByKey(key,
                                color:
                                    active ? Colors.white : settings.primaryColor,
                                size: 24),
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
                              color: settings.secondaryColor
                                  .withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: settings.primaryColor, width: 1.2)),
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
                child: const Text('İptal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: settings.primaryColor,
                  foregroundColor: Colors.white),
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
      child: Column(children: [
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
          child: TabBarView(children: [
            ListView(padding: const EdgeInsets.all(16), children: [
              Text('Tema ve Renkler',
                  style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                ChoiceChip(
                    label: const Text('Risalet (Logo)'),
                    selected: s.themePreset == 'logo_tema',
                    onSelected: (_) {
                      s.themePreset = 'logo_tema';
                      s.save();
                    }),
                ChoiceChip(
                    label: const Text('Krem & Bordo'),
                    selected: s.themePreset == 'krem_bordo',
                    onSelected: (_) {
                      s.themePreset = 'krem_bordo';
                      s.save();
                    }),
                ChoiceChip(
                    label: const Text('Kağıt-Yeşil'),
                    selected: s.themePreset == 'kagit_yesil',
                    onSelected: (_) {
                      s.themePreset = 'kagit_yesil';
                      s.save();
                    }),
                ChoiceChip(
                    label: const Text('Özel Renk'),
                    selected: s.themePreset == 'ozel',
                    onSelected: (_) {
                      s.themePreset = 'ozel';
                      s.save();
                    }),
              ]),
              if (s.themePreset == 'ozel') ...[
                const SizedBox(height: 10),
                Text('Özel Vurgu Rengi Seç:',
                    style: s.getLatinStyle(size: 13)),
                const SizedBox(height: 6),
                Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: _paletteColors
                        .map((c) => GestureDetector(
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
                                      : null),
                            ))
                        .toList()),
                const SizedBox(height: 10),
                Text('Özel Arka Plan Rengi Seç:',
                    style: s.getLatinStyle(size: 13)),
                const SizedBox(height: 6),
                Wrap(
                    spacing: 10,
                    children: _bgOptions
                        .map((c) => GestureDetector(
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
                                          width: s.customBg == c ? 2.5 : 1))),
                            ))
                        .toList()),
              ],
              const SizedBox(height: 12),
              ListTile(
                tileColor: s.cardColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                title: const Text('Temaya Kendi Resmini Yükle'),
                subtitle: Text(
                    s.bgImagePath == null ? 'Seçili resim yok' : 'Aktif'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (s.bgImagePath != null)
                    IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          s.bgImagePath = null;
                          s.save();
                        }),
                  IconButton(
                      icon: const Icon(Icons.add_photo_alternate),
                      onPressed: () async {
                        final picked = await ImagePicker()
                            .pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          final dir = await getApplicationDocumentsDirectory();
                          final dest = '${dir.path}/risalet_theme_bg.jpg';
                          await File(picked.path).copy(dest);
                          s.bgImagePath = dest;
                          s.save();
                        }
                      }),
                ]),
              ),
              const Divider(height: 28),
              Text('Sistem Geneli Yazı Tipi ve Boyut',
                  style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                  'Buradan seçtiğiniz fontlar Duâ, Zikir, Esmâ ve Namaz Sûreleri dahil tüm sistemde geçerli olur.',
                  style:
                      s.getLatinStyle(size: 12.5, color: s.textSecondary)),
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
                        child: Text(AppSettings.latinFontLabels[f] ?? f)))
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
                key: ValueKey('arabic_${s.arabicFont}'),
                initialValue: s.arabicFont,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Arapça / Diyanet & Mushaf Hattı'),
                items: AppSettings.arabicFontOptions
                    .map((f) => DropdownMenuItem(
                        value: f,
                        child: Text(AppSettings.arabicFontLabels[f] ?? f)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    s.arabicFont = v;
                    if (v == AppSettings.diyanetFontFamily) {
                      s.ensureDiyanetFontLoaded();
                    }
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
                    border: Border.all(color: const Color(0xFFE8E4DF))),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('اِهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: s.getArabicStyle()),
                      const SizedBox(height: 6),
                      Text('Bizi doğru yola ilet.',
                          style: s.getLatinStyle()),
                    ]),
              ),
              Slider(
                  min: 12,
                  max: 22,
                  value: s.latinFontSize,
                  label: 'Latin: ${s.latinFontSize.round()}',
                  onChanged: (v) {
                    s.latinFontSize = v;
                    s.save();
                  }),
              Slider(
                  min: 20,
                  max: 38,
                  value: s.arabicFontSize,
                  label: 'Arapça: ${s.arabicFontSize.round()}',
                  onChanged: (v) {
                    s.arabicFontSize = v;
                    s.save();
                  }),
              const Divider(height: 28),
              Text('Kalıcı Bildirim Çubuğu ve İzinler',
                  style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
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
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('İzin istekleri cihazınıza gönderildi.')));
                  }
                },
                icon: const Icon(Icons.verified_user),
                label: const Text('Bildirim, Konum ve Pil İzinlerini Al'),
              ),
            ]),
            ListView(padding: const EdgeInsets.all(16), children: [
              Text('Menü İsimleri ve İkonları',
                  style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                  'Düzenlemek için bir bölüme dokunun. İkon listesindeki + butonuyla dosyalarınızdan özel şeffaf PNG ikon yükleyebilirsiniz.',
                  style:
                      s.getLatinStyle(size: 12.5, color: s.textSecondary)),
              const SizedBox(height: 12),
              ...AppSettings.defaultMenus.keys.map((key) => Card(
                    color: s.cardColor,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: s.buildMenuIcon(key,
                          color: s.primaryColor, size: 28),
                      title: Text(s.getMenuTitle(key),
                          style: s.getLatinStyle(
                              size: 15, weight: FontWeight.w700)),
                      subtitle: Text(
                          'Varsayılan: ${AppSettings.defaultMenus[key]!['title']}',
                          style: s.getLatinStyle(
                              size: 12, color: s.textSecondary)),
                      trailing:
                          Icon(Icons.edit_outlined, color: s.primaryColor),
                      onTap: () => _openMenuEditor(context, key),
                    ),
                  )),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await s.resetMenus();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content:
                            Text('Menü isimleri ve ikonlar sıfırlandı.')));
                  }
                },
                icon: const Icon(Icons.restore),
                label: const Text('Menüleri Varsayılana Sıfırla'),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}
