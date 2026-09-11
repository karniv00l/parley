import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';

class WindowTitleBar extends ConsumerWidget {
  const WindowTitleBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final channel = workspace.selectedChannel;
    final members = channel == null
        ? const <String>[]
        : (workspace.channelMembers[channel.id] ?? const <String>[]);
    final title = channel == null
        ? ''
        : channelLabel(
            channel,
            workspace.users,
            session?.user.id,
            memberIds: members,
          );

    return Container(
      height: ParleySpacing.titleBar,
      decoration: BoxDecoration(
        color: colors.rail,
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Row(
        children: [
          SizedBox(width: ParleySpacing.trafficLights),
          _WorkspaceChip(
            label: workspace.team?.displayName ?? 'Parley',
            onTap: workspace.teams.length > 1
                ? () => _pickTeam(context, ref)
                : null,
          ),
          const SizedBox(width: 8),
          if (title.isNotEmpty) ...[
            _ChannelTab(label: title),
            const SizedBox(width: 4),
          ],
          HoverIcon(
            icon: ParleyIconName.plus,
            tooltip: 'Jump to',
            size: 24,
            onTap: () => ref
                .read(workspaceControllerProvider.notifier)
                .setSearchOpen(true),
          ),
          const Expanded(child: DragToMoveArea(child: SizedBox.expand())),
          SelfAvatarButton(presenceBorder: colors.rail),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _WorkspaceChip extends StatelessWidget {
  const _WorkspaceChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.input,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: SizedBox(
          height: 26,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ParleyIcon(
                  ParleyIconName.workspace,
                  size: 13,
                  color: colors.text,
                ),
                const SizedBox(width: 7),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: colors.text,
                      height: 1,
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
      ),
    );
  }
}

class _ChannelTab extends StatelessWidget {
  const _ChannelTab({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.bgRaised,
        borderRadius: BorderRadius.circular(7),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.12),
            blurRadius: 2,
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: colors.text,
            height: 1,
          ),
        ),
      ),
    );
  }
}

Future<void> _pickTeam(BuildContext context, WidgetRef ref) async {
  final workspace = ref.read(workspaceControllerProvider);
  final team = await showMenu<MmTeam>(
    context: context,
    position: const RelativeRect.fromLTRB(78, 40, 0, 0),
    items: [
      for (final team in workspace.teams)
        PopupMenuItem(value: team, child: Text(team.displayName)),
    ],
  );
  if (team != null) {
    await ref.read(workspaceControllerProvider.notifier).selectTeam(team);
  }
}
