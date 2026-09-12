import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../state/workspace_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';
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
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 15, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _pickTeam(context, ref),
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
                                  letterSpacing: -0.24,
                                  color: colors.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            ParleyIcon(
                              ParleyIconName.chevronDown,
                              size: 14,
                              color: colors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    _WashButton(
                      icon: ParleyIconName.plus,
                      onTap: () => ref
                          .read(workspaceControllerProvider.notifier)
                          .setSearchOpen(true),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _JumpField(
                  onTap: () => ref
                      .read(workspaceControllerProvider.notifier)
                      .setSearchOpen(true),
                ),
              ],
            ),
          ),
          Expanded(
            child: workspace.channels.isEmpty
                ? const SidebarListSkeleton()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(7, 2, 7, 8),
                    children: [
                      _ShortcutRow(
                        icon: ParleyIconName.threads,
                        label: 'Threads',
                        count: workspace.threadCount,
                        alert: workspace.threadCount > 0,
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
                        if (workspace.categories.isNotEmpty)
                          ..._categoryRows(colors, workspace, unread)
                        else ...[
                          _label(
                            colors,
                            'Channels',
                            trailing: '${channels.length}',
                          ),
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
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _categoryRows(
    ParleyColors colors,
    WorkspaceState workspace,
    List<MmChannel> unread,
  ) {
    final unreadIds = {for (final channel in unread) channel.id};
    final byId = {
      for (final channel in workspace.channels) channel.id: channel,
    };
    final rows = <Widget>[];
    for (final category in workspace.categories) {
      final items = [
        for (final id in category.channelIds)
          if (byId[id] != null && !unreadIds.contains(id)) byId[id]!,
      ];
      if (items.isEmpty) continue;
      rows.add(_label(colors, category.label, trailing: '${items.length}'));
      for (final channel in items) {
        rows.add(_ChannelRow(channel: channel));
      }
    }
    return rows;
  }

  Widget _label(ParleyColors colors, String text, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 6),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.84,
              height: 1,
              color: colors.textMuted,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            Text(
              trailing,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11,
                height: 1,
                color: colors.textMuted,
              ),
            ),
          ],
        ],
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
}

class _WashButton extends StatefulWidget {
  const _WashButton({required this.icon, required this.onTap});

  final ParleyIconName icon;
  final VoidCallback onTap;

  @override
  State<_WashButton> createState() => _WashButtonState();
}

class _WashButtonState extends State<_WashButton> {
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
          duration: ParleyMotion.wash,
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover ? colors.washHover : colors.wash,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ParleyIcon(widget.icon, size: 15, color: colors.text),
        ),
      ),
    );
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
          duration: ParleyMotion.wash,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: _hover ? colors.washHover : colors.wash,
            borderRadius: BorderRadius.circular(9),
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
                  height: 1,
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
                  height: 1,
                  color: colors.textMuted,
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
    this.alert = false,
  });

  final ParleyIconName icon;
  final String label;
  final VoidCallback onTap;
  final int count;
  final bool selected;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _HoverTile(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          ParleyIcon(icon, size: 15, color: colors.textMuted),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                height: 1,
                fontWeight: FontWeight.w400,
                color: colors.textIdle,
              ),
            ),
          ),
          if (count > 0) UnreadBadge(count: count, alert: alert, muted: !alert),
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
    this.focused = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool selected;
  final bool focused;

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
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: widget.selected
                  ? colors.rowActive
                  : widget.focused
                  ? colors.washHover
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
              radius: 10,
              status: workspace.statuses[author.id],
              presenceBorder: colors.sidebar,
            )
          else if (channel != null)
            ChannelGlyph(channel: channel)
          else
            ParleyIcon(
              ParleyIconName.threads,
              size: 16,
              color: colors.textMuted,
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
              color: colors.textMuted,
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
    final focused = workspace.focusedChannelId == channel.id && !selected;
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
      focused: focused,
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
              presenceBorder: colors.sidebar,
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
                  : (selected ? colors.accent : colors.textMuted),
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
                height: 1,
                fontWeight: (channel.unread || mention)
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: (channel.unread || mention || selected)
                    ? colors.text
                    : colors.textIdle,
              ),
            ),
          ),
          if (typing)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: TypingDots(size: 5),
            ),
          if (channel.muted)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ParleyIcon(
                ParleyIconName.mute,
                size: 13,
                color: colors.textMuted,
              ),
            ),
          if (mention)
            UnreadBadge(count: channel.mentionCount, alert: true)
          else if (channel.msgCount > 0 || channel.unread)
            UnreadBadge(
              count: channel.msgCount > 0 ? channel.msgCount : 1,
              alert: true,
            ),
        ],
      ),
    );
  }
}

Future<void> _pickTeam(BuildContext context, WidgetRef ref) async {
  final workspace = ref.read(workspaceControllerProvider);
  await showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      for (final team in workspace.teams)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.workspace,
            label: team.displayName,
            subtitle: team.id == workspace.team?.id ? 'Current team' : null,
            onTap: () {
              Navigator.of(context).pop();
              ref.read(workspaceControllerProvider.notifier).selectTeam(team);
            },
          ),
        ),
      if (workspace.teams.length > 1) const ParleyMenuDivider(),
      const ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.invite,
          label: 'Invite people',
          subtitle: 'Add or invite people to the team',
        ),
      ),
      const ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.settings,
          label: 'Team settings',
        ),
      ),
      const ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.members,
          label: 'Manage members',
        ),
      ),
    ],
  );
}
