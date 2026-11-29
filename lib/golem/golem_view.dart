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
  late final double _phase;
  late final math.Random _random;
  Timer? _blinkTimer;
  Timer? _gazeTimer;
  Offset _gaze = Offset.zero;

  @override
  void initState() {
    super.initState();
    _random = math.Random(widget.profile.seed ^ 0x2545F491);
    _phase = (widget.profile.seed % 997) / 997 * math.pi * 2;
    _float = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 6200 + widget.profile.seed % 2600),
    );
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
    );
    if (widget.animate) {
      _float.repeat();
      _scheduleBlink();
    }
  }

  @override
  void didUpdateWidget(GolemView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _float.repeat();
        _scheduleBlink();
      } else {
        _float.stop();
        _blinkTimer?.cancel();
        _blink.value = 0;
        _gaze = Offset.zero;
      }
    }
  }

  void _scheduleBlink() {
    if (!widget.animate) return;
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 2600 + _random.nextInt(4200)),
      () {
        if (!mounted || !widget.animate) return;
        _blink.forward(from: 0).whenComplete(() {
          if (!mounted) return;
          _blink.value = 0;
          _scheduleBlink();
        });
      },
    );
  }

  void _lookAt(Offset localPosition) {
    if (!widget.interactive) return;
    final half = widget.size / 2;
    final dx = ((localPosition.dx - half) / half).clamp(-1.0, 1.0);
    final dy = ((localPosition.dy - half) / half).clamp(-1.0, 1.0);
    setState(() {
      _gaze = Offset(dx, dy);
    });
    if (!_blink.isAnimating) {
      _blink.forward(from: 0);
    }
    _gazeTimer?.cancel();
    _gazeTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() => _gaze = Offset.zero);
    });
  }

  void _resetGazeSoon() {
    _gazeTimer?.cancel();
    _gazeTimer = Timer(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      setState(() => _gaze = Offset.zero);
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _gazeTimer?.cancel();
    _float.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animate = widget.animate && !reduceMotion;

    Widget painted = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[_float, _blink]),
        builder: (context, _) {
          final t = animate ? _float.value * math.pi * 2 + _phase : _phase;
          final dy = animate ? math.sin(t) * widget.size * 0.017 : 0.0;
          final rotation = animate
              ? math.sin(t * 0.5 + _phase) * 0.018
              : 0.0;
          final scale = animate ? 1 + math.sin(t) * 0.006 : 1.0;
          final blink = widget.animate
              ? math.sin(math.pi * Curves.easeInOut.transform(_blink.value))
              : 0.0;

          return Transform.translate(
            offset: Offset(0, dy),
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
