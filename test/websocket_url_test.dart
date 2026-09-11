import 'package:flutter_test/flutter_test.dart';
import 'package:parley/api/mattermost_api.dart';

void main() {
  test('websocket url stays at the host root', () {
    final api = MattermostApi(baseUrl: 'https://chat.example.com');
    expect(api.websocketUrl(), 'wss://chat.example.com/api/v4/websocket');
  });

  test('websocket url keeps a server subpath', () {
    final api = MattermostApi(baseUrl: 'https://example.com/mattermost/');
    expect(api.websocketUrl(), 'wss://example.com/mattermost/api/v4/websocket');
  });

  test('http servers use ws', () {
    final api = MattermostApi(baseUrl: 'http://mm.local/chat');
    expect(api.websocketUrl(), 'ws://mm.local/chat/api/v4/websocket');
  });
}
