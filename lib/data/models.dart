import 'package:golem/golem/golem_profile.dart';

class Chat {
  const Chat({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.profile,
  });

  final int id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final GolemProfile profile;

  Chat copyWith({String? title, DateTime? updatedAt}) {
    return Chat(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profile: profile,
    );
  }

  factory Chat.fromRow(Map<String, Object?> row) {
    return Chat(
      id: (row['id'] as num).toInt(),
      title: row['title'] as String? ?? 'New chat',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (row['updated_at'] as num).toInt(),
      ),
      profile: GolemProfile.fromRow(row),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final int id;
  final int chatId;
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';

  ChatMessage copyWith({String? content}) {
    return ChatMessage(
      id: id,
      chatId: chatId,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
    );
  }

  factory ChatMessage.fromRow(Map<String, Object?> row) {
    return ChatMessage(
      id: (row['id'] as num).toInt(),
      chatId: (row['chat_id'] as num).toInt(),
      role: row['role'] as String? ?? 'assistant',
      content: row['content'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at'] as num).toInt(),
      ),
    );
  }
}
