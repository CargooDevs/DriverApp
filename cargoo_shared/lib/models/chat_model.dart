/// Which side of a conversation wrote or receives a message.
///
/// Stored in the database as the text 'user' or 'driver'
/// (`messages.sender_type` / `messages.receiver_type`).
enum ChatParticipant {
  user,
  driver;

  /// Converts the database text into a [ChatParticipant]
  /// (anything other than 'driver' is treated as 'user').
  static ChatParticipant fromDb(String? value) =>
      value == 'driver' ? ChatParticipant.driver : ChatParticipant.user;

  /// The text to store in the database: 'user' or 'driver'.
  String toDb() => name;
}

/// A chat between one passenger and one driver. Maps to `conversations`.
/// There is at most one conversation per (user, driver) pair.
class ChatConversation {
  final String convId;
  final String userId;
  final String driverId;

  const ChatConversation({
    required this.convId,
    required this.userId,
    required this.driverId,
  });

  /// Builds a [ChatConversation] from a row of the `conversations` table.
  factory ChatConversation.fromMap(Map<String, dynamic> map) => ChatConversation(
        convId: map['conv_id'] as String,
        userId: map['user_id'] as String,
        driverId: map['driver_id'] as String,
      );
}

/// One chat message. Maps to the `messages` table.
///
/// The text is stored in the column `message_text`; it is exposed here as
/// [body]. `sender_id` / `receiver_id` are polymorphic: a `users.user_id` or a
/// `drivers.driver_id`, depending on the sender/receiver type.
class ChatMessage {
  final String messageId;
  final String convId;
  final ChatParticipant senderType;
  final ChatParticipant receiverType;
  final String senderId;
  final String receiverId;
  final String body;
  final DateTime? createdAt;

  const ChatMessage({
    required this.messageId,
    required this.convId,
    required this.senderType,
    required this.receiverType,
    required this.senderId,
    required this.receiverId,
    required this.body,
    this.createdAt,
  });

  /// Builds a [ChatMessage] from a row of the `messages` table.
  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        messageId: map['message_id'] as String,
        convId: map['conv_id'] as String,
        senderType: ChatParticipant.fromDb(map['sender_type'] as String?),
        receiverType: ChatParticipant.fromDb(map['receiver_type'] as String?),
        senderId: map['sender_id'] as String,
        receiverId: map['receiver_id'] as String,
        body: map['message_text'] as String? ?? '',
        createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
      );
}