import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/models.dart';
import 'db/database.dart';

class CacheStore {
  CacheStore(this.db);

  final ParleyDatabase db;

  Future<void> putUsers(Iterable<MmUser> users) async {
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(db.cachedUsers, [
        for (final user in users)
          CachedUsersCompanion.insert(
            id: user.id,
            username: user.username,
            email: Value(user.email),
            firstName: Value(user.firstName),
            lastName: Value(user.lastName),
            nickname: Value(user.nickname),
            lastPictureUpdate: Value(user.lastPictureUpdate),
            json: jsonEncode(user.toJson()),
          ),
      ]);
    });
  }

  Future<void> putTeams(Iterable<MmTeam> teams) async {
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(db.cachedTeams, [
        for (final team in teams)
          CachedTeamsCompanion.insert(
            id: team.id,
            name: team.name,
            displayName: team.displayName,
            json: jsonEncode({
              'id': team.id,
              'name': team.name,
              'display_name': team.displayName,
              'description': team.description,
              'type': team.type,
            }),
          ),
      ]);
    });
  }

  Future<void> putChannels(Iterable<MmChannel> channels) async {
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(db.cachedChannels, [
        for (final channel in channels)
          CachedChannelsCompanion.insert(
            id: channel.id,
            teamId: channel.teamId,
            type: channel.type,
            name: channel.name,
            displayName: channel.displayName,
            lastPostAt: Value(channel.lastPostAt),
            mentionCount: Value(channel.mentionCount),
            msgCount: Value(channel.msgCount),
            unread: Value(channel.unread),
            json: jsonEncode({
              'id': channel.id,
              'team_id': channel.teamId,
              'type': channel.type,
              'name': channel.name,
              'display_name': channel.displayName,
              'header': channel.header,
              'purpose': channel.purpose,
              'last_post_at': channel.lastPostAt,
              'total_msg_count': channel.totalMsgCount,
              'delete_at': channel.deleteAt,
              'mention_count': channel.mentionCount,
              'msg_count': channel.msgCount,
            }),
          ),
      ]);
    });
  }

  Future<void> putPosts(Iterable<MmPost> posts) async {
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(db.cachedPosts, [
        for (final post in posts)
          CachedPostsCompanion.insert(
            id: post.id,
            channelId: post.channelId,
            userId: post.userId,
            rootId: Value(post.rootId),
            message: post.message,
            createAt: post.createAt,
            updateAt: Value(post.updateAt),
            deleteAt: Value(post.deleteAt),
            replyCount: Value(post.replyCount),
            json: jsonEncode({
              'id': post.id,
              'channel_id': post.channelId,
              'user_id': post.userId,
              'message': post.message,
              'create_at': post.createAt,
              'update_at': post.updateAt,
              'delete_at': post.deleteAt,
              'edit_at': post.editAt,
              'root_id': post.rootId,
              'parent_id': post.parentId,
              'type': post.type,
              'reply_count': post.replyCount,
              'last_reply_at': post.lastReplyAt,
              'participants': post.participants,
              'file_ids': post.fileIds,
            }),
          ),
      ]);
    });
  }

  Future<List<MmChannel>> channels() async {
    final rows = await db.select(db.cachedChannels).get();
    return [
      for (final row in rows)
        MmChannel.fromJson(jsonDecode(row.json) as Map<String, dynamic>)
            .copyWith(
              mentionCount: row.mentionCount,
              msgCount: row.msgCount,
              unread: row.unread,
            ),
    ];
  }

  Future<List<MmPost>> postsFor(String channelId) async {
    final query = db.select(db.cachedPosts)
      ..where((t) => t.channelId.equals(channelId))
      ..orderBy([(t) => OrderingTerm.asc(t.createAt)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        MmPost.fromJson(jsonDecode(row.json) as Map<String, dynamic>),
    ];
  }

  Future<Map<String, MmUser>> users() async {
    final rows = await db.select(db.cachedUsers).get();
    return {
      for (final row in rows)
        row.id: MmUser.fromJson(jsonDecode(row.json) as Map<String, dynamic>),
    };
  }
}
