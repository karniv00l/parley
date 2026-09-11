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
        : people.take(3).toList();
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
            ),
            const SizedBox(width: 10),
          ] else if (channel != null && !channel.isDirect) ...[
            ChannelGlyph(channel: channel, size: 16),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.display,
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: colors.text,
              ),
            ),
          ),
          if (channel != null) ...[
            const SizedBox(width: 4),
            ParleyIcon(
              ParleyIconName.chevronDown,
              size: 12,
              color: colors.textFaint,
            ),
          ],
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
          const Spacer(),
          if (channel != null && !channel.isDm && stats != null) ...[
            _HeaderStat(
              icon: ParleyIconName.pin,
              value: '${stats.pinnedCount}',
              tooltip: stats.pinnedCount == 1
                  ? '1 pinned post'
                  : '${stats.pinnedCount} pinned posts',
            ),
            _Dot(colors),
            _HeaderStat(
              icon: ParleyIconName.file,
              value: '${stats.filesCount}',
              tooltip: stats.filesCount == 1
                  ? '1 file'
                  : '${stats.filesCount} files',
            ),
            _Dot(colors),
            _HeaderStat(
              icon: ParleyIconName.members,
              value: '$memberCount',
              tooltip: memberCount == 1 ? '1 member' : '$memberCount members',
            ),
            const SizedBox(width: 8),
          ] else if (channel != null && !channel.isDm && people.isNotEmpty) ...[
            _HeaderStat(
              icon: ParleyIconName.members,
              value: '${people.length}',
              tooltip: people.length == 1
                  ? '1 member'
                  : '${people.length} members',
            ),
            const SizedBox(width: 8),
          ],
          if (shown.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: _MemberStack(shown: shown, extra: extra),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.colors);

  final ParleyColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        '·',
        style: TextStyle(
          fontFamily: colors.typography.mono,
          fontSize: 12,
          color: colors.textFaint,
        ),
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
      padding: const EdgeInsets.only(right: 6),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: PressScale(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: widget.starred ? 1.08 : 1,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: ParleyIcon(
              widget.starred ? ParleyIconName.starFilled : ParleyIconName.star,
              size: 16,
              color: widget.starred
                  ? colors.accent
                  : _hover
                  ? colors.text
                  : colors.textFaint,
            ),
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
          ParleyIcon(icon, size: 13, color: colors.textFaint),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              fontFamily: colors.typography.mono,
              fontSize: 11.5,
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
      childSize: 28,
      restStep: 17,
      hoverStep: 28,
      children: [
        for (final user in shown)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.bg, width: 2),
            ),
            child: InitialsAvatar(user: user, size: 24, radius: 12),
          ),
        if (extra > 0)
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.input,
              shape: BoxShape.circle,
              border: Border.all(color: colors.bg, width: 2),
            ),
            child: Text(
              '+$extra',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 9.5,
                color: colors.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}
