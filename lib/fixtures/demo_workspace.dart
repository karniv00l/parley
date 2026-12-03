import '../models/models.dart';

/// Fictional workspace behind "Preview the client" and README screenshots.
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
    position: 'Engineering Manager',
  );

  static const jules = MmUser(
    id: 'user-jules',
    username: 'jules',
    email: 'jules@acme.example',
    firstName: 'Jules',
    lastName: 'Kaur',
    position: 'Site Reliability',
    timezone: MmUserTimezone(automatic: 'America/Los_Angeles'),
  );

  static const dev = MmUser(
    id: 'user-dev',
    username: 'devmehta',
    email: 'dev@acme.example',
    firstName: 'Dev',
    lastName: 'Mehta',
    position: 'Backend',
    timezone: MmUserTimezone(automatic: 'Asia/Kolkata'),
  );

  static const mei = MmUser(
    id: 'user-mei',
    username: 'mei',
    email: 'mei@acme.example',
    firstName: 'Mei',
    lastName: 'Tanaka',
    position: 'Platform',
    timezone: MmUserTimezone(automatic: 'Asia/Tokyo'),
  );

  static const tomas = MmUser(
    id: 'user-tomas',
    username: 'tomas',
    email: 'tomas@acme.example',
    firstName: 'Tomás',
    lastName: 'Ortega',
    position: 'Backend',
    timezone: MmUserTimezone(automatic: 'Europe/Madrid'),
  );

  static const users = [me, jules, dev, mei, tomas];

  static const statuses = {
    'user-rosa': 'online',
    'user-jules': 'online',
    'user-dev': 'away',
    'user-mei': 'dnd',
    'user-tomas': 'online',
  };

  static const eng = MmChannel(
    id: 'ch-eng',
    teamId: 'team-acme',
    type: 'O',
    name: 'eng-platform',
    displayName: 'eng-platform',
    purpose: 'Runtime, queues and the deploy pipeline.',
    header: 'Runtime, queues and the deploy pipeline.',
    lastPostAt: 1720000000000,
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
    header: 'SEV2 · checkout worker queue',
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
    purpose: 'Critique, prototypes and the design system.',
    header: 'Critique, prototypes and the design system.',
    unread: true,
    msgCount: 3,
  );

  static const deploys = MmChannel(
    id: 'ch-deploys',
    teamId: 'team-acme',
    type: 'O',
    name: 'deploys',
    displayName: 'deploys',
    purpose: 'Release train announcements.',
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
    name: 'user-jules__user-rosa',
    displayName: 'Jules Kaur',
    unread: true,
    mentionCount: 2,
  );

  static const dmMei = MmChannel(
    id: 'ch-dm-mei',
    teamId: '',
    type: 'D',
    name: 'user-mei__user-rosa',
    displayName: 'Mei Tanaka',
  );

  static const dmDev = MmChannel(
    id: 'ch-dm-dev',
    teamId: '',
    type: 'D',
    name: 'user-dev__user-rosa',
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
    dmMei,
    dmDev,
  ];

  static final channelMembers = <String, List<String>>{
    eng.id: [for (final u in users) u.id],
    incident.id: [me.id, jules.id, dev.id, tomas.id],
    design.id: [me.id, mei.id, jules.id],
    deploys.id: [for (final u in users) u.id],
    general.id: [for (final u in users) u.id],
    hiring.id: [me.id, dev.id, tomas.id],
    dmJules.id: [me.id, jules.id],
    dmMei.id: [me.id, mei.id],
    dmDev.id: [me.id, dev.id],
  };

  static final posts = <String, List<MmPost>>{
    eng.id: [
      _post(
        'e1',
        eng,
        mei,
        'Morning all ☀️ The new connection pool is behind the '
            '`pool_v2` flag on staging. Shout if anything looks off.',
        _at(9, 5),
        reactions: {
          'rocket': [jules, dev, tomas],
          'coffee': [me],
        },
      ),
      _post(
        'e2',
        eng,
        jules,
        'Queue depth on `checkout-worker` has been climbing since the 09:10 '
            'deploy. Not paging yet, but it isn\'t draining either.',
        _at(9, 42),
      ),
      _post(
        'e3',
        eng,
        dev,
        'That deploy included the retry change. My bet is the backoff being '
            'too aggressive.',
        _at(9, 44),
        reactions: {
          'eyes': [jules, me, tomas],
        },
        props: const {
          'attachments': [
            {
              'title': 'PR #4182 · retry: exponential backoff',
              'title_link': 'https://example.com/pr/4182',
              'text': 'Merged  +62 −18',
              'footer': 'acme/platform',
              'color': '#E8A33D',
            },
          ],
        },
      ),
      _post(
        'e4',
        eng,
        jules,
        'Opening an incident and pulling Dev and Tomás in. I\'ll roll back to '
            'the 08:50 build in the meantime.',
        _at(9, 47),
        replies: 5,
        lastReplyAt: _at(10, 3),
        participants: [jules, dev, tomas, me],
      ),
      _post(
        'e5',
        eng,
        tomas,
        'Found it. The refactor dropped the cap on the backoff, so every '
            'worker retried at once:\n\n'
            '```go\n'
            'func backoff(attempt int) time.Duration {\n'
            '    d := base * time.Duration(1<<attempt)\n'
            '    return min(d, maxBackoff) // was: return d\n'
            '}\n'
            '```',
        _at(10, 6),
        reactions: {
          'fire': [dev, jules],
          '100': [me],
        },
      ),
      _post(
        'e6',
        eng,
        dev,
        'Nice catch @tomas. That explains the **thundering herd** on the '
            'payment gateway too.',
        _at(10, 8),
      ),
      _post(
        'e7',
        eng,
        me,
        'Post-mortem draft is up. Action items:\n\n'
            '1. Restore the backoff cap and add jitter\n'
            '2. Alert when queue depth stays above **5k** for 5 minutes\n'
            '3. Load-test retry paths before the next release train',
        _at(10, 14),
        reactions: {
          'white_check_mark': [jules, dev, tomas, mei],
          'raised_hands': [jules],
        },
      ),
      _post(
        'e8',
        eng,
        tomas,
        'Fix and a regression test are in #4190. Queue is back to zero 🎉',
        _at(10, 21),
        reactions: {
          'tada': [me, jules, dev, mei],
          'heart': [jules],
        },
      ),
    ],
    incident.id: [
      _post(
        'i1',
        incident,
        jules,
        '**SEV2 opened.** `checkout-worker` queue depth 14k and rising. '
            'Customer impact: delayed order confirmations.',
        _at(9, 48),
      ),
      _post(
        'i2',
        incident,
        jules,
        'Rolling back to the 08:50 build. @devmehta can you watch the queue?',
        _at(9, 50),
      ),
      _post(
        'i3',
        incident,
        dev,
        'On it. Down 12% since the rollback started.',
        _at(9, 53),
        reactions: {
          '+1': [jules],
        },
      ),
      _post(
        'i4',
        incident,
        jules,
        'Flat for 15 minutes. Downgrading to SEV3, @rosa you have the '
            'write-up.',
        _at(10, 12),
      ),
    ],
    design.id: [
      _post(
        'd1',
        design,
        mei,
        'Pushed the new empty states to the prototype. Thoughts on the '
            'illustration weight before I hand off?',
        _at(8, 30),
      ),
      _post(
        'd2',
        design,
        jules,
        'Love the calmer palette. The search empty state could use a hint '
            'about `from:` and `in:` filters.',
        _at(8, 41),
        reactions: {
          '+1': [mei, me],
        },
      ),
      _post(
        'd3',
        design,
        me,
        'Agree with Jules. Ship it after that tweak 🚢',
        _at(8, 52),
      ),
    ],
    dmJules.id: [
      _post(
        'j1',
        dmJules,
        jules,
        'Thanks for jumping on the incident so fast this morning.',
        _at(10, 25),
      ),
      _post(
        'j2',
        dmJules,
        me,
        'Of course! Tomás did the real detective work.',
        _at(10, 27),
      ),
      _post(
        'j3',
        dmJules,
        jules,
        'Coffee at 2 to plan the load tests? ☕',
        _at(10, 28),
      ),
    ],
  };

  static final threadReplies = <String, List<MmPost>>{
    'e4': [
      _reply(
        't1',
        'e4',
        dev,
        'Watching the queue. Down 12% since the '
            'rollback started.',
        _at(9, 49),
      ),
      _reply(
        't2',
        'e4',
        tomas,
        'Diffing the retry change now. The '
            'backoff refactor touched the cap.',
        _at(9, 51),
      ),
      _reply(
        't3',
        'e4',
        jules,
        'Rollback complete. Let\'s hold SEV2 '
            'until it\'s flat for 15 minutes.',
        _at(9, 55),
      ),
      _reply(
        't4',
        'e4',
        me,
        'I\'ll take the write-up once it\'s '
            'closed. Thanks all 🙏',
        _at(9, 58),
      ),
      _reply(
        't5',
        'e4',
        tomas,
        'Root cause found, details in channel.',
        _at(10, 3),
      ),
    ],
  };

  static MmPost _post(
    String id,
    MmChannel channel,
    MmUser author,
    String message,
    int createAt, {
    Map<String, List<MmUser>> reactions = const {},
    Map<String, dynamic> props = const {},
    int replies = 0,
    int lastReplyAt = 0,
    List<MmUser> participants = const [],
  }) {
    var order = 0;
    return MmPost(
      id: id,
      channelId: channel.id,
      userId: author.id,
      message: message,
      createAt: createAt,
      props: props,
      replyCount: replies,
      lastReplyAt: lastReplyAt,
      participants: [for (final u in participants) u.id],
      isFollowing: participants.contains(me),
      metadata: MmPostMetadata(
        reactions: [
          for (final MapEntry(key: emoji, value: who) in reactions.entries)
            for (final user in who)
              MmReaction(
                userId: user.id,
                postId: id,
                emojiName: emoji,
                createAt: ++order,
              ),
        ],
      ),
    );
  }

  static MmPost _reply(
    String id,
    String rootId,
    MmUser author,
    String message,
    int createAt,
  ) {
    return MmPost(
      id: id,
      channelId: eng.id,
      userId: author.id,
      rootId: rootId,
      message: message,
      createAt: createAt,
    );
  }

  /// The script reads as a 10:30 morning; times shift so 10:30 is now and
  /// every message is in the recent past whenever the demo opens.
  static int _at(int hour, int minute) {
    final minutesBefore = (10 * 60 + 30) - (hour * 60 + minute);
    return DateTime.now()
        .subtract(Duration(minutes: minutesBefore))
        .millisecondsSinceEpoch;
  }

  static MmPost? postById(String id) {
    for (final list in posts.values) {
      for (final post in list) {
        if (post.id == id) return post;
      }
    }
    return null;
  }

  static MmChannel channelById(String id) {
    return channels.firstWhere((c) => c.id == id, orElse: () => eng);
  }

  static MmUser userById(String id) {
    return users.firstWhere((u) => u.id == id, orElse: () => me);
  }
}
