class MmReaction {
  const MmReaction({
    required this.userId,
    required this.postId,
    required this.emojiName,
    required this.createAt,
  });

  final String userId;
  final String postId;
  final String emojiName;
  final int createAt;

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'post_id': postId,
    'emoji_name': emojiName,
    'create_at': createAt,
  };

  factory MmReaction.fromJson(Map<String, dynamic> json) {
    return MmReaction(
      userId: json['user_id'] as String? ?? '',
      postId: json['post_id'] as String? ?? '',
      emojiName: json['emoji_name'] as String? ?? '',
      createAt: json['create_at'] is int
          ? json['create_at'] as int
          : int.tryParse('${json['create_at']}') ?? 0,
    );
  }
}

class ReactionGroup {
  const ReactionGroup({required this.emojiName, required this.userIds});

  final String emojiName;
  final List<String> userIds;

  int get count => userIds.length;
  bool reactedBy(String userId) => userIds.contains(userId);

  static List<ReactionGroup> group(Iterable<MmReaction> reactions) {
    final map = <String, List<String>>{};
    for (final reaction in reactions) {
      map.putIfAbsent(reaction.emojiName, () => []).add(reaction.userId);
    }
    return [
      for (final entry in map.entries)
        ReactionGroup(emojiName: entry.key, userIds: entry.value),
    ];
  }
}

List<MmReaction> applyReactionEvent(
  Iterable<MmReaction> current,
  MmReaction reaction, {
  required bool added,
}) {
  final next = [
    for (final item in current)
      if (item.userId != reaction.userId ||
          item.emojiName != reaction.emojiName)
        item,
  ];
  if (added) next.add(reaction);
  return next;
}
