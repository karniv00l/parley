import 'package:flutter_test/flutter_test.dart';
import 'package:parley/features/notify/desktop_notify_policy.dart';
import 'package:parley/models/models.dart';

MmPost _post({
  required String id,
  required String userId,
  required String channelId,
  required int createAt,
  String message = 'hello',
}) {
  return MmPost(
    id: id,
    channelId: channelId,
    userId: userId,
    message: message,
    createAt: createAt,
  );
}

void main() {
  final me = MmUser(id: 'me', username: 'me', email: 'me@x');
  final other = MmUser(id: 'u2', username: 'ada', email: 'ada@x');
  final session = ParleySession(
    baseUrl: 'https://mm.example',
    token: 't',
    user: me,
  );
  final open = MmChannel(
    id: 'c1',
    teamId: 't1',
    type: 'O',
    name: 'eng',
    displayName: 'eng',
  );
  final dm = MmChannel(
    id: 'dm1',
    teamId: '',
    type: 'D',
    name: 'me__u2',
    displayName: 'ada',
  );
  final now = 1_000_000;

  test('skips own posts, system posts, and stale posts', () {
    final hits = postsToNotify(
      incoming: [
        _post(id: '1', userId: me.id, channelId: open.id, createAt: now),
        _post(
          id: '2',
          userId: other.id,
          channelId: open.id,
          createAt: now - 60 * 1000,
        ),
        MmPost(
          id: '3',
          channelId: open.id,
          userId: other.id,
          message: '',
          createAt: now,
          type: 'system_join_channel',
        ),
      ],
      session: session,
      channels: {open.id: open},
      users: {other.id: other},
      selectedChannelId: 'other',
      focused: false,
      desktopNotify: true,
      nowMs: now,
    );
    expect(hits, isEmpty);
  });

  test('notifies DMs and mentions, not ordinary channel posts', () {
    final mention = _post(
      id: 'm',
      userId: other.id,
      channelId: open.id,
      createAt: now,
      message: 'hey @me',
    );
    final ordinary = _post(
      id: 'o',
      userId: other.id,
      channelId: open.id,
      createAt: now,
      message: 'stand-up?',
    );
    final dmPost = _post(
      id: 'd',
      userId: other.id,
      channelId: dm.id,
      createAt: now,
    );
    final hits = postsToNotify(
      incoming: [mention, ordinary, dmPost],
      session: session,
      channels: {open.id: open, dm.id: dm},
      users: {other.id: other},
      selectedChannelId: open.id,
      focused: false,
      desktopNotify: true,
      nowMs: now,
    );
    expect(hits.map((h) => h.post.id), ['m', 'd']);
    expect(hits.first.mention, isTrue);
  });

  test('skips the channel the user is already looking at', () {
    final hits = postsToNotify(
      incoming: [
        _post(
          id: '1',
          userId: other.id,
          channelId: open.id,
          createAt: now,
          message: 'hey @me',
        ),
      ],
      session: session,
      channels: {open.id: open},
      users: {other.id: other},
      selectedChannelId: open.id,
      focused: true,
      desktopNotify: true,
      nowMs: now,
    );
    expect(hits, isEmpty);
  });
}
