import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
import '../../widgets/avatar.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/emoji.dart';
import '../../widgets/dialog.dart';
import '../../widgets/emoji_picker.dart';
import '../../widgets/hover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';
import 'message_timeline.dart';

class MessageRow extends ConsumerWidget {
  const MessageRow({
    super.key,
    required this.post,
    this.compact = false,
    this.grouped = false,
    this.sameAuthor = false,
    this.highlight,
  });

  final MmPost post;
  final bool compact;
  final bool grouped;
  final bool sameAuthor;
  final String? highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final users = ref.watch(sessionControllerProvider.select((s) => s.users));
    final statuses = ref.watch(
      sessionControllerProvider.select((s) => s.statuses),
    );
    final channels = ref.watch(
      sessionControllerProvider.select((s) => s.channels),
    );
    final findQuery = ref.watch(
      chromeControllerProvider.select((s) => s.findQuery),
    );
    final session = ref.watch(authControllerProvider).session;
    final user = users[post.userId];
    final groups = ReactionGroup.group(post.reactions);
    final imageUrl = session == null || session.demo || user == null
        ? null
        : session.avatarUrl(user.id, lastPictureUpdate: user.lastPictureUpdate);

    if (post.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          systemMessageText(post, users),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 12.5,
            color: colors.textMuted,
          ),
        ),
      );
    }

    final author =
        user ?? MmUser(id: post.userId, username: 'someone', email: '');
    final bot = post.showsBotBadge(user);
    final name = post.authorName(user);

    final avatarSize = compact ? 26.0 : 36.0;
    return _HoverPost(
      post: post,
      compact: compact,
      tight: grouped || sameAuthor,
      child: Padding(
        padding: EdgeInsets.only(
          top: grouped
              ? 1
              : sameAuthor
              ? 3
              : (compact ? 0 : 16),
          bottom: grouped
              ? 1
              : sameAuthor
              ? 0
              : 0,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (grouped)
              _GroupedGutter(time: post.createdAt, width: avatarSize)
            else if (post.fromWebhook)
              IntegrationAvatar(
                size: avatarSize,
                radius: compact ? 9 : 11,
                iconUrl: post.overrideIconUrl.isEmpty
                    ? null
                    : post.overrideIconUrl,
              )
            else
              ProfileAvatar(
                user: author,
                size: avatarSize,
                radius: compact ? 9 : 11,
                imageUrl: imageUrl,
                status: bot ? null : statuses[author.id] ?? 'offline',
                presenceBorder: colors.bg,
              ),
            SizedBox(width: compact ? 10 : 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!grouped && post.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          ParleyIcon(
                            ParleyIconName.pin,
                            size: 12,
                            color: colors.textMuted,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Pinned',
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              height: 1,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!grouped)
                    Row(
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: compact ? 13.5 : 13.5,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                            height: 1,
                          ),
                        ),
                        if (bot) ...[
                          const SizedBox(width: 6),
                          _BotBadge(compact: compact),
                        ],
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('HH:mm').format(post.createdAt),
                          style: TextStyle(
                            fontFamily: colors.typography.mono,
                            fontSize: 11,
                            color: colors.textMuted,
                            height: 1,
                          ),
                        ),
                        if (post.isUrgent) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.fromLTRB(5, 3, 5, 3),
                            decoration: BoxDecoration(
                              color: colors.alert.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'URGENT',
                              style: TextStyle(
                                fontFamily: colors.typography.ui,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.67,
                                height: 1,
                                color: colors.alert,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  if (!grouped && post.message.trim().isNotEmpty)
                    const SizedBox(height: 5),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.message.trim().isNotEmpty)
                        _MessageBody(
                          post: post,
                          child: MmMarkdown(
                            data: post.message,
                            compact: compact,
                            onSurface: !compact,
                            highlight:
                                highlight ??
                                (findQuery.trim().isEmpty ? null : findQuery),
                            resolveImageUrl: (src) {
                              if (src.startsWith('http')) return src;
                              final base = session?.normalizedUrl ?? '';
                              if (src.startsWith('/')) return '$base$src';
                              return src;
                            },
                            onMention: (name) {
                              final match = users.values.where(
                                (u) => u.username == name,
                              );
                              if (match.isNotEmpty) {
                                showUserProfile(
                                  context: context,
                                  ref: ref,
                                  user: match.first,
                                );
                              }
                            },
                            onChannel: (name) {
                              final match = channels.where(
                                (c) => c.name == name,
                              );
                              if (match.isNotEmpty) {
                                ref
                                    .read(workspaceCoordinatorProvider)
                                    .openChannel(match.first.id);
                              } else {
                                ref
                                    .read(workspaceCoordinatorProvider)
                                    .searchHashtag(name);
                              }
                            },
                            onLink: (href) => ref
                                .read(workspaceCoordinatorProvider)
                                .openPermalink(href),
                          ),
                        ),
                      for (final attachment in post.attachments)
                        AttachmentCard(attachment: attachment),
                      _PostFiles(
                        post: post,
                        padTop: post.message.trim().isNotEmpty,
                      ),
                      for (final embed in post.embeds)
                        if (embed.imageUrl.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(
                              top: post.message.trim().isNotEmpty ? 10 : 0,
                            ),
                            child: AuthImage(
                              url: embed.imageUrl.startsWith('/')
                                  ? '${session?.normalizedUrl ?? ''}${embed.imageUrl}'
                                  : embed.imageUrl,
                            ),
                          ),
                      for (final match in RegExp(
                        r'/pl/([a-z0-9]+)',
                      ).allMatches(post.message))
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ActionChip(
                            label: const Text('Open permalink'),
                            onPressed: () => ref
                                .read(workspaceCoordinatorProvider)
                                .openPermalink(match.group(0)!),
                          ),
                        ),
                    ],
                  ),
                  if (post.isFailed) _FailedSend(post: post),
                  if (groups.isNotEmpty && !post.isFailed)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        spacing: 6,
                        children: [
                          for (final group in groups)
                            _ReactionPill(
                              group: group,
                              mine:
                                  session != null &&
                                  group.reactedBy(session.user.id),
                              onTap: () => ref
                                  .read(workspaceCoordinatorProvider)
                                  .toggleReaction(post, group.emojiName),
                            ),
                          _AddReaction(post: post),
                        ],
                      ),
                    ),
                  if (post.hasThread && !compact && !post.isFailed)
                    _ThreadFoot(post: post),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBody extends StatelessWidget {
  const _MessageBody({required this.post, required this.child});

  final MmPost post;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        child,
        if (post.isEdited)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ParleyIcon(
                  ParleyIconName.drafts,
                  size: 11,
                  color: colors.textMuted,
                ),
                const SizedBox(width: 3),
                Text(
                  'Edited',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    height: 1,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BotBadge extends StatelessWidget {
  const _BotBadge({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: colors.input,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        'BOT',
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: compact ? 8.5 : 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: colors.textMuted,
          height: 1.2,
        ),
      ),
    );
  }
}

class _HoverPost extends ConsumerStatefulWidget {
  const _HoverPost({
    required this.post,
    required this.child,
    this.compact = false,
    this.tight = false,
  });

  final MmPost post;
  final Widget child;
  final bool compact;
  final bool tight;

  @override
  ConsumerState<_HoverPost> createState() => _HoverPostState();
}

class _HoverPostState extends ConsumerState<_HoverPost> {
  bool _hover = false;

  bool get _canOpenThread {
    if (widget.compact || widget.post.isFailed) return false;
    final me = ref.read(authControllerProvider).session?.user.id;
    return me == null || widget.post.userId != me;
  }

  void _openThread() {
    if (!_canOpenThread) return;
    ref
        .read(workspaceCoordinatorProvider)
        .openThread(widget.post.isRoot ? widget.post.id : widget.post.rootId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _canOpenThread ? _openThread : null,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            8,
            widget.tight ? 1 : 4,
            8,
            widget.tight ? 1 : 4,
          ),
          decoration: BoxDecoration(
            color: _hover
                ? colors.text.withValues(alpha: colors.id.isDark ? 0.045 : 0.04)
                : Colors.transparent,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              widget.child,
              if (!widget.post.isFailed && _hover)
                Positioned(
                  top: widget.compact ? 0 : 2,
                  right: 0,
                  child: _MessageActions(post: widget.post),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageActions extends ConsumerWidget {
  const _MessageActions({required this.post});

  final MmPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final flagged = ref.watch(
      chromeControllerProvider.select((s) => s.isFlagged(post.id)),
    );
    final me = ref.watch(authControllerProvider).session?.user.id;
    return Material(
      color: colors.bgRaised,
      elevation: 0,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colors.bgRaised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.hairline),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.45),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _QuickEmoji(label: '👍', name: '+1', post: post),
            _QuickEmoji(label: '✅', name: 'white_check_mark', post: post),
            HoverIcon(
              icon: ParleyIconName.react,
              tooltip: 'Add reaction',
              size: 28,
              onTap: () async {
                final custom = [
                  for (final emoji
                      in ref.read(chromeControllerProvider).customEmoji)
                    EmojiChoice(name: emoji.name, glyph: ':${emoji.name}:'),
                ];
                final choice = await showEmojiPicker(
                  context: context,
                  custom: custom,
                );
                if (choice != null) {
                  await ref
                      .read(workspaceCoordinatorProvider)
                      .toggleReaction(post, choice.name);
                }
              },
            ),
            Container(
              width: 1,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: colors.hairline,
            ),
            HoverIcon(
              icon: ParleyIconName.reply,
              tooltip: 'Reply in thread',
              size: 28,
              onTap: () => ref
                  .read(workspaceCoordinatorProvider)
                  .openThread(post.isRoot ? post.id : post.rootId),
            ),
            if (_canEdit(me, post))
              HoverIcon(
                icon: ParleyIconName.edit,
                tooltip: 'Edit',
                size: 28,
                onTap: () =>
                    ref.read(workspaceCoordinatorProvider).startEdit(post.id),
              ),
            HoverIcon(
              icon: flagged
                  ? ParleyIconName.bookmarkFilled
                  : ParleyIconName.bookmark,
              tooltip: flagged ? 'Remove saved' : 'Save',
              size: 28,
              active: flagged,
              onTap: () =>
                  ref.read(workspaceCoordinatorProvider).toggleFlag(post.id),
            ),
            HoverIcon(
              icon: ParleyIconName.more,
              tooltip: 'More',
              size: 28,
              onTap: () => _more(context, ref, post),
            ),
          ],
        ),
      ),
    );
  }

  bool _canEdit(String? me, MmPost post) {
    return me != null &&
        post.userId == me &&
        !post.isSystem &&
        !post.isFailed &&
        !post.isDeleted;
  }

  Future<void> _more(BuildContext context, WidgetRef ref, MmPost post) async {
    final box = context.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        origin.dx,
        origin.dy + box.size.height,
        overlay.size.width - origin.dx - box.size.width,
        overlay.size.height - origin.dy,
      ),
      items: [
        const PopupMenuItem(value: 'copy', child: Text('Copy text')),
        const PopupMenuItem(value: 'link', child: Text('Copy link')),
        const PopupMenuItem(value: 'unread', child: Text('Mark as unread')),
        const PopupMenuItem(value: 'pin', child: Text('Pin / unpin')),
        const PopupMenuItem(value: 'forward', child: Text('Forward')),
        const PopupMenuItem(value: 'remind', child: Text('Remind me')),
        if (_canEdit(ref.read(authControllerProvider).session?.user.id, post))
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
        if (_canEdit(ref.read(authControllerProvider).session?.user.id, post))
          const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
    final workspace = ref.read(workspaceCoordinatorProvider);
    if (choice == 'copy' && post.message.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: post.message));
    }
    if (choice == 'link') {
      await Clipboard.setData(
        ClipboardData(text: workspace.permalinkFor(post)),
      );
    }
    if (choice == 'unread') await workspace.markPostUnread(post);
    if (choice == 'pin') await workspace.togglePin(post);
    if (choice == 'edit') workspace.startEdit(post.id);
    if (choice == 'delete') await workspace.deleteMessage(post);
    if (choice == 'remind' && context.mounted) {
      await workspace.remindAt(
        post,
        DateTime.now().add(const Duration(hours: 1)),
      );
    }
    if (choice == 'forward' && context.mounted) {
      final channel = await showParleyDialog<MmChannel>(
        context: context,
        title: 'Forward to',
        subtitle: 'Pick a public channel.',
        height: 420,
        child: const _ForwardList(),
        actions: [
          ParleyGhostButton(
            label: 'Cancel',
            onTap: () => Navigator.pop(context),
          ),
        ],
      );
      if (channel != null) {
        await workspace.forwardPost(post, channel.id, '');
      }
    }
  }
}

class _ForwardList extends ConsumerWidget {
  const _ForwardList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channels = ref.watch(sessionControllerProvider).publicChannels;
    if (channels.isEmpty) {
      return Text(
        'No public channels.',
        style: TextStyle(
          fontFamily: context.colors.typography.ui,
          color: context.colors.textMuted,
        ),
      );
    }
    return ListView(
      children: [
        for (final channel in channels.take(20))
          ParleyChoiceRow(
            label: '#${channel.name}',
            onTap: () => Navigator.of(context).pop(channel),
          ),
      ],
    );
  }
}

class _QuickEmoji extends ConsumerStatefulWidget {
  const _QuickEmoji({
    required this.label,
    required this.name,
    required this.post,
  });

  final String label;
  final String name;
  final MmPost post;

  @override
  ConsumerState<_QuickEmoji> createState() => _QuickEmojiState();
}

class _QuickEmojiState extends ConsumerState<_QuickEmoji> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => ref
            .read(workspaceCoordinatorProvider)
            .toggleReaction(widget.post, widget.name),
        child: AnimatedScale(
          scale: _hover ? 1.2 : 1,
          duration: const Duration(milliseconds: 130),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Center(
              child: Text(
                widget.label,
                style: const TextStyle(fontSize: 14, height: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThreadFoot extends ConsumerWidget {
  const _ThreadFoot({required this.post});

  final MmPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final channelPosts = ref.watch(
      timelineControllerProvider.select(
        (s) => s.posts[post.channelId] ?? const <MmPost>[],
      ),
    );
    final users = ref.watch(sessionControllerProvider.select((s) => s.users));
    final people = [
      for (final id in threadParticipantIds(post, channelPosts))
        if (users[id] != null) users[id]!,
    ].take(3).toList();
    final last = post.lastReplyAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(post.lastReplyAt)
        : null;
    final following = ref.watch(
      threadsControllerProvider.select((s) => s.isFollowing(post.id)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () =>
              ref.read(workspaceCoordinatorProvider).openThread(post.id),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (people.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: HoverSpreadStack(
                    childSize: 19,
                    restStep: 14,
                    hoverStep: 23,
                    children: [
                      for (final user in people)
                        ProfileAvatar(user: user, size: 19, radius: 10),
                    ],
                  ),
                ),
              Text(
                '${post.replyCount} ${post.replyCount == 1 ? 'reply' : 'replies'}',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12,
                  height: 1,
                  color: colors.accent,
                ),
              ),
              if (last != null) ...[
                const SizedBox(width: 8),
                Text(
                  'Last reply ${relativeTime(last)}',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12,
                    height: 1,
                    color: colors.textMuted,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => ref
                    .read(workspaceCoordinatorProvider)
                    .toggleFollowing(post.id),
                child: Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: following ? colors.accentMuted : colors.wash,
                    borderRadius: BorderRadius.circular(7),
                    border: following
                        ? Border.all(
                            color: colors.accent.withValues(alpha: 0.3),
                          )
                        : null,
                  ),
                  child: Text(
                    following ? 'Following' : 'Follow',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1,
                      color: following ? colors.accent : colors.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FailedSend extends ConsumerWidget {
  const _FailedSend({required this.post});

  final MmPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 14, color: colors.alert),
          const SizedBox(width: 6),
          Text(
            'Not delivered',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12,
              color: colors.alert,
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: () =>
                ref.read(workspaceCoordinatorProvider).retryMessage(post),
            child: Text(
              'Retry',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.alert,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupedGutter extends StatefulWidget {
  const _GroupedGutter({required this.time, required this.width});

  final DateTime time;
  final double width;

  @override
  State<_GroupedGutter> createState() => _GroupedGutterState();
}

class _GroupedGutterState extends State<_GroupedGutter> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        width: widget.width,
        child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: AnimatedOpacity(
            opacity: _hover ? 1 : 0,
            duration: const Duration(milliseconds: 80),
            child: Transform.translate(
              offset: const Offset(-8, 0),
              child: Text(
                DateFormat('HH:mm').format(widget.time),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: 10,
                  color: colors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactionPill extends ConsumerStatefulWidget {
  const _ReactionPill({
    required this.group,
    required this.mine,
    required this.onTap,
  });

  final ReactionGroup group;
  final bool mine;
  final VoidCallback onTap;

  @override
  ConsumerState<_ReactionPill> createState() => _ReactionPillState();
}

class _ReactionPillState extends ConsumerState<_ReactionPill> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final users = ref.watch(sessionControllerProvider.select((s) => s.users));
    final me = ref.watch(authControllerProvider).session?.user.id;
    final names = [
      for (final id in widget.group.userIds)
        if (id == me) 'You' else (users[id]?.displayName ?? 'Someone'),
    ];
    final glyph = emojiGlyph(widget.group.emojiName);
    final tooltip = names.isEmpty
        ? glyph
        : names.length == 1
        ? '${names.first} reacted with $glyph'
        : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last} reacted with $glyph';
    final fill = widget.mine
        ? (_hover ? colors.accent.withValues(alpha: 0.24) : colors.accentMuted)
        : (_hover ? colors.washHover : colors.wash);
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(8),
              boxShadow: widget.mine
                  ? [
                      BoxShadow(
                        color: colors.accent.withValues(
                          alpha: _hover ? 0.45 : 0.3,
                        ),
                      ),
                    ]
                  : null,
              border: widget.mine
                  ? null
                  : Border.all(
                      color: _hover ? colors.border : Colors.transparent,
                    ),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    glyph,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1,
                      leadingDistribution: TextLeadingDistribution.even,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${widget.group.count}',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11.5,
                      height: 1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      leadingDistribution: TextLeadingDistribution.even,
                      fontWeight: FontWeight.w500,
                      color: widget.mine ? colors.accent : colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddReaction extends ConsumerStatefulWidget {
  const _AddReaction({required this.post});

  final MmPost post;

  @override
  ConsumerState<_AddReaction> createState() => _AddReactionState();
}

class _AddReactionState extends ConsumerState<_AddReaction> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: 'Add reaction',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () async {
            final custom = [
              for (final emoji
                  in ref.read(chromeControllerProvider).customEmoji)
                EmojiChoice(name: emoji.name, glyph: ':${emoji.name}:'),
            ];
            final choice = await showEmojiPicker(
              context: context,
              custom: custom,
            );
            if (choice != null) {
              await ref
                  .read(workspaceCoordinatorProvider)
                  .toggleReaction(widget.post, choice.name);
            }
          },
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: _hover ? colors.washHover : colors.wash,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: ParleyIcon(
              ParleyIconName.react,
              size: 14,
              color: _hover ? colors.text : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PostFiles extends ConsumerWidget {
  const _PostFiles({required this.post, this.padTop = true});

  final MmPost post;
  final bool padTop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final files = post.files;
    if (files.isEmpty && post.fileIds.isEmpty) return const SizedBox.shrink();
    if (files.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: padTop ? 10 : 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final _ in post.fileIds)
              const ParleyBone(width: 220, height: 140, radius: 12),
          ],
        ),
      );
    }
    final images = files.where((f) => f.isImage).toList();
    final others = files.where((f) => !f.isImage).toList();
    return Padding(
      padding: EdgeInsets.only(top: padTop ? 10 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final file in images)
                  GestureDetector(
                    onTap: () => ref
                        .read(workspaceCoordinatorProvider)
                        .setLightbox(file),
                    child: AuthImage(
                      url: _imageUrl(session, file),
                      width: images.length == 1 ? 420 : 210,
                      height: images.length == 1 ? 280 : 160,
                    ),
                  ),
              ],
            ),
          if (others.isNotEmpty) ...[
            if (images.isNotEmpty) const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final file in others) _FileChip(file: file)],
            ),
          ],
        ],
      ),
    );
  }

  String _imageUrl(ParleySession? session, MmFileInfo file) {
    if (session == null) return '';
    return session.fileUrl(file.id);
  }
}

class _FileChip extends ConsumerWidget {
  const _FileChip({required this.file});

  final MmFileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return InkWell(
      onTap: () async {
        final bytes = await ref
            .read(workspaceCoordinatorProvider)
            .downloadFile(file.id);
        if (bytes == null || !context.mounted) return;
        final saved = await FilePicker.saveFile(
          fileName: file.name,
          bytes: Uint8List.fromList(bytes),
        );
        if (saved == null) return;
        ref
            .read(workspaceCoordinatorProvider)
            .recordDownload(
              DownloadItem(
                id: file.id,
                name: file.name,
                size: file.size,
                image: file.isImage,
              ),
            );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Saved ${file.name}')));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.attach_file, size: 14, color: colors.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                file.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12,
                  color: colors.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              file.prettySize,
              style: TextStyle(
                fontFamily: colors.typography.mono,
                fontSize: 10.5,
                color: colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
