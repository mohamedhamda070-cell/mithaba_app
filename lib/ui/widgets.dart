import 'package:flutter/material.dart';

import '../core/format.dart';
import 'theme.dart';

class IconCircle extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  final Color? bg;
  final Color? border;
  const IconCircle({
    super.key,
    required this.icon,
    this.size = 29,
    this.color,
    this.bg,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      width: u(context, size),
      height: u(context, size),
      decoration: BoxDecoration(
        color: bg ?? p.chip,
        shape: BoxShape.circle,
        border: Border.all(color: border ?? p.line),
      ),
      child: Icon(icon, size: u(context, size * 0.5), color: color ?? p.muted),
    );
  }
}

/// قوس المواقيت + الهلال + المحراب
class HeroArcs extends StatelessWidget {
  final Palette p;
  const HeroArcs({super.key, required this.p});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ArcPainter(p), size: Size.infinite);
  }
}

class _ArcPainter extends CustomPainter {
  final Palette p;
  _ArcPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 512.0;
    final sy = size.height / 228.0;
    double x(double v) => v * sx;
    double y(double v) => v * sy;

    final arch = Path()
      ..moveTo(x(46), y(228))
      ..lineTo(x(46), y(130))
      ..cubicTo(x(46), y(18), x(466), y(18), x(466), y(130))
      ..lineTo(x(466), y(228));
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = p.gold.withValues(alpha: 0.12),
    );

    final arc = Path()
      ..moveTo(x(26), y(204))
      ..quadraticBezierTo(x(256), y(-82), x(486), y(204));
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final shader = LinearGradient(
      colors: [
        p.gold.withValues(alpha: 0.15),
        p.gold2,
        p.gold.withValues(alpha: 0.12),
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(rect);
    canvas.drawPath(
      arc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = shader,
    );
    final dot = Paint()..color = p.gold.withValues(alpha: 0.6);
    canvas.drawCircle(Offset(x(26), y(204)), 2.6 * sx, dot);
    canvas.drawCircle(Offset(x(486), y(204)), 2.6 * sx, dot);

    final cx = x(256);
    final cy = y(57);
    final r = 9.8 * sx;
    canvas.drawCircle(
      Offset(cx, cy),
      r * 1.5,
      Paint()
        ..color = p.gold2.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 * sx),
    );
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    final inner = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(cx + r * 0.8, cy - r * 0.9), radius: r * 0.98));
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, inner),
      Paint()..color = p.gold2,
    );

    final star = Paint()..color = p.gold2.withValues(alpha: 0.35);
    const pts = [
      [118.0, 64.0],
      [404.0, 52.0],
      [352.0, 96.0],
      [160.0, 112.0],
      [70.0, 140.0],
      [452.0, 128.0],
    ];
    for (final pt in pts) {
      canvas.drawCircle(Offset(x(pt[0]), y(pt[1])), 1.1 * sx, star);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) => old.p != p;
}

class CrescentGlow extends StatelessWidget {
  final double size;
  final Palette p;
  const CrescentGlow({super.key, required this.size, required this.p});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _CrescentPainter(p));
  }
}

class _CrescentPainter extends CustomPainter {
  final Palette p;
  _CrescentPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = p.gold2.withValues(alpha: 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.45),
    );
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.62));
    final inner = Path()
      ..addOval(Rect.fromCircle(
          center: c + Offset(r * 0.30, -r * 0.34), radius: r * 0.60));
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, inner),
      Paint()..color = p.gold2,
    );
  }

  @override
  bool shouldRepaint(covariant _CrescentPainter old) => old.p != p;
}

class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const BottomNav({super.key, required this.index, required this.onTap});

  static const items = [
    ('المواقيت', Icons.access_time_rounded),
    ('المصحف', Icons.menu_book_outlined),
    ('القبلة', Icons.explore_outlined),
    ('الأذكار', Icons.blur_circular_outlined),
    ('الميديا', Icons.live_tv_rounded),
    ('التحميلات', Icons.download_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      height: u(context, 58),
      margin: EdgeInsets.fromLTRB(
          u(context, 14), u(context, 8), u(context, 14), u(context, 12)),
      padding: EdgeInsets.symmetric(horizontal: u(context, 7)),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(items.length, (i) {
          final on = i == index;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: u(context, 44),
              padding: EdgeInsets.symmetric(horizontal: u(context, on ? 13 : 8)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: on ? LinearGradient(colors: [p.teal2, p.teal]) : null,
              ),
              child: Row(
                children: [
                  Icon(items[i].$2,
                      size: u(context, 15), color: on ? p.tealInk : p.muted),
                  SizedBox(width: u(context, 6)),
                  Text(
                    items[i].$1,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 12),
                      fontWeight: FontWeight.w700,
                      color: on ? p.tealInk : p.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? border;
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(u(context, 16)),
        border: Border.all(color: border ?? p.line),
      ),
      child: child,
    );
  }
}

/// نص عربي بأرقام جاهزة
Text arText(
  String s, {
  double size = 12,
  FontWeight weight = FontWeight.w600,
  Color? color,
  TextAlign align = TextAlign.right,
  double? height,
  int? maxLines,
}) =>
    Text(
      s,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : null,
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      ),
    );

String clockNow(DateTime t, {bool use24 = false}) => fmtTime(t, use24: use24);
