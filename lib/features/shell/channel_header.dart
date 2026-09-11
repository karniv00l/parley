import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';

class ChannelHeader extends ConsumerWidget {
  const ChannelHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final channel = workspace.selectedChannel;
    final me = ref.watch(authControllerProvider).session?.user.id;
    final members = channel == null
        ? const <String>[]
        : (workspace.channelMembers[channel.id] ?? const <String>[]);
    final peer = dmPeer(channel, workspace.users, me, memberIds: members);
    final title = channel == null
        ? 'Select a channel'
        : channelLabel(channel, workspace.users, me, memberIds: members);
    final people = <MmUser>[
      for (final id in members)
        if (workspace.users[id] != null) workspace.users[id]!,
    ];
    final shown = channel?.isDm == true
        ? const <MmUser>[]
        : people.take(2).toList();
    final extra = channel?.isDm == true ? 0 : people.length - shown.length;
    final starred = channel != null && workspace.isStarred(channel.id);
    final stats = channel == null ? null : workspace.statsFor(channel.id);
    final memberCount = stats?.memberCount ?? people.length;

    return Container(
      height: ParleySpacing.header,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Row(
        children: [
          if (channel != null)
            _StarButton(
              starred: starred,
              onTap: () => ref
                  .read(workspaceControllerProvider.notifier)
                  .toggleStar(channel.id),
            ),
          if (peer != null) ...[
            InitialsAvatar(
              user: peer,
              size: 26,
              radius: 9,
              status: workspace.statuses[peer.id],
              presenceBorder: colors.bg,
              hoverLift: false,
            ),
            const SizedBox(width: 9),
          ] else if (channel != null && !channel.isDirect) ...[
            ChannelGlyph(channel: channel, size: 14, color: colors.textMuted),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onTap: channel == null
                  ? null
                  : () => _openChannelMenu(context, ref, channel),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: colors.typography.display,
                        fontSize: 17,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.255,
                        color: colors.text,
                      ),
                    ),
                  ),
                  if (channel != null) ...[
                    const SizedBox(width: 8),
                    ParleyIcon(
                      ParleyIconName.chevronDown,
                      size: 14,
                      color: colors.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (connection.degraded) ...[
            const SizedBox(width: 12),
            Text(
              connection.label,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 12,
                color: colors.alert,
              ),
            ),
          ],
          if (channel != null && !channel.isDm && stats != null) ...[
            const SizedBox(width: 12),
            _HeaderStat(
              icon: ParleyIconName.pin,
              value: '${stats.pinnedCount}',
              tooltip: stats.pinnedCount == 1
                  ? '1 pinned post'
                  : '${stats.pinnedCount} pinned posts',
            ),
            const SizedBox(width: 12),
            _HeaderStat(
              icon: ParleyIconName.file,
              value: '${stats.filesCount}',
              tooltip: stats.filesCount == 1
                  ? '1 file'
                  : '${stats.filesCount} files',
            ),
            const SizedBox(width: 12),
            _HeaderStat(
              icon: ParleyIconName.members,
              value: '$memberCount',
              tooltip: memberCount == 1 ? '1 member' : '$memberCount members',
            ),
          ] else if (channel != null && !channel.isDm && people.isNotEmpty) ...[
            const SizedBox(width: 12),
            _HeaderStat(
              icon: ParleyIconName.members,
              value: '${people.length}',
              tooltip: people.length == 1
                  ? '1 member'
                  : '${people.length} members',
            ),
          ],
          const Spacer(),
          if (shown.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _MemberStack(shown: shown, extra: extra),
            ),
          if (channel != null) ...[
            HoverIcon(
              icon: ParleyIconName.info,
              tooltip: 'View info',
              size: 26,
              onTap: () => _showInfo(context, channel),
            ),
            HoverIcon(
              icon: ParleyIconName.more,
              tooltip: 'More',
              size: 26,
              onTap: () => _openChannelMenu(context, ref, channel),
            ),
          ],
        ],
      ),
    );
  }
}

class _StarButton extends StatefulWidget {
  const _StarButton({required this.starred, required this.onTap});

  final bool starred;
  final VoidCallback onTap;

  @override
  State<_StarButton> createState() => _StarButtonState();
}

class _StarButtonState extends State<_StarButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: PressScale(
          onTap: widget.onTap,
          child: ParleyIcon(
            widget.starred ? ParleyIconName.starFilled : ParleyIconName.star,
            size: 16,
            color: widget.starred
                ? colors.accent
                : _hover
                ? colors.text
                : colors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.icon,
    required this.value,
    required this.tooltip,
  });

  final ParleyIconName icon;
  final String value;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: Row(
        children: [
          ParleyIcon(icon, size: 14, color: colors.textMuted),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: colors.typography.mono,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberStack extends StatelessWidget {
  const _MemberStack({required this.shown, required this.extra});

  final List<MmUser> shown;
  final int extra;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return HoverSpreadStack(
      childSize: 24,
      restStep: 17,
      hoverStep: 26,
      children: [
        for (final user in shown)
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.bg, width: 2),
            ),
            child: InitialsAvatar(
              user: user,
              size: 24,
              radius: 12,
              hoverLift: false,
            ),
          ),
        if (extra > 0)
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.wash,
              shape: BoxShape.circle,
              border: Border.all(color: colors.bg, width: 2),
            ),
            child: Text(
              '+$extra',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                height: 1,
                color: colors.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> _openChannelMenu(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final workspace = ref.read(workspaceControllerProvider);
  await showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.info,
          label: 'View info',
          onTap: () {
            Navigator.of(context).pop();
            _showInfo(context, channel);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.mute,
          label: workspace.isStarred(channel.id)
              ? 'Notification preferences'
              : channel.muted
              ? 'Unmute channel'
              : 'Notification preferences',
          onTap: () {
            Navigator.of(context).pop();
            ref
                .read(workspaceControllerProvider.notifier)
                .toggleMute(channel.id);
          },
        ),
      ),
      const ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.drafts,
          label: 'Edit channel header',
        ),
      ),
      const ParleyMenuDivider(),
      const ParleyMenuRow(
        item: ParleyMenuItem(icon: ParleyIconName.folder, label: 'Move to…'),
      ),
      const ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.close,
          label: 'Leave channel',
          danger: true,
        ),
      ),
    ],
  );
}

void _showInfo(BuildContext context, MmChannel channel) {
  final colors = context.colors;
  showParleyPopover(
    context: context,
    position: popoverRect(context),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            channel.title,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            channel.purpose.isNotEmpty
                ? channel.purpose
                : channel.header.isNotEmpty
                ? channel.header
                : 'No channel purpose yet.',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12.5,
              height: 1.45,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    ),
  );
}
