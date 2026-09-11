import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_row.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';

class ThreadPane extends ConsumerWidget {
  const ThreadPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final posts = [...workspace.threadPosts]
      ..sort((a, b) => a.createAt.compareTo(b.createAt));
    final root = posts.cast<MmPost?>().firstWhere(
      (post) => post!.id == workspace.threadRootId,
      orElse: () => posts.isEmpty ? null : posts.first,
    );
    final replies = [
      for (final post in posts)
        if (post.id != root?.id) post,
    ];
    final channel = workspace.selectedChannel;
    final replyCount =
        root?.replyCount ?? (posts.isEmpty ? 0 : posts.length - 1);
    final following =
        workspace.threadRootId != null &&
        workspace.isFollowing(workspace.threadRootId!);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final subtitle = channel == null
        ? '$replyCount ${replyCount == 1 ? 'reply' : 'replies'}'
        : '${channel.isDirect ? channelLabel(channel, workspace.users, me) : '#${channel.name}'} · $replyCount ${replyCount == 1 ? 'reply' : 'replies'}';

    return Container(
      width: ParleySpacing.thread,
      decoration: BoxDecoration(
        color: colors.sidebar,
        border: Border(left: BorderSide(color: colors.hairline)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: ParleySpacing.header,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thread',
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 13.5,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 11,
                            height: 1,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (workspace.threadRootId != null)
                    _FollowingChip(
                      following: following,
                      onTap: () => ref
                          .read(workspaceControllerProvider.notifier)
                          .toggleFollowing(workspace.threadRootId!),
                    ),
                  HoverIcon(
                    icon: ParleyIconName.expand,
                    tooltip: 'Focus in channel',
                    size: 26,
                    onTap: () {},
                  ),
                  HoverIcon(
                    icon: ParleyIconName.close,
                    tooltip: 'Close thread',
                    size: 26,
                    immediate: true,
                    onTap: () => ref
                        .read(workspaceControllerProvider.notifier)
                        .closeThread(),
                  ),
                ],
              ),
            ),
          ),
          Container(height: 1, color: colors.hairline),
          Expanded(
            child: posts.isEmpty
                ? const ThreadSkeleton()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    children: [
                      MessageRow(post: root!, compact: true),
                      Container(
                        margin: const EdgeInsets.only(top: 13, bottom: 14),
                        height: 1,
                        color: colors.hairline,
                      ),
                      for (var i = 0; i < replies.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: MessageRow(
                            post: replies[i],
                            compact: true,
                            grouped: isContinuation(
                              replies[i],
                              i == 0 ? root : replies[i - 1],
                            ),
                            sameAuthor: isSamePoster(
                              replies[i],
                              i == 0 ? root : replies[i - 1],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          Composer(
            key: ValueKey('thread-${workspace.threadRootId}'),
            rootId: workspace.threadRootId,
            placeholder: 'Reply in thread…',
          ),
        ],
      ),
    );
  }
}

class _FollowingChip extends StatefulWidget {
  const _FollowingChip({required this.following, required this.onTap});

  final bool following;
  final VoidCallback onTap;

  @override
  State<_FollowingChip> createState() => _FollowingChipState();
}

class _FollowingChipState extends State<_FollowingChip> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: PressScale(
        onTap: widget.onTap,
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.following ? colors.accentMuted : colors.wash,
            borderRadius: BorderRadius.circular(8),
            boxShadow: widget.following
                ? [BoxShadow(color: colors.accent.withValues(alpha: 0.3))]
                : null,
          ),
          child: Text(
            widget.following ? 'Following' : 'Follow',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1,
              color: widget.following ? colors.accent : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
