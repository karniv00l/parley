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

/// Which incoming posts deserve a desktop banner, following the user's
/// Mattermost notification settings (`desktop`, `desktop_threads`).
List<NotifyCandidate> postsToNotify({
  required Iterable<MmPost> incoming,
  required ParleySession session,
  required Map<String, MmChannel> channels,
  required Map<String, MmUser> users,
  required String? selectedChannelId,
  required bool focused,
  required int nowMs,
  Set<String> followedThreadIds = const {},
}) {
  if (incoming.isEmpty) return const [];
  final props = session.user.notifyProps;
  final desktopPref = '${props['desktop'] ?? 'mention'}'.toLowerCase();
  if (desktopPref == 'none') return const [];
  final threadReplies = '${props['desktop_threads'] ?? 'all'}' == 'all';

  final out = <NotifyCandidate>[];
  for (final post in incoming) {
    if (post.userId == session.user.id || post.isSystem) continue;
    if (nowMs - post.createAt > 45 * 1000) continue;
    if (focused && post.channelId == selectedChannelId) continue;
    final channel = channels[post.channelId];
    final mention = post.mentionsUser(session.user);
    final isDm = channel?.isDirect == true;
    if (channel?.muted == true && !mention) continue;
    if (!post.isRoot) {
      // Thread replies: mentions always; otherwise only followed threads,
      // and only when the user wants thread-reply notifications.
      final followed = followedThreadIds.contains(post.rootId);
      if (!mention && !(followed && threadReplies)) continue;
    } else if (desktopPref != 'all' && !mention && !isDm) {
      continue;
    }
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
