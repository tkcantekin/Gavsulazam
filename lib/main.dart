import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'ayarlar.dart';
import 'icerikler.dart';
import 'okuyucu.dart';
import 'kutuphane.dart';
import 'kuran.dart';
import 'esma_veri.dart';
import 'esma.dart';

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

// ==================== KALICI BİLDİRİM ====================
class NotificationHelper {
  static const MethodChannel _nativeNotif =
      MethodChannel('risalet/prayer_notif');
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit),
    );
  }

  static String _dativePrayer(String name) {
    switch (name) {
      case 'İmsak':
        return 'İmsağa';
      case 'Öğle':
        return 'Öğleye';
      case 'İkindi':
        return 'İkindiye';
      case 'Akşam':
        return 'Akşama';
      case 'Yatsı':
        return 'Yatsıya';
      default:
        return name;
    }
  }

  static Future<void> showPersistentPrayerNotification({
    required String location,
    required String nextPrayerName,
    required String nextPrayerTime,
    required int remainingMs,
    required Map<String, String> times,
  }) async {
    try {
      await _nativeNotif.invokeMethod('showPrayerNotif', {
        'location': location,
        'nextLabel': _dativePrayer(nextPrayerName),
        'nextName': nextPrayerName,
        'nextTime': nextPrayerTime,
        'remainingMs': remainingMs,
        'times': times,
      });
    } catch (_) {}
  }

  static Future<void> cancelPersistent() async {
    try {
      await _nativeNotif.invokeMethod('cancelPrayerNotif');
    } catch (_) {}
    await _plugin.cancel(id: 1001);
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
            textTheme: settings.getAppTextTheme(),
          ),
          home: RisaletShell(settings: settings),
        );
      },
    );
  }
}

// ==================== ORTAK KABUK ====================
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
      DuaZikirSalavatScreen(
          settings: s, title: s.getMenuTitle('dua'), items: sampleDuas),
      DuaZikirSalavatScreen(
          settings: s, title: s.getMenuTitle('zikir'), items: sampleZikirs),
      DuaZikirSalavatScreen(
          settings: s, title: s.getMenuTitle('salavat'), items: sampleSalavats),
      KendinEkleScreen(settings: s, onGoHome: _goHome),
      AyarlarScreen(
        settings: s,
        onCancelPersistent: NotificationHelper.cancelPersistent,
      ),
      SafeArea(
        bottom: false,
        child: KutuphaneScreen(settings: s, onGoHome: _goHome),
      ),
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
          appBar: _currentIndex == 6
              ? null
              : AppBar(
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
                    'Risalet',
                    style: s.getLatinStyle(
                        size: 20,
                        weight: FontWeight.w700,
                        color: s.primaryColor),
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
                icon:
                    Icon(Icons.local_library_outlined, color: s.textSecondary),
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
  int _kuranLastPage = 1;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadKuranLastPage();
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

  Future<void> _loadKuranLastPage() async {
    final p = await SharedPreferences.getInstance();
    final page = p.getInt('kuran_last_page') ?? 1;
    if (mounted) setState(() => _kuranLastPage = page);
  }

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
            ? '$district,$city, Turkey'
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
      final locShort = widget.settings.selectedDistrict.isNotEmpty
          ? widget.settings.selectedDistrict
          : widget.settings.selectedCity;
      NotificationHelper.showPersistentPrayerNotification(
        location: locShort,
        nextPrayerName: nextName,
        nextPrayerTime: _times[nextName] ?? '',
        remainingMs: diff.inMilliseconds,
        times: _times,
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

      final detectedDistrict = subAdmin.isNotEmpty
          ? subAdmin
          : (locality.isNotEmpty ? locality : 'Merkez');

      widget.settings.selectedCity = matchedCity;
      widget.settings.selectedDistrict = detectedDistrict;
      widget.settings.gpsLat = pos.latitude;
      widget.settings.gpsLng = pos.longitude;
      await widget.settings.save();
      await _fetchPrayerTimes();
    } catch (_) {}
  }

  Future<List<String>> _loadDistrictsForCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'ilceler_$city';
    final cached = prefs.getStringList(cacheKey);
    if (cached != null && cached.isNotEmpty) return cached;

    try {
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

