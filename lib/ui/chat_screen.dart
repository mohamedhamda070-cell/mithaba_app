import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/format.dart';
import '../services/chat_service.dart';
import 'theme.dart';

const _bg = Color(0xFF070C0B);
const _card = Color(0xFF0F1A18);
const _line = Color(0xFF1E2C29);
const _gold = Color(0xFFD9B873);
const _goldSoft = Color(0xFFE3C68A);
const _teal = Color(0xFF2F8A74);
const _text = Color(0xFFF2F0EA);
const _muted = Color(0xFF9AA6A2);
const _muted2 = Color(0xFF6E7A76);

/// جروب المحتوى الديني — دخول بالاسم، نصوص وصور وتعليقات صوتية ولينكات.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  ChatState _state = ChatState.empty;
  List<ChatMessage> _msgs = const [];
  int _members = 0;
  String? _me;
  bool _loading = true;
  bool _sending = false;
  bool _banned = false;
  String? _note;

  final _txt = TextEditingController();
  final _scroll = ScrollController();
  final _player = AudioPlayer();
  final _recorder = AudioRecorder();
  Timer? _timer;
  int? _playingId;
  bool _recording = false;

  @override
  void initState() {
    super.initState();
    _me = null;
    _boot();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshQuiet());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _txt.dispose();
    _scroll.dispose();
    _player.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final name = await ChatService.savedName();
    _me = name;
    await _load();
    if (name == null && mounted) _askName();
  }

  Future<void> _load() async {
    final state = await ChatService.fetchState();
    final msgs = await ChatService.fetchMessages();
    final members = await ChatService.fetchMembers();
    var banned = false;
    if (_me != null) banned = await ChatService.isBanned(_me!);
    if (!mounted) return;
    setState(() {
      _state = state;
      _msgs = msgs;
      _members = members;
      _banned = banned;
      _loading = false;
    });
  }

  Future<void> _refreshQuiet() async {
    if (!mounted || _recording) return;
    final msgs = await ChatService.fetchMessages();
    if (!mounted) return;
    if (msgs.length != _msgs.length ||
        (msgs.isNotEmpty && _msgs.isNotEmpty && msgs.first.id != _msgs.first.id)) {
      setState(() => _msgs = msgs);
    }
  }

  Future<void> _askName() async {
    final ctrl = TextEditingController(text: _me ?? '');
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        title: const Text('اسمك في الجروب',
            style: TextStyle(fontFamily: 'Cairo', color: _text, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('مفيش تسجيل ولا رقم — اكتب اسمك بس وهيظهر جنب رسايلك.',
                style: TextStyle(fontFamily: 'Cairo', color: _muted, fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              style: const TextStyle(fontFamily: 'Cairo', color: _text),
              decoration: InputDecoration(
                hintText: 'مثال: أبو عبد الرحمن',
                hintStyle: const TextStyle(fontFamily: 'Cairo', color: _muted2),
                filled: true,
                fillColor: _bg,
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _gold)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.length < 2) return;
              Navigator.of(ctx).pop(v);
            },
            child: const Text('دخول',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    color: _gold,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (name != null && name.trim().length >= 2) {
      await ChatService.saveName(name);
      _me = name.trim();
      final banned = await ChatService.isBanned(_me!);
      if (mounted) setState(() => _banned = banned);
      await _refreshQuiet();
    }
  }

  void _toast(String m) {
    if (!mounted) return;
    setState(() => _note = m);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _note = null);
    });
  }

  /// بعد فشل الإرسال: نفرّق بين الاسم الممنوع والشات المقفول.
  Future<void> _afterFail(ChatSendResult res, String fallback) async {
    if (!mounted) return;
    if (res == ChatSendResult.banned) {
      setState(() => _banned = true);
      _toast('الاسم ده ممنوع من المشاركة في الجروب');
      return;
    }
    if (res == ChatSendResult.closed) {
      final st = await ChatService.fetchState();
      if (mounted) setState(() => _state = st);
      _toast('الشات مقفول حاليًا');
      return;
    }
    _toast(fallback);
  }

  bool get _canSend => _state.enabled && !_banned && _me != null;

  Future<void> _sendText() async {
    final t = _txt.text.trim();
    if (t.isEmpty || _sending) return;
    if (!_canSend) {
      _toast(_state.enabled ? 'مش مسموح تبعت رسايل' : 'الشات مقفول حاليًا');
      return;
    }
    setState(() => _sending = true);
    final isLink = t.startsWith('http://') || t.startsWith('https://');
    final res = await ChatService.send(
        sender: _me!, kind: isLink ? 'link' : 'text', body: t);
    if (!mounted) return;
    setState(() => _sending = false);
    if (res == ChatSendResult.ok) {
      _txt.clear();
      await _refreshQuiet();
      if (_scroll.hasClients) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    } else {
      await _afterFail(res, 'الرسالة مبعتتش — جرّب تاني');
    }
  }

  Future<void> _pickImage() async {
    if (!_canSend) {
      _toast(_banned ? 'الاسم ده ممنوع من المشاركة في الجروب' : 'الشات مقفول حاليًا');
      return;
    }
    final x = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1400, imageQuality: 78);
    if (x == null) return;
    setState(() => _sending = true);
    final bytes = await x.readAsBytes();
    final url = await ChatService.upload(bytes, 'jpg', 'image/jpeg');
    if (url == null) {
      if (mounted) setState(() => _sending = false);
      _toast('الصورة مرفعتش — جرّب تاني');
      return;
    }
    final res =
        await ChatService.send(sender: _me!, kind: 'image', media: url);
    if (!mounted) return;
    setState(() => _sending = false);
    if (res == ChatSendResult.ok) {
      await _refreshQuiet();
    } else {
      await _afterFail(res, 'الصورة مبعتتش');
    }
  }

  Future<void> _toggleRecord() async {
    if (!_canSend) {
      _toast(_banned ? 'الاسم ده ممنوع من المشاركة في الجروب' : 'الشات مقفول حاليًا');
      return;
    }
    if (_recording) {
      final path = await _recorder.stop();
      setState(() => _recording = false);
      if (path == null) return;
      final f = File(path);
      if (!await f.exists() || await f.length() < 800) {
        _toast('التسجيل قصير جدًا');
        return;
      }
      setState(() => _sending = true);
      final url = await ChatService.upload(
          await f.readAsBytes(), 'm4a', 'audio/mp4');
      if (url == null) {
        if (mounted) setState(() => _sending = false);
        _toast('التسجيل مرفعش — جرّب تاني');
        return;
      }
      final res =
          await ChatService.send(sender: _me!, kind: 'voice', media: url);
      if (!mounted) return;
      setState(() => _sending = false);
      if (res == ChatSendResult.ok) {
        await _refreshQuiet();
      } else {
        await _afterFail(res, 'التسجيل مبعتش');
      }
      return;
    }
    if (!await _recorder.hasPermission()) {
      _toast('محتاج إذن الميكروفون من إعدادات الموبايل');
      return;
    }
    final dir = await getTemporaryDirectory();
    await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
    setState(() => _recording = true);
  }

  Future<void> _play(ChatMessage m) async {
    if (m.media == null) return;
    if (_playingId == m.id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }
    setState(() => _playingId = m.id);
    try {
      await _player.play(UrlSource(m.media!));
      _player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playingId = null);
      });
    } catch (_) {
      _toast('التسجيل مش بيتفتح');
      if (mounted) setState(() => _playingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          if (_state.bg != null)
            Positioned.fill(
              child: Image.network(_state.bg!,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => const SizedBox.shrink()),
            ),
          if (_state.bg != null)
            const Positioned.fill(child: ColoredBox(color: Color(0xCC070C0B))),
          SafeArea(
            child: Column(
              children: [
                _header(context),
                if (!_state.enabled) _closedBar(context),
                if (_banned) _bannedBar(context),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: _gold))
                      : _msgs.isEmpty
                          ? _empty(context)
                          : RefreshIndicator(
                              color: _gold,
                              backgroundColor: _card,
                              onRefresh: _load,
                              child: ListView.builder(
                                controller: _scroll,
                                reverse: true,
                                padding: EdgeInsets.fromLTRB(
                                    u(context, 14), u(context, 8), u(context, 14), u(context, 8)),
                                itemCount: _msgs.length,
                                itemBuilder: (c, i) =>
                                    _bubble(context, _msgs[i]),
                              ),
                            ),
                ),
                if (_note != null) _noteBar(context),
                _composer(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          u(context, 12), u(context, 8), u(context, 16), u(context, 10)),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _line))),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_forward_ios_rounded,
                size: 17, color: _muted),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_state.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 14),
                        fontWeight: FontWeight.w800,
                        color: _text)),
                SizedBox(height: u(context, 2)),
                Text(
                    _members > 0
                        ? '${arNum(_members)} عضو · دخول بالاسم'
                        : 'دخول بالاسم · من غير تسجيل',
                    style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: u(context, 10),
                        color: _muted2)),
              ],
            ),
          ),
          SizedBox(width: u(context, 8)),
          Container(
            width: u(context, 42),
            height: u(context, 42),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_teal, Color(0xFF123A32)]),
              border: Border.all(color: _gold.withValues(alpha: 0.55), width: 1.4),
            ),
            clipBehavior: Clip.antiAlias,
            child: _state.image != null
                ? Image.network(_state.image!,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(
                        Icons.mosque_outlined,
                        color: _goldSoft,
                        size: 20))
                : const Icon(Icons.mosque_outlined, color: _goldSoft, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _closedBar(BuildContext context) => Container(
        width: double.infinity,
        color: _gold.withValues(alpha: 0.12),
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 16), vertical: u(context, 8)),
        child: Text('الشات مقفول مؤقتًا من إدارة الجروب',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 11),
                color: _goldSoft,
                fontWeight: FontWeight.w700)),
      );

  Widget _bannedBar(BuildContext context) => Container(
        width: double.infinity,
        color: const Color(0x33FF6B6B),
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 16), vertical: u(context, 8)),
        child: Text('الاسم ده ممنوع من المشاركة في الجروب',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 11),
                color: const Color(0xFFFF9C9C),
                fontWeight: FontWeight.w700)),
      );

  Widget _noteBar(BuildContext context) => Container(
        width: double.infinity,
        color: _card,
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 16), vertical: u(context, 6)),
        child: Text(_note!,
            style: TextStyle(
                fontFamily: 'Cairo', fontSize: u(context, 11), color: _gold)),
      );

  Widget _empty(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.forum_outlined, color: _muted2, size: 34),
            SizedBox(height: u(context, 8)),
            Text('لسه مفيش رسايل — ابدأ أنت',
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 12),
                    color: _muted2)),
          ],
        ),
      );

  Widget _bubble(BuildContext context, ChatMessage m) {
    final mine = m.sender == _me;
    final maxW = MediaQuery.of(context).size.width * 0.78;
    return Padding(
      padding: EdgeInsets.only(bottom: u(context, 10)),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          if (!mine)
            Padding(
              padding: EdgeInsets.only(right: u(context, 6), bottom: u(context, 4)),
              child: Text(m.sender,
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 9.5),
                      fontWeight: FontWeight.w700,
                      color: _gold)),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: m.deleted
                ? _deletedBubble(context)
                : switch (m.kind) {
                    'voice' => _voiceBubble(context, m),
                    'image' => _imageBubble(context, m),
                    'link' => _linkBubble(context, m, mine),
                    _ => _textBubble(context, m, mine),
                  },
          ),
          Padding(
            padding: EdgeInsets.only(
                top: u(context, 4), left: u(context, 6), right: u(context, 6)),
            child: Text(fmtTime(m.at),
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: u(context, 9),
                    color: _muted2)),
          ),
        ],
      ),
    );
  }

  BoxDecoration _bubDeco(bool mine) => BoxDecoration(
        color: mine ? _teal.withValues(alpha: 0.24) : _card,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(mine ? 16 : 6),
          topLeft: Radius.circular(mine ? 6 : 16),
          bottomRight: const Radius.circular(16),
          bottomLeft: const Radius.circular(16),
        ),
        border: Border.all(
            color: mine ? _teal.withValues(alpha: 0.45) : _line),
      );

  Widget _textBubble(BuildContext context, ChatMessage m, bool mine) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 12), vertical: u(context, 9)),
        decoration: _bubDeco(mine),
        child: Text(m.body ?? '',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 12.5),
                height: 1.7,
                color: _text)),
      );

  Widget _deletedBubble(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: u(context, 12), vertical: u(context, 9)),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: Text('رسالة اتحذفت',
            style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: u(context, 11),
                fontStyle: FontStyle.italic,
                color: _muted2)),
      );

  Widget _voiceBubble(BuildContext context, ChatMessage m) => GestureDetector(
        onTap: () => _play(m),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: u(context, 10), vertical: u(context, 8)),
          decoration: _bubDeco(false),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: u(context, 30),
                height: u(context, 30),
                decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [_goldSoft, _gold])),
                child: Icon(
                    _playingId == m.id
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 18,
                    color: const Color(0xFF04120F)),
              ),
              SizedBox(width: u(context, 9)),
              _Wave(active: _playingId == m.id),
              SizedBox(width: u(context, 9)),
              Text('تعليق صوتي',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 10),
                      color: _muted)),
            ],
          ),
        ),
      );

  Widget _imageBubble(BuildContext context, ChatMessage m) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: _line)),
          child: Image.network(
            m.media ?? '',
            width: MediaQuery.of(context).size.width * 0.55,
            fit: BoxFit.cover,
            loadingBuilder: (c, child, prog) => prog == null
                ? child
                : Container(
                    height: u(context, 120),
                    width: MediaQuery.of(context).size.width * 0.55,
                    color: _card,
                    child: const Center(
                        child: CircularProgressIndicator(
                            color: _gold, strokeWidth: 2)),
                  ),
            errorBuilder: (c, e, s) => Container(
              height: u(context, 90),
              width: MediaQuery.of(context).size.width * 0.55,
              color: _card,
              child: const Center(
                  child: Icon(Icons.broken_image_outlined, color: _muted2)),
            ),
          ),
        ),
      );

  Widget _linkBubble(BuildContext context, ChatMessage m, bool mine) => Container(
        width: u(context, 232),
        padding: EdgeInsets.all(u(context, 10)),
        decoration: _bubDeco(mine),
        child: Row(
          children: [
            const Icon(Icons.link_rounded, color: _gold, size: 22),
            SizedBox(width: u(context, 8)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((m.body ?? '').replaceAll('https://', '').replaceAll('http://', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 11.5),
                          fontWeight: FontWeight.w700,
                          color: _text)),
                  SizedBox(height: u(context, 2)),
                  Text('اضغط لفتح الرابط',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: u(context, 9.5),
                          color: _muted2)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _composer(BuildContext context) {
    final enabled = _canSend && !_sending;
    return Container(
      margin: EdgeInsets.fromLTRB(
          u(context, 12), u(context, 8), u(context, 12), u(context, 14)),
      padding: EdgeInsets.symmetric(
          horizontal: u(context, 9), vertical: u(context, 7)),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          _roundBtn(
            context,
            icon: _recording ? Icons.stop_rounded : Icons.mic_none_rounded,
            color: _recording ? const Color(0xFFFF8A8A) : _muted,
            onTap: _toggleRecord,
          ),
          SizedBox(width: u(context, 8)),
          _roundBtn(context,
              icon: Icons.image_outlined, color: _muted, onTap: _pickImage),
          SizedBox(width: u(context, 8)),
          Expanded(
            child: Container(
              height: u(context, 34),
              alignment: Alignment.centerRight,
              padding: EdgeInsets.symmetric(horizontal: u(context, 12)),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _line),
              ),
              child: TextField(
                controller: _txt,
                enabled: enabled,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendText(),
                style: TextStyle(
                    fontFamily: 'Cairo', fontSize: u(context, 11.5), color: _text),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: _recording ? 'بيتسجل… اضغط لإيقاف' : 'اكتب رسالة…',
                  hintStyle: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: u(context, 11.5),
                      color: _muted2),
                ),
              ),
            ),
          ),
          SizedBox(width: u(context, 8)),
          GestureDetector(
            onTap: _sending ? null : _sendText,
            child: Container(
              width: u(context, 34),
              height: u(context, 34),
              decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [_goldSoft, _gold])),
              child: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(9),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFF1A1408)))
                  : const Icon(Icons.send_rounded,
                      size: 16, color: Color(0xFF1A1408)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(BuildContext context,
      {required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: u(context, 34),
        height: u(context, 34),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: _line),
        ),
        child: Icon(icon, size: u(context, 16), color: color),
      ),
    );
  }
}

class _Wave extends StatelessWidget {
  final bool active;
  const _Wave({this.active = false});

  static const _h = [7.0, 13.0, 19.0, 10.0, 22.0, 16.0, 9.0, 20.0, 14.0, 24.0, 11.0, 17.0, 8.0, 15.0, 21.0, 12.0];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _h.length; i++)
            Container(
              width: 2.5,
              height: _h[i],
              margin: const EdgeInsets.symmetric(horizontal: 1.2),
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: active ? 0.95 : 0.7),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
