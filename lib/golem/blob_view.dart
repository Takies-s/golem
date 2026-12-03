import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/golem/blob_painter.dart';

class BlobView extends StatefulWidget {
  const BlobView({
    super.key,
    required this.feeling,
    this.size = 180,
    this.animate = true,
    this.color = const Color(0xFF6D5EF8),
    this.holding = false,
    this.speaking = false,
    this.level = 0.0,
  });

  final BlobFeeling feeling;
  final double size;
  final bool animate;
  final Color color;
  final bool holding;
  final bool speaking;
  final double level;

  @override
  State<BlobView> createState() => _BlobViewState();
}

class _BlobViewState extends State<BlobView> with TickerProviderStateMixin {
  late final AnimationController _float;
  late final AnimationController _blink;
  late final AnimationController _gazeController;
  late final CurvedAnimation _gazeCurve;
  late final AnimationController _face;
  late final AnimationController _press;
  late final AnimationController _speak;
  late final double _phase;
  late final math.Random _random;
  late BlobFace _faceFrom;
  late BlobFace _faceTo;
  late Offset _moodGazeFrom;
  late Offset _moodGazeTo;
  Timer? _blinkTimer;
  Timer? _doubleBlinkTimer;
  Timer? _wanderTimer;
  Offset _gazeFrom = Offset.zero;
  Offset _gazeTo = Offset.zero;
  Offset _gaze = Offset.zero;
  double _smoothLevel = 0;
  double _energy = 1.0;
  double _sag = 0.0;
  double _think = 0.0;

  // Gentle overshoot so face morphs land with a little life instead of
  // parking dead-center.
  static const Curve _faceCurve = Cubic(0.3, 1.27, 0.42, 1.0);

  // Blinks close fast and reopen slower; a symmetric sine reads mechanical.
  static double _blinkShape(double t) {
    const closeAt = 0.36;
    if (t <= 0) return 0;
    if (t < closeAt) return Curves.easeInSine.transform(t / closeAt);
    return 1.0 - Curves.easeOutSine.transform((t - closeAt) / (1 - closeAt));
  }

  static Offset _moodGazeFor(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.listening => const Offset(0, -0.18),
    BlobFeeling.thinking => const Offset(-0.28, -0.30),
    BlobFeeling.curious => const Offset(0.26, 0.18),
    BlobFeeling.surprised => const Offset(0, -0.24),
    BlobFeeling.sad => const Offset(0, 0.30),
    BlobFeeling.annoyed => const Offset(0.22, -0.08),
    BlobFeeling.proud => const Offset(0, -0.15),
    BlobFeeling.tired => const Offset(0, 0.25),
    _ => Offset.zero,
  };

  // Heavy feelings droop and drift slowly; excited ones bounce. Smoothed
  // every frame so feeling changes never snap the body.
  static double _energyFor(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.tired => 0.50,
    BlobFeeling.sad => 0.65,
    BlobFeeling.thinking => 0.80,
    BlobFeeling.annoyed => 0.85,
    BlobFeeling.confused => 0.90,
    BlobFeeling.calm => 1.00,
    BlobFeeling.curious => 1.10,
    BlobFeeling.speaking => 1.10,
    BlobFeeling.listening => 1.15,
    BlobFeeling.proud => 1.25,
    BlobFeeling.surprised => 1.30,
    BlobFeeling.happy => 1.35,
  };

  static double _sagFor(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.tired => 0.020,
    BlobFeeling.sad => 0.012,
    _ => 0.0,
  };

  @override
  void initState() {
    super.initState();
    _random = math.Random(0x5102BEEF);
    _phase = math.pi * 0.3;
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6800),
    );
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
    );
    _gazeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _gazeCurve = CurvedAnimation(
      parent: _gazeController,
      curve: Curves.easeInOutCubic,
    );
    _gazeController.addListener(() {
      _gaze = _gazeValue;
    });
    _faceFrom = BlobFace.forFeeling(widget.feeling);
    _faceTo = _faceFrom;
    _moodGazeFrom = _moodGazeFor(widget.feeling);
    _moodGazeTo = _moodGazeFrom;
    _face = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: widget.holding ? 1.0 : 0.0,
    );
    _speak = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (widget.animate) {
      _float.repeat();
      if (widget.speaking) _speak.repeat();
      _scheduleBlink();
      _scheduleWander();
    }
  }

  Offset get _gazeValue =>
      Offset.lerp(_gazeFrom, _gazeTo, _gazeCurve.value) ?? Offset.zero;

  BlobFace get _currentFace =>
      _faceFrom.lerp(_faceTo, _faceCurve.transform(_face.value));

  Offset get _currentMoodGaze =>
      Offset.lerp(
        _moodGazeFrom,
        _moodGazeTo,
        Curves.easeOutCubic.transform(_face.value),
      ) ??
      Offset.zero;

  @override
  void didUpdateWidget(BlobView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.feeling != oldWidget.feeling) {
      _faceFrom = _currentFace;
      _faceTo = BlobFace.forFeeling(widget.feeling);
      _moodGazeFrom = _currentMoodGaze;
      _moodGazeTo = _moodGazeFor(widget.feeling);
      _face.forward(from: 0);
    }
    if (widget.holding != oldWidget.holding) {
      if (widget.holding) {
        _press.forward();
      } else {
        _press.reverse();
      }
    }
    if (widget.speaking != oldWidget.speaking ||
        widget.animate != oldWidget.animate) {
      if (widget.animate && widget.speaking) {
        _speak.repeat();
      } else {
        _speak.stop();
        _speak.value = 0;
      }
    }
    if (widget.animate == oldWidget.animate) return;
    if (widget.animate) {
      _float.repeat();
      _scheduleBlink();
      _scheduleWander();
    } else {
      _stopIdle();
    }
  }

  void _stopIdle() {
    _float.stop();
    _speak.stop();
    _blinkTimer?.cancel();
    _doubleBlinkTimer?.cancel();
    _wanderTimer?.cancel();
    _blink.value = 0;
    _gazeController.reset();
    _gazeFrom = Offset.zero;
    _gazeTo = Offset.zero;
    _gaze = Offset.zero;
    _smoothLevel = 0;
  }

  void _scheduleBlink() {
    if (!widget.animate) return;
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 2400 + _random.nextInt(2800)),
      () {
        if (!mounted || !widget.animate) return;
        _blink.forward(from: 0).whenComplete(() {
          if (!mounted || !widget.animate) return;
          _blink.value = 0;
          if (_random.nextDouble() < 0.24) {
            _doubleBlinkTimer?.cancel();
            _doubleBlinkTimer = Timer(const Duration(milliseconds: 140), () {
              if (!mounted || !widget.animate) return;
              _blink.forward(from: 0).whenComplete(() {
                if (!mounted || !widget.animate) return;
                _blink.value = 0;
                _scheduleBlink();
              });
            });
          } else {
            _scheduleBlink();
          }
        });
      },
    );
  }

  void _scheduleWander() {
    if (!widget.animate) return;
    _wanderTimer?.cancel();
    _wanderTimer = Timer(
      Duration(milliseconds: 2400 + _random.nextInt(2600)),
      () {
        if (!mounted || !widget.animate) return;
        _gazeFrom = _gazeValue;
        _gazeTo = _random.nextDouble() < 0.3
            ? Offset.zero
            : Offset(
                (_random.nextDouble() * 2 - 1) * 0.55,
                (_random.nextDouble() * 2 - 1) * 0.40,
              );
        _gazeController.forward(from: 0);
        _scheduleWander();
      },
    );
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _doubleBlinkTimer?.cancel();
    _wanderTimer?.cancel();
    _float.dispose();
    _blink.dispose();
    _gazeController.dispose();
    _face.dispose();
    _press.dispose();
    _speak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animate = widget.animate && !reduceMotion;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _float,
          _blink,
          _gazeController,
          _face,
          _press,
          _speak,
        ]),
        builder: (context, _) {
          // Integer harmonics of 2*pi ensure seamless looping with zero snap.
          // Layered harmonics keep the drift from reading as a single sine.
          final t = animate ? _float.value * math.pi * 2 : 0.0;
          _energy += (_energyFor(widget.feeling) - _energy) * 0.06;
          _sag += (_sagFor(widget.feeling) - _sag) * 0.06;
          _think +=
              ((widget.feeling == BlobFeeling.thinking ? 1.0 : 0.0) - _think) *
              0.06;
          final dx = animate
              ? (math.sin(t + _phase) * 0.012 +
                        math.sin(t * 2 + _phase * 1.7) * 0.006) *
                    _energy *
                    widget.size
              : 0.0;
          final dy = animate
              ? (math.sin(t * 2 + _phase) * 0.018 +
                        math.cos(t * 3 + _phase * 0.6) * 0.005) *
                    _energy *
                    widget.size +
                  _sag * widget.size
              : 0.0;
          final idleTilt = animate
              ? (math.sin(t + _phase) * 0.014 +
                    math.sin(t * 2 + _phase * 1.3) * 0.006) *
                _energy
              : 0.0;
          final blink = animate ? _blinkShape(_blink.value) : 0.0;
          final breathe =
              1.0 + (animate ? math.sin(t * 2) * 0.014 * (0.6 + 0.4 * _energy) : 0.0);

          _smoothLevel +=
              (widget.level.clamp(0.0, 1.0) - _smoothLevel) * 0.35;
          final pressT = Curves.easeOut.transform(_press.value);
          final st = _speak.value * math.pi * 2;
          final vsyncSpeak = animate && widget.speaking
              ? (0.45 + 0.35 * math.sin(st * 2) + 0.2 * math.cos(st * 3))
                    .clamp(0.0, 1.0)
              : 0.0;
          final speakBounce =
              math.max(vsyncSpeak, _smoothLevel) *
              (animate && widget.speaking ? 0.045 : 0.0);
          final speakTilt = animate && widget.speaking
              ? math.sin(st) * 0.018 + math.sin(st * 2 + 1.1) * 0.008
              : 0.0;
          // While thinking the eyes wander as if searching for words.
          final thinkDrift = Offset(
            math.sin(t + _phase) * 0.12 * _think,
            math.sin(t * 2 + _phase) * 0.07 * _think,
          );
          final blinkSquash = blink * 0.014;
          final scaleX =
              breathe * (1.0 + pressT * 0.04 - speakBounce * 0.45 + blinkSquash);
          final scaleY =
              breathe * (1.0 - pressT * 0.04 + speakBounce - blinkSquash);

          final face = _currentFace;
          final liveFace = BlobFace(
            eyeHeight: face.eyeHeight * (1.0 + speakBounce * 0.5),
            eyeWidth: face.eyeWidth,
            eyeArc: face.eyeArc,
            eyeLift: face.eyeLift,
            leftRotate: face.leftRotate,
            rightRotate: face.rightRotate,
            leftScaleX: face.leftScaleX,
            leftScaleY: face.leftScaleY,
            rightScaleX: face.rightScaleX,
            rightScaleY: face.rightScaleY,
            leftLift: face.leftLift,
            rightLift: face.rightLift,
            topLid: face.topLid,
            bottomLid: face.bottomLid,
            lidAngle: face.lidAngle,
            tilt: face.tilt + idleTilt + speakTilt,
            glow: face.glow,
          );

          return Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            child: Transform.translate(
              offset: Offset(dx, dy),
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: BlobPainter(
                  feeling: liveFace,
                  gaze: _gaze + _currentMoodGaze + thinkDrift,
                  blink: blink,
                  color: widget.color,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
