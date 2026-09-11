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
}
