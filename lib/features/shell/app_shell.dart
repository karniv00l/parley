import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../features/channels/channel_sheets.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_timeline.dart';
import '../../features/search/find_overlay.dart';
import '../../features/search/search_overlay.dart';
import '../../features/settings/settings_panel.dart';
import '../../features/settings/shortcuts_overlay.dart';
import '../../features/shell/post_list_overlay.dart';
import '../../features/threads/thread_pane.dart';
import '../../features/threads/threads_inbox.dart';
import '../../state/providers.dart';
import '../../widgets/toast.dart';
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
    final infoChannel = chrome.infoChannelId == null
        ? null
        : ref
              .watch(sessionControllerProvider)
              .channels
              .where((c) => c.id == chrome.infoChannelId)
              .firstOrNull;

    void ifNav(VoidCallback action) {
      if (chrome.searchOpen ||
          chrome.settingsOpen ||
          chrome.findOpen ||
          chrome.shortcutsOpen) {
        return;
      }
      if (_textInputFocused()) return;
      action();
    }

    return Shortcuts(
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            const OpenSearchIntent(),
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
            const OpenFindIntent(),
        const SingleActivator(LogicalKeyboardKey.escape): const DismissIntent(),
        const SingleActivator(LogicalKeyboardKey.keyJ): const MoveSidebarIntent(
          1,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown):
            const MoveSidebarIntent(1),
        const SingleActivator(LogicalKeyboardKey.keyK): const MoveSidebarIntent(
          -1,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowUp):
            const MoveSidebarIntent(-1),
        const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true):
            const MoveUnreadIntent(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true):
            const MoveUnreadIntent(1),
        const SingleActivator(
          LogicalKeyboardKey.arrowUp,
          alt: true,
          shift: true,
        ): const MoveUnreadIntent(
          -1,
          mentionsOnly: true,
        ),
        const SingleActivator(
          LogicalKeyboardKey.arrowDown,
          alt: true,
          shift: true,
        ): const MoveUnreadIntent(
          1,
          mentionsOnly: true,
        ),
        const SingleActivator(LogicalKeyboardKey.keyA, meta: true, shift: true):
            const OpenSettingsIntent(),
        const SingleActivator(LogicalKeyboardKey.keyM, meta: true, shift: true):
            const OpenMentionsIntent(),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true, shift: true):
            const OpenDmsIntent(),
        const SingleActivator(LogicalKeyboardKey.keyI, meta: true, shift: true):
            const OpenChannelInfoIntent(),
        const SingleActivator(LogicalKeyboardKey.period, meta: true):
            const ToggleThreadIntent(),
        const SingleActivator(LogicalKeyboardKey.slash, meta: true):
            const OpenShortcutsIntent(),
        const SingleActivator(LogicalKeyboardKey.keyU, meta: true):
            const UploadFileIntent(),
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true):
            const JumpIndexIntent(0),
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true):
            const JumpIndexIntent(1),
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true):
            const JumpIndexIntent(2),
        const SingleActivator(LogicalKeyboardKey.digit4, meta: true):
            const JumpIndexIntent(3),
        const SingleActivator(LogicalKeyboardKey.digit5, meta: true):
            const JumpIndexIntent(4),
        const SingleActivator(LogicalKeyboardKey.digit6, meta: true):
            const JumpIndexIntent(5),
        const SingleActivator(LogicalKeyboardKey.digit7, meta: true):
            const JumpIndexIntent(6),
        const SingleActivator(LogicalKeyboardKey.digit8, meta: true):
            const JumpIndexIntent(7),
        const SingleActivator(LogicalKeyboardKey.digit9, meta: true):
            const JumpIndexIntent(8),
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
          OpenSettingsIntent: CallbackAction<OpenSettingsIntent>(
            onInvoke: (_) {
              coordinator.setSettingsOpen(true);
              return null;
            },
          ),
          OpenMentionsIntent: CallbackAction<OpenMentionsIntent>(
            onInvoke: (_) {
              final me = ref.read(authControllerProvider).session?.user;
              showPostListPopover(
                context: context,
                ref: ref,
                title: 'Mentions',
                posts: me == null ? const [] : ref.read(mentionsProvider),
                empty: 'No mentions in loaded channels.',
              );
              return null;
            },
          ),
          OpenDmsIntent: CallbackAction<OpenDmsIntent>(
            onInvoke: (_) {
              showOpenDirect(context, ref);
              return null;
            },
          ),
          OpenChannelInfoIntent: CallbackAction<OpenChannelInfoIntent>(
            onInvoke: (_) {
              final channel = ref
                  .read(sessionControllerProvider)
                  .selectedChannel;
              if (channel != null) coordinator.setChannelInfo(channel.id);
              return null;
            },
          ),
          ToggleThreadIntent: CallbackAction<ToggleThreadIntent>(
            onInvoke: (_) {
              if (threadOpen) {
                coordinator.closeThread();
              }
              return null;
            },
          ),
          OpenShortcutsIntent: CallbackAction<OpenShortcutsIntent>(
            onInvoke: (_) {
              coordinator.setShortcutsOpen(true);
              return null;
            },
          ),
          UploadFileIntent: CallbackAction<UploadFileIntent>(
            onInvoke: (_) {
              return null;
            },
          ),
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              if (chrome.lightbox != null) {
                coordinator.setLightbox(null);
              } else if (chrome.shortcutsOpen) {
                coordinator.setShortcutsOpen(false);
              } else if (chrome.infoChannelId != null) {
                coordinator.setChannelInfo(null);
              } else if (chrome.findOpen) {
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
          MoveUnreadIntent: CallbackAction<MoveUnreadIntent>(
            onInvoke: (intent) {
              ifNav(
                () => coordinator.moveUnreadSidebar(
                  intent.delta,
                  mentionsOnly: intent.mentionsOnly,
                ),
              );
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
        child: _FocusKeeper(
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
                if (chrome.shortcutsOpen) const ShortcutsOverlay(),
                if (infoChannel != null) ChannelInfoPanel(channel: infoChannel),
                if (chrome.lightbox != null)
                  FileLightbox(file: chrome.lightbox!),
                const ToastHost(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps keyboard focus inside the shell. Closing a popover or panel can
/// leave nothing focused, which silently kills Esc, ⌘K and every other
/// shortcut until the user clicks a text field.
class _FocusKeeper extends StatefulWidget {
  const _FocusKeeper({required this.child});

  final Widget child;

  @override
  State<_FocusKeeper> createState() => _FocusKeeperState();
}

class _FocusKeeperState extends State<_FocusKeeper> {
  final _node = FocusNode(debugLabel: 'shell');
  bool _queued = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_check);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_check);
    _node.dispose();
    super.dispose();
  }

  void _check() {
    // While the window is inactive Flutter parks focus and restores it on
    // return; grabbing it here would steal it from the composer.
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final primary = FocusManager.instance.primaryFocus;
    final lost = primary == null || primary == FocusManager.instance.rootScope;
    if (!lost || _queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      final now = FocusManager.instance.primaryFocus;
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      if (now == null || now == FocusManager.instance.rootScope) {
        _node.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(focusNode: _node, autofocus: true, child: widget.child);
  }
}

bool _textInputFocused() {
  final node = FocusManager.instance.primaryFocus;
  final ctx = node?.context;
  if (ctx == null) return false;
  return ctx.widget is EditableText ||
      ctx.findAncestorStateOfType<EditableTextState>() != null;
}
