import '../models/models.dart';

String channelLabel(
  MmChannel channel,
  Map<String, MmUser> users,
  String? myId, {
  List<String> memberIds = const [],
}) {
  if (channel.isDm) {
    final rawIds = [
      ...channel.name.split('__'),
      ...memberIds,
    ].where((id) => id.isNotEmpty).toSet();
    final peers = rawIds.where((id) => id != myId).toSet();
    if (peers.isEmpty && myId != null && users[myId] != null) {
      return '${users[myId]!.displayName} (you)';
    }
    final names = [
      for (final id in peers)
        if (users[id] != null) users[id]!.displayName,
    ];
    if (names.isNotEmpty) return names.join(', ');
  }
  if (channel.isGm) {
    final names = [
      for (final id in memberIds)
        if (id != myId && users[id] != null) users[id]!.displayName,
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (names.isNotEmpty) return names.join(', ');
    final mine = myId == null ? null : users[myId]?.username;
    final listed = channel.displayName
        .split(',')
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty && name != mine)
        .toList();
    if (listed.isNotEmpty) return listed.join(', ');
  }
  if (channel.displayName.trim().isNotEmpty) return channel.displayName;
  return channel.name;
}

List<String> dmPeerIds(String channelName, String? myId) {
  if (!channelName.contains('__')) return const [];
  final raw = channelName.split('__').where((id) => id.isNotEmpty).toList();
  final peers = raw.where((id) => id != myId).toList();
  if (peers.isNotEmpty) return peers;
  return raw;
}

MmChannel? findDirectChannel(
  Iterable<MmChannel> channels,
  String myId,
  String userId,
) {
  for (final channel in channels) {
    if (!channel.isDm) continue;
    final ids = channel.name.split('__').where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) continue;
    if (userId == myId) {
      if (ids.every((id) => id == myId)) return channel;
    } else if (ids.contains(myId) && ids.contains(userId)) {
      return channel;
    }
  }
  return null;
}

MmUser? dmPeer(
  MmChannel? channel,
  Map<String, MmUser> users,
  String? myId, {
  List<String> memberIds = const [],
}) {
  if (channel == null || !channel.isDm) return null;
  final ids = {
    ...dmPeerIds(channel.name, myId),
    ...memberIds.where((id) => id != myId),
  };
  if (ids.isEmpty && myId != null) ids.add(myId);
  for (final id in ids) {
    final user = users[id];
    if (user != null) return user;
  }
  return myId == null ? null : users[myId];
}

bool isSamePoster(MmPost post, MmPost? previous) {
  if (previous == null || post.isSystem || previous.isSystem) return false;
  if (post.fromWebhook || previous.fromWebhook) return false;
  return post.userId == previous.userId;
}

bool isContinuation(MmPost post, MmPost? previous) {
  if (!isSamePoster(post, previous)) return false;
  final gap = post.createAt - previous!.createAt;
  if (gap < 0 || gap > 5 * 60 * 1000) return false;
  final a = post.createdAt;
  final b = previous.createdAt;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String systemMessageText(MmPost post, Map<String, MmUser> users) {
  final actor = users[post.userId]?.displayName;
  final raw = post.message.trim();
  if (raw.isNotEmpty) return raw;
  return switch (post.type) {
    'system_join_channel' => '${actor ?? 'Someone'} joined the channel.',
    'system_leave_channel' => '${actor ?? 'Someone'} left the channel.',
    'system_add_to_channel' =>
      raw.isEmpty ? '${actor ?? 'Someone'} was added to the channel.' : raw,
    'system_remove_from_channel' =>
      raw.isEmpty ? '${actor ?? 'Someone'} was removed from the channel.' : raw,
    'system_join_team' => '${actor ?? 'Someone'} joined the team.',
    'system_leave_team' => '${actor ?? 'Someone'} left the team.',
    'system_header_change' => raw,
    'system_purpose_change' => raw,
    'system_displayname_change' => raw,
    _ => raw.isEmpty ? 'System message' : raw,
  };
}
