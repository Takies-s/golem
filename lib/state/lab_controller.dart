import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/reply_cleanup.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:transcribe_cpp/transcribe_cpp.dart';

enum LabPhase { bootstrapping, install, ready, failed }
enum LabState { idle, listening, thinking, speaking }

/// The expression lab: a Tenmin-style voice call. Speech recognition runs
/// fully on-device through transcribe_cpp — no Google keyboard, no cloud.
class LabController extends ChangeNotifier {
  LabController();

  final ModelController engine = ModelController();
  final FlutterTts _tts = FlutterTts();

  static const String systemPrompt =
      '$bodyManual Answer the user directly in plain words. Keep it short. '
      'If you are unsure, say so.';

  TranscribeSession? _session;
  LabPhase _phase = LabPhase.bootstrapping;
  LabState _state = LabState.idle;
  BlobFeeling _feeling = BlobFeeling.calm;
  bool _callActive = false;
  bool _asrReady = false;
  bool _muted = false;
  bool _holding = false;
  bool _startingMic = false;
  bool _disposed = false;
  double _level = 0;
  String _heard = '';
  String _reply = '';
  String? _lastRaw;
  String? _error;
  BlobFeeling? _chosenFeeling;
  Timer? _idleTimer;
  Timer? _previewTimer;
  Timer? _levelTimer;
  DateTime _lastActivity = DateTime.now();
  // Bumped whenever a turn is interrupted (barge-in, mute, hang up). Any
  // in-flight generation or speech compares against it and backs off.
  int _turnEpoch = 0;
  final List<({String text, bool isUser})> _history =
      <({String text, bool isUser})>[];

  LabPhase get phase => _phase;
  LabState get state => _state;
  BlobFeeling get feeling => _feeling;
  bool get callActive => _callActive;
  bool get listening => _state == LabState.listening;
  bool get speaking => _state == LabState.speaking;
  bool get speechReady => _asrReady;
  bool get muted => _muted;
  bool get holding => _holding;
  double get level => _level;
  String get heard => _heard;
  String get reply => _reply;
  String? get lastRaw => _lastRaw;
  String? get error => _error ?? engine.error;
  List<({String text, bool isUser})> get history =>
      List<({String text, bool isUser})>.unmodifiable(_history);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> bootstrap() async {
    try {
      await engine.start();
      await _initVoice();
      _syncPhase();
    } catch (error) {
      _error = '$error';
      _phase = LabPhase.failed;
      _notify();
    }
    _idleTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_callActive || _state != LabState.idle) return;
      if (DateTime.now().difference(_lastActivity) >
          const Duration(seconds: 60)) {
        _setFeeling(BlobFeeling.tired);
        _notify();
      }
    });
    _levelTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (_state != LabState.listening && _state != LabState.speaking) {
        if (_level != 0) {
          _level = 0;
          _notify();
        }
        return;
      }
      final t = DateTime.now().millisecondsSinceEpoch / 1000;
      if (_state == LabState.speaking) {
        _level =
            (0.32 + 0.28 * math.sin(t * 7.5) + 0.18 * math.cos(t * 13.0))
                .clamp(0.0, 1.0);
      } else {
        _level = (0.22 + 0.18 * math.sin(t * 5.0) + 0.1 * math.sin(t * 11.0))
            .clamp(0.0, 1.0);
      }
      _notify();
    });
  }

  Future<void> install() async {
    _error = null;
    await engine.install();
    await _initVoice();
    _syncPhase();
  }

  Future<void> retry() async {
    _error = null;
    await engine.retry();
    await _initVoice();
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
    _notify();
  }

  Future<void> _initVoice() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      // speak() resolves only when the utterance finishes, so queued
      // sentences play back in order instead of overlapping.
      await _tts.awaitSpeakCompletion(true);
      _tts.setStartHandler(() {
        if (_disposed) return;
        _state = LabState.speaking;
        _setFeeling(_chosenFeeling ?? BlobFeeling.speaking);
        _notify();
      });
      // Completion and cancel are owned by the speech queue; handlers only
      // recover from plugin edge cases.
      _tts.setCompletionHandler(() {});
      _tts.setCancelHandler(() {});
      _tts.setErrorHandler((message) {
        if (_disposed) return;
        _error = 'Voice: $message';
        _finishSpeaking();
      });
    } catch (error) {
      _error = 'Voice: $error';
    }
  }

  Future<void> _initAsr() async {
    if (_asrReady) return;
    try {
      final models = await ModelManager.open();
      final model = await models.ensure(
        const ModelId('moonshine-streaming-tiny-Q8_0'),
      );
      final session = await TranscribeSession.open(model);
      session.text.addListener(() {
        if (_disposed) return;
        _heard = session.text.value.full;
        _notify();
      });
      _session = session;
      _asrReady = true;
    } catch (error) {
      _error = 'Speech: $error';
    }
  }

  Future<void> startCall() async {
    _error = null;
    _callActive = true;
    _noteActivity();
    if (!engine.isReady) {
      await engine.start();
      if (!engine.isReady) {
        _syncPhase();
        return;
      }
    }
    if (!_asrReady) await _initAsr();
    if (!_asrReady) {
      _syncPhase();
      return;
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
    _notify();
  }

  /// Hold the blob to listen. Supports barge-in while thinking or speaking.
  Future<void> holdStart() async {
    _holding = true;
    _notify();
    if (!_callActive) await startCall();
    if (!_holding || !_callActive || _disposed) return;
    if (_state == LabState.speaking || _state == LabState.thinking) {
      _turnEpoch += 1;
      await _tts.stop();
      unawaited(engine.stopCurrent());
      _state = LabState.idle;
    }
    await startListening();
    _notify();
  }

  Future<void> holdEnd() async {
    _holding = false;
    _notify();
    await stopListening();
    _notify();
  }

  Future<void> startListening() async {
    if (!_holding || !_callActive || !_asrReady || _muted || _startingMic) {
      return;
    }
    if (_state != LabState.idle || _session == null) return;
    _startingMic = true;
    await _tts.stop();
    _heard = '';
    _noteActivity();
    _state = LabState.listening;
    _setFeeling(BlobFeeling.listening);
    _notify();
    try {
      await _session!.start();
    } catch (error) {
      _error = 'Mic: $error';
      _state = LabState.idle;
      _setFeeling(BlobFeeling.confused);
      _notify();
      return;
    } finally {
      _startingMic = false;
    }
    // Finger may have lifted while the mic session was still opening.
    if (!_holding && _state == LabState.listening) {
      await stopListening();
    }
  }

  Future<void> stopListening() async {
    if (_startingMic || _state != LabState.listening || _session == null) {
      return;
    }
    await _session!.stop();
    final words = _heard.trim();
    if (words.isEmpty || _isSilenceNoise(words)) {
      _heard = '';
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
      _notify();
      return;
    }
    await _respond(words);
  }

  /// Streaming ASR tends to emit a stock phrase when the mic closes on
  /// near-silence. Those are noise, not the user trying to talk.
  static const Set<String> _silenceNoise = <String>{
    'you', 'thank', 'thanks', 'thank you', 'thank you very much',
    'thanks for watching', 'thank you for watching', 'okay', 'ok',
    'bye', 'bye bye', 'hello', 'hi', 'hey', 'uh', 'uhh', 'uhm', 'um',
    'umm', 'hmm', 'hm', 'mm', 'mmm', 'uh huh', 'mm hmm',
  };

  static bool _isSilenceNoise(String text) {
    final collapsed = text
        .replaceAll(RegExp(r'[.,!?]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    return collapsed.isEmpty || _silenceNoise.contains(collapsed);
  }

  static final RegExp _sentenceBreak = RegExp(r'[.!?…](\s|$)');

  static List<String> _splitForSpeech(String text) {
    final chunks = <String>[];
    var start = 0;
    for (final match in _sentenceBreak.allMatches(text)) {
      final piece = text.substring(start, match.start + 1).trim();
      if (piece.isNotEmpty) chunks.add(piece);
      start = match.end;
    }
    if (start < text.length) {
      final tail = text.substring(start).trim();
      if (tail.isNotEmpty) chunks.add(tail);
    }
    return chunks;
  }

  /// Speaks a fully-formed reply sentence by sentence.
  Future<void> _speakText(String text, int turn) async {
    for (final chunk in _splitForSpeech(text)) {
      if (_disposed || turn != _turnEpoch || !_callActive) return;
      try {
        await _tts.speak(chunk);
      } catch (error) {
        _error = 'Voice: $error';
        return;
      }
    }
    if (!_disposed && turn == _turnEpoch) _finishSpeaking();
  }

  /// Speaks sentence chunks as they arrive and finishes the turn when the
  /// queue drains. Abandoned silently if the turn was interrupted.
  Future<void> _drainSpeech(Stream<String> chunks, int turn) async {
    try {
      await for (final chunk in chunks) {
        if (_disposed || turn != _turnEpoch || !_callActive) return;
        try {
          await _tts.speak(chunk);
        } catch (error) {
          _error = 'Voice: $error';
          return;
        }
      }
    } finally {
      if (!_disposed && turn == _turnEpoch) _finishSpeaking();
    }
  }

  Future<void> _respond(String words) async {
    _noteActivity();
    _state = LabState.thinking;
    _setFeeling(BlobFeeling.thinking);
    _notify();
    _history.add((text: words, isUser: true));

    final turn = ++_turnEpoch;
    try {
      final chat = await engine.startCallChat(systemPrompt);
      if (turn != _turnEpoch || _disposed) return;

      // Speak sentences while the model is still writing so the reply
      // starts as soon as the first line is ready.
      final speech = StreamController<String>();
      final speaker = _drainSpeech(speech.stream, turn);
      var streamed = '';
      var spokenUpTo = 0;
      var replySoFar = '';
      var spokenAny = false;

      void speakReadySentences() {
        while (true) {
          final match = _sentenceBreak.firstMatch(
            streamed.substring(spokenUpTo),
          );
          if (match == null) break;
          final end = spokenUpTo + match.start + 1;
          final raw = streamed.substring(spokenUpTo, end);
          spokenUpTo = end;
          final line = sanitizeReply(stripFeelingTag(raw));
          if (line.isEmpty) continue;
          spokenAny = true;
          replySoFar = replySoFar.isEmpty ? line : '$replySoFar $line';
          _reply = replySoFar;
          _notify();
          speech.add(line);
        }
        final feeling = parseFeeling(streamed);
        if (feeling != null) _chosenFeeling = feeling;
      }

      await engine.stream(chat, words, (token) {
        streamed += token;
        speakReadySentences();
      });
      final tail = sanitizeReply(
        stripFeelingTag(streamed.substring(spokenUpTo)),
      );
      if (tail.isNotEmpty) {
        spokenAny = true;
        replySoFar = replySoFar.isEmpty ? tail : '$replySoFar $tail';
        _reply = replySoFar;
        _notify();
        speech.add(tail);
      }
      final feeling = parseFeeling(streamed);
      if (feeling != null) _chosenFeeling = feeling;
      _lastRaw = streamed.trim();
      await speech.close();
      await speaker;
      if (turn != _turnEpoch || _disposed) return;

      if (spokenAny) {
        _history.add((text: replySoFar, isUser: false));
        return;
      }

      // Nothing survived cleaning: the model only echoed its instructions.
      // One fresh retry, spoken the plain way.
      final fresh = await engine.resetCallChat(systemPrompt);
      if (turn != _turnEpoch || _disposed) return;
      final retry = await engine.stream(fresh, words, (_) {});
      if (turn != _turnEpoch || _disposed) return;
      _chosenFeeling = parseFeeling(retry);
      var reply = sanitizeReply(stripFeelingTag(retry));
      if (reply.isEmpty) reply = 'I did not catch that.';
      _lastRaw = retry.trim();
      _reply = reply;
      _history.add((text: reply, isUser: false));
      if (!_callActive) {
        _state = LabState.idle;
        _setFeeling(_chosenFeeling ?? BlobFeeling.calm);
        _notify();
        return;
      }
      _state = LabState.speaking;
      _setFeeling(_chosenFeeling ?? BlobFeeling.speaking);
      _notify();
      await _speakText(reply, turn);
    } catch (error) {
      if (_disposed || turn != _turnEpoch) return;
      _error = '$error';
      _state = LabState.idle;
      _setFeeling(BlobFeeling.confused);
      _notify();
    }
  }

  void _finishSpeaking() {
    if (_disposed) return;
    if (!_callActive && _state != LabState.speaking) return;
    _state = LabState.idle;
    _setFeeling(_chosenFeeling ?? BlobFeeling.happy);
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(seconds: 2), () {
      if (_state == LabState.idle) {
        _setFeeling(BlobFeeling.calm);
        _notify();
      }
    });
    _notify();
  }

  void previewFeeling(BlobFeeling feeling) {
    _previewTimer?.cancel();
    _state = LabState.idle;
    _setFeeling(feeling);
    _previewTimer = Timer(const Duration(milliseconds: 1400), () {
      if (_state == LabState.idle) {
        _setFeeling(BlobFeeling.calm);
        _notify();
      }
    });
    _notify();
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (_muted && _state == LabState.listening) {
      await _session?.stop();
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
    }
    if (_muted && _state == LabState.speaking) {
      _turnEpoch += 1;
      await _tts.stop();
      _state = LabState.idle;
      _setFeeling(BlobFeeling.calm);
    }
    _notify();
  }

  Future<void> endCall() async {
    _callActive = false;
    _holding = false;
    _turnEpoch += 1;
    if (_state == LabState.listening) await _session?.stop();
    await _tts.stop();
    await engine.stopCurrent();
    _state = LabState.idle;
    _setFeeling(BlobFeeling.calm);
    _notify();
  }

  void clearHistory() {
    _history.clear();
    _reply = '';
    _heard = '';
    _notify();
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
    _disposed = true;
    _idleTimer?.cancel();
    _previewTimer?.cancel();
    _levelTimer?.cancel();
    unawaited(_session?.dispose());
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
