import 'dart:math' as math;

import 'package:flutter/material.dart';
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
      GolemShape.dot => GolemEyes(
        left: Offset(-0.205 * jitter, -0.015),
        right: Offset(0.205 * jitter, -0.015),
        radius: 0.118 * sizeJitter,
      ),
      GolemShape.pebble => GolemEyes(
        left: Offset(-0.215 * jitter, -0.005),
        right: Offset(0.215 * jitter, -0.005),
        radius: 0.118 * sizeJitter,
      ),
      GolemShape.cloud => GolemEyes(
        left: Offset(-0.195 * jitter, -0.035),
        right: Offset(0.195 * jitter, -0.035),
        radius: 0.108 * sizeJitter,
      ),
      GolemShape.bloom => GolemEyes(
        left: Offset(-0.195 * jitter, 0.0),
        right: Offset(0.195 * jitter, 0.0),
        radius: 0.108 * sizeJitter,
      ),
      GolemShape.bean => GolemEyes(
        left: Offset(-0.205 * jitter, 0.0),
        right: Offset(0.205 * jitter, 0.0),
        radius: 0.108 * sizeJitter,
      ),
      GolemShape.egg => GolemEyes(
        left: Offset(-0.19 * jitter, -0.02),
        right: Offset(0.19 * jitter, -0.02),
        radius: 0.112 * sizeJitter,
      ),
      GolemShape.pear => GolemEyes(
        left: Offset(-0.195 * jitter, -0.16),
        right: Offset(0.195 * jitter, -0.16),
        radius: 0.112 * sizeJitter,
      ),
      GolemShape.heart => GolemEyes(
        left: Offset(-0.205 * jitter, 0.02),
        right: Offset(0.205 * jitter, 0.02),
        radius: 0.104 * sizeJitter,
      ),
      GolemShape.frog => GolemEyes(
        left: const Offset(-0.40, -0.55),
        right: const Offset(0.40, -0.55),
        radius: 0.158 * sizeJitter,
      ),
    };
  }

  static Path _buildPath(GolemShape shape) {
    return switch (shape) {
      GolemShape.dot => _blob(
        (theta) => 1 + 0.012 * math.cos(3 * theta + 0.5),
        sy: 0.96,
      ),
      GolemShape.pebble => _blob(
        (theta) =>
            1 +
            0.035 * math.cos(2 * theta + 1.2) +
            0.018 * math.cos(3 * theta + 2.4),
        sy: 0.94,
        rotation: -0.12,
      ),
      GolemShape.cloud => _blob(
        (theta) =>
            1 +
            0.075 * math.cos(5 * theta + 0.6) +
            0.035 * math.cos(3 * theta + 2.0),
        sy: 0.90,
      ),
      GolemShape.bloom => _blob(
        (theta) => 1 + 0.075 * math.cos(5 * theta + 0.3),
        sy: 1.0,
      ),
      GolemShape.bean => _blob(
        (theta) =>
            1 + 0.07 * math.cos(theta + 0.8) + 0.025 * math.cos(3 * theta),
        sy: 0.88,
        rotation: 0.5,
      ),
      GolemShape.egg => _egg(),
      GolemShape.pear => _pear(),
      GolemShape.heart => _heart(),
      GolemShape.frog => _frog(),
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

  static Path _egg() {
    return Path()
      ..moveTo(0, -1)
      ..cubicTo(0.42, -1, 0.78, -0.62, 0.78, -0.08)
      ..cubicTo(0.78, 0.56, 0.44, 1, 0, 1)
      ..cubicTo(-0.44, 1, -0.78, 0.56, -0.78, -0.08)
      ..cubicTo(-0.78, -0.62, -0.42, -1, 0, -1)
      ..close();
  }

  static Path _pear() {
    return Path()
      ..moveTo(0, -1)
      ..cubicTo(0.22, -1, 0.4, -0.72, 0.52, -0.38)
      ..cubicTo(0.68, 0.04, 0.98, 0.44, 0.88, 0.7)
      ..cubicTo(0.76, 0.98, 0.36, 1, 0, 1)
      ..cubicTo(-0.36, 1, -0.76, 0.98, -0.88, 0.7)
      ..cubicTo(-0.98, 0.44, -0.68, 0.04, -0.52, -0.38)
      ..cubicTo(-0.4, -0.72, -0.22, -1, 0, -1)
      ..close();
  }

  static Path _heart() {
    return Path()
      ..moveTo(0, 0.96)
      ..cubicTo(-0.18, 0.82, -0.58, 0.56, -0.8, 0.28)
      ..cubicTo(-1.02, 0.0, -1.0, -0.5, -0.65, -0.72)
      ..cubicTo(-0.36, -0.9, -0.06, -0.78, 0, -0.58)
      ..cubicTo(0.06, -0.78, 0.36, -0.9, 0.65, -0.72)
      ..cubicTo(1.0, -0.5, 1.02, 0.0, 0.8, 0.28)
      ..cubicTo(0.58, 0.56, 0.18, 0.82, 0, 0.96)
      ..close();
  }

  static Path _frog() {
    final body = Path()
      ..addOval(
        Rect.fromCenter(
          center: const Offset(0, 0.25),
          width: 2.0,
          height: 1.4,
        ),
      );
    final left = Path()
      ..addOval(
        Rect.fromCircle(center: const Offset(-0.4, -0.55), radius: 0.42),
      );
    final right = Path()
      ..addOval(
        Rect.fromCircle(center: const Offset(0.4, -0.55), radius: 0.42),
      );
    final merged = Path.combine(PathOperation.union, body, left);
    return Path.combine(PathOperation.union, merged, right);
  }
}

class GolemPainter extends CustomPainter {
  GolemPainter({
    required this.profile,
    required this.gaze,
    required this.blink,
  });

  final GolemProfile profile;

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
    final eyeColor = profile.eyeColor;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    canvas.scale(unit * squashX, unit * squashY);

    final hsl = HSLColor.fromColor(profile.color);
    final light = hsl
        .withLightness((hsl.lightness + 0.105).clamp(0.0, 1.0))
        .toColor();
    final dark = hsl
        .withLightness((hsl.lightness - 0.075).clamp(0.0, 1.0))
        .toColor();
    final shader = RadialGradient(
      center: const Alignment(-0.28, -0.38),
      radius: 1.15,
      colors: <Color>[light, profile.color, dark],
      stops: const <double>[0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.35));

    canvas.drawPath(path, Paint()..shader = shader);

    // A hairline rim keeps near-white and near-black bodies readable against
    // the matching background without turning them into outlined shapes.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25 / unit
        ..color = eyeColor.withValues(alpha: 0.10),
    );

    final eyes = GolemShapes.eyes(profile.shape, profile.seed);
    final eyePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final blinkScale = (1 - blink * 0.92).clamp(0.05, 1.0);
    final gazeOffset = Offset(gaze.dx * 0.032, gaze.dy * 0.032);

    for (final eye in <Offset>[eyes.left, eyes.right]) {
      canvas.save();
      canvas.translate(eye.dx + gazeOffset.dx, eye.dy + gazeOffset.dy);
      canvas.scale(1, blinkScale);
      canvas.drawCircle(Offset.zero, eyes.radius, eyePaint);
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
        oldDelegate.blink != blink;
  }
}
