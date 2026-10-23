import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/links.dart';
import 'package:parley/models/models.dart';

void main() {
  const session = ParleySession(
    baseUrl: 'https://mm.example.com/',
    token: 'secret',
    user: MmUser(id: 'u', username: 'me', email: ''),
  );

  test('token only goes to the exact server origin', () {
    expect(
      session.isServerUrl('https://mm.example.com/api/v4/files/1'),
      isTrue,
    );
    expect(session.isServerUrl('https://MM.example.com/x'), isTrue);
    // Look-alike hosts that share the URL prefix must not get the token.
    expect(
      session.isServerUrl('https://mm.example.com.evil.io/x.png'),
      isFalse,
    );
    expect(
      session.isServerUrl('https://mm.example.com@evil.io/x.png'),
      isFalse,
    );
    expect(session.isServerUrl('http://mm.example.com/x'), isFalse);
    expect(session.isServerUrl('https://mm.example.com:8443/x'), isFalse);
    expect(session.isServerUrl('/api/v4/files/1'), isFalse);
  });

  test('unsafe link schemes are refused before reaching the OS', () async {
    expect(
      await openExternalLink('file:///Applications/Calculator.app'),
      isFalse,
    );
    expect(await openExternalLink('javascript:alert(1)'), isFalse);
    expect(await openExternalLink('vscode://open?path=/etc/passwd'), isFalse);
    expect(await openExternalLink('smb://evil/share'), isFalse);
    expect(await openExternalLink('https:///no-host'), isFalse);
    expect(await openExternalLink('not a url at all'), isFalse);
  });
}
