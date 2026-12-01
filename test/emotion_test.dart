import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/emotion.dart';

void main() {
  test('parses and strips a feeling tag', () {
    const reply = 'Paris is the capital. [feeling:proud]';
    expect(parseFeeling(reply), BlobFeeling.proud);
    expect(stripFeelingTag(reply), 'Paris is the capital.');
  });

  test('understands common aliases', () {
    expect(parseFeeling('wow [feeling:shocked]'), BlobFeeling.surprised);
    expect(parseFeeling('fine [emotion:mad]'), BlobFeeling.annoyed);
    expect(parseFeeling('ok [face:sleepy]'), BlobFeeling.tired);
  });

  test('returns null when the model does not choose a face', () {
    expect(parseFeeling('Just an answer.'), isNull);
    expect(stripFeelingTag('Just an answer.'), 'Just an answer.');
  });

  test('has twelve usable feelings', () {
    expect(BlobFeeling.values.length, 12);
    expect(
      BlobFeeling.values.map((f) => f.id).toSet().length,
      12,
    );
  });
}
