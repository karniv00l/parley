import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_timeline.dart';
import '../../features/search/find_overlay.dart';
import '../../features/search/search_overlay.dart';
import '../../features/settings/settings_panel.dart';
import '../../features/threads/thread_pane.dart';
import '../../features/threads/threads_inbox.dart';
import '../../state/providers.dart';
import '../../state/workspace_controller.dart';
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
    final threadsOpen = workspace.rail == RailSection.threads;
    final notifier = ref.read(workspaceControllerProvider.notifier);

    void ifNav(VoidCallback action) {
      if (workspace.searchOpen ||
          workspace.settingsOpen ||
          workspace.findOpen) {
        return;
      }
      if (_textInputFocused()) return;
      action();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () {
          notifier.setSearchOpen(true);
        },
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): () {
          if (workspace.searchOpen || workspace.settingsOpen) return;
          notifier.setFindOpen(true);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (workspace.findOpen) {
            notifier.setFindOpen(false);
          } else if (workspace.editingPostId != null) {
            notifier.cancelEdit();
          } else if (workspace.searchOpen) {
            notifier.setSearchOpen(false);
          } else if (workspace.settingsOpen) {
            notifier.setSettingsOpen(false);
          } else if (workspace.threadRootId != null) {
            notifier.closeThread();
          } else if (workspace.rail == RailSection.threads) {
            notifier.setRail(RailSection.channels);
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyJ): () {
          ifNav(() => notifier.moveSidebar(1));
        },
        const SingleActivator(LogicalKeyboardKey.arrowDown): () {
          ifNav(() => notifier.moveSidebar(1));
        },
        const SingleActivator(LogicalKeyboardKey.keyK): () {
          ifNav(() => notifier.moveSidebar(-1));
        },
        const SingleActivator(LogicalKeyboardKey.arrowUp): () {
          ifNav(() => notifier.moveSidebar(-1));
        },
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true): () {
          ifNav(() => notifier.jumpShortcut(0));
        },
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true): () {
          ifNav(() => notifier.jumpShortcut(1));
        },
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true): () {
          ifNav(() => notifier.jumpShortcut(2));
        },
        const SingleActivator(LogicalKeyboardKey.digit4, meta: true): () {
          ifNav(() => notifier.jumpShortcut(3));
        },
        const SingleActivator(LogicalKeyboardKey.digit5, meta: true): () {
          ifNav(() => notifier.jumpShortcut(4));
        },
        const SingleActivator(LogicalKeyboardKey.digit6, meta: true): () {
          ifNav(() => notifier.jumpShortcut(5));
        },
        const SingleActivator(LogicalKeyboardKey.digit7, meta: true): () {
          ifNav(() => notifier.jumpShortcut(6));
        },
        const SingleActivator(LogicalKeyboardKey.digit8, meta: true): () {
          ifNav(() => notifier.jumpShortcut(7));
        },
        const SingleActivator(LogicalKeyboardKey.digit9, meta: true): () {
          ifNav(() => notifier.jumpShortcut(8));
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
                        if (threadsOpen)
                          const Expanded(child: ThreadsInbox())
                        else ...[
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
                      ],
                    ),
                  ),
                ],
              ),
              if (workspace.searchOpen) const SearchOverlay(),
              if (workspace.findOpen) const FindOverlay(),
              if (workspace.settingsOpen) const SettingsPanel(),
            ],
          ),
        ),
      ),
    );
  }
}

bool _textInputFocused() {
  final node = FocusManager.instance.primaryFocus;
  final ctx = node?.context;
  if (ctx == null) return false;
  return ctx.widget is EditableText ||
      ctx.findAncestorStateOfType<EditableTextState>() != null;
}
