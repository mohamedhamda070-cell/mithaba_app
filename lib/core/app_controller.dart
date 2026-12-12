import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/location_service.dart';
import '../services/notifications_service.dart';
import 'app_settings.dart';
import 'hijri.dart';
import 'prayer_calculator.dart';

class AppController extends ChangeNotifier {
  AppController._();
  static final AppController instance = AppController._();

  AppSettings settings = AppSettings();
  PrayerTimes? today;
  PrayerTimes? tomorrow;

  Prayer nextPrayer = Prayer.fajr;
  DateTime nextTime = DateTime.now();
  Duration remaining = Duration.zero;
  Prayer? currentPrayer;
  DateTime? currentSince;

  bool ready = false;
  String? locationNote;

  Timer? _timer;
  Prayer? _lastTriggered;

  Future<void> init() async {
    settings = await AppSettings.load();
    await NotificationsService.init();
    if (settings.useGps) {
      final loc = await LocationService.current();
      if (loc != null) {
        settings.gpsLat = loc.lat;
        settings.gpsLng = loc.lng;
        settings.gpsName = loc.label ?? 'موقعي الحالي';
        await settings.save();
      } else {
        settings.useGps = false;
        locationNote = 'تعذّر تحديد الموقع — تم استخدام ${settings.city.name}';
      }
    }
    recompute();
    unawaited(NotificationsService.requestPermissions());
    unawaited(NotificationsService.scheduleAll(settings));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    ready = true;
    notifyListeners();
  }

  PrayerTimes _compute(DateTime day) => PrayerCalculator.compute(
        date: day,
        latitude: settings.lat,
        longitude: settings.lng,
        method: settings.method,
        asrFactor: settings.asrFactor,
        offsets: settings.manualOffsets,
      );

  void recompute() {
    final now = DateTime.now();
    final d0 = DateTime(now.year, now.month, now.day);
    today = _compute(d0);
    tomorrow = _compute(d0.add(const Duration(days: 1)));
    _refresh(now);
  }

  void _refresh(DateTime now) {
    final t = today!;
    Prayer? next;
    DateTime? nextAt;
    for (final p in t.order) {
      if (t.at(p).isAfter(now)) {
        next = p;
        nextAt = t.at(p);
        break;
      }
    }
    if (next == null) {
      next = Prayer.fajr;
      nextAt = tomorrow!.at(Prayer.fajr);
    }
    nextPrayer = next;
    nextTime = nextAt!;
    remaining = nextTime.difference(now);

    Prayer? cur;
    DateTime? since;
    for (final p in t.order) {
      if (!p.hasAdhan) continue;
      if (!t.at(p).isAfter(now)) {
        cur = p;
        since = t.at(p);
      }
    }
    currentPrayer = cur;
    currentSince = since;
  }

  void _tick() {
    final now = DateTime.now();
    final wasNext = nextPrayer;
    _refresh(now);
    if (remaining.isNegative) {
      remaining = Duration.zero;
    }
    if (!nextTime.isAfter(now) && _lastTriggered != wasNext) {
      _lastTriggered = wasNext;
      adhanTrigger.value = wasNext.name;
    }
    notifyListeners();
  }

  HijriDate get hijri =>
      HijriDate.fromGregorian(DateTime.now(), offsetDays: settings.hijriOffset);

  Future<void> update(void Function(AppSettings s) change) async {
    change(settings);
    await settings.save();
    recompute();
    await NotificationsService.scheduleAll(settings);
    notifyListeners();
  }

  Future<void> refreshLocation() async {
    final loc = await LocationService.current();
    if (loc != null) {
      settings.gpsLat = loc.lat;
      settings.gpsLng = loc.lng;
      settings.gpsName = loc.label ?? 'موقعي الحالي';
      settings.useGps = true;
      locationNote = null;
      await settings.save();
      recompute();
      await NotificationsService.scheduleAll(settings);
      notifyListeners();
    } else {
      locationNote = 'تعذّر تحديد الموقع';
      notifyListeners();
    }
  }

  double get qiblaBearing =>
      PrayerCalculator.qiblaBearing(settings.lat, settings.lng);

  double get kaabaDistance =>
      PrayerCalculator.distanceToKaaba(settings.lat, settings.lng);

  /// دقائق الإقامة المتبقية لصلاة حالية
  DateTime? iqamaTime(Prayer p) {
    final t = today;
    if (t == null) return null;
    return t.at(p).add(Duration(minutes: settings.iqamaOffsetFor(p)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
