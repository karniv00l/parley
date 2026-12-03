import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/platform_keys.dart';
import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';
import '../../widgets/unread_badge.dart';
import '../channels/channel_sheets.dart';
import 'post_list_overlay.dart';

class WindowTitleBar extends ConsumerWidget {
  const WindowTitleBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final sess = ref.watch(sessionControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final channel = sess.selectedChannel;
    final members = channel == null
        ? const <String>[]
        : (sess.channelMembers[channel.id] ?? const <String>[]);
    final title = channel == null
        ? ''
        : channelLabel(
            channel,
            sess.users,
            session?.user.id,
            memberIds: members,
          );

    return Container(
      height: ParleySpacing.titleBar,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: colors.rail,
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Row(
        children: [
          if (isMacDesktop) SizedBox(width: ParleySpacing.trafficLights - 14),
          Builder(
            builder: (context) => _WorkspaceChip(
              label: sess.team?.displayName ?? 'Parley',
              onTap: () => _openTeamMenu(context, ref),
            ),
          ),
          const SizedBox(width: 7),
          if (title.isNotEmpty) ...[
            _ChannelTab(label: title),
            const SizedBox(width: 6),
          ],
          HoverIcon(
            icon: ParleyIconName.plus,
            tooltip: 'Jump to',
            size: 26,
            onTap: () =>
                ref.read(workspaceCoordinatorProvider).setSearchOpen(true),
          ),
          const Expanded(child: DragToMoveArea(child: SizedBox.expand())),
          HoverIcon(
            icon: ParleyIconName.chevronLeft,
            tooltip: 'Back',
            size: 26,
            onTap: sess.canGoBack
                ? () => ref.read(workspaceCoordinatorProvider).goBack()
                : () {},
          ),
          HoverIcon(
            icon: ParleyIconName.chevronRight,
            tooltip: 'Forward',
            size: 26,
            onTap: sess.canGoForward
                ? () => ref.read(workspaceCoordinatorProvider).goForward()
                : () {},
          ),
          const SizedBox(width: 2),
          // Builders give each popover its own button as the anchor.
          Builder(
            builder: (context) => _MentionButton(
              onTap: () {
                final me = session?.user;
                showPostListPopover(
                  context: context,
                  ref: ref,
                  title: 'Recent mentions',
                  posts: me == null ? const [] : ref.read(mentionsProvider),
                  refresh: ref
                      .read(workspaceCoordinatorProvider)
                      .loadRecentMentions(),
                  empty: 'No mentions yet.',
                );
              },
              showDot: sess.mentionTotal > 0,
            ),
          ),
          Builder(
            builder: (context) => HoverIcon(
              icon: ParleyIconName.bookmark,
              tooltip: 'Saved messages',
              size: 26,
              onTap: () => showPostListPopover(
                context: context,
                ref: ref,
                title: 'Saved messages',
                posts: ref.read(flaggedPostsProvider),
                refresh: ref
                    .read(workspaceCoordinatorProvider)
                    .loadSavedPosts(),
                empty: 'Nothing saved yet.',
              ),
            ),
          ),
          _DownloadsButton(),
          const SizedBox(width: 8),
          SelfAvatarButton(presenceBorder: colors.rail),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: colors.wash,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ParleyIcon(ParleyIconName.workspace, size: 13, color: colors.text),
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
        color: colors.channelTab,
        borderRadius: BorderRadius.circular(7),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.08),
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

class _MentionButton extends StatefulWidget {
  const _MentionButton({required this.onTap, required this.showDot});

  final VoidCallback onTap;
  final bool showDot;

  @override
  State<_MentionButton> createState() => _MentionButtonState();
}

class _MentionButtonState extends State<_MentionButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: 'Mentions',
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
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
              color: _hover ? colors.wash : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Text(
                  '@',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 14,
                    height: 1,
                    color: colors.textMuted,
                  ),
                ),
                if (widget.showDot)
                  const Positioned(top: 1, right: -1, child: MentionDot()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DownloadsButton extends ConsumerStatefulWidget {
  @override
  ConsumerState<_DownloadsButton> createState() => _DownloadsButtonState();
}

class _DownloadsButtonState extends ConsumerState<_DownloadsButton> {
  @override
  Widget build(BuildContext context) {
    return HoverIcon(
      icon: ParleyIconName.download,
      tooltip: 'Downloads',
      size: 26,
      onTap: () => _open(context),
    );
  }

  Future<void> _open(BuildContext context) async {
    final colors = context.colors;
    final chrome = ref.read(chromeControllerProvider);
    await showParleyPopover(
      context: context,
      position: popoverRect(context, offset: const Offset(-280, 0)),
      width: ParleySpacing.downloads,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Text(
                  'Downloads',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const Spacer(),
                if (chrome.downloads.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      ref.read(workspaceCoordinatorProvider).clearDownloads();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'Clear all',
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: colors.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(height: 1, color: colors.hairline),
          if (chrome.downloads.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
              child: Text(
                'Nothing downloaded this session.',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  color: colors.textMuted,
                ),
              ),
            )
          else
            for (final item in chrome.downloads) _DownloadRow(item: item),
        ],
      ),
    );
  }
}

class _DownloadRow extends StatefulWidget {
  const _DownloadRow({required this.item});

  final DownloadItem item;

  @override
  State<_DownloadRow> createState() => _DownloadRowState();
}

class _DownloadRowState extends State<_DownloadRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: ParleyMotion.wash,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        color: _hover ? colors.wash : Colors.transparent,
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.wash,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: ParleyIcon(
                    widget.item.image
                        ? ParleyIconName.image
                        : ParleyIconName.attach,
                    size: 16,
                    color: colors.textMuted,
                  ),
                ),
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: colors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.bgRaised, width: 2),
                    ),
                    child: ParleyIcon(
                      ParleyIconName.check,
                      size: 8,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.item.prettySize} · Downloaded',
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
      ),
    );
  }
}

Future<void> _openTeamMenu(BuildContext context, WidgetRef ref) async {
  final session = ref.read(sessionControllerProvider);
  await showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      for (final team in session.teams)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.workspace,
            label: team.displayName,
            subtitle: team.id == session.team?.id ? 'Current team' : null,
            onTap: () {
              Navigator.of(context).pop();
              ref.read(workspaceCoordinatorProvider).selectTeam(team);
            },
          ),
        ),
      if (session.teams.length > 1) const ParleyMenuDivider(),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.invite,
          label: 'Invite people',
          subtitle: 'Add or invite people to the team',
          onTap: () {
            Navigator.of(context).pop();
            showInvitePeople(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.settings,
          label: 'Team settings',
          onTap: () {
            Navigator.of(context).pop();
            showTeamSettings(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.members,
          label: 'Manage members',
          onTap: () {
            Navigator.of(context).pop();
            showTeamMembers(context, ref);
          },
        ),
      ),
    ],
  );
}
