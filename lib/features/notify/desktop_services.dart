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
    if (_ready) return;
    if (!(Platform.isMacOS || Platform.isWindows || Platform.isLinux)) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        macOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
          defaultPresentBadge: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: 'Parley',
          appUserModelId: 'App.Parley.Desktop',
          guid: '5b0f8a2e-3c71-4d2a-9e65-0d8f4b7c1a93',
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

  /// Dock badge; macOS only (Windows and Linux have no portable equivalent).
  Future<void> setUnread(int mentions) async {
    if (!_ready || !Platform.isMacOS) return;
    final count = mentions < 0 ? 0 : mentions;
    try {
      await windowManager.setBadgeLabel(count > 0 ? '$count' : '');
    } catch (_) {}
    if (count > 0) return;
    try {
      await _plugin.show(
        id: 0x7ffffffe,
        title: '',
        body: '',
        notificationDetails: const NotificationDetails(
          macOS: DarwinNotificationDetails(
            presentAlert: false,
            presentBanner: false,
            presentList: false,
            presentSound: false,
            presentBadge: true,
            badgeNumber: 0,
          ),
        ),
      );
      await _plugin.cancel(id: 0x7ffffffe);
    } catch (_) {}
  }

  Future<void> notifyPost({
    required MmUser author,
    required MmChannel channel,
    required MmPost post,
    required bool mention,
    bool sound = true,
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
      body: '${channel.isDirect ? '' : '${channel.title} · '}${post.message}',
      notificationDetails: NotificationDetails(
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: sound,
          presentBadge: false,
          threadIdentifier: post.channelId,
        ),
        linux: LinuxNotificationDetails(
          suppressSound: !sound,
          category: LinuxNotificationCategory.imReceived,
        ),
        windows: WindowsNotificationDetails(),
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
    await setUnread(0);
  }

  Future<void> dispose() async {
    await clearAll();
  }
}
