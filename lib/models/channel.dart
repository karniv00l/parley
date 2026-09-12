class MmChannel {
  const MmChannel({
    required this.id,
    required this.teamId,
    required this.type,
    required this.name,
    required this.displayName,
    this.header = '',
    this.purpose = '',
    this.lastPostAt = 0,
    this.lastRootPostAt = 0,
    this.totalMsgCount = 0,
    this.totalMsgCountRoot = 0,
    this.deleteAt = 0,
    this.msgCount = 0,
    this.mentionCount = 0,
    this.unread = false,
    this.muted = false,
    this.lastViewedAt = 0,
  });

  final String id;
  final String teamId;
  final String type;
  final String name;
  final String displayName;
  final String header;
  final String purpose;
  final int lastPostAt;
  final int lastRootPostAt;
  final int totalMsgCount;
  final int totalMsgCountRoot;
  final int deleteAt;
  final int msgCount;
  final int mentionCount;
  final bool unread;
  final bool muted;
  final int lastViewedAt;

  bool get isDm => type == 'D';
  bool get isGm => type == 'G';
  bool get isDirect => isDm || isGm;
  bool get isPrivate => type == 'P';
  bool get isOpen => type == 'O';
  bool get isDeleted => deleteAt > 0;

  String get title {
    if (displayName.isNotEmpty) return displayName;
    return name;
  }

  MmChannel copyWith({
    int? msgCount,
    int? mentionCount,
    bool? unread,
    bool? muted,
    int? lastPostAt,
    int? lastRootPostAt,
    int? totalMsgCount,
    int? totalMsgCountRoot,
    int? lastViewedAt,
  }) {
    return MmChannel(
      id: id,
      teamId: teamId,
      type: type,
      name: name,
      displayName: displayName,
      header: header,
      purpose: purpose,
      lastPostAt: lastPostAt ?? this.lastPostAt,
      lastRootPostAt: lastRootPostAt ?? this.lastRootPostAt,
      totalMsgCount: totalMsgCount ?? this.totalMsgCount,
      totalMsgCountRoot: totalMsgCountRoot ?? this.totalMsgCountRoot,
      deleteAt: deleteAt,
      msgCount: msgCount ?? this.msgCount,
      mentionCount: mentionCount ?? this.mentionCount,
      unread: unread ?? this.unread,
      muted: muted ?? this.muted,
      lastViewedAt: lastViewedAt ?? this.lastViewedAt,
    );
  }

  factory MmChannel.fromJson(Map<String, dynamic> json) {
    return MmChannel(
      id: json['id'] as String? ?? '',
      teamId: json['team_id'] as String? ?? '',
      type: json['type'] as String? ?? 'O',
      name: json['name'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      header: json['header'] as String? ?? '',
      purpose: json['purpose'] as String? ?? '',
      lastPostAt: _asInt(json['last_post_at']),
      lastRootPostAt: _asInt(json['last_root_post_at']),
      totalMsgCount: _asInt(json['total_msg_count']),
      totalMsgCountRoot: _asInt(json['total_msg_count_root']),
      deleteAt: _asInt(json['delete_at']),
      msgCount: _asInt(json['msg_count']),
      mentionCount: _asInt(json['mention_count']),
      muted: _isMuted(json['notify_props']),
    );
  }
}

class MmChannelCategory {
  const MmChannelCategory({
    required this.id,
    required this.displayName,
    required this.type,
    this.channelIds = const [],
    this.sortOrder = 0,
  });

  final String id;
  final String displayName;
  final String type;
  final List<String> channelIds;
  final int sortOrder;

  String get label {
    return switch (type) {
      'favorites' => displayName.isEmpty ? 'Favorites' : displayName,
      'channels' => displayName.isEmpty ? 'Channels' : displayName,
      'direct_messages' => displayName.isEmpty ? 'Direct' : displayName,
      _ => displayName.isEmpty ? 'Channels' : displayName,
    };
  }

  factory MmChannelCategory.fromJson(Map<String, dynamic> json) {
    return MmChannelCategory(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      type: json['type'] as String? ?? 'custom',
      channelIds: [
        for (final id in json['channel_ids'] as List? ?? const []) '$id',
      ],
      sortOrder: _asInt(json['sort_order']),
    );
  }
}

class ChannelStats {
  const ChannelStats({
    this.memberCount = 0,
    this.pinnedCount = 0,
    this.filesCount = 0,
  });

  final int memberCount;
  final int pinnedCount;
  final int filesCount;

  factory ChannelStats.fromJson(Map<String, dynamic> json) {
    return ChannelStats(
      memberCount: _asInt(json['member_count']),
      pinnedCount: _asInt(json['pinnedpost_count']),
      filesCount: _asInt(json['files_count']),
    );
  }
}

bool _isMuted(Object? raw) {
  if (raw is! Map) return false;
  return raw['mark_unread'] == 'mention';
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}
