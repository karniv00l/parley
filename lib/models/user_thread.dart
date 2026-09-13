import 'post.dart';
import 'user.dart';

class MmUserThread {
  const MmUserThread({
    required this.id,
    required this.post,
    this.replyCount = 0,
    this.lastReplyAt = 0,
    this.lastViewedAt = 0,
    this.unreadReplies = 0,
    this.unreadMentions = 0,
    this.isFollowing = true,
    this.participants = const [],
  });

  final String id;
  final MmPost post;
  final int replyCount;
  final int lastReplyAt;
  final int lastViewedAt;
  final int unreadReplies;
  final int unreadMentions;
  final bool isFollowing;
  final List<MmUser> participants;

  bool get unread => unreadReplies > 0 || unreadMentions > 0;

  DateTime get bumpedAt {
    final raw = lastReplyAt > 0 ? lastReplyAt : post.createAt;
    return DateTime.fromMillisecondsSinceEpoch(raw);
  }

  MmUserThread copyWith({
    int? unreadReplies,
    int? unreadMentions,
    bool? isFollowing,
  }) {
    return MmUserThread(
      id: id,
      post: post,
      replyCount: replyCount,
      lastReplyAt: lastReplyAt,
      lastViewedAt: lastViewedAt,
      unreadReplies: unreadReplies ?? this.unreadReplies,
      unreadMentions: unreadMentions ?? this.unreadMentions,
      isFollowing: isFollowing ?? this.isFollowing,
      participants: participants,
    );
  }

  factory MmUserThread.fromPost(
    MmPost post, {
    bool following = true,
    int unreadReplies = 0,
    int unreadMentions = 0,
  }) {
    return MmUserThread(
      id: post.id,
      post: post,
      replyCount: post.replyCount,
      lastReplyAt: post.lastReplyAt,
      unreadReplies: unreadReplies,
      unreadMentions: unreadMentions,
      isFollowing: following || post.isFollowing,
      participants: post.participantUsers,
    );
  }

  factory MmUserThread.fromJson(Map<String, dynamic> json) {
    final rawPost = json['post'];
    final post = rawPost is Map
        ? MmPost.fromJson(Map<String, dynamic>.from(rawPost))
        : MmPost(
            id: json['id'] as String? ?? '',
            channelId: json['channel_id'] as String? ?? '',
            userId: json['user_id'] as String? ?? '',
            message: '',
            createAt: 0,
          );
    final participants = <MmUser>[];
    final rawParts = json['participants'];
    if (rawParts is List) {
      for (final item in rawParts) {
        if (item is Map && item['id'] != null) {
          participants.add(MmUser.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    if (participants.isEmpty) participants.addAll(post.participantUsers);
    return MmUserThread(
      id: json['id'] as String? ?? post.id,
      post: post,
      replyCount: _asInt(json['reply_count'], post.replyCount),
      lastReplyAt: _asInt(json['last_reply_at'], post.lastReplyAt),
      lastViewedAt: _asInt(json['last_viewed_at']),
      unreadReplies: _asInt(json['unread_replies']),
      unreadMentions: _asInt(json['unread_mentions']),
      isFollowing: json['is_following'] != false,
      participants: participants,
    );
  }
}

class MmUserThreadList {
  const MmUserThreadList({
    this.threads = const [],
    this.total = 0,
    this.totalUnreadThreads = 0,
    this.totalUnreadMentions = 0,
  });

  final List<MmUserThread> threads;
  final int total;
  final int totalUnreadThreads;
  final int totalUnreadMentions;

  factory MmUserThreadList.fromJson(Map<String, dynamic> json) {
    final raw = json['threads'];
    return MmUserThreadList(
      threads: raw is List
          ? [
              for (final item in raw)
                if (item is Map)
                  MmUserThread.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      total: _asInt(json['total']),
      totalUnreadThreads: _asInt(json['total_unread_threads']),
      totalUnreadMentions: _asInt(json['total_unread_mentions']),
    );
  }
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}
