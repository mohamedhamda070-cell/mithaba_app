import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../data/athkar.dart';
import 'theme.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  int _count = 0;
  int _target = 33;
  int _dhikr = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _count = p.getInt('tasbih_count') ?? 0;
      _target = p.getInt('tasbih_target') ?? 33;
      _dhikr = p.getInt('tasbih_dhikr') ?? 0;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('tasbih_count', _count);
    await p.setInt('tasbih_target', _target);
    await p.setInt('tasbih_dhikr', _dhikr);
  }

  void _tap() {
    setState(() => _count++);
    if (_count == _target) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _save();
  }

  void _reset() {
    HapticFeedback.mediumImpact();
    setState(() => _count = 0);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final progress = _target == 0 ? 0.0 : (_count % _target) / _target;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  u(context, 12), u(context, 6), u(context, 16), 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: u(context, 20), color: p.text),
                  ),
                  SizedBox(width: u(context, 10)),
                  Text('المسبحة',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 16),
                          fontWeight: FontWeight.w800,
                          color: p.text)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _reset,
                    child: Container(
                      height: u(context, 28),
                      padding:
                          EdgeInsets.symmetric(horizontal: u(context, 11)),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: p.chip,
                        border: Border.all(color: p.line),
                      ),
                      child: Text('تصفير',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 11),
                              fontWeight: FontWeight.w700,
                              color: p.muted)),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: u(context, 10)),
            SizedBox(
              height: u(context, 30),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
                itemCount: tasbihDhikrs.length,
                separatorBuilder: (_, __) => SizedBox(width: u(context, 6)),
                itemBuilder: (context, i) {
                  final on = i == _dhikr;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _dhikr = i);
                      _save();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      padding:
                          EdgeInsets.symmetric(horizontal: u(context, 11)),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: on ? p.gold.withValues(alpha: 0.16) : p.chip,
                        border: Border.all(
                            color:
                                on ? p.gold.withValues(alpha: 0.6) : p.line),
                      ),
                      child: Text(tasbihDhikrs[i],
                          style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: u(context, 13),
                              color: on ? p.gold : p.muted)),
                    ),
                  );
                },
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _tap,
              child: Container(
                width: u(context, 230),
                height: u(context, 230),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [p.hero1, p.bg]),
                  border: Border.all(
                      color: p.gold.withValues(alpha: 0.45), width: 1.4),
                  boxShadow: [
                    BoxShadow(
                        color: p.gold.withValues(alpha: 0.10),
                        blurRadius: u(context, 26),
                        spreadRadius: 2),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      tasbihDhikrs[_dhikr],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: u(context, 19),
                          color: p.gold2),
                    ),
                    SizedBox(height: u(context, 10)),
                    Text(
                      arNum(_count),
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 46),
                          fontWeight: FontWeight.w900,
                          color: p.text),
                    ),
                    SizedBox(height: u(context, 4)),
                    Text('اضغط للتسبيح',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 10.5),
                            color: p.muted2)),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [33, 100, 1000].map((t) {
                final on = _target == t;
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: u(context, 5)),
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _target = t);
                      _save();
                    },
                    child: Container(
                      height: u(context, 30),
                      padding:
                          EdgeInsets.symmetric(horizontal: u(context, 14)),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: on
                            ? LinearGradient(colors: [p.teal2, p.teal])
                            : null,
                        color: on ? null : p.chip,
                        border: Border.all(color: on ? p.teal : p.line),
                      ),
                      child: Text('هدف ${arNum(t)}',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 11.5),
                              fontWeight: FontWeight.w800,
                              color: on ? p.tealInk : p.muted)),
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: u(context, 10)),
            Text(
              'الدورة الحالية ${arNum(_count % (_target == 0 ? 1 : _target))} من ${arNum(_target)}',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: u(context, 10.5),
                  color: p.muted2),
            ),
            SizedBox(height: u(context, 14)),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: u(context, 4),
                backgroundColor: p.chip,
                valueColor: AlwaysStoppedAnimation<Color>(p.gold),
              ),
            ),
            SizedBox(height: u(context, 18)),
          ],
        ),
      ),
    );
  }
}
