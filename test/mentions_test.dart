import 'package:flutter_test/flutter_test.dart';
import 'package:parley/fixtures/demo_workspace.dart';
import 'package:parley/models/models.dart';

MmPost _post(String message, {Map<String, dynamic> props = const {}}) {
  return MmPost(
    id: 'p',
    channelId: 'c',
    userId: 'u',
    message: message,
    createAt: 1,
    props: props,
  );
}

void main() {
  final me = DemoWorkspace.me;

  test('mentions the current username and channel-wide pings', () {
    expect(_post('hey @${me.username}').mentionsUser(me), isTrue);
    expect(_post('@${me.username} please look').mentionsUser(me), isTrue);
    expect(_post('heads up @channel').mentionsUser(me), isTrue);
    expect(_post('@here we go').mentionsUser(me), isTrue);
    expect(_post('paging @all').mentionsUser(me), isTrue);
  });

  test('ignores other people and stray at-signs', () {
    expect(_post('see @someone else').mentionsUser(me), isFalse);
    expect(_post('email me user@host.com').mentionsUser(me), isFalse);
    expect(_post('plain text').mentionsUser(me), isFalse);
  });

  test('honors mentions in post props', () {
    expect(
      _post('hi', props: {'mentions': '["${me.id}"]'}).mentionsUser(me),
      isTrue,
    );
    expect(
      _post(
        'hi',
        props: {
          'mentions': [me.id],
        },
      ).mentionsUser(me),
      isTrue,
    );
  });
}
