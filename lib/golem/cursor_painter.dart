import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A small triangular "ship" that floats around the blob — the cursor is part
/// of the creature, like Grok's little companion, but with Tenmin-style motion.
class CursorView extends StatefulWidget {
  const CursorView({
    super.key,
    required this.size,
    this.animate = true,
    this.color = const Color(0xFFA99BFF),
  });

  final double size;
  final bool animate;
  final Color color;

  @override
  State<CursorView> createState() => _CursorViewState();
}

class _CursorViewState extends State<CursorView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animate = widget.animate && !reduceMotion;

    return AnimatedBuilder(
      animation: _orbit,
      builder: (context, _) {
        final angle = animate
            ? _orbit.value * math.pi * 2
            : math.pi * 0.25;
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _CursorPainter(
            angle: angle,
            radius: widget.size * 0.36,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class _CursorPainter extends CustomPainter {
  const _CursorPainter({
    required this.angle,
    required this.radius,
    required this.color,
  });

  final double angle;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final x = center.dx + math.cos(angle) * radius;
    final y = center.dy + math.sin(angle) * radius * 0.78;

    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle + math.pi / 2);

    final ship = Path()
      ..moveTo(0, -13)
      ..lineTo(9, 11)
      ..lineTo(0, 5)
      ..lineTo(-9, 11)
      ..close();

    canvas.drawCircle(
      Offset.zero,
      19,
      Paint()..color = color.withValues(alpha: 0.12),
    );
    canvas.drawPath(ship, Paint()..color = color);
    canvas.drawCircle(
      const Offset(0, -2),
      2.2,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CursorPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.color != color;
}
