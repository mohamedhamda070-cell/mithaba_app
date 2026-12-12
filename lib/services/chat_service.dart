import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

/// حالة الجروب: مفتوح/مقفول + الاسم + الصورة + خلفية الشات (من اللوحة).
class ChatState {
  final bool enabled;
  final String name;
  final String? image;
  final String? bg;

  const ChatState({
    this.enabled = false,
    this.name = 'جروب أذكار الصلاة',
    this.image,
    this.bg,
  });

  static const ChatState empty = ChatState();

  Map<String, dynamic> toJson() =>
      {'enabled': enabled, 'name': name, 'image': image, 'bg': bg};

  factory ChatState.fromJson(Map<String, dynamic> m) => ChatState(
        enabled: m['enabled'] == true,
        name: (m['name'] as String?)?.trim().isNotEmpty == true
            ? m['name'] as String
            : 'جروب أذكار الصلاة',
        image: (m['image'] as String?)?.trim().isEmpty == true
            ? null
            : m['image'] as String?,
        bg: (m['bg'] as String?)?.trim().isEmpty == true
            ? null
            : m['bg'] as String?,
      );
}

class ChatMessage {
  final int id;
  final DateTime at;
  final String sender;
  final String kind; // text | voice | image | link
  final String? body;
  final String? media;
  final bool deleted;

  const ChatMessage({
    required this.id,
    required this.at,
    required this.sender,
    required this.kind,
    this.body,
    this.media,
    this.deleted = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'sender': sender,
        'kind': kind,
        'body': body,
        'media': media,
        'deleted': deleted,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> m) => ChatMessage(
        id: (m['id'] as num).toInt(),
        at: DateTime.tryParse((m['at'] ?? '') as String)?.toLocal() ??
            DateTime.now(),
        sender: (m['sender'] ?? '') as String,
        kind: (m['kind'] ?? 'text') as String,
        body: m['body'] as String?,
        media: m['media'] as String?,
        deleted: m['deleted'] == true,
      );
}

/// نتيجة محاولة الإرسال — عشان الشاشة تفرق بين «الاسم ممنوع» و«الشات مقفول» و«فشل».
enum ChatSendResult { ok, banned, closed, failed }

/// كل التعامل مع جروب المحتوى الديني — Supabase، والكاش على الجهاز.
class ChatService {
  static const String _base = AppConfig.supabaseUrl;
  static const String _key = AppConfig.supabaseKey;
  static const String bucket = 'azkar-chat';

  static Map<String, String> get _h => {
        'apikey': _key,
        'Authorization': 'Bearer $_key',
        'Content-Type': 'application/json',
      };

  // ---------- الحالة ----------
  static Future<ChatState> fetchState() async {
    final st = await _cachedState();
    try {
      final r = await http
          .get(Uri.parse('$_base/rest/v1/azkar_chat_state?select=enabled,chat_name,chat_image&id=eq.1'),
              headers: _h)
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final rows = jsonDecode(r.body) as List;
        var name = st.name;
        String? image;
        var enabled = st.enabled;
        if (rows.isNotEmpty) {
          final row = rows.first as Map<String, dynamic>;
          enabled = row['enabled'] == true;
          name = (row['chat_name'] as String?) ?? name;
          image = row['chat_image'] as String?;
        }
        final bg = await _fetchBg() ?? st.bg;
        final s = ChatState(enabled: enabled, name: name, image: image, bg: bg);
        await _cacheState(s);
        return s;
      }
    } catch (_) {}
    return st;
  }

  /// خلفية الشات — متخزنة في azkar_items بنوع chat_bg (بتتغير من اللوحة بدون تحديث التطبيق)
  static Future<String?> _fetchBg() async {
    try {
      final r = await http
          .get(Uri.parse('$_base/rest/v1/azkar_items?select=text&kind=eq.chat_bg&limit=1'),
              headers: _h)
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final rows = jsonDecode(r.body) as List;
        if (rows.isNotEmpty) {
          final t = ((rows.first as Map)['text'] as String?)?.trim();
          return (t == null || t.isEmpty) ? null : t;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<ChatState> _cachedState() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('chat_state');
    if (raw == null) return ChatState.empty;
    try {
      return ChatState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return ChatState.empty;
    }
  }

  static Future<void> _cacheState(ChatState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('chat_state', jsonEncode(s.toJson()));
  }

  // ---------- الرسائل ----------
  static Future<List<ChatMessage>> fetchMessages({int limit = 80}) async {
    try {
      final r = await http
          .get(
              Uri.parse('$_base/rest/v1/azkar_chat_messages'
                  '?select=id,created_at,sender,kind,body,media_url,deleted'
                  '&order=id.desc&limit=$limit'),
              headers: _h)
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final rows = jsonDecode(r.body) as List;
        final list = rows.map((e) {
          final m = e as Map<String, dynamic>;
          return ChatMessage(
            id: (m['id'] as num).toInt(),
            at: DateTime.tryParse((m['created_at'] ?? '') as String)?.toLocal() ??
                DateTime.now(),
            sender: (m['sender'] ?? '') as String,
            kind: (m['kind'] ?? 'text') as String,
            body: m['body'] as String?,
            media: m['media_url'] as String?,
            deleted: m['deleted'] == true,
          );
        }).toList();
        await _cacheMessages(list);
        return list;
      }
    } catch (_) {}
    return _cachedMessages();
  }

  static Future<List<ChatMessage>> _cachedMessages() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('chat_msgs');
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _cacheMessages(List<ChatMessage> msgs) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'chat_msgs', jsonEncode(msgs.map((m) => m.toJson()).toList()));
  }

  /// عدد الأعضاء = عدد الأسماء المختلفة اللي شاركت
  static Future<int> fetchMembers() async {
    try {
      final r = await http
          .get(
              Uri.parse('$_base/rest/v1/azkar_chat_messages?select=sender&limit=1000'),
              headers: _h)
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final rows = jsonDecode(r.body) as List;
        final set = <String>{};
        for (final e in rows) {
          final s = ((e as Map)['sender'] as String?)?.trim();
          if (s != null && s.isNotEmpty) set.add(s);
        }
        return set.length;
      }
    } catch (_) {}
    return 0;
  }

  /// جدول الحظر مقفول على اللوحة، فالتطبيق بيسأل دالة على السيرفر.
  static Future<bool> isBanned(String name) async {
    try {
      final r = await http
          .post(Uri.parse('$_base/rest/v1/rpc/azkar_chat_is_banned'),
              headers: _h, body: jsonEncode({'p_name': name.trim()}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) return jsonDecode(r.body) == true;
    } catch (_) {}
    return false;
  }

  static Future<ChatSendResult> send({
    required String sender,
    required String kind,
    String? body,
    String? media,
  }) async {
    try {
      final r = await http
          .post(
            Uri.parse('$_base/rest/v1/azkar_chat_messages'),
            headers: {..._h, 'Prefer': 'return=minimal'},
            body: jsonEncode({
              'sender': sender,
              'kind': kind,
              'body': body,
              'media_url': media,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 201 || r.statusCode == 200) return ChatSendResult.ok;
      if (r.statusCode == 401 || r.statusCode == 403) {
        if (await isBanned(sender)) return ChatSendResult.banned;
        final st = await fetchState();
        if (!st.enabled) return ChatSendResult.closed;
      }
      return ChatSendResult.failed;
    } catch (_) {
      return ChatSendResult.failed;
    }
  }

  /// رفع صورة أو تعليق صوتي على مخزن Supabase ويرجع الرابط العام
  static Future<String?> upload(
      Uint8List bytes, String ext, String mime) async {
    try {
      final name =
          '${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.$ext';
      final r = await http
          .post(Uri.parse('$_base/storage/v1/object/$bucket/$name'),
              headers: {
                'apikey': _key,
                'Authorization': 'Bearer $_key',
                'Content-Type': mime,
              },
              body: bytes)
          .timeout(const Duration(seconds: 40));
      if (r.statusCode == 200 || r.statusCode == 201) {
        return '$_base/storage/v1/object/public/$bucket/$name';
      }
    } catch (_) {}
    return null;
  }

  // ---------- الاسم ----------
  static Future<String?> savedName() async {
    final p = await SharedPreferences.getInstance();
    final n = p.getString('chat_name');
    return (n == null || n.trim().isEmpty) ? null : n.trim();
  }

  static Future<void> saveName(String name) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('chat_name', name.trim());
  }
}
