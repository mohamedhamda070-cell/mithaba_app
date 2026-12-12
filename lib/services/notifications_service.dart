import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/app_settings.dart';
import '../core/config.dart';
import '../core/prayer_calculator.dart';
import 'remote_service.dart';

/// يُطلق اسم الصلاة عند الضغط على إشعار الأذان لتفتح شاشة الأذان
final ValueNotifier<String?> adhanTrigger = ValueNotifier<String?>(null);

class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool get ready => _ready;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final p = response.payload;
        if (p != null && p.startsWith('adhan:')) {
          adhanTrigger.value = p.substring(6);
        }
      },
      onDidReceiveBackgroundNotificationResponse: (_) {},
    );
    _ready = true;
  }

  static Future<bool> requestPermissions() async {
    final a = _android;
    if (a == null) return false;
    final notif = await a.requestNotificationsPermission() ?? false;
    await a.requestExactAlarmsPermission();
    return notif;
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  static Future<void> scheduleAll(AppSettings s) async {
    if (!_ready) return;
    await cancelAll();
    if (!s.adhanEnabled) return;

    final now = s.nowWall();
    final times = PrayerCalculator.compute(
      date: now,
      latitude: s.lat,
      longitude: s.lng,
      method: s.method,
      asrFactor: s.asrFactor,
      offsets: s.manualOffsets,
      tzOffsetHours: s.tzOffsetHours(now),
    );
    // المواقيت محسوبة بساعة المدينة — نجدولها في منطقتها الزمنية الصح
    final cityLoc = tz.getLocation(s.tzName);
    tz.TZDateTime sched(DateTime d) =>
        tz.TZDateTime(cityLoc, d.year, d.month, d.day, d.hour, d.minute, d.second);

    var id = 1;
    for (final p in times.order) {
      if (!p.hasAdhan) continue;
      final at = times.at(p);
      final next = at.isAfter(now) ? at : at.add(const Duration(days: 1));

      await _plugin.zonedSchedule(
        id: id,
        title: 'أذكار الصلاة · ${p.arName}',
        body: 'حان الآن وقت صلاة ${p.arName} — الله أكبر',
        scheduledDate: sched(next),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'adhan_channel',
            'الأذان',
            channelDescription: 'تنبيه الأذان لكل صلاة',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            fullScreenIntent: s.fullScreenAdhan,
            largeIcon: const DrawableResourceAndroidBitmap('ic_notification'),
            playSound: true,
            enableVibration: s.vibrate,
            visibility: NotificationVisibility.public,
            ticker: 'حان وقت صلاة ${p.arName}',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'adhan:${p.name}',
      );

      if (s.preIqamaAlert) {
        final iqama = at.add(Duration(minutes: s.iqamaOffsetFor(p)));
        final alert = iqama.subtract(Duration(minutes: s.preIqamaMinutes));
        final nextAlert =
            alert.isAfter(now) ? alert : alert.add(const Duration(days: 1));
        await _plugin.zonedSchedule(
          id: 100 + id,
          title: 'الإقامة بعد ${arNumShort(s.preIqamaMinutes)} دقيقة',
          body: 'استعد لصلاة ${p.arName} — الإقامة ${s.preIqamaMinutes} دقيقة',
          scheduledDate: sched(nextAlert),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'iqama_channel',
              'تنبيه الإقامة',
              channelDescription: 'تنبيه قبل الإقامة',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'iqama:${p.name}',
        );
      }
      id++;
    }
  }

  static String arNumShort(int v) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return v.toString().split('').map((c) {
      final i = '0123456789'.indexOf(c);
      return i >= 0 ? digits[i] : c;
    }).join();
  }

  /// إشعار من لوحة التحكم: نص محمد + صوت «أذكار الصلاة» + هزاز
  static Future<void> showPush(int id, String title, String body) async {
    if (!_ready) return;
    final details = AndroidNotificationDetails(
      AppConfig.channelId,
      'إشعارات أذكار الصلاة',
      channelDescription: 'إشعارات بتوصل من لوحة التحكم',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound(AppConfig.soundRaw),
      enableVibration: true,
      vibrationPattern: Int64List.fromList(const [0, 500, 200, 500]),
      styleInformation: BigTextStyleInformation(body),
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: details),
    );
  }

  static Timer? _pushTimer;

  /// يسحب رسائل اللوحة كل ١٠ دقايق ويعرض الجديد منها
  static void startPushPolling() {
    _pushTimer?.cancel();
    Future<void> check() async {
      final messages = await RemoteService.fetchNewMessages();
      for (final m in messages) {
        await showPush(m.id, m.title, m.body);
      }
    }

    check();
    _pushTimer = Timer.periodic(const Duration(minutes: 10), (_) => check());
  }
}
