import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prayer_calculator.dart';

class City {
  final String name;
  final double lat;
  final double lng;
  const City(this.name, this.lat, this.lng);
}

const List<City> kCities = [
  City('مركز أخميم', 26.5619, 31.7456),
  City('سوهاج', 26.5591, 31.6957),
  City('القاهرة', 30.0444, 31.2357),
  City('الجيزة', 30.0131, 31.2089),
  City('الإسكندرية', 31.2001, 29.9187),
  City('المنصورة', 31.0409, 31.3785),
  City('أسيوط', 27.1809, 31.1837),
  City('الأقصر', 25.6872, 32.6396),
  City('أسوان', 24.0889, 32.8998),
  City('طنطا', 30.7865, 31.0004),
  City('بورسعيد', 31.2653, 32.3019),
  City('مكة المكرمة', 21.4225, 39.8262),
  City('المدينة المنورة', 24.4672, 39.6111),
  City('الرياض', 24.7136, 46.6753),
  City('دبي', 25.2048, 55.2708),
  City('الكويت', 29.3759, 47.9774),
  City('الدوحة', 25.2854, 51.5310),
];

enum ThemeChoice { auto, dark, light }

class AppSettings {
  ThemeChoice theme;
  String methodId;
  int asrFactor; // 1 = جمهور، 2 = حنفي
  bool useGps;
  City city;
  double? gpsLat;
  double? gpsLng;
  String? gpsName;

  bool adhanEnabled;
  bool vibrate;
  bool fullScreenAdhan;
  bool preIqamaAlert;
  int preIqamaMinutes;
  Map<Prayer, int> iqamaOffsets;
  bool flipToSilence;
  bool fadeIn;
  bool use24h;
  int hijriOffset;
  Map<Prayer, int> manualOffsets;

  AppSettings({
    this.theme = ThemeChoice.auto,
    this.methodId = 'egypt',
    this.asrFactor = 1,
    this.useGps = true,
    this.city = const City('مركز أخميم', 26.5619, 31.7456),
    this.gpsLat,
    this.gpsLng,
    this.gpsName,
    this.adhanEnabled = true,
    this.vibrate = true,
    this.fullScreenAdhan = true,
    this.preIqamaAlert = false,
    this.preIqamaMinutes = 10,
    this.iqamaOffsets = const {},
    this.flipToSilence = true,
    this.fadeIn = true,
    this.use24h = false,
    this.hijriOffset = 0,
    this.manualOffsets = const {},
  });

  CalcMethod get method => methodById(methodId);

  double get lat => useGps ? (gpsLat ?? city.lat) : city.lat;
  double get lng => useGps ? (gpsLng ?? city.lng) : city.lng;
  String get placeName =>
      useGps ? (gpsName ?? city.name) : city.name;

  /// دقائق الإقامة بعد الأذان لكل صلاة
  int iqamaOffsetFor(Prayer p) {
    const defaults = {
      Prayer.fajr: 20,
      Prayer.dhuhr: 15,
      Prayer.asr: 15,
      Prayer.maghrib: 5,
      Prayer.isha: 15,
    };
    return iqamaOffsets[p] ?? defaults[p] ?? 10;
  }

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppSettings();
    final theme = prefs.getString('theme');
    if (theme != null) {
      s.theme = ThemeChoice.values.firstWhere(
        (t) => t.name == theme,
        orElse: () => ThemeChoice.auto,
      );
    }
    s.methodId = prefs.getString('method') ?? s.methodId;
    s.asrFactor = prefs.getInt('asr') ?? s.asrFactor;
    s.useGps = prefs.getBool('useGps') ?? s.useGps;
    final cityName = prefs.getString('city');
    if (cityName != null) {
      s.city = kCities.firstWhere(
        (c) => c.name == cityName,
        orElse: () => kCities.first,
      );
    }
    s.gpsLat = prefs.getDouble('gpsLat');
    s.gpsLng = prefs.getDouble('gpsLng');
    s.gpsName = prefs.getString('gpsName');
    s.adhanEnabled = prefs.getBool('adhan') ?? s.adhanEnabled;
    s.vibrate = prefs.getBool('vibrate') ?? s.vibrate;
    s.fullScreenAdhan = prefs.getBool('fullScreen') ?? s.fullScreenAdhan;
    s.preIqamaAlert = prefs.getBool('preIqama') ?? s.preIqamaAlert;
    s.preIqamaMinutes = prefs.getInt('preIqamaMin') ?? s.preIqamaMinutes;
    s.flipToSilence = prefs.getBool('flip') ?? s.flipToSilence;
    s.fadeIn = prefs.getBool('fadeIn') ?? s.fadeIn;
    s.use24h = prefs.getBool('use24') ?? s.use24h;
    s.hijriOffset = prefs.getInt('hijriOffset') ?? s.hijriOffset;
    for (final p in Prayer.values) {
      final v = prefs.getInt('iqama_${p.name}');
      if (v != null) s.iqamaOffsets = {...s.iqamaOffsets, p: v};
      final o = prefs.getInt('offset_${p.name}');
      if (o != null) s.manualOffsets = {...s.manualOffsets, p: o};
    }
    return s;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', theme.name);
    await prefs.setString('method', methodId);
    await prefs.setInt('asr', asrFactor);
    await prefs.setBool('useGps', useGps);
    await prefs.setString('city', city.name);
    if (gpsLat != null) await prefs.setDouble('gpsLat', gpsLat!);
    if (gpsLng != null) await prefs.setDouble('gpsLng', gpsLng!);
    if (gpsName != null) await prefs.setString('gpsName', gpsName!);
    await prefs.setBool('adhan', adhanEnabled);
    await prefs.setBool('vibrate', vibrate);
    await prefs.setBool('fullScreen', fullScreenAdhan);
    await prefs.setBool('preIqama', preIqamaAlert);
    await prefs.setInt('preIqamaMin', preIqamaMinutes);
    await prefs.setBool('flip', flipToSilence);
    await prefs.setBool('fadeIn', fadeIn);
    await prefs.setBool('use24', use24h);
    await prefs.setInt('hijriOffset', hijriOffset);
    for (final p in Prayer.values) {
      await prefs.setInt('iqama_${p.name}', iqamaOffsetFor(p));
      await prefs.setInt('offset_${p.name}', manualOffsets[p] ?? 0);
    }
  }

  ThemeMode get themeMode => switch (theme) {
        ThemeChoice.auto => ThemeMode.system,
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.light => ThemeMode.light,
      };
}
