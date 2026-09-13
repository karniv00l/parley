import 'package:flutter_test/flutter_test.dart';
import 'package:parley/fixtures/demo_workspace.dart';
import 'package:parley/models/models.dart';

void main() {
  test('normalizedUrl strips trailing slashes', () {
    final session = ParleySession(
      baseUrl: 'https://chat.example.com/',
      token: 't',
      user: DemoWorkspace.me,
    );
    expect(session.normalizedUrl, 'https://chat.example.com');
    expect(session.fileUrl('f1'), 'https://chat.example.com/api/v4/files/f1');
    expect(
      session.avatarUrl('u1', lastPictureUpdate: 9),
      'https://chat.example.com/api/v4/users/u1/image?_=+9',
    );
  });

  test('public session json omits the auth token', () {
    final session = ParleySession(
      baseUrl: 'https://chat.example.com',
      token: 'secret-token',
      user: DemoWorkspace.me,
    );
    expect(session.toJson(includeToken: false).containsKey('token'), isFalse);
    expect(session.toJson()['token'], 'secret-token');
  });

  test('session json round-trips', () {
    final session = ParleySession.demoSession(DemoWorkspace.me);
    final restored = ParleySession.fromJson(session.toJson());
    expect(restored.baseUrl, session.baseUrl);
    expect(restored.token, session.token);
    expect(restored.user.id, DemoWorkspace.me.id);
    expect(restored.demo, isTrue);
  });

  test('client config reads MFA and collapsed threads', () {
    final config = ClientConfig.fromJson({
      'SiteName': 'Acme',
      'EnableMultifactorAuthentication': 'true',
      'CollapsedThreads': 'disabled',
      'Version': '10.1.0',
    });
    expect(config.siteName, 'Acme');
    expect(config.enableMultifactorAuthentication, isTrue);
    expect(config.threadsEnabled, isFalse);
    expect(config.version, '10.1.0');
  });
}
