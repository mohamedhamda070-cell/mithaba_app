import 'package:flutter/material.dart';

import 'theme.dart';
import 'widgets.dart';

class ComingSoonScreen extends StatelessWidget {
  final String title;
  final String note;
  final IconData icon;
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.note,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: u(context, 40)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconCircle(icon: icon, size: 64, color: p.gold, bg: p.chip),
            SizedBox(height: u(context, 18)),
            Text(title,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 20),
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            SizedBox(height: u(context, 8)),
            arText(note,
                size: u(context, 12),
                color: p.muted,
                weight: FontWeight.w500,
                align: TextAlign.center,
                height: 1.8),
          ],
        ),
      ),
    );
  }
}
