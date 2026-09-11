import '../models/models.dart';

class DemoWorkspace {
  static const team = MmTeam(
    id: 'team-acme',
    name: 'acme-engineering',
    displayName: 'Acme Engineering',
  );

  static const me = MmUser(
    id: 'user-rosa',
    username: 'rosa',
    email: 'rosa@acme.example',
    firstName: 'Rosa',
    lastName: 'Silva',
  );

  static const jules = MmUser(
    id: 'user-jules',
    username: 'jules',
    email: 'jules@acme.example',
    firstName: 'Jules',
    lastName: 'Kaur',
    timezone: MmUserTimezone(automatic: 'America/Los_Angeles'),
  );

  static const dev = MmUser(
    id: 'user-dev',
    username: 'devmehta',
    email: 'dev@acme.example',
    firstName: 'Dev',
    lastName: 'Mehta',
    timezone: MmUserTimezone(automatic: 'Asia/Kolkata'),
  );

  static const users = [me, jules, dev];

  static const eng = MmChannel(
    id: 'ch-eng',
    teamId: 'team-acme',
    type: 'O',
    name: 'eng-platform',
    displayName: 'eng-platform',
    purpose: 'Runtime, queues and the deploy pipeline.',
    header: 'Runtime, queues and the deploy pipeline.',
    lastPostAt: 1720000000000,
    mentionCount: 0,
    msgCount: 12,
    unread: true,
  );

  static const incident = MmChannel(
    id: 'ch-inc',
    teamId: 'team-acme',
    type: 'O',
    name: 'inc-2211-checkout',
    displayName: 'inc-2211-checkout',
    purpose: 'SEV2 · checkout worker queue',
    unread: true,
    mentionCount: 1,
    msgCount: 4,
  );

  static const design = MmChannel(
    id: 'ch-design',
    teamId: 'team-acme',
    type: 'O',
    name: 'design-review',
    displayName: 'design-review',
  );

  static const deploys = MmChannel(
    id: 'ch-deploys',
    teamId: 'team-acme',
    type: 'O',
    name: 'deploys',
    displayName: 'deploys',
  );

  static const general = MmChannel(
    id: 'ch-general',
    teamId: 'team-acme',
    type: 'O',
    name: 'general',
    displayName: 'general',
  );

  static const hiring = MmChannel(
    id: 'ch-hiring',
    teamId: 'team-acme',
    type: 'P',
    name: 'hiring-backend',
    displayName: 'hiring-backend',
  );

  static const dmJules = MmChannel(
    id: 'ch-dm-jules',
    teamId: '',
    type: 'D',
    name: 'user-rosa__user-jules',
    displayName: 'Jules Kaur',
  );

  static const dmDev = MmChannel(
    id: 'ch-dm-dev',
    teamId: '',
    type: 'D',
    name: 'user-rosa__user-dev',
    displayName: 'Dev Mehta',
  );

  static List<MmChannel> get channels => [
    eng,
    incident,
    design,
    deploys,
    general,
    hiring,
    dmJules,
    dmDev,
  ];

  static final posts = <String, List<MmPost>>{
    eng.id: [
      MmPost(
        id: 'p1',
        channelId: eng.id,
        userId: jules.id,
        message: 'Queue depth on `checkout-worker` has been climbing since the 09:10 deploy. Not paging yet but it\'s not draining either.',
        createAt: _at(9, 42),
      ),
      MmPost(
        id: 'p2',
        channelId: eng.id,
        userId: dev.id,
        message: 'That deploy included the retry change. I\'d bet on the backoff being too aggressive.',
        createAt: _at(9, 44),
        metadata: const MmPostMetadata(
          reactions: [
            MmReaction(
              userId: 'user-jules',
              postId: 'p2',
              emojiName: 'eyes',
              createAt: 1,
            ),
            MmReaction(
              userId: 'user-rosa',
              postId: 'p2',
              emojiName: 'eyes',
              createAt: 2,
            ),
            MmReaction(
              userId: 'user-dev',
              postId: 'p2',
              emojiName: 'eyes',
              createAt: 3,
            ),
          ],
        ),
        props: const {
          'attachments': [
            {
              'title': 'PR #4182 · retry: exponential backoff',
              'title_link': 'https://example.com/pr/4182',
              'text': 'Merged  +62 −18  acme/platform',
              'footer': 'acme/platform',
              'color': '#E8A33D',
            },
          ],
        },
      ),
      MmPost(
        id: 'p3',
        channelId: eng.id,
        userId: jules.id,
        message: 'Yes — open it and pull Dev and me in. I\'ll roll back to the 08:50 build meanwhile.',
        createAt: _at(9, 47),
        replyCount: 6,
        lastReplyAt: _at(9, 54),
        participants: [jules.id, dev.id, me.id],
      ),
    ],
    incident.id: [
      MmPost(
        id: 'i1',
        channelId: incident.id,
        userId: jules.id,
        message: 'Rolling back to the 08:50 build. @devmehta watch the queue.',
        createAt: _at(9, 42),
      ),
    ],
  };

  static final threadReplies = <MmPost>[
    MmPost(
      id: 'p3',
      channelId: eng.id,
      userId: jules.id,
      message: 'Yes — open it and pull Dev and me in. I\'ll roll back to the 08:50 build meanwhile.',
      createAt: _at(9, 47),
      replyCount: 6,
    ),
    MmPost(
      id: 't1',
      channelId: eng.id,
      userId: dev.id,
      rootId: 'p3',
      message: 'Watching the queue. Down 12% since the rollback started.',
      createAt: _at(9, 49),
    ),
    MmPost(
      id: 't2',
      channelId: eng.id,
      userId: jules.id,
      rootId: 'p3',
      message: 'Rollback complete. Let\'s hold SEV2 until it\'s flat for 15 minutes.',
      createAt: _at(9, 52),
    ),
    MmPost(
      id: 't3',
      channelId: eng.id,
      userId: me.id,
      rootId: 'p3',
      message: 'I\'ll take the write-up once it\'s closed.',
      createAt: _at(9, 54),
    ),
  ];

  static int _at(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    ).millisecondsSinceEpoch;
  }

  static MmUser userById(String id) {
    return users.firstWhere((u) => u.id == id, orElse: () => me);
  }
}
