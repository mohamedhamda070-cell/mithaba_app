import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_controller.dart';
import '../core/app_settings.dart';
import '../core/format.dart';
import '../core/prayer_calculator.dart';
import 'adhan_screen.dart';
import 'placeholder_screen.dart';
import 'theme.dart';
import 'widgets.dart';

const _channel = MethodChannel('mithaba/system');

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final c = AppController.instance;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final s = c.settings;
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      u(context, 14), u(context, 6), u(context, 14), u(context, 8)),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: IconCircle(
                            icon: Icons.close, size: 30, color: p.muted),
                      ),
                      const Spacer(),
                      Text('الإعدادات والأذان',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 19),
                              fontWeight: FontWeight.w800,
                              color: p.text)),
                      const Spacer(),
                      SizedBox(width: u(context, 30)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(horizontal: u(context, 14)),
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const AdhanScreen(prayer: Prayer.fajr)),
                        ),
                        child: Container(
                          height: u(context, 44),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(u(context, 13)),
                            gradient: LinearGradient(colors: [p.gold2, p.gold]),
                          ),
                          child: Text('معاينة شاشة الأذان الكاملة الآن',
                              style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: u(context, 13),
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1A1408))),
                        ),
                      ),
                      SizedBox(height: u(context, 9)),
                      _Row(
                        title: 'الحساب الفلكي',
                        sub: s.method.name,
                        icon: Icons.calculate_outlined,
                        onTap: () async {
                          final m = await _pick<CalcMethod>(
                            context,
                            'طريقة الحساب',
                            kCalcMethods,
                            (m) => m.name,
                            s.method,
                          );
                          if (m != null) c.update((x) => x.methodId = m.id);
                        },
                      ),
                      _Row(
                        title: 'المذهب في وقت العصر',
                        sub: s.asrFactor == 1 ? 'الجمهور (شافعي/مالكي/حنبلي)' : 'الحنفي',
                        icon: Icons.access_time,
                        onTap: () async {
                          final v = await _pick<int>(
                            context,
                            'مذهب العصر',
                            [1, 2],
                            (v) => v == 1 ? 'الجمهور' : 'الحنفي',
                            s.asrFactor,
                          );
                          if (v != null) c.update((x) => x.asrFactor = v);
                        },
                      ),
                      _Row(
                        title: 'الموقع',
                        sub: s.useGps ? '${s.placeName} · GPS' : s.city.name,
                        icon: Icons.my_location,
                        onTap: () => _locationSheet(context, c),
                      ),
                      _Row(
                        title: 'التنبيه قبل الإقامة',
                        sub: s.preIqamaAlert
                            ? 'قبل ${arNum(s.preIqamaMinutes)} دقيقة من الإقامة'
                            : 'متوقف',
                        icon: Icons.notifications_active_outlined,
                        badge: s.preIqamaAlert ? 'مفعل' : 'مقفول',
                        badgeOn: s.preIqamaAlert,
                        onTap: () async {
                          final v = await _pick<int>(
                            context,
                            'التنبيه قبل الإقامة',
                            [0, 5, 10, 15],
                            (v) => v == 0 ? 'متوقف' : 'قبل ${arNum(v)} دقيقة',
                            s.preIqamaAlert ? s.preIqamaMinutes : 0,
                          );
                          if (v != null) {
                            c.update((x) {
                              x.preIqamaAlert = v > 0;
                              if (v > 0) x.preIqamaMinutes = v;
                            });
                          }
                        },
                      ),
                      _Row(
                        title: 'دقائق الإقامة بعد كل أذان',
                        sub: _iqamaSummary(s),
                        icon: Icons.timer_outlined,
                        onTap: () => _iqamaSheet(context, c),
                      ),
                      _Row(
                        title: 'كتم الأذان بقلب الهاتف',
                        sub: 'اقلب الهاتف على وجهه فيسكت الأذان',
                        icon: Icons.screen_rotation_outlined,
                        badge: s.flipToSilence ? 'مفعل' : 'مقفول',
                        badgeOn: s.flipToSilence,
                        onTap: () =>
                            c.update((x) => x.flipToSilence = !x.flipToSilence),
                      ),
                      _Row(
                        title: 'ظهور تدريجي لشاشة الأذان',
                        sub: 'fade-in بدل الظهور المفاجئ',
                        icon: Icons.gradient_outlined,
                        badge: s.fadeIn ? 'مفعل' : 'مقفول',
                        badgeOn: s.fadeIn,
                        onTap: () => c.update((x) => x.fadeIn = !x.fadeIn),
                      ),
                      _Row(
                        title: 'المظهر',
                        sub: switch (s.theme) {
                          ThemeChoice.auto => 'تلقائي حسب النظام',
                          ThemeChoice.dark => 'داكن',
                          ThemeChoice.light => 'فاتح',
                        },
                        icon: Icons.palette_outlined,
                        onTap: () async {
                          final v = await _pick<ThemeChoice>(
                            context,
                            'المظهر',
                            ThemeChoice.values,
                            (v) => switch (v) {
                              ThemeChoice.auto => 'تلقائي',
                              ThemeChoice.dark => 'داكن',
                              ThemeChoice.light => 'فاتح',
                            },
                            s.theme,
                          );
                          if (v != null) c.update((x) => x.theme = v);
                        },
                      ),
                      _Row(
                        title: 'نظام ٢٤ ساعة',
                        sub: s.use24h ? '٢٤ ساعة' : '١٢ ساعة (ص/م)',
                        icon: Icons.schedule_outlined,
                        badge: s.use24h ? 'مفعل' : 'مقفول',
                        badgeOn: s.use24h,
                        onTap: () => c.update((x) => x.use24h = !x.use24h),
                      ),
                      _Row(
                        title: 'التاريخ الهجري',
                        sub: 'تعديل ${arNum(s.hijriOffset)} يوم · ${c.hijri.formatted}',
                        icon: Icons.calendar_month_outlined,
                        onTap: () async {
                          final v = await _pick<int>(
                            context,
                            'تعديل التاريخ الهجري',
                            [-2, -1, 0, 1, 2],
                            (v) => v == 0
                                ? 'بدون تعديل'
                                : '${v > 0 ? '+' : ''}${arNum(v)} يوم',
                            s.hijriOffset,
                          );
                          if (v != null) c.update((x) => x.hijriOffset = v);
                        },
                      ),
                      _Row(
                        title: 'موثوقية الأذان (HyperOS / MIUI)',
                        sub: 'اسمح بالتشغيل في الخلفية حتى لا يتأخر الأذان',
                        icon: Icons.battery_saver_outlined,
                        badge: 'اضبط',
                        badgeGold: true,
                        onTap: () => _reliabilitySheet(context),
                      ),
                      _Row(
                        title: 'جروب المحتوى الديني',
                        sub: 'دخول بالاسم فقط · نشر نصوص وصور · إدارة من لوحة التحكم',
                        icon: Icons.forum_outlined,
                        badge: 'قريباً',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ComingSoonScreen(
                              title: 'جروب المحتوى الديني',
                              note: 'هيتفتح قريب: دخول بالاسم بس من غير تسجيل، وأي حد ينشر نص أو صورة، وصاحب التطبيق يقدر يحذف الرسائل ويمنع عضو ويثبّت رسالة من لوحة التحكم.',
                              icon: Icons.forum_outlined,
                            ),
                          ),
                        ),
                      ),
                      _Row(
                        title: 'لوحة تحكم النصوص',
                        sub: 'نصوص الأذكار والإشعارات · مكان محجوز',
                        icon: Icons.dashboard_customize_outlined,
                        badge: 'قريباً',
                        onTap: () => _info(context, 'لوحة تحكم النصوص',
                            'مكان محجوز للمرحلة القادمة: تعديل نصوص الأذكار ورسائل الإشعارات من داخل التطبيق.'),
                      ),
                      _Row(
                        title: 'حول التطبيق',
                        sub: 'من صنع التطبيق · وبدون إعلانات',
                        icon: Icons.info_outline_rounded,
                        onTap: () => _info(
                          context,
                          'حول التطبيق',
                          'تم تصميم واجهة التطبيق من أفكار محمد التلو لكي يبقى التطبيق الأفضل وبدون إعلانات نهائيًا ولا يوجد أي رابح من التطبيق ونشكركم جميعًا على دعمكم لنا وأي استفسار يمكنكم الاتصال بنا من خلال مركز الدعم والصيانة',
                        ),
                      ),
                      _Row(
                        title: 'الأذكار والمصحف',
                        sub: 'المرحلتان ٢ و٣ · مكان محجوز في التنقل',
                        icon: Icons.auto_stories_outlined,
                        badge: 'لاحقاً',
                        onTap: () => _info(context, 'الأذكار والمصحف',
                            'هيتم إضافتهم في المرحلتين القادمتين، وأماكنهم محفوظة في شريط التنقل.'),
                      ),
                      SizedBox(height: u(context, 14)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _iqamaSummary(AppSettings s) {
    final parts = <String>[];
    for (final p in Prayer.values) {
      if (!p.hasAdhan) continue;
      parts.add('${p.arName} ${arNum(s.iqamaOffsetFor(p))}');
    }
    return '${parts.join(' · ')} دقيقة';
  }
}

class _Row extends StatelessWidget {
  final String title;
  final String sub;
  final IconData icon;
  final String? badge;
  final bool badgeOn;
  final bool badgeGold;
  final VoidCallback onTap;

  const _Row({
    required this.title,
    required this.sub,
    required this.icon,
    required this.onTap,
    this.badge,
    this.badgeOn = false,
    this.badgeGold = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: u(context, 7)),
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 13), vertical: u(context, 11)),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(u(context, 14)),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: u(context, 16), color: p.muted),
            SizedBox(width: u(context, 10)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 13),
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                  SizedBox(height: u(context, 2)),
                  arText(sub,
                      size: u(context, 10),
                      color: p.muted,
                      weight: FontWeight.w500,
                      maxLines: 1),
                ],
              ),
            ),
            if (badge != null) ...[
              Container(
                height: u(context, 24),
                padding: EdgeInsets.symmetric(horizontal: u(context, 9)),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeGold
                      ? p.gold.withValues(alpha: 0.14)
                      : badgeOn
                          ? p.teal.withValues(alpha: 0.16)
                          : p.chip,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: badgeGold
                        ? p.gold.withValues(alpha: 0.26)
                        : badgeOn
                            ? p.teal.withValues(alpha: 0.28)
                            : p.line,
                  ),
                ),
                child: arText(badge!,
                    size: u(context, 9),
                    weight: FontWeight.w700,
                    color: badgeGold
                        ? p.gold
                        : badgeOn
                            ? p.teal2
                            : p.muted,
                    align: TextAlign.center),
              ),
              SizedBox(width: u(context, 8)),
            ],
            Icon(Icons.expand_more, size: u(context, 16), color: p.muted2),
          ],
        ),
      ),
    );
  }
}

Future<T?> _pick<T>(
  BuildContext context,
  String title,
  List<T> values,
  String Function(T) label,
  T current,
) {
  final p = Palette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: p.bgSoft,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 22))),
    ),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: u(context, 10)),
          Text(title,
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: u(context, 16),
                  fontWeight: FontWeight.w800,
                  color: p.text)),
          SizedBox(height: u(context, 8)),
          ...values.map((v) => ListTile(
                title: Text(label(v),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 13),
                        fontWeight: FontWeight.w600,
                        color: v == current ? p.teal2 : p.text)),
                trailing: v == current
                    ? Icon(Icons.check, size: u(context, 16), color: p.teal2)
                    : null,
                onTap: () => Navigator.of(context).pop(v),
              )),
          SizedBox(height: u(context, 10)),
        ],
      ),
    ),
  );
}

void _info(BuildContext context, String title, String body) {
  final p = Palette.of(context);
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: p.card,
      title: Text(title,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: u(context, 16),
              fontWeight: FontWeight.w800,
              color: p.text)),
      content: Text(body,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: u(context, 12),
              height: 1.7,
              color: p.muted)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('تم',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  color: p.teal2)),
        ),
      ],
    ),
  );
}

void _locationSheet(BuildContext context, AppController c) {
  final p = Palette.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: p.bgSoft,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 22))),
    ),
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            SizedBox(height: u(context, 12)),
            Text('الموقع',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 16),
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            SizedBox(height: u(context, 8)),
            ListTile(
              leading: Icon(Icons.gps_fixed, color: p.teal2, size: u(context, 18)),
              title: Text('استخدام موقعي الحالي (GPS)',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 13),
                      fontWeight: FontWeight.w700,
                      color: p.text)),
              subtitle: arText('دقة أعلى لمواقيت القبلة',
                  size: u(context, 10), color: p.muted),
              onTap: () {
                Navigator.of(context).pop();
                c.refreshLocation();
              },
            ),
            Divider(color: p.line),
            Expanded(
              child: ListView(
                children: kCities
                    .map((city) => ListTile(
                          title: Text(city.name,
                              style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: u(context, 13),
                                  color: p.text)),
                          trailing: (!c.settings.useGps &&
                                  c.settings.city.name == city.name)
                              ? Icon(Icons.check,
                                  size: u(context, 16), color: p.teal2)
                              : null,
                          onTap: () {
                            Navigator.of(context).pop();
                            c.update((s) {
                              s.useGps = false;
                              s.city = city;
                            });
                          },
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void _iqamaSheet(BuildContext context, AppController c) {
  final p = Palette.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: p.bgSoft,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 22))),
    ),
    builder: (context) => SafeArea(
      child: StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: u(context, 12)),
            Text('دقائق الإقامة بعد الأذان',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 16),
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            SizedBox(height: u(context, 6)),
            ...Prayer.values.where((x) => x.hasAdhan).map((pr) {
              final v = c.settings.iqamaOffsetFor(pr);
              return ListTile(
                title: Text(pr.arName,
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 13),
                        color: p.text)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.remove_circle_outline,
                          color: p.muted, size: u(context, 20)),
                      onPressed: () {
                        c.update((s) => s.iqamaOffsets = {
                              ...s.iqamaOffsets,
                              pr: (v - 1).clamp(0, 60),
                            });
                        setSheetState(() {});
                      },
                    ),
                    arText(arNum(v), size: u(context, 14), color: p.text),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline,
                          color: p.teal2, size: u(context, 20)),
                      onPressed: () {
                        c.update((s) => s.iqamaOffsets = {
                              ...s.iqamaOffsets,
                              pr: (v + 1).clamp(0, 60),
                            });
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: u(context, 10)),
          ],
        ),
      ),
    ),
  );
}

void _reliabilitySheet(BuildContext context) {
  final p = Palette.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: p.bgSoft,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(u(context, 22))),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.all(u(context, 16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('موثوقية الأذان على HyperOS / MIUI',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 16),
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            SizedBox(height: u(context, 8)),
            arText(
                'شاومي بتوقف التطبيقات في الخلفية، فالأذان ممكن يتأخر. افتح الإعدادات دي مرة واحدة وخلاص:',
                size: u(context, 11),
                color: p.muted,
                weight: FontWeight.w500,
                align: TextAlign.center,
                height: 1.7),
            SizedBox(height: u(context, 14)),
            _actionBtn(context, p, '١. إلغاء توفير البطارية', () {
              _channel.invokeMethod('openBatteryOptimization');
            }),
            SizedBox(height: u(context, 8)),
            _actionBtn(context, p, '٢. التشغيل التلقائي', () {
              _channel.invokeMethod('openAutoStart');
            }),
            SizedBox(height: u(context, 8)),
            _actionBtn(context, p, '٣. إذن المنبهات الدقيقة', () {
              _channel.invokeMethod('openExactAlarmSettings');
            }),
            SizedBox(height: u(context, 8)),
            _actionBtn(context, p, '٤. إعدادات التطبيق', () {
              _channel.invokeMethod('appInfo');
            }),
            SizedBox(height: u(context, 12)),
          ],
        ),
      ),
    ),
  );
}

Widget _actionBtn(BuildContext context, Palette p, String label, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      height: u(context, 44),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(u(context, 13)),
        border: Border.all(color: p.line),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: u(context, 13),
              fontWeight: FontWeight.w700,
              color: p.text)),
    ),
  );
}
