import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';
import 'thread_pane.dart';

class ThreadsInbox extends ConsumerWidget {
  const ThreadsInbox({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final threadsState = ref.watch(threadsControllerProvider);
    final threads = threadsState.inboxThreads;
    final selected = threadsState.threadRootId;
    return ColoredBox(
      color: colors.bg,
      child: Row(
        children: [
          SizedBox(
            width: ParleySpacing.threadsInbox,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: colors.hairline)),
              ),
              child: Column(
                children: [
                  _ThreadsHeader(
                    unreadOnly: threadsState.threadsUnreadOnly,
                    onFollowed: () => ref
                        .read(workspaceCoordinatorProvider)
                        .setThreadsUnreadOnly(false),
                    onUnreads: () => ref
                        .read(workspaceCoordinatorProvider)
                        .setThreadsUnreadOnly(true),
                  ),
                  Expanded(
                    child: threadsState.threadsLoading && threads.isEmpty
                        ? const MessageListSkeleton()
                        : threads.isEmpty
                        ? _EmptyList(unreadOnly: threadsState.threadsUnreadOnly)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                            itemCount: threads.length,
                            itemBuilder: (context, index) {
                              final thread = threads[index];
                              return _ThreadCard(
                                thread: thread,
                                selected: selected == thread.id,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: selected != null
                ? const ThreadPane(expand: true)
                : _EmptyReader(unreadOnly: threadsState.threadsUnreadOnly),
          ),
        ],
      ),
    );
  }
}

class _ThreadsHeader extends StatelessWidget {
  const _ThreadsHeader({
    required this.unreadOnly,
    required this.onFollowed,
    required this.onUnreads,
  });

  final bool unreadOnly;
  final VoidCallback onFollowed;
  final VoidCallback onUnreads;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: ParleySpacing.header,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _Tab(
              label: 'Followed threads',
              selected: !unreadOnly,
              onTap: onFollowed,
            ),
            const SizedBox(width: 16),
            _Tab(label: 'Unreads', selected: unreadOnly, onTap: onUnreads),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 13.5,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          height: 1,
          color: selected ? colors.text : colors.textMuted,
        ),
      ),
    );
  }
}

class _ThreadCard extends ConsumerStatefulWidget {
  const _ThreadCard({required this.thread, required this.selected});

  final MmUserThread thread;
  final bool selected;

  @override
  ConsumerState<_ThreadCard> createState() => _ThreadCardState();
}

class _ThreadCardState extends ConsumerState<_ThreadCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final thread = widget.thread;
    final author = session.users[thread.post.userId];
    MmChannel? channel;
    for (final item in session.channels) {
      if (item.id == thread.post.channelId) {
        channel = item;
        break;
      }
    }
    final preview = thread.post.message.replaceAll('\n', ' ').trim();
    final replies = thread.replyCount;
    final people = <MmUser>[
      for (final user in thread.participants)
        if (session.users[user.id] != null || user.username.isNotEmpty)
          session.users[user.id] ?? user,
    ];
    if (people.isEmpty && author != null) people.add(author);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () =>
              ref.read(workspaceCoordinatorProvider).openInboxThread(thread),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
            decoration: BoxDecoration(
              color: widget.selected
                  ? colors.washHover
                  : _hover
                  ? colors.wash
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: thread.unread ? colors.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              thread.post.authorName(author),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: colors.typography.ui,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                                color: colors.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            relativeTime(thread.bumpedAt),
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 11.5,
                              height: 1,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      MmMarkdown(
                        data: preview.isEmpty ? 'Thread' : thread.post.message,
                        compact: true,
                        selectable: false,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _ParticipantStack(users: people.take(3).toList()),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              [
                                if (channel != null)
                                  channel.isDirect
                                      ? channelLabel(
                                          channel,
                                          session.users,
                                          ref
                                              .watch(authControllerProvider)
                                              .session
                                              ?.user
                                              .id,
                                        )
                                      : channel.title,
                                '$replies ${replies == 1 ? 'reply' : 'replies'}',
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: colors.typography.ui,
                                fontSize: 11.5,
                                height: 1,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticipantStack extends StatelessWidget {
  const _ParticipantStack({required this.users});

  final List<MmUser> users;

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: 14.0 + (users.length - 1) * 10,
      height: 16,
      child: Stack(
        children: [
          for (var i = 0; i < users.length; i++)
            Positioned(
              left: i * 10.0,
              child: ProfileAvatar(user: users[i], size: 16, radius: 8),
            ),
        ],
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.unreadOnly});

  final bool unreadOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Text(
        unreadOnly ? 'No unread threads.' : 'No followed threads yet.',
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 13,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class _EmptyReader extends StatelessWidget {
  const _EmptyReader({required this.unreadOnly});

  final bool unreadOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParleyIcon(ParleyIconName.threads, size: 36, color: colors.textFaint),
          const SizedBox(height: 14),
          Text(
            unreadOnly
                ? 'Looks like you’re all caught up'
                : 'Select a thread to read it',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            unreadOnly
                ? 'You have no unread threads'
                : 'Followed conversations live here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 13,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
