import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_model.dart';
import 'supabase_service.dart';

/// Finds the existing conversation between this customer and driver, or
/// creates one. Call it before opening the ChatScreen, from either app.
///
/// There is one conversation per (customer, driver) pair. If two requests
/// race and the second insert hits that rule, it simply re-reads the row.
Future<String> getOrCreateConversation({required String userId, required String driverId}) async {
  final client = SupabaseService.client;

  Future<String?> find() async {
    final row = await client
        .from('conversations')
        .select('conv_id')
        .eq('user_id', userId)
        .eq('driver_id', driverId)
        .maybeSingle();
    return row?['conv_id'] as String?;
  }

  final existing = await find();
  if (existing != null) return existing;

  try {
    final created = await client
        .from('conversations')
        .insert({'user_id': userId, 'driver_id': driverId})
        .select('conv_id')
        .single();
    return created['conv_id'] as String;
  } on PostgrestException catch (e) {
    // 23505 = unique violation: someone created it a moment ago.
    if (e.code == '23505') {
      final raced = await find();
      if (raced != null) return raced;
    }
    rethrow;
  }
}

/// Sends a text message in a conversation. Empty messages are ignored.
/// The database only accepts the message if the sender is one of the two
/// people in the conversation and the receiver is the other one.
Future<void> sendMessage({
  required String convId,
  required ChatParticipant senderType,
  required String senderId,
  required ChatParticipant receiverType,
  required String receiverId,
  required String text,
}) async {
  final body = text.trim();
  if (body.isEmpty) return;

  await SupabaseService.client.from('messages').insert({
    'conv_id': convId,
    'sender_type': senderType.toDb(),
    'receiver_type': receiverType.toDb(),
    'sender_id': senderId,
    'receiver_id': receiverId,
    'message_text': body,
  });
}

/// Live list of the messages in a conversation, oldest first. Emits again
/// whenever a new message arrives.
Stream<List<ChatMessage>> watchMessages(String convId) {
  return SupabaseService.client
      .from('messages')
      .stream(primaryKey: ['message_id'])
      .eq('conv_id', convId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());
}