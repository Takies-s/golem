import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

enum EngineStatus {
  idle,
  checking,
  needsInstall,
  installing,
  warming,
  ready,
  failed,
}

/// Owns the single on-device model and the long-lived voice-call chat.
class ModelController extends ChangeNotifier {
  ModelController();

  static final InferenceVariant _variant =
      LiteRtLmModels.qwen2_5_1_5bInstruct.q8Ekv4096;
  static const String installFilename =
      'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm';
  static const int contextTokens = 1024;
  static const int maxOutputTokens = 256;

  EngineStatus _status = EngineStatus.idle;
  int _progress = 0;
  String? _error;
  bool _initialized = false;
  InferenceModel? _model;
  InferenceChat? _callChat;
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

  Future<void> uninstall() async {
    await stopCurrent();
    await closeCallChat();
    final model = _model;
    _model = null;
    if (model != null) {
      try {
        await model.close();
      } catch (_) {}
    }
    try {
      await FlutterEdgeAi.uninstallModel(installFilename);
      _set(EngineStatus.needsInstall, progress: 0, error: null);
    } catch (error) {
      _fail(error);
    }
  }

  Future<InferenceChat> startCallChat(String systemPrompt) async {
    if (_status != EngineStatus.ready || _model == null) {
      throw StateError('The golem is not ready yet.');
    }
    final existing = _callChat;
    if (existing != null) return existing;
    final chat = await _model!.openChat(
      systemInstruction: systemPrompt,
      enableThinking: false,
      supportsFunctionCalls: false,
      maxOutputTokens: maxOutputTokens,
      temperature: 0.6,
      topK: 30,
      topP: 0.85,
    );
    _callChat = chat;
    return chat;
  }

  Future<InferenceChat> resetCallChat(String systemPrompt) async {
    final old = _callChat;
    _callChat = null;
    if (old != null) {
      try {
        await old.close();
      } catch (_) {}
    }
    return startCallChat(systemPrompt);
  }

  Future<void> closeCallChat() async {
    final chat = _callChat;
    _callChat = null;
    if (chat == null) return;
    try {
      await chat.close();
    } catch (_) {}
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
      if (identical(_currentChat, chat)) _currentChat = null;
    }
    return buffer.toString();
  }

  Future<void> stopCurrent() async {
    final chat = _currentChat;
    if (chat == null) return;
    try {
      await chat.stopGeneration();
    } catch (_) {}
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
    await closeCallChat();
    final old = _model;
    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: contextTokens,
      preferredBackend: PreferredBackend.cpu,
    );
    if (old != null) {
      try {
        await old.close();
      } catch (_) {}
    }
    _set(EngineStatus.ready, progress: 100);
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
    unawaited(closeCallChat());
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
    return 'No connection. Connect once to download the model, then calls '
        'work offline.';
  }
  if (text.contains('space') || text.contains('storage')) {
    return 'There is not enough free storage for the model.';
  }
  return 'Something went wrong with the model. Please try again.';
}
