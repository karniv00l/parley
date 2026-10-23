import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/dialog.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';
import '../profile/user_profile_popover.dart';
import '../shell/post_list_overlay.dart';

Future<void> showCreateChannel(BuildContext context, WidgetRef ref) async {
  final name = TextEditingController();
  final purpose = TextEditingController();
  var type = 'O';
  await showParleyDialog<void>(
    context: context,
    title: 'Create channel',
    subtitle: 'Public or private, with an optional purpose.',
    child: StatefulBuilder(
      builder: (context, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ParleyField(
              controller: name,
              label: 'Name',
              hint: 'design-review',
              autofocus: true,
            ),
            const SizedBox(height: 10),
            ParleyField(
              controller: purpose,
              label: 'Purpose',
              hint: 'What this channel is for',
            ),
            const SizedBox(height: 14),
            ParleySegmented<String>(
              value: type,
              options: const [('O', 'Public'), ('P', 'Private')],
              onChanged: (next) => setState(() => type = next),
            ),
          ],
        );
      },
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Create',
        onTap: () {
          Navigator.pop(context);
          ref
              .read(workspaceCoordinatorProvider)
              .createChannel(
                displayName: name.text.trim(),
                type: type,
                purpose: purpose.text.trim(),
              );
        },
      ),
    ],
  );
  name.dispose();
  purpose.dispose();
}

Future<void> showBrowseChannels(BuildContext context, WidgetRef ref) async {
  final channels = await ref
      .read(workspaceCoordinatorProvider)
      .browseJoinable();
  if (!context.mounted) return;
  await showParleyDialog<void>(
    context: context,
    title: 'Browse channels',
    subtitle: 'Join a public channel on this team.',
    height: 460,
    child: channels.isEmpty
        ? const _DialogEmpty('No channels to join.')
        : ListView(
            children: [
              for (final channel in channels)
                ParleyChoiceRow(
                  label: channel.title,
                  subtitle: channel.purpose.isEmpty
                      ? 'Public channel'
                      : channel.purpose,
                  trailing: ParleyGhostButton(
                    label: 'Join',
                    onTap: () {
                      Navigator.pop(context);
                      ref
                          .read(workspaceCoordinatorProvider)
                          .joinChannel(channel);
                    },
                  ),
                ),
            ],
          ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
    ],
  );
}

Future<void> showOpenDirect(BuildContext context, WidgetRef ref) async {
  final users = ref.read(sessionControllerProvider).users.values.toList();
  if (!context.mounted) return;
  final selected = <String>{};
  await showParleyDialog<void>(
    context: context,
    title: 'Message someone',
    subtitle: 'Pick one person for a DM, or several for a group.',
    height: 460,
    child: StatefulBuilder(
      builder: (context, setState) {
        return ListView(
          children: [
            for (final user in users)
              ParleyCheckRow(
                label: user.displayName,
                value: selected.contains(user.id),
                onChanged: (on) => setState(() {
                  if (on) {
                    selected.add(user.id);
                  } else {
                    selected.remove(user.id);
                  }
                }),
              ),
          ],
        );
      },
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Start',
        onTap: () {
          Navigator.pop(context);
          if (selected.length == 1) {
            ref.read(workspaceCoordinatorProvider).openDirect(selected.first);
          } else if (selected.length > 1) {
            ref
                .read(workspaceCoordinatorProvider)
                .createGroup(selected.toList());
          }
        },
      ),
    ],
  );
}

Future<void> showEditHeader(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final header = TextEditingController(text: channel.header);
  final purpose = TextEditingController(text: channel.purpose);
  final displayName = TextEditingController(text: channel.displayName);
  final name = TextEditingController(text: channel.name);
  await showParleyDialog<void>(
    context: context,
    title: 'Edit channel',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParleyField(
          controller: displayName,
          label: 'Display name',
          autofocus: true,
        ),
        const SizedBox(height: 10),
        ParleyField(controller: name, label: 'URL name'),
        const SizedBox(height: 10),
        ParleyField(controller: purpose, label: 'Purpose'),
        const SizedBox(height: 10),
        ParleyField(controller: header, label: 'Header', maxLines: 3),
      ],
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Save',
        onTap: () {
          Navigator.pop(context);
          ref
              .read(workspaceCoordinatorProvider)
              .patchChannel(
                channelId: channel.id,
                header: header.text,
                purpose: purpose.text,
                displayName: displayName.text,
                name: name.text,
              );
        },
      ),
    ],
  );
  header.dispose();
  purpose.dispose();
  displayName.dispose();
  name.dispose();
}

Future<void> showMoveToCategory(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel, {
  RelativeRect? position,
}) async {
  final categories = ref.read(sessionControllerProvider).categories;
  await showParleyMenu(
    context: context,
    position: position ?? popoverRect(context),
    children: [
      for (final category in categories)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: category.channelIds.contains(channel.id)
                ? ParleyIconName.check
                : ParleyIconName.folder,
            label: category.label,
            onTap: () {
              Navigator.of(context).pop();
              ref
                  .read(workspaceCoordinatorProvider)
                  .moveChannelToCategory(channel.id, category.id);
            },
          ),
        ),
    ],
  );
}

Future<void> showNotifyPrefs(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  var desktop = channel.muted ? 'mention' : 'all';
  var ignore = false;
  await showParleyDialog<void>(
    context: context,
    title: 'Notification preferences',
    subtitle: 'How this channel should notify you.',
    child: StatefulBuilder(
      builder: (context, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in const [
              ('all', 'All activity'),
              ('mention', 'Mentions only'),
              ('none', 'Nothing'),
            ])
              ParleyChoiceRow(
                label: option.$2,
                selected: desktop == option.$1,
                onTap: () => setState(() => desktop = option.$1),
              ),
            const SizedBox(height: 6),
            ParleyCheckRow(
              label: 'Ignore @channel and @here',
              value: ignore,
              onChanged: (v) => setState(() => ignore = v),
            ),
          ],
        );
      },
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Save',
        onTap: () {
          Navigator.pop(context);
          ref
              .read(workspaceCoordinatorProvider)
              .setChannelNotify(
                channelId: channel.id,
                desktop: desktop,
                ignoreMentions: ignore,
              );
        },
      ),
    ],
  );
}

Future<void> showMembers(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final session = ref.read(sessionControllerProvider);
  final me = ref.read(authControllerProvider).session?.user.id;
  final ids = session.channelMembers[channel.id] ?? const <String>[];
  var people =
      [
        for (final id in ids)
          if (session.users[id] != null) session.users[id]!,
      ]..sort((a, b) {
        if (a.id == me) return -1;
        if (b.id == me) return 1;
        return a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
      });
  // Mattermost never lets anyone be removed from DMs or the default channel;
  // leaving yourself goes through "Leave channel".
  final removable = !channel.isDirect && channel.name != 'town-square';
  await showParleyDialog<void>(
    context: context,
    title: '${people.length} members',
    height: 460,
    child: StatefulBuilder(
      builder: (context, setState) {
        if (people.isEmpty) return const _DialogEmpty('No members yet.');
        return ListView(
          children: [
            for (final user in people)
              Builder(
                builder: (rowContext) => ParleyChoiceRow(
                  leading: ProfileAvatar(
                    user: user,
                    size: 28,
                    status: user.isBot ? null : session.statuses[user.id],
                    presenceBorder: rowContext.colors.bgRaised,
                  ),
                  label: user.id == me
                      ? '${user.displayName} (you)'
                      : user.displayName,
                  subtitle: [
                    '@${user.username}',
                    if (user.position.isNotEmpty) user.position,
                  ].join(' · '),
                  onTap: () => showUserProfile(
                    context: rowContext,
                    ref: ref,
                    user: user,
                  ),
                  trailing: !removable || user.id == me
                      ? null
                      : ParleyGhostButton(
                          label: 'Remove',
                          danger: true,
                          onTap: () async {
                            final ok = await confirmDanger(
                              context,
                              title: 'Remove ${user.displayName}?',
                              message:
                                  '${user.displayName} will be removed from '
                                  '${channel.title} and lose access to its '
                                  'messages.',
                              action: 'Remove',
                            );
                            if (!ok) return;
                            final removed = await ref
                                .read(workspaceCoordinatorProvider)
                                .removeChannelMember(
                                  channelId: channel.id,
                                  userId: user.id,
                                );
                            if (!removed) return;
                            setState(
                              () => people = [
                                for (final person in people)
                                  if (person.id != user.id) person,
                              ],
                            );
                          },
                        ),
                ),
              ),
          ],
        );
      },
    ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
    ],
  );
}

Future<void> showPinned(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final posts = await ref
      .read(workspaceCoordinatorProvider)
      .loadPinned(channel.id);
  if (!context.mounted) return;
  await showPostListPopover(
    context: context,
    ref: ref,
    title: 'Pinned posts',
    posts: posts,
    empty: 'No pinned posts.',
  );
}

Future<void> showChannelFiles(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final files = await ref
      .read(workspaceCoordinatorProvider)
      .loadChannelFiles(channel.id);
  if (!context.mounted) return;
  await showParleyDialog<void>(
    context: context,
    title: 'Files',
    height: 460,
    child: files.isEmpty
        ? const _DialogEmpty('No files yet.')
        : ListView(
            children: [
              for (final file in files)
                ParleyChoiceRow(
                  leading: _FileThumb(file: file),
                  label: file.name,
                  subtitle: [
                    file.prettySize,
                    if (file.createAt > 0)
                      fullTimestamp(
                        DateTime.fromMillisecondsSinceEpoch(file.createAt),
                        clock24: ref.read(chromeControllerProvider).clock24,
                      ),
                  ].join('  ·  '),
                  onTap: () {
                    Navigator.pop(context);
                    ref.read(workspaceCoordinatorProvider).setLightbox(file);
                  },
                ),
            ],
          ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
    ],
  );
}

Future<void> showInvitePeople(BuildContext context, WidgetRef ref) async {
  final emails = TextEditingController();
  await showParleyDialog<void>(
    context: context,
    title: 'Invite people',
    subtitle: 'Add teammates by email. Separate several with commas.',
    child: ParleyField(
      controller: emails,
      label: 'Emails',
      hint: 'a@acme.com, b@acme.com',
      autofocus: true,
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Invite',
        onTap: () {
          Navigator.pop(context);
          ref.read(workspaceCoordinatorProvider).invitePeople([
            for (final part in emails.text.split(RegExp(r'[,;\s]+')))
              if (part.contains('@')) part.trim(),
          ]);
        },
      ),
    ],
  );
  emails.dispose();
}

Future<void> showTeamMembers(BuildContext context, WidgetRef ref) async {
  final users = await ref.read(workspaceCoordinatorProvider).loadTeamMembers();
  if (!context.mounted) return;
  await showParleyDialog<void>(
    context: context,
    title: 'Team members',
    height: 460,
    child: users.isEmpty
        ? const _DialogEmpty('No members yet.')
        : ListView(
            children: [
              for (final user in users)
                ParleyChoiceRow(
                  leading: ProfileAvatar(user: user, size: 28),
                  label: user.displayName,
                  subtitle: '@${user.username}',
                ),
            ],
          ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
    ],
  );
}

Future<void> showTeamSettings(BuildContext context, WidgetRef ref) async {
  final team = ref.read(sessionControllerProvider).team;
  if (team == null) return;
  final name = TextEditingController(text: team.displayName);
  final description = TextEditingController(text: team.description);
  await showParleyDialog<void>(
    context: context,
    title: 'Team settings',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParleyField(controller: name, label: 'Display name', autofocus: true),
        const SizedBox(height: 10),
        ParleyField(controller: description, label: 'Description'),
      ],
    ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(
        label: 'Save',
        onTap: () async {
          await ref
              .read(workspaceCoordinatorProvider)
              .patchCurrentTeam(
                displayName: name.text.trim(),
                description: description.text.trim(),
              );
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
  name.dispose();
  description.dispose();
}

Future<void> showJoinTeam(BuildContext context, WidgetRef ref) async {
  final teams = await ref.read(workspaceCoordinatorProvider).browseTeams();
  final known = {
    for (final t in ref.read(sessionControllerProvider).teams) t.id,
  };
  if (!context.mounted) return;
  await showParleyDialog<void>(
    context: context,
    title: 'Join a team',
    height: 420,
    child: teams.where((t) => !known.contains(t.id)).isEmpty
        ? const _DialogEmpty('No other teams to join.')
        : ListView(
            children: [
              for (final team in teams)
                if (!known.contains(team.id))
                  ParleyChoiceRow(
                    label: team.displayName,
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(workspaceCoordinatorProvider).joinTeam(team);
                    },
                  ),
            ],
          ),
    actions: [
      ParleyGhostButton(label: 'Close', onTap: () => Navigator.pop(context)),
    ],
  );
}

Future<void> showPlusMenu(BuildContext context, WidgetRef ref) {
  return showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.plus,
          label: 'Create channel',
          onTap: () {
            Navigator.pop(context);
            showCreateChannel(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.search,
          label: 'Browse channels',
          onTap: () {
            Navigator.pop(context);
            showBrowseChannels(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.mail,
          label: 'Message someone',
          onTap: () {
            Navigator.pop(context);
            showOpenDirect(context, ref);
          },
        ),
      ),
    ],
  );
}

Future<void> copyChannelLink(WidgetRef ref, MmChannel channel) async {
  final session = ref.read(authControllerProvider).session;
  final team = ref.read(sessionControllerProvider).team;
  if (session == null || team == null) return;
  await Clipboard.setData(
    ClipboardData(
      text: '${session.normalizedUrl}/${team.name}/channels/${channel.name}',
    ),
  );
}

Future<void> openCallsInBrowser(WidgetRef ref, MmChannel channel) async {
  final session = ref.read(authControllerProvider).session;
  final team = ref.read(sessionControllerProvider).team;
  if (session == null || team == null) return;
  final uri = Uri.parse(
    '${session.normalizedUrl}/${team.name}/channels/${channel.name}',
  );
  await launchUrl(uri);
}

class ChannelInfoPanel extends ConsumerWidget {
  const ChannelInfoPanel({super.key, required this.channel});

  final MmChannel channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final workspace = ref.read(workspaceCoordinatorProvider);
    final bookmarks =
        ref.watch(chromeControllerProvider).bookmarks[channel.id] ?? const [];
    final members = session.channelMembers[channel.id] ?? const <String>[];
    final title = channelLabel(channel, session.users, me, memberIds: members);
    final peer = dmPeer(channel, session.users, me, memberIds: members);
    final stats = session.statsFor(channel.id);
    final starred = session.isStarred(channel.id);
    final kind = channel.isDm
        ? (peer == null ? 'Direct message' : '@${peer.username}')
        : channel.isGm
        ? 'Group message'
        : channel.isPrivate
        ? 'Private channel'
        : 'Public channel';
    void close() => workspace.setChannelInfo(null);

    Widget section(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.84,
          color: colors.textMuted,
        ),
      ),
    );

    Widget row(
      ParleyIconName icon,
      String label,
      VoidCallback onTap, {
      String? count,
    }) => ParleyMenuRow(
      item: ParleyMenuItem(
        icon: icon,
        label: count == null ? label : '$label  ·  $count',
        onTap: onTap,
      ),
    );

    return Material(
      color: colors.shadow.withValues(alpha: 0.28),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: close,
        child: Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: 360,
              height: double.infinity,
              decoration: BoxDecoration(
                color: colors.sidebar,
                border: Border(left: BorderSide(color: colors.hairline)),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
                children: [
                  Row(
                    children: [
                      if (peer != null)
                        InitialsAvatar(user: peer, size: 36, radius: 18)
                      else
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.wash,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ChannelGlyph(channel: channel, size: 16),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: colors.typography.display,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: colors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              kind,
                              style: TextStyle(
                                fontFamily: colors.typography.ui,
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      HoverIcon(
                        icon: ParleyIconName.close,
                        tooltip: 'Close',
                        size: 28,
                        onTap: close,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _InfoAction(
                        icon: starred
                            ? ParleyIconName.starFilled
                            : ParleyIconName.star,
                        label: starred ? 'Favorited' : 'Favorite',
                        active: starred,
                        onTap: () => workspace.toggleStar(channel.id),
                      ),
                      const SizedBox(width: 8),
                      _InfoAction(
                        icon: ParleyIconName.mute,
                        label: channel.muted ? 'Muted' : 'Mute',
                        active: channel.muted,
                        onTap: () => workspace.toggleMute(channel.id),
                      ),
                      const SizedBox(width: 8),
                      _InfoAction(
                        icon: ParleyIconName.copy,
                        label: 'Copy link',
                        onTap: () async {
                          await copyChannelLink(ref, channel);
                          workspace.showNotice('Link copied');
                        },
                      ),
                    ],
                  ),
                  if (!channel.isDirect) ...[
                    section('About'),
                    _InfoText(
                      label: 'Purpose',
                      text: channel.purpose,
                      empty: 'No purpose set',
                    ),
                    const SizedBox(height: 10),
                    _InfoText(
                      label: 'Header',
                      text: channel.header,
                      empty: 'No header set',
                      onEdit: () => showEditHeader(context, ref, channel),
                    ),
                  ] else if (channel.header.trim().isNotEmpty) ...[
                    section('Header'),
                    _InfoText(label: '', text: channel.header, empty: ''),
                  ],
                  section(channel.isDirect ? 'Conversation' : 'Channel'),
                  if (!channel.isDm)
                    row(
                      ParleyIconName.members,
                      'Members',
                      () => showMembers(context, ref, channel),
                      count: '${stats?.memberCount ?? members.length}',
                    ),
                  row(
                    ParleyIconName.pin,
                    'Pinned messages',
                    () => showPinned(context, ref, channel),
                    count: stats == null ? null : '${stats.pinnedCount}',
                  ),
                  row(
                    ParleyIconName.file,
                    'Files',
                    () => showChannelFiles(context, ref, channel),
                    count: stats == null ? null : '${stats.filesCount}',
                  ),
                  row(
                    ParleyIconName.bell,
                    'Notification preferences',
                    () => showNotifyPrefs(context, ref, channel),
                  ),
                  section('Bookmarks'),
                  for (final bookmark in bookmarks)
                    row(ParleyIconName.link, bookmark.displayName, () {
                      if (bookmark.linkUrl.isNotEmpty) {
                        launchUrl(Uri.parse(bookmark.linkUrl));
                      }
                    }),
                  row(
                    ParleyIconName.plus,
                    'Add a bookmark',
                    () => _addBookmark(context, ref, channel.id),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addBookmark(
    BuildContext context,
    WidgetRef ref,
    String channelId,
  ) async {
    final name = TextEditingController();
    final url = TextEditingController();
    await showParleyDialog<void>(
      context: context,
      title: 'Add bookmark',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParleyField(controller: name, label: 'Title', autofocus: true),
          const SizedBox(height: 10),
          ParleyField(controller: url, label: 'URL', hint: 'https://'),
        ],
      ),
      actions: [
        ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
        ParleyAccentButton(
          label: 'Add',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .addBookmark(
                  channelId: channelId,
                  displayName: name.text,
                  url: url.text,
                );
          },
        ),
      ],
    );
    name.dispose();
    url.dispose();
  }
}

class _InfoAction extends StatelessWidget {
  const _InfoAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final ParleyIconName icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = active ? colors.accent : colors.text;
    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? colors.accentMuted : colors.wash,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                ParleyIcon(icon, size: 16, color: tint),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: tint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoText extends StatelessWidget {
  const _InfoText({
    required this.label,
    required this.text,
    required this.empty,
    this.onEdit,
  });

  final String label;
  final String text;
  final String empty;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final blank = text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
                const Spacer(),
                if (onEdit != null)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onEdit,
                      child: Text(
                        'Edit',
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 12,
                          color: colors.accent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          if (blank)
            Text(
              empty,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: colors.textMuted,
              ),
            )
          else
            MmMarkdown(data: text, compact: true),
        ],
      ),
    );
  }
}

class _FileThumb extends ConsumerWidget {
  const _FileThumb({required this.file});

  final MmFileInfo file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    final icon = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.wash,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ParleyIcon(ParleyIconName.file, size: 18, color: colors.textMuted),
    );
    if (!file.isImage || session == null || session.demo) return icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 40,
        height: 40,
        child: ParleyCachedImage(
          url: session.fileThumbnailUrl(file.id),
          headers: {'Authorization': 'Bearer ${session.token}'},
          fit: BoxFit.cover,
          pending: icon,
          placeholder: icon,
          error: icon,
        ),
      ),
    );
  }
}

class _DialogEmpty extends StatelessWidget {
  const _DialogEmpty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Text(
        text,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 13,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class FileLightbox extends ConsumerWidget {
  const FileLightbox({super.key, required this.file});

  final MmFileInfo file;

  Future<void> _download(WidgetRef ref) async {
    final workspace = ref.read(workspaceCoordinatorProvider);
    final bytes = await workspace.downloadFile(file.id);
    if (bytes == null) return;
    final saved = await FilePicker.saveFile(
      fileName: file.name,
      bytes: Uint8List.fromList(bytes),
    );
    if (saved == null) return;
    workspace.recordDownload(
      DownloadItem(
        id: file.id,
        name: file.name,
        size: file.size,
        image: file.isImage,
      ),
    );
    workspace.showNotice('Saved ${file.name}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    void close() => ref.read(workspaceCoordinatorProvider).setLightbox(null);
    const fg = Color(0xFFF2F2F2);
    Widget body;
    if (file.isImage && session != null && !session.demo) {
      body = InteractiveViewer(
        maxScale: 6,
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: ParleyCachedImage(
              url: session.fileUrl(file.id),
              headers: {'Authorization': 'Bearer ${session.token}'},
              fit: BoxFit.contain,
              pending: const SizedBox.shrink(),
              placeholder: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: const Icon(Icons.broken_image_outlined, color: fg),
            ),
          ),
        ),
      );
    } else {
      body = Center(
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: 320,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.bgRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.hairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ParleyIcon(
                  ParleyIconName.file,
                  size: 36,
                  color: colors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  file.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  file.prettySize,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                ParleyAccentButton(
                  label: 'Download',
                  onTap: () => _download(ref),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Material(
      color: Colors.black.withValues(alpha: 0.88),
      child: Column(
        children: [
          Container(
            height: 56,
            // Clear the macOS traffic lights drawn over the top-left corner.
            padding: const EdgeInsets.fromLTRB(
              ParleySpacing.trafficLights,
              0,
              12,
              0,
            ),
            child: Row(
              children: [
                ParleyIcon(ParleyIconName.file, size: 16, color: fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: file.name,
                      children: [
                        TextSpan(
                          text: '   ${file.prettySize}',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                            color: fg.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
                _LightboxButton(
                  icon: ParleyIconName.download,
                  tooltip: 'Download',
                  onTap: () => _download(ref),
                ),
                _LightboxButton(
                  icon: ParleyIconName.close,
                  tooltip: 'Close  esc',
                  onTap: close,
                ),
              ],
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(40, 8, 40, 40),
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LightboxButton extends StatelessWidget {
  const _LightboxButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final ParleyIconName icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: ParleyIcon(icon, size: 18, color: const Color(0xFFF2F2F2)),
          ),
        ),
      ),
    );
  }
}
