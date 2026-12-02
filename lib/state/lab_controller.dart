import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/reply_cleanup.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum LabPhase { bootstrapping, install, ready, failed }
enum LabState { idle, listening, thinking, speaking }

/// The expression lab: a Tenmin-style voice call where the model can choose
/// the blob's face with a short [feeling:...] tag.
class LabController extends ChangeNotifier {
  LabController();

  final ModelController engine = ModelController();
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  static const String systemPrompt =
      '$bodyManual Answer the user directly in plain words. Keep it short. '
      'If you are unsure, say so.';

  LabPhase _phase = LabPhase.bootstrapping;
  LabState _state = LabState.idle;
  BlobFeeling _feeling = BlobFeeling.calm;
  bool _callActive = false;
  bool _speechReady = false;
  bool _muted = false;
  bool _holding = false;
  double _level = 0;
  String _heard = '';
  String _reply = '';
  String? _lastRaw;
  String? _error;
  BlobFeeling? _chosenFeeling;
  Timer? _idleTimer;
  Timer? _previewTimer;
  DateTime _lastActivity = DateTime.now();
  final List<({String text, bool isUser})> _history =
      <({String text, bool isUser})>[];

  LabPhase get phase => _phase;
  LabState get state => _state;
  BlobFeeling get feeling => _feeling;
  bool get callActive => _callActive;
  bool get listening => _state == LabState.listening;
  bool get speaking => _state == LabState.speaking;
  bool get speechReady => _speechReady;
  bool get muted => _muted;
  bool get holding => _holding;
  double get level => _level;
  String get heard => _heard;
  String get reply => _reply;
  String? get lastRaw => _lastRaw;
  String? get error => _error ?? engine.error;
  List<({String text, bool isUser})> get history =>
      List<({String text, bool isUser})>.unmodifiable(_history);

  Future<void> bootstrap() async {
    try {
      await engine.start();
      if (engine.isReady) await _initAudio();
      _syncPhase();
    } catch (error) {
      _error = '$error';
      _phase = LabPhase.failed;
      notifyListeners();
    }
    _idleTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_callActive || _state != LabState.idle) return;
      if (DateTime.now().difference(_lastActivity) >
          const Duration(seconds: 60)) {
        _setFeeling(BlobFeeling.tired);
      }
    });
  }

  Future<void> install() async {
    _error = null;
    await engine.install();
    if (engine.isReady) await _initAudio();
    _syncPhase();
  }

  Future<void> retry() async {
    _error = null;
    await engine.retry();
    if (engine.isReady) await _initAudio();
    _syncPhase();
  }

  Future<void> uninstallModel() => engine.uninstall();

  void _syncPhase() {
    _phase = switch (engine.status) {
      EngineStatus.failed => LabPhase.failed,
      EngineStatus.needsInstall || EngineStatus.installing => LabPhase.install,
      EngineStatus.ready => LabPhase.ready,
      _ => LabPhase.bootstrapping,
    };
    if (_error != null) _phase = LabPhase.failed;
    notifyListeners();
  }

  Future<void> _initAudio() async {
    if (_speechReady) return;
    try {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') &&
              _state == LabState.listening) {
            _finishListening();
          }
        },
        onError: (error) {
          _error = 'Speech: ${error.errorMsg}';
          _state = LabState.idle;
          _setFeeling(BlobFeeling.calm);
          notifyListeners();
        },
      );
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setStartHandler(() {
        _state = LabState.speaking;
        _setFeeling(_chosenFeeling ?? BlobFeeling.speaking);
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
        _syncPhase();
        return;
      }
    }
    try {
      await engine.startCallChat(systemPrompt);
    } catch (error) {
      _error = '$error';
      _syncPhase();
      return;
    }
    _state = LabState.idle;
    _setFeeling(BlobFeeling.calm);
    notifyListeners();
  }

  /// Tenmin-style push-to-talk: hold the blob/screen to listen.
  Future<void> holdStart() async {
    _holding = true;
    if (!_callActive) await startCall();
    // The finger may have lifted while the mic was still starting.
    if (!_holding) return;
    if (_callActive) await startListening();
    notifyListeners();
  }

  Future<void> holdEnd() async {
    _holding = false;
    await stopListening();
    if (_state == LabState.listening) {
      await _speech.stop();
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
    }
    notifyListeners();
  }

  Future<void> startListening() async {
    if (!_holding || !_callActive || !_speechReady || _muted) return;
    if (_state != LabState.idle) return;
    await _tts.stop();
    _heard = '';
    _noteActivity();
    _state = LabState.listening;
    _setFeeling(BlobFeeling.listening);
    notifyListeners();
    await _speech.listen(
      onResult: _onSpeechResult,
      onSoundLevelChange: (level) {
        _level = level.clamp(0.0, 1.0);
        notifyListeners();
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 6),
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
    if (_state != LabState.listening) return;
    await _speech.stop();
    final words = _heard.trim();
    if (words.isEmpty) {
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
      notifyListeners();
      // The phone ended the session on silence. Keep listening while held.
      if (_holding) {
        Timer(const Duration(milliseconds: 250), () {
          if (_holding && _state == LabState.idle) startListening();
        });
      }
      return;
    }
    await _respond(words);
  }

  Future<void> stopListening() async {
    if (_state != LabState.listening) return;
    await _speech.stop();
    await _finishListening();
  }

  Future<void> _respond(String words) async {
    _noteActivity();
    _state = LabState.thinking;
    _setFeeling(BlobFeeling.thinking);
    notifyListeners();
    _history.add((text: words, isUser: true));

    try {
      final chat = await engine.startCallChat(systemPrompt);
      var streamed = await engine.stream(chat, words, (_) {});
      _chosenFeeling = parseFeeling(streamed);
      var reply = sanitizeReply(stripFeelingTag(streamed));
      if (reply.isEmpty && stripFeelingTag(streamed).isNotEmpty) {
        reply = stripFeelingTag(streamed);
      }
      if (reply.isEmpty) {
        final fresh = await engine.resetCallChat(systemPrompt);
        streamed = await engine.stream(fresh, words, (_) {});
        _chosenFeeling = parseFeeling(streamed);
        reply = sanitizeReply(stripFeelingTag(streamed));
      }
      _lastRaw = streamed.trim();
      if (reply.isEmpty) reply = 'I did not catch that.';
      _reply = reply;
      _history.add((text: reply, isUser: false));

      if (!_callActive) {
        _state = LabState.idle;
        _setFeeling(_chosenFeeling ?? BlobFeeling.calm);
        notifyListeners();
        return;
      }
      _state = LabState.speaking;
      _setFeeling(_chosenFeeling ?? BlobFeeling.speaking);
      notifyListeners();
      await _tts.speak(reply);
    } catch (error) {
      _error = '$error';
      _state = LabState.idle;
      _setFeeling(BlobFeeling.confused);
      notifyListeners();
    }
  }

  void _finishSpeaking() {
    if (!_callActive && _state != LabState.speaking) return;
    _state = LabState.idle;
    _setFeeling(_chosenFeeling ?? BlobFeeling.happy);
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(seconds: 2), () {
      if (_state == LabState.idle) {
        _setFeeling(BlobFeeling.calm);
        notifyListeners();
      }
    });
    if (_holding) {
      Timer(const Duration(milliseconds: 400), () {
        if (_holding && _state == LabState.idle) startListening();
      });
    }
    notifyListeners();
  }

  /// Lab tool: directly preview a face without waiting for the model.
  void previewFeeling(BlobFeeling feeling) {
    _previewTimer?.cancel();
    _state = LabState.idle;
    _setFeeling(feeling);
    _previewTimer = Timer(const Duration(milliseconds: 1400), () {
      if (_state == LabState.idle) {
        _setFeeling(BlobFeeling.calm);
        notifyListeners();
      }
    });
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (_muted && _state == LabState.listening) {
      await _speech.stop();
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
    }
    notifyListeners();
  }

  Future<void> endCall() async {
    _callActive = false;
    await _speech.stop();
    await _tts.stop();
    await engine.stopCurrent();
    _state = LabState.idle;
    _setFeeling(BlobFeeling.calm);
    notifyListeners();
  }

  void clearHistory() {
    _history.clear();
    _reply = '';
    _heard = '';
    notifyListeners();
  }

  void _noteActivity() {
    _lastActivity = DateTime.now();
  }

  void _setFeeling(BlobFeeling feeling) {
    _feeling = feeling;
    if (feeling != BlobFeeling.calm && feeling != BlobFeeling.tired) {
      _lastActivity = DateTime.now();
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _previewTimer?.cancel();
    unawaited(_speech.stop());
    unawaited(_tts.stop());
    engine.dispose();
    super.dispose();
  }
}

final labControllerProvider = ChangeNotifierProvider<LabController>((ref) {
  final controller = LabController();
  ref.onDispose(controller.dispose);
  unawaited(controller.bootstrap());
  return controller;
});
