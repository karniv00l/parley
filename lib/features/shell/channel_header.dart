import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../channels/channel_menu.dart';
import '../channels/channel_sheets.dart';

class ChannelHeader extends ConsumerWidget {
  const ChannelHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final connection = ref.watch(connectionControllerProvider);
    final channel = session.selectedChannel;
    final me = ref.watch(authControllerProvider).session?.user.id;
    final members = channel == null
        ? const <String>[]
        : (session.channelMembers[channel.id] ?? const <String>[]);
    final peer = dmPeer(channel, session.users, me, memberIds: members);
    final title = channel == null
        ? 'Select a channel'
        : channelLabel(channel, session.users, me, memberIds: members);
    final people = <MmUser>[
      for (final id in members)
        if (session.users[id] != null) session.users[id]!,
    ];
    final shown = channel?.isDm == true
        ? const <MmUser>[]
        : people.take(2).toList();
    final extra = channel?.isDm == true ? 0 : people.length - shown.length;
    final starred = channel != null && session.isStarred(channel.id);
    final stats = channel == null ? null : session.statsFor(channel.id);
    final memberCount = stats?.memberCount ?? people.length;
    final bookmarks = channel == null
        ? const <MmChannelBookmark>[]
        : (ref.watch(chromeControllerProvider).bookmarks[channel.id] ??
              const []);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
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
                      .read(workspaceCoordinatorProvider)
                      .toggleStar(channel.id),
                ),
              if (peer != null) ...[
                ProfileAvatar(
                  user: peer,
                  size: 26,
                  radius: 9,
                  status: peer.isBot ? null : session.statuses[peer.id],
                  presenceBorder: colors.bg,
                ),
                const SizedBox(width: 9),
              ] else if (channel != null && !channel.isDirect) ...[
                ChannelGlyph(
                  channel: channel,
                  size: 14,
                  color: colors.textMuted,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Builder(
                        builder: (context) => GestureDetector(
                          onTap: channel == null
                              ? null
                              : () => showChannelMenu(context, ref, channel),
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
                      GestureDetector(
                        onTap: () => showPinned(context, ref, channel),
                        child: _HeaderStat(
                          icon: ParleyIconName.pin,
                          value: '${stats.pinnedCount}',
                          tooltip: stats.pinnedCount == 1
                              ? '1 pinned post'
                              : '${stats.pinnedCount} pinned posts',
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => showChannelFiles(context, ref, channel),
                        child: _HeaderStat(
                          icon: ParleyIconName.file,
                          value: '${stats.filesCount}',
                          tooltip: stats.filesCount == 1
                              ? '1 file'
                              : '${stats.filesCount} files',
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => showMembers(context, ref, channel),
                        child: _HeaderStat(
                          icon: ParleyIconName.members,
                          value: '$memberCount',
                          tooltip: memberCount == 1
                              ? '1 member'
                              : '$memberCount members',
                        ),
                      ),
                    ] else if (channel != null &&
                        !channel.isDm &&
                        people.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      _HeaderStat(
                        icon: ParleyIconName.members,
                        value: '${people.length}',
                        tooltip: people.length == 1
                            ? '1 member'
                            : '${people.length} members',
                      ),
                    ],
                    if (channel != null &&
                        channel.header.trim().isNotEmpty) ...[
                      const SizedBox(width: 14),
                      Expanded(
                        child: _HeaderText(
                          text: channel.header,
                          onTap: () {
                            ref
                                .read(workspaceCoordinatorProvider)
                                .setChannelInfo(channel.id);
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (shown.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => showMembers(context, ref, channel!),
                      child: _MemberStack(shown: shown, extra: extra),
                    ),
                  ),
                ),
              if (channel != null) ...[
                HoverIcon(
                  icon: ParleyIconName.info,
                  tooltip: 'View info',
                  size: 26,
                  onTap: () {
                    ref
                        .read(workspaceCoordinatorProvider)
                        .setChannelInfo(channel.id);
                    ref
                        .read(workspaceCoordinatorProvider)
                        .loadBookmarks(channel.id);
                  },
                ),
                Builder(
                  builder: (context) => HoverIcon(
                    icon: ParleyIconName.more,
                    tooltip: 'Channel options',
                    size: 26,
                    onTap: () => showChannelMenu(context, ref, channel),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (channel != null && bookmarks.isNotEmpty)
          _BookmarksBar(bookmarks: bookmarks),
      ],
    );
  }
}

class _HeaderText extends StatelessWidget {
  const _HeaderText({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final plain = text
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1')
        .replaceAll(RegExp(r'[*_`~]'), '')
        .replaceAll(RegExp(r'\s*\n\s*'), ' ')
        .trim();
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: text,
        waitDuration: const Duration(milliseconds: 500),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Text(
              plain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 12.5,
                height: 1,
                color: colors.textMuted,
              ),
            ),
          ),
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
    // Every disc is the same 28px: a 2px ring in the page colour around a
    // 24px face, so overlaps read as cut-outs. The "+N" face is opaque.
    Widget ring(Widget face) => Container(
      width: 28,
      height: 28,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: colors.bg, shape: BoxShape.circle),
      child: face,
    );
    return HoverSpreadStack(
      childSize: 28,
      restStep: 19,
      hoverStep: 30,
      children: [
        for (final user in shown)
          ring(ProfileAvatar(user: user, size: 24, radius: 12)),
        if (extra > 0)
          ring(
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Color.alphaBlend(colors.washHover, colors.bg),
                shape: BoxShape.circle,
              ),
              child: Text(
                '+$extra',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: colors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BookmarksBar extends StatelessWidget {
  const _BookmarksBar({required this.bookmarks});

  final List<MmChannelBookmark> bookmarks;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final bookmark in bookmarks)
            ActionChip(
              label: Text(bookmark.displayName),
              onPressed: () {
                if (bookmark.linkUrl.isNotEmpty) {
                  // ignore: discarded_futures
                  launchUrl(Uri.parse(bookmark.linkUrl));
                }
              },
            ),
        ],
      ),
    );
  }
}
