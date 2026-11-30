import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:golem/golem/golem_expression.dart';
import 'package:golem/golem/golem_profile.dart';

class GolemEyes {
  const GolemEyes({
    required this.left,
    required this.right,
    required this.radius,
  });

  final Offset left;
  final Offset right;
  final double radius;
}

abstract final class GolemShapes {
  static final Map<GolemShape, Path> _cache = <GolemShape, Path>{};

  static Path path(GolemShape shape) {
    return _cache.putIfAbsent(shape, () => _buildPath(shape));
  }

  static GolemEyes eyes(GolemShape shape, int seed) {
    final random = math.Random(seed ^ 0x5F3759DF);
    final jitter = 0.94 + random.nextDouble() * 0.12;
    final sizeJitter = 0.94 + random.nextDouble() * 0.12;

    return switch (shape) {
      GolemShape.ball => GolemEyes(
        left: Offset(-0.205 * jitter, -0.015),
        right: Offset(0.205 * jitter, -0.015),
        radius: 0.122 * sizeJitter,
      ),
      GolemShape.square => GolemEyes(
        left: Offset(-0.205 * jitter, -0.015),
        right: Offset(0.205 * jitter, -0.015),
        radius: 0.116 * sizeJitter,
      ),
      GolemShape.star => GolemEyes(
        left: Offset(-0.18 * jitter, 0.0),
        right: Offset(0.18 * jitter, 0.0),
        radius: 0.102 * sizeJitter,
      ),
      GolemShape.splat => GolemEyes(
        left: Offset(-0.2 * jitter, -0.02),
        right: Offset(0.2 * jitter, -0.02),
        radius: 0.116 * sizeJitter,
      ),
      GolemShape.triangle => GolemEyes(
        left: Offset(-0.165 * jitter, 0.035),
        right: Offset(0.165 * jitter, 0.035),
        radius: 0.1 * sizeJitter,
      ),
    };
  }

  /// A filled eye path in body units, centred on the origin.
  static Path eyePath(GolemEyeShape shape, double radius) {
    return switch (shape) {
      GolemEyeShape.capsule => Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 1.18,
              height: radius * 2.15,
            ),
            Radius.circular(radius * 0.59),
          ),
        ),
      GolemEyeShape.square => Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 1.72,
              height: radius * 1.72,
            ),
            Radius.circular(radius * 0.25),
          ),
        ),
      GolemEyeShape.rectangle => Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 2.55,
              height: radius * 1.1,
            ),
            Radius.circular(radius * 0.24),
          ),
        ),
    };
  }

  static Path _buildPath(GolemShape shape) {
    return switch (shape) {
      GolemShape.ball => _blob(
        (theta) => 1 + 0.012 * math.cos(3 * theta + 0.5),
        sy: 0.97,
      ),
      GolemShape.square => _roundedPolygon(
        4,
        radius: 1.14,
        corner: 0.26,
        rotation: math.pi / 4,
      ),
      GolemShape.star => _star(
        outer: 1.12,
        inner: 0.52,
        corner: 0.07,
      ),
      GolemShape.splat => _blob(
        (theta) =>
            1 +
            0.10 * math.cos(5 * theta + 0.8) +
            0.055 * math.cos(3 * theta + 2.2) +
            0.028 * math.cos(7 * theta + 4.0),
        sy: 0.94,
      ),
      GolemShape.triangle => _roundedPolygon(
        3,
        radius: 1.12,
        corner: 0.24,
        rotation: -math.pi / 2,
      ),
    };
  }

  static Path _blob(
    double Function(double) radius, {
    int samples = 88,
    double sy = 1,
    double rotation = 0,
  }) {
    final points = <Offset>[];
    final cosR = math.cos(rotation);
    final sinR = math.sin(rotation);
    for (var i = 0; i < samples; i++) {
      final theta = 2 * math.pi * i / samples;
      final r = radius(theta);
      final x = math.cos(theta) * r;
      final y = math.sin(theta) * r * sy;
      points.add(Offset(x * cosR - y * sinR, x * sinR + y * cosR));
    }
    return _smoothClosed(points);
  }

  static Path _smoothClosed(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final p0 = points[(i - 1 + n) % n];
      final p1 = points[i];
      final p2 = points[(i + 1) % n];
      final p3 = points[(i + 2) % n];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  static Path _roundedPolygon(
    int sides, {
    required double radius,
    required double corner,
    double rotation = 0,
  }) {
    final points = <Offset>[];
    for (var i = 0; i < sides; i++) {
      final angle = rotation + 2 * math.pi * i / sides;
      points.add(
        Offset(math.cos(angle) * radius, math.sin(angle) * radius),
      );
    }
    return _roundCorners(points, corner);
  }

  static Path _star({
    int points = 5,
    required double outer,
    required double inner,
    required double corner,
  }) {
    final vertices = <Offset>[];
    for (var i = 0; i < points * 2; i++) {
      final angle = -math.pi / 2 + math.pi * i / points;
      final r = i.isEven ? outer : inner;
      vertices.add(Offset(math.cos(angle) * r, math.sin(angle) * r));
    }
    return _roundCorners(vertices, corner);
  }

  static Path _roundCorners(List<Offset> points, double radius) {
    final path = Path();
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final prev = points[(i - 1 + n) % n];
      final curr = points[i];
      final next = points[(i + 1) % n];
      final toPrev = prev - curr;
      final toNext = next - curr;
      final lenPrev = toPrev.distance;
      final lenNext = toNext.distance;
      if (lenPrev == 0 || lenNext == 0) continue;
      final r = math.min(radius, math.min(lenPrev, lenNext) * 0.45);
      final start = curr + toPrev / lenPrev * r;
      final end = curr + toNext / lenNext * r;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, end.dx, end.dy);
    }
    path.close();
    return path;
  }
}

class GolemPainter extends CustomPainter {
  GolemPainter({
    required this.profile,
    required this.gaze,
    required this.blink,
    this.expression = GolemExpression.idle,
    this.glowColor,
  });

  final GolemProfile profile;

  /// Eye and tilt parameters for the current mood.
  final GolemExpression expression;

  /// Soft halo painted beneath the body. Keeps the golem from looking like a
  /// flat sticker when it drifts. Defaults to a restrained violet that suits
  /// the Lumo-inspired accent; pass `null` to draw no glow.
  final Color? glowColor;

  /// Normalised [-1, 1] eye direction.
  final Offset gaze;

  /// 0 = open, 1 = closed.
  final double blink;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(profile.seed ^ 0x9E3779B9);
    final tilt = (random.nextDouble() * 2 - 1) * 0.055;
    final squashX = 0.975 + random.nextDouble() * 0.05;
    final squashY = 0.975 + random.nextDouble() * 0.05;
    final unit = size.shortestSide * 0.405;
    final center = Offset(size.width / 2, size.height / 2);
    final path = GolemShapes.path(profile.shape);
    final colors = profile.bodyColors;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt + expression.bodyTilt);
    canvas.scale(unit * squashX, unit * squashY);

    final glow = glowColor ?? const Color(0x80A78BFA);
    final glowAlpha = (0.14 * expression.glow).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset.zero,
      unit * 1.2,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0),
          radius: 1.2,
          colors: <Color>[
            glow.withValues(alpha: glowAlpha),
            glow.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: unit * 1.2)),
    );

    final bodyShader = LinearGradient(
      begin: const Alignment(-0.8, -0.9),
      end: const Alignment(0.85, 0.95),
      colors: colors,
      stops: const <double>[0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.35));

    canvas.drawPath(path, Paint()..shader = bodyShader);

    // A hairline rim keeps light and dark bodies readable against the
    // matching background without turning them into outlined shapes.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 / unit
        ..color = profile.eyeColor.withValues(alpha: 0.12),
    );

    final eyes = GolemShapes.eyes(profile.shape, profile.seed);
    final eyePath = GolemShapes.eyePath(profile.eyeShape, eyes.radius);
    final eyePaint = Paint()
      ..color = profile.eyeColor
      ..isAntiAlias = true;
    final blinkScale = (1 - blink * 0.92).clamp(0.05, 1.0);
    final gazeOffset = Offset(gaze.dx * 0.075, gaze.dy * 0.06);

    for (final eye in <Offset>[eyes.left, eyes.right]) {
      final sideScale = identical(eye, eyes.left)
          ? expression.leftScale
          : expression.rightScale;
      canvas.save();
      canvas.translate(
        eye.dx + gazeOffset.dx,
        eye.dy + gazeOffset.dy + expression.eyeLift,
      );
      canvas.scale(
        expression.eyeWidth,
        blinkScale * expression.eyeHeight * sideScale,
      );
      if (expression.eyeArc > 0.01) {
        final r = eyes.radius;
        final crescent = Path()
          ..moveTo(-r, r * 0.12)
          ..quadraticBezierTo(0, -r * 1.5, r, r * 0.12)
          ..quadraticBezierTo(0, -r * 0.55, -r, r * 0.12)
          ..close();
        canvas.drawPath(crescent, eyePaint);
        canvas.drawPath(
          eyePath,
          Paint()
            ..color = profile.eyeColor.withValues(
              alpha: 1 - expression.eyeArc,
            )
            ..isAntiAlias = true,
        );
      } else {
        canvas.drawPath(eyePath, eyePaint);
      }
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(GolemPainter oldDelegate) {
    return oldDelegate.profile.seed != profile.seed ||
        oldDelegate.profile.shape != profile.shape ||
        oldDelegate.profile.color != profile.color ||
        oldDelegate.gaze != gaze ||
        oldDelegate.blink != blink ||
        oldDelegate.expression != expression ||
        oldDelegate.glowColor != glowColor;
  }
}
