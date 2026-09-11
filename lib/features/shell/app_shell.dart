import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_timeline.dart';
import '../../features/search/search_overlay.dart';
import '../../features/settings/settings_panel.dart';
import '../../features/threads/thread_pane.dart';
import '../../state/providers.dart';
import 'channel_header.dart';
import 'channel_sidebar.dart';
import 'window_title_bar.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final threadOpen = workspace.threadRootId != null;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () {
          ref.read(workspaceControllerProvider.notifier).setSearchOpen(true);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          final notifier = ref.read(workspaceControllerProvider.notifier);
          if (workspace.searchOpen) {
            notifier.setSearchOpen(false);
          } else if (workspace.settingsOpen) {
            notifier.setSettingsOpen(false);
          } else if (workspace.threadRootId != null) {
            notifier.closeThread();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: colors.bg,
          body: Stack(
            children: [
              Column(
                children: [
                  const WindowTitleBar(),
                  Expanded(
                    child: Row(
                      children: [
                        const ChannelSidebar(),
                        Expanded(
                          child: ColoredBox(
                            color: colors.bg,
                            child: Column(
                              children: [
                                const ChannelHeader(),
                                const Expanded(child: MessageTimeline()),
                                Composer(
                                  key: ValueKey(workspace.selectedChannelId),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.centerRight,
                          child: threadOpen
                              ? const ThreadPane()
                                    .animate()
                                    .fadeIn(duration: 160.ms)
                                    .slideX(
                                      begin: 0.06,
                                      duration: 220.ms,
                                      curve: Curves.easeOutCubic,
                                    )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (workspace.searchOpen) const SearchOverlay(),
              if (workspace.settingsOpen) const SettingsPanel(),
            ],
          ),
        ),
      ),
    );
  }
}
