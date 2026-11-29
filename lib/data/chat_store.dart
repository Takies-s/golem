import 'package:flutter/foundation.dart';
import 'package:golem/data/app_database.dart';
import 'package:golem/data/models.dart';
import 'package:golem/golem/golem_profile.dart';

class ChatStore extends ChangeNotifier {
  ChatStore(this._database);

  final AppDatabase _database;
  List<Chat> _chats = <Chat>[];
  bool _loaded = false;
  bool _loading = false;

  List<Chat> get chats => List<Chat>.unmodifiable(_chats);
  bool get loaded => _loaded;

  Chat? byId(int? id) {
    if (id == null) return null;
    for (final chat in _chats) {
      if (chat.id == id) return chat;
    }
    return null;
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    try {
      final rows = await _database.db.query(
        'chats',
        orderBy: 'updated_at DESC',
      );
      _chats = rows.map(Chat.fromRow).toList(growable: true);
      _loaded = true;
      notifyListeners();
    } finally {
      _loading = false;
    }
  }

  Future<Chat> createChat({
    required GolemProfile profile,
    required String title,
  }) async {
    final now = DateTime.now();
    final id = await _database.db.insert('chats', <String, Object?>{
      'title': title,
      'created_at': now.millisecondsSinceEpoch,
      'updated_at': now.millisecondsSinceEpoch,
      ...profile.toColumns(),
    });
    final chat = Chat(
      id: id,
      title: title,
      createdAt: now,
      updatedAt: now,
      profile: profile,
    );
    _chats.insert(0, chat);
    notifyListeners();
    return chat;
  }

  Future<List<ChatMessage>> messages(int chatId) async {
    final rows = await _database.db.query(
      'messages',
      where: 'chat_id = ?',
      whereArgs: <Object?>[chatId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(ChatMessage.fromRow).toList(growable: false);
  }

  Future<ChatMessage> addMessage(
    int chatId,
    String role,
    String content,
  ) async {
    final now = DateTime.now();
    final id = await _database.db.insert('messages', <String, Object?>{
      'chat_id': chatId,
      'role': role,
      'content': content,
      'created_at': now.millisecondsSinceEpoch,
    });
    await _touchChat(chatId, now);
    return ChatMessage(
      id: id,
      chatId: chatId,
      role: role,
      content: content,
      createdAt: now,
    );
  }

  Future<void> updateMessage(int messageId, String content) async {
    await _database.db.update(
      'messages',
      <String, Object?>{'content': content},
      where: 'id = ?',
      whereArgs: <Object?>[messageId],
    );
  }

  Future<void> deleteMessage(int messageId) async {
    await _database.db.delete(
      'messages',
      where: 'id = ?',
      whereArgs: <Object?>[messageId],
    );
  }

  Future<void> renameChat(int chatId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    await _database.db.update(
      'chats',
      <String, Object?>{'title': trimmed},
      where: 'id = ?',
      whereArgs: <Object?>[chatId],
    );
    _replaceChat(chatId, (chat) => chat.copyWith(title: trimmed));
  }

  Future<void> deleteChat(int chatId) async {
    await _database.db.delete(
      'chats',
      where: 'id = ?',
      whereArgs: <Object?>[chatId],
    );
    _chats.removeWhere((chat) => chat.id == chatId);
    notifyListeners();
  }

  Future<void> deleteAll() async {
    await _database.db.delete('messages');
    await _database.db.delete('chats');
    _chats = <Chat>[];
    notifyListeners();
  }

  Future<List<Chat>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return chats;
    final escaped = trimmed
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final like = '%$escaped%';
    final rows = await _database.db.rawQuery(
      // ignore: prefer_single_quotes
      "SELECT DISTINCT c.* FROM chats c "
      'LEFT JOIN messages m ON m.chat_id = c.id '
      "WHERE c.title LIKE ? ESCAPE '\\' OR m.content LIKE ? ESCAPE '\\' "
      'ORDER BY c.updated_at DESC',
      <Object?>[like, like],
    );
    return rows.map(Chat.fromRow).toList(growable: false);
  }

  Future<void> _touchChat(int chatId, DateTime at) async {
    await _database.db.update(
      'chats',
      <String, Object?>{'updated_at': at.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: <Object?>[chatId],
    );
    _replaceChat(chatId, (chat) => chat.copyWith(updatedAt: at));
  }

  void _replaceChat(int chatId, Chat Function(Chat) update) {
    final index = _chats.indexWhere((chat) => chat.id == chatId);
    if (index == -1) return;
    final updated = update(_chats[index]);
    _chats
      ..removeAt(index)
      ..insert(0, updated);
    notifyListeners();
  }
}
