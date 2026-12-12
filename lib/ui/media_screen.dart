import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/format.dart';
import '../services/content_service.dart';
import 'theme.dart';

class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    ContentService.refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), u(context, 6), u(context, 16), 0),
          child: Row(
            children: [
              Text('الراديو والتلفزيون',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 16),
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const Spacer(),
              IconButton(
                onPressed: () => ContentService.refreshAll(),
                icon: Icon(Icons.refresh_rounded,
                    size: u(context, 17), color: p.muted),
              ),
            ],
          ),
        ),
        SizedBox(height: u(context, 6)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
          child: Row(
            children: [
              _tabBtn(context, p, 'راديو', 0),
              SizedBox(width: u(context, 7)),
              _tabBtn(context, p, 'تلفزيون', 1),
            ],
          ),
        ),
        SizedBox(height: u(context, 10)),
        Expanded(child: _tab == 0 ? const _RadioPane() : const _TvPane()),
      ],
    );
  }

  Widget _tabBtn(BuildContext context, Palette p, String label, int i) {
    final on = _tab == i;
    return GestureDetector(
      onTap: () => setState(() => _tab = i),
      child: Container(
        height: u(context, 30),
        padding: EdgeInsets.symmetric(horizontal: u(context, 16)),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: on ? LinearGradient(colors: [p.teal2, p.teal]) : null,
          color: on ? null : p.chip,
          border: Border.all(color: on ? p.teal : p.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 12),
                fontWeight: FontWeight.w800,
                color: on ? p.tealInk : p.muted)),
      ),
    );
  }
}

class _RadioPane extends StatefulWidget {
  const _RadioPane();

  @override
  State<_RadioPane> createState() => _RadioPaneState();
}

class _RadioPaneState extends State<_RadioPane> {
  final AudioPlayer _player = AudioPlayer();
  int? _playing;
  bool _loading = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle(RadioStation s) async {
    final p = Palette.of(context);
    if (_playing == s.id) {
      await _player.stop();
      if (mounted) setState(() => _playing = null);
      return;
    }
    setState(() => _loading = true);
    try {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.play(UrlSource(s.url));
      if (mounted) setState(() => _playing = s.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('المحطة مش بتفتح دلوقتي — جرب تاني',
                  style: TextStyle(fontFamily: 'Cairo', color: p.text))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ValueListenableBuilder<List<RadioStation>>(
      valueListenable: ContentService.radio,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return Center(
            child: Text('جاري تحميل المحطات…',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 12),
                    color: p.muted)),
          );
        }
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), 0, u(context, 16), u(context, 16)),
          itemCount: list.length,
          separatorBuilder: (_, __) => SizedBox(height: u(context, 8)),
          itemBuilder: (context, i) {
            final s = list[i];
            final on = _playing == s.id;
            return GestureDetector(
              onTap: () => _toggle(s),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: EdgeInsets.all(u(context, 11)),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(u(context, 14)),
                  border: Border.all(
                      color: on ? p.gold.withValues(alpha: 0.55) : p.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: u(context, 34),
                      height: u(context, 34),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on
                            ? p.gold.withValues(alpha: 0.16)
                            : p.chip,
                        border: Border.all(
                            color: on
                                ? p.gold.withValues(alpha: 0.5)
                                : p.line),
                      ),
                      child: Icon(
                        on ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        size: u(context, 18),
                        color: on ? p.gold : p.muted,
                      ),
                    ),
                    SizedBox(width: u(context, 10)),
                    Expanded(
                      child: Text(s.name,
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 13),
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                    ),
                    if (on)
                      Text('شغّال',
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 10.5),
                              color: p.gold)),
                    if (_loading && !on)
                      SizedBox(
                          width: u(context, 12),
                          height: u(context, 12),
                          child: CircularProgressIndicator(
                              strokeWidth: 1.6, color: p.muted)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TvPane extends StatelessWidget {
  const _TvPane();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ValueListenableBuilder<List<TvChannel>>(
      valueListenable: ContentService.tv,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return Center(
            child: Text('جاري تحميل القنوات…',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 12),
                    color: p.muted)),
          );
        }
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
              u(context, 16), 0, u(context, 16), u(context, 16)),
          itemCount: list.length,
          separatorBuilder: (_, __) => SizedBox(height: u(context, 8)),
          itemBuilder: (context, i) {
            final c = list[i];
            return GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => _TvPlayer(channel: c))),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: EdgeInsets.all(u(context, 12)),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(u(context, 14)),
                  border: Border.all(color: p.line),
                ),
                child: Row(
                  children: [
                    Icon(Icons.live_tv_rounded,
                        size: u(context, 18), color: p.gold),
                    SizedBox(width: u(context, 10)),
                    Expanded(
                      child: Text(c.name,
                          style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: u(context, 13),
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                    ),
                    Text(c.kind == 'youtube' ? 'يوتيوب' : 'بث مباشر',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: u(context, 10),
                            color: p.muted2)),
                    SizedBox(width: u(context, 4)),
                    Icon(Icons.chevron_left_rounded,
                        size: u(context, 16), color: p.muted2),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TvPlayer extends StatefulWidget {
  final TvChannel channel;
  const _TvPlayer({required this.channel});

  @override
  State<_TvPlayer> createState() => _TvPlayerState();
}

class _TvPlayerState extends State<_TvPlayer> {
  VideoPlayerController? _video;
  WebViewController? _web;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.channel.kind == 'youtube') {
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(Uri.parse(widget.channel.url));
    } else {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.channel.url));
      _video = c;
      c.initialize().then((_) {
        c.play();
        if (mounted) setState(() {});
      }).catchError((_) {
        if (mounted) setState(() => _error = 'القناة مش بتفتح دلوقتي');
      });
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final v = _video;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Text(widget.channel.name,
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 14),
                color: p.text)),
        iconTheme: IconThemeData(color: p.text),
      ),
      body: Center(
        child: _error != null
            ? Text(_error!,
                style: TextStyle(
                    fontFamily: 'Cairo', fontSize: u(context, 13), color: p.text))
            : widget.channel.kind == 'youtube'
                ? WebViewWidget(controller: _web!)
                : (v != null && v.value.isInitialized)
                    ? AspectRatio(
                        aspectRatio: v.value.aspectRatio,
                        child: VideoPlayer(v),
                      )
                    : const CircularProgressIndicator(),
      ),
    );
  }
}
