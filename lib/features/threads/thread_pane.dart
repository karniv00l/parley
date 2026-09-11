import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_row.dart';
import '../../state/providers.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';

class ThreadPane extends ConsumerWidget {
  const ThreadPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final posts = workspace.threadPosts;
    final root = posts.isEmpty ? null : posts.first;
    final channel = workspace.selectedChannel;
    final replies = root?.replyCount ?? (posts.isEmpty ? 0 : posts.length - 1);
    final following =
        workspace.threadRootId != null &&
        workspace.isFollowing(workspace.threadRootId!);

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
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (channel != null && !channel.isDm)
                              ChannelGlyph(channel: channel, size: 12),
                            if (channel != null && !channel.isDm)
                              const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${channel == null ? '' : channelLabel(channel, workspace.users, ref.watch(authControllerProvider).session?.user.id)} · $replies ${replies == 1 ? 'reply' : 'replies'}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: colors.typography.ui,
                                  fontSize: 11,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ],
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
                    icon: ParleyIconName.close,
                    tooltip: 'Close thread',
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    children: [
                      MessageRow(post: root!, compact: true),
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        height: 1,
                        color: colors.hairline,
                      ),
                      for (var i = 1; i < posts.length; i++)
                        MessageRow(
                          post: posts[i],
                          compact: true,
                          grouped: isContinuation(posts[i], posts[i - 1]),
                          sameAuthor: isSamePoster(posts[i], posts[i - 1]),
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
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: PressScale(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.following
                  ? colors.accentMuted
                  : _hover
                  ? colors.input
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: widget.following
                  ? Border.all(color: colors.accent.withValues(alpha: 0.28))
                  : null,
            ),
            child: Text(
              widget.following ? 'Following' : 'Follow',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: widget.following ? colors.accent : colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
