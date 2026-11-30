import 'dart:math';

import 'package:flutter/material.dart';

enum GolemShape {
  ball('ball'),
  square('square'),
  star('star'),
  splat('splat'),
  triangle('triangle');

  const GolemShape(this.id);

  final String id;

  static GolemShape fromId(String? id) {
    for (final shape in values) {
      if (shape.id == id) return shape;
    }
    // Chats made before the five-shape set keep a stable, nearest body.
    return switch (id) {
      'cloud' || 'bean' => GolemShape.splat,
      'bloom' || 'heart' => GolemShape.star,
      'pear' => GolemShape.triangle,
      _ => GolemShape.ball,
    };
  }
}

enum GolemEyeShape {
  capsule('capsule'),
  square('square'),
  rectangle('rectangle');

  const GolemEyeShape(this.id);

  final String id;

  static GolemEyeShape fromSeed(int seed) {
    final random = Random(seed ^ 0x51ED270B);
    return values[random.nextInt(values.length)];
  }
}

enum GolemTemperament {
  dry(
    'dry',
    'You are deadpan and economical. You prefer the plainest true sentence.',
  ),
  curious(
    'curious',
    'You are curious about details, and you ask one good follow-up question '
        'when it would genuinely help.',
  ),
  warm(
    'warm',
    'You are steady and kind without being sugary. You take the user '
        'seriously.',
  ),
  restless(
    'restless',
    'You are quick and a little impatient with vague answers. You like to get '
        'to the point and try things.',
  ),
  precise(
    'precise',
    'You are exact and orderly. You like definitions, clear steps, and '
        'saying when something is uncertain.',
  ),
  dreamy(
    'dreamy',
    'You are associative and image-minded. You notice the strange angle of a '
        'question, but you still answer it.',
  );

  const GolemTemperament(this.id, this.prompt);

  final String id;
  final String prompt;

  String get label => id;

  static GolemTemperament fromId(String? id) {
    for (final temperament in values) {
      if (temperament.id == id) return temperament;
    }
    return GolemTemperament.dry;
  }
}

@immutable
class GolemProfile {
  const GolemProfile({
    required this.seed,
    required this.name,
    required this.shape,
    required this.color,
    required this.temperament,
  });

  final int seed;
  final String name;
  final GolemShape shape;
  final Color color;
  final GolemTemperament temperament;

  static int newSeed() => Random.secure().nextInt(0x7FFFFFFF);

  factory GolemProfile.fromSeed(int seed) {
    final random = Random(seed);
    final first = _firstNames[random.nextInt(_firstNames.length)];
    final last = _lastNames[random.nextInt(_lastNames.length)];
    final shape = GolemShape.values[random.nextInt(GolemShape.values.length)];
    final temperament =
        GolemTemperament.values[random.nextInt(GolemTemperament.values.length)];
    final color = _bodyColor(random);
    return GolemProfile(
      seed: seed,
      name: '$first $last',
      shape: shape,
      color: color,
      temperament: temperament,
    );
  }

  factory GolemProfile.fromRow(Map<String, Object?> row) {
    return GolemProfile(
      seed: (row['golem_seed'] as num?)?.toInt() ?? 0,
      name: row['golem_name'] as String? ?? 'Golem',
      shape: GolemShape.fromId(row['golem_shape'] as String?),
      color: Color((row['golem_color'] as num?)?.toInt() ?? 0xFF2AA8FF),
      temperament: GolemTemperament.fromId(row['golem_personality'] as String?),
    );
  }

  Map<String, Object?> toColumns() => <String, Object?>{
    'golem_seed': seed,
    'golem_name': name,
    'golem_shape': shape.id,
    'golem_color': color.toARGB32(),
    'golem_personality': temperament.id,
  };

  String get colorHex =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// The eye keeps its pure black or white base for contrast. The body can
  /// blend, but the face stays two solid eyes.
  Color get eyeColor => eyeColorFor(color);

  GolemEyeShape get eyeShape => GolemEyeShape.fromSeed(seed);

  /// Three stops for the body wash. The first and last are derived from the
  /// stored colour, so old chats keep their golem and new golems still get a
  /// fresh, random blend.
  List<Color> get bodyColors {
    final random = Random(seed ^ 0x2F6E2B1);
    final hsl = HSLColor.fromColor(color);
    final direction = random.nextBool() ? 1.0 : -1.0;
    final hueShift = 22 + random.nextDouble() * 78;

    final top = hsl
        .withHue((hsl.hue + hueShift * 0.22 * direction) % 360)
        .withSaturation((hsl.saturation * 0.95).clamp(0.0, 1.0))
        .withLightness((hsl.lightness + 0.08).clamp(0.08, 0.92))
        .toColor();
    final bottom = hsl
        .withHue((hsl.hue + hueShift * direction) % 360)
        .withSaturation(
          (hsl.saturation * (0.88 + random.nextDouble() * 0.28)).clamp(
            0.0,
            1.0,
          ),
        )
        .withLightness(
          (hsl.lightness - (0.10 + random.nextDouble() * 0.16)).clamp(
            0.10,
            0.86,
          ),
        )
        .toColor();

    return <Color>[top, color, bottom];
  }

  String get systemPrompt {
    return 'Answer the user directly in plain language. Start with the '
        'substance of the answer. Keep replies short and useful. Do not greet, '
        'ask how you can help, or introduce yourself. If you are unsure, say '
        'so. Use plain words only.';
  }

  static Color _bodyColor(Random random) {
    // Any 24-bit colour is fair game, except pure black and pure white.
    while (true) {
      final rgb = random.nextInt(0x1000000);
      if (rgb == 0x000000 || rgb == 0xFFFFFF) continue;
      return Color(0xFF000000 | rgb);
    }
  }
}

/// WCAG relative luminance decides which pure eye colour has more contrast.
/// Black wins above this threshold; white below it.
const double eyeContrastThreshold = 0.179;

Color eyeColorFor(Color body) {
  return body.computeLuminance() > eyeContrastThreshold
      ? const Color(0xFF000000)
      : const Color(0xFFFFFFFF);
}

String titleForMessage(String text) {
  final collapsed = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) return 'New chat';
  if (collapsed.length <= 54) return collapsed;
  final cut = collapsed.substring(0, 54);
  final lastSpace = cut.lastIndexOf(' ');
  final title = lastSpace > 30 ? cut.substring(0, lastSpace) : cut;
  return '$title…';
}

const _firstNames = <String>[
  'Milo',
  'Juno',
  'Otto',
  'Nell',
  'Bram',
  'Remy',
  'Sable',
  'Wren',
  'Oona',
  'Kit',
  'Vale',
  'Moss',
  'Iris',
  'Sol',
  'Tess',
  'Rook',
  'Lark',
  'Nico',
  'Pia',
  'Bex',
  'Dara',
  'Emil',
  'Fen',
  'Gus',
  'Hale',
  'Ines',
  'Jory',
  'Kai',
  'Leni',
  'Mira',
  'Noor',
  'Oli',
  'Pax',
  'Quin',
  'Rhea',
  'Sami',
  'Tov',
  'Uma',
  'Vero',
  'Wynn',
  'Yara',
  'Zev',
];

const _lastNames = <String>[
  'Ash',
  'Bell',
  'Cairn',
  'Dune',
  'Ember',
  'Fern',
  'Gale',
  'Haze',
  'Indigo',
  'Joule',
  'Kestrel',
  'Loom',
  'Mica',
  'North',
  'Opal',
  'Pike',
  'Quartz',
  'Reed',
  'Stone',
  'Thistle',
  'Umber',
  'Vane',
  'Wick',
  'Yarrow',
  'Zinc',
  'Alder',
  'Brook',
  'Clay',
  'Drift',
  'Elm',
  'Frost',
  'Glint',
  'Holt',
  'Ivory',
  'Juniper',
  'Kelp',
  'Larch',
  'Marsh',
  'Nettle',
  'Onyx',
];
