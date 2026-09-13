import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../state/providers.dart';
import '../../widgets/emoji_picker.dart';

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
  ConsumerState<SuggestPanel> createState() => _SuggestPanelState();
}

class _SuggestPanelState extends ConsumerState<SuggestPanel> {
  List<({String label, String value})> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SuggestPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind || oldWidget.query != widget.query) {
      _load();
    }
  }

  Future<void> _load() async {
    final workspace = ref.read(workspaceCoordinatorProvider);
    final chrome = ref.read(chromeControllerProvider);
    final items = <({String label, String value})>[];
    switch (widget.kind) {
      case '@':
        items.addAll(const [
          (label: '@channel — notify everyone', value: '@channel '),
          (label: '@here — notify online', value: '@here '),
          (label: '@all — notify everyone', value: '@all '),
        ]);
        final users = await workspace.suggestUsers(widget.query);
        items.addAll([
          for (final user in users)
            (
              label: '@${user.username} · ${user.displayName}',
              value: '@${user.username} ',
            ),
        ]);
      case '#':
        final channels = await workspace.suggestChannels(widget.query);
        items.addAll([
          for (final channel in channels)
            (label: '#${channel.name}', value: '~${channel.name} '),
        ]);
      case ':':
        items.addAll([
          for (final emoji in emojiChoicesFor(widget.query).take(12))
            (
              label: '${emoji.glyph}  :${emoji.name}:',
              value: '${emoji.glyph} ',
            ),
        ]);
      case '/':
        const builtIn = [
          '/join',
          '/leave',
          '/mute',
          '/msg',
          '/invite',
          '/header',
          '/purpose',
          '/rename',
          '/away',
          '/dnd',
          '/online',
          '/offline',
          '/status',
          '/shrug',
          '/me',
          '/code',
          '/search',
          '/settings',
          '/logout',
          '/shortcuts',
        ];
        items.addAll([
          for (final command in builtIn)
            if (command.contains(widget.query.toLowerCase()))
              (label: command, value: '$command '),
          for (final command in chrome.commands)
            if (command.trigger.contains(widget.query.toLowerCase()))
              (
                label: '/${command.trigger} ${command.autoCompleteHint}',
                value: '/${command.trigger} ',
              ),
        ]);
    }
    if (!mounted) return;
    setState(() => _items = items.take(10).toList());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (_items.isEmpty) return const SizedBox.shrink();
    return Material(
      color: colors.bgRaised,
      elevation: 8,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            for (final item in _items)
              ListTile(
                dense: true,
                title: Text(
                  item.label,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13,
                    color: colors.text,
                  ),
                ),
                onTap: () => widget.onPick(item.value),
              ),
          ],
        ),
      ),
    );
  }
}
