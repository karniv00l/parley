import '../core/json.dart';

class MmChannelBookmark {
  const MmChannelBookmark({
    required this.id,
    required this.displayName,
    this.type = 'link',
    this.linkUrl = '',
    this.fileId = '',
  });

  final String id;
  final String displayName;
  final String type;
  final String linkUrl;
  final String fileId;

  factory MmChannelBookmark.fromJson(Map<String, dynamic> json) {
    return MmChannelBookmark(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      type: json['type'] as String? ?? 'link',
      linkUrl: json['link_url'] as String? ?? '',
      fileId: json['file_id'] as String? ?? '',
    );
  }
}

class MmCustomEmoji {
  const MmCustomEmoji({
    required this.id,
    required this.name,
    this.creatorId = '',
  });

  final String id;
  final String name;
  final String creatorId;

  factory MmCustomEmoji.fromJson(Map<String, dynamic> json) {
    return MmCustomEmoji(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      creatorId: json['creator_id'] as String? ?? '',
    );
  }
}

class MmSlashCommand {
  const MmSlashCommand({
    required this.trigger,
    this.autoCompleteDesc = '',
    this.autoCompleteHint = '',
  });

  final String trigger;
  final String autoCompleteDesc;
  final String autoCompleteHint;

  factory MmSlashCommand.fromJson(Map<String, dynamic> json) {
    return MmSlashCommand(
      trigger: json['trigger'] as String? ?? '',
      autoCompleteDesc: json['auto_complete_desc'] as String? ?? '',
      autoCompleteHint: json['auto_complete_hint'] as String? ?? '',
    );
  }
}

class MmScheduledPost {
  const MmScheduledPost({
    required this.id,
    required this.channelId,
    required this.message,
    required this.scheduledAt,
    this.errorCode = '',
  });

  final String id;
  final String channelId;
  final String message;
  final int scheduledAt;
  final String errorCode;

  factory MmScheduledPost.fromJson(Map<String, dynamic> json) {
    return MmScheduledPost(
      id: json['id'] as String? ?? '',
      channelId: json['channel_id'] as String? ?? '',
      message: json['message'] as String? ?? '',
      scheduledAt: asInt(json['scheduled_at']),
      errorCode: json['error_code'] as String? ?? '',
    );
  }
}

class MmCustomStatus {
  const MmCustomStatus({this.emoji = '', this.text = '', this.expiresAt = 0});

  final String emoji;
  final String text;
  final int expiresAt;

  bool get isEmpty => emoji.isEmpty && text.isEmpty;

  factory MmCustomStatus.fromJson(Object? raw) {
    if (raw is! Map) return const MmCustomStatus();
    return MmCustomStatus(
      emoji: raw['emoji'] as String? ?? '',
      text: raw['text'] as String? ?? '',
      expiresAt: asInt(raw['expires_at']),
    );
  }
}
