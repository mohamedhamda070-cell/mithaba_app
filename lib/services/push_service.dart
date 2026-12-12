import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';
import 'notifications_service.dart';

@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage message) async {}

/// إشعارات FCM: يسجّل توكن الجهاز في Supabase، ويعرض الرسائل الواردة
/// بنفس قناة الصوت والهزاز بتاعة التطبيق.
class PushService {
  static bool _started = false;

  static Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('firebase init failed: $e');
      return;
    }
    FirebaseMessaging.onBackgroundMessage(_bgHandler);
    try {
      await FirebaseMessaging.instance.requestPermission();
    } catch (_) {}

    final token = await _currentToken();
    if (token != null) await _register(token);
    FirebaseMessaging.instance.onTokenRefresh.listen(_register);

    FirebaseMessaging.onMessage.listen((m) async {
      final n = m.notification;
      if (n == null) return;
      await NotificationsService.showPush(
        (m.messageId ?? '').hashCode.abs() % 100000,
        n.title ?? '',
        n.body ?? '',
      );
    });
  }

  static Future<String?> _currentToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _register(String token) async {
    if (!AppConfig.configured || token.isEmpty) return;
    try {
      await http
          .post(
            Uri.parse(
                '${AppConfig.supabaseUrl}/rest/v1/${AppConfig.devicesTable}'),
            headers: {
              'apikey': AppConfig.supabaseKey,
              'Authorization': 'Bearer ${AppConfig.supabaseKey}',
              'Content-Type': 'application/json',
              'Prefer': 'resolution=merge-duplicates,return=minimal',
            },
            body: jsonEncode({
              'token': token,
              'platform': 'android',
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
