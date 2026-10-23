import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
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
  final ids = session.channelMembers[channel.id] ?? const <String>[];
  var people = [
    for (final id in ids)
      if (session.users[id] != null) session.users[id]!,
  ];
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
              ParleyChoiceRow(
                leading: ProfileAvatar(user: user, size: 28),
                label: user.displayName,
                subtitle: '@${user.username}',
                trailing: ParleyGhostButton(
                  label: 'Remove',
                  danger: true,
                  onTap: () async {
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
                  label: file.name,
                  subtitle: file.prettySize,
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
    final bookmarks =
        ref.watch(chromeControllerProvider).bookmarks[channel.id] ?? const [];
    return Material(
      color: colors.shadow.withValues(alpha: 0.28),
      child: Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: colors.sidebar,
          child: SizedBox(
            width: 340,
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
              child: ListView(
                children: [
                  Row(
                    children: [
                      Text(
                        channel.title,
                        style: TextStyle(
                          fontFamily: colors.typography.display,
                          fontSize: 20,
                          color: colors.text,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => ref
                            .read(workspaceCoordinatorProvider)
                            .setChannelInfo(null),
                        icon: Icon(Icons.close, color: colors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    channel.purpose.isEmpty
                        ? 'No purpose yet.'
                        : channel.purpose,
                    style: TextStyle(color: colors.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    channel.header.isEmpty ? 'No header yet.' : channel.header,
                    style: TextStyle(color: colors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'BOOKMARKS',
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.8,
                      color: colors.textMuted,
                    ),
                  ),
                  for (final bookmark in bookmarks)
                    ListTile(
                      dense: true,
                      title: Text(bookmark.displayName),
                      onTap: () {
                        if (bookmark.linkUrl.isNotEmpty) {
                          launchUrl(Uri.parse(bookmark.linkUrl));
                        }
                      },
                    ),
                  TextButton(
                    onPressed: () => _addBookmark(context, ref, channel.id),
                    child: const Text('Add bookmark'),
                  ),
                  TextButton(
                    onPressed: () => showMembers(context, ref, channel),
                    child: const Text('Members'),
                  ),
                  TextButton(
                    onPressed: () => showPinned(context, ref, channel),
                    child: const Text('Pinned'),
                  ),
                  TextButton(
                    onPressed: () => showChannelFiles(context, ref, channel),
                    child: const Text('Files'),
                  ),
                  TextButton(
                    onPressed: () => showNotifyPrefs(context, ref, channel),
                    child: const Text('Notifications'),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    return Material(
      color: Colors.black54,
      child: Stack(
        children: [
          GestureDetector(
            onTap: () =>
                ref.read(workspaceCoordinatorProvider).setLightbox(null),
            child: const SizedBox.expand(),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
              child: file.isImage && session != null
                  ? AuthImage(url: session.fileUrl(file.id))
                  : Container(
                      padding: const EdgeInsets.all(24),
                      color: colors.bgRaised,
                      child: Text(
                        file.name,
                        style: TextStyle(color: colors.text),
                      ),
                    ),
            ),
          ),
          Positioned(
            top: 24,
            right: 24,
            child: Row(
              children: [
                IconButton(
                  onPressed: () async {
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Saved ${file.name}')),
                    );
                  },
                  icon: const Icon(Icons.download, color: Colors.white),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(workspaceCoordinatorProvider).setLightbox(null),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
