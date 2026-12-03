import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/core/emotion.dart';

/// Eye/body parameters for one feeling. Inspired by Tenmin and Proton Lumo:
/// the ball's eyes do the acting with independent stretch, tilt, and eyelids.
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
    this.topLid = 0.0,
    this.bottomLid = 0.0,
    this.lidAngle = 0.0,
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
  final double topLid;
  final double bottomLid;
  final double lidAngle;
  final double tilt;
  final double glow;

  static const calm = BlobFace();

  static BlobFace forFeeling(BlobFeeling feeling) => switch (feeling) {
    BlobFeeling.calm => const BlobFace(),
    BlobFeeling.listening => const BlobFace(
      eyeHeight: 1.08,
      eyeWidth: 1.16,
      leftRotate: 0.05,
      rightRotate: -0.05,
      glow: 1.28,
    ),
    BlobFeeling.thinking => const BlobFace(
      leftRotate: -0.18,
      rightRotate: 0.12,
      leftScaleY: 0.65,
      rightScaleY: 1.05,
      leftLift: -0.02,
      rightLift: -0.04,
      topLid: 0.24,
      lidAngle: 0.14,
      tilt: 0.05,
      glow: 1.4,
    ),
    BlobFeeling.speaking => const BlobFace(
      leftScaleY: 0.96,
      rightScaleY: 1.06,
      leftRotate: 0.06,
      rightRotate: -0.06,
      bottomLid: 0.10,
      tilt: 0.02,
      glow: 1.25,
    ),
    BlobFeeling.happy => const BlobFace(
      eyeArc: 1.0,
      eyeWidth: 1.12,
      eyeLift: -0.02,
      glow: 1.3,
    ),
    BlobFeeling.curious => const BlobFace(
      leftScaleY: 1.52,
      leftScaleX: 1.14,
      rightScaleY: 0.78,
      leftRotate: -0.08,
      rightRotate: 0.18,
      leftLift: -0.06,
      rightLift: 0.02,
      tilt: -0.07,
      glow: 1.2,
    ),
    BlobFeeling.surprised => const BlobFace(
      eyeHeight: 1.70,
      eyeWidth: 1.42,
      leftLift: -0.05,
      rightLift: -0.05,
      tilt: -0.035,
      glow: 1.4,
    ),
    BlobFeeling.confused => const BlobFace(
      leftScaleY: 0.45,
      leftRotate: -0.24,
      rightScaleY: 1.22,
      rightScaleX: 1.08,
      rightRotate: 0.08,
      leftLift: 0.03,
      rightLift: -0.04,
      topLid: 0.25,
      lidAngle: 0.22,
      tilt: 0.09,
    ),
    BlobFeeling.sad => const BlobFace(
      leftRotate: 0.16,
      rightRotate: -0.16,
      leftScaleY: 0.86,
      rightScaleY: 0.86,
      eyeLift: 0.06,
      topLid: 0.38,
      lidAngle: -0.45,
      tilt: 0.07,
      glow: 0.78,
    ),
    BlobFeeling.annoyed => const BlobFace(
      leftScaleY: 0.82,
      rightScaleY: 0.82,
      leftRotate: -0.12,
      rightRotate: 0.12,
      topLid: 0.44,
      lidAngle: 0.45,
      tilt: -0.05,
      glow: 0.9,
    ),
    BlobFeeling.proud => const BlobFace(
      eyeHeight: 1.08,
      eyeWidth: 1.10,
      eyeLift: -0.05,
      leftRotate: -0.06,
      rightRotate: 0.06,
      bottomLid: 0.30,
      tilt: -0.05,
      glow: 1.38,
    ),
    BlobFeeling.tired => const BlobFace(
      eyeHeight: 0.90,
      eyeWidth: 1.08,
      eyeLift: 0.04,
      topLid: 0.58,
      lidAngle: -0.10,
      tilt: 0.055,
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
      topLid: mix(topLid, other.topLid),
      bottomLid: mix(bottomLid, other.bottomLid),
      lidAngle: mix(lidAngle, other.lidAngle),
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
      other.topLid == topLid &&
      other.bottomLid == bottomLid &&
      other.lidAngle == lidAngle &&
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
    topLid,
    bottomLid,
    lidAngle,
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

  // Tenmin look: one clean ball, no bumps, no sheen. All the acting is in
  // the eyes.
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

    final glowAlpha = (0.18 * feeling.glow).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset.zero,
      1.28,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            color.withValues(alpha: glowAlpha),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.28)),
    );

    // Vertical violet gradient, darker on top: #6D5EF8 -> #C9BCFF in the
    // Tenmin mockup, derived here from the palette color.
    final bottom = Color.lerp(color, Colors.white, 0.60)!;
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[color, bottom],
    ).createShader(const Rect.fromLTWH(-1.0, -0.96, 2.0, 1.92));
    canvas.drawPath(_body, Paint()..shader = shader);

    final eyePaint = Paint()..color = Colors.white;
    // Mockup proportions: eye width 37.72 / rx 143.5, height 96.76 / 164,
    // centers 45.1 left/right of center, 24.6 above it.
    final capsule = _capsule(0.263, 0.566);
    final blinkScale = (1 - blink * 0.94).clamp(0.04, 1.0);
    final gx = gaze.dx.clamp(-1.0, 1.0);
    final gy = gaze.dy.clamp(-1.0, 1.0);

    // Keep gaze within the natural face zone so eyes never bunch at the rim.
    for (final eye
        in <({
          double x,
          double rotate,
          double sx,
          double sy,
          double lift,
          double lidAngle,
        })>[
          (
            x: -0.34,
            rotate: feeling.leftRotate,
            sx: feeling.leftScaleX,
            sy: feeling.leftScaleY,
            lift: feeling.leftLift,
            lidAngle: feeling.lidAngle,
          ),
          (
            x: 0.34,
            rotate: feeling.rightRotate,
            sx: feeling.rightScaleX,
            sy: feeling.rightScaleY,
            lift: feeling.rightLift,
            lidAngle: -feeling.lidAngle,
          ),
        ]) {
      final theta = eye.x + gx * 0.45;
      final phi = gy * 0.36;
      final cosTheta = math.cos(theta);
      final cosPhi = math.cos(phi);
      final z = cosTheta * cosPhi;
      if (z <= 0.05) continue;
      final foreX = (0.55 + 0.45 * cosTheta).clamp(0.55, 1.0);
      final foreY = (0.75 + 0.25 * cosPhi).clamp(0.75, 1.0);
      final px = math.sin(theta) * cosPhi;
      final py = math.sin(phi);

      canvas.save();
      canvas.translate(
        px * 0.92,
        -0.14 + py * 0.85 + feeling.eyeLift + eye.lift,
      );
      canvas.rotate(eye.rotate - (theta - eye.x) * 0.10);
      canvas.scale(
        feeling.eyeWidth * eye.sx * foreX,
        blinkScale * feeling.eyeHeight * eye.sy * foreY,
      );

      if (feeling.topLid > 0.01 || feeling.bottomLid > 0.01) {
        final topY = -0.30 + feeling.topLid.clamp(0.0, 0.85) * 0.56;
        final botY = 0.30 - feeling.bottomLid.clamp(0.0, 0.85) * 0.56;
        final slope = math.tan(eye.lidAngle) * 0.22;
        final lidClip = Path()
          ..moveTo(-0.20, topY - slope)
          ..lineTo(0.20, topY + slope)
          ..lineTo(0.20, botY)
          ..lineTo(-0.20, botY)
          ..close();
        canvas.clipPath(lidClip);
      }

      if (feeling.eyeArc > 0.01) {
        final happyArc = Path()
          ..moveTo(-0.14, 0.05)
          ..quadraticBezierTo(0, -0.27, 0.14, 0.05);
        final arcPaint = Paint()
          ..color = Colors.white.withValues(
            alpha: feeling.eyeArc >= 0.85 ? 1.0 : feeling.eyeArc,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.13
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true;
        canvas.drawPath(happyArc, arcPaint);
        if (feeling.eyeArc < 0.85) {
          canvas.drawPath(
            capsule,
            Paint()
              ..color = Colors.white.withValues(alpha: 1 - feeling.eyeArc)
              ..isAntiAlias = true,
          );
        }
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
