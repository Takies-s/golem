/// The small face vocabulary the model can choose from. Each feeling maps to
/// eye shape, body tilt and glow in the blob painter.
enum BlobFeeling {
  calm('calm'),
  listening('listening'),
  thinking('thinking'),
  speaking('speaking'),
  happy('happy'),
  curious('curious'),
  surprised('surprised'),
  confused('confused'),
  sad('sad'),
  annoyed('annoyed'),
  proud('proud'),
  tired('tired');

  const BlobFeeling(this.id);
  final String id;
}

final RegExp _feelingTag = RegExp(
  r'\[\s*(?:feeling|face|emotion)\s*:\s*([a-z]+)\s*\]',
  caseSensitive: false,
);

/// Removes the instruction tag before the reply is spoken or shown.
String stripFeelingTag(String text) =>
    text.replaceAll(_feelingTag, '').trim();

/// Reads a feeling tag if the model chose one.
BlobFeeling? parseFeeling(String text) {
  final match = _feelingTag.firstMatch(text);
  if (match == null) return null;
  final word = match.group(1)!.toLowerCase();
  for (final feeling in BlobFeeling.values) {
    if (feeling.id == word) return feeling;
  }
  return switch (word) {
    'joy' || ' glad' || 'excited' => BlobFeeling.happy,
    'wondering' || 'interested' => BlobFeeling.curious,
    'shocked' || 'wow' => BlobFeeling.surprised,
    'angry' || 'mad' => BlobFeeling.annoyed,
    'sleepy' || 'bored' => BlobFeeling.tired,
    'sorry' => BlobFeeling.sad,
    _ => null,
  };
}

/// Kept short so a small model can actually follow it.
const String bodyManual =
    'Reply briefly. You may choose one face feeling and put it at the very end '
    'like [feeling:happy]. Choose only from: calm, curious, thinking, happy, '
    'surprised, confused, sad, annoyed, proud, tired. The face is yours to use, '
    'so choose the feeling that matches your answer.';
