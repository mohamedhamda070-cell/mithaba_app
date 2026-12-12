import 'dart:math' as math;

/// الصلوات الخمس + الشروق
enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerInfo on Prayer {
  String get arName {
    switch (this) {
      case Prayer.fajr:
        return 'الفجر';
      case Prayer.sunrise:
        return 'الشروق';
      case Prayer.dhuhr:
        return 'الظهر';
      case Prayer.asr:
        return 'العصر';
      case Prayer.maghrib:
        return 'المغرب';
      case Prayer.isha:
        return 'العشاء';
    }
  }

  bool get hasAdhan => this != Prayer.sunrise;
}

/// طريقة الحساب الفلكي
class CalcMethod {
  final String id;
  final String name;
  final String note;
  final double fajrAngle;
  final double ishaAngle;

  /// لو موجودة: العشاء = المغرب + عدد الدقائق (أم القرى)
  final int? ishaMinutes;

  const CalcMethod({
    required this.id,
    required this.name,
    required this.note,
    required this.fajrAngle,
    required this.ishaAngle,
    this.ishaMinutes,
  });
}

const List<CalcMethod> kCalcMethods = [
  CalcMethod(
    id: 'egypt',
    name: 'الهيئة المصرية العامة للمساحة',
    note: 'الافتراضي',
    fajrAngle: 19.5,
    ishaAngle: 17.5,
  ),
  CalcMethod(
    id: 'ummAlQura',
    name: 'أم القرى — مكة المكرمة',
    note: 'العشاء بعد المغرب ٩٠ دقيقة',
    fajrAngle: 18.5,
    ishaAngle: 0,
    ishaMinutes: 90,
  ),
  CalcMethod(
    id: 'mwl',
    name: 'رابطة العالم الإسلامي',
    note: '١٨° / ١٧°',
    fajrAngle: 18,
    ishaAngle: 17,
  ),
  CalcMethod(
    id: 'isna',
    name: 'الجمعية الإسلامية لأمريكا الشمالية',
    note: '١٥° / ١٥°',
    fajrAngle: 15,
    ishaAngle: 15,
  ),
];

CalcMethod methodById(String id) =>
    kCalcMethods.firstWhere((m) => m.id == id, orElse: () => kCalcMethods.first);

class PrayerTimes {
  final DateTime date;
  final Map<Prayer, DateTime> times;
  const PrayerTimes(this.date, this.times);

  DateTime at(Prayer p) => times[p]!;

  List<Prayer> get order => const [
        Prayer.fajr,
        Prayer.sunrise,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ];
}

/// حساب فلكي كامل على الجهاز — بدون أي اتصال بالإنترنت.
class PrayerCalculator {
  static double _dtr(double d) => d * math.pi / 180.0;
  static double _rtd(double r) => r * 180.0 / math.pi;
  static double _sin(double d) => math.sin(_dtr(d));
  static double _cos(double d) => math.cos(_dtr(d));
  static double _tan(double d) => math.tan(_dtr(d));
  static double _arcsin(double x) => _rtd(math.asin(x));
  static double _arccos(double x) => _rtd(math.acos(x));
  static double _arctan2(double y, double x) => _rtd(math.atan2(y, x));
  static double _arctan(double x) => _rtd(math.atan(x));

  static double _fixAngle(double a) {
    a = a - 360.0 * (a / 360.0).floorToDouble();
    return a < 0 ? a + 360.0 : a;
  }

  static double _fixHour(double a) {
    a = a - 24.0 * (a / 24.0).floorToDouble();
    return a < 0 ? a + 24.0 : a;
  }

  static double julian(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floorToDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// ميل الشمس ومعادلة الزمن (بالساعات)
  static (double decl, double eqt) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g));
    final e = 23.439 - 0.00000036 * d;
    final ra = _fixAngle(_arctan2(_cos(e) * _sin(l), _cos(l))) / 15.0;
    final decl = _arcsin(_sin(e) * _sin(l));
    final eqt = q / 15.0 - ra;
    return (decl, eqt);
  }

  /// الزمن الذي تصل فيه الشمس لزاوية معينة قبل/بعد الظهر (بالساعات)
  static double _hourAngle(double angle, double decl, double lat) {
    final num = -_sin(angle) - _sin(decl) * _sin(lat);
    final den = _cos(decl) * _cos(lat);
    final v = num / den;
    if (v.isNaN || v > 1.0 || v < -1.0) return double.nan;
    return _arccos(v) / 15.0;
  }

  static DateTime _toDate(DateTime day, double hours) {
    final h = _fixHour(hours);
    final total = (h * 60.0).round();
    return DateTime(day.year, day.month, day.day).add(Duration(minutes: total));
  }

  /// حساب مواقيت يوم واحد.
  /// [asrFactor] ١ للمذاهب الجمهورية و٢ للحنفي.
  /// [offsets] ضبط يدوي بالدقائق لكل صلاة.
  static PrayerTimes compute({
    required DateTime date,
    required double latitude,
    required double longitude,
    required CalcMethod method,
    int asrFactor = 1,
    Map<Prayer, int> offsets = const {},
    double? tzOffsetHours,
  }) {
    final tzOffset = tzOffsetHours ?? date.timeZoneOffset.inMinutes / 60.0;
    final jd = julian(date.year, date.month, date.day) - longitude / (15.0 * 24.0);
    final (decl, eqt) = _sunPosition(jd + 0.5);

    final dhuhrH = _fixHour(12.0 + tzOffset - longitude / 15.0 - eqt);

    final riseHa = _hourAngle(0.833, decl, latitude);
    final sunsetH = dhuhrH + riseHa;
    final sunriseH = dhuhrH - riseHa;

    // العصر
    final shadow = asrFactor.toDouble();
    final asrAngle =
        -_arctan(1.0 / (shadow + _tan((latitude - decl).abs())));
    final asrHa = _hourAngle(asrAngle, decl, latitude);
    final asrH = dhuhrH + asrHa;

    // الفجر
    final fajrHa = _hourAngle(method.fajrAngle, decl, latitude);
    final fajrH = dhuhrH - fajrHa;

    // العشاء
    double ishaH;
    if (method.ishaMinutes != null) {
      ishaH = sunsetH + method.ishaMinutes! / 60.0;
    } else {
      final ishaHa = _hourAngle(method.ishaAngle, decl, latitude);
      ishaH = dhuhrH + ishaHa;
    }

    // زوايا بديلة لو الشمس لا تصل للزاوية (خطوط عرض عالية)
    final night = _fixHour(sunriseH + 24.0 - sunsetH);
    final safeFajr = fajrH.isNaN ? sunsetH - night * 0.15 : fajrH;
    final safeIsha = ishaH.isNaN ? sunsetH + night * 0.15 : ishaH;

    int off(Prayer p) => offsets[p] ?? 0;

    final times = <Prayer, DateTime>{
      Prayer.fajr: _toDate(date, safeFajr).add(Duration(minutes: off(Prayer.fajr))),
      Prayer.sunrise:
          _toDate(date, sunriseH).add(Duration(minutes: off(Prayer.sunrise))),
      Prayer.dhuhr:
          _toDate(date, dhuhrH + 1.0 / 60.0).add(Duration(minutes: off(Prayer.dhuhr))),
      Prayer.asr: _toDate(date, asrH).add(Duration(minutes: off(Prayer.asr))),
      Prayer.maghrib:
          _toDate(date, sunsetH).add(Duration(minutes: off(Prayer.maghrib))),
      Prayer.isha: _toDate(date, safeIsha).add(Duration(minutes: off(Prayer.isha))),
    };

    return PrayerTimes(date, times);
  }

  /// اتجاه القبلة من الإحداثيات (درجات من الشمال، في اتجاه عقارب الساعة)
  static double qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.4224779;
    const kaabaLng = 39.6252355;
    final dLng = _dtr(kaabaLng - longitude);
    final lat1 = _dtr(latitude);
    final lat2 = _dtr(kaabaLat);
    final y = math.sin(dLng);
    final x = math.cos(lat1) * math.tan(lat2) - math.sin(lat1) * math.cos(dLng);
    final b = _rtd(math.atan2(y, x));
    return (b + 360.0) % 360.0;
  }

  /// المسافة بالكيلومترات إلى مكة
  static double distanceToKaaba(double latitude, double longitude) {
    const kaabaLat = 21.4224779;
    const kaabaLng = 39.6252355;
    const r = 6371.0;
    final dLat = _dtr(kaabaLat - latitude);
    final dLng = _dtr(kaabaLng - longitude);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_dtr(latitude)) *
            math.cos(_dtr(kaabaLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }
}
