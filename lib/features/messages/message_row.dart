import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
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
import '../../widgets/popover.dart';
import '../../widgets/skeleton.dart';
import 'link_preview.dart';
import 'message_timeline.dart';

class MessageRow extends ConsumerWidget {
  const MessageRow({
    super.key,
    required this.post,
    this.compact = false,
    this.grouped = false,
    this.sameAuthor = false,
    this.highlight,
    this.inset = 8,
  });

  final MmPost post;
  final bool compact;
  final bool grouped;
  final bool sameAuthor;
  final String? highlight;

  /// Horizontal padding inside the hover highlight. The channel timeline runs
  /// rows edge to edge and insets here, so hover spans the full width.
  final double inset;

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
    final prefs = ref.watch(chromeControllerProvider.select((s) => s.prefs));
    final clock24 = prefs.clock24;
    final saved = ref.watch(
      chromeControllerProvider.select((s) => s.isFlagged(post.id)),
    );
    final editing = ref.watch(
      composerControllerProvider.select((s) => s.editingPostId == post.id),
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
    // The gap between authors sits outside the hover highlight, and the
    // highlight pads evenly above and below, like Mattermost.
    final gap = grouped || sameAuthor ? 0.0 : (compact ? 2.0 : 8.0);
    final vertical = grouped
        ? 2.0
        : sameAuthor
        ? 3.0
        : (compact ? 4.0 : 8.0);
    // A bare jumbo-emoji line has no text descent below it, so the usual
    // bottom padding reads as a gap; Mattermost keeps it tight.
    final emojiOnly =
        prefs.formatting &&
        post.reactions.isEmpty &&
        post.fileIds.isEmpty &&
        post.embeds.isEmpty &&
        post.attachments.isEmpty &&
        MmMarkdown.isJumbo(post.message, emoticons: prefs.renderEmoticons);
    final bottom = emojiOnly ? vertical / 2 : vertical;
    return _HoverPost(
      post: post,
      compact: compact,
      highlighted: saved || editing,
      gap: gap,
      padding: EdgeInsets.fromLTRB(inset, vertical, inset, bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (grouped)
            _GroupedGutter(
              time: post.createdAt,
              width: avatarSize,
              clock24: clock24,
            )
          else if (post.fromWebhook && !post.useUserIcon)
            IntegrationAvatar(
              size: avatarSize,
              radius: compact ? 9 : 11,
              iconUrl: _absoluteUrl(
                session,
                post.overrideIconUrl.isEmpty
                    ? '/static/images/webhook_icon.jpg'
                    : post.overrideIconUrl,
              ),
            )
          else
            ProfileAvatar(
              user: author,
              size: avatarSize,
              radius: compact ? 9 : 11,
              imageUrl: imageUrl,
              status: bot || !prefs.showAvailability
                  ? null
                  : statuses[author.id] ?? 'offline',
              presenceBorder: colors.bg,
            ),
          SizedBox(width: compact ? 10 : 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.isPinned || saved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        if (post.isPinned)
                          _PostFlag(
                            icon: ParleyIconName.pin,
                            label: 'Pinned',
                            color: colors.textMuted,
                          ),
                        if (post.isPinned && saved) const SizedBox(width: 12),
                        if (saved)
                          _PostFlag(
                            icon: ParleyIconName.bookmarkFilled,
                            label: 'Saved',
                            color: colors.accent,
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
                      Tooltip(
                        message: fullTimestamp(
                          post.createdAt,
                          clock24: clock24,
                        ),
                        waitDuration: const Duration(milliseconds: 400),
                        child: Text(
                          clockTime(post.createdAt, clock24: clock24),
                          style: TextStyle(
                            fontFamily: colors.typography.mono,
                            fontSize: 11,
                            color: colors.textMuted,
                            height: 1,
                          ),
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
                if (post.isDeleted)
                  Text(
                    '(message deleted)',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: compact ? 12.5 : 14,
                      height: 1.55,
                      fontStyle: FontStyle.italic,
                      color: colors.textMuted,
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.message.trim().isNotEmpty)
                        _MessageBody(
                          post: post,
                          child: Builder(
                            builder: (context) => MmMarkdown(
                              fill: true,
                              onTap: _PostHover.openThreadOf(context),
                              data: post.message,
                              myUsername: session?.user.username,
                              compact: compact,
                              onSurface: !compact,
                              formatting: prefs.formatting,
                              emoticons: prefs.renderEmoticons,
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
                        ),
                      for (final attachment in post.attachments)
                        AttachmentCard(attachment: attachment),
                      _PostFiles(
                        post: post,
                        padTop: post.message.trim().isNotEmpty,
                      ),
                      for (final embed in post.embeds)
                        if (embed.isPermalink)
                          PermalinkCard(embed: embed)
                        else if (embed.isOpenGraph) ...[
                          if (prefs.linkPreviews) LinkPreviewCard(embed: embed),
                        ] else if (embed.type == 'image' &&
                            embed.imageUrl.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(
                              top: post.message.trim().isNotEmpty ? 10 : 0,
                            ),
                            child: _CollapsibleImages(
                              label:
                                  Uri.tryParse(embed.imageUrl)
                                      ?.pathSegments
                                      .lastOrNull ??
                                  'Image',
                              child: AuthImage(
                                url: embed.imageUrl.startsWith('/')
                                    ? '${session?.normalizedUrl ?? ''}${embed.imageUrl}'
                                    : embed.imageUrl,
                              ),
                            ),
                          ),
                    ],
                  ),
                if (post.isFailed) _FailedSend(post: post),
                if (groups.isNotEmpty && !post.isFailed && !post.isDeleted)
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
                if (post.hasThread &&
                    !compact &&
                    !post.isFailed &&
                    !post.isDeleted)
                  _ThreadFoot(post: post),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostFlag extends StatelessWidget {
  const _PostFlag({
    required this.icon,
    required this.label,
    required this.color,
  });

  final ParleyIconName icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParleyIcon(icon, size: 12, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 1,
            color: color,
          ),
        ),
      ],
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
    this.highlighted = false,
    this.gap = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  });

  final MmPost post;
  final Widget child;
  final bool compact;
  final bool highlighted;
  final double gap;
  final EdgeInsets padding;

  @override
  ConsumerState<_HoverPost> createState() => _HoverPostState();
}

class _HoverPostState extends ConsumerState<_HoverPost> {
  bool _rowHover = false;
  bool _toolbarHover = false;

  /// What's drawn (highlight + toolbar). Lags [_rowHover]/[_toolbarHover]
  /// by one event turn on the way out only.
  bool _hover = false;
  Timer? _leave;
  final _link = LayerLink();
  final _toolbar = OverlayPortalController();

  @override
  void dispose() {
    _leave?.cancel();
    super.dispose();
  }

  /// Moving from the row onto its floating toolbar exits one region just
  /// before entering the other, so hiding waits until both events are in.
  /// The flags themselves always update immediately.
  void _setHover({bool? row, bool? toolbar}) {
    _rowHover = row ?? _rowHover;
    _toolbarHover = toolbar ?? _toolbarHover;
    _leave?.cancel();
    if (_rowHover || _toolbarHover) {
      _show(true);
    } else {
      _leave = Timer(Duration.zero, () {
        if (mounted && !_rowHover && !_toolbarHover) _show(false);
      });
    }
  }

  void _show(bool hover) {
    if (_hover != hover) setState(() => _hover = hover);
    final toolbar = hover && !widget.post.isFailed && !widget.post.isDeleted;
    if (toolbar && !_toolbar.isShowing) _toolbar.show();
    if (!toolbar && _toolbar.isShowing) _toolbar.hide();
  }

  bool get _canOpenThread {
    if (widget.compact || widget.post.isFailed || widget.post.isDeleted) {
      return false;
    }
    if (!ref.read(chromeControllerProvider).prefs.clickToReply) return false;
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
    return Padding(
      padding: EdgeInsets.only(top: widget.gap),
      child: MouseRegion(
        onEnter: (_) => _setHover(row: true),
        onExit: (_) => _setHover(row: false),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _canOpenThread ? _openThread : null,
          child: Listener(
            onPointerDown: (event) {
              if (event.buttons != kSecondaryMouseButton) return;
              if (widget.post.isFailed ||
                  widget.post.isDeleted ||
                  MmMarkdown.hasSelection) {
                return;
              }
              MmMarkdown.claimContextMenu();
              showPostMenu(context, ref, widget.post, at: event.position);
            },
            child: _PostHover(
              hover: _hover,
              openThread: _canOpenThread ? _openThread : null,
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: widget.highlighted
                      ? colors.accent.withValues(alpha: _hover ? 0.12 : 0.07)
                      : _hover
                      ? colors.text.withValues(
                          alpha: colors.id.isDark ? 0.045 : 0.04,
                        )
                      : Colors.transparent,
                ),
                // Like Mattermost, the toolbar floats across the post's top
                // edge instead of covering its text.
                child: CompositedTransformTarget(
                  link: _link,
                  child: OverlayPortal(
                    controller: _toolbar,
                    overlayChildBuilder: (context) => Align(
                      alignment: Alignment.topLeft,
                      child: CompositedTransformFollower(
                        link: _link,
                        targetAnchor: Alignment.topRight,
                        followerAnchor: Alignment.bottomRight,
                        offset: Offset(-widget.padding.right, 4),
                        child: MouseRegion(
                          onEnter: (_) => _setHover(toolbar: true),
                          onExit: (_) => _setHover(toolbar: false),
                          child: _MessageActions(post: widget.post),
                        ),
                      ),
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostHover extends InheritedWidget {
  const _PostHover({
    required this.hover,
    required this.openThread,
    required super.child,
  });

  final bool hover;

  /// Click-to-open-thread, or null when this post doesn't open one.
  final VoidCallback? openThread;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PostHover>()?.hover ?? true;

  static VoidCallback? openThreadOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PostHover>()?.openThread;

  @override
  bool updateShouldNotify(_PostHover oldWidget) =>
      hover != oldWidget.hover ||
      (openThread == null) != (oldWidget.openThread == null);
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
    final prefs = ref.watch(chromeControllerProvider.select((s) => s.prefs));
    final quick = prefs.quickReactions ? _quickEmoji(prefs) : const <String>[];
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
            for (final name in quick)
              _QuickEmoji(label: emojiGlyph(name), name: name, post: post),
            HoverIcon(
              icon: ParleyIconName.react,
              tooltip: 'Add reaction',
              size: 28,
              onTap: () => _pickReaction(context, ref, post),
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
              onTap: () => showPostMenu(context, ref, post),
            ),
          ],
        ),
      ),
    );
  }
}

bool _canEdit(String? me, MmPost post) {
  return me != null &&
      post.userId == me &&
      !post.isSystem &&
      !post.isFailed &&
      !post.isDeleted;
}

String? _absoluteUrl(ParleySession? session, String url) {
  if (url.isEmpty || session == null || session.demo) return null;
  if (url.startsWith('/')) return '${session.normalizedUrl}$url';
  return url;
}

RelativeRect _rectAt(BuildContext context, Offset? global) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  if (global == null || overlay == null) return popoverRect(context);
  final local = overlay.globalToLocal(global);
  return RelativeRect.fromLTRB(
    local.dx,
    local.dy - 4,
    overlay.size.width - local.dx,
    overlay.size.height - local.dy,
  );
}

/// Mattermost's one-click reactions: your three most used emoji, topped up
/// with its defaults. Custom emoji are skipped (no glyph to show).
List<String> _quickEmoji(UserPrefs prefs) {
  final picks = [
    for (final name in prefs.topEmoji)
      if (kEmoji.containsKey(name)) name,
  ].take(3).toList();
  for (final name in const ['+1', 'smile', 'white_check_mark']) {
    if (picks.length >= 3) break;
    if (!picks.contains(name)) picks.add(name);
  }
  return picks;
}

Future<void> showPostMenu(
  BuildContext context,
  WidgetRef ref,
  MmPost post, {
  Offset? at,
}) async {
  final workspace = ref.read(workspaceCoordinatorProvider);
  final me = ref.read(authControllerProvider).session?.user.id;
  final flagged = ref.read(chromeControllerProvider).isFlagged(post.id);
  final position = _rectAt(context, at);
  final rootId = post.isRoot ? post.id : post.rootId;
  // The hover toolbar that opened this menu unmounts as soon as the pointer
  // moves into the menu, so pop and open follow-ups via the navigator.
  final navigator = Navigator.of(context);
  final host = navigator.context;

  ParleyMenuRow row(
    ParleyIconName icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
    LogicalKeyboardKey? key,
    bool shift = false,
  }) {
    return ParleyMenuRow(
      item: ParleyMenuItem(
        icon: icon,
        label: label,
        danger: danger,
        shortcut: key == null ? null : SingleActivator(key, shift: shift),
        onTap: () {
          navigator.pop();
          onTap();
        },
      ),
    );
  }

  await showParleyMenu(
    context: host,
    position: position,
    children: [
      row(
        ParleyIconName.reply,
        'Reply',
        () => workspace.openThread(rootId),
        key: LogicalKeyboardKey.keyR,
      ),
      row(
        ParleyIconName.react,
        'Add reaction',
        () => _pickReaction(host, ref, post, position: position),
      ),
      const ParleyMenuDivider(),
      row(
        ParleyIconName.threads,
        ref.read(threadsControllerProvider).isFollowing(rootId)
            ? 'Unfollow thread'
            : 'Follow thread',
        () => workspace.toggleFollowing(rootId),
        key: LogicalKeyboardKey.keyF,
      ),
      row(
        ParleyIconName.mail,
        'Mark as unread',
        () => workspace.markPostUnread(post),
        key: LogicalKeyboardKey.keyU,
      ),
      row(
        ParleyIconName.clock,
        'Remind me…',
        () => _remindMenu(host, ref, post, position),
      ),
      row(
        flagged ? ParleyIconName.bookmarkFilled : ParleyIconName.bookmark,
        flagged ? 'Remove from saved' : 'Save',
        () => workspace.toggleFlag(post.id),
        key: LogicalKeyboardKey.keyS,
      ),
      row(
        ParleyIconName.pin,
        post.isPinned ? 'Unpin from channel' : 'Pin to channel',
        () => workspace.togglePin(post),
        key: LogicalKeyboardKey.keyP,
      ),
      row(
        ParleyIconName.send,
        'Forward…',
        () => _forward(host, ref, post),
        key: LogicalKeyboardKey.keyF,
        shift: true,
      ),
      const ParleyMenuDivider(),
      row(ParleyIconName.link, 'Copy link', () async {
        await Clipboard.setData(
          ClipboardData(text: workspace.permalinkFor(post)),
        );
        workspace.showNotice('Link copied');
      }, key: LogicalKeyboardKey.keyK),
      if (post.message.trim().isNotEmpty)
        row(ParleyIconName.copy, 'Copy text', () async {
          await Clipboard.setData(ClipboardData(text: post.message));
          workspace.showNotice('Text copied');
        }, key: LogicalKeyboardKey.keyC),
      if (_canEdit(me, post)) ...[
        const ParleyMenuDivider(),
        row(
          ParleyIconName.edit,
          'Edit',
          () => workspace.startEdit(post.id),
          key: LogicalKeyboardKey.keyE,
        ),
        row(
          ParleyIconName.trash,
          'Delete',
          () => confirmDeletePost(host, ref, post),
          danger: true,
          key: LogicalKeyboardKey.backspace,
        ),
      ],
    ],
  );
}

Future<void> confirmDeletePost(
  BuildContext context,
  WidgetRef ref,
  MmPost post,
) async {
  final replies = post.isRoot && post.replyCount > 0
      ? ' This will also delete its ${post.replyCount} '
            '${post.replyCount == 1 ? 'reply' : 'replies'}.'
      : '';
  final ok = await confirmDanger(
    context,
    title: post.isRoot ? 'Delete message' : 'Delete reply',
    message: 'Are you sure you want to delete this message?$replies',
    action: 'Delete',
  );
  if (ok) await ref.read(workspaceCoordinatorProvider).deleteMessage(post);
}

Future<void> _pickReaction(
  BuildContext context,
  WidgetRef ref,
  MmPost post, {
  RelativeRect? position,
}) async {
  final custom = [
    for (final emoji in ref.read(chromeControllerProvider).customEmoji)
      EmojiChoice(name: emoji.name, glyph: ':${emoji.name}:'),
  ];
  // Read before awaiting: the hover toolbar that called this may be gone
  // by the time an emoji is picked.
  final workspace = ref.read(workspaceCoordinatorProvider);
  final choice = await showEmojiPicker(
    context: context,
    custom: custom,
    position: position,
  );
  if (choice != null) await workspace.toggleReaction(post, choice.name);
}

Future<void> _remindMenu(
  BuildContext context,
  WidgetRef ref,
  MmPost post,
  RelativeRect position,
) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1, 9);
  final clock24 = ref.read(chromeControllerProvider).prefs.clock24;
  final options = [
    ('In 30 minutes', now.add(const Duration(minutes: 30))),
    ('In 1 hour', now.add(const Duration(hours: 1))),
    ('In 2 hours', now.add(const Duration(hours: 2))),
    ('Tomorrow at ${clockTime(tomorrow, clock24: clock24)}', tomorrow),
  ];
  Future<void> remind(DateTime time) async {
    final workspace = ref.read(workspaceCoordinatorProvider);
    await workspace.remindAt(post, time);
    final day = DateUtils.isSameDay(time, now)
        ? ''
        : '${DateFormat.MMMd().format(time)} ';
    workspace.showNotice(
      'Reminder set for $day${clockTime(time, clock24: clock24)}',
    );
  }

  return showParleyMenu(
    context: context,
    position: position,
    children: [
      for (final (label, time) in options)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.clock,
            label: label,
            onTap: () {
              Navigator.of(context).pop();
              unawaited(remind(time));
            },
          ),
        ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.clock,
          label: 'Custom…',
          onTap: () async {
            Navigator.of(context).pop();
            final date = await showDatePicker(
              context: context,
              firstDate: now,
              lastDate: now.add(const Duration(days: 365)),
              initialDate: tomorrow,
            );
            if (date == null || !context.mounted) return;
            final time = await showTimePicker(
              context: context,
              initialTime: const TimeOfDay(hour: 9, minute: 0),
            );
            if (time == null) return;
            final at = DateTime(
              date.year,
              date.month,
              date.day,
              time.hour,
              time.minute,
            );
            if (at.isBefore(DateTime.now())) {
              ref
                  .read(workspaceCoordinatorProvider)
                  .showNotice('Pick a time in the future');
              return;
            }
            await remind(at);
          },
        ),
      ),
    ],
  );
}

Future<void> _forward(BuildContext context, WidgetRef ref, MmPost post) async {
  final picked = await showParleyDialog<(MmChannel, String)>(
    context: context,
    title: 'Forward message',
    subtitle: 'Share a link to this message in another conversation.',
    height: 520,
    child: const _ForwardList(),
  );
  if (picked case (final channel, final comment)) {
    await ref
        .read(workspaceCoordinatorProvider)
        .forwardPost(post, channel.id, comment);
  }
}

class _ForwardList extends ConsumerStatefulWidget {
  const _ForwardList();

  @override
  ConsumerState<_ForwardList> createState() => _ForwardListState();
}

class _ForwardListState extends ConsumerState<_ForwardList> {
  final _query = TextEditingController();
  final _comment = TextEditingController();
  MmChannel? _target;

  @override
  void dispose() {
    _query.dispose();
    _comment.dispose();
    super.dispose();
  }

  void _send() {
    final target = _target;
    if (target == null) return;
    Navigator.of(context).pop((target, _comment.text));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final needle = _query.text.trim().toLowerCase();
    final entries = [
      for (final channel in [
        ...session.channels.where(
          (c) => !c.isDeleted && !session.hiddenDmIds.contains(c.id),
        ),
      ]..sort((a, b) => b.lastPostAt.compareTo(a.lastPostAt)))
        if (!channel.isDeleted)
          (
            channel: channel,
            label: channelLabel(
              channel,
              session.users,
              me,
              memberIds: session.channelMembers[channel.id] ?? const [],
            ),
          ),
    ].where((e) => needle.isEmpty || e.label.toLowerCase().contains(needle));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ParleyField(
          controller: _query,
          label: 'Find a channel or person',
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: entries.isEmpty
              ? Text(
                  'No matches.',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    color: colors.textMuted,
                  ),
                )
              : ListView(
                  children: [
                    for (final entry in entries)
                      ParleyChoiceRow(
                        label: entry.channel.isDirect
                            ? entry.label
                            : '~ ${entry.label}',
                        selected: entry.channel.id == _target?.id,
                        onTap: () => setState(() => _target = entry.channel),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        ParleyField(
          controller: _comment,
          label: 'Add a comment (optional)',
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (_target == null)
              Text(
                'Pick where to forward it',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  color: colors.textMuted,
                ),
              ),
            const Spacer(),
            ParleyGhostButton(
              label: 'Cancel',
              onTap: () => Navigator.of(context).pop(),
            ),
            if (_target != null) ...[
              const SizedBox(width: 8),
              ParleyAccentButton(label: 'Forward', onTap: _send),
            ],
          ],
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
      cursor: SystemMouseCursors.click,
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
                style: const TextStyle(fontSize: 18, height: 1),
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
  const _GroupedGutter({
    required this.time,
    required this.width,
    required this.clock24,
  });

  final DateTime time;
  final double width;
  final bool clock24;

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
            child: Tooltip(
              message: fullTimestamp(widget.time, clock24: widget.clock24),
              waitDuration: const Duration(milliseconds: 400),
              child: Text(
                clockTime(widget.time, clock24: widget.clock24),
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: widget.clock24 ? 10 : 9,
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
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8),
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
                      fontSize: 16,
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
    final visible = _PostHover.of(context);
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 100),
      child: IgnorePointer(ignoring: !visible, child: _button(colors)),
    );
  }

  Widget _button(ParleyColors colors) {
    return Tooltip(
      message: 'Add reaction',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () => _pickReaction(context, ref, widget.post),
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
            _CollapsibleImages(
              label: images.length == 1
                  ? images.single.name
                  : '${images.length} images',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final file in images)
                    AuthImage(
                      url: _imageUrl(session, file),
                      width: images.length == 1 ? 420 : 210,
                      height: images.length == 1 ? 280 : 160,
                      onTap: () => ref
                          .read(workspaceCoordinatorProvider)
                          .setLightbox(file),
                    ),
                ],
              ),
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

/// With "image previews: collapsed", images start hidden behind a
/// name + chevron toggle, as in Mattermost.
class _CollapsibleImages extends ConsumerStatefulWidget {
  const _CollapsibleImages({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  ConsumerState<_CollapsibleImages> createState() => _CollapsibleImagesState();
}

class _CollapsibleImagesState extends ConsumerState<_CollapsibleImages> {
  bool? _open;

  @override
  Widget build(BuildContext context) {
    final collapsible = ref.watch(
      chromeControllerProvider.select((s) => s.prefs.collapsePreviews),
    );
    if (!collapsible) return widget.child;
    final colors = context.colors;
    final open = _open ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => setState(() => _open = !open),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12.5,
                      color: colors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                ParleyIcon(
                  open
                      ? ParleyIconName.chevronDown
                      : ParleyIconName.chevronRight,
                  size: 13,
                  color: colors.textMuted,
                ),
              ],
            ),
          ),
        ),
        if (open) ...[const SizedBox(height: 6), widget.child],
      ],
    );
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
