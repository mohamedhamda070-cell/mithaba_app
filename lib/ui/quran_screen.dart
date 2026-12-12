import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import '../data/quran.dart';
import 'theme.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<Surah>? _surahs;
  Surah? _open;
  int? _selected;
  String _query = '';
  int _lastSurah = 0;
  int _lastAyah = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await QuranData.load();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _surahs = list;
      _lastSurah = prefs.getInt('quran_surah') ?? 0;
      _lastAyah = prefs.getInt('quran_ayah') ?? 0;
    });
  }

  Future<void> _openSurah(Surah s, {int? ayah}) async {
    setState(() {
      _open = s;
      _selected = ayah;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_surah', s.number);
    if (ayah != null) await prefs.setInt('quran_ayah', ayah);
  }

  Future<void> _selectAyah(int index) async {
    setState(() => _selected = index);
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_ayah', index + 1);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final surahs = _surahs;
    if (surahs == null) {
      return Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2, color: p.gold),
        ),
      );
    }
    final open = _open;
    if (open == null) return _buildIndex(context, p, surahs);
    return _buildReader(context, p, open);
  }

  Widget _buildIndex(BuildContext context, Palette p, List<Surah> surahs) {
    final filtered = _query.isEmpty
        ? surahs
        : surahs.where((s) => s.name.contains(_query)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), u(context, 6), u(context, 16), 0),
          child: Row(
            children: [
              Text('المصحف',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 17),
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              SizedBox(width: u(context, 8)),
              Text('١١٤ سورة · أوفلاين',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 10.5),
                      color: p.muted)),
            ],
          ),
        ),
        SizedBox(height: u(context, 8)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
          child: Container(
            height: u(context, 38),
            padding: EdgeInsets.symmetric(horizontal: u(context, 12)),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: u(context, 16), color: p.muted),
                SizedBox(width: u(context, 8)),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 12),
                        color: p.text),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'دوّر على سورة',
                      hintStyle: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 12),
                          color: p.muted2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_lastSurah > 0 && _lastSurah <= surahs.length) ...[
          SizedBox(height: u(context, 8)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
            child: GestureDetector(
              onTap: () => _openSurah(surahs[_lastSurah - 1], ayah: _lastAyah),
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: u(context, 12), vertical: u(context, 10)),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(u(context, 12)),
                  gradient: LinearGradient(colors: [
                    p.gold.withValues(alpha: 0.16),
                    p.teal.withValues(alpha: 0.10),
                  ]),
                  border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bookmark_outline_rounded,
                        size: u(context, 16), color: p.gold),
                    SizedBox(width: u(context, 8)),
                    Text('متابعة القراءة',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 12),
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                    const Spacer(),
                    Text(
                        '${surahs[_lastSurah - 1].name} · آية ${arNum(_lastAyah)}',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 11),
                            color: p.muted)),
                  ],
                ),
              ),
            ),
          ),
        ],
        SizedBox(height: u(context, 8)),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
                u(context, 16), 0, u(context, 16), u(context, 16)),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => SizedBox(height: u(context, 6)),
            itemBuilder: (context, i) {
              final s = filtered[i];
              return GestureDetector(
                onTap: () => _openSurah(s),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: u(context, 12), vertical: u(context, 11)),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(u(context, 13)),
                    border: Border.all(color: p.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: u(context, 30),
                        height: u(context, 30),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.gold.withValues(alpha: 0.14),
                          border: Border.all(
                              color: p.gold.withValues(alpha: 0.45)),
                        ),
                        child: Text(arNum(s.number),
                            style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: u(context, 10.5),
                                fontWeight: FontWeight.w800,
                                color: p.gold)),
                      ),
                      SizedBox(width: u(context, 10)),
                      Text(s.name,
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 13.5),
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                      const Spacer(),
                      Text('${arNum(s.ayat.length)} آية',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 10.5),
                              color: p.muted2)),
                      SizedBox(width: u(context, 4)),
                      Icon(Icons.chevron_left_rounded,
                          size: u(context, 16), color: p.muted2),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReader(BuildContext context, Palette p, Surah s) {
    final showBasmala = s.number != 1 && s.number != 9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 12), u(context, 6), u(context, 16), 0),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _open = null;
                  _selected = null;
                }),
                child: Icon(Icons.arrow_forward_rounded,
                    size: u(context, 20), color: p.text),
              ),
              SizedBox(width: u(context, 10)),
              Text('سورة ${s.name}',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 16),
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const Spacer(),
              Text('${arNum(s.ayat.length)} آية',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 10.5),
                      color: p.muted)),
            ],
          ),
        ),
        SizedBox(height: u(context, 6)),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(
                u(context, 16), 0, u(context, 16), u(context, 16)),
            itemCount: s.ayat.length + (showBasmala ? 1 : 0),
            itemBuilder: (context, i) {
              if (showBasmala && i == 0) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: u(context, 10)),
                  child: Text(
                    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: u(context, 19),
                        color: p.gold),
                  ),
                );
              }
              final index = showBasmala ? i - 1 : i;
              final selected = _selected == index;
              return GestureDetector(
                onTap: () => _selectAyah(index),
                child: Container(
                  margin: EdgeInsets.only(bottom: u(context, 6)),
                  padding: EdgeInsets.all(u(context, 11)),
                  decoration: BoxDecoration(
                    color: selected
                        ? p.gold.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(u(context, 12)),
                    border: Border.all(
                        color: selected
                            ? p.gold.withValues(alpha: 0.45)
                            : Colors.transparent),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.ayat[index],
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: u(context, 19),
                          height: 2.0,
                          color: p.text,
                        ),
                      ),
                      SizedBox(height: u(context, 6)),
                      Row(
                        children: [
                          Container(
                            width: u(context, 24),
                            height: u(context, 24),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: p.gold.withValues(alpha: 0.5)),
                            ),
                            child: Text(arNum(index + 1),
                                style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: u(context, 9.5),
                                    fontWeight: FontWeight.w800,
                                    color: p.gold)),
                          ),
                          const Spacer(),
                          if (selected)
                            GestureDetector(
                              onTap: () async {
                                await Clipboard.setData(
                                    ClipboardData(text: s.ayat[index]));
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('تم نسخ الآية'),
                                      duration: Duration(seconds: 2)),
                                );
                              },
                              child: Row(children: [
                                Icon(Icons.copy_rounded,
                                    size: u(context, 12), color: p.muted),
                                SizedBox(width: u(context, 4)),
                                Text('نسخ',
                                    style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: u(context, 10.5),
                                        color: p.muted)),
                              ]),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
