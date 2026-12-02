import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/core/emotion.dart';

/// Eye/body parameters for one feeling. The body barely moves — the eyes do
/// all the acting: each one can rotate, stretch and lift independently.
@immutable
class BlobFace {
  const BlobFace({
    this.eyeHeight = 1.0,
    this.eyeWidth = 1.0,
    this.eyeArc = 0.0,
    this.eyeLift = 0.0,
    this.leftRotate = 0.0,
    this.rightRotate = 0.0,
    this.leftScaleX = 1.0,
    this.leftScaleY = 1.0,
    this.rightScaleX = 1.0,
    this.rightScaleY = 1.0,
    this.leftLift = 0.0,
    this.rightLift = 0.0,
    this.tilt = 0.0,
    this.glow = 1.0,
  });

  final double eyeHeight;
  final double eyeWidth;
  final double eyeArc;
  final double eyeLift;
  final double leftRotate;
  final double rightRotate;
  final double leftScaleX;
  final double leftScaleY;
  final double rightScaleX;
  final double rightScaleY;
  final double leftLift;
  final double rightLift;
  final double tilt;
  final double glow;

  static const calm = BlobFace();

  static BlobFace forFeeling(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.calm => const BlobFace(),
    BlobFeeling.listening => const BlobFace(
      eyeHeight: 0.94,
      eyeWidth: 1.08,
      glow: 1.25,
    ),
    BlobFeeling.thinking => const BlobFace(
      leftRotate: -0.18,
      rightRotate: 0.12,
      leftScaleY: 0.72,
      rightScaleY: 0.9,
      leftLift: -0.03,
      rightLift: 0.01,
      tilt: 0.035,
      glow: 1.45,
    ),
    BlobFeeling.speaking => const BlobFace(
      leftScaleY: 0.92,
      rightScaleY: 1.05,
      leftRotate: 0.08,
      rightRotate: -0.06,
      tilt: 0.015,
      glow: 1.2,
    ),
    BlobFeeling.happy => const BlobFace(
      eyeArc: 1.0,
      eyeWidth: 1.06,
      glow: 1.2,
    ),
    BlobFeeling.curious => const BlobFace(
      leftScaleY: 1.55,
      rightScaleY: 0.88,
      leftRotate: -0.12,
      rightRotate: 0.18,
      leftLift: -0.04,
      rightLift: 0.02,
      tilt: -0.02,
    ),
    BlobFeeling.surprised => const BlobFace(
      eyeHeight: 1.7,
      eyeWidth: 1.5,
      leftLift: -0.05,
      rightLift: -0.05,
      tilt: -0.03,
      glow: 1.3,
    ),
    BlobFeeling.confused => const BlobFace(
      leftScaleY: 0.42,
      leftRotate: -0.22,
      rightScaleY: 1.0,
      rightRotate: 0.06,
      leftLift: 0.02,
      tilt: 0.07,
    ),
    BlobFeeling.sad => const BlobFace(
      leftRotate: 0.25,
      rightRotate: -0.25,
      leftScaleY: 0.72,
      rightScaleY: 0.72,
      eyeLift: 0.05,
      tilt: 0.06,
      glow: 0.8,
    ),
    BlobFeeling.annoyed => const BlobFace(
      leftScaleY: 0.55,
      rightScaleY: 0.55,
      leftRotate: -0.08,
      rightRotate: -0.08,
      tilt: -0.04,
      glow: 0.9,
    ),
    BlobFeeling.proud => const BlobFace(
      eyeArc: 0.35,
      eyeHeight: 0.9,
      eyeLift: -0.03,
      leftRotate: -0.1,
      rightRotate: -0.1,
      tilt: -0.05,
      glow: 1.35,
    ),
    BlobFeeling.tired => const BlobFace(
      eyeHeight: 0.3,
      eyeWidth: 1.06,
      leftLift: 0.03,
      rightLift: 0.03,
      tilt: 0.05,
      glow: 0.7,
    ),
  };

  BlobFace lerp(BlobFace other, double t) {
    double mix(double a, double b) => a + (b - a) * t;
    return BlobFace(
      eyeHeight: mix(eyeHeight, other.eyeHeight),
      eyeWidth: mix(eyeWidth, other.eyeWidth),
      eyeArc: mix(eyeArc, other.eyeArc),
      eyeLift: mix(eyeLift, other.eyeLift),
      leftRotate: mix(leftRotate, other.leftRotate),
      rightRotate: mix(rightRotate, other.rightRotate),
      leftScaleX: mix(leftScaleX, other.leftScaleX),
      leftScaleY: mix(leftScaleY, other.leftScaleY),
      rightScaleX: mix(rightScaleX, other.rightScaleX),
      rightScaleY: mix(rightScaleY, other.rightScaleY),
      leftLift: mix(leftLift, other.leftLift),
      rightLift: mix(rightLift, other.rightLift),
      tilt: mix(tilt, other.tilt),
      glow: mix(glow, other.glow),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlobFace &&
      other.eyeHeight == eyeHeight &&
      other.eyeWidth == eyeWidth &&
      other.eyeArc == eyeArc &&
      other.eyeLift == eyeLift &&
      other.leftRotate == leftRotate &&
      other.rightRotate == rightRotate &&
      other.leftScaleX == leftScaleX &&
      other.leftScaleY == leftScaleY &&
      other.rightScaleX == rightScaleX &&
      other.rightScaleY == rightScaleY &&
      other.leftLift == leftLift &&
      other.rightLift == rightLift &&
      other.tilt == tilt &&
      other.glow == glow;

  @override
  int get hashCode => Object.hash(
    eyeHeight,
    eyeWidth,
    eyeArc,
    eyeLift,
    leftRotate,
    rightRotate,
    leftScaleX,
    leftScaleY,
    rightScaleX,
    rightScaleY,
    leftLift,
    rightLift,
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
    ..addOval(
      Rect.fromCenter(center: Offset.zero, width: 2.0, height: 1.92),
    );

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
    final capsule = _capsule(0.16, 0.40);
    final blinkScale = (1 - blink * 0.94).clamp(0.04, 1.0);
    final gx = gaze.dx.clamp(-1.0, 1.0);
    final gy = gaze.dy.clamp(-1.0, 1.0);

    // Eyes live on the surface of a sphere, not a flat disc. Turning the gaze
    // moves them around the ball; foreshortening and the clip make them hug it.
    canvas.save();
    canvas.clipPath(_body);
    for (final eye in <({double x, double rotate, double sx, double sy, double lift})>[
      (
        x: -0.22,
        rotate: feeling.leftRotate,
        sx: feeling.leftScaleX,
        sy: feeling.leftScaleY,
        lift: feeling.leftLift,
      ),
      (
        x: 0.22,
        rotate: feeling.rightRotate,
        sx: feeling.rightScaleX,
        sy: feeling.rightScaleY,
        lift: feeling.rightLift,
      ),
    ]) {
      final theta = eye.x + gx * 0.95;
      final phi = gy * 0.85;
      final cosPhi = math.cos(phi);
      final z = math.cos(theta) * cosPhi;
      if (z <= 0.04) continue;
      final fore = z.clamp(0.26, 1.0);
      final px = math.sin(theta) * cosPhi;
      final py = math.sin(phi);

      canvas.save();
      canvas.translate(
        px * 0.94,
        -0.02 + py * 0.92 + feeling.eyeLift + eye.lift,
      );
      canvas.rotate(eye.rotate - theta * 0.22);
      canvas.scale(
        feeling.eyeWidth * eye.sx * fore,
        blinkScale * feeling.eyeHeight * eye.sy * fore,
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

    canvas.restore();
  }

  @override
  bool shouldRepaint(BlobPainter oldDelegate) =>
      oldDelegate.feeling != feeling ||
      oldDelegate.gaze != gaze ||
      oldDelegate.blink != blink ||
      oldDelegate.color != color;
}
