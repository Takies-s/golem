import 'package:flutter_test/flutter_test.dart';
import 'package:golem/core/reply_cleanup.dart';

void main() {
  test('removes emoji and decorative marks', () {
    expect(
      sanitizeReply('Here is the answer. 😊✨'),
      'Here is the answer.',
    );
  });

  test('drops repeated self-introductions', () {
    final raw = [
      "Bye, I'm Kit Yarrow, a curious golem. 😊",
      "I'm a small golem, Kit Yarrow, who loves to ask questions.",
      'How can I help you today? 😊',
      'The short answer is yes.',
    ].join('\n');

    expect(sanitizeReply(raw), 'The short answer is yes.');
  });

  test('keeps useful text intact', () {
    const reply = 'Use a 2048-token context and cap replies at 512 tokens.';
    expect(sanitizeReply(reply), reply);
  });
}
