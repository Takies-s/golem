import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/data/app_database.dart';
import 'package:golem/data/chat_store.dart';
import 'package:golem/core/reply_cleanup.dart';
import 'package:golem/data/models.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/golem/golem_profile.dart';

enum AppPhase {
  bootstrapping,
  install,
  warming,
  ready,
  failed,
}

/// One controller for the whole app: local chat storage plus the on-device
/// engine. The UI only reads from this object.
class AppController extends ChangeNotifier {
  AppController(this.launchProfile);

  final GolemProfile launchProfile;
  final ModelController engine = ModelController();

  ChatStore? _store;
  Chat? _activeChat;
  List<ChatMessage> _messages = <ChatMessage>[];
  bool _bootstrapped = false;
  bool _sending = false;
  String? _error;
  String? _lastRawReply;

  ChatStore get store => _store!;
  Chat? get activeChat => _activeChat;
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);
  bool get bootstrapped => _bootstrapped;
  bool get sending => _sending;
  bool get canSend => engine.isReady && _activeChat != null && !_sending;
  String? get error => _error ?? engine.error;
  String? get lastRawReply => _lastRawReply;
  GolemProfile get golem => _activeChat?.profile ?? launchProfile;

  AppPhase get phase {
    if (!_bootstrapped) return AppPhase.bootstrapping;
    if (_error != null || engine.status == EngineStatus.failed) {
      return AppPhase.failed;
    }
    return switch (engine.status) {
      EngineStatus.needsInstall || EngineStatus.installing => AppPhase.install,
      EngineStatus.checking => AppPhase.bootstrapping,
      EngineStatus.warming => AppPhase.warming,
      EngineStatus.ready => AppPhase.ready,
      EngineStatus.failed => AppPhase.failed,
      EngineStatus.idle => AppPhase.bootstrapping,
    };
  }

  Future<void> bootstrap() async {
    if (_bootstrapped || _store != null) return;
    try {
      final database = await AppDatabase.open();
      _store = ChatStore(database);
      await _store!.load();
      await engine.start();

      // A fresh process gets a fresh golem and a fresh chat. Old conversations
      // stay in the sidebar with the golem they were created with.
      final chat = await _store!.createChat(
        profile: launchProfile,
        title: 'New chat',
      );
      await openChat(chat);
    } catch (error) {
      _error = friendlyEngineError(error);
    } finally {
      _bootstrapped = true;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    _error = null;
    if (_store == null) {
      await bootstrap();
    } else {
      await engine.retry();
    }
    notifyListeners();
  }

  Future<Chat> newChat() async {
    final profile = GolemProfile.fromSeed(GolemProfile.newSeed());
    final chat = await store.createChat(profile: profile, title: 'New chat');
    await openChat(chat);
    return chat;
  }

  Future<void> openChat(Chat chat) async {
    if (_activeChat?.id != chat.id) {
      await engine.stopCurrent();
    }
    _activeChat = chat;
    _messages = await store.messages(chat.id);
    notifyListeners();
  }

  Future<void> refreshMessages() async {
    final chat = _activeChat;
    if (chat == null) return;
    _messages = await store.messages(chat.id);
    notifyListeners();
  }

  Future<void> send(String rawText) async {
    final text = rawText.trim();
    final chat = _activeChat;
    if (text.isEmpty || chat == null || !engine.isReady || _sending) return;

    _sending = true;
    notifyListeners();

    try {
      final priorMessages = List<ChatMessage>.of(_messages);
      final engineChat = await engine.chatFor(chat, priorMessages);
      final userMessage = await store.addMessage(chat.id, 'user', text);
      _messages = <ChatMessage>[..._messages, userMessage];
      if (chat.title == 'New chat') {
        await store.renameChat(chat.id, titleForMessage(text));
      }
      final placeholder = await store.addMessage(chat.id, 'assistant', '');
      _messages = <ChatMessage>[..._messages, placeholder];
      notifyListeners();

      void show(String value) {
        final index = _messages.indexWhere(
          (message) => message.id == placeholder.id,
        );
        if (index == -1) return;
        final next = List<ChatMessage>.of(_messages);
        next[index] = next[index].copyWith(content: value);
        _messages = next;
        notifyListeners();
      }

      var raw = '';
      var streamed = await engine.stream(engineChat, text, (token) {
        raw += token;
        show(sanitizeReply(raw));
      });
      var cleaned = sanitizeReply(streamed).trim();

      // A small model can copy its own rules. Try once more from clean history
      // instead of showing the instructions as an answer.
      if (cleaned.isEmpty || looksLikePromptEcho(cleaned)) {
        show('');
        raw = '';
        final retryChat = await engine.resetChat(chat, priorMessages);
        streamed = await engine.stream(retryChat, text, (token) {
          raw += token;
          show(sanitizeReply(raw));
        });
        cleaned = sanitizeReply(streamed).trim();
      }

      final finalText = () {
        if (cleaned.isNotEmpty && !looksLikePromptEcho(cleaned)) return cleaned;
        // Cleaning can empty a perfectly good reply. Show the raw words rather
        // than inventing an error the user has to debug.
        final rawText = stripEmoji(streamed).trim();
        if (rawText.isNotEmpty && !looksLikePromptEcho(rawText)) return rawText;
        return 'E06 · The golem could not form a clean reply. Try again.';
      }();
      _lastRawReply = streamed.trim();
      await store.updateMessage(placeholder.id, finalText);
      _replaceMessage(placeholder.id, finalText);
    } catch (error) {
      final message = friendlyEngineError(error);
      ChatMessage? last;
      for (final item in _messages.reversed) {
        if (item.isAssistant && item.content.isEmpty) {
          last = item;
          break;
        }
      }
      if (last != null) {
        await store.updateMessage(last.id, message);
        _replaceMessage(last.id, message);
      }
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<void> stop() => engine.stopCurrent();

  Future<void> renameChat(int chatId, String title) =>
      store.renameChat(chatId, title);

  Future<void> deleteChat(int chatId) async {
    await engine.stopCurrent();
    await engine.forgetChat(chatId);
    await store.deleteChat(chatId);

    if (_activeChat?.id == chatId) {
      if (store.chats.isEmpty) {
        await newChat();
      } else {
        await openChat(store.chats.first);
      }
    }
  }

  Future<void> deleteEverything() async {
    await engine.stopCurrent();
    for (final chat in store.chats) {
      await engine.forgetChat(chat.id);
    }
    await store.deleteAll();
    await newChat();
  }

  Future<void> uninstallModel() => engine.uninstall();

  void _replaceMessage(int id, String content) {
    final index = _messages.indexWhere((message) => message.id == id);
    if (index == -1) return;
    final next = List<ChatMessage>.of(_messages);
    next[index] = _messages[index].copyWith(content: content);
    _messages = next;
    notifyListeners();
  }

  @override
  void dispose() {
    engine.dispose();
    super.dispose();
  }
}

final launchProfileProvider = Provider<GolemProfile>((ref) {
  return GolemProfile.fromSeed(GolemProfile.newSeed());
});

final appControllerProvider = ChangeNotifierProvider<AppController>((ref) {
  final controller = AppController(ref.watch(launchProfileProvider));
  ref.onDispose(controller.dispose);
  unawaited(controller.bootstrap());
  return controller;
});
