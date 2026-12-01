import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/blob_painter.dart';
import 'package:golem/golem/cursor_painter.dart';

void main() {
  testWidgets('blob paints every feeling without error', (tester) async {
    for (final feeling in BlobFeeling.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: LabTheme.light(),
          home: Scaffold(
            body: Center(
              child: CustomPaint(
                size: const Size.square(120),
                painter: BlobPainter(
                  feeling: BlobFace.forFeeling(feeling),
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

  testWidgets('orbiting cursor paints without error', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CursorView(size: 200))),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
