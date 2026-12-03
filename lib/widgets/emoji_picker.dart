import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../state/providers.dart';
import 'dialog.dart';
import 'emoji.dart';
import 'hover.dart';
import 'parley_icon.dart';
import 'popover.dart';

class EmojiChoice {
  const EmojiChoice({required this.name, required this.glyph});

  final String name;
  final String glyph;
}

const kFrequentEmoji = <EmojiChoice>[
  EmojiChoice(name: 'eyes', glyph: '👀'),
  EmojiChoice(name: '+1', glyph: '👍'),
  EmojiChoice(name: 'heart', glyph: '❤️'),
  EmojiChoice(name: 'tada', glyph: '🎉'),
  EmojiChoice(name: 'fire', glyph: '🔥'),
  EmojiChoice(name: 'white_check_mark', glyph: '✅'),
  EmojiChoice(name: 'joy', glyph: '😂'),
  EmojiChoice(name: 'thinking_face', glyph: '🤔'),
  EmojiChoice(name: 'clap', glyph: '👏'),
  EmojiChoice(name: 'rocket', glyph: '🚀'),
  EmojiChoice(name: 'wave', glyph: '👋'),
  EmojiChoice(name: 'pray', glyph: '🙏'),
  EmojiChoice(name: 'sweat_smile', glyph: '😅'),
  EmojiChoice(name: 'heart_eyes', glyph: '😍'),
  EmojiChoice(name: '100', glyph: '💯'),
  EmojiChoice(name: 'raised_hands', glyph: '🙌'),
  EmojiChoice(name: 'ok_hand', glyph: '👌'),
  EmojiChoice(name: 'sparkles', glyph: '✨'),
  EmojiChoice(name: 'bulb', glyph: '💡'),
  EmojiChoice(name: 'warning', glyph: '⚠️'),
  EmojiChoice(name: 'x', glyph: '❌'),
  EmojiChoice(name: 'pizza', glyph: '🍕'),
  EmojiChoice(name: 'coffee', glyph: '☕'),
  EmojiChoice(name: 'hourglass', glyph: '⏳'),
];

const kEmojiCategories = <String, List<EmojiChoice>>{
  'Smileys': [
    EmojiChoice(name: 'grinning', glyph: '😀'),
    EmojiChoice(name: 'smile', glyph: '😄'),
    EmojiChoice(name: 'joy', glyph: '😂'),
    EmojiChoice(name: 'rofl', glyph: '🤣'),
    EmojiChoice(name: 'wink', glyph: '😉'),
    EmojiChoice(name: 'blush', glyph: '😊'),
    EmojiChoice(name: 'heart_eyes', glyph: '😍'),
    EmojiChoice(name: 'star_struck', glyph: '🤩'),
    EmojiChoice(name: 'kissing_heart', glyph: '😘'),
    EmojiChoice(name: 'thinking_face', glyph: '🤔'),
    EmojiChoice(name: 'sunglasses', glyph: '😎'),
    EmojiChoice(name: 'sweat_smile', glyph: '😅'),
    EmojiChoice(name: 'cry', glyph: '😢'),
    EmojiChoice(name: 'sob', glyph: '😭'),
    EmojiChoice(name: 'rage', glyph: '😡'),
    EmojiChoice(name: 'exploding_head', glyph: '🤯'),
    EmojiChoice(name: 'scream', glyph: '😱'),
    EmojiChoice(name: 'sleeping', glyph: '😴'),
    EmojiChoice(name: 'nerd_face', glyph: '🤓'),
    EmojiChoice(name: 'hugs', glyph: '🤗'),
    EmojiChoice(name: 'upside_down_face', glyph: '🙃'),
    EmojiChoice(name: 'neutral_face', glyph: '😐'),
    EmojiChoice(name: 'roll_eyes', glyph: '🙄'),
    EmojiChoice(name: 'zany_face', glyph: '🤪'),
  ],
  'People': [
    EmojiChoice(name: '+1', glyph: '👍'),
    EmojiChoice(name: '-1', glyph: '👎'),
    EmojiChoice(name: 'ok_hand', glyph: '👌'),
    EmojiChoice(name: 'clap', glyph: '👏'),
    EmojiChoice(name: 'wave', glyph: '👋'),
    EmojiChoice(name: 'pray', glyph: '🙏'),
    EmojiChoice(name: 'muscle', glyph: '💪'),
    EmojiChoice(name: 'raised_hands', glyph: '🙌'),
    EmojiChoice(name: 'point_up', glyph: '☝️'),
    EmojiChoice(name: 'point_down', glyph: '👇'),
    EmojiChoice(name: 'handshake', glyph: '🤝'),
    EmojiChoice(name: 'eyes', glyph: '👀'),
    EmojiChoice(name: 'brain', glyph: '🧠'),
  ],
  'Symbols': [
    EmojiChoice(name: 'heart', glyph: '❤️'),
    EmojiChoice(name: 'yellow_heart', glyph: '💛'),
    EmojiChoice(name: 'fire', glyph: '🔥'),
    EmojiChoice(name: 'tada', glyph: '🎉'),
    EmojiChoice(name: 'sparkles', glyph: '✨'),
    EmojiChoice(name: 'star', glyph: '⭐'),
    EmojiChoice(name: '100', glyph: '💯'),
    EmojiChoice(name: 'white_check_mark', glyph: '✅'),
    EmojiChoice(name: 'x', glyph: '❌'),
    EmojiChoice(name: 'warning', glyph: '⚠️'),
    EmojiChoice(name: 'rocket', glyph: '🚀'),
    EmojiChoice(name: 'bulb', glyph: '💡'),
    EmojiChoice(name: 'pushpin', glyph: '📌'),
    EmojiChoice(name: 'link', glyph: '🔗'),
    EmojiChoice(name: 'bell', glyph: '🔔'),
    EmojiChoice(name: 'question', glyph: '❓'),
  ],
  'Objects': [
    EmojiChoice(name: 'computer', glyph: '💻'),
    EmojiChoice(name: 'iphone', glyph: '📱'),
    EmojiChoice(name: 'memo', glyph: '📝'),
    EmojiChoice(name: 'file_folder', glyph: '📁'),
    EmojiChoice(name: 'paperclip', glyph: '📎'),
    EmojiChoice(name: 'lock', glyph: '🔒'),
    EmojiChoice(name: 'key', glyph: '🔑'),
    EmojiChoice(name: 'hammer', glyph: '🔨'),
    EmojiChoice(name: 'gear', glyph: '⚙️'),
    EmojiChoice(name: 'chart_with_upwards_trend', glyph: '📈'),
    EmojiChoice(name: 'hourglass', glyph: '⏳'),
    EmojiChoice(name: 'alarm_clock', glyph: '⏰'),
    EmojiChoice(name: 'pizza', glyph: '🍕'),
    EmojiChoice(name: 'coffee', glyph: '☕'),
    EmojiChoice(name: 'beer', glyph: '🍺'),
    EmojiChoice(name: 'dog', glyph: '🐶'),
    EmojiChoice(name: 'cat', glyph: '🐱'),
  ],
};

List<EmojiChoice> emojiChoicesFor(
  String query, {
  List<EmojiChoice> extra = const [],
}) {
  final seen = <String>{};
  final all = <EmojiChoice>[
    ...kFrequentEmoji,
    for (final group in kEmojiCategories.values) ...group,
    ...extra,
    for (final entry in kEmoji.entries)
      EmojiChoice(name: entry.key, glyph: entry.value),
  ];
  final unique = <EmojiChoice>[];
  for (final emoji in all) {
    if (seen.add(emoji.name)) unique.add(emoji);
  }
  final term = query.trim().toLowerCase();
  if (term.isEmpty) return unique;
  return [
    for (final emoji in unique)
      if (emoji.name.contains(term) || emoji.glyph.contains(term)) emoji,
  ];
}

Future<EmojiChoice?> showEmojiPicker({
  required BuildContext context,
  List<EmojiChoice> custom = const [],
  RelativeRect? position,
}) {
  return showParleyPopover<EmojiChoice>(
    context: context,
    position: position ?? popoverRect(context, offset: const Offset(0, 4)),
    width: 288,
    child: EmojiPickerSheet(custom: custom),
  );
}

class EmojiPickerSheet extends ConsumerStatefulWidget {
  const EmojiPickerSheet({super.key, this.custom = const [], this.onPick});

  final List<EmojiChoice> custom;
  final ValueChanged<EmojiChoice>? onPick;

  @override
  ConsumerState<EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends ConsumerState<EmojiPickerSheet> {
  final _query = TextEditingController();
  String _category = 'Frequent';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _uploadCustom() async {
    final picked = await FilePicker.pickFile(type: FileType.image);
    final path = picked?.path;
    if (path == null || !mounted) return;
    final name = TextEditingController();
    final ok = await showParleyDialog<bool>(
      context: context,
      title: 'Custom emoji',
      subtitle: 'A short name, no spaces.',
      child: ParleyField(
        controller: name,
        label: 'Name',
        hint: 'shipit',
        autofocus: true,
      ),
      actions: [
        ParleyGhostButton(
          label: 'Cancel',
          onTap: () => Navigator.pop(context, false),
        ),
        ParleyAccentButton(
          label: 'Upload',
          onTap: () => Navigator.pop(context, true),
        ),
      ],
    );
    final trimmed = name.text.trim();
    name.dispose();
    if (ok != true || trimmed.isEmpty) return;
    await ref
        .read(workspaceCoordinatorProvider)
        .uploadCustomEmoji(trimmed, path);
  }

  /// Your recently used emoji (synced with Mattermost), then the defaults.
  List<EmojiChoice> get _frequent {
    final custom = {for (final emoji in widget.custom) emoji.name: emoji};
    final recent = [
      for (final name in ref.watch(chromeControllerProvider).prefs.topEmoji)
        if (custom[name] case final emoji?)
          emoji
        else if (kEmoji.containsKey(name))
          EmojiChoice(name: name, glyph: emojiGlyph(name)),
    ];
    final seen = {for (final emoji in recent) emoji.name};
    return [
      ...recent,
      for (final emoji in kFrequentEmoji)
        if (!seen.contains(emoji.name)) emoji,
    ];
  }

  bool get _hasRecent =>
      ref.watch(chromeControllerProvider).prefs.recentEmoji.isNotEmpty;

  List<EmojiChoice> get _visible {
    final term = _query.text.trim();
    if (term.isNotEmpty) {
      return emojiChoicesFor(term, extra: widget.custom).take(48).toList();
    }
    if (_category == 'Frequent') return _frequent;
    if (_category == 'Custom') return widget.custom;
    return kEmojiCategories[_category] ?? kFrequentEmoji;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tabs = [
      'Frequent',
      ...kEmojiCategories.keys,
      if (widget.custom.isNotEmpty) 'Custom',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 11, 11, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _query,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 13,
              color: colors.text,
            ),
            decoration: InputDecoration(
              hintText: 'Search emoji',
              hintStyle: TextStyle(color: colors.textFaint, fontSize: 13),
              isDense: true,
              filled: true,
              fillColor: colors.input,
              prefixIcon: Padding(
                padding: const EdgeInsets.all(8),
                child: ParleyIcon(
                  ParleyIconName.search,
                  size: 13,
                  color: colors.textMuted,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 30),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
          const SizedBox(height: 10),
          if (_query.text.trim().isEmpty) ...[
            Text(
              _category == 'Frequent'
                  ? (_hasRecent ? 'Recently used' : 'Frequently used')
                  : _category,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.8,
                color: colors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 196),
            child: GridView.count(
              crossAxisCount: 6,
              shrinkWrap: true,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              children: [
                for (final emoji in _visible)
                  _EmojiCell(
                    emoji: emoji,
                    onTap: () {
                      widget.onPick?.call(emoji);
                      Navigator.of(context).pop(emoji);
                    },
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: _uploadCustom,
            child: const Text('Add custom emoji'),
          ),
          if (_query.text.trim().isEmpty) ...[
            const SizedBox(height: 8),
            // Wrap rather than a horizontal scroller: mouse wheels can't
            // reach clipped tabs on desktop.
            Wrap(
              spacing: 2,
              runSpacing: 2,
              children: [
                for (final tab in tabs)
                  Padding(
                    padding: EdgeInsets.zero,
                    child: PressScale(
                      onTap: () => setState(() => _category = tab),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _category == tab
                              ? colors.wash
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          tab,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 11,
                            color: _category == tab
                                ? colors.text
                                : colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmojiCell extends StatefulWidget {
  const _EmojiCell({required this.emoji, required this.onTap});

  final EmojiChoice emoji;
  final VoidCallback onTap;

  @override
  State<_EmojiCell> createState() => _EmojiCellState();
}

class _EmojiCellState extends State<_EmojiCell> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _hover ? 1.18 : 1,
          duration: const Duration(milliseconds: 120),
          child: Tooltip(
            message: ':${widget.emoji.name}:',
            waitDuration: const Duration(milliseconds: 400),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _hover ? colors.wash : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.emoji.glyph,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
