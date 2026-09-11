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
  final Map<String, LocalNotification> _byPost = {};
  final Map<String, Set<String>> _byChannel = {};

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
      onOpenPost(post.channelId, post.rootId.isEmpty ? null : post.rootId);
      onShow();
    };
    _byPost[post.id] = notification;
    _byChannel.putIfAbsent(post.channelId, () => {}).add(post.id);
    await notification.show();
  }

  Future<void> clearChannel(String channelId) async {
    final ids = _byChannel.remove(channelId);
    if (ids == null) return;
    for (final id in ids) {
      await _close(_byPost.remove(id));
    }
  }

  Future<void> clearAll() async {
    final pending = List<LocalNotification>.from(_byPost.values);
    _byPost.clear();
    _byChannel.clear();
    for (final notification in pending) {
      await _close(notification);
    }
  }

  Future<void> _close(LocalNotification? notification) async {
    if (notification == null) return;
    try {
      await notification.close();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await clearAll();
  }
}
