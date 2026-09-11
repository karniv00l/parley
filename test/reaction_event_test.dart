import 'package:flutter_test/flutter_test.dart';
import 'package:parley/models/models.dart';

void main() {
  const reaction = MmReaction(
    userId: 'u1',
    postId: 'p1',
    emojiName: 'thumbsup',
    createAt: 1,
  );

  test('adds a reaction that was not already present', () {
    final next = applyReactionEvent(const [], reaction, added: true);
    expect(next, hasLength(1));
    expect(next.single.emojiName, 'thumbsup');
  });

  test('does not duplicate an existing reaction on add', () {
    final next = applyReactionEvent([reaction], reaction, added: true);
    expect(next, hasLength(1));
  });

  test('removes a matching reaction', () {
    final next = applyReactionEvent([reaction], reaction, added: false);
    expect(next, isEmpty);
  });
}
