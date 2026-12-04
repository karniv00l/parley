import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform_keys.dart';
import '../../core/theme/parley_palette.dart';
import '../../state/providers.dart';

class ShortcutsOverlay extends ConsumerWidget {
  const ShortcutsOverlay({super.key});

  static const _groups = <(String, List<(String, String)>)>[
    (
      'Navigation',
      [
        ('Jump to', '⌘K'),
        ('Find in channel', '⌘F'),
        ('Open DMs', '⌘⇧K'),
        ('Settings', '⌘⇧A'),
        ('Mentions', '⌘⇧M'),
        ('Channel info', '⌘⇧I'),
        ('Toggle thread', '⌘.'),
        ('Shortcuts', '⌘/'),
      ],
    ),
    (
      'Channels',
      [
        ('Next / previous', 'J / K or ↑ ↓'),
        ('Previous / next channel', '⌥↑ / ⌥↓'),
        ('Previous / next unread', '⌥⇧↑ / ⌥⇧↓'),
        ('Back / forward', '⌘[ / ⌘]'),
        ('Team or channel 1–9', '⌘1–9'),
      ],
    ),
    (
      'Compose',
      [
        ('Edit last message', '↑'),
        ('Reply to last', '⇧↑'),
        ('Attach files', '⌘U'),
        ('Bold / italic', '⌘B / ⌘I'),
        ('Insert link', '⌘⌥K'),
        ('Send', 'Enter'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return Material(
      color: colors.shadow.withValues(alpha: 0.35),
      child: GestureDetector(
        onTap: () =>
            ref.read(workspaceCoordinatorProvider).setShortcutsOpen(false),
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
              child: Material(
                color: colors.bgRaised,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Keyboard shortcuts',
                            style: TextStyle(
                              fontFamily: ParleyType.display,
                              fontSize: 20,
                              color: colors.text,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => ref
                                .read(workspaceCoordinatorProvider)
                                .setShortcutsOpen(false),
                            icon: Icon(Icons.close, color: colors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final group in _groups) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 12,
                                  bottom: 8,
                                ),
                                child: Text(
                                  group.$1.toUpperCase(),
                                  style: TextStyle(
                                    fontFamily: ParleyType.ui,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                              for (final row in group.$2)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          row.$1,
                                          style: TextStyle(
                                            fontFamily: ParleyType.ui,
                                            fontSize: 14,
                                            color: colors.text,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        shortcutLabel(row.$2),
                                        style: TextStyle(
                                          fontFamily: ParleyType.ui,
                                          fontSize: 12,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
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
      ),
    );
  }
}
