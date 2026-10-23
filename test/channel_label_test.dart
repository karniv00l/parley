import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/channel_label.dart';
import 'package:parley/fixtures/demo_workspace.dart';
import 'package:parley/models/models.dart';

void main() {
  final users = {
    DemoWorkspace.me.id: DemoWorkspace.me,
    DemoWorkspace.jules.id: DemoWorkspace.jules,
  };

  setUp(() => MmUser.nameFormat = 'full_name');
  tearDown(() => MmUser.nameFormat = 'username');

  test('name format follows the Mattermost preference', () {
    MmUser.nameFormat = 'username';
    expect(DemoWorkspace.jules.displayName, 'jules');
    MmUser.nameFormat = 'full_name';
    expect(DemoWorkspace.jules.displayName, 'Jules Kaur');
  });

  test('self DM is labelled with (you)', () {
    final self = MmChannel(
      id: 'ch-self',
      teamId: '',
      type: 'D',
      name: '${DemoWorkspace.me.id}__${DemoWorkspace.me.id}',
      displayName: '',
    );
    expect(
      channelLabel(self, users, DemoWorkspace.me.id),
      '${DemoWorkspace.me.displayName} (you)',
    );
  });

  test('GM label drops my own username from the server display name', () {
    const gm = MmChannel(
      id: 'ch-gm2',
      teamId: '',
      type: 'G',
      name: 'gm2',
      displayName: 'jules, rosa, dev',
    );
    expect(channelLabel(gm, users, DemoWorkspace.me.id), 'jules, dev');
  });

  test('open channel uses display name then name', () {
    expect(
      channelLabel(DemoWorkspace.eng, users, DemoWorkspace.me.id),
      'eng-platform',
    );
    const unnamed = MmChannel(
      id: 'ch-x',
      teamId: 'team-acme',
      type: 'O',
      name: 'ops',
      displayName: '',
    );
    expect(channelLabel(unnamed, users, DemoWorkspace.me.id), 'ops');
  });

  test('DM label is the other person, not me', () {
    final dm = MmChannel(
      id: 'ch-dm',
      teamId: '',
      type: 'D',
      name: '${DemoWorkspace.me.id}__${DemoWorkspace.jules.id}',
      displayName: '',
    );
    expect(channelLabel(dm, users, DemoWorkspace.me.id), 'Jules Kaur');
    expect(dmPeer(dm, users, DemoWorkspace.me.id)?.id, DemoWorkspace.jules.id);
    expect(dmPeerIds(dm.name, DemoWorkspace.me.id), [DemoWorkspace.jules.id]);
  });

  test('GM label joins member display names', () {
    const gm = MmChannel(
      id: 'ch-gm',
      teamId: '',
      type: 'G',
      name: 'gm',
      displayName: '',
    );
    expect(
      channelLabel(
        gm,
        users,
        DemoWorkspace.me.id,
        memberIds: [DemoWorkspace.me.id, DemoWorkspace.jules.id],
      ),
      'Jules Kaur',
    );
  });

  test('continuation only stacks same-day messages within five minutes', () {
    const first = MmPost(
      id: 'p1',
      channelId: 'ch',
      userId: 'u1',
      message: 'hi',
      createAt: 1_720_000_000_000,
    );
    final soon = first.copyWith(message: 'again');
    final later = MmPost(
      id: 'p2',
      channelId: 'ch',
      userId: 'u1',
      message: 'later',
      createAt: first.createAt + (6 * 60 * 1000),
    );
    expect(isContinuation(soon, first), isTrue);
    expect(isContinuation(later, first), isFalse);
    expect(isSamePoster(first.copyWith(message: 'x'), first), isTrue);
  });

  test('system messages fall back to type-specific copy', () {
    final join = MmPost(
      id: 's1',
      channelId: 'ch',
      userId: DemoWorkspace.jules.id,
      message: '',
      createAt: 0,
      type: 'system_join_channel',
    );
    expect(systemMessageText(join, users), 'Jules Kaur joined the channel.');
    expect(
      systemMessageText(join.copyWith(message: 'custom'), users),
      'custom',
    );
  });

  test('findDirectChannel matches the other person or a self DM', () {
    expect(
      findDirectChannel(
        DemoWorkspace.channels,
        DemoWorkspace.me.id,
        DemoWorkspace.jules.id,
      )?.id,
      DemoWorkspace.dmJules.id,
    );
    const self = MmChannel(
      id: 'ch-self',
      teamId: '',
      type: 'D',
      name: 'user-rosa__user-rosa',
      displayName: '',
    );
    expect(
      findDirectChannel([self], DemoWorkspace.me.id, DemoWorkspace.me.id)?.id,
      'ch-self',
    );
  });
}
