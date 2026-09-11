import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:parley/api/websocket/mm_websocket.dart';

void main() {
  test('parses websocket event and embedded post json', () {
    final post = {'id': 'p1', 'message': 'hello'};
    final event = MmWsEvent.fromJson({
      'event': 'posted',
      'data': {'post': jsonEncode(post), 'channel_type': 'O'},
      'broadcast': {'channel_id': 'ch1'},
    });
    expect(event.event, 'posted');
    expect(event.channelId, 'ch1');
    expect(event.broadcast['channel_id'], 'ch1');
    expect(event.postJson()?['id'], 'p1');
  });

  test('accepts a post that is already a map', () {
    final event = MmWsEvent.fromJson({
      'event': 'posted',
      'data': {
        'post': {'id': 'p2'},
      },
    });
    expect(event.postJson()?['id'], 'p2');
  });

  test('returns null when post payload is missing', () {
    final event = MmWsEvent.fromJson({'event': 'typing', 'data': {}});
    expect(event.postJson(), isNull);
  });

  test('reads typing channel from broadcast or data', () {
    final fromBroadcast = MmWsEvent.fromJson({
      'event': 'typing',
      'data': {'user_id': 'u1'},
      'broadcast': {'channel_id': 'dm1'},
    });
    expect(fromBroadcast.channelId, 'dm1');
    final fromData = MmWsEvent.fromJson({
      'event': 'typing',
      'data': {'user_id': 'u1', 'channel_id': 'ch2'},
    });
    expect(fromData.channelId, 'ch2');
  });
}
