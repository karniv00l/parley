import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'core/qa.dart';
import 'core/theme/parley_palette.dart';
import 'core/theme/parley_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/notify/desktop_notify_policy.dart';
import 'features/notify/desktop_services.dart';
import 'features/shell/app_shell.dart';
import 'models/models.dart';
import 'state/auth_controller.dart';
import 'state/providers.dart';

class ParleyApp extends ConsumerStatefulWidget {
  const ParleyApp({super.key});

  @override
  ConsumerState<ParleyApp> createState() => _ParleyAppState();
}

class _ParleyAppState extends ConsumerState<ParleyApp> with WindowListener {
  DesktopServices? _desktop;
  String? _bootstrappedUser;
  final Set<String> _seenPostIds = {};

  @override
  void initState() {
    super.initState();
    Future(() => _boot());
  }

  Future<void> _boot() async {
    final store = ref.read(sessionStoreProvider);
    ref.read(themeControllerProvider.notifier).apply(await store.readTheme());
    final auth = ref.read(authControllerProvider.notifier);
    await auth.restore();
    if (qaDemo && !ref.read(authControllerProvider).signedIn) {
      await auth.enterDemo();
    }
    await _start();
  }

  Future<void> _start() async {
    final auth = ref.read(authControllerProvider);
    if (auth.signedIn) {
      _bootstrappedUser = auth.session?.user.id;
      ref.read(workspaceCoordinatorProvider).bootstrap();
    }
    unawaited(
      ref.read(authControllerProvider.notifier).validateRestoredSession(),
    );
    windowManager.addListener(this);
    if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
      _desktop = DesktopServices(
        onShow: () async {
          await windowManager.show();
          await windowManager.focus();
          ref.read(workspaceCoordinatorProvider).setFocused(true);
        },
        onOpenPost: (channelId, rootId) async {
          await windowManager.show();
          await windowManager.focus();
          await ref.read(workspaceCoordinatorProvider).openChannel(channelId);
          if (rootId != null && rootId.isNotEmpty) {
            await ref.read(workspaceCoordinatorProvider).openThread(rootId);
          }
        },
      );
      try {
        await _desktop!.start();
      } catch (_) {
        // No notification service (e.g. a Linux session without one): the
        // app still works, just without desktop notifications.
      }
      _menu.setMethodCallHandler((call) async {
        if (call.method == 'openSettings' &&
            ref.read(authControllerProvider).signedIn) {
          ref.read(workspaceCoordinatorProvider).setSettingsOpen(true);
        }
      });
    }
  }

  /// Native menu bar actions (Parley › Settings… ⌘,).
  static const _menu = MethodChannel('parley/menu');

  @override
  void onWindowFocus() {
    ref.read(workspaceCoordinatorProvider).setFocused(true);
  }

  @override
  void onWindowBlur() {
    ref.read(workspaceCoordinatorProvider).setFocused(false);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _menu.setMethodCallHandler(null);
    _desktop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeControllerProvider);
    final auth = ref.watch(authControllerProvider);

    ref.listen(authControllerProvider, (prev, next) {
      if (next.signedIn && next.session?.user.id != _bootstrappedUser) {
        _bootstrappedUser = next.session?.user.id;
        ref.read(workspaceCoordinatorProvider).bootstrap();
      }
      if (next.phase == AuthPhase.signedOut) {
        _bootstrappedUser = null;
        _seenPostIds.clear();
        unawaited(_desktop?.setUnread(0));
        unawaited(_desktop?.clearAll());
        unawaited(ref.read(workspaceCoordinatorProvider).reset());
      }
    });

    ref.listen(sessionControllerProvider, (prev, next) {
      _desktop?.setUnread(next.mentionTotal);
      if (next.focused && next.selectedChannelId != null) {
        unawaited(_desktop?.clearChannel(next.selectedChannelId!));
      }
      if (prev != null) {
        final unreadBefore = {
          for (final channel in prev.channels)
            if (channel.unread || channel.mentionCount > 0) channel.id,
        };
        for (final channel in next.channels) {
          if (unreadBefore.contains(channel.id) &&
              !channel.unread &&
              channel.mentionCount == 0) {
            unawaited(_desktop?.clearChannel(channel.id));
          }
        }
      }
    });

    ref.listen(timelineControllerProvider.select((s) => s.posts), (prev, next) {
      final incoming = <MmPost>[
        for (final posts in next.values)
          for (final post in posts)
            if (!_seenPostIds.contains(post.id)) post,
      ];
      _seenPostIds.addAll([
        for (final posts in next.values)
          for (final post in posts) post.id,
      ]);
      final session = ref.read(authControllerProvider).session;
      if (session == null) return;
      final sess = ref.read(sessionControllerProvider);
      for (final hit in postsToNotify(
        incoming: incoming,
        session: session,
        channels: {for (final channel in sess.channels) channel.id: channel},
        users: sess.users,
        selectedChannelId: sess.selectedChannelId,
        focused: sess.focused,
        followedThreadIds: ref
            .read(threadsControllerProvider)
            .followingThreadIds,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      )) {
        _desktop?.notifyPost(
          author: hit.author,
          channel: hit.channel,
          post: hit.post,
          mention: hit.mention,
          sound:
              '${session.user.notifyProps['desktop_sound'] ?? 'true'}' !=
              'false',
        );
      }
    });

    return MaterialApp(
      title: 'Parley',
      debugShowCheckedModeBanner: false,
      theme: buildParleyTheme(theme),
      home: switch (auth.phase) {
        AuthPhase.loading => const _Launch(),
        AuthPhase.signedOut => const LoginScreen(),
        AuthPhase.signedIn => const AppShell(),
      },
    );
  }
}

class _Launch extends StatelessWidget {
  const _Launch();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.bg,
      body: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colors.accent,
          ),
        ),
      ),
    );
  }
}
