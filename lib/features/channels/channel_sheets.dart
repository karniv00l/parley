import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform_keys.dart';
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
import '../../core/links.dart';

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

/// Mattermost's Channel Settings: name, URL, privacy, purpose, header, and
/// archiving.
Future<void> showChannelSettings(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final saved = await showParleyDialog<bool>(
    context: context,
    title: 'Channel settings',
    subtitle: channel.title,
    width: 500,
    child: _ChannelSettingsSheet(channel: channel),
  );
  if (saved == true) {
    ref.read(workspaceCoordinatorProvider).showNotice('Channel updated');
  }
}

class _ChannelSettingsSheet extends ConsumerStatefulWidget {
  const _ChannelSettingsSheet({required this.channel});

  final MmChannel channel;

  @override
  ConsumerState<_ChannelSettingsSheet> createState() =>
      _ChannelSettingsSheetState();
}

class _ChannelSettingsSheetState extends ConsumerState<_ChannelSettingsSheet> {
  late final _displayName = TextEditingController(
    text: widget.channel.displayName,
  );
  late final _name = TextEditingController(text: widget.channel.name);
  late final _purpose = TextEditingController(text: widget.channel.purpose);
  late final _header = TextEditingController(text: widget.channel.header);
  late bool _private = widget.channel.isPrivate;
  bool _editUrl = false;

  @override
  void dispose() {
    _displayName.dispose();
    _name.dispose();
    _purpose.dispose();
    _header.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final channel = widget.channel;
    final workspace = ref.read(workspaceCoordinatorProvider);
    String? changed(TextEditingController c, String old) =>
        c.text.trim() == old ? null : c.text.trim();
    final displayName = changed(_displayName, channel.displayName);
    final name = changed(_name, channel.name);
    final purpose = changed(_purpose, channel.purpose);
    final header = changed(_header, channel.header);
    Navigator.of(context).pop(true);
    if ([displayName, name, purpose, header].any((v) => v != null)) {
      await workspace.patchChannel(
        channelId: channel.id,
        displayName: displayName,
        name: name,
        purpose: purpose,
        header: header,
      );
    }
    if (_private != channel.isPrivate) {
      await workspace.setChannelPrivacy(channel.id, private: _private);
    }
  }

  Future<void> _archive() async {
    final channel = widget.channel;
    final navigator = Navigator.of(context);
    final ok = await confirmDanger(
      context,
      title: 'Archive channel',
      message:
          'Archiving ${channel.title} removes it from the sidebar for '
          'everyone. New messages can\u2019t be posted, but its contents stay '
          'searchable.',
      action: 'Archive',
    );
    if (!ok) return;
    navigator.pop();
    await ref.read(workspaceCoordinatorProvider).archiveChannel(channel.id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final channel = widget.channel;
    final base = ref.read(authControllerProvider).session?.normalizedUrl ?? '';
    final team = ref.read(sessionControllerProvider).team?.name ?? '';
    final caption = TextStyle(
      fontFamily: colors.typography.ui,
      fontSize: 11.5,
      height: 1.4,
      color: colors.textMuted,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ParleyField(controller: _displayName, label: 'Channel name'),
        const SizedBox(height: 6),
        if (_editUrl)
          ParleyField(controller: _name, label: 'URL', hint: 'channel-name')
        else
          Row(
            children: [
              Flexible(
                child: Text(
                  'URL: $base/$team/channels/${_name.text}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption,
                ),
              ),
              const SizedBox(width: 6),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => setState(() => _editUrl = true),
                  child: Text(
                    'Edit',
                    style: caption.copyWith(color: colors.accent),
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (private, label, hint, icon) in const [
              (false, 'Public', 'Anyone can join', ParleyIconName.globe),
              (true, 'Private', 'Only invited members', ParleyIconName.lock),
            ])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: private ? 6 : 0),
                  child: ParleyChoiceRow(
                    leading: ParleyIcon(
                      icon,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    label: label,
                    subtitle: hint,
                    selected: _private == private,
                    onTap: () => setState(() => _private = private),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        ParleyField(
          controller: _purpose,
          label: 'Purpose',
          hint: 'Describe how this channel should be used.',
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        ParleyField(
          controller: _header,
          label: 'Header',
          hint: 'Shown next to the channel name. Markdown links work.',
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (!channel.isDeleted)
              ParleyGhostButton(
                label: 'Archive channel',
                danger: true,
                onTap: _archive,
              ),
            const Spacer(),
            ParleyGhostButton(
              label: 'Cancel',
              onTap: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
            ParleyAccentButton(label: 'Save', onTap: _save),
          ],
        ),
      ],
    );
  }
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
) {
  return showParleyDialog<void>(
    context: context,
    title: 'Members',
    subtitle: channel.title,
    height: 500,
    child: _MembersSheet(channel: channel),
  );
}

class _MembersSheet extends ConsumerStatefulWidget {
  const _MembersSheet({required this.channel});

  final MmChannel channel;

  @override
  ConsumerState<_MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends ConsumerState<_MembersSheet> {
  Map<String, bool>? _roles;
  bool _managing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final roles = await ref
        .read(workspaceCoordinatorProvider)
        .channelMemberRoles(widget.channel.id);
    if (mounted) setState(() => _roles = roles);
  }

  Future<void> _add() async {
    await showAddMembers(context, ref, widget.channel);
    await _load();
  }

  Future<void> _roleMenu(BuildContext anchor, MmUser user, bool admin) {
    final channel = widget.channel;
    final workspace = ref.read(workspaceCoordinatorProvider);
    final navigator = Navigator.of(anchor);
    ParleyMenuRow item(
      String label,
      VoidCallback onTap, {
      bool danger = false,
      bool checked = false,
    }) => ParleyMenuRow(
      item: ParleyMenuItem(
        label: label,
        danger: danger,
        trailing: checked ? ParleyIconName.check : null,
        onTap: () {
          navigator.pop();
          onTap();
        },
      ),
    );
    Future<void> setAdmin(bool value) async {
      if (value == admin) return;
      final ok = await workspace.setChannelAdmin(
        channelId: channel.id,
        userId: user.id,
        admin: value,
      );
      if (ok && mounted) setState(() => _roles = {..._roles!, user.id: value});
    }

    return showParleyMenu(
      context: anchor,
      position: popoverRect(anchor),
      width: 200,
      children: [
        item('Admin', () => setAdmin(true), checked: admin),
        item('Member', () => setAdmin(false), checked: !admin),
        const ParleyMenuDivider(),
        item('Remove from channel', () async {
          final ok = await confirmDanger(
            context,
            title: 'Remove ${user.displayName}?',
            message:
                '${user.displayName} will be removed from ${channel.title} '
                'and lose access to its messages.',
            action: 'Remove',
          );
          if (!ok) return;
          final removed = await workspace.removeChannelMember(
            channelId: channel.id,
            userId: user.id,
          );
          if (removed && mounted) {
            setState(() => _roles = {..._roles!}..remove(user.id));
          }
        }, danger: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final channel = widget.channel;
    final roles = _roles;
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    if (roles == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    // Only channel and system admins manage members, and Mattermost never
    // removes anyone from DMs or Town Square.
    final systemAdmin =
        session.users[me]?.roles.contains('system_admin') ?? false;
    final manageable =
        !channel.isDirect &&
        channel.name != 'town-square' &&
        (roles[me] == true || systemAdmin);
    List<MmUser> people(bool admins) =>
        [
          for (final entry in roles.entries)
            if (entry.value == admins && session.users[entry.key] != null)
              session.users[entry.key]!,
        ]..sort((a, b) {
          if (a.id == me) return -1;
          if (b.id == me) return 1;
          return a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          );
        });
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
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
    Widget person(MmUser user, bool admin) => Builder(
      builder: (rowContext) => ParleyChoiceRow(
        leading: ProfileAvatar(
          user: user,
          size: 28,
          status: user.isBot ? null : session.statuses[user.id],
          presenceBorder: rowContext.colors.bgRaised,
        ),
        label: user.id == me ? '${user.displayName} (you)' : user.displayName,
        subtitle: [
          '@${user.username}',
          if (user.position.isNotEmpty) user.position,
        ].join(' · '),
        onTap: () => showUserProfile(context: rowContext, ref: ref, user: user),
        trailing: _managing && manageable
            ? Builder(
                builder: (anchor) => ParleyGhostButton(
                  label: admin ? 'Admin ▾' : 'Member ▾',
                  onTap: () => _roleMenu(anchor, user, admin),
                ),
              )
            : null,
      ),
    );
    final admins = people(true);
    final members = people(false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              _managing
                  ? 'Managing members'
                  : '${roles.length} member${roles.length == 1 ? '' : 's'}',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const Spacer(),
            if (manageable)
              ParleyGhostButton(
                label: _managing ? 'Done' : 'Manage',
                onTap: () => setState(() => _managing = !_managing),
              ),
            if (!_managing && !channel.isDirect && !channel.isDeleted) ...[
              const SizedBox(width: 8),
              ParleyAccentButton(label: 'Add', onTap: _add),
            ],
          ],
        ),
        Expanded(
          child: ListView(
            children: [
              if (admins.isNotEmpty) ...[
                heading('Channel admins'),
                for (final user in admins) person(user, true),
              ],
              if (members.isNotEmpty) ...[
                heading('Members'),
                for (final user in members) person(user, false),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Mattermost's "Add people to ~channel": search, pick several, add.
Future<void> showAddMembers(
  BuildContext context,
  WidgetRef ref,
  MmChannel channel,
) async {
  final picked = await showParleyDialog<List<String>>(
    context: context,
    title: 'Add people to ${channel.title}',
    height: 480,
    child: _AddMembersSheet(channel: channel),
  );
  if (picked == null || picked.isEmpty) return;
  final workspace = ref.read(workspaceCoordinatorProvider);
  final added = await workspace.addUsersToChannel(channel.id, picked);
  if (added > 0) {
    workspace.showNotice(
      'Added $added ${added == 1 ? 'person' : 'people'} to ${channel.title}',
    );
  }
}

class _AddMembersSheet extends ConsumerStatefulWidget {
  const _AddMembersSheet({required this.channel});

  final MmChannel channel;

  @override
  ConsumerState<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends ConsumerState<_AddMembersSheet> {
  final _query = TextEditingController();
  final _selected = <String, MmUser>{};
  List<MmUser> _results = const [];
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _search();
    // Membership is only kept for the open channel; load it so existing
    // members show "Already in channel".
    ref
        .read(workspaceCoordinatorProvider)
        .channelMemberRoles(widget.channel.id);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), _search);
  }

  Future<void> _search() async {
    final seq = ++_seq;
    final term = _query.text.trim();
    final workspace = ref.read(workspaceCoordinatorProvider);
    final results = term.isEmpty
        ? (ref.read(sessionControllerProvider).users.values.toList()..sort(
            (a, b) => a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            ),
          ))
        : await workspace.searchPeople(term);
    if (!mounted || seq != _seq) return;
    setState(
      () => _results = [
        for (final user in results)
          if (!user.isBot && user.deleteAt == 0) user,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final members = {...?session.channelMembers[widget.channel.id]};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ParleyField(
          controller: _query,
          label: 'Search for people',
          autofocus: true,
          onChanged: _onChanged,
        ),
        if (_selected.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final user in _selected.values)
                InputChip(
                  label: Text(user.displayName),
                  onDeleted: () => setState(() => _selected.remove(user.id)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Expanded(
          child: _results.isEmpty
              ? const _DialogEmpty('No one matches.')
              : ListView(
                  children: [
                    for (final user in _results)
                      Builder(
                        builder: (rowContext) {
                          final already = members.contains(user.id);
                          return Opacity(
                            opacity: already ? 0.6 : 1,
                            child: ParleyChoiceRow(
                              leading: ProfileAvatar(
                                user: user,
                                size: 28,
                                status: session.statuses[user.id],
                                presenceBorder: rowContext.colors.bgRaised,
                              ),
                              label: user.displayName,
                              subtitle: '@${user.username}',
                              selected: _selected.containsKey(user.id),
                              trailing: already
                                  ? Text(
                                      'Already in channel',
                                      style: TextStyle(
                                        fontFamily: colors.typography.ui,
                                        fontSize: 12,
                                        color: colors.textMuted,
                                      ),
                                    )
                                  : null,
                              onTap: already
                                  ? null
                                  : () => setState(() {
                                      if (_selected.remove(user.id) == null) {
                                        _selected[user.id] = user;
                                      }
                                    }),
                            ),
                          );
                        },
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Spacer(),
            ParleyGhostButton(
              label: 'Cancel',
              onTap: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
            if (_selected.isNotEmpty)
              ParleyAccentButton(
                label: 'Add ${_selected.length}',
                onTap: () => Navigator.of(context).pop(_selected.keys.toList()),
              ),
          ],
        ),
      ],
    );
  }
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
  ref.read(workspaceCoordinatorProvider).setChannelFiles(channel.id);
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
  await openExternalLink(
    '${session.normalizedUrl}/${team.name}/channels/${channel.name}',
  );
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

    return _SidePanel(
      onClose: close,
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
              icon: starred ? ParleyIconName.starFilled : ParleyIconName.star,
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
            if (!channel.isDirect && !channel.isDeleted) ...[
              _InfoAction(
                icon: ParleyIconName.invite,
                label: 'Add people',
                onTap: () => showAddMembers(context, ref, channel),
              ),
              const SizedBox(width: 8),
            ],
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
            onEdit: () => showChannelSettings(context, ref, channel),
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
              openExternalLink(bookmark.linkUrl);
            }
          }),
        row(
          ParleyIconName.plus,
          'Add a bookmark',
          () => _addBookmark(context, ref, channel.id),
        ),
      ],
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

/// Right-hand channel panel surface shared by info and files: sidebar-toned
/// sheet with a hairline edge, a light scrim, and click-outside to close.
class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.onClose, required this.children});

  final VoidCallback onClose;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.shadow.withValues(alpha: 0.2),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: 380,
              height: double.infinity,
              decoration: BoxDecoration(
                color: colors.sidebar,
                border: Border(left: BorderSide(color: colors.hairline)),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: 0.35),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChannelFilesPanel extends ConsumerStatefulWidget {
  const ChannelFilesPanel({super.key, required this.channel});

  final MmChannel channel;

  @override
  ConsumerState<ChannelFilesPanel> createState() => _ChannelFilesPanelState();
}

class _ChannelFilesPanelState extends ConsumerState<ChannelFilesPanel> {
  late Future<List<MmFileInfo>> _files;
  final _filter = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChannelFilesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel.id != widget.channel.id) _load();
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _load() {
    _files = ref
        .read(workspaceCoordinatorProvider)
        .loadChannelFiles(widget.channel.id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final workspace = ref.read(workspaceCoordinatorProvider);
    final where = channelLabel(
      widget.channel,
      session.users,
      me,
      memberIds: session.channelMembers[widget.channel.id] ?? const [],
    );
    return _SidePanel(
      onClose: () => workspace.setChannelFiles(null),
      children: [
        Row(
          children: [
            HoverIcon(
              icon: ParleyIconName.chevronLeft,
              tooltip: 'Channel info',
              size: 28,
              onTap: () => workspace.setChannelInfo(widget.channel.id),
            ),
            const SizedBox(width: 4),
            Text(
              'Files',
              style: TextStyle(
                fontFamily: colors.typography.display,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                where,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  color: colors.textMuted,
                ),
              ),
            ),
            HoverIcon(
              icon: ParleyIconName.close,
              tooltip: 'Close',
              size: 28,
              onTap: () => workspace.setChannelFiles(null),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: colors.wash,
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
              Expanded(
                child: TextField(
                  controller: _filter,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13,
                    color: colors.text,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Filter files',
                    hintStyle: TextStyle(color: colors.textMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text(
            'RECENT FILES',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.84,
              color: colors.textMuted,
            ),
          ),
        ),
        FutureBuilder<List<MmFileInfo>>(
          future: _files,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final needle = _filter.text.trim().toLowerCase();
            final files = [
              for (final file in snapshot.data ?? const <MmFileInfo>[])
                if (needle.isEmpty || file.name.toLowerCase().contains(needle))
                  file,
            ];
            if (files.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  needle.isEmpty
                      ? 'No files shared yet.'
                      : 'No matching files.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    color: colors.textMuted,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final file in files)
                  _FileCard(
                    file: file,
                    where: where,
                    onTap: () => workspace.setLightbox(file),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FileCard extends ConsumerStatefulWidget {
  const _FileCard({
    required this.file,
    required this.where,
    required this.onTap,
  });

  final MmFileInfo file;
  final String where;
  final VoidCallback onTap;

  @override
  ConsumerState<_FileCard> createState() => _FileCardState();
}

class _FileCardState extends ConsumerState<_FileCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clock24 = ref.watch(
      chromeControllerProvider.select((s) => s.prefs.clock24),
    );
    final file = widget.file;
    final at = file.createAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(file.createAt)
        : null;
    final when = at == null
        ? ''
        : '${dayLabel(at)} at ${clockTime(at, clock24: clock24)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: ParleyMotion.wash,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _hover ? colors.washHover : colors.wash,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.hairline),
            ),
            child: Row(
              children: [
                _FileThumb(file: file),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.text,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.input,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                widget.where,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: colors.typography.ui,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            [
                              file.prettySize,
                              if (when.isNotEmpty) when,
                            ].join('  ·  '),
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 11.5,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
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
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.input,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ParleyIcon(ParleyIconName.file, size: 18, color: colors.textMuted),
    );
    if (!file.isImage || session == null || session.demo) return icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 44,
        height: 44,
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
            padding: EdgeInsets.fromLTRB(
              isMacDesktop ? ParleySpacing.trafficLights : 12,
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
