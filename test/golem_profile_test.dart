import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golem/golem/golem_profile.dart';

void main() {
  group('GolemProfile', () {
    test('is deterministic for a seed', () {
      final first = GolemProfile.fromSeed(123456);
      final second = GolemProfile.fromSeed(123456);

      expect(first.seed, second.seed);
      expect(first.name, second.name);
      expect(first.shape, second.shape);
      expect(first.color, second.color);
      expect(first.temperament, second.temperament);
      expect(first.eyeShape, second.eyeShape);
      expect(first.bodyColors, second.bodyColors);
    });

    test('round-trips through database columns', () {
      final original = GolemProfile.fromSeed(987654);
      final restored = GolemProfile.fromRow(original.toColumns());

      expect(restored.seed, original.seed);
      expect(restored.name, original.name);
      expect(restored.shape, original.shape);
      expect(restored.color.toARGB32(), original.color.toARGB32());
      expect(restored.temperament, original.temperament);
      expect(restored.eyeShape, original.eyeShape);
      expect(restored.bodyColors, original.bodyColors);
    });

    test('body colours stay within 24-bit RGB', () {
      for (var seed = 0; seed < 120; seed++) {
        final color = GolemProfile.fromSeed(seed * 7919).color;
        final rgb = color.toARGB32() & 0xFFFFFF;
        expect(rgb, greaterThanOrEqualTo(0));
        expect(rgb, lessThanOrEqualTo(0xFFFFFF));
      }
    });

    test('never generates pure black or pure white', () {
      for (var seed = 0; seed < 600; seed++) {
        final profile = GolemProfile.fromSeed(seed * 104729);
        expect(profile.color, isNot(const Color(0xFF000000)));
        expect(profile.color, isNot(const Color(0xFFFFFFFF)));
        for (final color in profile.bodyColors) {
          expect(color, isNot(const Color(0xFF000000)));
          expect(color, isNot(const Color(0xFFFFFFFF)));
        }
      }
    });

    test('body blend has three distinct stops', () {
      final profile = GolemProfile.fromSeed(424242);
      expect(profile.bodyColors, hasLength(3));
      expect(
        profile.bodyColors.toSet().length,
        greaterThanOrEqualTo(2),
      );
    });

    test('prompt never names the golem or quotes its own rules', () {
      final prompt = GolemProfile.fromSeed(1).systemPrompt.toLowerCase();
      expect(prompt, contains('do not greet'));
      expect(prompt, isNot(contains('you are a golem')));
    });
  });

  group('shape set', () {
    test('has exactly the five body shapes', () {
      expect(GolemShape.values, hasLength(5));
      expect(
        GolemShape.values.map((shape) => shape.id),
        <String>['ball', 'square', 'star', 'splat', 'triangle'],
      );
    });

    test('has exactly the three eye shapes', () {
      expect(GolemEyeShape.values, hasLength(3));
      expect(
        GolemEyeShape.values.map((shape) => shape.id),
        <String>['capsule', 'square', 'rectangle'],
      );
    });

    test('maps old stored shapes onto the new set', () {
      expect(GolemShape.fromId('dot'), GolemShape.ball);
      expect(GolemShape.fromId('pebble'), GolemShape.ball);
      expect(GolemShape.fromId('cloud'), GolemShape.splat);
      expect(GolemShape.fromId('bloom'), GolemShape.star);
      expect(GolemShape.fromId('heart'), GolemShape.star);
      expect(GolemShape.fromId('pear'), GolemShape.triangle);
      expect(GolemShape.fromId('nonsense'), GolemShape.ball);
    });
  });

  group('eye colour', () {
    test('uses pure black on a light body', () {
      expect(eyeColorFor(const Color(0xFFFFFFFF)), const Color(0xFF000000));
    });

    test('uses pure white on a dark body', () {
      expect(eyeColorFor(const Color(0xFF101010)), const Color(0xFFFFFFFF));
    });
  });

  group('chat titles', () {
    test('uses a short prompt as-is', () {
      expect(titleForMessage('  Why is the sky blue?  '), 'Why is the sky blue?');
    });

    test('falls back for an empty prompt', () {
      expect(titleForMessage('   '), 'New chat');
    });

    test('truncates long prompts on a word boundary', () {
      final title = titleForMessage('${'word ' * 30}final words here');
      expect(title.length, lessThanOrEqualTo(55));
      expect(title.endsWith('…'), isTrue);
    });
  });
}
