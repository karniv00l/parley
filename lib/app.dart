import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'core/theme/parley_palette.dart';
import 'core/theme/parley_theme.dart';
import 'features/auth/login_screen.dart';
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
    await ref.read(authControllerProvider.notifier).restore();
    await _start();
  }

  Future<void> _start() async {
    final auth = ref.read(authControllerProvider);
    if (auth.signedIn) {
      _bootstrappedUser = auth.session?.user.id;
      ref.read(workspaceControllerProvider.notifier).bootstrap();
    }
    unawaited(
      ref.read(authControllerProvider.notifier).validateRestoredSession(),
    );
    windowManager.addListener(this);
    if (Platform.isMacOS) {
      _desktop = DesktopServices(
        onShow: () async {
          await windowManager.show();
          await windowManager.focus();
          ref.read(workspaceControllerProvider.notifier).setFocused(true);
        },
        onOpenPost: (channelId, rootId) async {
          await windowManager.show();
          await windowManager.focus();
          await ref
              .read(workspaceControllerProvider.notifier)
              .openChannel(channelId);
          if (rootId != null && rootId.isNotEmpty) {
            await ref
                .read(workspaceControllerProvider.notifier)
                .openThread(rootId);
          }
        },
      );
      await _desktop!.start();
    }
  }

  @override
  void onWindowFocus() {
    ref.read(workspaceControllerProvider.notifier).setFocused(true);
  }

  @override
  void onWindowBlur() {
    ref.read(workspaceControllerProvider.notifier).setFocused(false);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _desktop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeControllerProvider);
    final auth = ref.watch(authControllerProvider);
    ref.watch(workspaceControllerProvider);

    ref.listen(authControllerProvider, (prev, next) {
      if (next.signedIn && next.session?.user.id != _bootstrappedUser) {
        _bootstrappedUser = next.session?.user.id;
        ref.read(workspaceControllerProvider.notifier).bootstrap();
      }
      if (next.phase == AuthPhase.signedOut) {
        _bootstrappedUser = null;
        _seenPostIds.clear();
        unawaited(_desktop?.clearAll());
        unawaited(ref.read(workspaceControllerProvider.notifier).reset());
      }
    });

    ref.listen(workspaceControllerProvider, (prev, next) {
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
      final incoming = <MmPost>[
        for (final posts in next.posts.values)
          for (final post in posts)
            if (!_seenPostIds.contains(post.id)) post,
      ];
      _seenPostIds.addAll([
        for (final posts in next.posts.values)
          for (final post in posts) post.id,
      ]);
      final session = ref.read(authControllerProvider).session;
      if (session == null || incoming.isEmpty) return;
      if (!next.desktopNotify) return;
      final desktopPref = '${session.user.notifyProps['desktop'] ?? 'mention'}'
          .toLowerCase();
      if (desktopPref == 'none') return;
      final now = DateTime.now().millisecondsSinceEpoch;
      final channels = {
        for (final channel in next.channels) channel.id: channel,
      };
      for (final post in incoming) {
        if (post.userId == session.user.id || post.isSystem) continue;
        if (now - post.createAt > 45 * 1000) continue;
        final viewing =
            next.focused && post.channelId == next.selectedChannelId;
        if (viewing) continue;
        final channel = channels[post.channelId];
        final mention = post.mentionsUser(session.user);
        final isDm = channel?.isDirect == true;
        if (channel?.muted == true && !mention) continue;
        if (desktopPref != 'all' && !mention && !isDm) continue;
        final author =
            next.users[post.userId] ??
            MmUser(id: post.userId, username: 'someone', email: '');
        _desktop?.notifyPost(
          author: author,
          channel:
              channel ??
              MmChannel(
                id: post.channelId,
                teamId: '',
                type: 'O',
                name: 'channel',
                displayName: 'channel',
              ),
          post: post,
          mention: mention,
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
