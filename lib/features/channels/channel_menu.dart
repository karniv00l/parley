import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/dialog.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';
import 'channel_sheets.dart';

/// Channel actions shared by the header chevron, the header "more" button and
/// the sidebar row context menu.
Future<void> showChannelMenu(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel, {
  RelativeRect? position,
  bool fromSidebar = false,
}) async {
  final workspace = ref.read(workspaceCoordinatorProvider);
  final session = ref.read(sessionControllerProvider);
  final starred = session.isStarred(channel.id);
  final unread = channel.unread || channel.mentionCount > 0;
  final at = position ?? popoverRect(context);
  // A hover-only trigger (sidebar "⋯") unmounts once the pointer enters the
  // menu, so pop and open follow-ups via the navigator's own context.
  final navigator = Navigator.of(context);
  final host = navigator.context;

  ParleyMenuRow row(
    ParleyIconName icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    return ParleyMenuRow(
      item: ParleyMenuItem(
        icon: icon,
        label: label,
        danger: danger,
        onTap: () {
          navigator.pop();
          onTap();
        },
      ),
    );
  }

  await showParleyMenu(
    context: host,
    position: at,
    children: [
      if (fromSidebar)
        unread
            ? row(
                ParleyIconName.check,
                'Mark as read',
                () => workspace.markChannelRead(channel.id),
              )
            : row(
                ParleyIconName.mail,
                'Mark as unread',
                () => workspace.markChannelUnread(channel.id),
              ),
      row(
        starred ? ParleyIconName.starFilled : ParleyIconName.star,
        starred ? 'Remove from favorites' : 'Add to favorites',
        () => workspace.toggleStar(channel.id),
      ),
      row(
        ParleyIconName.mute,
        channel.muted
            ? (channel.isDirect ? 'Unmute conversation' : 'Unmute channel')
            : (channel.isDirect ? 'Mute conversation' : 'Mute channel'),
        () => workspace.toggleMute(channel.id),
      ),
      if (!fromSidebar) ...[
        row(ParleyIconName.info, 'View info', () {
          workspace.setChannelInfo(channel.id);
          workspace.loadBookmarks(channel.id);
        }),
        row(
          ParleyIconName.bell,
          'Notification preferences',
          () => showNotifyPrefs(host, ref, channel),
        ),
        if (!channel.isDm)
          row(
            ParleyIconName.drafts,
            'Edit header',
            () => showEditHeader(host, ref, channel),
          ),
      ],
      const ParleyMenuDivider(),
      row(
        ParleyIconName.folder,
        'Move to…',
        () => showMoveToCategory(host, ref, channel, position: at),
      ),
      row(ParleyIconName.copy, 'Copy link', () async {
        await copyChannelLink(ref, channel);
        workspace.showNotice('Link copied');
      }),
      if (!fromSidebar && !channel.isDirect)
        row(
          ParleyIconName.video,
          'Open in browser',
          () => openCallsInBrowser(ref, channel),
        ),
      if (!fromSidebar && channel.isGm)
        row(
          ParleyIconName.lock,
          'Convert to private channel',
          () => workspace.convertGroupToPrivate(
            channelId: channel.id,
            name: channel.name,
            displayName: channel.displayName,
          ),
        ),
      const ParleyMenuDivider(),
      if (channel.isDirect)
        row(
          ParleyIconName.close,
          'Close conversation',
          () => workspace.closeDirect(channel.id),
        )
      else
        row(
          ParleyIconName.leave,
          'Leave channel',
          () => _confirmLeave(host, ref, channel),
          danger: true,
        ),
      if (!fromSidebar && !channel.isDirect)
        row(
          ParleyIconName.trash,
          channel.isDeleted ? 'Unarchive channel' : 'Archive channel',
          () => channel.isDeleted
              ? workspace.restoreChannel(channel.id)
              : _confirmArchive(host, ref, channel),
          danger: !channel.isDeleted,
        ),
    ],
  );
}

Future<void> _confirmLeave(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final workspace = ref.read(workspaceCoordinatorProvider);
  if (!channel.isPrivate) {
    await workspace.leaveChannel(channel.id);
    return;
  }
  final ok = await confirmDanger(
    context,
    title: 'Leave private channel',
    message:
        'Are you sure you want to leave ${channelDisplayName(ref, channel)}? '
        'You must be re-invited to rejoin it.',
    action: 'Leave',
  );
  if (ok) await workspace.leaveChannel(channel.id);
}

Future<void> _confirmArchive(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final ok = await confirmDanger(
    context,
    title: 'Archive channel',
    message:
        'Archiving ${channelDisplayName(ref, channel)} removes it from the '
        'sidebar for everyone. Its contents stay searchable.',
    action: 'Archive',
  );
  if (ok) {
    await ref.read(workspaceCoordinatorProvider).archiveChannel(channel.id);
  }
}

String channelDisplayName(WidgetRef ref, MmChannel channel) {
  final session = ref.read(sessionControllerProvider);
  final me = ref.read(authControllerProvider).session?.user.id;
  return channelLabel(
    channel,
    session.users,
    me,
    memberIds: session.channelMembers[channel.id] ?? const [],
  );
}
