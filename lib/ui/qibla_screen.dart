import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../core/app_controller.dart';
import '../core/format.dart';
import 'theme.dart';
import 'widgets.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _sub;
  double? _heading;

  @override
  void initState() {
    super.initState();
    _sub = FlutterCompass.events?.listen((e) {
      if (e.heading != null && mounted) {
        setState(() => _heading = e.heading);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final c = AppController.instance;
    final qibla = c.qiblaBearing;
    final heading = _heading ?? 0;
    final delta = ((qibla - heading) % 360 + 540) % 360 - 180;
    final aligned = delta.abs() < 6;
    final dirName = _compassName(qibla);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 20), u(context, 8), u(context, 20), 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('اتجاه القبلة',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 25),
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                    SizedBox(height: u(context, 4)),
                    arText(
                        '${c.settings.placeName} · ${arNum(qibla.round())}° $dirName',
                        size: u(context, 11),
                        color: p.muted,
                        weight: FontWeight.w500),
                    SizedBox(height: u(context, 7)),
                    Container(
                      height: u(context, 24),
                      padding: EdgeInsets.symmetric(horizontal: u(context, 9)),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.teal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(u(context, 8)),
                        border: Border.all(
                            color: p.teal.withValues(alpha: 0.3)),
                      ),
                      child: arText('${arNum(c.kaabaDistance.round())} كم إلى الكعبة',
                          size: u(context, 10),
                          weight: FontWeight.w700,
                          color: p.teal2),
                    ),
                  ],
                ),
              ),
              Container(
                width: u(context, 44),
                height: u(context, 44),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(u(context, 14)),
                  border: Border.all(color: p.lineStrong),
                ),
                child: arText('${arNum(heading.round())}°',
                    size: u(context, 12),
                    weight: FontWeight.w800,
                    color: p.gold,
                    align: TextAlign.center),
              ),
            ],
          ),
        ),
        SizedBox(height: u(context, 10)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check,
                size: u(context, 14),
                color: aligned ? p.teal2 : p.muted2),
            SizedBox(width: u(context, 5)),
            arText(aligned ? 'متجه نحو القبلة' : 'دوّر الهاتف حتى يشير السهم للكعبة',
                size: u(context, 13),
                weight: FontWeight.w700,
                color: aligned ? p.teal2 : p.muted,
                align: TextAlign.center),
          ],
        ),
        Expanded(
          child: Center(
            child: CustomPaint(
              size: Size.square(u(context, 330)),
              painter: _CompassPainter(
                p: p,
                heading: heading,
                qibla: qibla,
              ),
            ),
          ),
        ),
        Container(
          margin: EdgeInsets.symmetric(horizontal: u(context, 18)),
          padding: EdgeInsets.symmetric(
              horizontal: u(context, 14), vertical: u(context, 12)),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(u(context, 14)),
            border: Border.all(color: p.line),
          ),
          child: arText(
              'حساب كروي مباشر نحو الكعبة المشرفة أوفلاين · حرّك الهاتف بشكل رقم ٨ إذا لم تعاير البوصلة.',
              size: u(context, 11),
              color: p.muted,
              weight: FontWeight.w500,
              align: TextAlign.center,
              height: 1.8),
        ),
        SizedBox(height: u(context, 10)),
      ],
    );
  }

  static String _compassName(double b) {
    if (b >= 337.5 || b < 22.5) return 'شمال';
    if (b < 67.5) return 'شمال شرق';
    if (b < 112.5) return 'شرق';
    if (b < 157.5) return 'جنوب شرق';
    if (b < 202.5) return 'جنوب';
    if (b < 247.5) return 'جنوب غرب';
    if (b < 292.5) return 'غرب';
    return 'شمال غرب';
  }
}

class _CompassPainter extends CustomPainter {
  final Palette p;
  final double heading;
  final double qibla;

  _CompassPainter({required this.p, required this.heading, required this.qibla});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 - 2;

    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = p.gold.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.93,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = p.gold.withValues(alpha: 0.12),
    );

    for (var a = 0; a < 360; a += 5) {
      final major = a % 30 == 0;
      final rad = (a - heading) * math.pi / 180;
      final r1 = r * (major ? 0.92 : 0.955);
      final r2 = r * 0.985;
      final off = Paint()
        ..strokeWidth = major ? 1.6 : 1
        ..color = p.gold.withValues(alpha: major ? 0.55 : 0.22);
      canvas.drawLine(
        Offset(cx + r1 * math.sin(rad), cy - r1 * math.cos(rad)),
        Offset(cx + r2 * math.sin(rad), cy - r2 * math.cos(rad)),
        off,
      );
    }

    const dirs = [('شمال', 0.0), ('شرق', 90.0), ('جنوب', 180.0), ('غرب', 270.0)];
    for (final d in dirs) {
      final rad = (d.$2 - heading) * math.pi / 180;
      final rr = r * 0.68;
      final tp = TextPainter(
        text: TextSpan(
          text: d.$1,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: r * 0.085,
            fontWeight: FontWeight.w700,
            color: d.$1 == 'شمال'
                ? p.gold2
                : p.gold.withValues(alpha: 0.62),
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(
          canvas,
          Offset(cx + rr * math.sin(rad) - tp.width / 2,
              cy - rr * math.cos(rad) - tp.height / 2));
    }

    // سهم القبلة
    final qRad = (qibla - heading) * math.pi / 180;
    final tip = Offset(cx + r * 0.62 * math.sin(qRad),
        cy - r * 0.62 * math.cos(qRad));
    canvas.drawLine(
      Offset(cx, cy),
      tip,
      Paint()
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = p.gold2.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawLine(
      Offset(cx, cy),
      tip,
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = p.gold2,
    );
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx - r * 0.16 * math.sin(qRad), cy + r * 0.16 * math.cos(qRad)),
      Paint()
        ..strokeWidth = 2.4
        ..color = p.gold.withValues(alpha: 0.55),
    );

    // الكعبة عند طرف السهم
    final kBox = Rect.fromCenter(
        center: tip, width: r * 0.15, height: r * 0.15);
    final rr2 = RRect.fromRectAndRadius(kBox, Radius.circular(r * 0.05));
    canvas.drawRRect(
      rr2,
      Paint()
        ..color = p.hero1
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rr2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = p.gold.withValues(alpha: 0.6),
    );
    final kp = Path()
      ..moveTo(tip.dx, tip.dy - r * 0.04)
      ..lineTo(tip.dx + r * 0.04, tip.dy - r * 0.018)
      ..lineTo(tip.dx + r * 0.04, tip.dy + r * 0.035)
      ..lineTo(tip.dx, tip.dy + r * 0.055)
      ..lineTo(tip.dx - r * 0.04, tip.dy + r * 0.035)
      ..lineTo(tip.dx - r * 0.04, tip.dy - r * 0.018)
      ..close();
    canvas.drawPath(kp, Paint()..color = p.gold2);

    canvas.drawCircle(Offset(cx, cy), 6, Paint()..color = p.bg);
    canvas.drawCircle(
      Offset(cx, cy),
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = p.gold2,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) =>
      old.heading != heading || old.qibla != qibla || old.p != p;
}
