import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../data/athkar.dart';
import 'tasbih_screen.dart';
import 'theme.dart';

class AthkarScreen extends StatefulWidget {
  const AthkarScreen({super.key});

  @override
  State<AthkarScreen> createState() => _AthkarScreenState();
}

class _AthkarScreenState extends State<AthkarScreen> {
  int _section = 0;
  final Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final m = <String, int>{};
    for (final s in athkarSections) {
      for (var i = 0; i < s.items.length; i++) {
        final k = 'athkar_${s.id}_$i';
        m[k] = p.getInt(k) ?? 0;
      }
    }
    if (!mounted) return;
    setState(() => _counts.addAll(m));
  }

  Future<void> _bump(String key, int max) async {
    final cur = _counts[key] ?? 0;
    final next = cur >= max ? 0 : cur + 1;
    setState(() => _counts[key] = next);
    if (next == max) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    final p = await SharedPreferences.getInstance();
    await p.setInt(key, next);
  }

  void _openTasbih() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TasbihScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final s = athkarSections[_section];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), u(context, 6), u(context, 16), 0),
          child: Row(
            children: [
              Text('الأذكار',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 17),
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              SizedBox(width: u(context, 8)),
              Text(s.note,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 10.5),
                      color: p.muted)),
              const Spacer(),
              GestureDetector(
                onTap: _openTasbih,
                child: Container(
                  height: u(context, 30),
                  padding: EdgeInsets.symmetric(horizontal: u(context, 11)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(colors: [p.teal2, p.teal]),
                  ),
                  child: Row(children: [
                    Icon(Icons.blur_circular_rounded,
                        size: u(context, 14), color: p.tealInk),
                    SizedBox(width: u(context, 5)),
                    Text('المسبحة',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 11.5),
                            fontWeight: FontWeight.w800,
                            color: p.tealInk)),
                  ]),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: u(context, 9)),
        SizedBox(
          height: u(context, 32),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
            itemCount: athkarSections.length,
            separatorBuilder: (_, __) => SizedBox(width: u(context, 7)),
            itemBuilder: (context, i) {
              final on = i == _section;
              return GestureDetector(
                onTap: () => setState(() => _section = i),
                child: Container(
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: u(context, 12)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: on ? p.gold.withValues(alpha: 0.16) : p.chip,
                    border: Border.all(
                        color: on ? p.gold.withValues(alpha: 0.6) : p.line),
                  ),
                  child: Text(
                    athkarSections[i].title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 11.5),
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? p.gold : p.muted,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: u(context, 8)),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
                u(context, 16), 0, u(context, 16), u(context, 16)),
            itemCount: s.items.length,
            separatorBuilder: (_, __) => SizedBox(height: u(context, 9)),
            itemBuilder: (context, i) {
              final d = s.items[i];
              final key = 'athkar_${s.id}_$i';
              return _DhikrCard(
                text: d.text,
                source: d.source,
                count: d.count,
                done: _counts[key] ?? 0,
                onTap: () => _bump(key, d.count),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DhikrCard extends StatelessWidget {
  final String text;
  final String? source;
  final int count;
  final int done;
  final VoidCallback onTap;

  const _DhikrCard({
    required this.text,
    required this.source,
    required this.count,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final finished = done >= count;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.all(u(context, 12)),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(u(context, 14)),
          border: Border.all(
              color: finished ? p.gold.withValues(alpha: 0.55) : p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: u(context, 16),
                height: 1.85,
                color: p.text,
              ),
            ),
            SizedBox(height: u(context, 8)),
            Row(
              children: [
                if (source != null)
                  Expanded(
                    child: Text(
                      source!,
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 9.5),
                          color: p.muted2),
                    ),
                  )
                else
                  const Spacer(),
                Container(
                  height: u(context, 26),
                  padding: EdgeInsets.symmetric(horizontal: u(context, 10)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: finished
                        ? p.gold.withValues(alpha: 0.18)
                        : p.chip,
                    border: Border.all(
                        color: finished
                            ? p.gold.withValues(alpha: 0.5)
                            : p.line),
                  ),
                  child: Row(children: [
                    Icon(
                        finished
                            ? Icons.check_rounded
                            : Icons.touch_app_outlined,
                        size: u(context, 13),
                        color: finished ? p.gold : p.muted),
                    SizedBox(width: u(context, 5)),
                    Text(
                      finished
                          ? 'تم'
                          : '${arNum(done)} / ${arNum(count)}',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 11),
                        fontWeight: FontWeight.w800,
                        color: finished ? p.gold : p.muted,
                      ),
                    ),
                  ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
