import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/golem/golem_painter.dart';
import 'package:golem/golem/golem_profile.dart';

class GolemView extends StatefulWidget {
  const GolemView({
    super.key,
    required this.profile,
    this.size = 156,
    this.animate = true,
    this.interactive = true,
  });

  final GolemProfile profile;
  final double size;
  final bool animate;
  final bool interactive;

  @override
  State<GolemView> createState() => _GolemViewState();
}

class _GolemViewState extends State<GolemView>
    with TickerProviderStateMixin {
  late final AnimationController _float;
  late final AnimationController _blink;
  late final AnimationController _gazeController;
  late final CurvedAnimation _gazeCurve;
  late final double _phase;
  late final math.Random _random;
  Timer? _blinkTimer;
  Timer? _doubleBlinkTimer;
  Timer? _gazeTimer;
  Timer? _wanderTimer;
  Offset _gazeFrom = Offset.zero;
  Offset _gazeTo = Offset.zero;
  Offset _gaze = Offset.zero;

  @override
  void initState() {
    super.initState();
    _random = math.Random(widget.profile.seed ^ 0x2545F491);
    _phase = (widget.profile.seed % 997) / 997 * math.pi * 2;
    _float = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 5800 + widget.profile.seed % 2400),
    );
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 205),
    );
    _gazeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _gazeCurve = CurvedAnimation(
      parent: _gazeController,
      curve: Curves.easeInOut,
    );
    _gazeController.addListener(() {
      _gaze = _gazeValue;
    });
    if (widget.animate) {
      _float.repeat();
      _scheduleBlink();
      _scheduleWander();
    }
  }

  Offset get _gazeValue =>
      Offset.lerp(_gazeFrom, _gazeTo, _gazeCurve.value) ?? Offset.zero;

  @override
  void didUpdateWidget(GolemView oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    _gazeTimer?.cancel();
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
      Duration(milliseconds: 1800 + _random.nextInt(3000)),
      () {
        if (!mounted || !widget.animate) return;
        _blink.forward(from: 0).whenComplete(() {
          if (!mounted || !widget.animate) return;
          _blink.value = 0;
          // An occasional second blink reads as a real, uneven rhythm.
          if (_random.nextDouble() < 0.22) {
            _doubleBlinkTimer?.cancel();
            _doubleBlinkTimer = Timer(const Duration(milliseconds: 140), () {
              if (!mounted || !widget.animate) return;
              _blink.forward(from: 0).whenComplete(() {
                if (!mounted) return;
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
      Duration(milliseconds: 1700 + _random.nextInt(2600)),
      () {
        if (!mounted || !widget.animate) return;
        final target = _random.nextDouble() < 0.25
            ? Offset.zero
            : Offset(
                (_random.nextDouble() * 2 - 1) * 0.7,
                (_random.nextDouble() * 2 - 1) * 0.45,
              );
        _moveGazeTo(target);
        _scheduleWander();
      },
    );
  }

  void _moveGazeTo(Offset target) {
    _gazeFrom = _gazeValue;
    _gazeTo = target;
    _gazeController.forward(from: 0);
  }

  void _lookAt(Offset localPosition) {
    if (!widget.interactive) return;
    final half = widget.size / 2;
    final dx = ((localPosition.dx - half) / half).clamp(-1.0, 1.0);
    final dy = ((localPosition.dy - half) / half).clamp(-1.0, 1.0);
    _wanderTimer?.cancel();
    _moveGazeTo(Offset(dx, dy));
    if (!_blink.isAnimating) {
      _blink.forward(from: 0);
    }
  }

  void _resetGazeSoon() {
    _gazeTimer?.cancel();
    _gazeTimer = Timer(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      _moveGazeTo(Offset.zero);
      _scheduleWander();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _doubleBlinkTimer?.cancel();
    _gazeTimer?.cancel();
    _wanderTimer?.cancel();
    _float.dispose();
    _blink.dispose();
    _gazeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animate = widget.animate && !reduceMotion;

    Widget painted = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _float,
          _blink,
          _gazeController,
        ]),
        builder: (context, _) {
          final t = animate ? _float.value * math.pi * 2 + _phase : _phase;
          final dx = animate
              ? math.sin(t * 0.62 + _phase * 0.5) * widget.size * 0.010
              : 0.0;
          final dy = animate
              ? (math.sin(t) * 0.019 +
                      math.sin(t * 0.37 + _phase) * 0.010) *
                  widget.size
              : 0.0;
          final rotation = animate
              ? math.sin(t * 0.5 + _phase) * 0.055 +
                  math.sin(t * 0.21) * 0.018
              : 0.0;
          final scale = animate ? 1 + math.sin(t) * 0.008 : 1.0;
          final blink = widget.animate
              ? math.sin(math.pi * Curves.easeInOut.transform(_blink.value))
              : 0.0;

          return Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(
              angle: rotation,
              child: Transform.scale(
                scale: scale,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: GolemPainter(
                    profile: widget.profile,
                    gaze: _gaze,
                    blink: blink,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!widget.interactive) return painted;

    return Semantics(
      image: true,
      label: '${widget.profile.name}, a ${widget.profile.shape.id} golem. '
          'Tap to get their attention.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _lookAt(details.localPosition),
        onTapUp: (_) => _resetGazeSoon(),
        onPanUpdate: (details) => _lookAt(details.localPosition),
        onPanEnd: (_) => _resetGazeSoon(),
        onTapCancel: _resetGazeSoon,
        child: SizedBox.square(dimension: widget.size, child: painted),
      ),
    );
  }
}
