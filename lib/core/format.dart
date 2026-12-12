const List<String> _arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// يحوّل أي رقم إلى أرقام عربية-هندية مثل المرجع
String arNum(Object value) {
  final s = value.toString();
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = '0123456789'.indexOf(ch);
    b.write(i >= 0 ? _arDigits[i] : ch);
  }
  return b.toString();
}

/// ٤:٣٠ ص
String fmtTime(DateTime t, {bool use24 = false}) {
  var h = t.hour;
  final m = t.minute;
  final mm = m.toString().padLeft(2, '0');
  if (use24) return '${arNum(h)}:${arNum(mm)}';
  final suffix = h < 12 ? 'ص' : 'م';
  var h12 = h % 12;
  if (h12 == 0) h12 = 12;
  return '${arNum(h12)}:${arNum(mm)} $suffix';
}

/// ٠٥:٠٧:٥٢
String fmtCountdown(Duration d) {
  final total = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return arNum('${two(h)}:${two(m)}:${two(s)}');
}

String fmtDurationWords(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h > 0) return '${arNum(h)} س ${arNum(m)} د';
  return '${arNum(m)} د';
}

const List<String> kWeekdaysAr = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> kMonthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String weekdayAr(DateTime d) => kWeekdaysAr[d.weekday - 1];

String gregorianAr(DateTime d) =>
    '${arNum(d.day)} ${kMonthsAr[d.month - 1]}';
