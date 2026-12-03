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

  static Offset _moodGazeFor(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.listening => const Offset(0, -0.32),
    BlobFeeling.thinking => const Offset(-0.38, -0.44),
    BlobFeeling.curious => const Offset(0.36, 0.28),
    BlobFeeling.surprised => const Offset(0, -0.46),
    BlobFeeling.tired => const Offset(0, 0.42),
    _ => Offset.zero,
  };

  @override
  void initState() {
    super.initState();
    _random = math.Random(0x5102BEEF);
    _phase = math.pi * 0.3;
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    );
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    // Snappy Lumo/Tenmin-style saccades instead of slow linear drift.
    _gazeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 230),
    );
    _gazeCurve = CurvedAnimation(
      parent: _gazeController,
      curve: Curves.easeOutBack,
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
      duration: const Duration(milliseconds: 380),
    );
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      value: widget.holding ? 1.0 : 0.0,
    );
    if (widget.animate) {
      _float.repeat();
      _scheduleBlink();
      _scheduleWander();
    }
  }

  Offset get _gazeValue =>
      Offset.lerp(_gazeFrom, _gazeTo, _gazeCurve.value) ?? Offset.zero;

  BlobFace get _currentFace => _faceFrom.lerp(
    _faceTo,
    Curves.easeOutBack.transform(_face.value),
  );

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
    _blinkTimer?.cancel();
    _doubleBlinkTimer?.cancel();
    _wanderTimer?.cancel();
    _blink.value = 0;
    _gazeController.reset();
    _gazeFrom = Offset.zero;
    _gazeTo = Offset.zero;
    _gaze = Offset.zero;
  }

  void _scheduleBlink() {
    if (!widget.animate) return;
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 1900 + _random.nextInt(2600)),
      () {
        if (!mounted || !widget.animate) return;
        _blink.forward(from: 0).whenComplete(() {
          if (!mounted || !widget.animate) return;
          _blink.value = 0;
          if (_random.nextDouble() < 0.28) {
            _doubleBlinkTimer?.cancel();
            _doubleBlinkTimer = Timer(const Duration(milliseconds: 115), () {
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
      Duration(milliseconds: 1100 + _random.nextInt(1900)),
      () {
        if (!mounted || !widget.animate) return;
        _gazeFrom = _gazeValue;
        _gazeTo = _random.nextDouble() < 0.25
            ? Offset.zero
            : Offset(
                (_random.nextDouble() * 2 - 1) * 0.82,
                (_random.nextDouble() * 2 - 1) * 0.62,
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
        ]),
        builder: (context, _) {
          // Integer harmonics of 2*pi ensure seamless looping with zero snap.
          final t = animate ? _float.value * math.pi * 2 : 0.0;
          final dx = animate
              ? math.sin(t + _phase) * widget.size * 0.018
              : 0.0;
          final dy = animate
              ? math.sin(t * 2 + _phase) * widget.size * 0.028
              : 0.0;
          final idleTilt = animate ? math.sin(t + _phase) * 0.022 : 0.0;
          final blink = animate
              ? math.sin(math.pi * Curves.easeInOut.transform(_blink.value))
              : 0.0;
          final breathe = animate ? 1.0 + math.sin(t * 2) * 0.018 : 1.0;

          final pressT = Curves.easeOut.transform(_press.value);
          final speakBounce = animate && widget.speaking
              ? widget.level.clamp(0.0, 1.0) * 0.055
              : 0.0;
          final blinkSquash = blink * 0.018;
          final scaleX =
              breathe * (1.0 + pressT * 0.045 - speakBounce * 0.45 + blinkSquash);
          final scaleY =
              breathe * (1.0 - pressT * 0.045 + speakBounce - blinkSquash);

          final face = _currentFace;
          final liveFace = BlobFace(
            eyeHeight: face.eyeHeight * (1.0 + speakBounce * 0.6),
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
            tilt: face.tilt + idleTilt,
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
                  gaze: _gaze + _currentMoodGaze,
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
