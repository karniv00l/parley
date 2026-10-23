import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/dialog.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';

enum _Tab { profile, notifications, display, sidebar, advanced }

/// Settings window modelled on Mattermost's: the same tabs and options,
/// stored in the user's Mattermost preferences and notification settings.
class SettingsPanel extends ConsumerStatefulWidget {
  const SettingsPanel({super.key});

  @override
  ConsumerState<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends ConsumerState<SettingsPanel> {
  _Tab _tab = _Tab.profile;

  void _close() =>
      ref.read(workspaceCoordinatorProvider).setSettingsOpen(false);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = MediaQuery.sizeOf(context);
    return Material(
      color: colors.shadow.withValues(alpha: 0.35),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _close,
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: (size.width - 48).clamp(560, 860),
              height: (size.height - 64).clamp(420, 700),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.bgRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.hairline),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withValues(
                      alpha: colors.id.isDark ? 0.5 : 0.18,
                    ),
                    blurRadius: 40,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 14, 14),
                      child: Row(
                        children: [
                          Text(
                            'Settings',
                            style: TextStyle(
                              fontFamily: colors.typography.display,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: colors.text,
                            ),
                          ),
                          const Spacer(),
                          HoverIcon(
                            icon: ParleyIconName.close,
                            tooltip: 'Close  esc',
                            size: 30,
                            onTap: _close,
                          ),
                        ],
                      ),
                    ),
                    Container(height: 1, color: colors.hairline),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 200,
                            child: ListView(
                              padding: const EdgeInsets.all(12),
                              children: [
                                for (final tab in _Tab.values)
                                  _TabRow(
                                    tab: tab,
                                    selected: tab == _tab,
                                    onTap: () => setState(() => _tab = tab),
                                  ),
                              ],
                            ),
                          ),
                          Container(width: 1, color: colors.hairline),
                          Expanded(
                            child: ListView(
                              key: ValueKey(_tab),
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                22,
                                28,
                                28,
                              ),
                              children: switch (_tab) {
                                _Tab.profile => _profile(context),
                                _Tab.notifications => _notifications(context),
                                _Tab.display => _display(context),
                                _Tab.sidebar => _sidebar(context),
                                _Tab.advanced => _advanced(context),
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  UserPrefs get _prefs => ref.watch(chromeControllerProvider).prefs;

  void _update(UserPrefs Function(UserPrefs current) fn) =>
      ref.read(workspaceCoordinatorProvider).updatePrefs(fn);

  Map<String, dynamic> get _notify =>
      ref.watch(authControllerProvider).session?.user.notifyProps ?? const {};

  void _setNotify(Map<String, String> changes) =>
      ref.read(workspaceCoordinatorProvider).updateNotifyProps(changes);

  List<Widget> _profile(BuildContext context) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final session = ref.watch(sessionControllerProvider);
    final user = auth.session?.user;
    if (user == null) return const [];
    final custom = session.customStatuses[user.id];
    return [
      const _Heading('Profile'),
      Row(
        children: [
          InitialsAvatar(user: user, size: 56, radius: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName.isEmpty ? user.username : user.fullName,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    '@${user.username}',
                    if (user.position.isNotEmpty) user.position,
                  ].join(' · '),
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12.5,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          ParleyGhostButton(
            label: 'Edit profile',
            onTap: () => _editProfile(context, ref),
          ),
        ],
      ),
      _SettingRow(
        title: 'Status',
        control: SizedBox(
          width: 320,
          child: ParleySegmented<String>(
            value: session.ownStatus,
            options: [
              for (final status in const ['online', 'away', 'dnd', 'offline'])
                (status, status == 'dnd' ? 'DND' : presenceLabel(status)),
            ],
            onChanged: (status) =>
                ref.read(workspaceCoordinatorProvider).setOwnStatus(status),
          ),
        ),
      ),
      _SettingRow(
        title: 'Custom status',
        description: custom == null || custom.isEmpty ? 'Not set' : custom.text,
        control: ParleyGhostButton(
          label: custom == null || custom.isEmpty ? 'Set' : 'Change',
          onTap: () => showCustomStatusEditor(context, ref),
        ),
      ),
      _SettingRow(
        title: 'Server',
        description: auth.session?.demo == true
            ? 'Preview workspace'
            : (auth.session?.baseUrl ?? ''),
        control: ParleyGhostButton(
          label: 'Log out',
          danger: true,
          onTap: () async {
            _close();
            await ref.read(authControllerProvider.notifier).logout();
          },
        ),
      ),
    ];
  }

  List<Widget> _notifications(BuildContext context) {
    final notify = _notify;
    final prefs = _prefs;
    final me = ref.watch(authControllerProvider).session?.user;
    final desktop = '${notify['desktop'] ?? 'mention'}';
    final emailOn = '${notify['email'] ?? 'true'}' != 'false';
    final keys = '${notify['mention_keys'] ?? ''}';
    return [
      const _Heading('Notifications'),
      _SettingRow(
        title: 'Desktop notifications',
        description: 'Banners for new activity while you are elsewhere.',
        control: _Choice<String>(
          value: desktop,
          options: const [
            ('all', 'All new messages'),
            ('mention', 'Mentions, direct messages, and keywords'),
            ('none', 'Nothing'),
          ],
          onChanged: (value) => _setNotify({'desktop': value}),
        ),
      ),
      _SettingRow(
        title: 'Thread replies',
        description: 'Notify me about replies to threads I\u2019m following.',
        control: _Switch(
          value: '${notify['desktop_threads'] ?? 'all'}' == 'all',
          onChanged: (on) =>
              _setNotify({'desktop_threads': on ? 'all' : 'mention'}),
        ),
      ),
      _SettingRow(
        title: 'Notification sound',
        description: 'Play a sound with desktop notifications.',
        control: _Switch(
          value: '${notify['desktop_sound'] ?? 'true'}' != 'false',
          onChanged: (on) => _setNotify({'desktop_sound': '$on'}),
        ),
      ),
      _SettingRow(
        title: 'Email notifications',
        description: 'Email me about mentions and direct messages I miss.',
        control: _Choice<int>(
          value: emailOn ? prefs.emailInterval : 0,
          options: const [
            (30, 'Immediately'),
            (900, 'Every 15 minutes'),
            (3600, 'Every hour'),
            (0, 'Off'),
          ],
          onChanged: (value) {
            _setNotify({'email': '${value != 0}'});
            if (value != 0) _update((p) => p.copyWith(emailInterval: value));
          },
        ),
      ),
      _SettingRow(
        title: 'Auto-follow threads on channel-wide mentions',
        description: 'Follow threads where @channel, @here or @all is used.',
        control: _Switch(
          value: '${notify['channel_auto_follow_threads'] ?? 'off'}' == 'on',
          onChanged: (on) =>
              _setNotify({'channel_auto_follow_threads': on ? 'on' : 'off'}),
        ),
      ),
      const _Heading('Keywords that trigger notifications', small: true),
      _SettingRow(
        title: 'Your first name',
        description: me == null || me.firstName.isEmpty
            ? 'Set a first name in your profile to use this.'
            : '\u201c${me.firstName}\u201d counts as a mention.',
        control: _Switch(
          value: '${notify['first_name'] ?? 'false'}' == 'true',
          onChanged: (on) => _setNotify({'first_name': '$on'}),
        ),
      ),
      _SettingRow(
        title: 'Channel-wide mentions',
        description: '@channel, @all and @here notify you.',
        control: _Switch(
          value: '${notify['channel'] ?? 'true'}' != 'false',
          onChanged: (on) => _setNotify({'channel': '$on'}),
        ),
      ),
      _KeywordsField(
        initial: keys,
        onSave: (value) => _setNotify({'mention_keys': value}),
      ),
      const SizedBox(height: 20),
      _Callout(
        title: 'Troubleshooting notifications',
        body:
            'Not receiving notifications? Send a test notification to all your '
            'devices to check they arrive.',
        action: 'Send a test notification',
        onTap: () =>
            ref.read(workspaceCoordinatorProvider).sendTestNotification(),
      ),
    ];
  }

  List<Widget> _display(BuildContext context) {
    final prefs = _prefs;
    final theme = ref.watch(themeControllerProvider);
    return [
      const _Heading('Display'),
      _SettingRow(
        title: 'Theme',
        control: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in ParleyPaletteId.values)
              _ThemeTile(
                id: id,
                selected: theme == id,
                onTap: () =>
                    ref.read(themeControllerProvider.notifier).setPalette(id),
              ),
          ],
        ),
        stacked: true,
      ),
      _SettingRow(
        title: 'Clock display',
        control: _Choice<bool>(
          value: prefs.clock24,
          options: const [
            (false, '12-hour clock (example: 4:00 PM)'),
            (true, '24-hour clock (example: 16:00)'),
          ],
          onChanged: (value) => _update((p) => p.copyWith(clock24: value)),
        ),
      ),
      _SettingRow(
        title: 'Teammate name display',
        control: _Choice<String>(
          value: prefs.nameFormat,
          options: const [
            ('username', 'Show username'),
            ('nickname_full_name', 'Show nickname if one exists'),
            ('full_name', 'Show first and last name'),
          ],
          onChanged: (value) => _update((p) => p.copyWith(nameFormat: value)),
        ),
      ),
      _SettingRow(
        title: 'Show online availability on profile images',
        control: _Switch(
          value: prefs.showAvailability,
          onChanged: (on) => _update((p) => p.copyWith(showAvailability: on)),
        ),
      ),
      _SettingRow(
        title: 'Website link previews',
        description: 'Show a preview of the first link in a message.',
        control: _Switch(
          value: prefs.linkPreviews,
          onChanged: (on) => _update((p) => p.copyWith(linkPreviews: on)),
        ),
      ),
      _SettingRow(
        title: 'Default appearance of image previews',
        control: _Choice<bool>(
          value: prefs.collapsePreviews,
          options: const [(false, 'Expanded'), (true, 'Collapsed')],
          onChanged: (value) =>
              _update((p) => p.copyWith(collapsePreviews: value)),
        ),
      ),
      _SettingRow(
        title: 'Message display',
        control: _Choice<bool>(
          value: prefs.compact,
          options: const [(false, 'Standard'), (true, 'Compact')],
          onChanged: (value) => _update((p) => p.copyWith(compact: value)),
        ),
      ),
      _SettingRow(
        title: 'Click to open threads',
        description: 'Clicking anywhere on a message opens its thread.',
        control: _Switch(
          value: prefs.clickToReply,
          onChanged: (on) => _update((p) => p.copyWith(clickToReply: on)),
        ),
      ),
      _SettingRow(
        title: 'Channel display',
        control: _Choice<bool>(
          value: prefs.centered,
          options: const [
            (false, 'Full width'),
            (true, 'Fixed width, centered'),
          ],
          onChanged: (value) => _update((p) => p.copyWith(centered: value)),
        ),
      ),
      _SettingRow(
        title: 'Quick reactions on messages',
        description: 'Show one-click reactions when hovering a message.',
        control: _Switch(
          value: prefs.quickReactions,
          onChanged: (on) => _update((p) => p.copyWith(quickReactions: on)),
        ),
      ),
      _SettingRow(
        title: 'Render emoticons as emojis',
        description: 'Turn :) and <3 into emoji.',
        control: _Switch(
          value: prefs.renderEmoticons,
          onChanged: (on) => _update((p) => p.copyWith(renderEmoticons: on)),
        ),
      ),
    ];
  }

  List<Widget> _sidebar(BuildContext context) {
    final prefs = _prefs;
    return [
      const _Heading('Sidebar'),
      _SettingRow(
        title: 'Group unread channels separately',
        control: _Switch(
          value: prefs.groupUnreads,
          onChanged: (on) => _update((p) => p.copyWith(groupUnreads: on)),
        ),
      ),
      _SettingRow(
        title: 'Number of direct messages to show',
        control: _Choice<int>(
          value: prefs.dmLimit,
          options: const [
            (10, '10'),
            (15, '15'),
            (20, '20'),
            (40, '40'),
            (0, 'All'),
          ],
          onChanged: (value) => _update((p) => p.copyWith(dmLimit: value)),
        ),
      ),
    ];
  }

  List<Widget> _advanced(BuildContext context) {
    final prefs = _prefs;
    return [
      const _Heading('Advanced'),
      _SettingRow(
        title: 'Send messages on \u2318+Enter',
        control: _Choice<CtrlEnterMode>(
          value: prefs.ctrlEnter,
          options: const [
            (CtrlEnterMode.all, 'On for all messages'),
            (
              CtrlEnterMode.codeBlocks,
              'On only for code blocks starting with ```',
            ),
            (CtrlEnterMode.off, 'Off'),
          ],
          onChanged: (value) => _update((p) => p.copyWith(ctrlEnter: value)),
        ),
      ),
      _SettingRow(
        title: 'Enable post formatting',
        description: 'Render markdown, links and emoji in messages.',
        control: _Switch(
          value: prefs.formatting,
          onChanged: (on) => _update((p) => p.copyWith(formatting: on)),
        ),
      ),
      _SettingRow(
        title: 'Enable join/leave messages',
        description: 'Show when people join or leave channels.',
        control: _Switch(
          value: prefs.joinLeave,
          onChanged: (on) => _update((p) => p.copyWith(joinLeave: on)),
        ),
      ),
      _SettingRow(
        title: 'Scroll position when viewing an unread channel',
        control: _Choice<bool>(
          value: prefs.scrollToNewest,
          options: const [
            (false, 'Start me where I left off'),
            (true, 'Start me at the newest message'),
          ],
          onChanged: (value) =>
              _update((p) => p.copyWith(scrollToNewest: value)),
        ),
      ),
      _SettingRow(
        title: 'Allow message drafts to sync with the server',
        description: 'Pick up unsent drafts on your other devices.',
        control: _Switch(
          value: prefs.syncDrafts,
          onChanged: (on) => _update((p) => p.copyWith(syncDrafts: on)),
        ),
      ),
      _SettingRow(
        title: 'Keyboard shortcuts',
        control: ParleyGhostButton(
          label: 'Show',
          onTap: () {
            _close();
            ref.read(workspaceCoordinatorProvider).setShortcutsOpen(true);
          },
        ),
      ),
    ];
  }
}

class _TabRow extends StatefulWidget {
  const _TabRow({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabRow> createState() => _TabRowState();
}

class _TabRowState extends State<_TabRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, label) = switch (widget.tab) {
      _Tab.profile => (ParleyIconName.members, 'Profile'),
      _Tab.notifications => (ParleyIconName.bell, 'Notifications'),
      _Tab.display => (ParleyIconName.image, 'Display'),
      _Tab.sidebar => (ParleyIconName.list, 'Sidebar'),
      _Tab.advanced => (ParleyIconName.settings, 'Advanced'),
    };
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: widget.selected
                ? colors.rowActive
                : (_hover ? colors.wash : Colors.transparent),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              ParleyIcon(
                icon,
                size: 15,
                color: widget.selected ? colors.accent : colors.textMuted,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 13.5,
                  fontWeight: widget.selected
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: widget.selected ? colors.text : colors.textIdle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.small = false});

  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(top: small ? 18 : 0, bottom: small ? 4 : 10),
      child: Text(
        small ? text.toUpperCase() : text,
        style: small
            ? TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.84,
                color: colors.textMuted,
              )
            : TextStyle(
                fontFamily: colors.typography.display,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.control,
    this.description,
    this.stacked = false,
  });

  final String title;
  final String? description;
  final Widget control;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: colors.text,
          ),
        ),
        if (description != null && description!.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            description!,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12,
              height: 1.4,
              color: colors.textMuted,
            ),
          ),
        ],
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [text, const SizedBox(height: 12), control],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 16),
                control,
              ],
            ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Switch.adaptive(
      value: value,
      onChanged: onChanged,
      activeTrackColor: colors.accent,
      activeThumbColor: colors.accentOn,
    );
  }
}

/// Compact dropdown: the current option, opening a menu of all options.
class _Choice<T> extends StatefulWidget {
  const _Choice({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  State<_Choice<T>> createState() => _ChoiceState<T>();
}

class _ChoiceState<T> extends State<_Choice<T>> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = widget.options
        .where((o) => o.$1 == widget.value)
        .map((o) => o.$2)
        .firstOrNull;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => showParleyMenu(
          context: context,
          position: popoverRect(context),
          width: 300,
          children: [
            for (final (value, label) in widget.options)
              ParleyMenuRow(
                item: ParleyMenuItem(
                  label: label,
                  trailing: value == widget.value ? ParleyIconName.check : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onChanged(value);
                  },
                ),
              ),
          ],
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 280),
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
          decoration: BoxDecoration(
            color: _hover ? colors.washHover : colors.wash,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: colors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  current ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12.5,
                    color: colors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ParleyIcon(
                ParleyIconName.chevronDown,
                size: 13,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeywordsField extends StatefulWidget {
  const _KeywordsField({required this.initial, required this.onSave});

  final String initial;
  final ValueChanged<String> onSave;

  @override
  State<_KeywordsField> createState() => _KeywordsFieldState();
}

class _KeywordsFieldState extends State<_KeywordsField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .join(',');
    if (value != widget.initial) widget.onSave(value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Focus(
        onFocusChange: (focused) {
          if (!focused) _save();
        },
        child: ParleyField(
          controller: _controller,
          label: 'Other keywords (comma separated, not case sensitive)',
          hint: 'deploy, outage',
          onSubmitted: (_) => _save(),
        ),
      ),
    );
  }
}

class _Callout extends StatelessWidget {
  const _Callout({
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String body;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.wash,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12.5,
              height: 1.45,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ParleyAccentButton(label: action, onTap: onTap),
        ],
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
    return SizedBox(
      width: 220,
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
