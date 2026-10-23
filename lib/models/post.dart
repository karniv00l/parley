import 'dart:convert';

import '../core/json.dart';
import 'attachment.dart';
import 'file_info.dart';
import 'reaction.dart';
import 'user.dart';

enum PostDelivery { sent, sending, failed }

class MmPost {
  const MmPost({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.message,
    required this.createAt,
    this.updateAt = 0,
    this.deleteAt = 0,
    this.editAt = 0,
    this.rootId = '',
    this.parentId = '',
    this.originalId = '',
    this.type = '',
    this.props = const {},
    this.hashtags = '',
    this.pendingPostId = '',
    this.replyCount = 0,
    this.lastReplyAt = 0,
    this.participants = const [],
    this.participantUsers = const [],
    this.fileIds = const [],
    this.metadata,
    this.isFollowing = false,
    this.isPinned = false,
    this.delivery = PostDelivery.sent,
  });

  final String id;
  final String channelId;
  final String userId;
  final String message;
  final int createAt;
  final int updateAt;
  final int deleteAt;
  final int editAt;
  final String rootId;
  final String parentId;
  final String originalId;
  final String type;
  final Map<String, dynamic> props;
  final String hashtags;
  final String pendingPostId;
  final int replyCount;
  final int lastReplyAt;
  final List<String> participants;
  final List<MmUser> participantUsers;
  final List<String> fileIds;
  final MmPostMetadata? metadata;
  final bool isFollowing;
  final bool isPinned;
  final PostDelivery delivery;

  bool get isSending => delivery == PostDelivery.sending;

  /// Local placeholder for a message that hasn't been confirmed by the server.
  bool get isOptimistic => pendingPostId.isNotEmpty && id == pendingPostId;
  bool get isFailed => delivery == PostDelivery.failed;

  bool get fromWebhook => asBool(props['from_webhook']);
  bool get fromBot => asBool(props['from_bot']);
  bool get isIntegration => fromWebhook || fromBot;

  String get overrideUsername {
    final raw = props['override_username'];
    return raw == null ? '' : '$raw'.trim();
  }

  bool get useUserIcon => asBool(props['use_user_icon']);

  String get overrideIconUrl {
    final raw = props['override_icon_url'];
    return raw == null ? '' : '$raw'.trim();
  }

  String authorName(MmUser? user) {
    if (overrideUsername.isNotEmpty && isIntegration) return overrideUsername;
    if (user != null) return user.displayName;
    return 'someone';
  }

  bool showsBotBadge(MmUser? user) => isIntegration || (user?.isBot ?? false);

  bool get isRoot => rootId.isEmpty || rootId == id;
  bool get isDeleted => deleteAt > 0 || type == 'system_fake_parent_deleted';

  /// A real post removed during this session; shown as "(message deleted)".
  bool get isTombstone => deleteAt > 0 && type != 'system_fake_parent_deleted';
  bool get isSystem => type.startsWith('system_');

  /// Membership churn hidden by the "join/leave messages" preference.
  bool get isJoinLeave => const {
    'system_join_channel',
    'system_leave_channel',
    'system_add_to_channel',
    'system_remove_from_channel',
    'system_join_team',
    'system_leave_team',
    'system_add_to_team',
    'system_remove_from_team',
  }.contains(type);
  bool get hasThread => replyCount > 0;
  bool get isEdited => editAt > 0;

  bool get isUrgent {
    final raw = props['priority'];
    if (raw is String) return raw.toLowerCase() == 'urgent';
    if (raw is Map) {
      return '${raw['priority']}'.toLowerCase() == 'urgent';
    }
    return false;
  }

  bool mentionsUser(MmUser user) {
    final raw = props['mentions'];
    if (raw is List && raw.map((e) => '$e').contains(user.id)) return true;
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.map((e) => '$e').contains(user.id)) {
          return true;
        }
      } catch (_) {}
    }
    return mentionsUsername(user.username);
  }

  bool mentionsUsername(String username) {
    if (username.isEmpty) return false;
    final name = RegExp.escape(username);
    return RegExp(
      '(^|\\s)@($name|channel|all|here)\\b',
      caseSensitive: false,
    ).hasMatch(message);
  }

  List<MmReaction> get reactions => metadata?.reactions ?? const [];
  List<MmFileInfo> get files => metadata?.files ?? const [];
  List<MmEmbed> get embeds => metadata?.embeds ?? const [];
  List<MmAttachment> get attachments {
    final raw = props['attachments'];
    if (raw is! List) return metadata?.attachments ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => MmAttachment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  DateTime get createdAt =>
      DateTime.fromMillisecondsSinceEpoch(createAt, isUtc: true).toLocal();

  MmPost copyWith({
    String? message,
    int? updateAt,
    int? deleteAt,
    int? editAt,
    int? replyCount,
    int? lastReplyAt,
    List<String>? participants,
    List<MmUser>? participantUsers,
    List<String>? fileIds,
    MmPostMetadata? metadata,
    Map<String, dynamic>? props,
    bool? isFollowing,
    bool? isPinned,
    PostDelivery? delivery,
  }) {
    return MmPost(
      id: id,
      channelId: channelId,
      userId: userId,
      message: message ?? this.message,
      createAt: createAt,
      updateAt: updateAt ?? this.updateAt,
      deleteAt: deleteAt ?? this.deleteAt,
      editAt: editAt ?? this.editAt,
      rootId: rootId,
      parentId: parentId,
      originalId: originalId,
      type: type,
      props: props ?? this.props,
      hashtags: hashtags,
      pendingPostId: pendingPostId,
      replyCount: replyCount ?? this.replyCount,
      lastReplyAt: lastReplyAt ?? this.lastReplyAt,
      participants: participants ?? this.participants,
      participantUsers: participantUsers ?? this.participantUsers,
      fileIds: fileIds ?? this.fileIds,
      metadata: metadata ?? this.metadata,
      isFollowing: isFollowing ?? this.isFollowing,
      isPinned: isPinned ?? this.isPinned,
      delivery: delivery ?? this.delivery,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'channel_id': channelId,
    'user_id': userId,
    'message': message,
    'create_at': createAt,
    'update_at': updateAt,
    'delete_at': deleteAt,
    'edit_at': editAt,
    'root_id': rootId,
    'parent_id': parentId,
    'original_id': originalId,
    'type': type,
    'props': props,
    'hashtags': hashtags,
    'pending_post_id': pendingPostId,
    'reply_count': replyCount,
    'last_reply_at': lastReplyAt,
    'participants': [
      if (participantUsers.isNotEmpty)
        for (final user in participantUsers) user.toJson()
      else
        ...participants,
    ],
    'file_ids': fileIds,
    if (metadata != null) 'metadata': metadata!.toJson(),
    'is_following': isFollowing,
    'is_pinned': isPinned,
  };

  factory MmPost.fromJson(Map<String, dynamic> json) {
    final metadataJson = json['metadata'];
    final fileIds = <String>[];
    final rawIds = json['file_ids'] ?? json['filenames'];
    if (rawIds is List) {
      fileIds.addAll(rawIds.map((e) => '$e'));
    }
    final participants = <String>[];
    final participantUsers = <MmUser>[];
    final rawParts = json['participants'];
    if (rawParts is List) {
      for (final p in rawParts) {
        if (p is String) {
          participants.add(p);
        } else if (p is Map && p['id'] != null) {
          final map = Map<String, dynamic>.from(p);
          participants.add('${map['id']}');
          if (map['username'] != null) {
            participantUsers.add(MmUser.fromJson(map));
          }
        }
      }
    }
    return MmPost(
      id: json['id'] as String? ?? '',
      channelId: json['channel_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      message: json['message'] as String? ?? '',
      createAt: asInt(json['create_at']),
      updateAt: asInt(json['update_at']),
      deleteAt: asInt(json['delete_at']),
      editAt: asInt(json['edit_at']),
      rootId: json['root_id'] as String? ?? '',
      parentId: json['parent_id'] as String? ?? '',
      originalId: json['original_id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      props: asStringMap(json['props']),
      hashtags: json['hashtags'] as String? ?? '',
      pendingPostId: json['pending_post_id'] as String? ?? '',
      replyCount: asInt(json['reply_count']),
      lastReplyAt: asInt(json['last_reply_at']),
      participants: participants,
      participantUsers: participantUsers,
      fileIds: fileIds,
      metadata: metadataJson is Map
          ? MmPostMetadata.fromJson(Map<String, dynamic>.from(metadataJson))
          : null,
      isFollowing: json['is_following'] == true,
      isPinned: json['is_pinned'] == true,
    );
  }
}

class MmPostMetadata {
  const MmPostMetadata({
    this.reactions = const [],
    this.files = const [],
    this.attachments = const [],
    this.embeds = const [],
  });

  final List<MmReaction> reactions;
  final List<MmFileInfo> files;
  final List<MmAttachment> attachments;
  final List<MmEmbed> embeds;

  MmPostMetadata copyWith({
    List<MmReaction>? reactions,
    List<MmFileInfo>? files,
    List<MmAttachment>? attachments,
    List<MmEmbed>? embeds,
  }) {
    return MmPostMetadata(
      reactions: reactions ?? this.reactions,
      files: files ?? this.files,
      attachments: attachments ?? this.attachments,
      embeds: embeds ?? this.embeds,
    );
  }

  Map<String, dynamic> toJson() => {
    'reactions': [for (final reaction in reactions) reaction.toJson()],
    'files': [for (final file in files) file.toJson()],
    'attachments': [for (final item in attachments) item.toJson()],
    'embeds': [for (final embed in embeds) embed.toJson()],
  };

  factory MmPostMetadata.fromJson(Map<String, dynamic> json) {
    return MmPostMetadata(
      reactions: (json['reactions'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MmReaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      files: (json['files'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MmFileInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      attachments: (json['attachments'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MmAttachment.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      embeds: (json['embeds'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => MmEmbed.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MmEmbed {
  const MmEmbed({
    this.type = '',
    this.url = '',
    this.imageUrl = '',
    this.title = '',
    this.description = '',
    this.siteName = '',
    this.quoted,
    this.quotedChannel = '',
  });

  final String type;
  final String url;
  final String imageUrl;
  final String title;
  final String description;
  final String siteName;

  /// For `permalink` embeds: the linked post and its channel's display name.
  final MmPost? quoted;
  final String quotedChannel;

  bool get isOpenGraph => type == 'opengraph';
  bool get isPermalink => type == 'permalink' && quoted != null;
  bool get hasPreview => title.isNotEmpty || description.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'type': type,
    'url': url,
    'data': {
      'title': title,
      'description': description,
      'site_name': siteName,
      if (imageUrl.isNotEmpty)
        'images': [
          {'url': imageUrl, 'secure_url': imageUrl},
        ],
      if (quoted != null) ...{
        'post_id': quoted!.id,
        'post': quoted!.toJson(),
        'channel_display_name': quotedChannel,
      },
    },
  };

  /// Accepts a post-metadata embed (`{type, url, data}`) or a bare
  /// `/api/v4/opengraph` response.
  factory MmEmbed.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    final data = raw is Map ? Map<String, dynamic>.from(raw) : json;
    var imageUrl = json['type'] == 'image' ? json['url'] as String? ?? '' : '';
    final images = data['images'];
    if (images is List && images.isNotEmpty && images.first is Map) {
      final first = Map<String, dynamic>.from(images.first as Map);
      final secure = first['secure_url'] as String? ?? '';
      imageUrl = secure.isNotEmpty ? secure : first['url'] as String? ?? '';
    }
    return MmEmbed(
      type: json['type'] as String? ?? '',
      url: json['url'] as String? ?? '',
      imageUrl: imageUrl,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      siteName: data['site_name'] as String? ?? '',
      quoted: data['post'] is Map
          ? MmPost.fromJson(Map<String, dynamic>.from(data['post'] as Map))
          : null,
      quotedChannel: data['channel_display_name'] as String? ?? '',
    );
  }
}

class MmPostList {
  const MmPostList({
    required this.order,
    required this.posts,
    this.nextPostId = '',
    this.prevPostId = '',
    this.hasNext = false,
  });

  final List<String> order;
  final Map<String, MmPost> posts;
  final String nextPostId;
  final String prevPostId;
  final bool hasNext;

  List<MmPost> get chronological {
    final list = <MmPost>[];
    for (final id in order.reversed) {
      final post = posts[id];
      if (post != null) list.add(post);
    }
    return list;
  }

  factory MmPostList.fromJson(Map<String, dynamic> json) {
    final posts = <String, MmPost>{};
    final raw = json['posts'];
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is Map) {
          posts['$key'] = MmPost.fromJson(Map<String, dynamic>.from(value));
        }
      });
    }
    return MmPostList(
      order: (json['order'] as List? ?? const []).map((e) => '$e').toList(),
      posts: posts,
      nextPostId: json['next_post_id'] as String? ?? '',
      prevPostId: json['prev_post_id'] as String? ?? '',
      hasNext: json['has_next'] == true,
    );
  }
}

List<String> threadParticipantIds(MmPost root, Iterable<MmPost> channelPosts) {
  final ids = <String>[];
  final seen = <String>{};
  void add(String id) {
    if (id.isEmpty || !seen.add(id)) return;
    ids.add(id);
  }

  for (final id in root.participants) {
    add(id);
  }
  for (final post in channelPosts) {
    if (post.isDeleted || post.isSystem) continue;
    if (post.rootId == root.id) add(post.userId);
  }
  return ids;
}
