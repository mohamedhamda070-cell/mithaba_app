import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/format.dart';
import 'theme.dart';

class _Track {
  final String title;
  final String reciter;
  final String url;
  const _Track(this.title, this.reciter, this.url);
}

const List<_Track> _tracks = [
  _Track('الكهف', 'محمد صديق المنشاوي',
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/018.mp3'),
  _Track('يس', 'محمد صديق المنشاوي',
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/036.mp3'),
  _Track('الرحمن', 'محمد صديق المنشاوي',
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/055.mp3'),
  _Track('الملك', 'محمد صديق المنشاوي',
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/067.mp3'),
  _Track('الفاتحة', 'محمد صديق المنشاوي',
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/001.mp3'),
  _Track('يوسف', 'السيد سعيد',
      'https://media.way2quran.com/alsaid-saeed/hafs-an-asim/012.mp3'),
  _Track('السجدة', 'السيد سعيد',
      'https://media.way2quran.com/alsaid-saeed/hafs-an-asim/032.mp3'),
];

String _size(int bytes) {
  if (bytes <= 0) return '٠';
  final mb = bytes / (1024 * 1024);
  if (mb >= 1) return '${arNum(mb.toStringAsFixed(1))} ميجا';
  return '${arNum((bytes / 1024).round())} كيلو';
}

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final Map<int, double> _progress = {};
  final Map<int, int> _sizes = {};
  final AudioPlayer _player = AudioPlayer();
  int? _playing;
  int _totalBytes = 0;

  @override
  void initState() {
    super.initState();
    _scan();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = null);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/tilawat');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<void> _scan() async {
    final d = await _dir();
    var total = 0;
    final sizes = <int, int>{};
    for (var i = 0; i < _tracks.length; i++) {
      final f = File('${d.path}/track_$i.mp3');
      if (await f.exists()) {
        final len = await f.length();
        sizes[i] = len;
        total += len;
      }
    }
    if (!mounted) return;
    setState(() {
      _sizes
        ..clear()
        ..addAll(sizes);
      _totalBytes = total;
    });
  }

  Future<void> _download(int i) async {
    if (_progress.containsKey(i)) return;
    setState(() => _progress[i] = 0.0);
    final d = await _dir();
    final file = File('${d.path}/track_$i.mp3');
    final client = http.Client();
    try {
      final res = await client.send(http.Request('GET', Uri.parse(_tracks[i].url)));
      final total = res.contentLength ?? 0;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (!mounted) break;
        setState(() => _progress[i] = total > 0 ? received / total : 0.0);
      }
      await sink.close();
      final len = await file.length();
      if (!mounted) return;
      setState(() {
        _progress.remove(i);
        _sizes[i] = len;
        _totalBytes += len;
      });
    } catch (_) {
      if (await file.exists()) await file.delete();
      if (!mounted) return;
      setState(() => _progress.remove(i));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('التحميل فشل — اتأكد من النت وجرب تاني')),
      );
    } finally {
      client.close();
    }
  }

  Future<void> _delete(int i) async {
    if (_playing == i) {
      await _player.stop();
      if (mounted) setState(() => _playing = null);
    }
    final d = await _dir();
    final file = File('${d.path}/track_$i.mp3');
    if (await file.exists()) await file.delete();
    if (!mounted) return;
    setState(() {
      _totalBytes -= _sizes[i] ?? 0;
      if (_totalBytes < 0) _totalBytes = 0;
      _sizes.remove(i);
    });
  }

  Future<void> _togglePlay(int i) async {
    if (_playing == i) {
      await _player.stop();
      if (mounted) setState(() => _playing = null);
      return;
    }
    final d = await _dir();
    final file = File('${d.path}/track_$i.mp3');
    if (!await file.exists()) return;
    await _player.stop();
    await _player.play(DeviceFileSource(file.path));
    if (mounted) setState(() => _playing = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), u(context, 8), u(context, 16), 0),
          child: Row(
            children: [
              Text('التحميلات',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 17),
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              SizedBox(width: u(context, 8)),
              Expanded(
                child: Text('تلاوات محفوظة على الجهاز · تشتغل أوفلاين',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 10),
                        color: p.muted)),
              ),
            ],
          ),
        ),
        SizedBox(height: u(context, 8)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
          child: Container(
            padding: EdgeInsets.all(u(context, 11)),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(u(context, 14)),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(Icons.sd_storage_outlined,
                    size: u(context, 16), color: p.gold),
                SizedBox(width: u(context, 8)),
                Text('${_size(_totalBytes)} محفوظة',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 12),
                        fontWeight: FontWeight.w800,
                        color: p.text)),
                const Spacer(),
                Text('${arNum(_sizes.length)} من ${arNum(_tracks.length)} تلاوة',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 10.5),
                        color: p.muted)),
              ],
            ),
          ),
        ),
        SizedBox(height: u(context, 10)),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
                u(context, 16), 0, u(context, 16), u(context, 16)),
            itemCount: _tracks.length,
            separatorBuilder: (_, __) => SizedBox(height: u(context, 8)),
            itemBuilder: (context, i) {
              final t = _tracks[i];
              final prog = _progress[i];
              final done = _sizes.containsKey(i);
              return Container(
                padding: EdgeInsets.all(u(context, 11)),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(u(context, 14)),
                  border: Border.all(
                      color: _playing == i
                          ? p.gold.withValues(alpha: 0.55)
                          : p.line),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: done ? () => _togglePlay(i) : null,
                          child: Container(
                            width: u(context, 34),
                            height: u(context, 34),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done
                                  ? p.gold.withValues(alpha: 0.16)
                                  : p.chip,
                              border: Border.all(
                                  color: done
                                      ? p.gold.withValues(alpha: 0.5)
                                      : p.line),
                            ),
                            child: Icon(
                              prog != null
                                  ? Icons.downloading_rounded
                                  : (_playing == i
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded),
                              size: u(context, 18),
                              color: done ? p.gold : p.muted,
                            ),
                          ),
                        ),
                        SizedBox(width: u(context, 10)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.title,
                                  style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: u(context, 13),
                                      fontWeight: FontWeight.w800,
                                      color: p.text)),
                              SizedBox(height: u(context, 2)),
                              Text(t.reciter,
                                  style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: u(context, 10),
                                      color: p.muted2)),
                            ],
                          ),
                        ),
                        if (prog != null)
                          Text('${arNum((prog * 100).round())}٪',
                              style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: u(context, 11),
                                  fontWeight: FontWeight.w800,
                                  color: p.gold))
                        else if (done)
                          Row(children: [
                            Text(_size(_sizes[i] ?? 0),
                                style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: u(context, 10),
                                    color: p.muted)),
                            SizedBox(width: u(context, 6)),
                            GestureDetector(
                              onTap: () => _delete(i),
                              child: Icon(Icons.delete_outline_rounded,
                                  size: u(context, 16), color: p.muted2),
                            ),
                          ])
                        else
                          GestureDetector(
                            onTap: () => _download(i),
                            child: Container(
                              height: u(context, 26),
                              padding: EdgeInsets.symmetric(
                                  horizontal: u(context, 11)),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient:
                                    LinearGradient(colors: [p.teal2, p.teal]),
                              ),
                              child: Text('تحميل',
                                  style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: u(context, 10.5),
                                      fontWeight: FontWeight.w800,
                                      color: p.tealInk)),
                            ),
                          ),
                      ],
                    ),
                    if (prog != null) ...[
                      SizedBox(height: u(context, 8)),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: prog,
                          minHeight: u(context, 4),
                          backgroundColor: p.chip,
                          valueColor: AlwaysStoppedAnimation<Color>(p.gold),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
