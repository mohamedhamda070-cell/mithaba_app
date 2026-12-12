import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

class RadioStation {
  final int id;
  final String name;
  final String url;
  final String? logo;
  const RadioStation(this.id, this.name, this.url, this.logo);

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'url': url, 'logo': logo};

  static RadioStation fromJson(Map<String, dynamic> m) => RadioStation(
      (m['id'] as num).toInt(),
      (m['name'] ?? '') as String,
      (m['url'] ?? '') as String,
      m['logo'] as String?);
}

class TvChannel {
  final int id;
  final String name;
  final String url;
  final String kind;
  const TvChannel(this.id, this.name, this.url, this.kind);

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'url': url, 'kind': kind};

  static TvChannel fromJson(Map<String, dynamic> m) => TvChannel(
      (m['id'] as num).toInt(),
      (m['name'] ?? '') as String,
      (m['url'] ?? '') as String,
      (m['kind'] ?? 'hls') as String);
}

class AthkarItem {
  final int id;
  final String section;
  final String sectionTitle;
  final String text;
  final int repeat;
  final String? source;
  const AthkarItem(this.id, this.section, this.sectionTitle, this.text,
      this.repeat, this.source);
}

/// محتوى التطبيق اللي بيتقرا من السيرفر مع كاش على الجهاز:
/// محطات الراديو والتلفزيون والأذكار — عشان الإضافة تبقى من غير build.
class ContentService {
  static final ValueNotifier<List<RadioStation>> radio =
      ValueNotifier<List<RadioStation>>(const []);
  static final ValueNotifier<List<TvChannel>> tv =
      ValueNotifier<List<TvChannel>>(const []);

  static Map<String, String> get _headers => const {
        'apikey': AppConfig.supabaseKey,
        'Authorization': 'Bearer ${AppConfig.supabaseKey}',
      };

  static Uri _url(String table, String query) =>
      Uri.parse('${AppConfig.supabaseUrl}/rest/v1/$table?$query');

  static Future<void> refreshAll() async {
    await Future.wait([refreshRadio(), refreshTv()]);
  }

  static Future<void> refreshRadio() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('radio_cache');
    if (cached != null) {
      radio.value = (jsonDecode(cached) as List<dynamic>)
          .map((e) => RadioStation.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (!AppConfig.configured) return;
    try {
      final res = await http.get(
          _url(AppConfig.radioTable,
              'select=id,name,url,logo&active=eq.true&order=sort'),
          headers: _headers).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return;
      final list = (jsonDecode(res.body) as List<dynamic>)
          .map((e) => RadioStation.fromJson(e as Map<String, dynamic>))
          .toList();
      radio.value = list;
      await prefs.setString(
          'radio_cache', jsonEncode(list.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  static Future<void> refreshTv() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('tv_cache');
    if (cached != null) {
      tv.value = (jsonDecode(cached) as List<dynamic>)
          .map((e) => TvChannel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (!AppConfig.configured) return;
    try {
      final res = await http.get(
          _url(AppConfig.tvTable,
              'select=id,name,url,kind&active=eq.true&order=sort'),
          headers: _headers).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return;
      final list = (jsonDecode(res.body) as List<dynamic>)
          .map((e) => TvChannel.fromJson(e as Map<String, dynamic>))
          .toList();
      tv.value = list;
      await prefs.setString(
          'tv_cache', jsonEncode(list.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }
}
