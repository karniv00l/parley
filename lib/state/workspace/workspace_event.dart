import 'dart:convert';

import '../../api/websocket/mm_websocket.dart';
import '../../core/json.dart';
import '../../models/models.dart';

sealed class WorkspaceEvent {
  const WorkspaceEvent();
}

class PostedEvent extends WorkspaceEvent {
  const PostedEvent(this.post, this.raw);
  final MmPost post;
  final MmWsEvent raw;
}

class PostDeletedEvent extends WorkspaceEvent {
  const PostDeletedEvent(this.post);
  final MmPost post;
}

class ReactionChangedEvent extends WorkspaceEvent {
  const ReactionChangedEvent(this.reaction, {required this.added});
  final MmReaction reaction;
  final bool added;
}

class TypingEvent extends WorkspaceEvent {
  const TypingEvent({required this.channelId, required this.userId});
  final String channelId;
  final String userId;
}

class StatusChangeEvent extends WorkspaceEvent {
  const StatusChangeEvent({required this.userId, required this.status});
  final String userId;
  final String status;
}

class ThreadChangedEvent extends WorkspaceEvent {
  const ThreadChangedEvent();
}

class ChannelRosterChangedEvent extends WorkspaceEvent {
  const ChannelRosterChangedEvent();
}

/// Display settings, favorites, saved posts or closed DMs changed elsewhere.
class PreferencesChangedEvent extends WorkspaceEvent {
  const PreferencesChangedEvent();
}

class CategoriesChangedEvent extends WorkspaceEvent {
  const CategoriesChangedEvent();
}

/// The current user read these channels on another client.
class ChannelsViewedEvent extends WorkspaceEvent {
  const ChannelsViewedEvent(this.channelIds);

  final List<String> channelIds;
}

/// Unread state moved for reasons other than a new post (e.g. "mark unread").
class UnreadsChangedEvent extends WorkspaceEvent {
  const UnreadsChangedEvent();
}

class UserUpdatedEvent extends WorkspaceEvent {
  const UserUpdatedEvent(this.user);

  final MmUser user;
}

WorkspaceEvent? parseWorkspaceEvent(MmWsEvent event) {
  switch (event.event) {
    case 'posted':
    case 'post_edited':
      final json = event.postJson();
      if (json == null) return null;
      return PostedEvent(MmPost.fromJson(json), event);
    case 'post_deleted':
      final json = event.postJson();
      if (json == null) return null;
      return PostDeletedEvent(MmPost.fromJson(json));
    case 'reaction_added':
    case 'reaction_removed':
      final reaction = _reactionJson(event.data['reaction']);
      if (reaction == null) return null;
      return ReactionChangedEvent(
        MmReaction.fromJson(reaction),
        added: event.event == 'reaction_added',
      );
    case 'typing':
      final userId = event.data['user_id'] as String? ?? '';
      final channelId = event.channelId;
      if (userId.isEmpty || channelId.isEmpty) return null;
      return TypingEvent(channelId: channelId, userId: userId);
    case 'status_change':
      final userId = event.data['user_id'] as String? ?? '';
      if (userId.isEmpty) return null;
      return StatusChangeEvent(
        userId: userId,
        status: event.data['status'] as String? ?? 'offline',
      );
    case 'thread_updated':
    case 'thread_follow_changed':
    case 'thread_read_changed':
      return const ThreadChangedEvent();
    case 'channel_created':
    case 'channel_updated':
    case 'channel_deleted':
    case 'channel_restored':
    case 'channel_member_updated':
    case 'direct_added':
    case 'group_added':
    case 'user_added':
    case 'user_removed':
      return const ChannelRosterChangedEvent();
    case 'preferences_changed':
    case 'preferences_deleted':
      return const PreferencesChangedEvent();
    case 'sidebar_category_created':
    case 'sidebar_category_updated':
    case 'sidebar_category_deleted':
    case 'sidebar_category_order_updated':
      return const CategoriesChangedEvent();
    case 'channel_viewed':
      final channelId = '${event.data['channel_id'] ?? ''}';
      if (channelId.isEmpty) return null;
      return ChannelsViewedEvent([channelId]);
    case 'multiple_channels_viewed':
      final times = event.data['channel_times'];
      if (times is! Map || times.isEmpty) return null;
      return ChannelsViewedEvent([for (final id in times.keys) '$id']);
    case 'post_unread':
      return const UnreadsChangedEvent();
    case 'user_updated':
      final user = event.data['user'];
      if (user is! Map) return null;
      return UserUpdatedEvent(MmUser.fromJson(asStringMap(user)));
    default:
      return null;
  }
}

MmChannel? postedChannelHint(PostedEvent event) {
  final type = '${event.raw.data['channel_type'] ?? ''}';
  if (type != 'D' && type != 'G') return null;
  return MmChannel(
    id: event.post.channelId,
    teamId: '${event.raw.data['team_id'] ?? ''}',
    type: type,
    name: '${event.raw.data['channel_name'] ?? ''}',
    displayName: '${event.raw.data['channel_display_name'] ?? ''}',
  );
}

Map<String, String> applyStatusChange(
  Map<String, String> statuses,
  StatusChangeEvent event,
) {
  return {...statuses, event.userId: event.status};
}

Map<String, Set<String>> applyTyping(
  Map<String, Set<String>> typing, {
  required String channelId,
  required String userId,
  required bool present,
}) {
  final next = {
    for (final entry in typing.entries) entry.key: {...entry.value},
  };
  if (present) {
    next.putIfAbsent(channelId, () => {}).add(userId);
  } else {
    next[channelId]?.remove(userId);
    if (next[channelId]?.isEmpty ?? false) next.remove(channelId);
  }
  return next;
}

Map<String, dynamic>? _reactionJson(Object? raw) {
  if (raw is String) {
    final decoded = jsonDecode(raw);
    if (decoded is Map) return asStringMap(decoded);
    return null;
  }
  if (raw is Map) return asStringMap(raw);
  return null;
}
