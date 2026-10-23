import 'package:flutter_test/flutter_test.dart';
import 'package:parley/models/models.dart';
import 'package:parley/state/workspace/session_controller.dart';
import 'package:parley/state/workspace/sidebar_layout.dart';

MmChannel channel(String id, String type, {int lastPostAt = 0}) => MmChannel(
  id: id,
  teamId: 't',
  type: type,
  name: id,
  displayName: id,
  lastPostAt: lastPostAt,
);

void main() {
  final session = SessionState(
    channels: [
      channel('a', 'O', lastPostAt: 1),
      channel('b', 'O', lastPostAt: 3),
      channel('c', 'O', lastPostAt: 2),
      channel('dm', 'D'),
    ],
  );

  test('order follows the displayed sorting, unknown ids last', () {
    const recent = MmChannelCategory(
      id: 'x',
      displayName: 'X',
      type: 'custom',
      channelIds: ['a', 'gone', 'b', 'c'],
      sorting: 'recent',
    );
    expect(categoryOrder(recent, session, me: null), ['b', 'c', 'a', 'gone']);
  });

  test('channels and DMs stay in their own built-in categories', () {
    const dms = MmChannelCategory(
      id: 'd',
      displayName: 'DMs',
      type: 'direct_messages',
    );
    const channels = MmChannelCategory(
      id: 'c',
      displayName: 'Channels',
      type: 'channels',
    );
    const custom = MmChannelCategory(
      id: 'u',
      displayName: 'Mine',
      type: 'custom',
    );
    final open = session.channels.first;
    final direct = session.channels.last;
    expect(categoryAccepts(dms, open), isFalse);
    expect(categoryAccepts(dms, direct), isTrue);
    expect(categoryAccepts(channels, direct), isFalse);
    expect(categoryAccepts(custom, direct), isTrue);
    expect(categoryAccepts(custom, open), isTrue);
  });
}
