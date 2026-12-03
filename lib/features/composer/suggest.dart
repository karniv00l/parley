import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/emoji_picker.dart';

typedef SuggestItem = ({
  String label,
  String? detail,
  String value,
  MmUser? user,
});

class SuggestPanel extends ConsumerStatefulWidget {
  const SuggestPanel({
    super.key,
    required this.kind,
    required this.query,
    required this.onPick,
  });

  final String kind;
  final String query;
  final ValueChanged<String> onPick;

  @override
  ConsumerState<SuggestPanel> createState() => SuggestPanelState();
}

class SuggestPanelState extends ConsumerState<SuggestPanel> {
  List<SuggestItem> _items = const [];
  int _selected = 0;
  int _generation = 0;
  final _scroll = ScrollController();

  bool get hasItems => _items.isNotEmpty;

  /// Moves the keyboard highlight; wraps at both ends.
  void move(int delta) {
    if (_items.isEmpty) return;
    setState(() {
      _selected = (_selected + delta) % _items.length;
      if (_selected < 0) _selected += _items.length;
    });
    _reveal();
  }

  /// Inserts the highlighted item. Returns false when there is nothing to pick.
  bool pickSelected() {
    if (_items.isEmpty) return false;
    widget.onPick(_items[_selected.clamp(0, _items.length - 1)].value);
    return true;
  }

  void _reveal() {
    if (!_scroll.hasClients) return;
    const rowHeight = 34.0;
    final top = _selected * rowHeight;
    final view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + rowHeight > _scroll.offset + view) {
      _scroll.jumpTo(top + rowHeight - view);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SuggestPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind || oldWidget.query != widget.query) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final workspace = ref.read(workspaceCoordinatorProvider);
    final chrome = ref.read(chromeControllerProvider);
    final query = widget.query.toLowerCase();
    final items = <SuggestItem>[];
    switch (widget.kind) {
      case '@':
        int rank(MmUser user) {
          if (user.username.toLowerCase().startsWith(query)) return 0;
          final names = [user.firstName, user.lastName, user.nickname];
          if (names.any((n) => n.toLowerCase().startsWith(query))) return 1;
          return 2;
        }

        final users = [...await workspace.suggestUsers(widget.query)]
          ..sort((a, b) {
            final byRank = rank(a).compareTo(rank(b));
            if (byRank != 0) return byRank;
            return a.username.compareTo(b.username);
          });
        items.addAll([
          for (final user in users)
            (
              label: '@${user.username}',
              detail: [
                if (user.fullName.isNotEmpty) user.fullName,
                if (user.nickname.isNotEmpty) '(${user.nickname})',
              ].join(' '),
              value: '@${user.username} ',
              user: user,
            ),
        ]);
        for (final special in const [
          ('here', 'Notifies everyone online in this channel'),
          ('channel', 'Notifies everyone in this channel'),
          ('all', 'Notifies everyone in this channel'),
        ]) {
          if (special.$1.startsWith(query)) {
            items.add((
              label: '@${special.$1}',
              detail: special.$2,
              value: '@${special.$1} ',
              user: null,
            ));
          }
        }
      case '~':
        final channels = await workspace.suggestChannels(widget.query);
        items.addAll([
          for (final channel in channels)
            (
              label: channel.title,
              detail: '~${channel.name}',
              value: '~${channel.name} ',
              user: null,
            ),
        ]);
      case ':':
        items.addAll([
          for (final emoji in emojiChoicesFor(widget.query).take(12))
            (
              label: '${emoji.glyph}  :${emoji.name}:',
              detail: null,
              value: '${emoji.glyph} ',
              user: null,
            ),
        ]);
      case '/':
        const builtIn = [
          ('away', 'Set your status to away'),
          ('code', 'Display text as a code block'),
          ('dnd', 'Do not disturb'),
          ('header', 'Edit the channel header'),
          ('invite', 'Invite a user to the channel'),
          ('join', 'Join an open channel'),
          ('leave', 'Leave the current channel'),
          ('logout', 'Log out'),
          ('me', 'Do an action'),
          ('msg', 'Send a direct message'),
          ('mute', 'Mute the current channel'),
          ('offline', 'Set your status to offline'),
          ('online', 'Set your status to online'),
          ('purpose', 'Edit the channel purpose'),
          ('rename', 'Rename the channel'),
          ('search', 'Search messages'),
          ('settings', 'Open settings'),
          ('shortcuts', 'Keyboard shortcuts'),
          ('shrug', r'Append ¯\_(ツ)_/¯'),
          ('status', 'Set a custom status'),
        ];
        items.addAll([
          for (final (trigger, hint) in builtIn)
            if (trigger.startsWith(query))
              (
                label: '/$trigger',
                detail: hint,
                value: '/$trigger ',
                user: null,
              ),
          for (final command in chrome.commands)
            if (command.trigger.startsWith(query))
              (
                label: '/${command.trigger}',
                detail: command.autoCompleteHint,
                value: '/${command.trigger} ',
                user: null,
              ),
        ]);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _items = items.take(20).toList();
      _selected = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_items.isEmpty) return const SizedBox.shrink();
    return Material(
      color: colors.bgRaised,
      elevation: 8,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 248),
        child: ListView.builder(
          controller: _scroll,
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemExtent: 34,
          itemCount: _items.length,
          itemBuilder: (context, index) {
            final item = _items[index];
            final selected = index == _selected;
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _selected = index),
              child: GestureDetector(
                onTap: () => widget.onPick(item.value),
                child: Container(
                  color: selected ? colors.wash : Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      if (item.user != null) ...[
                        InitialsAvatar(user: item.user!, size: 20, radius: 10),
                        const SizedBox(width: 9),
                      ],
                      Text(
                        item.label,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colors.text,
                        ),
                      ),
                      if (item.detail != null && item.detail!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.detail!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ] else
                        const Spacer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
