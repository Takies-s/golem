import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:golem/data/models.dart';

enum EngineStatus {
  idle,
  checking,
  needsInstall,
  installing,
  warming,
  ready,
  failed,
}

/// Owns the single on-device model and one lightweight engine chat per saved
/// conversation. Nothing here talks to a server: the only network call is the
/// one-time model download, handled by flutter_edge_ai.
class ModelController extends ChangeNotifier {
  ModelController();

  static final InferenceVariant _variant =
      LiteRtLmModels.qwen3_0_6b.dynamicInt4;
  static const String installFilename =
      'Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm';
  static const int contextTokens = 2048;
  static const int maxOutputTokens = 512;

  EngineStatus _status = EngineStatus.idle;
  int _progress = 0;
  String? _error;
  bool _initialized = false;
  InferenceModel? _model;
  final Map<int, InferenceChat> _chats = <int, InferenceChat>{};
  InferenceChat? _currentChat;

  EngineStatus get status => _status;
  int get progress => _progress;
  String? get error => _error;
  bool get isReady => _status == EngineStatus.ready;

  Future<void> start() async {
    if (_status == EngineStatus.checking ||
        _status == EngineStatus.installing ||
        _status == EngineStatus.warming ||
        _status == EngineStatus.ready) {
      return;
    }
    _set(EngineStatus.checking, error: null);
    try {
      await _ensureInitialized();
      final installed = await FlutterEdgeAi.isModelInstalled(installFilename);
      if (!installed) {
        _set(EngineStatus.needsInstall, progress: 0);
        return;
      }
      await _warm();
    } catch (error) {
      _fail(error);
    }
  }

  Future<void> install() async {
    if (_status == EngineStatus.installing ||
        _status == EngineStatus.warming ||
        _status == EngineStatus.ready) {
      return;
    }
    _set(EngineStatus.installing, progress: 0, error: null);
    try {
      await _ensureInitialized();
      await FlutterEdgeAi.installModelFromCatalog(
        _variant,
        foreground: true,
      ).withProgress((value) {
        _set(
          EngineStatus.installing,
          progress: value.clamp(0, 100).toInt(),
        );
      }).install();
      await _warm();
    } catch (error) {
      _fail(error);
    }
  }

  Future<void> retry() async {
    _error = null;
    await start();
  }

  Future<InferenceChat> chatFor(Chat chat, List<ChatMessage> history) async {
    if (_status != EngineStatus.ready || _model == null) {
      throw StateError('The golem is not ready yet.');
    }
    final existing = _chats[chat.id];
    if (existing != null) return existing;

    final model = _model!;
    final engineChat = await model.openChat(
      systemInstruction: chat.profile.systemPrompt,
      enableThinking: false,
      supportsFunctionCalls: false,
      maxOutputTokens: maxOutputTokens,
      temperature: 0.6,
      topK: 30,
      topP: 0.85,
    );

    final replay = history
        .where((message) => message.content.trim().isNotEmpty)
        .map(
          (message) => Message.text(
            text: message.content,
            isUser: message.isUser,
          ),
        )
        .toList(growable: false);
    if (replay.isNotEmpty) {
      await engineChat.clearHistory(replayHistory: replay);
    }

    _chats[chat.id] = engineChat;
    return engineChat;
  }

  /// Drops the cached conversation and rebuilds it from [history]. Used for a
  /// clean retry when the model repeats its instructions instead of answering.
  Future<InferenceChat> resetChat(
    Chat chat,
    List<ChatMessage> history,
  ) async {
    final existing = _chats.remove(chat.id);
    if (existing != null) {
      try {
        await existing.close();
      } catch (_) {
        // A stopped chat can already be closed.
      }
    }
    return chatFor(chat, history);
  }

  Future<String> stream(
    InferenceChat chat,
    String prompt,
    void Function(String token) onToken,
  ) async {
    _currentChat = chat;
    final buffer = StringBuffer();
    try {
      await chat.addQueryChunk(Message.text(text: prompt, isUser: true));
      await for (final response in chat.generateChatResponseAsync()) {
        if (response is TextResponse) {
          buffer.write(response.token);
          onToken(response.token);
        }
      }
    } finally {
      if (identical(_currentChat, chat)) {
        _currentChat = null;
      }
    }
    return buffer.toString();
  }

  Future<void> stopCurrent() async {
    final chat = _currentChat;
    if (chat == null) return;
    try {
      await chat.stopGeneration();
    } catch (_) {
      // A stopped chat can already be closed; there is nothing to recover.
    }
  }

  Future<void> forgetChat(int chatId) async {
    final chat = _chats.remove(chatId);
    if (chat == null) return;
    if (identical(_currentChat, chat)) _currentChat = null;
    try {
      await chat.close();
    } catch (_) {
      // Closing a cached chat is best-effort during deletion.
    }
  }

  Future<void> uninstall() async {
    await stopCurrent();
    await _closeAllChats();
    final model = _model;
    _model = null;
    if (model != null) {
      try {
        await model.close();
      } catch (_) {
        // Continue: the file may already be gone.
      }
    }
    try {
      await FlutterEdgeAi.uninstallModel(installFilename);
      _set(EngineStatus.needsInstall, progress: 0, error: null);
    } catch (error) {
      _fail(error);
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await FlutterEdgeAi.initialize(inferenceEngines: <InferenceEngineProvider>[
      LiteRtLmEngine(),
    ]);
    _initialized = true;
  }

  Future<void> _warm() async {
    _set(EngineStatus.warming, progress: 100, error: null);
    await _closeAllChats();
    final old = _model;
    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: contextTokens,
      preferredBackend: PreferredBackend.cpu,
    );
    if (old != null) {
      try {
        await old.close();
      } catch (_) {
        // The previous instance is no longer used.
      }
    }
    _set(EngineStatus.ready, progress: 100);
  }

  Future<void> _closeAllChats() async {
    final chats = _chats.values.toList(growable: false);
    _chats.clear();
    _currentChat = null;
    for (final chat in chats) {
      try {
        await chat.close();
      } catch (_) {
        // Ignore chats that were already closed.
      }
    }
  }

  void _set(EngineStatus status, {int? progress, String? error}) {
    _status = status;
    if (progress != null) _progress = progress;
    if (error != null) _error = error;
    notifyListeners();
  }

  void _fail(Object error) {
    _error = friendlyEngineError(error);
    _status = EngineStatus.failed;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(stopCurrent());
    unawaited(_closeAllChats());
    final model = _model;
    _model = null;
    if (model != null) unawaited(model.close());
    super.dispose();
  }
}

String friendlyEngineError(Object error) {
  final text = error.toString().toLowerCase();
  if (text.contains('network') ||
      text.contains('socket') ||
      text.contains('hostlookup') ||
      text.contains('failed host')) {
    return 'No connection. Connect to the internet once to download the model, '
        'then Golem works offline.';
  }
  if (text.contains('space') || text.contains('storage')) {
    return 'There is not enough free storage for the model.';
  }
  if (text.contains('cancel')) {
    return 'Download cancelled.';
  }
  return 'Something went wrong while starting the model. Please try again.';
}
