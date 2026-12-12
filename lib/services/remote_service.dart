import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

class BannerInfo {
  final String title;
  final String body;
  final String? imageUrl;
  const BannerInfo({required this.title, required this.body, this.imageUrl});

  static const empty = BannerInfo(title: '', body: '');
  bool get isEmpty => title.isEmpty && body.isEmpty;
}

class PushMessage {
  final int id;
  final String title;
  final String body;
  const PushMessage(this.id, this.title, this.body);
}

/// يقرأ البانر والإشعارات من اللوحة، ويحتفظ بآخر نسخة على الجهاز
/// عشان التطبيق يشتغل عادي من غير نت.
class RemoteService {
  static final ValueNotifier<BannerInfo> banner =
      ValueNotifier<BannerInfo>(BannerInfo.empty);
  static final ValueNotifier<bool> chatEnabled = ValueNotifier<bool>(false);

  static Map<String, String> get _headers => const {
        'apikey': AppConfig.supabaseKey,
        'Authorization': 'Bearer ${AppConfig.supabaseKey}',
      };

  static Uri _url(String table, String query) =>
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/$table?$query');

  static Future<void> refreshBanner() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedTitle = prefs.getString('banner_title');
    final cachedBody = prefs.getString('banner_body');
    final cachedImage = prefs.getString('banner_image');
    if (cachedTitle != null || cachedBody != null) {
      banner.value = BannerInfo(
        title: cachedTitle ?? '',
        body: cachedBody ?? '',
        imageUrl: cachedImage,
      );
    }
    if (!AppConfig.configured) return;
    try {
      final res = await http
          .get(_url(AppConfig.bannerTable,
              'select=title,body,image_url&active=eq.true&order=created_at.desc&limit=1'),
          headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return;
      final list = jsonDecode(res.body) as List<dynamic>;
      if (list.isEmpty) {
        banner.value = BannerInfo.empty;
        await prefs.remove('banner_title');
        await prefs.remove('banner_body');
        await prefs.remove('banner_image');
        return;
      }
      final m = list.first as Map<String, dynamic>;
      final info = BannerInfo(
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        imageUrl: m['image_url'] as String?,
      );
      banner.value = info;
      await prefs.setString('banner_title', info.title);
      await prefs.setString('banner_body', info.body);
      if (info.imageUrl != null) {
        await prefs.setString('banner_image', info.imageUrl!);
      }
    } catch (_) {
      // من غير نت: نكمل بالنسخة المحفوظة
    }
  }

  static Future<void> refreshChatState() async {
    final prefs = await SharedPreferences.getInstance();
    chatEnabled.value = prefs.getBool('chat_enabled') ?? false;
    if (!AppConfig.configured) return;
    try {
      final res = await http.get(
          _url(AppConfig.chatTable, 'select=enabled&id=eq.1&limit=1'),
          headers: _headers).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return;
      final list = jsonDecode(res.body) as List<dynamic>;
      if (list.isEmpty) return;
      final on = ((list.first as Map<String, dynamic>)['enabled'] ?? false) == true;
      chatEnabled.value = on;
      await prefs.setBool('chat_enabled', on);
    } catch (_) {}
  }

  /// رسائل جديدة من اللوحة — بيرجّع اللي لسه مااتعرضش
  static Future<List<PushMessage>> fetchNewMessages() async {
    if (!AppConfig.configured) return const [];
    final prefs = await SharedPreferences.getInstance();
    final lastSeen = prefs.getInt('push_last_id') ?? 0;
    try {
      final res = await http.get(
          _url(AppConfig.notifTable,
              'select=id,title,body&order=id.desc&limit=10'),
          headers: _headers).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final list = jsonDecode(res.body) as List<dynamic>;
      final out = <PushMessage>[];
      var maxId = lastSeen;
      for (final raw in list) {
        final m = raw as Map<String, dynamic>;
        final id = (m['id'] as num).toInt();
        if (id > lastSeen) {
          out.add(PushMessage(
              id, (m['title'] ?? '') as String, (m['body'] ?? '') as String));
        }
        if (id > maxId) maxId = id;
      }
      if (maxId > lastSeen) await prefs.setInt('push_last_id', maxId);
      return out;
    } catch (_) {
      return const [];
    }
  }
}
