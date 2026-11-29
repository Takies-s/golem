import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/golem_painter.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/ui/splash_view.dart';

int _seedFor(GolemEyeShape eyeShape) {
  for (var seed = 0; seed < 100000; seed++) {
    if (GolemEyeShape.fromSeed(seed) == eyeShape) return seed;
  }
  throw StateError('No seed found for ${eyeShape.id}');
}

void main() {
  testWidgets('every body and eye shape paints without error', (tester) async {
    for (final body in GolemShape.values) {
      for (final eye in GolemEyeShape.values) {
        final profile = GolemProfile(
          seed: _seedFor(eye),
          name: 'Test Golem',
          shape: body,
          color: const Color(0xFF3A86FF),
          temperament: GolemTemperament.dry,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: GolemTheme.light(),
            home: Scaffold(
              body: Center(
                child: CustomPaint(
                  size: const Size.square(120),
                  painter: GolemPainter(
                    profile: profile,
                    gaze: Offset.zero,
                    blink: 0,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('blended golem paints with a glow', (tester) async {
    final profile = GolemProfile.fromSeed(777);
    await tester.pumpWidget(
      MaterialApp(
        theme: GolemTheme.dark(),
        home: Scaffold(
          body: Center(
            child: CustomPaint(
              size: const Size.square(160),
              painter: GolemPainter(
                profile: profile,
                gaze: const Offset(0.2, -0.3),
                blink: 0.5,
                glowColor: const Color(0xFFA78BFA),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash shows the wordmark', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashView(
          profile: GolemProfile.fromSeed(1234),
          animate: false,
        ),
      ),
    );

    expect(find.text('Golem'), findsOneWidget);
    expect(find.byType(GolemView), findsOneWidget);
  });
}
