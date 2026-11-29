/// Small on-device model output sometimes drifts into greetings and emoji even
/// when the system prompt forbids them. We clean that before showing a reply so
/// the character stays quiet and useful.
final RegExp _emojiPattern = RegExp(
  r'(?:[\u{1F000}-\u{1FAFF}]|[\u{2600}-\u{27BF}]|[\u{2190}-\u{21FF}]|'
  r'[\u{2B00}-\u{2BFF}]|[\u{FE0F}])+',
  unicode: true,
);

final List<RegExp> _introPatterns = <RegExp>[
  // ignore: prefer_single_quotes
  RegExp(r"^\s*(hi|hello|hey|bye)[,!]?\s+i'?m\b", caseSensitive: false),
  // ignore: prefer_single_quotes
  RegExp(r"^\s*i'?m\s+[A-Z][a-z]+\s+[A-Z][a-z]+\b", caseSensitive: false),
  // ignore: prefer_single_quotes
  RegExp(r"^\s*i am\s+[A-Z][a-z]+\s+[A-Z][a-z]+\b", caseSensitive: false),
  RegExp(r"^\s*i'?m\s+a\s+small\s+golem\b", caseSensitive: false),
  RegExp(r'how can i help you today', caseSensitive: false),
  RegExp(r'^\s*as an ai\b', caseSensitive: false),
  RegExp(r"^\s*i'?m a language model\b", caseSensitive: false),
];

String sanitizeReply(String text) {
  final withoutEmoji = text.replaceAll(_emojiPattern, '');
  final kept = <String>[];
  for (final line in withoutEmoji.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      if (kept.isNotEmpty && kept.last.isNotEmpty) kept.add('');
      continue;
    }
    if (_introPatterns.any((pattern) => pattern.hasMatch(trimmed))) {
      continue;
    }
    kept.add(line.trimRight());
  }
  return kept.join('\n').trim();
}
