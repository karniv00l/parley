import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../state/workspace_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/typing_dots.dart';
import '../../widgets/unread_badge.dart';

class ChannelSidebar extends ConsumerWidget {
  const ChannelSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final rail = workspace.rail;
    final unread = workspace.unread;
    final dms = workspace.dms;
    final channels = workspace.publicChannels;

    return Container(
      width: ParleySpacing.sidebar,
      decoration: BoxDecoration(
        color: colors.sidebar,
        border: Border(right: BorderSide(color: colors.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: ParleySpacing.header,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 0, 10, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: workspace.teams.length > 1
                              ? () => _pickTeam(context, ref)
                              : null,
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  workspace.team?.displayName ?? 'Parley',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: colors.typography.ui,
                                    fontSize: 16,
                                    height: 1.2,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: colors.text,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              ParleyIcon(
                                ParleyIconName.chevronDown,
                                size: 12,
                                color: colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      _IconWash(
                        icon: ParleyIconName.plus,
                        tooltip: 'Jump to',
                        onTap: () => ref
                            .read(workspaceControllerProvider.notifier)
                            .setSearchOpen(true),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 10, 10),
                child: _JumpField(
                  onTap: () => ref
                      .read(workspaceControllerProvider.notifier)
                      .setSearchOpen(true),
                ),
              ),
            ],
          ),
          Expanded(
            child: workspace.channels.isEmpty
                ? const SidebarListSkeleton()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(7, 0, 7, 8),
                    children: [
                      _ShortcutRow(
                        icon: ParleyIconName.threads,
                        label: 'Threads',
                        count: workspace.threadCount,
                        selected: rail == RailSection.threads,
                        onTap: () => ref
                            .read(workspaceControllerProvider.notifier)
                            .setRail(
                              rail == RailSection.threads
                                  ? RailSection.channels
                                  : RailSection.threads,
                            ),
                      ),
                      _ShortcutRow(
                        icon: ParleyIconName.drafts,
                        label: 'Drafts',
                        count: workspace.draftCount,
                        selected: rail == RailSection.drafts,
                        onTap: () => ref
                            .read(workspaceControllerProvider.notifier)
                            .setRail(
                              rail == RailSection.drafts
                                  ? RailSection.channels
                                  : RailSection.drafts,
                            ),
                      ),
                      if (rail == RailSection.threads) ...[
                        _label(colors, 'Threads'),
                        if (workspace.threadRoots.isEmpty)
                          _empty(colors, 'No open threads yet.')
                        else
                          for (final post in workspace.threadRoots)
                            _ThreadRow(post: post),
                      ] else if (rail == RailSection.drafts) ...[
                        _label(colors, 'Drafts'),
                        if (workspace.drafts.isEmpty)
                          _empty(colors, 'No drafts.')
                        else
                          for (final entry in workspace.drafts.entries)
                            _DraftRow(draftKey: entry.key, text: entry.value),
                      ] else ...[
                        if (unread.isNotEmpty) ...[
                          _label(colors, 'Unread'),
                          for (final channel in unread)
                            _ChannelRow(channel: channel),
                        ],
                        _label(colors, 'Channels'),
                        for (final channel in channels.where(
                          (c) => !unread.contains(c),
                        ))
                          _ChannelRow(channel: channel),
                        if (dms.isNotEmpty) ...[
                          _label(colors, 'Direct'),
                          for (final channel in dms)
                            _ChannelRow(channel: channel),
                        ],
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _label(ParleyColors colors, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.84,
          color: colors.textMuted,
        ),
      ),
    );
  }

  Widget _empty(ParleyColors colors, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 12.5,
          color: colors.textMuted,
        ),
      ),
    );
  }

  Future<void> _pickTeam(BuildContext context, WidgetRef ref) async {
    final workspace = ref.read(workspaceControllerProvider);
    final team = await showMenu<MmTeam>(
      context: context,
      position: const RelativeRect.fromLTRB(80, 80, 0, 0),
      items: [
        for (final team in workspace.teams)
          PopupMenuItem(value: team, child: Text(team.displayName)),
      ],
    );
    if (team != null) {
      await ref.read(workspaceControllerProvider.notifier).selectTeam(team);
    }
  }
}

class _IconWash extends StatelessWidget {
  const _IconWash({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final ParleyIconName icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverIcon(icon: icon, tooltip: tooltip, onTap: onTap, size: 26);
  }
}

class _JumpField extends StatefulWidget {
  const _JumpField({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_JumpField> createState() => _JumpFieldState();
}

class _JumpFieldState extends State<_JumpField> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: _hover ? colors.rowActive : colors.input,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: _hover ? colors.border : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              ParleyIcon(
                ParleyIconName.search,
                size: 13,
                color: colors.textMuted,
              ),
              const SizedBox(width: 8),
              Text(
                'Jump to…',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  color: colors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                '⌘K',
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: colors.textFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count = 0,
    this.selected = false,
  });

  final ParleyIconName icon;
  final String label;
  final VoidCallback onTap;
  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _HoverTile(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          ParleyIcon(icon, size: 15, color: colors.textFaint),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                fontWeight: count > 0 ? FontWeight.w600 : FontWeight.w400,
                color: count > 0 || selected ? colors.text : colors.textMuted,
              ),
            ),
          ),
          if (count > 0) UnreadBadge(count: count),
        ],
      ),
    );
  }
}

class _HoverTile extends StatefulWidget {
  const _HoverTile({
    required this.child,
    required this.onTap,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool selected;

  @override
  State<_HoverTile> createState() => _HoverTileState();
}

class _HoverTileState extends State<_HoverTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0.5),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: widget.selected
                  ? colors.rowActive
                  : _hover
                  ? colors.text.withValues(
                      alpha: colors.id.isDark ? 0.06 : 0.05,
                    )
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _ThreadRow extends ConsumerWidget {
  const _ThreadRow({required this.post});

  final MmPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    MmChannel? channel;
    for (final item in workspace.channels) {
      if (item.id == post.channelId) {
        channel = item;
        break;
      }
    }
    final author = workspace.users[post.userId];
    final selected = workspace.threadRootId == post.id;
    final preview = post.message.replaceAll('\n', ' ').trim();
    return _HoverTile(
      selected: selected,
      onTap: () => ref
          .read(workspaceControllerProvider.notifier)
          .openChannelThread(post.channelId, post.id),
      child: Row(
        children: [
          if (author != null)
            InitialsAvatar(
              user: author,
              size: 20,
              radius: 7,
              status: workspace.statuses[author.id],
            )
          else if (channel != null)
            ChannelGlyph(channel: channel)
          else
            ParleyIcon(
              ParleyIconName.threads,
              size: 16,
              color: colors.textFaint,
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preview.isEmpty ? 'Thread' : preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${channel == null ? '' : channel.title} · ${post.replyCount} ${post.replyCount == 1 ? 'reply' : 'replies'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftRow extends ConsumerWidget {
  const _DraftRow({required this.draftKey, required this.text});

  final String draftKey;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final parts = draftKey.split(':');
    final channelId = parts.first;
    final rootId = parts.length > 1 ? parts[1] : null;
    MmChannel? channel;
    for (final item in workspace.channels) {
      if (item.id == channelId) {
        channel = item;
        break;
      }
    }
    final preview = text.replaceAll('\n', ' ').trim();
    return _HoverTile(
      onTap: () {
        final notifier = ref.read(workspaceControllerProvider.notifier);
        if (rootId != null) {
          notifier.openChannelThread(channelId, rootId);
        } else {
          notifier.openChannel(channelId);
        }
      },
      child: Row(
        children: [
          if (channel != null)
            ChannelGlyph(channel: channel)
          else
            ParleyIcon(
              ParleyIconName.drafts,
              size: 15,
              color: colors.textFaint,
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              preview.isEmpty ? 'Draft' : preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                color: colors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelRow extends ConsumerWidget {
  const _ChannelRow({required this.channel});

  final MmChannel channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final selected = workspace.selectedChannelId == channel.id;
    final session = ref.watch(authControllerProvider).session;
    final me = session?.user.id;
    final members = workspace.channelMembers[channel.id] ?? const <String>[];
    final user = dmPeer(channel, workspace.users, me, memberIds: members);
    final mention = channel.mentionCount > 0;
    final typing = workspace
        .typingIn(channel.id)
        .where((id) => id != me)
        .isNotEmpty;
    final label = channelLabel(
      channel,
      workspace.users,
      me,
      memberIds: members,
    );
    return _HoverTile(
      selected: selected,
      onTap: () => ref
          .read(workspaceControllerProvider.notifier)
          .openChannel(channel.id),
      child: Row(
        children: [
          if (channel.isDm && user != null)
            InitialsAvatar(
              user: user,
              size: 20,
              radius: 10,
              status: workspace.statuses[user.id] ?? 'offline',
              imageUrl: session == null || session.demo
                  ? null
                  : session.avatarUrl(
                      user.id,
                      lastPictureUpdate: user.lastPictureUpdate,
                    ),
            )
          else
            ChannelGlyph(
              channel: channel,
              color: mention
                  ? colors.alert
                  : (selected ? colors.accent : colors.textFaint),
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                fontWeight: (channel.unread || mention)
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: (channel.unread || mention || selected)
                    ? colors.text
                    : colors.textMuted,
              ),
            ),
          ),
          if (typing)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: TypingDots(size: 3.5),
            ),
          if (channel.muted)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ParleyIcon(
                ParleyIconName.mute,
                size: 13,
                color: colors.textFaint,
              ),
            ),
          if (mention)
            UnreadBadge(count: channel.mentionCount, alert: true)
          else if (channel.msgCount > 0 || channel.unread)
            UnreadBadge(count: channel.msgCount > 0 ? channel.msgCount : 1),
        ],
      ),
    );
  }
}
