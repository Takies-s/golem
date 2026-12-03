import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/blob_painter.dart';
import 'package:golem/golem/blob_view.dart';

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

  testWidgets('blob paints across extreme spherical gaze offsets', (
    tester,
  ) async {
    for (final gaze in const <Offset>[
      Offset(-1, 0),
      Offset(1, 0),
      Offset(0, -1),
      Offset(0, 1),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: LabTheme.dark(),
          home: Scaffold(
            body: Center(
              child: CustomPaint(
                size: const Size.square(120),
                painter: BlobPainter(
                  feeling: BlobFace.forFeeling(BlobFeeling.curious),
                  gaze: gaze,
                  blink: 0.5,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('BlobView animates with holding and speaking states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BlobView(
              feeling: BlobFeeling.speaking,
              holding: true,
              speaking: true,
              level: 0.6,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  test('annoyed and sad eye rotations are symmetric', () {
    final annoyed = BlobFace.forFeeling(BlobFeeling.annoyed);
    expect(annoyed.leftRotate, -annoyed.rightRotate);
    final sad = BlobFace.forFeeling(BlobFeeling.sad);
    expect(sad.leftRotate, -sad.rightRotate);
  });
}
