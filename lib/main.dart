import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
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
        child: KutuphaneScreen(onGoHome: _goHome),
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
          color: _currentIndex == 6
              ? const Color(0xFFF3ECE0)
              : s.backgroundColor,
          image: _currentIndex != 6 &&
                  s.bgImagePath != null &&
                  File(s.bgImagePath!).existsSync()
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
            backgroundColor:
                _currentIndex == 6 ? const Color(0xFFFBF7EE) : s.cardColor,
            indicatorColor: _currentIndex == 6
                ? const Color(0xFF1F4E37).withValues(alpha: 0.15)
                : s.secondaryColor.withValues(alpha: 0.28),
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
                selectedIcon: Icon(
                  Icons.local_library_rounded,
                  color: _currentIndex == 6
                      ? const Color(0xFF1F4E37)
                      : s.primaryColor,
                ),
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
      final remLabel = diff.inHours > 0
          ? '${diff.inHours} sa ${diff.inMinutes % 60} dk'
          : '${diff.inMinutes} dk';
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
        const SizedBox(height: 14),

        // KUR'AN-I KERİM KARTI (DÜZ & TEMAYA UYUMLU)
        InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => KuranScreen(settings: s)),
            );
            _loadKuranLastPage();
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: s.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: s.secondaryColor.withValues(alpha: 0.7),
                width: 1.2,
              ),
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.getMenuTitle('kuran'),
                        style: s.getLatinStyle(
                          size: 19,
                          weight: FontWeight.w800,
                          color: s.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Oku • Dinle',
                        style: s.getLatinStyle(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: s.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Kaldığın Sayfa: $_kuranLastPage / 604',
                        style: s.getLatinStyle(
                          size: 12,
                          color: s.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: s.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    s.getMenuIcon('kuran'),
                    color: s.primaryColor,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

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
              icon: s.getMenuIcon('dua'),
              title: s.getMenuTitle('dua'),
              onTap: () => widget.onNavigate(1),
            ),
            _moduleCard(
              s: s,
              icon: s.getMenuIcon('zikir'),
              title: s.getMenuTitle('zikir'),
              onTap: () => widget.onNavigate(2),
            ),
            _moduleCard(
              s: s,
              icon: s.getMenuIcon('salavat'),
              title: s.getMenuTitle('salavat'),
              onTap: () => widget.onNavigate(3),
            ),
            _moduleCard(
              s: s,
              icon: s.getMenuIcon('kendin_ekle'),
              title: s.getMenuTitle('kendin_ekle'),
              onTap: () => widget.onNavigate(4),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ESMAÜL HÜSNA & 1001 ESMA KARTLARI (SOL VE SAĞ)
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 112,
                child: _moduleCard(
                  s: s,
                  icon: s.getMenuIcon('esma_husna'),
                  title: s.getMenuTitle('esma_husna'),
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
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 112,
                child: _moduleCard(
                  s: s,
                  icon: s.getMenuIcon('esma_1001'),
                  title: s.getMenuTitle('esma_1001'),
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
              ),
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
// MAIN DOSYASI SONU
