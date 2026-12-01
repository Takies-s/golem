import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/core/emotion.dart';

/// Eye/body parameters for one feeling. Everything is drawn with the two
/// filled eyes and a slight body tilt — no mouth, no emoji, no sound.
@immutable
class BlobFace {
  const BlobFace({
    this.eyeHeight = 1.0,
    this.eyeWidth = 1.0,
    this.eyeArc = 0.0,
    this.eyeLift = 0.0,
    this.leftSquint = 1.0,
    this.rightSquint = 1.0,
    this.tilt = 0.0,
    this.glow = 1.0,
  });

  final double eyeHeight;
  final double eyeWidth;
  final double eyeArc;
  final double eyeLift;
  final double leftSquint;
  final double rightSquint;
  final double tilt;
  final double glow;

  static const calm = BlobFace();

  static BlobFace forFeeling(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.calm => const BlobFace(),
    BlobFeeling.listening => const BlobFace(
      eyeHeight: 0.96,
      eyeWidth: 1.08,
      glow: 1.25,
    ),
    BlobFeeling.thinking => const BlobFace(
      eyeHeight: 0.78,
      eyeWidth: 0.96,
      eyeLift: -0.02,
      tilt: 0.035,
      glow: 1.45,
    ),
    BlobFeeling.speaking => const BlobFace(
      eyeHeight: 0.95,
      eyeWidth: 1.03,
      tilt: 0.015,
      glow: 1.2,
    ),
    BlobFeeling.happy => const BlobFace(
      eyeArc: 1.0,
      eyeWidth: 1.06,
      glow: 1.2,
    ),
    BlobFeeling.curious => const BlobFace(
      eyeHeight: 1.16,
      eyeWidth: 0.94,
      eyeLift: -0.03,
      tilt: -0.02,
    ),
    BlobFeeling.surprised => const BlobFace(
      eyeHeight: 1.28,
      eyeWidth: 1.14,
      eyeLift: -0.04,
      tilt: -0.03,
      glow: 1.3,
    ),
    BlobFeeling.confused => const BlobFace(
      eyeHeight: 0.92,
      leftSquint: 0.45,
      tilt: 0.07,
    ),
    BlobFeeling.sad => const BlobFace(
      eyeHeight: 0.72,
      eyeLift: 0.04,
      leftSquint: 0.8,
      rightSquint: 0.8,
      tilt: 0.06,
      glow: 0.8,
    ),
    BlobFeeling.annoyed => const BlobFace(
      eyeHeight: 0.7,
      leftSquint: 0.55,
      rightSquint: 0.55,
      tilt: -0.04,
      glow: 0.9,
    ),
    BlobFeeling.proud => const BlobFace(
      eyeHeight: 0.88,
      eyeArc: 0.35,
      eyeLift: -0.03,
      tilt: -0.05,
      glow: 1.35,
    ),
    BlobFeeling.tired => const BlobFace(
      eyeHeight: 0.32,
      eyeWidth: 1.05,
      tilt: 0.05,
      glow: 0.7,
    ),
  };

  BlobFace lerp(BlobFace other, double t) {
    return BlobFace(
      eyeHeight: eyeHeight + (other.eyeHeight - eyeHeight) * t,
      eyeWidth: eyeWidth + (other.eyeWidth - eyeWidth) * t,
      eyeArc: eyeArc + (other.eyeArc - eyeArc) * t,
      eyeLift: eyeLift + (other.eyeLift - eyeLift) * t,
      leftSquint: leftSquint + (other.leftSquint - leftSquint) * t,
      rightSquint: rightSquint + (other.rightSquint - rightSquint) * t,
      tilt: tilt + (other.tilt - tilt) * t,
      glow: glow + (other.glow - glow) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlobFace &&
      other.eyeHeight == eyeHeight &&
      other.eyeWidth == eyeWidth &&
      other.eyeArc == eyeArc &&
      other.eyeLift == eyeLift &&
      other.leftSquint == leftSquint &&
      other.rightSquint == rightSquint &&
      other.tilt == tilt &&
      other.glow == glow;

  @override
  int get hashCode => Object.hash(
    eyeHeight,
    eyeWidth,
    eyeArc,
    eyeLift,
    leftSquint,
    rightSquint,
    tilt,
    glow,
  );
}

class BlobPainter extends CustomPainter {
  BlobPainter({
    required this.feeling,
    required this.gaze,
    required this.blink,
    this.color = const Color(0xFF6D5EF8),
  });

  final BlobFace feeling;
  final Offset gaze;
  final double blink;
  final Color color;

  static final Path _body = Path()
    ..moveTo(0, -1)
    ..cubicTo(0.55, -1, 0.92, -0.72, 0.96, -0.35)
    ..cubicTo(1.02, -0.12, 1.14, 0.02, 1.05, 0.2)
    ..cubicTo(0.96, 0.38, 0.8, 0.44, 0.65, 0.54)
    ..cubicTo(0.48, 0.88, 0.2, 1, 0, 1)
    ..cubicTo(-0.2, 1, -0.48, 0.88, -0.65, 0.54)
    ..cubicTo(-0.8, 0.44, -0.96, 0.38, -1.05, 0.2)
    ..cubicTo(-1.14, 0.02, -1.02, -0.12, -0.96, -0.35)
    ..cubicTo(-0.92, -0.72, -0.55, -1, 0, -1)
    ..close();

  static Path _capsule(double w, double h) {
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          Radius.circular(math.min(w, h) / 2),
        ),
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide * 0.39;
    final center = Offset(size.width / 2, size.height / 2);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(feeling.tilt);
    canvas.scale(unit, unit);

    final glowAlpha = (0.16 * feeling.glow).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset.zero,
      1.25,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            color.withValues(alpha: glowAlpha),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.25)),
    );

    final hsl = HSLColor.fromColor(color);
    final top = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0, 1))
        .toColor();
    final bottom = hsl
        .withHue((hsl.hue + 22) % 360)
        .withLightness((hsl.lightness - 0.1).clamp(0, 1))
        .toColor();
    final shader = LinearGradient(
      begin: const Alignment(-0.7, -0.9),
      end: const Alignment(0.8, 0.95),
      colors: <Color>[top, color, bottom],
      stops: const <double>[0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.2));
    canvas.drawPath(_body, Paint()..shader = shader);

    final eyeColor = color.computeLuminance() > 0.18
        ? const Color(0xFF000000)
        : const Color(0xFFFFFFFF);
    final eyePaint = Paint()..color = eyeColor;
    final capsule = _capsule(0.13, 0.31);
    final blinkScale = (1 - blink * 0.94).clamp(0.04, 1.0);
    final gazeOffset = Offset(gaze.dx * 0.05, gaze.dy * 0.045);

    for (final eye in <({double x, double squint})>[
      (x: -0.22, squint: feeling.leftSquint),
      (x: 0.22, squint: feeling.rightSquint),
    ]) {
      canvas.save();
      canvas.translate(
        eye.x + gazeOffset.dx,
        -0.04 + feeling.eyeLift + gazeOffset.dy,
      );
      canvas.scale(
        feeling.eyeWidth,
        blinkScale * feeling.eyeHeight * eye.squint,
      );
      if (feeling.eyeArc > 0.01) {
        final crescent = Path()
          ..moveTo(-0.075, 0.02)
          ..quadraticBezierTo(0, -0.23, 0.075, 0.02)
          ..quadraticBezierTo(0, -0.08, -0.075, 0.02)
          ..close();
        canvas.drawPath(crescent, eyePaint);
        canvas.drawPath(
          capsule,
          Paint()
            ..color = eyeColor.withValues(alpha: 1 - feeling.eyeArc)
            ..isAntiAlias = true,
        );
      } else {
        canvas.drawPath(capsule, eyePaint);
      }
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(BlobPainter oldDelegate) =>
      oldDelegate.feeling != feeling ||
      oldDelegate.gaze != gaze ||
      oldDelegate.blink != blink ||
      oldDelegate.color != color;
}
