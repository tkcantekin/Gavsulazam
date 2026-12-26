import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:epub_view/epub_view.dart' hide Image;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationHelper.init();
  runApp(const RisaletApp());
}

// ==================== 81 İL LİSTESİ ====================
const List<String> turkiye81Il = [
  'Adana', 'Adıyaman', 'Afyonkarahisar', 'Ağrı', 'Aksaray', 'Amasya', 'Ankara',
  'Antalya', 'Ardahan', 'Artvin', 'Aydın', 'Balıkesir', 'Bartın', 'Batman',
  'Bayburt', 'Bilecik', 'Bingöl', 'Bitlis', 'Bolu', 'Burdur', 'Bursa',
  'Çanakkale', 'Çankırı', 'Çorum', 'Denizli', 'Diyarbakır', 'Düzce', 'Edirne',
  'Elazığ', 'Erzincan', 'Erzurum', 'Eskişehir', 'Gaziantep', 'Giresun',
  'Gümüşhane', 'Hakkari', 'Hatay', 'Iğdır', 'Isparta', 'İstanbul', 'İzmir',
  'Kahramanmaraş', 'Karabük', 'Karaman', 'Kars', 'Kastamonu', 'Kayseri',
  'Kilis', 'Kırıkkale', 'Kırklareli', 'Kırşehir', 'Kocaeli', 'Konya',
  'Kütahya', 'Malatya', 'Manisa', 'Mardin', 'Mersin', 'Muğla', 'Muş',
  'Nevşehir', 'Niğde', 'Ordu', 'Osmaniye', 'Rize', 'Sakarya', 'Samsun',
  'Şanlıurfa', 'Siirt', 'Sinop', 'Şırnak', 'Sivas', 'Tekirdağ', 'Tokat',
  'Trabzon', 'Tunceli', 'Uşak', 'Van', 'Yalova', 'Yozgat', 'Zonguldak',
];

// ==================== KALICI BİLDİRİM (SADECE GELECEK VAKİT & KALAN SÜRE) ====================
class NotificationHelper {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit),
    );
  }

  static Future<void> showPersistentPrayerNotification({
    required String locationLabel,
    required String nextPrayerName,
    required String nextPrayerTime,
    required String remainingLabel,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'risalet_persistent_prayer',
      'Risalet Namaz Vakitleri',
      channelDescription: 'Bildirim çubuğunda gelecek namaz vakti ve kalan süre',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );

    await _plugin.show(
      id: 1001,
      title: 'Sıradaki Vakit: $nextPrayerName ($nextPrayerTime)',
      body: 'Kalan Süre: $remainingLabel • $locationLabel',
      notificationDetails:
          const NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> cancelPersistent() async {
    await _plugin.cancel(id: 1001);
  }
}

// ==================== TEMA, KONUM & YAZI TİPİ AYARLARI ====================
class AppSettings extends ChangeNotifier {
  String selectedCity = 'İstanbul';
  String selectedDistrict = 'Fatih';
  double? gpsLat;
  double? gpsLng;

  String themePreset = 'krem_bordo'; // 'krem_bordo', 'kagit_yesil', 'ozel'
  Color customPrimary = const Color(0xFFB83232);
  Color customBg = const Color(0xFFF8F6F4);
  String? bgImagePath;

  String latinFont = 'Inter';
  String arabicFont = 'Scheherazade New';
  double latinFontSize = 15.0;
  double arabicFontSize = 26.0;
  bool persistentNotification = true;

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
  }) {
    final s = size ?? latinFontSize;
    final c = color ?? textPrimary;
    if (latinFont == 'Plus Jakarta Sans') {
      return GoogleFonts.plusJakartaSans(
          fontSize: s, fontWeight: weight, color: c);
    }
    return GoogleFonts.inter(fontSize: s, fontWeight: weight, color: c);
  }

  TextStyle getArabicStyle({double? size, Color? color}) {
    final s = size ?? arabicFontSize;
    final c = color ?? textPrimary;
    switch (arabicFont) {
      case 'Noto Naskh Arabic':
        return GoogleFonts.notoNaskhArabic(
            fontSize: s, height: 1.9, color: c);
      case 'Lateef':
        return GoogleFonts.lateef(fontSize: s + 2, height: 1.8, color: c);
      default:
        return GoogleFonts.scheherazadeNew(
            fontSize: s, height: 1.9, color: c);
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
    latinFont = prefs.getString('latinFont') ?? 'Inter';
    arabicFont = prefs.getString('arabicFont') ?? 'Scheherazade New';
    latinFontSize = prefs.getDouble('latinFontSize') ?? 15.0;
    arabicFontSize = prefs.getDouble('arabicFontSize') ?? 26.0;
    persistentNotification =
        prefs.getBool('persistentNotification') ?? true;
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
    notifyListeners();
  }
}

// ==================== ANA UYGULAMA ====================
class RisaletApp extends StatefulWidget {
  const RisaletApp({super.key});

  @override
  State<RisaletApp> createState() => _RisaletAppState();
}

class _RisaletAppState extends State<RisaletApp> {
  final AppSettings settings = AppSettings();

  @override
  void initState() {
    super.initState();
    settings.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Risalet',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: settings.backgroundColor,
            colorScheme: ColorScheme.light(
              primary: settings.primaryColor,
              secondary: settings.secondaryColor,
              surface: settings.cardColor,
            ),
            textTheme: GoogleFonts.interTextTheme(),
          ),
          home: RisaletShell(settings: settings),
        );
      },
    );
  }
}

// ==================== ORTAK KABUK (GERİ / KAPAT / ANA SAYFA / KÜTÜPHANE) ====================
class RisaletShell extends StatefulWidget {
  final AppSettings settings;
  const RisaletShell({super.key, required this.settings});

  @override
  State<RisaletShell> createState() => _RisaletShellState();
}

class _RisaletShellState extends State<RisaletShell> {
  int _currentIndex = 0;
  final List<int> _history = [0];

  void _navigateTo(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _history.add(index);
      _currentIndex = index;
    });
  }

  void _goBack() {
    if (_history.length > 1) {
      setState(() {
        _history.removeLast();
        _currentIndex = _history.last;
      });
    }
  }

  void _goHome() {
    setState(() {
      _history
        ..clear()
        ..add(0);
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;

    final pages = [
      HomeScreen(settings: s, onNavigate: _navigateTo),
      DuaZikirSalavatScreen(settings: s, title: 'Duâlar', items: _sampleDuas),
      DuaZikirSalavatScreen(settings: s, title: 'Zikir', items: _sampleZikirs),
      DuaZikirSalavatScreen(
          settings: s, title: 'Salavat-ı Şerife', items: _sampleSalavats),
      KendinEkleScreen(settings: s, onGoHome: _goHome),
      AyarlarScreen(settings: s),
      KutuphaneScreen(settings: s, onGoHome: _goHome),
    ];

    return PopScope(
      canPop: _history.length <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _history.length > 1) {
          _goBack();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: s.backgroundColor,
          image: s.bgImagePath != null && File(s.bgImagePath!).existsSync()
              ? DecorationImage(
                  image: FileImage(File(s.bgImagePath!)),
                  fit: BoxFit.cover,
                  opacity: 0.16,
                )
              : null,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: s.cardColor,
            elevation: 0.5,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: _currentIndex != 0
                ? IconButton(
                    tooltip: 'Geri',
                    icon: Icon(Icons.arrow_back_ios_new,
                        color: s.textPrimary, size: 20),
                    onPressed: _goBack,
                  )
                : null,
            title: Text(
              _currentIndex == 6 ? 'Kütüphane' : 'Risalet',
              style: s.getLatinStyle(
                  size: 20, weight: FontWeight.w700, color: s.primaryColor),
            ),
            actions: [
              if (_currentIndex != 0) ...[
                IconButton(
                  tooltip: 'Ana Sayfa',
                  icon: Icon(Icons.home_rounded, color: s.primaryColor),
                  onPressed: _goHome,
                ),
                IconButton(
                  tooltip: 'Kapat',
                  icon: Icon(Icons.close_rounded, color: s.textSecondary),
                  onPressed: _goHome,
                ),
              ],
              IconButton(
                tooltip: 'Ayarlar',
                icon: Icon(Icons.settings_rounded, color: s.textPrimary),
                onPressed: () => _navigateTo(5),
              ),
            ],
          ),
          body: pages[_currentIndex],
          // Alt menüde yalnızca Ana Sayfa ve Kütüphane
          bottomNavigationBar: NavigationBar(
            backgroundColor: s.cardColor,
            indicatorColor: s.secondaryColor.withValues(alpha: 0.28),
            selectedIndex: _currentIndex == 6 ? 1 : 0,
            onDestinationSelected: (idx) {
              if (idx == 0) {
                _goHome();
              } else {
                _navigateTo(6);
              }
            },
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, color: s.textSecondary),
                selectedIcon: Icon(Icons.home_rounded, color: s.primaryColor),
                label: 'Ana Sayfa',
              ),
              NavigationDestination(
                icon: Icon(Icons.local_library_outlined, color: s.textSecondary),
                selectedIcon:
                    Icon(Icons.local_library_rounded, color: s.primaryColor),
                label: 'Kütüphane',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== ANA SAYFA EKRANI ====================
class HomeScreen extends StatefulWidget {
  final AppSettings settings;
  final Function(int) onNavigate;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.onNavigate,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, String> _times = {
    'İmsak': '05:42',
    'Güneş': '07:10',
    'Öğle': '13:08',
    'İkindi': '15:52',
    'Akşam': '18:22',
    'Yatsı': '19:45',
  };
  bool _loading = false;
  String _nextPrayer = 'Öğle';
  String _remainingText = '--:--:--';
  int _lastNotifiedMinute = -1;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchPrayerTimes();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateNextPrayer();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // İl + İlçe veya GPS Koordinatına Göre Namaz Vakitleri (Diyanet Metodu 13)
  Future<void> _fetchPrayerTimes() async {
    setState(() => _loading = true);
    final s = widget.settings;
    final city = s.selectedCity;
    final district = s.selectedDistrict;
    final prefs = await SharedPreferences.getInstance();
    final dateStr = DateTime.now().toIso8601String().substring(0, 10);
    final todayKey = 'vakit_${city}_${district}_$dateStr';

    final cached = prefs.getString(todayKey);
    if (cached != null) {
      final decoded = Map<String, String>.from(jsonDecode(cached));
      if (mounted) {
        setState(() {
          _times = decoded;
          _loading = false;
        });
      }
      _updateNextPrayer(forceNotif: true);
      return;
    }

    try {
      Uri uri;
      if (s.gpsLat != null && s.gpsLng != null) {
        uri = Uri.parse(
          'https://api.aladhan.com/v1/timings?latitude=${s.gpsLat}&longitude=${s.gpsLng}&method=13',
        );
      } else {
        final addr = district.isNotEmpty
            ? '$district, $city, Turkey'
            : '$city, Turkey';
        uri = Uri.parse(
          'https://api.aladhan.com/v1/timingsByAddress?address=${Uri.encodeComponent(addr)}&method=13',
        );
      }

      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data']['timings'];
        final fetched = {
          'İmsak': data['Fajr'].toString().substring(0, 5),
          'Güneş': data['Sunrise'].toString().substring(0, 5),
          'Öğle': data['Dhuhr'].toString().substring(0, 5),
          'İkindi': data['Asr'].toString().substring(0, 5),
          'Akşam': data['Maghrib'].toString().substring(0, 5),
          'Yatsı': data['Isha'].toString().substring(0, 5),
        };
        await prefs.setString(todayKey, jsonEncode(fetched));
        await prefs.setString(
            'vakit_last_${city}_$district', jsonEncode(fetched));
        if (mounted) {
          setState(() => _times = fetched);
          _updateNextPrayer(forceNotif: true);
        }
      }
    } catch (_) {
      final last = prefs.getString('vakit_last_${city}_$district');
      if (last != null && mounted) {
        setState(() => _times = Map<String, String>.from(jsonDecode(last)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _updateNextPrayer({bool forceNotif = false}) {
    final now = DateTime.now();
    String nextName = 'İmsak';
    DateTime? nextDt;

    for (final entry in _times.entries) {
      if (entry.key == 'Güneş') continue;
      final parts = entry.value.split(':');
      final dt = DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (dt.isAfter(now)) {
        nextName = entry.key;
        nextDt = dt;
        break;
      }
    }

    if (nextDt == null) {
      final parts = _times['İmsak']!.split(':');
      nextDt = DateTime(
        now.year,
        now.month,
        now.day + 1,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
    }

    final diff = nextDt.difference(now);
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final sec = (diff.inSeconds % 60).toString().padLeft(2, '0');

    if (mounted) {
      setState(() {
        _nextPrayer = nextName;
        _remainingText = '$h:$m:$sec';
      });
    }

    if (widget.settings.persistentNotification &&
        (forceNotif || now.minute != _lastNotifiedMinute)) {
      _lastNotifiedMinute = now.minute;
      final remLabel =
          diff.inHours > 0 ? '${diff.inHours} sa ${diff.inMinutes % 60} dk' : '${diff.inMinutes} dk';
      NotificationHelper.showPersistentPrayerNotification(
        locationLabel: widget.settings.locationLabel,
        nextPrayerName: nextName,
        nextPrayerTime: _times[nextName]!,
        remainingLabel: remLabel,
      );
    }
  }

  Future<void> _detectLocationWithGps() async {
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) return;
    try {
      final pos = await Geolocator.getCurrentPosition();
      final placemarks =
          await placemarkFromCoordinates(pos.latitude, pos.longitude);
      final pm = placemarks.first;
      final adminArea = pm.administrativeArea ?? '';
      final subAdmin = pm.subAdministrativeArea ?? '';
      final locality = pm.locality ?? '';

      final matchedCity = turkiye81Il.firstWhere(
        (il) => adminArea.toLowerCase().contains(il.toLowerCase()),
        orElse: () => widget.settings.selectedCity,
      );

      final detectedDistrict =
          subAdmin.isNotEmpty ? subAdmin : (locality.isNotEmpty ? locality : 'Merkez');

      widget.settings.selectedCity = matchedCity;
      widget.settings.selectedDistrict = detectedDistrict;
      widget.settings.gpsLat = pos.latitude;
      widget.settings.gpsLng = pos.longitude;
      await widget.settings.save();
      await _fetchPrayerTimes();
    } catch (_) {}
  }

  // TurkiyeAPI'den seçilen ilin ilçelerini çekip önbelleğe alır
  Future<List<String>> _loadDistrictsForCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'ilceler_$city';
    final cached = prefs.getStringList(cacheKey);
    if (cached != null && cached.isNotEmpty) return cached;

    try {
      // Önce iller listesinden il ID'sini bul
      String? provincesRaw = prefs.getString('turkiye_provinces_map');
      if (provincesRaw == null) {
        final pRes = await http
            .get(Uri.parse(
                'https://api.turkiyeapi.dev/v2/provinces?fields=id,name&limit=100'))
            .timeout(const Duration(seconds: 8));
        if (pRes.statusCode == 200) {
          final List data = jsonDecode(pRes.body)['data'];
          final map = <String, int>{};
          for (final item in data) {
            map[item['name'].toString().toLowerCase()] = item['id'] as int;
          }
          provincesRaw = jsonEncode(map);
          await prefs.setString('turkiye_provinces_map', provincesRaw);
        }
      }

      if (provincesRaw != null) {
        final map = Map<String, dynamic>.from(jsonDecode(provincesRaw));
        final id = map[city.toLowerCase()];
        if (id != null) {
          final dRes = await http
              .get(Uri.parse(
                  'https://api.turkiyeapi.dev/v2/provinces/$id/districts?fields=name&limit=100'))
              .timeout(const Duration(seconds: 8));
          if (dRes.statusCode == 200) {
            final List dData = jsonDecode(dRes.body)['data'];
            final districts =
                dData.map((e) => e['name'].toString()).toList()..sort();
            await prefs.setStringList(cacheKey, districts);
            return districts;
          }
        }
      }
    } catch (_) {}
    return ['Merkez'];
  }

  void _openCityAndDistrictPicker() {
    String query = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.settings.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = turkiye81Il
                .where((c) => c.toLowerCase().contains(query.toLowerCase()))
                .toList();
            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.72,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Text('1. Adım: İl Seçin (81 İl)',
                      style: widget.settings
                          .getLatinStyle(size: 15, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: '81 İl İçinde Ara...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: widget.settings.backgroundColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (v) => setModalState(() => query = v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final city = filtered[i];
                        final selected = city == widget.settings.selectedCity;
                        return ListTile(
                          title: Text(city,
                              style: widget.settings.getLatinStyle(
                                weight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              )),
                          trailing: Icon(Icons.chevron_right,
                              color: selected
                                  ? widget.settings.primaryColor
                                  : widget.settings.textSecondary),
                          onTap: () {
                            Navigator.pop(ctx);
                            _openDistrictPicker(city);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openDistrictPicker(String chosenCity) {
    String query = '';
    final manualCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.settings.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder<List<String>>(
          future: _loadDistrictsForCity(chosenCity),
          builder: (ctx, snap) {
            return StatefulBuilder(
              builder: (ctx, setModalState) {
                final districts = snap.data ?? [];
                final filtered = districts
                    .where((d) => d.toLowerCase().contains(query.toLowerCase()))
                    .toList();
                return SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.72,
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Text('2. Adım: $chosenCity İlçesini Seçin',
                          style: widget.settings.getLatinStyle(
                              size: 15, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: manualCtrl,
                                decoration: InputDecoration(
                                  hintText: 'İlçe ara veya elle yaz...',
                                  prefixIcon: const Icon(Icons.search),
                                  filled: true,
                                  fillColor: widget.settings.backgroundColor,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                onChanged: (v) =>
                                    setModalState(() => query = v),
                              ),
                            ),
                            if (manualCtrl.text.trim().isNotEmpty) ...[
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      widget.settings.primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await _applyLocation(
                                      chosenCity, manualCtrl.text.trim());
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                                child: const Text('Seç'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (snap.connectionState == ConnectionState.waiting)
                        const Expanded(
                            child: Center(child: CircularProgressIndicator()))
                      else
                        Expanded(
                          child: ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final dist = filtered[i];
                              final isSelected =
                                  chosenCity == widget.settings.selectedCity &&
                                      dist == widget.settings.selectedDistrict;
                              return ListTile(
                                title: Text(dist,
                                    style: widget.settings.getLatinStyle(
                                      weight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    )),
                                trailing: isSelected
                                    ? Icon(Icons.check_circle,
                                        color: widget.settings.primaryColor)
                                    : null,
                                onTap: () async {
                                  await _applyLocation(chosenCity, dist);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _applyLocation(String city, String district) async {
    widget.settings.selectedCity = city;
    widget.settings.selectedDistrict = district;
    widget.settings.gpsLat = null;
    widget.settings.gpsLng = null;
    await widget.settings.save();
    await _fetchPrayerTimes();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. KONUM (İLÇE + İL) VE GPS BARI
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: s.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8E4DF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.location_on_rounded, color: s.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: _openCityAndDistrictPicker,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Konum (İlçe / İl • Diyanet Metodu)',
                          style: s.getLatinStyle(
                              size: 11, color: s.textSecondary)),
                      Text(
                        s.locationLabel,
                        style: s.getLatinStyle(
                            size: 15.5, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openCityAndDistrictPicker,
                icon: Icon(Icons.expand_more, color: s.primaryColor),
                label: Text('Seç',
                    style: s.getLatinStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: s.primaryColor)),
              ),
              IconButton(
                tooltip: 'GPS ile Konumumu Bul',
                onPressed: _detectLocationWithGps,
                icon: Icon(Icons.my_location_rounded, color: s.primaryColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. SIRADAKİ NAMAZ KARTI
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: s.primaryColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: s.secondaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Sıradaki Vakit: $_nextPrayer',
                      style: s.getLatinStyle(
                        size: 12,
                        weight: FontWeight.w700,
                        color: const Color(0xFF2B210E),
                      ),
                    ),
                  ),
                  if (_loading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kalan Süre',
                          style: s.getLatinStyle(
                              size: 13, color: Colors.white70)),
                      Text(
                        _remainingText,
                        style: s.getLatinStyle(
                          size: 30,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _times[_nextPrayer] ?? '',
                    style: s.getLatinStyle(
                      size: 24,
                      weight: FontWeight.w700,
                      color: s.secondaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. GÜNLÜK NAMAZ VAKİTLERİ
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: s.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E4DF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Günün Namaz Vakitleri',
                  style: s.getLatinStyle(size: 15, weight: FontWeight.w700)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.55,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: _times.entries.map((e) {
                  final isNext = e.key == _nextPrayer;
                  return Container(
                    decoration: BoxDecoration(
                      color: isNext
                          ? s.secondaryColor.withValues(alpha: 0.25)
                          : s.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isNext
                            ? s.secondaryColor
                            : const Color(0xFFEAE6E1),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(e.key,
                            style: s.getLatinStyle(
                                size: 12,
                                weight:
                                    isNext ? FontWeight.w700 : FontWeight.w500,
                                color: s.textSecondary)),
                        const SizedBox(height: 2),
                        Text(e.value,
                            style: s.getLatinStyle(
                                size: 16,
                                weight: FontWeight.w700,
                                color: isNext ? s.primaryColor : s.textPrimary)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4. BÖLÜMLER (ALT YAZISIZ & İSİMLER TAM GÖRÜNÜR)
        Text('Bölümler',
            style: s.getLatinStyle(size: 15, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.55,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            _moduleCard(
              s: s,
              icon: Icons.menu_book_rounded,
              title: 'Duâ',
              onTap: () => widget.onNavigate(1),
            ),
            _moduleCard(
              s: s,
              icon: Icons.fingerprint_rounded,
              title: 'Zikir',
              onTap: () => widget.onNavigate(2),
            ),
            _moduleCard(
              s: s,
              icon: Icons.auto_awesome_rounded,
              title: 'Salavat-ı Şerife',
              onTap: () => widget.onNavigate(3),
            ),
            _moduleCard(
              s: s,
              icon: Icons.note_add_rounded,
              title: 'Kendin Ekle',
              onTap: () => widget.onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _moduleCard({
    required AppSettings s,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: s.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8E4DF)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: s.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: s.primaryColor, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: s.getLatinStyle(size: 14, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
// ==================== DUÂ / ZİKİR / SALAVAT EKRANI ====================
class IcerikModel {
  final String id;
  final String baslik;
  final String arapca;
  final String okunusu;
  final String meal;

  const IcerikModel({
    required this.id,
    required this.baslik,
    this.arapca = '',
    this.okunusu = '',
    this.meal = '',
  });
}

const _sampleDuas = [
  IcerikModel(
    id: 'dua_keep_ezan',
    baslik: 'Ezan Duâsı',
    okunusu:
        "Allâhümme rabbe hâzihi'd-da'veti't-tâmmeti ve's-salâti'l-kâimeh. Âti Muhammedeni'l-vesîlete ve'l-fadîlete ve'd-derecete'r-refîah. Veb'ashü mekâmen mahmûdeni'l-lezî ve'adteh. İnneke lâ tuhlifü'l-mîâd. Radîtü billâhi rabben, ve bi’l-İslâmi dînen, ve bi-Muhammedin (sallallâhu aleyhi ve sellem) nebiyyen ve resûlâ.",
  ),
  IcerikModel(
    id: 'dua_keep_nefis',
    baslik: 'Nefisle Baş Başa Bırakmama Duâsı',
    arapca: 'اللَّهُمَّ لَا تَكِلْنَا إِلَى أَنْفُسِنَا طَرْفَةَ عَيْنٍ أَبَدًا',
    okunusu: 'Allâhümme lâ tekilnâ ilâ enfüsinâ tarfete aynin ebedâ.',
    meal:
        '"Allah\'ım! Bizi göz açıp kapayıncaya kadar bile (asla) nefislerimizle baş başa bırakma."',
  ),
  IcerikModel(
    id: 'dua_keep_yusuf',
    baslik: 'Hz. Yusuf (a.s.) Duâsı',
    okunusu:
        'Vemâ uberri-u nefsî(c) inne-nnefse leemmâratun bi-ssû-i illâ mâ rahime rabbî(c) inne rabbî ġafûrun rahîm(un)',
    meal:
        '“Ben nefsimi temize çıkarmam, çünkü Rabbimin merhamet ettiği hariç, nefis aşırı derecede kötülüğü emreder. Şüphesiz Rabbim çok bağışlayandır, çok merhamet edendir” dedi.',
  ),
  IcerikModel(
    id: 'dua_keep_munciye',
    baslik: 'Salât-ı Münciye',
    okunusu:
        "Allâhümme salli alâ seyyidinâ Muhammedin ve alâ âli seyyidinâ Muhammed. Salâten tüncînâ bihâ min cemî'il-ehvâli ve'l-âfât. Ve takdî lenâ bihâ cemî'a'l-hâcât. Ve tütahhirunâ bihâ min cemî'is-seyyiât. Ve terfeunâ bihâ indeke a'le'd-derecât. Ve tübelliğunâ bihâ aksa'l-ğâyât. Min cemî'il-hayrâti fi'l-hayâti ve ba'de'l-memât.",
    meal:
        "Allah'ım! Efendimiz Muhammed'e ve âline öyle bir salât eyle ki, onunla bizi bütün korku ve âfetlerden kurtar, bütün ihtiyaçlarımızı gider, bütün günahlardan temizle, katındaki derecelerin en yükseğine çıkar ve hayatta ve ölümden sonra bütün hayırların nihâyetine ulaştır.",
  ),
  IcerikModel(
    id: 'dua_keep_borc',
    baslik: 'Borç ve Hayırlı Kapılar Duâsı',
    okunusu:
        'Rabbeneftah beynenâ vebeyne kavminâ bilhakki ve ente hayrul-fâtihîn.',
    meal:
        '"…Rabbimiz! Bizimle kavmimiz arasında adâletle hükmet! Sen hükmedenlerin en hayırlısısın."\n"Ey kapıları açan Allah’ım! Bize en hayırlı kapıyı aç!"',
  ),
  IcerikModel(
    id: 'dua_keep_yunus',
    baslik: 'Hz. Yunus (a.s.) Duâsı',
    okunusu: 'La ilahe illa ente Sübhaneke İnni küntü minezzalimin!',
    meal:
        'Senden başka ilah yoktur. Eksikliklerden uzak ve yücesin. Ben zalimlerden oldum!',
  ),
  IcerikModel(
    id: 'dua_keep_veccehtu',
    baslik: 'Veccehtu Duâsı',
    okunusu:
        'Veccehtu veccehî ilellazî fataras-semâvâti vel-arz hanîfen ve mâ ene minel-müşrikîn.',
    meal:
        '"Doğrusu ben yüzümü, gökleri ve yeri yaratana, doğruya yönelerek çevirdim, ben ortak koşanlardan değilim."',
  ),
  IcerikModel(
    id: 'dua_keep_ismi_azam',
    baslik: 'İsmi Azam Duası',
    okunusu:
        'Allâhümme innî es’elüke bi-ennî eşhedü enneke: Ente’llâhu lâilâhe illâ entel-ehadü’s-samed ellezî lem-yelid velem-yûled velem-yekun lehû küfüven ehad.',
    meal:
        'Allâh’ım! Şahâdet ettiğim şu hususlar sebebiyle Senden talep ediyorum: Sen, kendisinden başka ilâh olmayan Allâh’sın, birsin, samedsin (hiçbir şeye ihtiyacın yok, her şey sana muhtaç) doğurmadın, doğmadın, bir eşin ve benzerin yoktur.\n\nBunun üzerine Efendimiz (s.a.v.) buyurdular ki: "Nefsimi kudret elinde tutan Zât’a yemin olsun ki bu kimse Allâh’tan İsm-i A‘zam’ı adına talepte bulundu. Şunu bilin ki, kim İsm-i A‘zam ile duâ ederse Allâh ona icâbet eder, kim onunla talepte bulunursa (Allâh ona dilediğini mutlaka) verir."',
  ),
  IcerikModel(
    id: 'dua_keep_iki_secde',
    baslik: 'İki Secde Arası Duâsı',
    okunusu:
        'Rabbiğfir lî, Rabbiğfir li, Allahümmeğfir lî, verhamnî, vehdinî, vecburnî, ve âfinî, verzuknî, vesturni, verfa‘nî, ya ilahel alemin.',
    meal:
        '"Rabbim beni bağışla, Rabbim beni bağışla. Allah\'ım beni bağışla, bana merhamet et, beni doğru yola ilet, eksiklerimi tamamla (kırıklarımı onar), bana afiyet ver, beni rızıklandır, (ayıplarımı ve günahlarımı) ört ve derecemi yükselt, ey âlemlerin ilahı!"',
  ),
  IcerikModel(
    id: 'dua_keep_iman_nikah',
    baslik: 'İman ve Nikah Tazeleme Duâsı',
    okunusu:
        'Âmentü billah ve bi-mâ câe min indillah, alâ murâdillah, ve âmentü bi-Resûlillah ve bi-mâ câe min indi Resûlillah alâ murâd-i Resûlillah, âmentü billâhi ve Melâiketihi ve kütübihi ve Rüsülihi velyevmil-âhiri ve bilkaderi hayrihi ve şerrihi minallâhi teâlâ vel-ba’sü ba’delmevti hakkun eşhedü en lâ ilâhe illallah ve eşhedü enne Muhammeden abdühü ve resûlüh.\n\nAllahümme inni üridü en üceddidel-îmâne ven-nikâha tecdiden bi-kavli lâ-ilâhe illâllah Muhammedü’r-resûlûllah.',
  ),
  IcerikModel(
    id: 'dua_keep_rahmet_1',
    baslik: 'Rahmet Duâsı (Âl-i İmrân 26)',
    okunusu:
        "Allahümme Malikel’mülki tu’til’mülke men teşau ve tenziul’mülke mimmen teşaü ve tüizzü men teşaü ve tüzilu men teşau bi’yedikel’hayru, inneke ala külli şey’in kadir. Rahmened’dünya vel’ahireti tugdiha men teşau ve'temneuhe men teşeu irhamnî rahmeten tuğninî biha an rahmeti men sivak.",
    meal:
        '"Ey mülkün mâliki olan Allahım! Sen mülkü dilediğine verirsin, mülkü dilediğinden çeker alırsın. Dilediğini azîz kılarsın, dilediğini zelîl kılarsın. Hayır senin elindedir. Muhakkak sen her şeye kadirsin."\n\n"Ey dünyâ ve âhiretin Rahmanı! Sen onları dilediğine verirsin, dilediğine vermezsin. Beni, senden başkasının acımasından müstağnî kılacak bir rahmet ile bana rahmet eyle."\n(Al-i İmran sûresi-26 / Heysemi X 186)',
  ),
  IcerikModel(
    id: 'dua_keep_rahmet_2',
    baslik: 'Rahmet Duâsı (Müslim)',
    okunusu:
        "Allahümme e’ûzü bi rızâke min sehatike ve bi muâfâtike min ‘ukûbetike ve e’ûzü bike minke lâ uhsi senâen ‘aleyke ente kema esneyte ‘ala nefsike.",
    meal:
        '"Allah\'ım! Öfkenden rızana; cezandan affına sığınırım. Senden yine sana sığınırım. Sana övgüyü saymakla bitiremem. Sen kendini nasıl övdüysen öylesin."\n(Müslim, Salât 222)',
  ),
  IcerikModel(
    id: 'dua_keep_eyup',
    baslik: 'Hz. Eyüp (a.s.) Duâsı',
    okunusu: 'Rabbi innî messeniyedurru ve Ente Erhamurrâhimîn.',
    meal:
        '"Bana zarar dokundu, Ey Rabbim sen en merhametli ve en şefkatlisin."',
  ),
  IcerikModel(
    id: 'dua_keep_hern',
    baslik: 'Her Namaz Sonrası (HerN)',
    okunusu: 'Allahümme einnî ala zikrike ve şükrike ve hüsni ibadetik.',
    meal:
        '"Allah’ım! Seni zikretmek, nimetlerine şükretmek ve sana en güzel biçimde ibadet etmek konusunda bana yardım et."',
  ),
  IcerikModel(
    id: 'dua_keep_tevbe',
    baslik: 'Tevbe Duâsı',
    okunusu:
        "Yâ evvele'l-evvelîn yâ âhire'l-âhirîn\nSalli 'ale'l-Mustafâ ve seyyidi'l-mürselîn\nVa'fu 'annâ yevme'd-dîn vağfir lenâ ecma'în\nYâ Rahmânu yâ Rahîm yâ Latîfu yâ Kerîm\nİhdine'n-nehce'l-kavîm ve's-sırâta'l-müstakîm\nVağfirlenâ yâ Mevlâ Ente'l-Cevâdu'l-Kerîm\nNes'eluke'r-rıdvân ve'l-cennete ve'n-na'îm",
  ),
  IcerikModel(
    id: 'dua_keep_kuran_baslamadan',
    baslik: "Kur'an-ı Kerim'e Başlamadan Önce",
    okunusu:
        "Allahümme bil hakkı enzeltehü ve bil hakkı nezel. Allahümme azzim ragbetî fîhi vec’alhu nûran libasarî. Ve şifâen lisadrî. Allahümme zeyyin bihî lisânî ve cemmil bihî vechî ve kavvî bihî cesedî. Verzuknî tilâvetehu ala tâatike ânâel leyli ve etrafen nehâr. Vehşurnî mean nebiyyi Muhammedin sallallahu teala aleyhi ve selleme ve âlihil ahyâr.",
    meal:
        "\"Allah'ım, inzal ve nazil kıldığın Kur'an hakkı için, Allah’ım! Kur'an'a karşı rağbetimi arttır, gözlerime Kur'an'ı ışık yap, göğsüme Kur'an'ı şifa yap. Allah'ım, Kur'an'la dilimi zinetlendir, yüzümü güzelleştir ve vücudumu da Kur'an'la kuvvetleştir. Okumasını emrin üzerine rızıklandır, gece ve gündüz Kur'an okumamı nasip et ve beni Resulü Ekrem ile ve onun en seçkin âl ve ashabıyla birleştir.\"",
  ),
  IcerikModel(
    id: 'dua_keep_hayir_ser',
    baslik: 'Hayır ve Şer Duâsı',
    okunusu:
        'Allahümme inni es’elüke minelhayri küllihi âcilihi ve âcilihi mâ alimtü minhü ve mâ lem a’lem ve eûzü bike min şerri küllihi âcilihi mâ alimtü minhü ve mâ lem a’lem.',
    meal:
        'Allâh’ım! Ben hayrın her çeşidini; âcil olanını ve geç olanını, bildiğim ve bilmediğim her türlü iyiliği Sen’den istiyorum. Her türlü şerden; âcil olanından ve geç olanından, bildiğim ve bilmediğim bütün kötülüklerden de Sana sığınıyorum.',
  ),
  IcerikModel(
    id: 'dua_keep_hak_batil',
    baslik: 'Hak ve Batıl Duâsı',
    okunusu:
        "Allâhümme erne'l-hakka hakkan verzukne'l-ittibâ'a ileyh. Ve erine'l-bâtile bâtilen verzukne'l-ictinâbe 'anh.",
    meal:
        "Ey benim Allah'ım, bize hakkı hak olarak göster ve bizi hakka tâbi kıl; bâtılı bâtıl olarak göster ve ondan ictinab ettir, uzaklaştır.",
  ),
  IcerikModel(
    id: 'dua_keep_araba',
    baslik: 'Araba Sürmeden Önce (Yolculuk Duâsı)',
    okunusu:
        'Sübhânellezî sehhara lenâ hâzâ ve mâ künnâ lehû mukrinîn ve innâ ilâ Rabbinâ le münkalibûn.',
    meal:
        '"Bunu bizim hizmetimize veren Allah\'ı tesbih (ve tenzih) ederiz. O\'nun izni olmasaydı biz buna güç yetiremezdik. Şüphesiz biz Rabbimize döneceğiz."',
  ),
  IcerikModel(
    id: 'dua_keep_unutkanlik',
    baslik: 'Unutkanlık ve Gönül Mutmainliği',
    okunusu:
        "Allâhümme'c'al nefsî mutmainneten tü'minü bi-likâike ve tektau bi-'atâike ve terdâ bi-kazâike.",
  ),
  IcerikModel(
    id: 'dua_keep_tesbihat',
    baslik: 'Tesbihat Duâsı',
    okunusu:
        "Allâhumme salli salâten kâmileten ve sellim selâmen tâmmen alâ Seyyidinâ Muhammedinillezî tenhallü bihil ukadü ve tenfericu bihil-kürebü ve tukdâ bihil-havâicu ve tünâlü bihir-reğâibü ve hüsnül-havâtimi ve yustaskal ğamâmu bivechihil Kerîm ve alâ âlihî ve sahbihi fî külli lemhatin ve nefesin bi adedi külli maʼlûmin lek. Sübhânallâhi ve bi-hamdihî, Sübhânallâhi'l-Azîm adede halkıhî ve rıdâ nefsihî ve zînete arşihî ve midâde kelimâtihî ve müntehâ'l-ilmi ve minneti ve rahmeti mil'es-semâi vel-ardı ve mâ beynehumâ Ve hüves-semîu'l-alîm ilâ yevmi'l-haşri ve'l-karâr.\n\nYa Faal, Ya Mani, Ya Nafi, Ya Dafi, Ya Selam, Ya Gaffar, Ya Settar, Ya Rakib, Ya Mücib, Ya Hafız, Ya Vekil, Ya Hafid, Ya Seri, Ya Şedid, Ya Münzil, Ya Müntekim, Ya Cebbar, Ya Gabid, Ya Gahhar, Ya Darr, Ya Mümit, Ya Evvel, Ya Ahir, Ya Zahir, Ya Batin, Ya Latif, Ya Aziz, Ya Vedud, Ya Basit, Ya Fettah, Yâ Zel-Celâli ve'l-İkrâm (c.c.)\n\nHasbünallahü veni’mel vekil. Niğ’mel Mevla ve niğ’mel nasir gufraneke Rabbena ve ileykel masir, La Havle ve La Kuvvete illa billahil aliyil Azim ve selamün alel mürselin vel hamdülillahi Rabbil Alemin.",
  ),
  IcerikModel(
    id: 'dua_keep_selam_once',
    baslik: 'Namazda Selamdan Önce',
    okunusu:
        "Allahümme la tuhricna mineddünya, illa mea'ş-şehadeti vel-iman.",
    meal: "Allah'ım! Bizi dünyadan ancak kelime-i şehadet ve imanla çıkar.",
  ),
  IcerikModel(
    id: 'dua_keep_musa',
    baslik: 'Hz. Musa (a.s.) Duâsı',
    okunusu:
        'Rabbişrahli sadri ve yessirli emri. Vahlul ukdeten min lisani yefkahu kavli.',
    meal:
        '"Rabbim, benim göğsümü aç. İşimi kolaylaştır. Dilimden düğümü çöz ki söyleyeceklerimi kavrasınlar."',
  ),
  IcerikModel(
    id: 'dua_keep_sema_kapilari',
    baslik: 'Semanın Kapılarını Açan Duâ',
    okunusu:
        'Allahu ekber kebîrâ, velhamdülillâhi kesîrâ ve sübhânallâhi bukraten ve asîlâ.',
    meal:
        '(Allah en büyüktür, hem de pek büyük! Allah’a çok hamd olsun. Sabah akşam Allah’ı tesbih ederim.)',
  ),
  IcerikModel(
    id: 'dua_keep_koruma_kalkani',
    baslik: 'Koruma Kalkanı Duâsı',
    okunusu:
        'Allahümme innâ nec‘alüke fî nühûrihim ve ne‘ûzü bike min şürûrihim.',
    meal:
        'Allahım! Senin korumanı onlara karşı siper ediniyoruz. Onların şerlerinden sana sığınıyoruz.',
  ),
  IcerikModel(
    id: 'dua_keep_istikamet',
    baslik: 'İstikamet Duâsı',
    okunusu:
        "Rabbi e'innî ve lâ tuin aleyye, ve'nsurnî ve lâ tensur aleyye, ve'mkur lî ve lâ temkur aleyye, vehdinî ve yessir hudâ ileyye, ve'nsurnî alâ men beğâ aleyye.",
    meal:
        '(Rabbim! Bana yardım et ve aleyhimde (düşmanıma) yardım etme. Yardımını benden esirgeme ve aleyhimde (düşmanımı) destekleme. Düşmanımı cezalandır, beni cezalandırma. Beni hayırlı işlere yönelt ve hayır yolunda ilerlemeyi bana kolaylaştır. Zulüm ve haksızlık edene karşı bana yardım et.)',
  ),
  IcerikModel(
    id: 'dua_keep_sehidallahu',
    baslik: 'Şehidallahu Duâsı (Âl-i İmrân 18-19)',
    okunusu:
        'Bismillahirrahmanirrahim\n18- Şehidallâhu ennehû lâ ilâhe illâ huve, vel melâiketu ve ulûl ilmi kâimen bil kıst(kıstı), lâ ilâhe illâ huvel azîzul hakîm(hakîmu).\n19- İnned dîne indâllâhil islâm(islâmu), ve mâhtelefellezîne ûtûl kitâbe illâ min ba’di mâ câehumul ilmu bagyen beynehum, ve men yekfur bi âyâtillâhi fe innallâhe serîul hısâb(hısâbı).',
    meal: 'Ali İmran Suresi 18-19. Ayetler',
  ),
  IcerikModel(
    id: 'dua_keep_tevbe_128_129',
    baslik: 'Tevbe Sûresi 128-129. Ayetler',
    arapca:
        'لَقَدْ جَٓاءَكُمْ رَسُولٌ مِنْ اَنْفُسِكُمْ عَز۪يزٌ عَلَيْهِ مَا عَنِتُّمْ حَر۪يصٌ عَلَيْكُمْ بِالْمُؤْمِن۪ينَ رَؤُ۫فٌ رَح۪يمٌ ۝ فَاِنْ تَوَلَّوْا فَقُلْ حَسْبِىَ اللّٰهُ لَٓا اِلٰهَ اِلَّا هُوَۜ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظ۪يمُ',
    okunusu:
        'Tevbe 128: Lekad câekum resûlun min enfusikum azîz(azîzun), aleyhi mâ anittum harîsun aleykum bil mu’minîne raûfun rahîm(rahîmun).\n\nTevbe 129: Fe in tevellev fe kul hasbiyallâh (hasbiyallâhu), lâ ilâhe illâ hûve, aleyhi tevekkeltu ve huve rabbul arşil azîm (azîmi).',
    meal:
        'Tevbe 128: Andolsun ki; size, sizin içinizden azîz bir Resûl geldi. Sizin üzüldüğünüz şey, O’na ağır gelir (O’nu üzer). Size çok düşkün, mü’minlere şefkatli ve merhametlidir.\n\nTevbe 129: Eğer onlar yüz çevirirlerse de ki “Allah bana yeter. O’ndan başka ilah yoktur. Ben O’na tevekkül ettim ve O büyük arşın Rabbidir.”',
  ),
  IcerikModel(
    id: 'dua_keep_insirah',
    baslik: 'İnşirah Sûresi',
    arapca:
        'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ\nاَلَمْ نَشْرَحْ لَكَ صَدْرَكَ ﴿١﴾ وَوَضَعْنَا عَنْكَ وِزْرَكَ ﴿٢﴾ الَّذ۪ٓي اَنْقَضَ ظَهْرَكَ ﴿٣﴾ وَرَفَعْنَا لَكَ ذِكْرَكَ ﴿٤﴾ فَاِنَّ مَعَ الْعُسْرِ يُسْراً ﴿٥﴾ اِنَّ مَعَ الْعُسْرِ يُسْراً ﴿٦﴾ فَاِذَا فَرَغْتَ فَانْصَبْ ﴿٧﴾ وَاِلٰى رَبِّكَ فَارْغَبْ ﴿٨﴾',
    okunusu:
        "Bismillahirrahmanirrahim\n1. Elem neşrah leke sadrak\n2. Ve vada'na 'anke vizrak\n3. Ellezi enkada zahrak\n4. Ve refa'na leke zikrak\n5. Feinne me'al'usri yüsran\n6. İnne me'al'usri yüsra(n)\n7. Feiza ferağte fensab\n8. Ve ila rabbike ferğab",
    meal:
        '1. (Ey Muhammed!) Senin göğsünü açıp genişletmedik mi?\n2. Belini büken yükünü üzerinden kaldırmadık mı?\n3. Ki o yük, senin sırtını bükmüştü.\n4. Senin şânını yükseltmedik mi?\n5. Şüphesiz güçlükle beraber bir kolaylık vardır.\n6. Gerçekten, güçlükle beraber bir kolaylık vardır.\n7. Öyleyse, bir işi bitirince diğerine koyul.\n8. Ancak Rabbine yönel ve yalvar.',
  ),
  IcerikModel(
    id: 'dua_keep_amenerrasulu',
    baslik: 'Âmenerresûlü (Bakara 285-286)',
    arapca:
        'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ\nاٰمَنَ الرَّسُولُ بِمَٓا اُنْزِلَ اِلَيْهِ مِنْ رَبِّه۪ وَالْمُؤْمِنُونَۜ كُلٌّ اٰمَنَ بِاللّٰهِ وَمَلٰٓئِكَتِه۪ وَكُتُبِه۪ وَرُسُلِه۪ۜ لَا نُفَرِّقُ بَيْنَ اَحَدٍ مِنْ رُسُلِه۪۠ وَقَالُوا سَمِعْنَا وَاَطَعْنَا غُفْرَانَكَ رَبَّنَا وَاِلَيْكَ الْمَص۪يرُ ﴿٢٨٥﴾ لَا يُكَلِّفُ اللّٰهُ نَفْساً اِلَّا وُسْعَهَاۜ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْۜ رَبَّنَا لَا تُؤَاخِذْنَٓا اِنْ نَس۪ينَٓا اَوْ اَخْطَاْنَاۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَٓا اِصْراً كَمَا حَمَلْتَهُ عَلَى الَّذ۪ينَ مِنْ قَبْلِنَاۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِه۪ۚ وَاعْفُ عَنَّا۠ وَاغْفِرْ لَنَا۠ وَارْحَمْنَٓا۠ اَنْتَ مَوْلٰينَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِر۪ينَ ﴿٢٨٦﴾',
    okunusu:
        "Âmene-rrasûlu bimâ unzile ileyhi min rabbihi velmuminûn kullun âmene bi(A)llâhi ve melâ-iketihi ve kutubihi ve rusulihi lâ nuferriku beyne ehadin min rusulih ve kâlû semi'nâ ve ata'nâ ġufrâneke rabbenâ ve-ileyke-lmasîr. Lâ yukellifu(A)llâhu nefsen illâ vus'ahâ lehâ mâ kesebet ve'aleyhâ me-ktesebet rabbenâ lâ tu-âhiżnâ in nesînâ ev ahtanâ rabbenâ velâ tahmil 'aleynâ isran kemâ hameltehu 'ale-lleżîne min kablinâ(c) rabbenâ velâ tuhammilnâ mâ lâ tâkate lenâ bih(i) va'fu 'annâ vaġfir lenâ verhamnâ ente mevlânâ fensurnâ 'ale-lkavmi-lkâfirîn.",
    meal:
        'Resul, Rabbinden kendisine indirilene inanmıştır; müminler de. Hepsi; Allah\'a, onun meleklerine, kitaplarına, resullerine inanmışlardır. Allah\'ın resullerinden hiçbirini ötekinden ayırmayız. Şöyle demişlerdi: "Dinledik, boyun eğdik. Affet bizi, ey Rabbimiz. Dönüş yalnız sanadır." Allah hiçbir benliğe, yaratılış kapasitesinin üstünde bir yük yüklemez. Her benliğin yaptığı iyilik kendi lehine, işlediği kötülük kendi aleyhinedir. "Ey Rabbimiz! Unutur yahut hata edersek bizi hesaba çekme. Ey Rabbimiz! Bize, bizden öncekilere yüklediğin gibi ağır yük yükleme. Ey Rabbimiz! Bize, güç yetiremeyeceğimiz şeyleri de yükleme. Affet bizi, bağışla bizi, acı bize. Sen bizim Mevlâ\'mızsın. Gerçeği örten nankörler topluluğuna karşı yardım et bize!"',
  ),
  IcerikModel(
    id: 'dua_1',
    baslik: 'Rabbenâ Duâsı',
    arapca:
        'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    meal:
        'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.',
  ),
  IcerikModel(
    id: 'dua_2',
    baslik: 'İnşirâh / Kolaylık Duâsı',
    arapca: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    meal: 'Rabbim! Göğsümü genişlet ve işimi bana kolaylaştır.',
  ),
  IcerikModel(
    id: 'dua_3',
    baslik: 'Hidayet ve Takvâ Duâsı',
    arapca: 'اَللّٰهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
    meal:
        'Allah’ım! Senden hidayet, takvâ, iffet ve gönül zenginliği isterim.',
  ),
];

const _sampleZikirs = [
  IcerikModel(
    id: 'zikir_keep_11x',
    baslik: '11x Hamd ve Şükür',
    okunusu: 'Elhamdülillah ve şükrülillah ve ala niâmillah',
  ),
  IcerikModel(
    id: 'zikir_keep_gece',
    baslik: 'Gece Uyandığında Okunacak Zikir',
    okunusu:
        "La ilahe illallah vahdehu la şerike leh, lehü'l-mülk ve lehü'l-hamd ve hüve ala külli şey'in Kadir; Sübhanallah velhamdülillah ve la ilahe illallah vallahu ekber ve la havle ve la kuvvete illa billah, Allahumme'ğfir lî",
  ),
  IcerikModel(
    id: 'zikir_keep_100x',
    baslik: '100x İstiğfar Zikri',
    okunusu: 'Rabbiğfir lî ve tüb aleyye inneke ente’t-tevvâbü’r-rahîm',
    meal:
        'Allahım! Beni bağışla ve tövbemi kabul eyle. Çünkü sen tövbeleri çok kabul eden ve çok merhamet edensin.',
  ),
  IcerikModel(
    id: 'zikir_keep_7x_sureler',
    baslik: '7x Sureler ve Zikir',
    okunusu:
        'Fatiha\nAyetel kürsi\nİhlas\nFelak-Nas\nNasr (İzâ câe)\nKafirun\nKureyş\nKevser\nRabbena Atina / Rabbena firli\nTebbet suresi\nİnşirah\nSubhanallah velhamdülillah vela ilâhe illallah vela havle vela kuvvete illa billahil aliyyül azim la ilahe illallâhü vahdehü la şerikeleh lehül mülk ve lehül hamd ve hüve ala külli şeyin Kadir.',
  ),
  IcerikModel(
    id: 'zikir_keep_evden_cikarken',
    baslik: 'Evden Çıkarken',
    okunusu:
        '"Bismillâh ve billah ve tevekkeltü alâllâh"\nBismillahi tevekkeltü alallah vela havle vela kuvvete illa billah',
    meal:
        '(Allah\'ın adıyla başlarım, Allah\'a tevekkül ettim, Güç ve kuvvet ancak Allah iledir) derse kendisine; "bu sana yeter, korundun ve doğru yolu buldun" denir ve şeytan ondan uzaklaşır.',
  ),
  IcerikModel(
    id: 'zikir_keep_10x_tesbih',
    baslik: '10x Tesbih ve Havkale',
    okunusu:
        'Sûbhânallâhi vel-hamdü lillâhi ve lâ ilâhe illallâhû vallâhu ekber ve lâ havle ve lâ kuvvete illâ billâhil-aliyyil-azim.',
  ),
  IcerikModel(
    id: 'zikir_keep_3x_geylani',
    baslik: '3x Abdülkadir Geylani (k.s.) Korunma Duâsı',
    okunusu:
        'Allahümme Sahhan Sahhan Sahhan Vehhan Behhan. Ha Mim La yünsarune ve cealna min beyni eydiyhim sedden ve min halfihim sedden fe ağşeynahüm fehüm la yubsirun. Kaf ha ya ayn sad ha mim ayn sin kaaf. La yüsaddaune anha vela yünzifun. Ya Rabbi Ya Rabbi Ya Rabbi Ve la havle ve la kuvvete illa billahil aliyyil azim.',
    meal:
        'Abdülkadir Geylani (K.S)\'nin korunma duasıdır; kendileri sabah ve akşam üçer kere okurlarmış. Ve buyuruyorlar ki bu şekilde okuyana hiçbir şey zarar vermez.',
  ),
  IcerikModel(
    id: 'zikir_keep_3x_sifa',
    baslik: '3x Şifa ve Korunma Zikri',
    okunusu:
        'Bismillâhişşâfî hu Allah\nBismillâhi kâfî hu Allah\nBismillâhi muâfi hu Allah\nBismillâhillezî lâ yedurru measmihî şey’ün fil erdı ve lâ fissemâi vehüvessemîul aliym. Hêzâ min ındillâh',
    meal:
        'Şifa veren Allah’ın ismi ile başlarım, kâfi olan Allah’ın ismi şerifi ile başlarım. Afiyet veren Allah’ın ismi ile başlarım. Ol bir Hz. Allah’ın ismi ile başlarım ki, onun ismi ile beraber semavaat ve arzdaki hiçbir şey zarar veremez! O Hz. Allah işitici ve bilicidir; şu taam Allah’ın ındindendir. Rahman ve rahım olan Allah’ın ismi ile başlarım.',
  ),
  IcerikModel(
    id: 'zikir_keep_7x_hasbiyallah',
    baslik: '7x Hasbiyallâhu',
    okunusu:
        "Hasbiyallahu la ilahe illa hû, aleyhi tevekkeltü ve hüve rabbü'l-arşi'l-azim",
    meal:
        'Allah bana yeter, ondan başka ilah yoktur, ona dayandım ve o yüce arşın rabbidir. Allah ona sıkıntı veren dünya ve ahiret işlerini hall-ü âsân eyler.',
  ),
  IcerikModel(
    id: 'zikir_keep_10x_havkale',
    baslik: '10x Havkale',
    okunusu: 'VeLâ Havle ve Lâ Kuvvete İllâ Billâhil Aliyyil Azîm.',
    meal:
        '"Güç ve kuvvet, sadece Yüce ve Büyük olan Allah Teâlâ’nın yardımıyladır."',
  ),
  IcerikModel(
    id: 'zikir_keep_hern',
    baslik: 'Her Namaz Sonrası (HerN)',
    okunusu: 'Allahümme einnî ala zikrike ve şükrike ve hüsni ibadetik.',
    meal:
        '"Allah’ım! Seni zikretmek, nimetlerine şükretmek ve sana en güzel biçimde ibadet etmek konusunda bana yardım et."',
  ),
  IcerikModel(
    id: 'zikir_1',
    baslik: 'Sübhânallâhi ve bihamdihî',
    arapca: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ',
    meal:
        'Allah’ı hamd ile tesbih ederim, yüce Allah’ı tüm noksanlardan tenzih ederim.',
  ),
  IcerikModel(
    id: 'zikir_2',
    baslik: 'Lâ ilâhe illallâh',
    arapca: 'لَا إِلٰهَ إِلَّا اللّٰهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    meal: 'Allah’tan başka ilâh yoktur, O birdir, ortağı yoktur.',
  ),
  IcerikModel(
    id: 'zikir_3',
    baslik: 'Estağfirullâh el-Azîm',
    arapca: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    meal: 'Yüce Allah’tan bağışlanma diler ve O’na tövbe ederim.',
  ),
];

const _sampleSalavats = [
  IcerikModel(
    id: 'salavat_keep_edrikni',
    baslik: 'Salavat-ı Şerife (İstiğâse)',
    okunusu:
        '• Allahümme salli ve sellim ve bârik alâ seyyidinâ Muhammedin kad dâkat hîleti edriknî yâ Rasûlallâh.\n\n• Esselatü vesselamü biadedi ilmillahi aleyke ve ala alike Ya RasulAllah eğisni seria',
  ),
  IcerikModel(
    id: 'salavat_keep_nebiler',
    baslik: 'Salavat-ı Şerife (Nebîler ve Mürseller)',
    okunusu:
        "Allahümme salli alâ seyyidinâ Muhammedin Ve Âdeme ve Nûhin ve İbrâhîme ve Mûsâ ve İsâ Ve mâ beynehum minennebîyyîne ve'l-mürselin Salâvâtullahi ve Selâmuhu Tealâ aleyhim ecmaîn.",
  ),
  IcerikModel(
    id: 'salavat_keep_3x_gaznevi',
    baslik: '3x (60.000 Salavat)',
    okunusu:
        'Allâhümme Salli Alâ Seyyidinâ Muhammedin mahtelefel melevâni ve teâkabel asarâni ve kerrerel cedîdâni vestakbelel ferkadâni ve bellig rûhahü ve ervâha ehli beytihî, minnet tahiyyete vesselâm ve bârik ve sellim kesîrâ.',
    meal:
        'Mahmud Sebüktekin (Gaznevî) Hazretlerinin devam ettiği ve sabah ve akşam üçer defa okunması ile 60.000 salavat yerine geçtiğinin Resulullah Efendimiz tarafından da tasdik edildiği salavât-ı şerife.',
  ),
  IcerikModel(
    id: 'salavat_keep_3x_en_cok',
    baslik: '3x (En Çok Salât Okuyan Kişi Olmak İçin)',
    okunusu:
        'Allâhümme salli ve sellim ve barik alâ seyyidinâ Muhammedin ve ala ali seyyidina ve nebiyyina Muhammed adede mâ indellâhi minel adedi bi külli lemhati aynin minel ezeli ilel ebedi.',
    meal:
        "Rasûlüllâh ﷺ'e En Çok Salât Okuyan Kişi Olmak İçin Okunacak Salavat-ı Şerife",
  ),
  IcerikModel(
    id: 'salavat_keep_mesisiye',
    baslik: 'Salavat-ı Meşişiye',
    okunusu:
        'Eûzübillâhi mine’ş-şeytâni’r-racîm.\nBismillâhi’r-rahmâni’r-rahîm.\n'
        'Allahümme salli alâ men minhü’n-şekkati’l-esraru ve’l-felekati’l-envâru ve fîhi’r-tekati’l-hakâiku.\n'
        'Ve tenezzelet ulûmü âdeme fea’ceze’l-halâıka ve lehû tezâeleti’l-fühûmü.\n'
        'Felem yudrikhü minnâ sâbikun velâ lâhikun.\n'
        'Feriyâzu’l-melekûti bi-zehri cemâlihi mûnikatün.\n'
        'Ve hıyâzu’l-ceberûti bi-feyzi envârihi mütedeffikatün.\n'
        'Vela şey’e illâ vehüve bihi menûtun.\n'
        'İz levle’l-vâsitatü lezehebe kemâ kîle’l-mevsûtu.\n'
        'Salâten telîku bike minke ileyhi kemâ hüve ehlühü.\n'
        'Allahümme innehû sirruke’l-câmiu’d-dâllu aleyke.\n'
        'Ve hicâbüke’l-a’zemu’l-kâimu leke beyne yedeyke.\n'
        'Allahümme’l-hıknî bi-nesebihî ve hakkıknî bi-hasebihi.\n'
        'Ve arrifnî iyyâhü ma’rifeten eslemü bihâ min mevâridi’l-cehli ve ekrau bihâ min mevâridi’l-fazli.\n'
        'Vahmilnî alâ sebîlihi ilâ hazretike hamlen mahfûfen binusretike.\n'
        'Vakzif bî ale’l-bâtıli fe’edmeguhû.\n'
        'Ve zücce bî fî bihâri’l-ehadiyyeti.\n'
        'Venşulnî min evhâli’d-tevhîdi ve ağriknî fî ayni bahri’l-vahdeti hatta lâ erâ velâ esmea velâ ecide velâ uhisse illâ bihâ.\n'
        'Vec’ali’l-hicâbe’l-a’zeme hayâte rûhî ve rûhahû sirra hakîkatî ve hakîkatehü câmia avâlimî bi-tahkîkı’l-hakkı’l-evveli.\n'
        'Yâ Evvelü, Yâ Âhiru, Yâ Zâhiru, Yâ Bâtınü.\n'
        'İsme’ nidâî bimâ semi’te bihî nidâe abdike Zekeriyyâ.\n'
        'Vensurnî bike leke ve eyyidnî bike leke vecma’ beynî ve beynike ve hul beynî ve beyne gayrike.\n'
        'Allâh, Allâh, Allâh.\n'
        'İnnellezî feraza aleyke’l-Kur’âne lerâdduke ilâ meâd.\n'
        'Rabbenâ âtinâ min ledunke rahmeten ve heyyi’ lenâ min emrinâ reşedâ. (3 kere okunacak)\n'
        'İnnallâhe ve melâiketehû yüsallûne ale’n-nebiyyi yâ eyyühellezîne âmenû sallû aleyhi ve sellimû teslîmâ.',
    meal:
        'Meali: Allah’ım! Sırların ondan ortaya çıkıp yayıldığı, nurların ondan aydınlandığı, bütün hakikatlerin onda birleştiği, insana âit ilimlerin onun kalbine indiği ve böylece yaratılanları aciz bıraktığı, idraklerin onun karşısında çok küçük kaldığı, bizden gelmiş ve gelecek kimselerin idrakinin ona erişemediği, melekût bahçelerinin cemâlinin çiçekleri ile güzelleştiği, ceberutun havuzlarının, onun nurunun feyzi ile dolup taştığı, -vasıta olmasaydı, varlığı vasıtanın varlığına bağlı olan olmazdı denildiği şekliyle- varlığı onun varlığına bağlı olmayan hiçbir şeyin olmadığı kimseye salât eyle. Onun varlığına öyle salât eyle ki, o salât ancak Sana lâyık olsun. Senden ona ulaşan, O’nun mertebesine layık bir salât olsun.\n\n'
        'Allah’ım! O, tüm hakikatleri kendinde toplayan ve Sana ulaştıran sırrındır. Huzurunda her zaman var olan en büyük vâsıtandır.\n\n'
        'Allah’ım beni onun nesebine dâhil et, onun sahip olduğu ahlak ile ahlaklandır. Bana onu öyle bildir ki, ben cehâletin bütün uğraklarından kurtulayım ve fazilet pınarlarından yudumlayayım. Beni onun yolu üzere, Sen’in yardımınla çepeçevre bir şekilde yine Sen’in katına yönelt. Beni bâtıl üzerine öyle bir indir ki ben bâtılı hükümsüz kılayım.\n\n'
        'Beni ehadiyet denizleri içine daldır, tevhid hakkındaki beşeri zorluklardan ve varlık kayıtlarından kurtar, vahdet denizi içine daldır öyle ki, ben sâdece onunla göreyim, işiteyim, bulayım ve hissedeyim.\n\n'
        'Allah’ım! En büyük vasıtan olan Efendimizi ruhumun hayatı, ruhunu hakikatimin sırrı eyle. Hakikatini evvel olan Hakk’ın tahkikiyle âlemlerimi toplayıcı eyle.\n\n'
        'Ey Evvel, Âhir, Zâhir ve Bâtın olan Allah’ım! Kulun Zekeriyâ’ın duâsını işittiğin gibi, benim de duâmı işitip kabul eyle. Bana Seninle ve Senin için yardım et. Beni Seninle ve Senin için destekle. Benim ile Senin aranı birleştir. Benimle Sen’den gayrısının arasına gir. Allah! Allah! Allah! “Kur’ân’ı sana indirip, onunla amel etmeyi farz kılan Allah seni dönülecek yere tekrar döndürecektir.” (Kasas, 28/85) “Rabbimiz! Bize katından bir rahmet ihsan eyle ve işimizde bizi muvaffak eyle.” (Kehf, 18/10) “Allah ve melekleri, Peygamber’e çok salevât getirirler. Ey mü’minler! Siz de ona salevât getirin ve tam bir teslimiyetle selâm verin.” (el-Ahzâb, 56)',
  ),
  IcerikModel(
    id: 'salavat_1',
    baslik: 'Salavat-ı Şerife',
    arapca:
        'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ وَعَلٰى آلِ سَيِّدِنَا مُحَمَّدٍ',
    meal:
        'Allah’ım! Efendimiz Muhammed’e ve Efendimiz Muhammed’in âline salât eyle.',
  ),
  IcerikModel(
    id: 'salavat_2',
    baslik: 'Salât-ı Ümmiye',
    arapca:
        'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ النَّبِيِّ الْأُمِّيِّ وَعَلٰى آلِهِ وَصَحْبِهِ وَسَلِّمْ',
    meal:
        'Allah’ım! Ümmî Nebî Efendimiz Muhammed’e, âline ve ashâbına salât ve selâm eyle.',
  ),
];
class DuaZikirSalavatScreen extends StatefulWidget {
  final AppSettings settings;
  final String title;
  final List<IcerikModel> items;

  const DuaZikirSalavatScreen({
    super.key,
    required this.settings,
    required this.title,
    required this.items,
  });

  @override
  State<DuaZikirSalavatScreen> createState() => _DuaZikirSalavatScreenState();
}

class _DuaZikirSalavatScreenState extends State<DuaZikirSalavatScreen> {
  final Map<String, bool> _okundu = {};
  final Map<String, int> _adet = {};

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    for (final item in widget.items) {
      _okundu[item.id] = prefs.getBool('${item.id}_okundu') ?? false;
      _adet[item.id] = prefs.getInt('${item.id}_adet') ?? 0;
    }
    if (mounted) setState(() {});
  }

  Future<void> _setAdet(String id, int newVal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('${id}_adet', newVal);
    setState(() => _adet[id] = newVal);
  }

  Future<void> _toggleOkundu(String id, bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${id}_okundu', val);
    setState(() => _okundu[id] = val);
  }

  void _askCustomCount(String id) {
    final ctrl = TextEditingController(text: '${_adet[id] ?? 0}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Zikir / Okuma Adedi Gir'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Örn: 33 veya 100'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? 0;
              _setAdet(id, val);
              Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: widget.items.length,
      itemBuilder: (_, i) {
        final item = widget.items[i];
        final isRead = _okundu[item.id] ?? false;
        final count = _adet[item.id] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: s.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isRead ? s.secondaryColor : const Color(0xFFE8E4DF),
              width: isRead ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(item.baslik,
                        style:
                            s.getLatinStyle(size: 16, weight: FontWeight.w700)),
                  ),
                  FilterChip(
                    label: Text(isRead ? 'Okundu' : 'Okudum'),
                    selected: isRead,
                    selectedColor: s.secondaryColor,
                    onSelected: (v) => _toggleOkundu(item.id, v),
                  ),
                ],
              ),
              if (item.arapca.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  item.arapca,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: s.getArabicStyle(),
                ),
              ],
              if (item.okunusu.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  item.okunusu,
                  style: s.getLatinStyle(
                    size: s.latinFontSize + 1,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
              if (item.meal.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(item.meal, style: s.getLatinStyle(color: s.textSecondary)),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: s.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _setAdet(item.id, count + 1),
                    icon: const Icon(Icons.add),
                    label: Text('Çek ($count)'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _askCustomCount(item.id),
                    child: const Text('Adet Gir'),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Sıfırla',
                    onPressed: () => _setAdet(item.id, 0),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ==================== PDF & EPUB OKUYUCU SAYFALARI ====================
class PdfReaderPage extends StatelessWidget {
  final String title;
  final String pdfPath;
  final AppSettings settings;
  final VoidCallback onGoHome;

  const PdfReaderPage({
    super.key,
    required this.title,
    required this.pdfPath,
    required this.settings,
    required this.onGoHome,
  });

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: s.cardColor,
        leading: IconButton(
          tooltip: 'Geri',
          icon: Icon(Icons.arrow_back_ios_new, color: s.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title,
            style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Ana Sayfa',
            icon: Icon(Icons.home_rounded, color: s.primaryColor),
            onPressed: () {
              Navigator.pop(context);
              onGoHome();
            },
          ),
          IconButton(
            tooltip: 'Kapat',
            icon: Icon(Icons.close_rounded, color: s.textSecondary),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: SfPdfViewer.file(File(pdfPath)),
    );
  }
}

class EpubReaderPage extends StatefulWidget {
  final String bookId;
  final String title;
  final String epubPath;
  final AppSettings settings;
  final VoidCallback onGoHome;

  const EpubReaderPage({
    super.key,
    required this.bookId,
    required this.title,
    required this.epubPath,
    required this.settings,
    required this.onGoHome,
  });

  @override
  State<EpubReaderPage> createState() => _EpubReaderPageState();
}

class _EpubReaderPageState extends State<EpubReaderPage> {
  EpubController? _epubController;

  @override
  void initState() {
    super.initState();
    _initReader();
  }

  Future<void> _initReader() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCfi = prefs.getString('epub_cfi_${widget.bookId}');
    if (!mounted) return;
    setState(() {
      _epubController = EpubController(
        document: EpubDocument.openFile(File(widget.epubPath)),
        epubCfi: savedCfi,
      );
    });
  }

  Future<void> _saveReadingPosition() async {
    final ctrl = _epubController;
    if (ctrl == null) return;
    final cfi = ctrl.generateEpubCfi();
    if (cfi != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('epub_cfi_${widget.bookId}', cfi);
    }
  }

  @override
  void dispose() {
    _saveReadingPosition();
    _epubController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final ctrl = _epubController;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: s.cardColor,
        leading: IconButton(
          tooltip: 'Geri',
          icon: Icon(Icons.arrow_back_ios_new, color: s.textPrimary, size: 20),
          onPressed: () {
            _saveReadingPosition();
            Navigator.pop(context);
          },
        ),
        title: Text(widget.title,
            style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
        actions: [
          if (ctrl != null)
            Builder(
              builder: (ctx) => IconButton(
                tooltip: 'İçindekiler',
                icon: Icon(Icons.list_alt_rounded, color: s.textPrimary),
                onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              ),
            ),
          IconButton(
            tooltip: 'Ana Sayfa',
            icon: Icon(Icons.home_rounded, color: s.primaryColor),
            onPressed: () {
              _saveReadingPosition();
              Navigator.pop(context);
              widget.onGoHome();
            },
          ),
          IconButton(
            tooltip: 'Kapat',
            icon: Icon(Icons.close_rounded, color: s.textSecondary),
            onPressed: () {
              _saveReadingPosition();
              Navigator.pop(context);
            },
          ),
        ],
      ),
      endDrawer: ctrl == null
          ? null
          : Drawer(
              child: SafeArea(
                child: EpubViewTableOfContents(controller: ctrl),
              ),
            ),
      body: ctrl == null
          ? const Center(child: CircularProgressIndicator())
          : EpubView(controller: ctrl),
    );
  }
}

// ==================== KÜTÜPHANE BÖLÜMÜ (.EPUB & .PDF) ====================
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
  List<Map<String, dynamic>> _books = [];

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('kutuphane_books');
    if (raw != null) {
      setState(() {
        _books = List<Map<String, dynamic>>.from(jsonDecode(raw));
      });
    }
  }

  Future<void> _saveBooks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kutuphane_books', jsonEncode(_books));
  }

  Future<void> _addBook() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'epub'],
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    if (picked.path == null) return;

    final srcPath = picked.path!;
    final lower = srcPath.toLowerCase();
    final ext = lower.endsWith('.epub') ? 'epub' : 'pdf';
    final fileName = picked.name;
    final defaultTitle = fileName.replaceAll(
      RegExp(r'\.(pdf|epub)$', caseSensitive: false),
      '',
    );

    final dir = await getApplicationDocumentsDirectory();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final destPath = '${dir.path}/risalet_book_$id.$ext';
    await File(srcPath).copy(destPath);

    setState(() {
      _books.insert(0, {
        'id': id,
        'title': defaultTitle,
        'path': destPath,
        'ext': ext,
      });
    });
    await _saveBooks();
  }

  Future<void> _renameBook(int index) async {
    final ctrl = TextEditingController(text: _books[index]['title'] ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kitap Adını Düzenle'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Kitap Adı'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                setState(() => _books[index]['title'] = ctrl.text.trim());
                await _saveBooks();
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _openBook(Map<String, dynamic> book) {
    final path = book['path'] as String;
    if (!File(path).existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kitap dosyası bulunamadı.')),
      );
      return;
    }

    if (book['ext'] == 'epub') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EpubReaderPage(
            bookId: book['id'] ?? 'book',
            title: book['title'] ?? 'E-Kitap',
            epubPath: path,
            settings: widget.settings,
            onGoHome: widget.onGoHome,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfReaderPage(
            title: book['title'] ?? 'PDF Kitap',
            pdfPath: path,
            settings: widget.settings,
            onGoHome: widget.onGoHome,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        onPressed: _addBook,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('E-Kitap Yükle (.epub / .pdf)'),
      ),
      body: _books.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_library_rounded,
                        size: 56, color: s.primaryColor.withValues(alpha: 0.6)),
                    const SizedBox(height: 12),
                    Text(
                      'Kütüphaneniz henüz boş.\nSağ alttaki butondan .EPUB veya .PDF e-kitap yükleyip okuyabilirsiniz.',
                      textAlign: TextAlign.center,
                      style: s.getLatinStyle(color: s.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: _books.length,
              itemBuilder: (_, i) {
                final book = _books[i];
                final isEpub = book['ext'] == 'epub';
                return Card(
                  color: s.cardColor,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    onTap: () => _openBook(book),
                    leading: CircleAvatar(
                      backgroundColor: isEpub
                          ? s.secondaryColor.withValues(alpha: 0.35)
                          : s.primaryColor.withValues(alpha: 0.12),
                      child: Text(
                        isEpub ? 'EPUB' : 'PDF',
                        style: s.getLatinStyle(
                          size: 11,
                          weight: FontWeight.w800,
                          color: isEpub ? const Color(0xFF4B370B) : s.primaryColor,
                        ),
                      ),
                    ),
                    title: Text(
                      book['title'] ?? 'Kitap',
                      style: s.getLatinStyle(size: 15, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isEpub ? 'E-Kitap (EPUB) • Okumak için dokunun' : 'PDF Kitap • Okumak için dokunun',
                      style: s.getLatinStyle(size: 12, color: s.textSecondary),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Adını Düzenle',
                          icon: Icon(Icons.edit, color: s.primaryColor, size: 20),
                          onPressed: () => _renameBook(i),
                        ),
                        IconButton(
                          tooltip: 'Sil',
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 20),
                          onPressed: () async {
                            final f = File(book['path'] ?? '');
                            if (f.existsSync()) {
                              try {
                                await f.delete();
                              } catch (_) {}
                            }
                            setState(() => _books.removeAt(i));
                            await _saveBooks();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ==================== KENDİN EKLE BÖLÜMÜ ====================
class KendinEkleScreen extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onGoHome;

  const KendinEkleScreen({
    super.key,
    required this.settings,
    required this.onGoHome,
  });

  @override
  State<KendinEkleScreen> createState() => _KendinEkleScreenState();
}

class _KendinEkleScreenState extends State<KendinEkleScreen> {
  List<Map<String, dynamic>> _notes = [];

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('kendin_ekle_notes');
    if (raw != null) {
      setState(() {
        _notes = List<Map<String, dynamic>>.from(jsonDecode(raw));
      });
    }
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kendin_ekle_notes', jsonEncode(_notes));
  }

  Future<String> _copyToLocal(String sourcePath, String ext) async {
    final dir = await getApplicationDocumentsDirectory();
    final dest =
        '${dir.path}/risalet_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(sourcePath).copy(dest);
    return dest;
  }

  Future<void> _openEditor({int? editIndex}) async {
    final existing = editIndex != null ? _notes[editIndex] : null;
    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final textCtrl = TextEditingController(text: existing?['text'] ?? '');
    String? imagePath = existing?['imagePath'];
    String? pdfPath = existing?['pdfPath'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(editIndex == null ? 'Yeni İçerik Ekle' : 'İçeriği Düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Başlık'),
                ),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Duâ / Not Metni'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await ImagePicker()
                              .pickImage(source: ImageSource.gallery);
                          if (picked != null) {
                            final saved =
                                await _copyToLocal(picked.path, 'jpg');
                            setDialogState(() => imagePath = saved);
                          }
                        },
                        icon: const Icon(Icons.image),
                        label: Text(imagePath == null ? 'Resim' : 'Seçildi'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['pdf'],
                          );
                          if (result != null && result.files.isNotEmpty) {
                            final pickedPdf = result.files.first;
                            if (pickedPdf.path != null) {
                              final saved =
                                  await _copyToLocal(pickedPdf.path!, 'pdf');
                              setDialogState(() => pdfPath = saved);
                            }
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf),
                        label: Text(pdfPath == null ? 'PDF' : 'Seçildi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('İptal')),
            ElevatedButton(
              onPressed: () async {
                final item = {
                  'title': titleCtrl.text.trim().isEmpty
                      ? 'Özel Not'
                      : titleCtrl.text.trim(),
                  'text': textCtrl.text.trim(),
                  'imagePath': imagePath,
                  'pdfPath': pdfPath,
                  'okundu': existing?['okundu'] ?? false,
                  'adet': existing?['adet'] ?? 0,
                };
                setState(() {
                  if (editIndex == null) {
                    _notes.add(item);
                  } else {
                    _notes[editIndex] = item;
                  }
                });
                await _saveNotes();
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: s.primaryColor,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Kendin Ekle'),
      ),
      body: _notes.isEmpty
          ? Center(
              child: Text(
                  'Henüz içerik eklenmedi.\nResim, PDF veya not ekleyin.',
                  textAlign: TextAlign.center,
                  style: s.getLatinStyle(color: s.textSecondary)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _notes.length,
              itemBuilder: (_, i) {
                final note = _notes[i];
                final isRead = (note['okundu'] ?? false) as bool;
                final count = (note['adet'] ?? 0) as int;

                return Card(
                  color: s.cardColor,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(note['title'] ?? '',
                                  style: s.getLatinStyle(
                                      size: 16, weight: FontWeight.w700)),
                            ),
                            IconButton(
                              tooltip: 'Düzenle',
                              icon: Icon(Icons.edit, color: s.primaryColor),
                              onPressed: () => _openEditor(editIndex: i),
                            ),
                            IconButton(
                              tooltip: 'Sil',
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () async {
                                setState(() => _notes.removeAt(i));
                                await _saveNotes();
                              },
                            ),
                          ],
                        ),
                        if ((note['text'] ?? '').isNotEmpty)
                          Text(note['text'], style: s.getLatinStyle()),
                        if (note['imagePath'] != null &&
                            File(note['imagePath']).existsSync())
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                File(note['imagePath']),
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        if (note['pdfPath'] != null &&
                            File(note['pdfPath']).existsSync())
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PdfReaderPage(
                                      title: note['title'] ?? 'PDF',
                                      pdfPath: note['pdfPath'],
                                      settings: s,
                                      onGoHome: widget.onGoHome,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.picture_as_pdf,
                                  color: Colors.red),
                              label: const Text('PDF Dosyasını Aç ve Oku'),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            FilterChip(
                              label: Text(isRead ? 'Okundu' : 'Okudum'),
                              selected: isRead,
                              selectedColor: s.secondaryColor,
                              onSelected: (v) async {
                                setState(() => _notes[i]['okundu'] = v);
                                await _saveNotes();
                              },
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: s.primaryColor,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                setState(() => _notes[i]['adet'] = count + 1);
                                await _saveNotes();
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: Text('Adet ($count)'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ==================== AYARLAR EKRANI ====================
class AyarlarScreen extends StatelessWidget {
  final AppSettings settings;
  const AyarlarScreen({super.key, required this.settings});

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

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Tema ve Renkler',
            style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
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
          Text('Özel Vurgu Rengi Seç:', style: s.getLatinStyle(size: 13)),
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
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Text('Özel Arka Plan Rengi Seç:', style: s.getLatinStyle(size: 13)),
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
                      color: s.customBg == c ? s.primaryColor : Colors.grey,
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Temaya Kendi Resmini Yükle'),
          subtitle: Text(s.bgImagePath == null ? 'Seçili resim yok' : 'Aktif'),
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
                    final dir = await getApplicationDocumentsDirectory();
                    final dest = '${dir.path}/risalet_theme_bg.jpg';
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
        Text('Yazı Tipi ve Boyut',
            style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: s.latinFont,
          decoration: const InputDecoration(labelText: 'Türkçe / Meal Fontu'),
          items: const [
            DropdownMenuItem(value: 'Inter', child: Text('Inter')),
            DropdownMenuItem(
                value: 'Plus Jakarta Sans', child: Text('Plus Jakarta Sans')),
          ],
          onChanged: (v) {
            if (v != null) {
              s.latinFont = v;
              s.save();
            }
          },
        ),
        DropdownButtonFormField<String>(
          initialValue: s.arabicFont,
          decoration:
              const InputDecoration(labelText: 'Arapça / Harekeli Hat'),
          items: const [
            DropdownMenuItem(
                value: 'Scheherazade New', child: Text('Scheherazade New')),
            DropdownMenuItem(
                value: 'Noto Naskh Arabic', child: Text('Noto Naskh Arabic')),
            DropdownMenuItem(value: 'Lateef', child: Text('Lateef')),
          ],
          onChanged: (v) {
            if (v != null) {
              s.arabicFont = v;
              s.save();
            }
          },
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
            style: s.getLatinStyle(size: 16, weight: FontWeight.w700)),
        SwitchListTile(
          title: const Text('Kalıcı Bildirim Çubuğu (Sıradaki Vakit)'),
          value: s.persistentNotification,
          onChanged: (v) async {
            s.persistentNotification = v;
            await s.save();
            if (!v) await NotificationHelper.cancelPersistent();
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
                    content: Text('İzin istekleri cihazınıza gönderildi.')),
              );
            }
          },
          icon: const Icon(Icons.verified_user),
          label: const Text('Bildirim, Konum ve Pil İzinlerini Al'),
        ),
      ],
    );
  }
}
