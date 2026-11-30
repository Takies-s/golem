/// Small on-device model output sometimes drifts into greetings, emoji, or a
/// paraphrase of its own instructions. We clean that before showing a reply so
/// the character stays quiet and useful — without throwing away real answers.
final RegExp _emojiPattern = RegExp(
  r'(?:[\u{1F000}-\u{1FAFF}]|[\u{2600}-\u{27BF}]|[\u{2190}-\u{21FF}]|'
  r'[\u{2B00}-\u{2BFF}]|[\u{FE0F}])+',
  unicode: true,
);

String stripEmoji(String text) => text.replaceAll(_emojiPattern, '');

final List<RegExp> _introStartPatterns = <RegExp>[
  // ignore: prefer_single_quotes
  RegExp(r"^\s*(hi|hello|hey|bye)[,!]?\s+i'?m\b", caseSensitive: false),
  // ignore: prefer_single_quotes
  RegExp(r"^\s*i'?m\s+[A-Z][a-z]+\s+[A-Z][a-z]+\b", caseSensitive: false),
  // ignore: prefer_single_quotes
  RegExp(r"^\s*i am\s+[A-Z][a-z]+\s+[A-Z][a-z]+\b", caseSensitive: false),
  RegExp(r"^\s*i'?m\s+a\s+small\s+golem\b", caseSensitive: false),
  RegExp(r"^\s*i'?m a golem\b", caseSensitive: false),
  RegExp(r'^\s*i am a golem\b', caseSensitive: false),
  RegExp(r'^\s*as an ai\b', caseSensitive: false),
  RegExp(r"^\s*i'?m a language model\b", caseSensitive: false),
];

final List<RegExp> _introAnywherePatterns = <RegExp>[
  RegExp(r"\bi'?m here to (help|support)\b", caseSensitive: false),
  RegExp(r'\bi am here to (help|support)\b', caseSensitive: false),
  RegExp(r'\bhow\s+can\s+i\s+help\b', caseSensitive: false),
];

final List<RegExp> _greetingOnlyPatterns = <RegExp>[
  RegExp(r'^\s*(hello|hi|hey|bye|goodbye)[!.]?\s*$', caseSensitive: false),
  RegExp(r"^\s*you'?re welcome[!.]?\s*$", caseSensitive: false),
];

/// Instruction text the small model sometimes repeats as an answer.
final List<RegExp> _ruleEchoPatterns = <RegExp>[
  RegExp(r'^\s*no\s+name\b', caseSensitive: false),
  RegExp(r'^\s*no\s+greeting\b', caseSensitive: false),
  RegExp(r'^\s*no\s+emojis?\b', caseSensitive: false),
  RegExp(r'^\s*no\s+self[- ]description\b', caseSensitive: false),
  RegExp(r'\bjust\s+a\s+golem\b', caseSensitive: false),
  RegExp(r'\bkeep\s+it\s+short\b', caseSensitive: false),
  RegExp(r'^\s*never\s+(greet|introduce|use\s+emoji)\b', caseSensitive: false),
  RegExp(r'^\s*answer\s+the\s+user\b', caseSensitive: false),
];

final List<RegExp> _weakEchoPatterns = <RegExp>[
  RegExp(r'\bno\s+facts?\b', caseSensitive: false),
  RegExp(r'\bno\s+name\b', caseSensitive: false),
  RegExp(r'\bno\s+greeting\b', caseSensitive: false),
  RegExp(r'\bno\s+emojis?\b', caseSensitive: false),
];

/// True only when the whole text is a greeting or self-description with no
/// answer in it. The word limit keeps a real answer that mentions a greeting
/// from being thrown away.
bool isSelfIntro(String text) {
  final collapsed = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) return false;
  if (_introStartPatterns.any((p) => p.hasMatch(collapsed)) ||
      _greetingOnlyPatterns.any((p) => p.hasMatch(collapsed))) {
    return true;
  }
  return collapsed.split(' ').length <= 10 &&
      _introAnywherePatterns.any((p) => p.hasMatch(collapsed));
}

bool _isEchoLine(String line) {
  final collapsed = line.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) return false;
  if (isSelfIntro(collapsed)) return true;
  final strong = _ruleEchoPatterns.where((p) => p.hasMatch(collapsed)).length;
  final weak = _weakEchoPatterns.where((p) => p.hasMatch(collapsed)).length;
  final words = collapsed.split(' ').length;
  if (strong > 0 && words <= 18) return true;
  if (strong + weak >= 2) return true;
  if (weak > 0 && words <= 4) return true;
  return false;
}

/// True when a whole reply is a rule paraphrase rather than an answer.
bool looksLikePromptEcho(String text) {
  final collapsed = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) return false;
  if (isSelfIntro(collapsed)) return true;
  final strong = _ruleEchoPatterns.where((p) => p.hasMatch(collapsed)).length;
  final weak = _weakEchoPatterns.where((p) => p.hasMatch(collapsed)).length;
  final words = collapsed.split(' ').length;
  return strong + weak >= 2 || (strong > 0 && words <= 24);
}

String _lineKey(String line) {
  return line
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String sanitizeReply(String text) {
  final withoutEmoji = stripEmoji(text);
  final kept = <String>[];
  final seen = <String>{};
  for (final line in withoutEmoji.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      if (kept.isNotEmpty && kept.last.isNotEmpty) kept.add('');
      continue;
    }
    if (isSelfIntro(trimmed)) continue;
    if (_isEchoLine(trimmed)) continue;
    final key = _lineKey(trimmed);
    final words = key.isEmpty ? 0 : key.split(' ').length;
    if (words >= 4 && !seen.add(key)) continue;
    kept.add(line.trimRight());
  }
  while (kept.isNotEmpty && kept.last.isEmpty) {
    kept.removeLast();
  }
  return kept.join('\n').trim();
}
