import 'package:supabase_flutter/supabase_flutter.dart';

/// 27500000 -> "PKR 27,500,000"
String pkr(num value) {
  final s = value.toInt().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return 'PKR $b';
}

/// ISO time -> "3:45 PM"
String clock(String iso) {
  final t = DateTime.parse(iso).toLocal();
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
}

class ChatService {
  final _c = Supabase.instance.client;

  String get myId => _c.auth.currentUser!.id;

  Future<String> startConversation(String propertyId) async {
    final id = await _c.rpc('start_conversation', params: {'prop': propertyId});
    return id as String;
  }

  Future<List<Map<String, dynamic>>> conversations() async {
    final rows = await _c.rpc('my_conversations');
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<int> unreadCount() async {
    final r = await _c.rpc('my_unread_count');
    return (r as num).toInt();
  }

  /// Live list of messages. Emits again every time something changes.
  Stream<List<Map<String, dynamic>>> messages(String conversationId) => _c
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: true);

  Future<void> sendText(String conv, String text) async {
    await _c.rpc('send_message', params: {'conv': conv, 'msg': text});
  }

  Future<void> sendOffer(String conv, int amount) async {
    await _c.rpc('send_message', params: {'conv': conv, 'offer': amount});
  }

  /// action: 'accept', 'reject' or 'counter'
  Future<void> respond(String messageId, String action, {int? counter}) async {
    await _c.rpc('respond_to_offer', params: {
      'msg': messageId,
      'act': action,
      'counter': ?counter,
    });
  }

  /// True if I am the customer (buyer) in this conversation.
  Future<bool> amBuyer(String conv) async {
    final r = await _c
        .from('conversations')
        .select('buyer_id')
        .eq('id', conv)
        .single();
    return r['buyer_id'] == myId;
  }
  Future<void> markRead(String conv) async {
    await _c.rpc('mark_read', params: {'conv': conv});
  }

  /// Calls [onChange] whenever any of my messages change.
  RealtimeChannel listenToMessages(void Function() onChange) {
    return _c
        .channel('msgs-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (payload) => onChange(),
        )
        .subscribe();
  }

  Future<void> stopListening(RealtimeChannel channel) =>
      _c.removeChannel(channel);
}