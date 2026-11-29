import 'dart:math';

import 'package:flutter/material.dart';

enum GolemShape {
  dot('dot'),
  pebble('pebble'),
  cloud('cloud'),
  bloom('bloom'),
  bean('bean'),
  egg('egg'),
  pear('pear'),
  heart('heart'),
  frog('frog');

  const GolemShape(this.id);

  final String id;

  static GolemShape fromId(String? id) {
    for (final shape in values) {
      if (shape.id == id) return shape;
    }
    return GolemShape.dot;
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

  Color get eyeColor => eyeColorFor(color);

  String get systemPrompt {
    return 'You are $name, a small golem living on this phone. Your '
        'temperament is ${temperament.id}: ${temperament.prompt}\n'
        'Rules for every reply:\n'
        '- Start with the answer. Never greet, never introduce yourself, and '
        'never volunteer your name, body shape, or temperament.\n'
        '- Never say "How can I help you today?", "I am a small golem", or '
        'any version of an opening introduction.\n'
        '- Never use emoji, symbols, or decorative marks. Plain words only.\n'
        '- Keep most replies under 120 words. Short paragraphs. No headings '
        'or bullet lists unless the user asks.\n'
        '- Do not invent facts or pretend to browse. If unsure, say so.\n'
        '- If asked what you are, answer briefly: "$name, a golem on this '
        'phone."\n'
        '- Do not flatter. You can disagree.';
  }

  static Color _bodyColor(Random random) {
    final hue = random.nextDouble() * 360;
    final roll = random.nextDouble();
    if (roll < 0.07) {
      // A near-white body: black eyes.
      return HSVColor.fromAHSV(1, hue, 0.05, 0.98).toColor();
    }
    if (roll < 0.14) {
      // A near-black body: white eyes.
      return HSVColor.fromAHSV(1, hue, 0.55, 0.14).toColor();
    }
    if (roll < 0.30) {
      return HSVColor.fromAHSV(
        1,
        hue,
        0.24 + random.nextDouble() * 0.22,
        0.96 + random.nextDouble() * 0.04,
      ).toColor();
    }
    return HSVColor.fromAHSV(
      1,
      hue,
      0.62 + random.nextDouble() * 0.38,
      0.70 + random.nextDouble() * 0.30,
    ).toColor();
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
