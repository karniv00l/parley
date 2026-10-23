import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/dialog.dart';
import '../../widgets/parley_icon.dart';

class SettingsPanel extends ConsumerWidget {
  const SettingsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final theme = ref.watch(themeControllerProvider);
    final chrome = ref.watch(chromeControllerProvider);
    final session = ref.watch(sessionControllerProvider);
    final user = auth.session?.user;
    return Material(
      color: colors.shadow.withValues(alpha: 0.28),
      child: Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: colors.sidebar,
          child: SizedBox(
            width: 380,
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Settings',
                        style: TextStyle(
                          fontFamily: colors.typography.display,
                          fontSize: 22,
                          color: colors.text,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => ref
                            .read(workspaceCoordinatorProvider)
                            .setSettingsOpen(false),
                        icon: Icon(Icons.close, color: colors.textMuted),
                      ),
                    ],
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        if (user != null) ...[
                          Row(
                            children: [
                              InitialsAvatar(user: user, size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.displayName,
                                      style: TextStyle(
                                        fontFamily: colors.typography.ui,
                                        fontWeight: FontWeight.w600,
                                        color: colors.text,
                                      ),
                                    ),
                                    Text(
                                      '@${user.username}',
                                      style: TextStyle(
                                        fontFamily: colors.typography.ui,
                                        fontSize: 12.5,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ParleySegmented<String>(
                            value: session.ownStatus,
                            options: [
                              for (final status in const [
                                'online',
                                'away',
                                'dnd',
                                'offline',
                              ])
                                (
                                  status,
                                  status == 'dnd'
                                      ? 'DND'
                                      : presenceLabel(status),
                                ),
                            ],
                            onChanged: (status) => ref
                                .read(workspaceCoordinatorProvider)
                                .setOwnStatus(status),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () =>
                                showCustomStatusEditor(context, ref),
                            child: Text(
                              session
                                          .customStatuses[user.id]
                                          ?.text
                                          .isNotEmpty ==
                                      true
                                  ? session.customStatuses[user.id]!.text
                                  : 'Set a custom status',
                            ),
                          ),
                          TextButton(
                            onPressed: () => _editProfile(context, ref),
                            child: const Text('Edit profile'),
                          ),
                        ],
                        _section(colors, 'Server'),
                        Text(
                          auth.session?.demo == true
                              ? 'Preview workspace'
                              : (auth.session?.baseUrl ?? ''),
                          style: TextStyle(
                            fontFamily: colors.typography.mono,
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                        _section(colors, 'Notifications'),
                        _toggle(
                          colors,
                          'Desktop notifications',
                          chrome.desktopNotify
                              ? 'Banners when you are away'
                              : 'Off on this device',
                          chrome.desktopNotify,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDesktopNotify(value),
                        ),
                        _toggle(
                          colors,
                          'Notification sound',
                          'Play a sound with desktop banners',
                          chrome.desktopSound,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(desktopSound: value),
                        ),
                        _toggle(
                          colors,
                          'First name mentions',
                          'Treat your first name as a mention',
                          chrome.firstNameMention,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(firstNameMention: value),
                        ),
                        _toggle(
                          colors,
                          'Channel-wide mentions',
                          '@channel and @here notify you',
                          chrome.channelWideMentions,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(channelWideMentions: value),
                        ),
                        const SizedBox(height: 8),
                        _MentionKeywordsField(initial: chrome.mentionKeywords),
                        _section(colors, 'Display'),
                        _toggle(
                          colors,
                          '24-hour clock',
                          'Show times like 21:30 instead of 9:30 PM',
                          chrome.clock24,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(clock24: value),
                        ),
                        _toggle(
                          colors,
                          'Compact messages',
                          'Tighter timeline spacing',
                          chrome.compact,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(compact: value),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Name format',
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        for (final option in const [
                          ('username', 'Username'),
                          ('nickname_full_name', 'Nickname, then full name'),
                          ('full_name', 'Full name'),
                        ])
                          ListTile(
                            dense: true,
                            title: Text(option.$2),
                            trailing: chrome.nameDisplay == option.$1
                                ? ParleyIcon(
                                    ParleyIconName.check,
                                    size: 16,
                                    color: colors.accent,
                                  )
                                : null,
                            onTap: () => ref
                                .read(workspaceCoordinatorProvider)
                                .setDisplayPref(nameDisplay: option.$1),
                          ),
                        _section(colors, 'Sidebar'),
                        _toggle(
                          colors,
                          'Group unread channels separately',
                          'Pull unread channels into their own section at the top',
                          chrome.groupUnreads,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setGroupUnreads(value),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Direct messages to show',
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        for (final option in const [0, 10, 15, 20, 40])
                          ListTile(
                            dense: true,
                            title: Text(option == 0 ? 'All' : '$option'),
                            trailing: chrome.dmLimit == option
                                ? ParleyIcon(
                                    ParleyIconName.check,
                                    size: 16,
                                    color: colors.accent,
                                  )
                                : null,
                            onTap: () => ref
                                .read(workspaceCoordinatorProvider)
                                .setDmLimit(option),
                          ),
                        _section(colors, 'Advanced'),
                        _toggle(
                          colors,
                          'Send on ⌘Enter',
                          'Enter inserts a new line',
                          chrome.sendOnCtrlEnter,
                          (value) => ref
                              .read(workspaceCoordinatorProvider)
                              .setDisplayPref(sendOnCtrlEnter: value),
                        ),
                        ListTile(
                          dense: true,
                          leading: ParleyIcon(
                            ParleyIconName.keyboard,
                            size: 16,
                            color: colors.textMuted,
                          ),
                          title: const Text('Keyboard shortcuts'),
                          onTap: () {
                            ref
                                .read(workspaceCoordinatorProvider)
                                .setSettingsOpen(false);
                            ref
                                .read(workspaceCoordinatorProvider)
                                .setShortcutsOpen(true);
                          },
                        ),
                        _section(colors, 'Theme'),
                        for (final id in ParleyPaletteId.values)
                          _ThemeTile(
                            id: id,
                            selected: theme == id,
                            onTap: () => ref
                                .read(themeControllerProvider.notifier)
                                .setPalette(id),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      ref
                          .read(workspaceCoordinatorProvider)
                          .setSettingsOpen(false);
                      await ref.read(authControllerProvider.notifier).logout();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.alert,
                      side: BorderSide(
                        color: colors.alert.withValues(alpha: 0.4),
                      ),
                      minimumSize: const Size(double.infinity, 42),
                    ),
                    child: const Text('Log out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(ParleyColors colors, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 10.5,
          letterSpacing: 0.8,
          color: colors.textMuted,
        ),
      ),
    );
  }

  Widget _toggle(
    ParleyColors colors,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.input,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11.5,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeTrackColor: colors.accent,
              activeThumbColor: colors.accentOn,
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final ParleyPaletteId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sample = ParleyColors.of(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? colors.rowActive : colors.input,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? colors.accent : colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: sample.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      id.label,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
                    Text(
                      id.subtitle,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 11.5,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showCustomStatusEditor(BuildContext context, WidgetRef ref) async {
  final me = ref.read(authControllerProvider).session?.user.id;
  final current = ref.read(sessionControllerProvider).customStatuses[me];
  final text = TextEditingController(text: current?.text ?? '');
  void save() {
    Navigator.pop(context);
    final value = text.text.trim();
    final workspace = ref.read(workspaceCoordinatorProvider);
    if (value.isEmpty) {
      workspace.clearCustomStatus();
    } else {
      workspace.setCustomStatus(
        emoji: current == null || current.emoji.isEmpty
            ? 'speech_balloon'
            : current.emoji,
        text: value,
      );
    }
  }

  await showParleyDialog<void>(
    context: context,
    title: 'Custom status',
    subtitle: 'Shown next to your name.',
    child: ParleyField(
      controller: text,
      label: 'Status',
      hint: 'In a meeting',
      autofocus: true,
      onSubmitted: (_) => save(),
    ),
    actions: [
      ParleyGhostButton(
        label: 'Clear',
        onTap: () {
          Navigator.pop(context);
          ref.read(workspaceCoordinatorProvider).clearCustomStatus();
        },
      ),
      ParleyAccentButton(label: 'Save', onTap: save),
    ],
  );
  text.dispose();
}

Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
  final me = ref.read(authControllerProvider).session?.user;
  if (me == null) return;
  final first = TextEditingController(text: me.firstName);
  final last = TextEditingController(text: me.lastName);
  final nick = TextEditingController(text: me.nickname);
  final position = TextEditingController(text: me.position);
  await showParleyDialog<void>(
    context: context,
    title: 'Edit profile',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParleyField(controller: first, label: 'First name', autofocus: true),
        const SizedBox(height: 10),
        ParleyField(controller: last, label: 'Last name'),
        const SizedBox(height: 10),
        ParleyField(controller: nick, label: 'Nickname'),
        const SizedBox(height: 10),
        ParleyField(controller: position, label: 'Position'),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: ParleyGhostButton(
            label: 'Upload photo',
            onTap: () async {
              final picked = await FilePicker.pickFile(type: FileType.image);
              final path = picked?.path;
              if (path != null) {
                await ref.read(workspaceCoordinatorProvider).uploadAvatar(path);
              }
            },
          ),
        ),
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
              .patchProfile(
                firstName: first.text,
                lastName: last.text,
                nickname: nick.text,
                position: position.text,
              );
        },
      ),
    ],
  );
  first.dispose();
  last.dispose();
  nick.dispose();
  position.dispose();
}

class _MentionKeywordsField extends ConsumerStatefulWidget {
  const _MentionKeywordsField({required this.initial});

  final String initial;

  @override
  ConsumerState<_MentionKeywordsField> createState() =>
      _MentionKeywordsFieldState();
}

class _MentionKeywordsFieldState extends ConsumerState<_MentionKeywordsField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _persist() {
    ref
        .read(workspaceCoordinatorProvider)
        .setDisplayPref(mentionKeywords: _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        if (!hasFocus) _persist();
      },
      child: ParleyField(
        controller: _controller,
        label: 'Mention keywords',
        hint: 'comma,separated',
        onSubmitted: (_) => _persist(),
      ),
    );
  }
}
