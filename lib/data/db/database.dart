import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class CachedUsers extends Table {
  TextColumn get id => text()();
  TextColumn get username => text()();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get firstName => text().withDefault(const Constant(''))();
  TextColumn get lastName => text().withDefault(const Constant(''))();
  TextColumn get nickname => text().withDefault(const Constant(''))();
  IntColumn get lastPictureUpdate => integer().withDefault(const Constant(0))();
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedTeams extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get displayName => text()();
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedChannels extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get type => text()();
  TextColumn get name => text()();
  TextColumn get displayName => text()();
  IntColumn get lastPostAt => integer().withDefault(const Constant(0))();
  IntColumn get mentionCount => integer().withDefault(const Constant(0))();
  IntColumn get msgCount => integer().withDefault(const Constant(0))();
  BoolColumn get unread => boolean().withDefault(const Constant(false))();
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedPosts extends Table {
  TextColumn get id => text()();
  TextColumn get channelId => text()();
  TextColumn get userId => text()();
  TextColumn get rootId => text().withDefault(const Constant(''))();
  TextColumn get message => text()();
  IntColumn get createAt => integer()();
  IntColumn get updateAt => integer().withDefault(const Constant(0))();
  IntColumn get deleteAt => integer().withDefault(const Constant(0))();
  IntColumn get replyCount => integer().withDefault(const Constant(0))();
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedDrafts extends Table {
  TextColumn get key => text()();
  TextColumn get body => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [CachedUsers, CachedTeams, CachedChannels, CachedPosts, CachedDrafts],
)
class ParleyDatabase extends _$ParleyDatabase {
  ParleyDatabase() : super(_open());

  ParleyDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  static QueryExecutor _open() {
    return driftDatabase(name: 'parley_cache');
  }

  Future<void> clearAll() async {
    await transaction(() async {
      await delete(cachedPosts).go();
      await delete(cachedChannels).go();
      await delete(cachedTeams).go();
      await delete(cachedUsers).go();
      await delete(cachedDrafts).go();
    });
  }
}
