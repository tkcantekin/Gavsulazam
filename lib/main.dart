import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'ayarlar.dart';
import 'icerikler.dart';
import 'okuyucu.dart';
import 'kutuphane.dart';
import 'esma_veri.dart';
import 'esma.dart';
import 'namaz_sureleri.dart';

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
  NamazSurahInfo _lastNamazSurah = namazSureleriListesi.first;
  String _lastNamazTimeAgo = 'Başla';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadLastNamazSurah();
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

  Future<void> _loadLastNamazSurah() async {
    final last = await NamazSureleriStorage.getLastSurah();
    if (mounted) {
      setState(() {
        _lastNamazSurah = last.surah;
        _lastNamazTimeAgo = last.timeAgo;
      });
    }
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

  Future<void> _openNamazSureleri({int initialTab = 0}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NamazSureleriEkrani(
          settings: widget.settings,
          initialTab: initialTab,
        ),
      ),
    );
    _loadLastNamazSurah();
  }

  Future<void> _openLastNamazSurah() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NamazSureOkumaEkrani(
          settings: widget.settings,
          surah: _lastNamazSurah,
        ),
      ),
    );
    _loadLastNamazSurah();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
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
                        if (_loading) ...[
                          const SizedBox(width: 8),
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Kalan Süre',
                      style: s.getLatinStyle(size: 13, color: Colors.white70),
                    ),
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
              ),
              const SizedBox(width: 10),
              _RisaletBadgeLogo(
                secondaryColor: s.secondaryColor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
        const SizedBox(height: 18),

        // NAMAZ SÛRELERİ BAŞLIK + ÂYET + YEŞİL KART
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: s.primaryColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Namaz Sûreleri',
                      style: s.getLatinStyle(
                        size: 15,
                        weight: FontWeight.w700,
                        color: s.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '“İşte bu Kur’an, insanlar için bir açıklama, takvâ sahipleri için bir doğru yol rehberi ve öğüttür.”',
                      style: s.getLatinStyle(
                        size: 13,
                        color: s.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Âl-i İmrân Sûresi, 138. Âyet',
                      style: s.getLatinStyle(
                        size: 13,
                        weight: FontWeight.w700,
                        color: s.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: s.primaryColor,
            borderRadius: BorderRadius.circular(20),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'KALDIĞINIZ SÛRE',
                            style: s.getLatinStyle(
                              size: 11,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _lastNamazSurah.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: s.getLatinStyle(
                                  size: 19,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${_lastNamazSurah.shortSubtitle} • $_lastNamazTimeAgo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: s.getLatinStyle(
                                  size: 13,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: _openLastNamazSurah,
                          borderRadius: BorderRadius.circular(28),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 11),
                            decoration: BoxDecoration(
                              color: s.secondaryColor,
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Text(
                              'Devam et →',
                              style: s.getLatinStyle(
                                size: 14,
                                weight: FontWeight.w800,
                                color: const Color(0xFF1F241E),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Row(
                children: [
                  Expanded(
                    child: _greenCardAction(
                      s: s,
                      icon: Icons.bookmark_border_rounded,
                      label: 'Okumalar',
                      onTap: () => _openNamazSureleri(initialTab: 1),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  Expanded(
                    child: _greenCardAction(
                      s: s,
                      icon: Icons.label_outline_rounded,
                      label: 'Etiketlerim',
                      onTap: () => _openNamazSureleri(initialTab: 2),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  Expanded(
                    child: _greenCardAction(
                      s: s,
                      icon: Icons.article_outlined,
                      label: 'Fihrist',
                      onTap: () => _openNamazSureleri(initialTab: 0),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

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
              menuKey: 'esma_husna',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EsmaListeEkrani(
                      settings: s,
                      baslik: s.getMenuTitle('esma_husna'),
                      items: esmaulHusnaListesi,
                      storageKey: 'esma_husna_bookmark',
                      yanYanaDuzen: true,
                    ),
                  ),
                );
              },
            ),
            _moduleCard(
              s: s,
              menuKey: 'esma_1001',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EsmaListeEkrani(
                      settings: s,
                      baslik: s.getMenuTitle('esma_1001'),
                      items: esma1001Listesi,
                      storageKey: 'esma_1001_bookmark',
                      yanYanaDuzen: false,
                      is1001Esma: true,
                    ),
                  ),
                );
              },
            ),
            _moduleCard(
              s: s,
              menuKey: 'salavat',
              onTap: () => widget.onNavigate(3),
            ),
            _moduleCard(
              s: s,
              menuKey: 'zikir',
              onTap: () => widget.onNavigate(2),
            ),
            _moduleCard(
              s: s,
              menuKey: 'dua',
              onTap: () => widget.onNavigate(1),
            ),
            _moduleCard(
              s: s,
              menuKey: 'kendin_ekle',
              onTap: () => widget.onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _greenCardAction({
    required AppSettings s,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: s.secondaryColor, size: 16.5),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: s.getLatinStyle(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moduleCard({
    required AppSettings s,
    required String menuKey,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: s.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8E4DF)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            s.buildMenuIcon(menuKey, color: s.primaryColor, size: 40),
            const SizedBox(height: 5),
            Text(
              s.getMenuTitle(menuKey),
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

class _RisaletBadgeLogo extends StatelessWidget {
  final Color secondaryColor;

  const _RisaletBadgeLogo({required this.secondaryColor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 90,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: const Size(60, 56),
            painter: _RisaletEmblemPainter(secondaryColor: secondaryColor),
          ),
          const SizedBox(height: 3),
          Text(
            'Risalet',
            maxLines: 1,
            style: GoogleFonts.merriweather(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.0,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          CustomPaint(
            size: const Size(68, 10),
            painter: _RisaletBottomOrnamentPainter(color: secondaryColor),
          ),
        ],
      ),
    );
  }
}

class _RisaletEmblemPainter extends CustomPainter {
  final Color secondaryColor;

  _RisaletEmblemPainter({required this.secondaryColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const cream = Color(0xFFFAF6EC);

    // 1) Mihrap kemeri (sivri İslami kemer)
    final archPath = Path()
      ..moveTo(w * 0.16, h * 0.72)
      ..lineTo(w * 0.16, h * 0.44)
      ..cubicTo(w * 0.16, h * 0.25, w * 0.36, h * 0.17, w * 0.50, h * 0.04)
      ..cubicTo(w * 0.64, h * 0.17, w * 0.84, h * 0.25, w * 0.84, h * 0.44)
      ..lineTo(w * 0.84, h * 0.72)
      ..close();

    canvas.drawPath(
      archPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    // Kemer içi ince geometrik hatlar
    canvas.save();
    canvas.clipPath(archPath);
    final latticePaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;
    final innerArch = Path()
      ..moveTo(w * 0.23, h * 0.70)
      ..lineTo(w * 0.23, h * 0.46)
      ..cubicTo(w * 0.23, h * 0.30, w * 0.39, h * 0.23, w * 0.50, h * 0.12)
      ..cubicTo(w * 0.61, h * 0.23, w * 0.77, h * 0.30, w * 0.77, h * 0.46)
      ..lineTo(w * 0.77, h * 0.70);
    canvas.drawPath(innerArch, latticePaint);
    canvas.drawLine(Offset(w * 0.50, h * 0.04), Offset(w * 0.50, h * 0.15), latticePaint);
    canvas.restore();

    canvas.drawPath(
      archPath,
      Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );

    // 2) Tepe 8 köşeli yıldız
    _drawOctagram(
      canvas,
      Offset(w * 0.50, h * 0.20),
      w * 0.11,
      Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..isAntiAlias = true,
    );

    // 3) Hilal
    final moonOuter = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(w * 0.50, h * 0.36), radius: w * 0.090));
    final moonInner = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(w * 0.532, h * 0.335), radius: w * 0.075));
    canvas.drawPath(
      Path.combine(PathOperation.difference, moonOuter, moonInner),
      Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    // 4) Kubbe silueti
    canvas.drawLine(
      Offset(w * 0.50, h * 0.44),
      Offset(w * 0.50, h * 0.49),
      Paint()
        ..color = cream
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round,
    );
    final domePath = Path()
      ..moveTo(w * 0.36, h * 0.67)
      ..cubicTo(w * 0.36, h * 0.55, w * 0.44, h * 0.52, w * 0.50, h * 0.48)
      ..cubicTo(w * 0.56, h * 0.52, w * 0.64, h * 0.55, w * 0.64, h * 0.67);
    canvas.drawPath(
      domePath,
      Paint()
        ..color = cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.038
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    // 5) Açık kitap (alt gövde ve sayfalar)
    final coverPath = Path()
      ..moveTo(w * 0.50, h * 0.90)
      ..quadraticBezierTo(w * 0.28, h * 0.82, w * 0.05, h * 0.86)
      ..lineTo(w * 0.16, h * 0.62)
      ..quadraticBezierTo(w * 0.34, h * 0.59, w * 0.50, h * 0.74)
      ..quadraticBezierTo(w * 0.66, h * 0.59, w * 0.84, h * 0.62)
      ..lineTo(w * 0.95, h * 0.86)
      ..quadraticBezierTo(w * 0.72, h * 0.82, w * 0.50, h * 0.90)
      ..close();
    canvas.drawPath(
      coverPath,
      Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    final leftPage = Path()
      ..moveTo(w * 0.49, h * 0.85)
      ..quadraticBezierTo(w * 0.31, h * 0.78, w * 0.11, h * 0.81)
      ..lineTo(w * 0.18, h * 0.61)
      ..quadraticBezierTo(w * 0.35, h * 0.59, w * 0.49, h * 0.73)
      ..close();
    final rightPage = Path()
      ..moveTo(w * 0.51, h * 0.85)
      ..quadraticBezierTo(w * 0.69, h * 0.78, w * 0.89, h * 0.81)
      ..lineTo(w * 0.82, h * 0.61)
      ..quadraticBezierTo(w * 0.65, h * 0.59, w * 0.51, h * 0.73)
      ..close();
    final pagePaint = Paint()
      ..color = cream
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(leftPage, pagePaint);
    canvas.drawPath(rightPage, pagePaint);

    final pageLine = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.22, h * 0.71)
        ..quadraticBezierTo(w * 0.34, h * 0.69, w * 0.44, h * 0.75),
      pageLine,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.78, h * 0.71)
        ..quadraticBezierTo(w * 0.66, h * 0.69, w * 0.56, h * 0.75),
      pageLine,
    );

    // Alt elmas süs
    final diamond = Path()
      ..moveTo(w * 0.50, h * 0.91)
      ..lineTo(w * 0.54, h * 0.95)
      ..lineTo(w * 0.50, h * 0.99)
      ..lineTo(w * 0.46, h * 0.95)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  void _drawOctagram(Canvas canvas, Offset center, double size, Paint paint) {
    final rect = Rect.fromCenter(center: Offset.zero, width: size, height: size);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawRect(rect, paint);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RisaletEmblemPainter oldDelegate) =>
      oldDelegate.secondaryColor != secondaryColor;
}

class _RisaletBottomOrnamentPainter extends CustomPainter {
  final Color color;

  _RisaletBottomOrnamentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawLine(Offset(w * 0.04, h * 0.5), Offset(w * 0.36, h * 0.5), linePaint);
    canvas.drawLine(Offset(w * 0.64, h * 0.5), Offset(w * 0.96, h * 0.5), linePaint);

    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..isAntiAlias = true;
    final rect = Rect.fromCenter(center: Offset.zero, width: h * 0.65, height: h * 0.65);
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.drawRect(rect, starPaint);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(rect, starPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RisaletBottomOrnamentPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ==================== DUÂ / ZİKİR / SALAVAT EKRANI ====================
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
  final ScrollController _scrollCtrl = ScrollController();
  final Map<int, BuildContext> _itemContexts = {};
  int? _bookmarkedIndex;

  String get _bookmarkKey => widget.items.isNotEmpty
      ? 'kaldigim_yer_${widget.items.first.id}'
      : 'kaldigim_yer_${widget.title}';

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIdx = prefs.getInt(_bookmarkKey);
    if (savedIdx != null && savedIdx >= 0 && savedIdx < widget.items.length) {
      _bookmarkedIndex = savedIdx;
    } else {
      _bookmarkedIndex = null;
    }
    if (mounted) {
      setState(() {});
      if (_bookmarkedIndex != null && _bookmarkedIndex! > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToIndex(_bookmarkedIndex!);
        });
      }
    }
  }

  Future<void> _toggleBookmark(int index) async {
    final prefs = await SharedPreferences.getInstance();
    if (_bookmarkedIndex == index) {
      await prefs.remove(_bookmarkKey);
      setState(() => _bookmarkedIndex = null);
    } else {
      await prefs.setInt(_bookmarkKey, index);
      setState(() => _bookmarkedIndex = index);
    }
  }

  Future<void> _scrollToIndex(int targetIndex) async {
    if (!mounted || !_scrollCtrl.hasClients || widget.items.isEmpty) return;
    final clamped = targetIndex.clamp(0, widget.items.length - 1);

    if (!_itemContexts.containsKey(clamped)) {
      final estOffset = clamped * 260.0;
      _scrollCtrl.jumpTo(
        estOffset.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;

      for (int attempt = 0; attempt < 5; attempt++) {
        if (!mounted || !_scrollCtrl.hasClients) return;
        if (_itemContexts.containsKey(clamped) || _itemContexts.isEmpty) break;
        final keys = _itemContexts.keys.toList()..sort();
        final minIdx = keys.first;
        final maxIdx = keys.last;
        final currentPx = _scrollCtrl.offset;
        if (clamped < minIdx) {
          final avg = minIdx > 0 ? (currentPx / minIdx).clamp(80.0, 500.0) : 260.0;
          _scrollCtrl.jumpTo(
            (currentPx - (minIdx - clamped) * avg)
                .clamp(0.0, _scrollCtrl.position.maxScrollExtent),
          );
        } else if (clamped > maxIdx) {
          final avg = maxIdx > 0 ? (currentPx / maxIdx).clamp(80.0, 500.0) : 260.0;
          _scrollCtrl.jumpTo(
            (currentPx + (clamped - maxIdx) * avg)
                .clamp(0.0, _scrollCtrl.position.maxScrollExtent),
          );
        }
        await WidgetsBinding.instance.endOfFrame;
      }
    }

    if (!mounted) return;
    final ctx = _itemContexts[clamped];
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.05,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Column(
      children: [
        if (_bookmarkedIndex != null &&
            _bookmarkedIndex! < widget.items.length)
          InkWell(
            onTap: () => _scrollToIndex(_bookmarkedIndex!),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: s.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: s.primaryColor.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.bookmark, color: s.primaryColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Kaldığım Yer: ${_bookmarkedIndex! + 1}. ${widget.items[_bookmarkedIndex!].baslik}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: s.getLatinStyle(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: s.primaryColor,
                      ),
                    ),
                  ),
                  Text(
                    'Git',
                    style: s.getLatinStyle(
                      size: 13,
                      weight: FontWeight.w700,
                      color: s.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.arrow_forward_ios,
                      size: 13, color: s.primaryColor),
                ],
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(16),
            itemCount: widget.items.length,
            itemBuilder: (_, i) {
              final item = widget.items[i];
              final isBookmarked = _bookmarkedIndex == i;

              return _DuaItemTracker(
                key: ValueKey('dua_${item.id}_$i'),
                index: i,
                registry: _itemContexts,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: s.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isBookmarked
                          ? s.primaryColor
                          : const Color(0xFFE8E4DF),
                      width: isBookmarked ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${i + 1}. ${item.baslik}',
                              style: s.getLatinStyle(
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: isBookmarked
                                ? 'Kaldığım yer işaretini kaldır'
                                : 'Kaldığım yer olarak işaretle',
                            onPressed: () => _toggleBookmark(i),
                            icon: Icon(
                              isBookmarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              color: isBookmarked
                                  ? s.primaryColor
                                  : s.textSecondary,
                            ),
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
                        Text(
                          item.meal,
                          style: s.getLatinStyle(color: s.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DuaItemTracker extends StatefulWidget {
  final int index;
  final Map<int, BuildContext> registry;
  final Widget child;

  const _DuaItemTracker({
    super.key,
    required this.index,
    required this.registry,
    required this.child,
  });

  @override
  State<_DuaItemTracker> createState() => _DuaItemTrackerState();
}

class _DuaItemTrackerState extends State<_DuaItemTracker> {
  @override
  void initState() {
    super.initState();
    widget.registry[widget.index] = context;
  }

  @override
  void didUpdateWidget(covariant _DuaItemTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      oldWidget.registry.remove(oldWidget.index);
    }
    widget.registry[widget.index] = context;
  }

  @override
  void dispose() {
    if (widget.registry[widget.index] == context) {
      widget.registry.remove(widget.index);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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
