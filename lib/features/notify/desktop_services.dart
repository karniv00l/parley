import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:window_manager/window_manager.dart';

import '../../models/models.dart';

class DesktopServices {
  DesktopServices({required this.onShow, required this.onOpenPost});

  final VoidCallback onShow;
  final void Function(String channelId, String? rootId) onOpenPost;

  bool _ready = false;

  Future<void> start() async {
    if (!Platform.isMacOS || _ready) return;
    await localNotifier.setup(appName: 'Parley');
    _ready = true;
  }

  Future<void> setUnread(int mentions) async {
    if (!_ready) return;
    try {
      await windowManager.setBadgeLabel(mentions > 0 ? '$mentions' : '');
    } catch (_) {}
  }

  Future<void> notifyPost({
    required MmUser author,
    required MmChannel channel,
    required MmPost post,
    required bool mention,
  }) async {
    if (!_ready) return;
    final notification = LocalNotification(
      title: mention
          ? '${author.displayName} mentioned you'
          : author.displayName,
      body: '${channel.isDirect ? '' : '#${channel.name} · '}${post.message}',
      identifier: post.id,
    );
    notification.onClick = () {
      onOpenPost(post.channelId, post.rootId.isEmpty ? post.id : post.rootId);
      onShow();
    };
    await notification.show();
  }

  Future<void> dispose() async {}
}
