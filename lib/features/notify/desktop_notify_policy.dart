import '../../models/models.dart';

class NotifyCandidate {
  const NotifyCandidate({
    required this.post,
    required this.author,
    required this.channel,
    required this.mention,
  });

  final MmPost post;
  final MmUser author;
  final MmChannel channel;
  final bool mention;
}

List<NotifyCandidate> postsToNotify({
  required Iterable<MmPost> incoming,
  required ParleySession session,
  required Map<String, MmChannel> channels,
  required Map<String, MmUser> users,
  required String? selectedChannelId,
  required bool focused,
  required bool desktopNotify,
  required int nowMs,
}) {
  if (!desktopNotify || incoming.isEmpty) return const [];
  final desktopPref = '${session.user.notifyProps['desktop'] ?? 'mention'}'
      .toLowerCase();
  if (desktopPref == 'none') return const [];

  final out = <NotifyCandidate>[];
  for (final post in incoming) {
    if (post.userId == session.user.id || post.isSystem) continue;
    if (nowMs - post.createAt > 45 * 1000) continue;
    if (focused && post.channelId == selectedChannelId) continue;
    final channel = channels[post.channelId];
    final mention = post.mentionsUser(session.user);
    final isDm = channel?.isDirect == true;
    if (channel?.muted == true && !mention) continue;
    if (desktopPref != 'all' && !mention && !isDm) continue;
    out.add(
      NotifyCandidate(
        post: post,
        author:
            users[post.userId] ??
            MmUser(id: post.userId, username: 'someone', email: ''),
        channel:
            channel ??
            MmChannel(
              id: post.channelId,
              teamId: '',
              type: 'O',
              name: 'channel',
              displayName: 'channel',
            ),
        mention: mention,
      ),
    );
  }
  return out;
}
