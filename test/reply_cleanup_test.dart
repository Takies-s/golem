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

  test('drops a reply that only repeats the instructions', () {
    final raw = [
      'Hello, how can I help?',
      'No name, no greeting, no name.',
      'Just a golem.',
      'No emojis, no facts.',
      'Keep it short.',
    ].join('\n');

    expect(sanitizeReply(raw), '');
    expect(looksLikePromptEcho(raw), isTrue);
  });

  test('drops the rules but keeps the answer after them', () {
    final raw = [
      'No name, no facts. Just a golem. Keep it short.',
      'The capital of France is Paris.',
    ].join('\n');

    expect(sanitizeReply(raw), 'The capital of France is Paris.');
  });

  test('collapses repeated answer lines', () {
    final raw = [
      'The sky looks blue.',
      'The sky looks blue.',
      'The sky looks blue.',
    ].join('\n');

    expect(sanitizeReply(raw), 'The sky looks blue.');
  });

  test('does not mistake a real sentence for an instruction', () {
    const reply = 'There are no facts that support that claim.';
    expect(sanitizeReply(reply), reply);
    expect(looksLikePromptEcho(reply), isFalse);
  });

  test('catches the canned self-introduction', () {
    const reply = "I'm a golem. I'm here to help and support.";
    expect(looksLikePromptEcho(reply), isTrue);
    expect(isSelfIntro(reply), isTrue);
    expect(sanitizeReply(reply), '');
  });

  test('drops greeting-only replies', () {
    expect(sanitizeReply('Hello!'), '');
    expect(sanitizeReply("You're welcome!"), '');
    expect(looksLikePromptEcho('Hello!'), isTrue);
  });

  test('keeps a real answer that mentions a greeting', () {
    const reply = 'The capital of France is Paris. I am here to help.';
    expect(isSelfIntro(reply), isFalse);
    expect(looksLikePromptEcho(reply), isFalse);
    expect(sanitizeReply(reply), reply);
  });
}
