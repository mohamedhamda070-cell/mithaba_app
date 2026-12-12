import 'package:flutter/material.dart';

/// مقياس التصميم: الشاشة المرجعية ٥٤٠ بكسل عرضًا
double u(BuildContext c, double v) =>
    v * MediaQuery.of(c).size.width / 540.0;

class Palette {
  final Color bg;
  final Color bgSoft;
  final Color card;
  final Color line;
  final Color lineStrong;
  final Color text;
  final Color muted;
  final Color muted2;
  final Color gold;
  final Color gold2;
  final Color teal;
  final Color teal2;
  final Color tealInk;
  final Color chip;
  final Color hero1;
  final Color hero2;

  const Palette({
    required this.bg,
    required this.bgSoft,
    required this.card,
    required this.line,
    required this.lineStrong,
    required this.text,
    required this.muted,
    required this.muted2,
    required this.gold,
    required this.gold2,
    required this.teal,
    required this.teal2,
    required this.tealInk,
    required this.chip,
    required this.hero1,
    required this.hero2,
  });

  static const dark = Palette(
    bg: Color(0xFF070C0B),
    bgSoft: Color(0xFF0A1110),
    card: Color(0xFF101A18),
    line: Color(0x14FFFFFF),
    lineStrong: Color(0x38D9B873),
    text: Color(0xFFF2F6F4),
    muted: Color(0xFF82948E),
    muted2: Color(0xFF5F706B),
    gold: Color(0xFFD9B873),
    gold2: Color(0xFFF0DCB0),
    teal: Color(0xFF2F8A74),
    teal2: Color(0xFF37A186),
    tealInk: Color(0xFF0B1A16),
    chip: Color(0x0EFFFFFF),
    hero1: Color(0xFF12241F),
    hero2: Color(0xFF0A1311),
  );

  static const light = Palette(
    bg: Color(0xFFF6F1E9),
    bgSoft: Color(0xFFF1EAE0),
    card: Color(0xFFFFFFFF),
    line: Color(0x161F3A32),
    lineStrong: Color(0x47B08B45),
    text: Color(0xFF16241F),
    muted: Color(0xFF798A84),
    muted2: Color(0xFF9AA8A3),
    gold: Color(0xFFC09A55),
    gold2: Color(0xFFA87F3C),
    teal: Color(0xFF1F6F5C),
    teal2: Color(0xFF28856E),
    tealInk: Color(0xFFFFFFFF),
    chip: Color(0x0B1F3A32),
    hero1: Color(0xFFFDF9F2),
    hero2: Color(0xFFF4EBDD),
  );

  static Palette of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final base = ThemeData(brightness: b, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: p.teal,
      secondary: p.gold,
      surface: p.card,
      onSurface: p.text,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Cairo',
      bodyColor: p.text,
      displayColor: p.text,
    ),
    splashFactory: NoSplash.splashFactory,
  );
}
