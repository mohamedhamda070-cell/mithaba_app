import 'format.dart';

class HijriDate {
  final int year;
  final int month;
  final int day;
  const HijriDate(this.year, this.month, this.day);

  static const List<String> monthsAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName => monthsAr[month - 1];

  /// ١٧ جمادى الآخرة ١٤٤٨
  String get formatted => '${arNum(day)} $monthName ${arNum(year)}';

  /// تحويل ميلادي إلى هجري (حساب أم القرى التقريبي — كويتي)
  static HijriDate fromGregorian(DateTime date, {int offsetDays = 0}) {
    final d0 = date.add(Duration(days: offsetDays));
    final y = d0.year;
    final m = d0.month;
    final d = d0.day;
    int jd;
    if (y > 1582 || (y == 1582 && m > 10) || (y == 1582 && m == 10 && d > 14)) {
      jd = (1461 * (y + 4800 + ((m - 14) / 12).floor())) ~/ 4 +
          (367 * (m - 2 - 12 * (((m - 14) / 12).floor()))) ~/ 12 -
          (3 * (((y + 4900 + ((m - 14) / 12).floor()) / 100).floor())) ~/ 4 +
          d -
          32075;
    } else {
      jd = 367 * y -
          (7 * (y + 5001 + ((m - 9) / 7).floor())) ~/ 4 +
          (275 * m) ~/ 9 +
          d +
          1729777;
    }
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j = (((10985 - l) / 5316).floor()) * (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l = l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final hm = ((24 * l) / 709).floor();
    final hd = l - ((709 * hm) / 24).floor();
    final hy = 30 * n + j - 30;
    return HijriDate(hy, hm, hd);
  }
}
