import 'package:flutter_test/flutter_test.dart';
import 'package:parley/api/websocket/mm_websocket.dart';

void main() {
  test('reconnect delay grows and clamps', () {
    const policy = ReconnectPolicy(
      initial: Duration(milliseconds: 400),
      max: Duration(seconds: 20),
      factor: 1.8,
    );
    expect(policy.delayFor(0).inMilliseconds, 400);
    expect(policy.delayFor(1).inMilliseconds, 720);
    expect(policy.delayFor(2).inMilliseconds, 1296);
    expect(policy.delayFor(12).inMilliseconds, 20000);
  });
}
