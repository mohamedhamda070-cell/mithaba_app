import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// أدوات المنطقة الزمنية.
/// كل مواقيت التطبيق بتتحسب بساعة المدينة المختارة (افتراضيًا Africa/Cairo)
/// عشان المواقيت تفضل صح مهما كان توقيت الجهاز.
class TzUtil {
  static bool _inited = false;

  static void init() {
    if (_inited) return;
    tzdata.initializeTimeZones();
    _inited = true;
  }

  static tz.Location location(String name) {
    init();
    try {
      return tz.getLocation(name);
    } catch (_) {
      return tz.getLocation('Africa/Cairo');
    }
  }

  /// إزاحة المنطقة بالساعات في يوم معيّن (بتحسب التوقيت الصيفي تلقائيًا)
  static double offsetHours(String name, DateTime day) {
    final loc = location(name);
    final d = tz.TZDateTime(loc, day.year, day.month, day.day, 12);
    return d.timeZoneOffset.inMinutes / 60.0;
  }

  /// الوقت الحالي بساعة المدينة (DateTime عادي بساعة المدينة المحلية)
  static DateTime nowWall(String name) {
    final loc = location(name);
    final n = tz.TZDateTime.now(loc);
    return DateTime(n.year, n.month, n.day, n.hour, n.minute, n.second);
  }
}
