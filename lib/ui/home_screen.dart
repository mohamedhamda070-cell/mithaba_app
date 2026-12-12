import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/app_settings.dart';
import '../core/format.dart';
import '../core/prayer_calculator.dart';
import 'adhan_screen.dart';
import 'banner_card.dart';
import 'theme.dart';
import 'widgets.dart';

IconData prayerIcon(Prayer p) {
  switch (p) {
    case Prayer.fajr:
      return Icons.wb_twilight_rounded;
    case Prayer.sunrise:
      return Icons.wb_sunny_outlined;
    case Prayer.dhuhr:
      return Icons.wb_sunny_rounded;
    case Prayer.asr:
      return Icons.cloud_outlined;
    case Prayer.maghrib:
      return Icons.wb_twilight;
    case Prayer.isha:
      return Icons.dark_mode_outlined;
  }
}

class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenSettings;
  const HomeScreen({super.key, required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    final p = Palette.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (!c.ready) {
          return Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2, color: p.gold),
            ),
          );
        }
        return Column(
          children: [
            _Header(p: p, onSettings: onOpenSettings),
            _Hero(p: p),
            _FootLine(p: p),
            _DateRow(p: p),
            const _VerseBanner(),
            const BannerCard(),
            Expanded(child: _PrayerList(p: p)),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final Palette p;
  final VoidCallback onSettings;
  const _Header({required this.p, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          u(context, 16), u(context, 6), u(context, 16), u(context, 2)),
      child: Row(
        children: [
          Container(
            width: u(context, 38),
            height: u(context, 38),
            padding: EdgeInsets.all(u(context, 4)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(u(context, 12)),
              border: Border.all(color: p.lineStrong, width: 1.2),
              gradient: LinearGradient(colors: [
                p.gold.withValues(alpha: 0.12),
                p.gold.withValues(alpha: 0.02),
              ]),
            ),
            child: Image.asset('assets/images/logo_mark.png',
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) =>
                    Icon(Icons.mosque_outlined, size: u(context, 17), color: p.gold)),
          ),
          SizedBox(width: u(context, 9)),
          Text(
            'أذكار الصلاة',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: u(context, 16.5),
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const Spacer(),
          _PillBtn(
            icon: Icons.location_on_outlined,
            label: c.settings.placeName,
            onTap: onSettings,
          ),
          SizedBox(width: u(context, 6)),
          _RoundBtn(
            icon: Icons.light_mode_rounded,
            onTap: () => c.update((s) => s.theme = ThemeChoice.light),
            active: Theme.of(context).brightness == Brightness.light,
          ),
          SizedBox(width: u(context, 4)),
          _RoundBtn(
            icon: Icons.dark_mode_rounded,
            onTap: () => c.update((s) => s.theme = ThemeChoice.dark),
            active: Theme.of(context).brightness == Brightness.dark,
          ),
        ],
      ),
    );
  }
}

class _PillBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PillBtn({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: u(context, 29),
        padding: EdgeInsets.symmetric(horizontal: u(context, 10)),
        decoration: BoxDecoration(
          color: p.chip,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: u(context, 12), color: p.gold),
            SizedBox(width: u(context, 4)),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 11.5),
                fontWeight: FontWeight.w600,
                color: p.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  const _RoundBtn({required this.icon, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: u(context, 29),
        height: u(context, 29),
        decoration: BoxDecoration(
          color: active ? p.gold.withValues(alpha: 0.14) : p.chip,
          shape: BoxShape.circle,
          border: Border.all(color: active ? p.lineStrong : p.line),
        ),
        child: Icon(icon, size: u(context, 14), color: active ? p.gold : p.muted),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final Palette p;
  const _Hero({required this.p});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    final isTomorrow = c.nextTime.day != DateTime.now().day;
    final time = fmtTime(c.nextTime, use24: c.settings.use24h);
    return Container(
      height: u(context, 228),
      margin: EdgeInsets.fromLTRB(
          u(context, 14), u(context, 4), u(context, 14), 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(u(context, 26)),
        border: Border.all(color: p.line),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.hero1, p.hero2],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: HeroArcs(p: p)),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(top: u(context, 78)),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      arText('الصلاة القادمة',
                          size: u(context, 11.5),
                          weight: FontWeight.w600,
                          color: p.muted),
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: u(context, 7)),
                        width: u(context, 3),
                        height: u(context, 3),
                        decoration: BoxDecoration(
                            color: p.gold, shape: BoxShape.circle),
                      ),
                      arText(isTomorrow ? 'غدا' : 'اليوم',
                          size: u(context, 11.5),
                          weight: FontWeight.w600,
                          color: p.muted),
                    ],
                  ),
                  SizedBox(height: u(context, 1)),
                  Text(
                    c.nextPrayer.arName,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 40),
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                      color: p.text,
                    ),
                  ),
                  SizedBox(height: u(context, 8)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: u(context, 34),
                        padding:
                            EdgeInsets.symmetric(horizontal: u(context, 14)),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.lineStrong),
                          gradient: LinearGradient(colors: [
                            p.gold.withValues(alpha: 0.13),
                            p.gold.withValues(alpha: 0.05),
                          ]),
                        ),
                        child: Row(
                          children: [
                            arText('باقي',
                                size: u(context, 10.5),
                                color: p.muted,
                                weight: FontWeight.w600),
                            SizedBox(width: u(context, 7)),
                            Text(
                              fmtCountdown(c.remaining),
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: u(context, 16),
                                fontWeight: FontWeight.w700,
                                color: p.gold2,
                                letterSpacing: 0.6,
                              ),
                            ),
                            SizedBox(width: u(context, 6)),
                            arText(time.split(' ').length > 1 ? time.split(' ').last : '',
                                size: u(context, 10.5),
                                color: p.muted,
                                weight: FontWeight.w600),
                          ],
                        ),
                      ),
                      SizedBox(width: u(context, 8)),
                      Container(
                        height: u(context, 34),
                        padding: EdgeInsets.symmetric(horizontal: u(context, 14)),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.chip,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.line),
                        ),
                        child: Text(
                          time,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 15),
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: u(context, 16),
            bottom: u(context, 20),
            child: arText('الفجر',
                size: u(context, 11),
                weight: FontWeight.w700,
                color: p.gold),
          ),
          Positioned(
            left: u(context, 16),
            bottom: u(context, 20),
            child: arText('العشاء',
                size: u(context, 11),
                weight: FontWeight.w700,
                color: p.gold),
          ),
        ],
      ),
    );
  }
}

class _FootLine extends StatelessWidget {
  final Palette p;
  const _FootLine({required this.p});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    final since = c.currentSince;
    final passed = since == null ? '' : 'مضى ${fmtDurationWords(DateTime.now().difference(since))} على ${c.currentPrayer?.arName ?? ''}';
    return SizedBox(
      height: u(context, 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          arText(passed,
              size: u(context, 10.5),
              color: p.muted2,
              weight: FontWeight.w500),
          Container(
            margin: EdgeInsets.symmetric(horizontal: u(context, 8)),
            width: u(context, 3),
            height: u(context, 3),
            decoration:
                BoxDecoration(color: p.muted2, shape: BoxShape.circle),
          ),
          arText(c.hijri.formatted,
              size: u(context, 10.5),
              color: p.muted2,
              weight: FontWeight.w500),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  final Palette p;
  const _DateRow({required this.p});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    final now = DateTime.now();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
      child: Row(
        children: [
          Container(
            height: u(context, 30),
            padding: EdgeInsets.symmetric(horizontal: u(context, 12)),
            decoration: BoxDecoration(
              color: p.chip,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Container(
                  width: u(context, 5),
                  height: u(context, 5),
                  decoration:
                      BoxDecoration(color: p.gold, shape: BoxShape.circle),
                ),
                SizedBox(width: u(context, 7)),
                arText('${weekdayAr(now)} ${fmtTime(now, use24: c.settings.use24h)}',
                    size: u(context, 11),
                    color: p.muted,
                    weight: FontWeight.w600),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Icon(Icons.chevron_right, size: u(context, 20), color: p.muted2),
              SizedBox(width: u(context, 6)),
              Column(
                children: [
                  arText('اليوم',
                      size: u(context, 13),
                      weight: FontWeight.w700,
                      color: p.text),
                  arText('${weekdayAr(now)}، ${gregorianAr(now)}',
                      size: u(context, 9.5),
                      color: p.muted,
                      weight: FontWeight.w500),
                ],
              ),
              SizedBox(width: u(context, 6)),
              Icon(Icons.chevron_left, size: u(context, 20), color: p.muted2),
            ],
          ),
        ],
      ),
    );
  }
}

class _VerseBanner extends StatelessWidget {
  const _VerseBanner();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final isFriday = DateTime.now().weekday == DateTime.friday;
    final txt = isFriday
        ? 'سورة الكهف · نور ما بين الجمعتين'
        : 'ألا بذكر الله تطمئن القلوب';
    return Container(
      height: u(context, 46),
      margin: EdgeInsets.fromLTRB(
          u(context, 14), u(context, 6), u(context, 14), u(context, 4)),
      padding: EdgeInsets.symmetric(horizontal: u(context, 14)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(u(context, 14)),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Icon(Icons.chevron_left, size: u(context, 16), color: p.muted2),
          const Spacer(),
          Container(
            width: u(context, 5),
            height: u(context, 5),
            decoration: BoxDecoration(color: p.gold, shape: BoxShape.circle),
          ),
          SizedBox(width: u(context, 7)),
          arText(txt,
              size: u(context, 12.5),
              weight: FontWeight.w600,
              color: p.text),
        ],
      ),
    );
  }
}

class _PrayerList extends StatelessWidget {
  final Palette p;
  const _PrayerList({required this.p});

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    final times = c.today!;
    final isFriday = DateTime.now().weekday == DateTime.friday;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          u(context, 14), u(context, 4), u(context, 14), 0),
      child: Column(
        children: times.order.map((pr) {
          final isNow = c.currentPrayer == pr;
          final name = pr == Prayer.dhuhr && isFriday ? 'الجمعة' : pr.arName;
          return Expanded(
            child: _PrayerRow(
              p: p,
              prayer: pr,
              name: name,
              time: fmtTime(times.at(pr), use24: c.settings.use24h),
              iqama: pr.hasAdhan
                  ? 'الإقامة ${fmtTime(times.at(pr).add(Duration(minutes: c.settings.iqamaOffsetFor(pr))), use24: c.settings.use24h)}'
                  : '',
              isNow: isNow,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  final Palette p;
  final Prayer prayer;
  final String name;
  final String time;
  final String iqama;
  final bool isNow;

  const _PrayerRow({
    required this.p,
    required this.prayer,
    required this.name,
    required this.time,
    required this.iqama,
    required this.isNow,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AdhanScreen(prayer: prayer)),
      ),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: u(context, 1.5)),
        padding: EdgeInsets.symmetric(horizontal: u(context, 12)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(u(context, 16)),
          border: Border.all(
              color: isNow ? p.lineStrong : Colors.transparent),
          gradient: isNow
              ? LinearGradient(colors: [
                  p.gold.withValues(alpha: 0.10),
                  p.gold.withValues(alpha: 0.02),
                ])
              : null,
        ),
        child: Row(
          children: [
            IconCircle(
              icon: prayerIcon(prayer),
              size: 26,
              color: isNow ? p.gold : p.muted,
              bg: isNow ? p.gold.withValues(alpha: 0.12) : p.bgSoft,
              border: isNow ? p.lineStrong : p.line,
            ),
            SizedBox(width: u(context, 11)),
            Text(
              name,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, isNow ? 16 : 15),
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
            ),
            const Spacer(),
            if (isNow)
              Container(
                height: u(context, 20),
                padding: EdgeInsets.symmetric(horizontal: u(context, 8)),
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.gold.withValues(alpha: 0.22)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: u(context, 4),
                      height: u(context, 4),
                      decoration: BoxDecoration(
                          color: p.gold2, shape: BoxShape.circle),
                    ),
                    SizedBox(width: u(context, 5)),
                    arText('الوقت الحالي',
                        size: u(context, 9),
                        weight: FontWeight.w700,
                        color: p.gold2),
                  ],
                ),
              ),
            SizedBox(width: u(context, 8)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 17),
                    fontWeight: FontWeight.w700,
                    color: p.text,
                    letterSpacing: 0.4,
                  ),
                ),
                if (iqama.isNotEmpty)
                  arText(iqama,
                      size: u(context, 9.5),
                      color: p.muted2,
                      weight: FontWeight.w500),
              ],
            ),
            SizedBox(width: u(context, 10)),
            IconCircle(
              icon: Icons.volume_up_outlined,
              size: 27,
              color: isNow ? p.gold : p.muted,
              bg: isNow ? p.gold.withValues(alpha: 0.10) : p.chip,
              border: isNow ? p.lineStrong : p.line,
            ),
          ],
        ),
      ),
    );
  }
}
