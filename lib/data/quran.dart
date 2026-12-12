import 'dart:convert';

import 'package:flutter/services.dart';

class Surah {
  final int number;
  final String name;
  final List<String> ayat;
  const Surah(this.number, this.name, this.ayat);
}

/// نص المصحف كامل (الرسم العثماني) مخزّن جوه التطبيق — يشتغل أوفلاين.
class QuranData {
  static List<Surah>? _cache;

  static Future<List<Surah>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/quran.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final list = <Surah>[];
    for (final item in map['surahs'] as List<dynamic>) {
      final s = item as Map<String, dynamic>;
      list.add(Surah(
        s['n'] as int,
        s['name'] as String,
        (s['ayat'] as List<dynamic>).cast<String>(),
      ));
    }
    _cache = list;
    return list;
  }
}
