import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/golem_painter.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/ui/splash_view.dart';

void main() {
  testWidgets('every golem shape paints without error', (tester) async {
    for (final shape in GolemShape.values) {
      final profile = GolemProfile(
        seed: 42,
        name: 'Test Golem',
        shape: shape,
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
