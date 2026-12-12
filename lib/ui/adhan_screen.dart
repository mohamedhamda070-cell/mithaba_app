import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:async';

import '../core/app_controller.dart';
import '../core/format.dart';
import '../core/prayer_calculator.dart';
import 'theme.dart';
import 'widgets.dart';

class AdhanScreen extends StatefulWidget {
  final Prayer prayer;
  const AdhanScreen({super.key, required this.prayer});

  @override
  State<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends State<AdhanScreen> with WidgetsBindingObserver {
  StreamSubscription? _accel;
  bool _silenced = false;
  final AudioPlayer _player = AudioPlayer();

  Future<void> _playAdhan() async {
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.play(AssetSource('audio/adhan.mp3'));
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _playAdhan();
    final c = AppController.instance;
    if (c.settings.flipToSilence) {
      _accel = accelerometerEventStream().listen((e) {
        // قلب الهاتف على وجهه: z سالب بقوة
        if (e.z < -7.5 && !_silenced) {
          setState(() => _silenced = true);
          _player.stop();
          Future.delayed(const Duration(milliseconds: 600), _close);
        }
      });
    }
  }

  void _close() {
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  @override
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // قفل الشاشة أو خروج التطبيق: الأذان يقف
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _player.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accel?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final c = AppController.instance;
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: u(context, 4)),
            Row(
              children: [
                SizedBox(width: u(context, 18)),
                GestureDetector(
                  onTap: _close,
                  child: IconCircle(
                      icon: Icons.close, size: 30, color: p.muted, bg: p.chip),
                ),
                const Spacer(),
              ],
            ),
            SizedBox(height: u(context, 2)),
            arText('أذكار الصلاة',
                size: u(context, 13),
                weight: FontWeight.w700,
                color: p.gold,
                align: TextAlign.center),
            SizedBox(height: u(context, 4)),
            Text(
              fmtTime(now, use24: c.settings.use24h),
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 36),
                fontWeight: FontWeight.w800,
                color: p.text,
              ),
            ),
            SizedBox(height: u(context, 3)),
            arText('${c.settings.placeName} · ${c.hijri.formatted}',
                size: u(context, 10.5),
                color: p.muted,
                weight: FontWeight.w500,
                align: TextAlign.center),
            SizedBox(height: u(context, 12)),
            _Tabs(p: p, current: widget.prayer),
            SizedBox(height: u(context, 14)),
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: u(context, 26)),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(u(context, 180))),
                  border: Border.all(color: p.lineStrong),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.75),
                    radius: 1.1,
                    colors: [
                      p.gold.withValues(alpha: 0.12),
                      p.hero1.withValues(alpha: 0.95),
                      p.hero2,
                    ],
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: u(context, 34)),
                      CrescentGlow(size: u(context, 40), p: p),
                      SizedBox(height: u(context, 8)),
                      arText('الله أكبر · حان وقت',
                          size: u(context, 12.5),
                          weight: FontWeight.w600,
                          color: p.gold2,
                          align: TextAlign.center),
                      SizedBox(height: u(context, 2)),
                      Text(
                        widget.prayer.arName,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 47),
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      SizedBox(height: u(context, 14)),
                      _MiniPill(
                        icon: Icons.volume_up_outlined,
                        text: 'بصوت القارئ إسلام صبحي',
                        p: p,
                      ),
                      SizedBox(height: u(context, 8)),
                      _MiniPill(
                        icon: null,
                        text: 'دعاء بعد الأذان',
                        p: p,
                        gold: true,
                      ),
                      SizedBox(height: u(context, 20)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: u(context, 22)),
                        child: Text(
                          '﴿ أَقِمِ الصَّلَاةَ لِدُلُوكِ الشَّمْسِ إِلَىٰ غَسَقِ اللَّيْلِ وَقُرْآنَ الْفَجْرِ ۖ إِنَّ قُرْآنَ الْفَجْرِ كَانَ مَشْهُودًا ﴾',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: u(context, 18.5),
                            height: 1.95,
                            color: const Color(0xFFF4EEDF),
                          ),
                        ),
                      ),
                      SizedBox(height: u(context, 10)),
                      arText('— الإسراء: ٧٨ · مختارة للفجر',
                          size: u(context, 10),
                          color: p.gold.withValues(alpha: 0.8),
                          weight: FontWeight.w600,
                          align: TextAlign.center),
                      SizedBox(height: u(context, 18)),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: u(context, 12)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: u(context, 20)),
              child: GestureDetector(
                onHorizontalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0).abs() > 40) {
                    setState(() => _silenced = true);
                    _close();
                  }
                },
                onTap: _close,
                child: Container(
                  height: u(context, 62),
                  padding: EdgeInsets.symmetric(horizontal: u(context, 10)),
                  decoration: BoxDecoration(
                    color: p.chip,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.lineStrong),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: u(context, 44),
                        height: u(context, 44),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [p.gold2, p.gold]),
                        ),
                        child: Icon(Icons.chevron_left,
                            size: u(context, 22), color: const Color(0xFF1A1408)),
                      ),
                      const Spacer(),
                      arText(_silenced ? 'تم إسكات الأذان' : 'اسحب لإسكات الأذان',
                          size: u(context, 14),
                          weight: FontWeight.w700,
                          color: p.text),
                      SizedBox(width: u(context, 8)),
                      Icon(Icons.keyboard_double_arrow_left,
                          size: u(context, 18), color: p.gold),
                      SizedBox(width: u(context, 12)),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: u(context, 9)),
            arText('أو اقلب الهاتف على وجهه أو اضغط زر الصوت للكتم',
                size: u(context, 10),
                color: p.muted2,
                weight: FontWeight.w500,
                align: TextAlign.center),
            SizedBox(height: u(context, 10)),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final Palette p;
  final Prayer current;
  const _Tabs({required this.p, required this.current});

  @override
  Widget build(BuildContext context) {
    const list = [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];
    final isFriday = DateTime.now().weekday == DateTime.friday;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
      child: Row(
        children: list.map((pr) {
          final on = pr == current;
          final label = pr == Prayer.dhuhr && isFriday ? 'الجمعة' : pr.arName;
          return Expanded(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => AdhanScreen(prayer: pr)),
              ),
              child: Container(
                height: u(context, 32),
                margin: EdgeInsets.symmetric(horizontal: u(context, 3)),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: on ? null : p.chip,
                  border: Border.all(color: on ? Colors.transparent : p.line),
                  gradient: on ? LinearGradient(colors: [p.gold2, p.gold]) : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 11.5),
                    fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                    color: on ? const Color(0xFF1A1408) : p.muted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Palette p;
  final bool gold;
  const _MiniPill({this.icon, required this.text, required this.p, this.gold = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: u(context, 32),
      padding: EdgeInsets.symmetric(horizontal: u(context, 14)),
      decoration: BoxDecoration(
        color: gold ? p.gold.withValues(alpha: 0.08) : p.chip,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
            color: gold ? p.gold.withValues(alpha: 0.2) : p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: u(context, 13), color: p.text),
            SizedBox(width: u(context, 6)),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: u(context, 11.5),
              fontWeight: FontWeight.w600,
              color: gold ? p.gold2 : p.text,
            ),
          ),
        ],
      ),
    );
  }
}
