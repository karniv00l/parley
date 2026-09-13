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
import 'channel_header.dart';
import 'channel_sidebar.dart';
import 'window_title_bar.dart';
import 'workspace_intents.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final chrome = ref.watch(chromeControllerProvider);
    final threadOpen = ref.watch(
      threadsControllerProvider.select((s) => s.threadRootId != null),
    );
    final selectedChannelId = ref.watch(
      sessionControllerProvider.select((s) => s.selectedChannelId),
    );
    final editingPostId = ref.watch(
      composerControllerProvider.select((s) => s.editingPostId),
    );
    final threadsOpen = chrome.rail == RailSection.threads;
    final coordinator = ref.read(workspaceCoordinatorProvider);

    void ifNav(VoidCallback action) {
      if (chrome.searchOpen || chrome.settingsOpen || chrome.findOpen) {
        return;
      }
      if (_textInputFocused()) return;
      action();
    }

    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            OpenSearchIntent(),
        SingleActivator(LogicalKeyboardKey.keyF, meta: true): OpenFindIntent(),
        SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        SingleActivator(LogicalKeyboardKey.keyJ): MoveSidebarIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowDown): MoveSidebarIntent(1),
        SingleActivator(LogicalKeyboardKey.keyK): MoveSidebarIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowUp): MoveSidebarIntent(-1),
        SingleActivator(LogicalKeyboardKey.digit1, meta: true): JumpIndexIntent(
          0,
        ),
        SingleActivator(LogicalKeyboardKey.digit2, meta: true): JumpIndexIntent(
          1,
        ),
        SingleActivator(LogicalKeyboardKey.digit3, meta: true): JumpIndexIntent(
          2,
        ),
        SingleActivator(LogicalKeyboardKey.digit4, meta: true): JumpIndexIntent(
          3,
        ),
        SingleActivator(LogicalKeyboardKey.digit5, meta: true): JumpIndexIntent(
          4,
        ),
        SingleActivator(LogicalKeyboardKey.digit6, meta: true): JumpIndexIntent(
          5,
        ),
        SingleActivator(LogicalKeyboardKey.digit7, meta: true): JumpIndexIntent(
          6,
        ),
        SingleActivator(LogicalKeyboardKey.digit8, meta: true): JumpIndexIntent(
          7,
        ),
        SingleActivator(LogicalKeyboardKey.digit9, meta: true): JumpIndexIntent(
          8,
        ),
      },
      child: Actions(
        actions: {
          OpenSearchIntent: CallbackAction<OpenSearchIntent>(
            onInvoke: (_) {
              coordinator.setSearchOpen(true);
              return null;
            },
          ),
          OpenFindIntent: CallbackAction<OpenFindIntent>(
            onInvoke: (_) {
              if (chrome.searchOpen || chrome.settingsOpen) return null;
              coordinator.setFindOpen(true);
              return null;
            },
          ),
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              if (chrome.findOpen) {
                coordinator.setFindOpen(false);
              } else if (editingPostId != null) {
                coordinator.cancelEdit();
              } else if (chrome.searchOpen) {
                coordinator.setSearchOpen(false);
              } else if (chrome.settingsOpen) {
                coordinator.setSettingsOpen(false);
              } else if (threadOpen) {
                coordinator.closeThread();
              } else if (chrome.rail == RailSection.threads) {
                coordinator.setRail(RailSection.channels);
              }
              return null;
            },
          ),
          MoveSidebarIntent: CallbackAction<MoveSidebarIntent>(
            onInvoke: (intent) {
              ifNav(() => coordinator.moveSidebar(intent.delta));
              return null;
            },
          ),
          JumpIndexIntent: CallbackAction<JumpIndexIntent>(
            onInvoke: (intent) {
              ifNav(() => coordinator.jumpShortcut(intent.index));
              return null;
            },
          ),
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
                                    Composer(key: ValueKey(selectedChannelId)),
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
                if (chrome.searchOpen) const SearchOverlay(),
                if (chrome.findOpen) const FindOverlay(),
                if (chrome.settingsOpen) const SettingsPanel(),
              ],
            ),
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
