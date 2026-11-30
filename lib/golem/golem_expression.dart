import 'package:flutter/material.dart';

/// Short-lived moods for the golem. Everything is drawn with the body tilt and
/// the two eyes — no mouth, no emoji, no sound.
enum GolemMood {
  idle,
  listening,
  curious,
  thinking,
  speaking,
  happy,
  surprised,
  confused,
  sleepy,
}

/// Eye and body parameters for a mood. These are the small vocabulary the
/// painter animates between; the golem itself decides when to use them.
@immutable
class GolemExpression {
  const GolemExpression({
    this.eyeHeight = 1.0,
    this.eyeWidth = 1.0,
    this.eyeLift = 0.0,
    this.eyeArc = 0.0,
    this.leftScale = 1.0,
    this.rightScale = 1.0,
    this.bodyTilt = 0.0,
    this.glow = 1.0,
  });

  final double eyeHeight;
  final double eyeWidth;
  final double eyeLift;
  final double eyeArc;
  final double leftScale;
  final double rightScale;
  final double bodyTilt;
  final double glow;

  static const idle = GolemExpression();

  static GolemExpression forMood(GolemMood mood) => switch (mood) {
    GolemMood.idle => const GolemExpression(),
    GolemMood.listening => const GolemExpression(
      eyeHeight: 0.96,
      eyeWidth: 1.08,
      glow: 1.25,
    ),
    GolemMood.curious => const GolemExpression(
      eyeHeight: 1.14,
      eyeWidth: 0.94,
      eyeLift: -0.02,
      bodyTilt: -0.02,
    ),
    GolemMood.thinking => const GolemExpression(
      eyeHeight: 0.78,
      eyeWidth: 0.96,
      eyeLift: -0.01,
      bodyTilt: 0.03,
      glow: 1.5,
    ),
    GolemMood.speaking => const GolemExpression(
      eyeHeight: 0.94,
      eyeWidth: 1.02,
      bodyTilt: 0.015,
      glow: 1.25,
    ),
    GolemMood.happy => const GolemExpression(
      eyeHeight: 1.0,
      eyeWidth: 1.06,
      eyeArc: 1.0,
      glow: 1.2,
    ),
    GolemMood.surprised => const GolemExpression(
      eyeHeight: 1.25,
      eyeWidth: 1.12,
      eyeLift: -0.03,
      bodyTilt: -0.03,
      glow: 1.3,
    ),
    GolemMood.confused => const GolemExpression(
      eyeHeight: 0.9,
      leftScale: 0.55,
      bodyTilt: 0.06,
      glow: 0.9,
    ),
    GolemMood.sleepy => const GolemExpression(
      eyeHeight: 0.35,
      eyeWidth: 1.04,
      bodyTilt: 0.05,
      glow: 0.7,
    ),
  };

  GolemExpression lerp(GolemExpression other, double t) {
    return GolemExpression(
      eyeHeight: eyeHeight + (other.eyeHeight - eyeHeight) * t,
      eyeWidth: eyeWidth + (other.eyeWidth - eyeWidth) * t,
      eyeLift: eyeLift + (other.eyeLift - eyeLift) * t,
      eyeArc: eyeArc + (other.eyeArc - eyeArc) * t,
      leftScale: leftScale + (other.leftScale - leftScale) * t,
      rightScale: rightScale + (other.rightScale - rightScale) * t,
      bodyTilt: bodyTilt + (other.bodyTilt - bodyTilt) * t,
      glow: glow + (other.glow - glow) * t,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GolemExpression &&
      other.eyeHeight == eyeHeight &&
      other.eyeWidth == eyeWidth &&
      other.eyeLift == eyeLift &&
      other.eyeArc == eyeArc &&
      other.leftScale == leftScale &&
      other.rightScale == rightScale &&
      other.bodyTilt == bodyTilt &&
      other.glow == glow;

  @override
  int get hashCode => Object.hash(
    eyeHeight,
    eyeWidth,
    eyeLift,
    eyeArc,
    leftScale,
    rightScale,
    bodyTilt,
    glow,
  );
}
