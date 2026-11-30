import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/core/theme.dart';

enum GolemGlyph {
  menu,
  close,
  plus,
  sliders,
  arrowUp,
  stop,
  search,
  back,
  check,
  chevronRight,
  trash,
  more,
  spark,
  mic,
}

class GolemGlyphView extends StatelessWidget {
  const GolemGlyphView({
    super.key,
    required this.glyph,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.6,
  });

  final GolemGlyph glyph;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GlyphPainter(
          glyph: glyph,
          color: color ?? GolemPalette.of(context).fg,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter({
    required this.glyph,
    required this.color,
    required this.strokeWidth,
  });

  final GolemGlyph glyph;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 24;
    canvas.save();
    canvas.translate(
      (size.width - 24 * unit) / 2,
      (size.height - 24 * unit) / 2,
    );
    canvas.scale(unit);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case GolemGlyph.menu:
        canvas.drawLine(const Offset(3, 8), const Offset(19, 8), stroke);
        canvas.drawLine(const Offset(3, 15), const Offset(14, 15), stroke);
      case GolemGlyph.close:
        canvas.drawLine(const Offset(6.5, 6.5), const Offset(17.5, 17.5), stroke);
        canvas.drawLine(const Offset(17.5, 6.5), const Offset(6.5, 17.5), stroke);
      case GolemGlyph.plus:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), stroke);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), stroke);
      case GolemGlyph.sliders:
        canvas.drawLine(const Offset(3, 7), const Offset(21, 7), stroke);
        canvas.drawLine(const Offset(3, 12), const Offset(21, 12), stroke);
        canvas.drawLine(const Offset(3, 17), const Offset(21, 17), stroke);
        for (final knob in const [
          Offset(8, 7),
          Offset(16, 12),
          Offset(10.5, 17),
        ]) {
          canvas.drawCircle(
            knob,
            3.2,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
          canvas.drawCircle(knob, 1.4, fill);
        }
      case GolemGlyph.arrowUp:
        canvas.drawLine(const Offset(12, 19), const Offset(12, 5.5), stroke);
        canvas.drawLine(const Offset(6, 11.5), const Offset(12, 5.5), stroke);
        canvas.drawLine(const Offset(18, 11.5), const Offset(12, 5.5), stroke);
      case GolemGlyph.stop:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7.5, 7.5, 9, 9),
            const Radius.circular(2.2),
          ),
          fill,
        );
      case GolemGlyph.search:
        canvas.drawCircle(const Offset(10.5, 10.5), 5.8, stroke);
        canvas.drawLine(const Offset(15, 15), const Offset(19.5, 19.5), stroke);
      case GolemGlyph.back:
        canvas.drawLine(const Offset(19, 12), const Offset(6, 12), stroke);
        canvas.drawLine(const Offset(11.5, 6.5), const Offset(6, 12), stroke);
        canvas.drawLine(const Offset(11.5, 17.5), const Offset(6, 12), stroke);
      case GolemGlyph.check:
        canvas.drawLine(const Offset(5, 12.5), const Offset(10, 17.5), stroke);
        canvas.drawLine(const Offset(10, 17.5), const Offset(19, 7), stroke);
      case GolemGlyph.chevronRight:
        canvas.drawLine(const Offset(9, 6), const Offset(15, 12), stroke);
        canvas.drawLine(const Offset(15, 12), const Offset(9, 18), stroke);
      case GolemGlyph.trash:
        canvas.drawLine(const Offset(4, 7), const Offset(20, 7), stroke);
        canvas.drawLine(const Offset(9, 7), const Offset(9.5, 4), stroke);
        canvas.drawLine(const Offset(9.5, 4), const Offset(14.5, 4), stroke);
        canvas.drawLine(const Offset(14.5, 4), const Offset(15, 7), stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 7, 12, 13),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(10, 11), const Offset(10, 16), stroke);
        canvas.drawLine(const Offset(14, 11), const Offset(14, 16), stroke);
      case GolemGlyph.more:
        for (final x in const [7.0, 12.0, 17.0]) {
          canvas.drawCircle(Offset(x, 12), 1.5, fill);
        }
      case GolemGlyph.spark:
        final path = Path()
          ..moveTo(12, 3)
          ..cubicTo(13.2, 8.2, 15.8, 10.8, 21, 12)
          ..cubicTo(15.8, 13.2, 13.2, 15.8, 12, 21)
          ..cubicTo(10.8, 15.8, 8.2, 13.2, 3, 12)
          ..cubicTo(8.2, 10.8, 10.8, 8.2, 12, 3)
          ..close();
        canvas.drawPath(path, fill);
      case GolemGlyph.mic:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 3, 6, 11),
            const Radius.circular(3),
          ),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(6, 12)
            ..quadraticBezierTo(6, 18, 12, 18)
            ..quadraticBezierTo(18, 18, 18, 12),
          stroke,
        );
        canvas.drawLine(const Offset(12, 18), const Offset(12, 21), stroke);
        canvas.drawLine(const Offset(9, 21), const Offset(15, 21), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

class GlyphButton extends StatelessWidget {
  const GlyphButton({
    super.key,
    required this.glyph,
    required this.semanticLabel,
    this.onTap,
    this.size = 40,
    this.glyphSize = 20,
    this.color,
    this.background,
    this.bordered = false,
    this.strokeWidth = 1.6,
  });

  final GolemGlyph glyph;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double size;
  final double glyphSize;
  final Color? color;
  final Color? background;
  final bool bordered;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    final fg = color ?? palette.fg;
    final bg = background ?? Colors.transparent;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(size / 2),
      side: bordered ? BorderSide(color: palette.line) : BorderSide.none,
    );

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        waitDuration: const Duration(milliseconds: 600),
        child: Material(
          color: bg,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: GolemGlyphView(
                  glyph: glyph,
                  size: glyphSize,
                  color: onTap == null ? palette.faint : fg,
                  strokeWidth: strokeWidth,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three quiet dots used where a spinner would normally go.
class GolemDots extends StatefulWidget {
  const GolemDots({
    super.key,
    this.color,
    this.dotSize = 3,
    this.gap = 5,
    this.period = const Duration(milliseconds: 1200),
  });

  final Color? color;
  final double dotSize;
  final double gap;
  final Duration period;

  @override
  State<GolemDots> createState() => _GolemDotsState();
}

class _GolemDotsState extends State<GolemDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? GolemPalette.of(context).muted;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: widget.gap),
              _Dot(
                size: widget.dotSize,
                color: color,
                opacity: _opacityFor(i),
              ),
            ],
          ],
        );
      },
    );
  }

  double _opacityFor(int index) {
    final phase = (_controller.value - index * 0.16) % 1.0;
    final wave = math.sin(phase * math.pi).clamp(0.0, 1.0);
    return 0.25 + wave * 0.75;
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color, required this.opacity});

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
