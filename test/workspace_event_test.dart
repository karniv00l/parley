import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:parley/api/websocket/mm_websocket.dart';
import 'package:parley/state/workspace/workspace_event.dart';

void main() {
  test('parses posted, typing, and status events', () {
    final posted = parseWorkspaceEvent(
      MmWsEvent.fromJson({
        'event': 'posted',
        'data': {
          'post': jsonEncode({'id': 'p1', 'channel_id': 'c1', 'user_id': 'u1'}),
        },
      }),
    );
    expect(posted, isA<PostedEvent>());
    expect((posted as PostedEvent).post.id, 'p1');

    final typing = parseWorkspaceEvent(
      MmWsEvent.fromJson({
        'event': 'typing',
        'data': {'user_id': 'u1', 'channel_id': 'c1'},
      }),
    );
    expect(typing, isA<TypingEvent>());

    final status = parseWorkspaceEvent(
      MmWsEvent.fromJson({
        'event': 'status_change',
        'data': {'user_id': 'u1', 'status': 'away'},
      }),
    );
    expect(status, isA<StatusChangeEvent>());
    expect(
      applyStatusChange(const {}, status as StatusChangeEvent)['u1'],
      'away',
    );
  });

  test('parses reaction payloads from string or map', () {
    final asString = parseWorkspaceEvent(
      MmWsEvent.fromJson({
        'event': 'reaction_added',
        'data': {
          'reaction': jsonEncode({
            'user_id': 'u1',
            'post_id': 'p1',
            'emoji_name': 'wave',
            'create_at': 1,
          }),
        },
      }),
    );
    expect(asString, isA<ReactionChangedEvent>());
    expect((asString as ReactionChangedEvent).added, isTrue);

    final asMap = parseWorkspaceEvent(
      MmWsEvent.fromJson({
        'event': 'reaction_removed',
        'data': {
          'reaction': {
            'user_id': 'u1',
            'post_id': 'p1',
            'emoji_name': 'wave',
            'create_at': 1,
          },
        },
      }),
    );
    expect(asMap, isA<ReactionChangedEvent>());
    expect((asMap as ReactionChangedEvent).added, isFalse);
  });

  test('applyTyping adds and removes users', () {
    var typing = applyTyping(
      const {},
      channelId: 'c1',
      userId: 'u1',
      present: true,
    );
    expect(typing['c1'], {'u1'});
    typing = applyTyping(typing, channelId: 'c1', userId: 'u1', present: false);
    expect(typing, isEmpty);
  });

  test('parses read, preference and category sync events', () {
    WorkspaceEvent? parse(String event, Map<String, dynamic> data) =>
        parseWorkspaceEvent(MmWsEvent.fromJson({'event': event, 'data': data}));

    final viewed = parse('channel_viewed', {'channel_id': 'c1'});
    expect((viewed as ChannelsViewedEvent).channelIds, ['c1']);

    final many = parse('multiple_channels_viewed', {
      'channel_times': {'c1': 1, 'c2': 2},
    });
    expect((many as ChannelsViewedEvent).channelIds, ['c1', 'c2']);

    expect(parse('preferences_changed', {}), isA<PreferencesChangedEvent>());
    expect(
      parse('sidebar_category_updated', {}),
      isA<CategoriesChangedEvent>(),
    );
    expect(parse('post_unread', {}), isA<UnreadsChangedEvent>());
    final user = parse('user_updated', {
      'user': {'id': 'u1', 'username': 'kon'},
    });
    expect((user as UserUpdatedEvent).user.username, 'kon');
  });
}
