import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:window_manager/window_manager.dart';

import '../../models/models.dart';

class DesktopServices {
  DesktopServices({required this.onShow, required this.onOpenPost});

  final VoidCallback onShow;
  final void Function(String channelId, String? rootId) onOpenPost;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  final Map<String, int> _idByPost = {};
  final Map<String, Set<String>> _byChannel = {};

  Future<void> start() async {
    if (!Platform.isMacOS || _ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        macOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      ),
      onDidReceiveNotificationResponse: _onResponse,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    _ready = true;
  }

  void _onResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      onShow();
      return;
    }
    final parts = payload.split('\t');
    final channelId = parts.first;
    final rootId = parts.length > 1 ? parts[1] : '';
    onOpenPost(channelId, rootId.isEmpty ? null : rootId);
    onShow();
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
    final id = post.id.hashCode & 0x7fffffff;
    _idByPost[post.id] = id;
    _byChannel.putIfAbsent(post.channelId, () => {}).add(post.id);
    await _plugin.show(
      id: id,
      title: mention
          ? '${author.displayName} mentioned you'
          : author.displayName,
      body: '${channel.isDirect ? '' : '#${channel.name} · '}${post.message}',
      notificationDetails: NotificationDetails(
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
          threadIdentifier: post.channelId,
        ),
      ),
      payload: '${post.channelId}\t${post.rootId}',
    );
  }

  Future<void> clearChannel(String channelId) async {
    final ids = _byChannel.remove(channelId);
    if (ids == null) return;
    for (final postId in ids) {
      final id = _idByPost.remove(postId);
      if (id != null) {
        try {
          await _plugin.cancel(id: id);
        } catch (_) {}
      }
    }
  }

  Future<void> clearAll() async {
    _idByPost.clear();
    _byChannel.clear();
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await clearAll();
  }
}
