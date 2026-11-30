import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:golem/core/reply_cleanup.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/golem/golem_expression.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum CallState { idle, listening, thinking, speaking }

enum CallPhase { bootstrapping, install, ready, failed }

/// A phone-call style conversation. The brain and the spoken voice stay on the
/// device; only speech-to-text uses the network.
class CallController extends ChangeNotifier {
  CallController(this.profile);

  final GolemProfile profile;
  final ModelController engine = ModelController();
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  CallState _state = CallState.idle;
  GolemMood _mood = GolemMood.idle;
  bool _callActive = false;
  bool _speechReady = false;
  bool _muted = false;
  double _level = 0;
  String _heard = '';
  String _reply = '';
  String? _error;
  String? _lastRawReply;
  Timer? _idleTimer;
  DateTime _lastActivity = DateTime.now();
  final List<({String text, bool isUser})> _history =
      <({String text, bool isUser})>[];

  CallState get state => _state;
  GolemMood get mood => _mood;
  bool get callActive => _callActive;
  bool get listening => _state == CallState.listening;
  bool get speaking => _state == CallState.speaking;
  bool get muted => _muted;
  bool get speechReady => _speechReady;
  double get level => _level;
  String get heard => _heard;
  String get reply => _reply;
  String? get error => _error ?? engine.error;
  String? get lastRawReply => _lastRawReply;
  List<({String text, bool isUser})> get history =>
      List<({String text, bool isUser})>.unmodifiable(_history);

  CallPhase get phase {
    if (engine.status == EngineStatus.failed || _error != null) {
      return CallPhase.failed;
    }
    return switch (engine.status) {
      EngineStatus.needsInstall || EngineStatus.installing => CallPhase.install,
      EngineStatus.checking || EngineStatus.idle || EngineStatus.warming =>
        CallPhase.bootstrapping,
      EngineStatus.ready => CallPhase.ready,
      EngineStatus.failed => CallPhase.failed,
    };
  }

  // The old AppPhase is reused for splash/install screens. `warming` is a
  // separate flag so a ready-but-still-initialising app shows the call screen.
  bool get warming => engine.status == EngineStatus.warming;

  Future<void> bootstrap() async {
    try {
      await engine.start();
      if (engine.isReady) await _initAudio();
    } catch (error) {
      _error = '$error';
      notifyListeners();
    }
    _idleTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_callActive || _mood != GolemMood.idle) return;
      if (DateTime.now().difference(_lastActivity) >
          const Duration(seconds: 60)) {
        _setMood(GolemMood.sleepy);
      }
    });
    notifyListeners();
  }

  Future<void> install() async {
    _error = null;
    await engine.install();
    if (engine.isReady) await _initAudio();
    notifyListeners();
  }

  Future<void> retry() async {
    _error = null;
    await engine.retry();
    if (engine.isReady) await _initAudio();
    notifyListeners();
  }

  Future<void> uninstallModel() => engine.uninstall();

  void clearHistory() {
    _history.clear();
    _reply = '';
    _heard = '';
    notifyListeners();
  }

  Future<void> _initAudio() async {
    if (_speechReady) return;
    try {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (_state == CallState.listening) _finishListening();
          }
        },
        onError: (error) {
          _error = 'Speech: ${error.errorMsg}';
          _state = CallState.idle;
          _setMood(GolemMood.idle);
          notifyListeners();
        },
      );
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setStartHandler(() {
        _state = CallState.speaking;
        _setMood(GolemMood.speaking);
        notifyListeners();
      });
      _tts.setCompletionHandler(_finishSpeaking);
      _tts.setCancelHandler(_finishSpeaking);
      _tts.setErrorHandler((message) {
        _error = 'Voice: $message';
        _finishSpeaking();
      });
    } catch (error) {
      _error = 'Audio: $error';
    }
  }

  Future<void> startCall() async {
    _error = null;
    _callActive = true;
    _noteActivity();
    if (!engine.isReady || !_speechReady) {
      await _initAudio();
      if (!engine.isReady || !_speechReady) {
        notifyListeners();
        return;
      }
    }
    try {
      await engine.startCallChat(profile.systemPrompt);
    } catch (error) {
      _error = '$error';
      notifyListeners();
      return;
    }
    _state = CallState.idle;
    _setMood(GolemMood.idle);
    notifyListeners();
    await startListening();
  }

  Future<void> startListening() async {
    if (!_callActive || !_speechReady || _muted) return;
    if (_state == CallState.listening ||
        _state == CallState.thinking ||
        _state == CallState.speaking) {
      return;
    }
    await _tts.stop();
    _heard = '';
    _noteActivity();
    _state = CallState.listening;
    _setMood(GolemMood.listening);
    notifyListeners();
    await _speech.listen(
      onResult: _onSpeechResult,
      onSoundLevelChange: (level) {
        _level = level.clamp(0.0, 1.0);
        notifyListeners();
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 1),
        cancelOnError: false,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    _heard = result.recognizedWords;
    if (result.finalResult) _finishListening();
    notifyListeners();
  }

  Future<void> _finishListening() async {
    if (_state != CallState.listening) return;
    await _speech.stop();
    final words = _heard.trim();
    if (words.isEmpty) {
      _state = CallState.idle;
      _setMood(GolemMood.idle);
      notifyListeners();
      return;
    }
    await _respond(words);
  }

  Future<void> stopListening() async {
    if (_state != CallState.listening) return;
    await _speech.stop();
    await _finishListening();
  }

  Future<void> _respond(String words) async {
    _noteActivity();
    _state = CallState.thinking;
    _setMood(GolemMood.thinking);
    notifyListeners();
    _history.add((text: words, isUser: true));

    try {
      final chat = await engine.startCallChat(profile.systemPrompt);
      var streamed = await engine.stream(chat, words, (_) {});
      var reply = sanitizeReply(streamed).trim();
      if (reply.isEmpty || looksLikePromptEcho(reply)) {
        final fresh = await engine.resetCallChat(profile.systemPrompt);
        streamed = await engine.stream(fresh, words, (_) {});
        reply = sanitizeReply(streamed).trim();
      }
      if (reply.isEmpty && streamed.trim().isNotEmpty) {
        reply = stripEmoji(streamed).trim();
      }
      if (reply.isEmpty) reply = 'I did not hear that.';
      _reply = reply;
      _lastRawReply = streamed.trim();
      _history.add((text: reply, isUser: false));

      if (!_callActive) {
        _state = CallState.idle;
        _setMood(GolemMood.idle);
        notifyListeners();
        return;
      }
      _state = CallState.speaking;
      _setMood(GolemMood.speaking);
      notifyListeners();
      await _tts.speak(reply);
    } catch (error) {
      _error = '$error';
      _state = CallState.idle;
      _setMood(GolemMood.confused);
      notifyListeners();
    }
  }

  void _finishSpeaking() {
    if (!_callActive) return;
    _state = CallState.idle;
    _setMood(GolemMood.happy);
    Timer(const Duration(milliseconds: 900), () {
      if (_callActive && _state == CallState.idle) _setMood(GolemMood.idle);
    });
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (_muted && _state == CallState.listening) {
      await _speech.stop();
      _state = CallState.idle;
      _setMood(GolemMood.idle);
    }
    notifyListeners();
  }

  Future<void> endCall() async {
    _callActive = false;
    await _speech.stop();
    await _tts.stop();
    await engine.stopCurrent();
    _state = CallState.idle;
    _setMood(GolemMood.idle);
    notifyListeners();
  }

  void _noteActivity() {
    _lastActivity = DateTime.now();
    if (_mood == GolemMood.sleepy) _setMood(GolemMood.idle);
  }

  void _setMood(GolemMood mood) {
    _mood = mood;
    if (mood != GolemMood.idle && mood != GolemMood.sleepy) {
      _lastActivity = DateTime.now();
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    unawaited(_speech.stop());
    unawaited(_tts.stop());
    engine.dispose();
    super.dispose();
  }
}

final callProfileProvider = Provider<GolemProfile>((ref) {
  return GolemProfile.fromSeed(GolemProfile.newSeed());
});

final callControllerProvider = ChangeNotifierProvider<CallController>((ref) {
  final controller = CallController(ref.watch(callProfileProvider));
  ref.onDispose(controller.dispose);
  unawaited(controller.bootstrap());
  return controller;
});
