import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/mattermost_api.dart';
import '../../api/websocket/mm_websocket.dart';
import '../../core/channel_label.dart';
import '../../core/json.dart';
import '../../core/logger.dart';
import '../../data/cache_store.dart';
import '../../fixtures/demo_workspace.dart';
import '../../models/models.dart';
import '../providers.dart';
import 'sidebar_layout.dart';
import 'workspace_event.dart';

class WorkspaceCoordinator {
  WorkspaceCoordinator(this.ref) {
    ref.onDispose(_disposeSockets);
  }

  final Ref ref;

  MattermostApi? _api;
  MattermostWebsocket? _ws;
  StreamSubscription<MmWsEvent>? _wsEvents;
  StreamSubscription<WsStatus>? _wsStatus;
  int _lastSince = 0;
  int _loadGen = 0;
  String? _prevChannelId;
  bool _restoredThread = false;
  final Map<String, Timer> _typingPrune = {};

  SessionState get _session => ref.read(sessionControllerProvider);
  TimelineState get _timeline => ref.read(timelineControllerProvider);
  ThreadsState get _threads => ref.read(threadsControllerProvider);
  ComposerState get _composer => ref.read(composerControllerProvider);
  ChromeState get _chrome => ref.read(chromeControllerProvider);

  void _setSession(SessionState Function(SessionState current) fn) {
    ref.read(sessionControllerProvider.notifier).update(fn);
  }

  void _setTimeline(TimelineState Function(TimelineState current) fn) {
    ref.read(timelineControllerProvider.notifier).update(fn);
  }

  void _setThreads(ThreadsState Function(ThreadsState current) fn) {
    ref.read(threadsControllerProvider.notifier).update(fn);
  }

  void _setComposer(ComposerState Function(ComposerState current) fn) {
    ref.read(composerControllerProvider.notifier).update(fn);
  }

  void _setChrome(ChromeState Function(ChromeState current) fn) {
    ref.read(chromeControllerProvider.notifier).update(fn);
  }

  Future<void> reset() async {
    MmUser.nameFormat = 'username';
    await _disposeSockets();
    _api = null;
    _lastSince = 0;
    _loadGen++;
    _prevChannelId = null;
    _restoredThread = false;
    unawaited(ref.read(sessionStoreProvider).clearWorkspaceNav());
    ref.read(sessionControllerProvider.notifier).set(const SessionState());
    ref.read(timelineControllerProvider.notifier).set(const TimelineState());
    ref.read(threadsControllerProvider.notifier).set(const ThreadsState());
    ref.read(composerControllerProvider.notifier).set(const ComposerState());
    ref.read(chromeControllerProvider.notifier).set(const ChromeState());
  }

  Future<void> bootstrap() async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    if (session.demo) {
      _loadDemo();
      unawaited(refreshDrafts());
      return;
    }
    _api = MattermostApi(
      baseUrl: session.baseUrl,
      token: session.token,
      trustBadCertificates: session.trustBadCertificates,
    );
    await _hydrateCache();
    await refreshWorkspace();
    await _connectWs(session);
  }

  Future<void> _hydrateCache() async {
    try {
      final cache = CacheStore(ref.read(databaseProvider));
      final teams = await cache.teams();
      final channels = await cache.channels();
      final users = await cache.users();
      if (channels.isEmpty) return;
      final location = await ref.read(sessionStoreProvider).readLastLocation();
      MmTeam? team;
      if (location.teamId != null) {
        for (final item in teams) {
          if (item.id == location.teamId) {
            team = item;
            break;
          }
        }
      }
      team ??= teams.isEmpty ? null : teams.first;
      String? selected;
      if (location.channelId != null) {
        for (final channel in channels) {
          if (channel.id == location.channelId) {
            selected = channel.id;
            break;
          }
        }
      }
      selected ??= channels.first.id;
      final posts = <String, List<MmPost>>{};
      final cached = await cache.postsFor(selected);
      if (cached.isNotEmpty) posts[selected] = cached;
      final store = ref.read(sessionStoreProvider);
      final categories = team == null
          ? const <MmChannelCategory>[]
          : await store.readCategories(team.id);
      _setSession(
        (s) => s.copyWith(
          teams: teams,
          team: team,
          channels: channels,
          users: users,
          selectedChannelId: selected,
          categories: categories,
        ),
      );
      final prefs = await store.readPreferences();
      if (prefs != null) _applyPreferences(prefs);
      _setTimeline((s) => s.copyWith(posts: posts, loading: false));
    } catch (_) {}
  }

  void _loadDemo() {
    MmUser.nameFormat = 'full_name';
    _setChrome(
      (s) => s.copyWith(prefs: s.prefs.copyWith(nameFormat: 'full_name')),
    );
    final users = {for (final user in DemoWorkspace.users) user.id: user};
    final posts = {
      for (final entry in DemoWorkspace.posts.entries)
        entry.key: List<MmPost>.from(entry.value),
    };
    _setSession(
      (_) => SessionState(
        teams: const [DemoWorkspace.team],
        team: DemoWorkspace.team,
        channels: DemoWorkspace.channels,
        selectedChannelId: DemoWorkspace.eng.id,
        users: users,
        statuses: {
          DemoWorkspace.jules.id: 'online',
          DemoWorkspace.dev.id: 'away',
          DemoWorkspace.me.id: 'online',
        },
        channelMembers: {
          DemoWorkspace.eng.id: [
            DemoWorkspace.me.id,
            DemoWorkspace.jules.id,
            DemoWorkspace.dev.id,
          ],
          DemoWorkspace.incident.id: [
            DemoWorkspace.me.id,
            DemoWorkspace.jules.id,
            DemoWorkspace.dev.id,
          ],
          DemoWorkspace.dmJules.id: [
            DemoWorkspace.me.id,
            DemoWorkspace.jules.id,
          ],
          DemoWorkspace.dmDev.id: [DemoWorkspace.me.id, DemoWorkspace.dev.id],
        },
        channelStats: {
          DemoWorkspace.eng.id: ChannelStats(
            memberCount: 3,
            pinnedCount: 0,
            filesCount: [
              for (final post
                  in DemoWorkspace.posts[DemoWorkspace.eng.id] ??
                      const <MmPost>[])
                ...post.fileIds,
            ].length,
          ),
          DemoWorkspace.incident.id: const ChannelStats(memberCount: 3),
        },
      ),
    );
    _setTimeline((_) => TimelineState(posts: posts));
  }

  Future<void> refreshWorkspace() async {
    final api = _api;
    final session = ref.read(authControllerProvider).session;
    if (api == null || session == null) return;
    _setTimeline(
      (s) => s.copyWith(
        loading: _session.channels.isEmpty && _timeline.posts.isEmpty,
      ),
    );
    _setChrome((s) => s.copyWith(clearError: true));
    try {
      final teams = await api.myTeams();
      final location = await ref.read(sessionStoreProvider).readLastLocation();
      MmTeam? team = _session.team;
      if (team == null && location.teamId != null) {
        for (final item in teams) {
          if (item.id == location.teamId) {
            team = item;
            break;
          }
        }
      }
      team ??= teams.isEmpty ? null : teams.first;
      var channels = <MmChannel>[];
      if (team != null) {
        channels = await api.myChannels(team.id);
        try {
          final extras = await api.myDirectChannels();
          final seen = {for (final c in channels) c.id};
          for (final extra in extras) {
            if (!seen.contains(extra.id)) channels.add(extra);
          }
        } catch (_) {}
      }
      try {
        final members = await api.channelMembersUnreads(session.user.id);
        logger.d(
          'unread snapshot channels=${channels.length} members=${members.length}',
        );
        channels = _withUnreads(channels, members);
        final flagged = [
          for (final c in channels)
            if (c.unread || c.mentionCount > 0 || c.msgCount > 0)
              '${c.title}:${c.msgCount}/${c.mentionCount}',
        ];
        logger.d('unreads ${flagged.isEmpty ? '(none)' : flagged.join(', ')}');
      } catch (error) {
        logger.w('unread refresh failed: $error');
      }

      channels = channels.where((c) => !c.isDeleted).toList()
        ..sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      final firstLoad = _session.team == null;
      String? selected = _session.selectedChannelId;
      if ((firstLoad || selected == null) && location.channelId != null) {
        for (final channel in channels) {
          if (channel.id == location.channelId) {
            selected = channel.id;
            break;
          }
        }
      }
      selected ??= channels
          .cast<MmChannel?>()
          .firstWhere(
            (c) => c?.name == 'town-square' || c?.name == 'off-topic',
            orElse: () => channels.isEmpty ? null : channels.first,
          )
          ?.id;

      final userIds = <String>{session.user.id};
      final membersByChannel = Map<String, List<String>>.from(
        _session.channelMembers,
      );
      final directs = channels.where((c) => c.isDirect).toList();
      for (final channel in directs) {
        userIds.addAll(dmPeerIds(channel.name, session.user.id));
      }
      final memberEntries = await Future.wait([
        for (final channel in directs)
          api
              .channelMemberIds(channel.id)
              .then(
                (ids) => MapEntry(channel.id, ids),
                onError: (_, _) => MapEntry(channel.id, const <String>[]),
              ),
      ]);
      for (final entry in memberEntries) {
        membersByChannel[entry.key] = entry.value;
        userIds.addAll(entry.value);
      }
      final users = Map<String, MmUser>.from(_session.users);
      users[session.user.id] = session.user;
      try {
        for (final user in await api.usersByIds(userIds.toList())) {
          users[user.id] = user;
        }
      } catch (_) {}

      Map<String, String> statuses = Map.of(_session.statuses);
      try {
        statuses = await api.statuses(users.keys.toList());
      } catch (_) {}

      final previousSelected = _session.selectedChannelId;
      final keepThread = _threads.threadRootId != null;
      channels = _withoutViewedUnreads(channels, selectedId: selected);
      _setSession(
        (s) => s.copyWith(
          teams: teams,
          team: team,
          channels: channels,
          selectedChannelId: selected,
          users: users,
          channelMembers: membersByChannel,
          statuses: statuses,
        ),
      );
      _setTimeline((s) => s.copyWith(loading: false));
      if (selected != null && (firstLoad || selected != previousSelected)) {
        await openChannel(selected, keepThread: keepThread || firstLoad);
      } else if (selected != null) {
        unawaited(_loadPosts(selected, gen: ++_loadGen));
        unawaited(_loadChannelMembers(selected));
        unawaited(_loadChannelStats(selected));
        if (_session.focused) unawaited(_markViewed(selected));
      }
      if (!_restoredThread) {
        _restoredThread = true;
        if (location.threadRootId != null &&
            location.threadRootId!.isNotEmpty) {
          unawaited(openThread(location.threadRootId!));
        }
      }
      if (team != null) {
        unawaited(_loadCategories(session.user.id, team.id));
      }
      unawaited(_loadPreferences(session.user.id));
      unawaited(refreshDrafts());
      unawaited(loadParityExtras());
      try {
        final cache = CacheStore(ref.read(databaseProvider));
        await cache.putTeams(teams);
        await cache.putChannels(channels);
        await cache.putUsers(users.values);
      } catch (_) {}
    } catch (error) {
      _setTimeline((s) => s.copyWith(loading: false));
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> selectTeam(MmTeam team) async {
    _setSession((s) => s.copyWith(team: team, clearSelected: true));
    _setThreads((s) => s.copyWith(clearThread: true));
    await refreshWorkspace();
    unawaited(_persistLocation());
  }

  Future<void> openChannel(
    String channelId, {
    bool keepThread = false,
    bool fromHistory = false,
    bool keepRail = false,
    bool markViewed = true,
  }) async {
    _prevChannelId = _session.selectedChannelId;
    final gen = ++_loadGen;
    var history = List<String>.from(_session.channelHistory);
    var index = _session.historyIndex;
    if (!fromHistory) {
      history = history.sublist(0, (index + 1).clamp(0, history.length));
      if (history.isEmpty || history.last != channelId) {
        history = [...history, channelId];
      }
      index = history.length - 1;
    }
    MmChannel? opened;
    for (final channel in _session.channels) {
      if (channel.id == channelId) {
        opened = channel;
        break;
      }
    }
    final cutoff = opened != null && opened.unread ? opened.lastViewedAt : 0;
    var existing = _timeline.posts[channelId] ?? const <MmPost>[];
    if (existing.isEmpty && !ref.read(authControllerProvider).isDemo) {
      try {
        existing = await CacheStore(ref.read(databaseProvider))
            .postsFor(channelId);
      } catch (_) {}
      if (gen != _loadGen) return;
    }
    final switching = _session.selectedChannelId != channelId;
    _unhideDirect(channelId);
    _setSession(
      (s) => s.copyWith(
        selectedChannelId: channelId,
        focusedChannelId: channelId,
        channelHistory: history,
        historyIndex: index,
      ),
    );
    _setChrome(
      (s) => s.copyWith(
        rail: keepRail ? s.rail : RailSection.channels,
        findOpen: switching ? false : s.findOpen,
        findQuery: switching ? '' : s.findQuery,
      ),
    );
    _setTimeline(
      (s) => s.copyWith(
        posts: existing.isNotEmpty
            ? {...s.posts, channelId: existing}
            : s.posts,
        loading: existing.isEmpty,
        hasMore: true,
        newLineAt: cutoff,
        clearScrollTo: switching,
      ),
    );
    _setComposer((s) => s.copyWith(clearEditing: switching));
    if (!keepThread) {
      _setThreads((s) => s.copyWith(clearThread: true));
    }
    if (ref.read(authControllerProvider).isDemo) {
      _setTimeline((s) => s.copyWith(loading: false));
      return;
    }
    unawaited(_loadPosts(channelId, gen: gen));
    if (markViewed) unawaited(_markViewed(channelId));
    unawaited(_loadChannelMembers(channelId));
    unawaited(_loadChannelStats(channelId));
    unawaited(loadBookmarks(channelId));
    unawaited(_persistLocation());
  }

  Future<int> userLastActivity(String userId) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return 0;
    try {
      return await api.userLastActivity(userId);
    } catch (_) {
      return 0;
    }
  }

  Future<void> openDirect(String userId) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null || userId.isEmpty) return;
    final existing = findDirectChannel(_session.channels, me, userId);
    if (existing != null) {
      await openChannel(existing.id);
      return;
    }
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      final channel = await api.createDirect(me, userId);
      _setSession(
        (s) => s.copyWith(
          channels: [
            for (final item in s.channels)
              if (item.id != channel.id) item,
            channel,
          ],
        ),
      );
      await openChannel(channel.id);
    } catch (error) {
      logger.w('openDirect failed: $error');
    }
  }

  Future<void> addUserToChannel({
    required String channelId,
    required String userId,
  }) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      await api.addChannelMember(channelId: channelId, userId: userId);
      final existing = _session.channelMembers[channelId] ?? const <String>[];
      final members = [...existing, if (!existing.contains(userId)) userId];
      _setSession(
        (s) => s.copyWith(
          channelMembers: {...s.channelMembers, channelId: members},
        ),
      );
    } catch (error) {
      logger.w('addUserToChannel failed: $error');
    }
  }

  Future<void> _loadChannelStats(String channelId) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      final stats = await api.channelStats(channelId);
      if (_session.selectedChannelId != channelId) return;
      _setSession(
        (s) => s.copyWith(channelStats: {...s.channelStats, channelId: stats}),
      );
    } catch (_) {}
  }

  Future<void> _loadPreferences(String userId) async {
    final api = _api;
    if (api == null) return;
    try {
      final config = await api.clientConfig();
      final prefs = await api.preferences(userId);
      final snapshot = {
        'name_display': config.teammateNameDisplay,
        'lock_name_display': config.lockTeammateNameDisplay,
        'preferences': prefs,
      };
      _applyPreferences(snapshot);
      unawaited(ref.read(sessionStoreProvider).savePreferences(snapshot));
    } catch (_) {}
  }

  /// Applies a `{name_display, lock_name_display, preferences}` snapshot, from
  /// the server or from the launch cache.
  void _applyPreferences(Map<String, dynamic> snapshot) {
    final starred = <String>{};
    final flagged = <String>{};
    final hidden = <String>{};
    final values = <String, String>{};
    for (final pref in snapshot['preferences'] as List? ?? const []) {
      if (pref is! Map) continue;
      final category = pref['category'] as String? ?? '';
      final name = pref['name'] as String? ?? '';
      final value = pref['value'] as String? ?? '';
      if (name.isEmpty) continue;
      values['$category/$name'] = value;
      if ((category == 'direct_channel_show' ||
              category == 'group_channel_show') &&
          value == 'false') {
        hidden.add(name);
      }
      if (value != 'true') continue;
      if (category == 'favorite') starred.add(name);
      if (category == 'flagged_post') flagged.add(name);
    }
    var nameFormat = snapshot['name_display'] as String? ?? 'username';
    if (snapshot['lock_name_display'] != true) {
      nameFormat = values['display_settings/name_format'] ?? nameFormat;
    }
    final hiddenDms = {
      for (final id in hidden)
        if (_session.channels.any((c) => c.id == id && c.isDirect)) id,
    };
    MmUser.nameFormat = nameFormat;
    _setSession(
      (s) => s.copyWith(
        starredChannelIds: starred,
        hiddenDmIds: hiddenDms,
        users: {...s.users},
      ),
    );
    _setChrome(
      (s) => s.copyWith(
        flaggedPostIds: flagged,
        prefs: UserPrefs.fromValues(values, nameFormat: nameFormat),
      ),
    );
  }

  Future<void> refreshDrafts() async {
    try {
      final drafts = await ref.read(sessionStoreProvider).readDrafts();
      _setComposer((s) => s.copyWith(drafts: drafts));
      _setChrome(
        (s) => s.copyWith(
          rail: drafts.isEmpty && s.rail == RailSection.drafts
              ? RailSection.channels
              : s.rail,
        ),
      );
    } catch (_) {}
  }

  Future<void> _loadChannelMembers(String channelId) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      final ids = await api.channelMemberIds(channelId);
      if (_session.selectedChannelId != channelId) return;
      final users = Map<String, MmUser>.from(_session.users);
      final missing = [
        for (final id in ids)
          if (!users.containsKey(id)) id,
      ];
      if (missing.isNotEmpty) {
        for (final user in await api.usersByIds(missing)) {
          users[user.id] = user;
        }
      }
      var statuses = Map<String, String>.from(_session.statuses);
      try {
        statuses = {...statuses, ...await api.statuses(ids)};
      } catch (_) {}
      _setSession(
        (s) => s.copyWith(
          channelMembers: {...s.channelMembers, channelId: ids},
          users: users,
          statuses: statuses,
        ),
      );
    } catch (_) {}
  }

  Future<void> _loadPosts(
    String channelId, {
    bool more = false,
    int? gen,
  }) async {
    final api = _api;
    if (api == null) return;
    if (more) _setTimeline((s) => s.copyWith(loadingMore: true));
    try {
      final existing = _timeline.posts[channelId] ?? const <MmPost>[];
      final oldest = existing.isEmpty ? null : existing.first.id;
      final list = await api.channelPosts(
        channelId,
        perPage: 50,
        before: more ? oldest : null,
      );
      if (gen != null && gen != _loadGen) return;
      final fresh = list.chronological;
      var merged = _mergePosts(
        more ? existing : _withoutVanished(existing, fresh),
        fresh,
      );
      if (merged.isNotEmpty) {
        _lastSince = merged.last.createAt;
      }
      final next = Map<String, List<MmPost>>.from(_timeline.posts);
      next[channelId] = merged;
      _setTimeline(
        (s) => s.copyWith(
          posts: next,
          loading: false,
          loadingMore: false,
          hasMore: list.order.length >= 50,
        ),
      );
      _setSession(
        (s) => s.copyWith(
          users: {
            ...s.users,
            for (final post in merged)
              for (final user in post.participantUsers)
                if (user.id.isNotEmpty) user.id: user,
          },
        ),
      );
      unawaited(
        _ensureUsers([
          ...merged.map((p) => p.userId),
          ...merged.expand((p) => p.participants),
        ]),
      );
      unawaited(_rememberPosts(merged));
      merged = await _hydrateFiles(merged);
      if (gen != null && gen != _loadGen) return;
      _applyHydratedFiles(channelId, merged);
      _mergeFollowing(merged);
      unawaited(_rememberPosts(merged));
    } catch (error) {
      if (gen != null && gen != _loadGen) return;
      _setTimeline((s) => s.copyWith(loading: false, loadingMore: false));
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<List<MmPost>> _hydrateFiles(List<MmPost> posts) async {
    final api = _api;
    if (api == null) return posts;
    final missing = <String>{};
    for (final post in posts) {
      if (post.files.isNotEmpty) continue;
      missing.addAll(post.fileIds);
    }
    if (missing.isEmpty) return posts;
    final infos = <String, MmFileInfo>{};
    await Future.wait([
      for (final id in missing)
        api.fileInfo(id).then((info) {
          if (info != null) infos[id] = info;
        }),
    ]);
    if (infos.isEmpty) return posts;
    return [
      for (final post in posts)
        if (post.files.isEmpty && post.fileIds.isNotEmpty)
          post.copyWith(
            metadata: (post.metadata ?? const MmPostMetadata()).copyWith(
              files: [
                for (final id in post.fileIds)
                  if (infos[id] != null) infos[id]!,
              ],
            ),
          )
        else
          post,
    ];
  }

  void _applyHydratedFiles(String channelId, List<MmPost> hydrated) {
    final filesByPost = {
      for (final post in hydrated)
        if (post.files.isNotEmpty) post.id: post.files,
    };
    if (filesByPost.isEmpty) return;
    final current = _timeline.posts[channelId];
    if (current == null) return;
    var changed = false;
    final next = <MmPost>[];
    for (final post in current) {
      final files = filesByPost[post.id];
      if (post.files.isEmpty && files != null) {
        changed = true;
        next.add(
          post.copyWith(
            metadata: (post.metadata ?? const MmPostMetadata()).copyWith(
              files: files,
            ),
          ),
        );
      } else {
        next.add(post);
      }
    }
    if (!changed) return;
    _setTimeline((s) => s.copyWith(posts: {...s.posts, channelId: next}));
    unawaited(_rememberPosts(next));
  }

  Future<void> loadOlder() async {
    final id = _session.selectedChannelId;
    if (id == null || _timeline.loadingMore || !_timeline.hasMore) return;
    if (ref.read(authControllerProvider).isDemo) return;
    await _loadPosts(id, more: true);
  }

  Future<void> sendMessage(String message, {String? rootId}) async {
    final channel = _session.selectedChannel;
    final session = ref.read(authControllerProvider).session;
    if (channel == null || session == null) return;
    final text = message.trim();
    final files = List<MmFileInfo>.from(
      _composer.pendingFor(channel.id, rootId),
    );
    if (text.isEmpty && files.isEmpty) return;

    if (session.demo) {
      final post = MmPost(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        channelId: channel.id,
        userId: session.user.id,
        message: text,
        createAt: DateTime.now().millisecondsSinceEpoch,
        rootId: rootId ?? '',
        fileIds: files.map((f) => f.id).toList(),
      );
      _upsertPost(post);
      if (rootId != null) {
        _setThreads((s) => s.copyWith(threadPosts: [...s.threadPosts, post]));
      }
      _setPending(channel.id, rootId, (_) => const []);
      if (rootId == null || rootId.isEmpty) {
        _setTimeline((s) => s.copyWith(pinEpoch: s.pinEpoch + 1));
      }
      return;
    }

    final api = _api;
    if (api == null) return;
    final pendingId =
        '${session.user.id}:${DateTime.now().millisecondsSinceEpoch}';
    final fileIds = files.map((f) => f.id).toList();
    final optimistic = MmPost(
      id: pendingId,
      channelId: channel.id,
      userId: session.user.id,
      message: text,
      createAt: DateTime.now().millisecondsSinceEpoch,
      rootId: rootId ?? '',
      pendingPostId: pendingId,
      fileIds: fileIds,
      metadata: files.isEmpty ? null : MmPostMetadata(files: files),
    );
    _upsertPost(optimistic);
    _setPending(channel.id, rootId, (_) => const []);
    if (rootId != null && rootId.isNotEmpty) {
      // Replying follows the thread server-side; mirror it immediately.
      _setThreads(
        (s) =>
            s.copyWith(followingThreadIds: {...s.followingThreadIds, rootId}),
      );
    }
    if (rootId == null || rootId.isEmpty) {
      _setTimeline((s) => s.copyWith(pinEpoch: s.pinEpoch + 1));
    }
    unawaited(
      ref
          .read(sessionStoreProvider)
          .saveDraft(rootId == null ? channel.id : '${channel.id}:$rootId', ''),
    );
    unawaited(
      _commitMessage(
        channelId: channel.id,
        text: text,
        rootId: rootId,
        fileIds: fileIds,
        pendingId: pendingId,
        alsoSendToChannel:
            rootId != null && rootId.isNotEmpty && _composer.alsoSendToChannel,
      ),
    );
  }

  Future<void> _commitMessage({
    required String channelId,
    required String text,
    required String? rootId,
    required List<String> fileIds,
    required String pendingId,
    required bool alsoSendToChannel,
  }) async {
    final api = _api;
    if (api == null) return;
    try {
      if (alsoSendToChannel && text.trim().isNotEmpty) {
        try {
          _upsertPost(
            await api.createPost(channelId: channelId, message: text),
          );
        } catch (_) {}
      }
      final created = await api.createPost(
        channelId: channelId,
        message: text,
        rootId: rootId,
        fileIds: fileIds,
        pendingPostId: pendingId,
        priority: _composer.priority,
        requestedAck: _composer.requestedAck,
      );
      _upsertPost(created);
    } catch (_) {
      _markDelivery(pendingId, PostDelivery.failed);
    }
  }

  Future<void> retryMessage(MmPost post) async {
    if (!post.isFailed) return;
    _markDelivery(
      post.pendingPostId.isEmpty ? post.id : post.pendingPostId,
      PostDelivery.sent,
    );
    await _commitMessage(
      channelId: post.channelId,
      text: post.message,
      rootId: post.rootId.isEmpty ? null : post.rootId,
      fileIds: post.fileIds,
      pendingId: post.pendingPostId.isEmpty ? post.id : post.pendingPostId,
      alsoSendToChannel: false,
    );
  }

  Future<void> attachFiles(
    List<({String path, String name})> files, {
    String? rootId,
  }) async {
    final api = _api;
    final channel = _session.selectedChannel;
    final session = ref.read(authControllerProvider).session;
    if (channel == null || session == null) return;
    if (session.demo) {
      final fake = [
        for (final file in files)
          MmFileInfo(
            id: 'demo-${file.name}',
            name: file.name,
            extension: file.name.split('.').last,
            size: 0,
            mimeType: 'application/octet-stream',
          ),
      ];
      _setPending(channel.id, rootId, (files) => [...files, ...fake]);
      return;
    }
    if (api == null) return;
    try {
      final uploaded = await api.uploadFiles(
        channelId: channel.id,
        files: files,
      );
      _setPending(channel.id, rootId, (files) => [...files, ...uploaded]);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  void removePendingFile(String id) {
    _setComposer(
      (s) => s.copyWith(
        pending: {
          for (final entry in s.pending.entries)
            entry.key: [
              for (final file in entry.value)
                if (file.id != id) file,
            ],
        },
      ),
    );
  }

  void _setPending(
    String channelId,
    String? rootId,
    List<MmFileInfo> Function(List<MmFileInfo> current) fn,
  ) {
    final key = ComposerState.draftKey(channelId, rootId);
    _setComposer((s) {
      final next = fn(s.pending[key] ?? const []);
      return s.copyWith(
        pending: {
          for (final entry in s.pending.entries)
            if (entry.key != key) entry.key: entry.value,
          if (next.isNotEmpty) key: next,
        },
      );
    });
  }

  Future<List<int>?> downloadFile(String fileId) async {
    final api = _api;
    if (api == null) return null;
    return api.downloadFile(fileId);
  }

  void recordDownload(DownloadItem item) {
    _setChrome(
      (s) => s.copyWith(
        downloads: [item, ...s.downloads.where((entry) => entry.id != item.id)],
      ),
    );
  }

  void clearDownloads() {
    _setChrome((s) => s.copyWith(downloads: const []));
  }

  Future<void> goBack() async {
    if (!_session.canGoBack) return;
    final index = _session.historyIndex - 1;
    _setSession((s) => s.copyWith(historyIndex: index));
    await openChannel(_session.channelHistory[index], fromHistory: true);
  }

  Future<void> goForward() async {
    if (!_session.canGoForward) return;
    final index = _session.historyIndex + 1;
    _setSession((s) => s.copyWith(historyIndex: index));
    await openChannel(_session.channelHistory[index], fromHistory: true);
  }

  Future<void> toggleMute(String channelId) async {
    MmChannel? current;
    for (final channel in _session.channels) {
      if (channel.id == channelId) current = channel;
    }
    final muted = !(current?.muted ?? false);
    _setSession(
      (s) => s.copyWith(
        channels: [
          for (final channel in s.channels)
            if (channel.id == channelId)
              channel.copyWith(muted: muted)
            else
              channel,
        ],
      ),
    );
    final session = ref.read(authControllerProvider).session;
    final api = _api;
    if (session == null || session.demo || api == null) return;
    try {
      await api.updateChannelNotifyProps(
        channelId: channelId,
        userId: session.user.id,
        props: {'mark_unread': muted ? 'mention' : 'all'},
      );
    } catch (_) {}
  }

  Future<void> openThread(String rootId) async {
    final keep = _threads.threadRootId == rootId
        ? _threads.threadPosts
        : const <MmPost>[];
    final known = _postById(rootId);
    final following = {..._threads.followingThreadIds};
    if (known == null || known.isFollowing) following.add(rootId);
    _setThreads(
      (s) => s.copyWith(
        threadRootId: rootId,
        threadPosts: keep,
        followingThreadIds: following,
      ),
    );
    _setComposer((s) => s.copyWith(alsoSendToChannel: false));
    if (ref.read(authControllerProvider).isDemo) {
      _setThreads((s) => s.copyWith(threadPosts: DemoWorkspace.threadReplies));
      return;
    }
    final api = _api;
    if (api == null) return;
    try {
      final list = await api.thread(rootId);
      var posts = _oldestFirst(list.chronological);
      if (_threads.threadRootId != rootId) return;
      _setThreads((s) => s.copyWith(threadPosts: posts, threadRootId: rootId));
      unawaited(_ensureUsers(posts.map((p) => p.userId)));
      posts = _oldestFirst(await _hydrateFiles(posts));
      if (_threads.threadRootId != rootId) return;
      _setThreads((s) => s.copyWith(threadPosts: posts));
      _mergeFollowing(posts);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
    unawaited(_persistLocation());
  }

  void closeThread() {
    _setThreads((s) => s.copyWith(clearThread: true));
    unawaited(_persistLocation());
  }

  Future<void> openChannelThread(String channelId, String rootId) async {
    await openChannel(channelId, keepThread: true);
    await openThread(rootId);
  }

  Future<void> openInboxThread(MmUserThread thread) async {
    await openChannel(
      thread.post.channelId,
      keepThread: true,
      keepRail: true,
      markViewed: false,
    );
    await openThread(thread.id);
    unawaited(_markThreadRead(thread.id));
  }

  void setThreadsUnreadOnly(bool unreadOnly) {
    _setThreads(
      (s) => s.copyWith(threadsUnreadOnly: unreadOnly, clearThread: true),
    );
    unawaited(loadUserThreads());
  }

  Future<void> toggleStar(String channelId) async {
    final next = {..._session.starredChannelIds};
    final starred = !next.remove(channelId);
    if (starred) next.add(channelId);
    _setSession((s) => s.copyWith(starredChannelIds: next));
    final session = ref.read(authControllerProvider).session;
    final api = _api;
    if (session == null || session.demo || api == null) return;
    try {
      if (starred) {
        await api.savePreference(
          userId: session.user.id,
          category: 'favorite',
          name: channelId,
          value: 'true',
        );
      } else {
        await api.deletePreferences(
          userId: session.user.id,
          prefs: [(category: 'favorite', name: channelId)],
        );
      }
    } catch (_) {}
  }

  Future<void> toggleFlag(String postId) async {
    final next = {..._chrome.flaggedPostIds};
    final flagged = !next.remove(postId);
    if (flagged) next.add(postId);
    _setChrome((s) => s.copyWith(flaggedPostIds: next));
    final session = ref.read(authControllerProvider).session;
    final api = _api;
    if (session == null || session.demo || api == null) return;
    try {
      if (flagged) {
        await api.savePreference(
          userId: session.user.id,
          category: 'flagged_post',
          name: postId,
          value: 'true',
        );
      } else {
        await api.deletePreferences(
          userId: session.user.id,
          prefs: [(category: 'flagged_post', name: postId)],
        );
      }
    } catch (_) {}
  }

  Future<void> toggleFollowing(String rootId) async {
    final next = {..._threads.followingThreadIds};
    final follow = !next.remove(rootId);
    if (follow) next.add(rootId);
    _setThreads((s) => s.copyWith(followingThreadIds: next));
    final session = ref.read(authControllerProvider).session;
    final team = _session.team;
    final api = _api;
    if (session == null || session.demo || api == null || team == null) return;
    try {
      if (follow) {
        await api.followThread(
          userId: session.user.id,
          teamId: team.id,
          threadId: rootId,
        );
      } else {
        await api.unfollowThread(
          userId: session.user.id,
          teamId: team.id,
          threadId: rootId,
        );
      }
    } catch (_) {}
    if (_chrome.rail == RailSection.threads) unawaited(loadUserThreads());
  }

  void setAlsoSend(bool value) {
    _setComposer((s) => s.copyWith(alsoSendToChannel: value));
  }

  Future<void> toggleReaction(MmPost post, String emoji) async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    final existing = post.reactions.where(
      (r) => r.emojiName == emoji && r.userId == session.user.id,
    );
    final next = List<MmReaction>.from(post.reactions);
    if (existing.isNotEmpty) {
      next.removeWhere(
        (r) => r.emojiName == emoji && r.userId == session.user.id,
      );
      _replacePost(
        post.copyWith(
          metadata: (post.metadata ?? const MmPostMetadata()).copyWith(
            reactions: next,
          ),
        ),
      );
      if (!session.demo) {
        await _api?.removeReaction(
          userId: session.user.id,
          postId: post.id,
          emojiName: emoji,
        );
      }
    } else {
      next.add(
        MmReaction(
          userId: session.user.id,
          postId: post.id,
          emojiName: emoji,
          createAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      _replacePost(
        post.copyWith(
          metadata: (post.metadata ?? const MmPostMetadata()).copyWith(
            reactions: next,
          ),
        ),
      );
      useEmoji(emoji);
      if (!session.demo) {
        await _api?.addReaction(
          userId: session.user.id,
          postId: post.id,
          emojiName: emoji,
        );
      }
    }
  }

  Future<void> search(String query) async {
    _setChrome(
      (s) => s.copyWith(searchQuery: query, searching: true, searchOpen: true),
    );
    if (query.trim().isEmpty) {
      _setChrome(
        (s) =>
            s.copyWith(searching: false, searchResults: const SearchResults()),
      );
      return;
    }
    final session = ref.read(authControllerProvider).session;
    if (session == null) {
      _setChrome((s) => s.copyWith(searching: false));
      return;
    }
    if (session.demo) {
      final all = DemoWorkspace.posts.values.expand((e) => e);
      final hits = [
        for (final post in all)
          if (post.message.toLowerCase().contains(query.toLowerCase()))
            SearchHit(post: post, channelDisplay: 'eng-platform'),
      ];
      _setChrome(
        (s) => s.copyWith(
          searching: false,
          searchResults: SearchResults(messages: hits, filePosts: const []),
        ),
      );
      return;
    }
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) {
      _setChrome((s) => s.copyWith(searching: false));
      return;
    }
    try {
      final results = await api.searchPosts(teamId: team.id, terms: query);
      final fileResults = await api.searchFiles(teamId: team.id, terms: query);
      await _ensureUsers(results.messages.map((h) => h.post.userId));
      final channels = {for (final c in _session.channels) c.id: c};
      final labeled = [
        for (final hit in results.messages)
          SearchHit(
            post: hit.post,
            channelDisplay: channels[hit.post.channelId]?.title ?? '',
          ),
      ];
      _setChrome(
        (s) => s.copyWith(
          searching: false,
          searchResults: SearchResults(
            messages: labeled,
            filePosts: labeled.where((h) => h.post.fileIds.isNotEmpty).toList(),
            files: fileResults.files,
          ),
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(searching: false, error: '$error'));
    }
  }

  Future<List<MmChannel>> searchChannels(String query) async {
    if (query.trim().isEmpty) return _session.channels.take(8).toList();
    final q = query.toLowerCase();
    final local = _session.channels
        .where((c) => c.title.toLowerCase().contains(q) || c.name.contains(q))
        .take(12)
        .toList();
    final api = _api;
    final team = _session.team;
    if (api == null ||
        team == null ||
        ref.read(authControllerProvider).isDemo) {
      return local;
    }
    try {
      final remote = await api.searchChannels(team.id, query);
      return {
        ...{
          for (final c in [...local, ...remote]) c.id: c,
        }.values,
      }.toList();
    } catch (_) {
      return local;
    }
  }

  Future<List<MmUser>> searchPeople(String query) async {
    final q = query.toLowerCase();
    final local = _session.users.values
        .where(
          (u) =>
              u.displayName.toLowerCase().contains(q) ||
              u.username.toLowerCase().contains(q),
        )
        .take(12)
        .toList();
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return local;
    try {
      return await api.searchUsers(query, teamId: _session.team?.id);
    } catch (_) {
      return local;
    }
  }

  void setRail(RailSection rail) {
    _setChrome(
      (s) => s.copyWith(
        rail: rail,
        searchOpen: rail == RailSection.search,
        settingsOpen: rail == RailSection.profile,
      ),
    );
    if (rail == RailSection.threads) {
      _setThreads((s) => s.copyWith(clearThread: true));
      unawaited(loadUserThreads());
    }
  }

  Future<void> loadUserThreads() async {
    final session = ref.read(authControllerProvider).session;
    final team = _session.team;
    if (session == null || team == null) return;
    if (session.demo) {
      final roots = _threadRoots();
      _setThreads(
        (s) => s.copyWith(
          userThreads: [
            for (final post in roots)
              MmUserThread.fromPost(post, following: true, unreadReplies: 1),
          ],
          unreadThreadTotal: roots.isEmpty ? 0 : 1,
          threadsLoading: false,
        ),
      );
      return;
    }
    final api = _api;
    if (api == null) return;
    _setThreads((s) => s.copyWith(threadsLoading: true));
    try {
      final list = await api.userThreads(
        userId: session.user.id,
        teamId: team.id,
        unread: _threads.threadsUnreadOnly,
      );
      final following = {..._threads.followingThreadIds};
      for (final thread in list.threads) {
        if (thread.isFollowing) following.add(thread.id);
      }
      _setThreads(
        (s) => s.copyWith(
          userThreads: list.threads,
          unreadThreadTotal: list.totalUnreadThreads,
          followingThreadIds: following,
          threadsLoading: false,
        ),
      );
      unawaited(
        _ensureUsers([
          for (final thread in list.threads) ...[
            thread.post.userId,
            ...thread.participants.map((user) => user.id),
          ],
        ]),
      );
    } catch (_) {
      _setThreads(
        (s) => s.copyWith(
          userThreads: [
            for (final post in _threadRoots())
              MmUserThread.fromPost(post, following: s.isFollowing(post.id)),
          ],
          threadsLoading: false,
        ),
      );
    }
  }

  Future<void> _markThreadRead(String threadId) async {
    final wasUnread = _threads.userThreads.any(
      (thread) => thread.id == threadId && thread.unread,
    );
    final next = [
      for (final thread in _threads.userThreads)
        if (thread.id == threadId)
          thread.copyWith(unreadReplies: 0, unreadMentions: 0)
        else
          thread,
    ];
    final unreadTotal = wasUnread
        ? (_threads.unreadThreadTotal - 1).clamp(0, _threads.unreadThreadTotal)
        : _threads.unreadThreadTotal;
    _setThreads(
      (s) => s.copyWith(userThreads: next, unreadThreadTotal: unreadTotal),
    );
    final session = ref.read(authControllerProvider).session;
    final team = _session.team;
    final api = _api;
    if (session == null || session.demo || api == null || team == null) return;
    try {
      await api.markThreadRead(
        userId: session.user.id,
        teamId: team.id,
        threadId: threadId,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  /// Esc: close the topmost overlay, cancel an edit, or close the thread.
  /// Returns false when there was nothing to dismiss.
  bool dismissTop() {
    final chrome = _chrome;
    if (chrome.lightbox != null) {
      setLightbox(null);
    } else if (chrome.shortcutsOpen) {
      setShortcutsOpen(false);
    } else if (chrome.panelChannelId != null) {
      setChannelInfo(null);
    } else if (chrome.findOpen) {
      setFindOpen(false);
    } else if (_composer.editingPostId != null) {
      cancelEdit();
    } else if (chrome.searchOpen) {
      setSearchOpen(false);
    } else if (chrome.settingsOpen) {
      setSettingsOpen(false);
    } else if (_threads.threadRootId != null) {
      closeThread();
    } else if (chrome.rail == RailSection.threads) {
      setRail(RailSection.channels);
    } else {
      return false;
    }
    return true;
  }

  void focusComposer() {
    _setComposer((s) => s.copyWith(focusEpoch: s.focusEpoch + 1));
  }

  void setSearchOpen(bool open) {
    if (!open) focusComposer();
    _setChrome(
      (s) => s.copyWith(
        searchOpen: open,
        findOpen: open ? false : s.findOpen,
        rail: open ? RailSection.search : RailSection.channels,
      ),
    );
  }

  void setFindOpen(bool open, {String query = ''}) {
    if (!open) focusComposer();
    _setChrome(
      (s) => s.copyWith(
        findOpen: open,
        findQuery: open ? query : '',
        searchOpen: open ? false : s.searchOpen,
      ),
    );
  }

  void setFindQuery(String query) {
    _setChrome((s) => s.copyWith(findQuery: query));
  }

  void revealFindHit(MmPost post) {
    _setChrome((s) => s.copyWith(findOpen: false));
    _setTimeline(
      (s) => s.copyWith(
        scrollToPostId: post.id,
        scrollEpoch: post.isRoot ? s.scrollEpoch + 1 : s.scrollEpoch,
      ),
    );
    if (!post.isRoot) {
      unawaited(_openThreadAndScroll(post));
    }
  }

  Future<void> _openThreadAndScroll(MmPost post) async {
    await openThread(post.rootId);
    if (_timeline.scrollToPostId != post.id) return;
    _setTimeline((s) => s.copyWith(scrollEpoch: s.scrollEpoch + 1));
  }

  void setSettingsOpen(bool open) {
    if (!open) focusComposer();
    _setChrome(
      (s) => s.copyWith(
        settingsOpen: open,
        rail: open ? RailSection.profile : RailSection.channels,
      ),
    );
  }

  void clearNewLine() {
    if (_timeline.newLineAt == 0) return;
    _setTimeline((s) => s.copyWith(newLineAt: 0));
  }

  void markViewedCurrent() {
    final id = _session.selectedChannelId;
    if (id != null) unawaited(_markViewed(id));
  }

  void startEdit(String postId) {
    _setComposer((s) => s.copyWith(editingPostId: postId));
  }

  void cancelEdit() {
    _setComposer((s) => s.copyWith(clearEditing: true));
  }

  void startEditLast() {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    final timeline = _timeline.postsFor(_session.selectedChannelId);
    for (final post in timeline.reversed) {
      if (post.userId != me) continue;
      if (post.isSystem || post.isFailed || post.isDeleted) continue;
      if (!post.isRoot) continue;
      startEdit(post.id);
      return;
    }
  }

  Future<void> editMessage(String message) async {
    final id = _composer.editingPostId;
    if (id == null) return;
    final post = _postById(id);
    if (post == null) return;
    final text = message.trim();
    if (text.isEmpty) return;
    final edited = post.copyWith(
      message: text,
      editAt: DateTime.now().millisecondsSinceEpoch,
    );
    _replacePost(edited);
    _setComposer((s) => s.copyWith(clearEditing: true));
    if (ref.read(authControllerProvider).isDemo) return;
    final api = _api;
    if (api == null) return;
    try {
      _replacePost(await api.updatePost(id: id, message: text));
    } catch (error) {
      _replacePost(post);
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  List<MmChannel> get _sidebarOrder => sidebarOrder(
    _session,
    me: ref.read(authControllerProvider).session?.user.id,
    dmLimit: _chrome.prefs.dmLimit,
    groupUnreads: _chrome.prefs.groupUnreads,
  );

  void moveSidebar(int delta) {
    _stepChannels(_sidebarOrder, delta);
  }

  /// ⌥⇧↑/↓: the previous/next unread channel in sidebar order.
  void moveUnreadSidebar(int delta) {
    final current = _session.selectedChannelId;
    final list = [
      for (final channel in _sidebarOrder)
        if (channel.id == current || channel.unread || channel.mentionCount > 0)
          channel,
    ];
    _stepChannels(list, delta);
  }

  void _stepChannels(List<MmChannel> list, int delta) {
    if (list.isEmpty) return;
    final current = _session.focusedChannelId ?? _session.selectedChannelId;
    var index = list.indexWhere((channel) => channel.id == current);
    if (index < 0) {
      index = 0;
    } else {
      index = (index + delta).clamp(0, list.length - 1);
    }
    final next = list[index];
    _setSession((s) => s.copyWith(focusedChannelId: next.id));
    unawaited(openChannel(next.id));
  }

  void searchHashtag(String tag) {
    final query = tag.startsWith('#') ? tag : '#$tag';
    setSearchOpen(true);
    unawaited(search(query));
  }

  Future<void> persistServerDraft({
    required String channelId,
    required String message,
    String rootId = '',
  }) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null || !_chrome.prefs.syncDrafts) return;
    await _api?.upsertDraft(
      userId: me,
      channelId: channelId,
      message: message,
      rootId: rootId,
    );
  }

  void jumpShortcut(int index) {
    if (_session.teams.length > 1) {
      if (index < _session.teams.length) {
        unawaited(selectTeam(_session.teams[index]));
      }
      return;
    }
    final list = _sidebarOrder;
    if (index < list.length) {
      unawaited(openChannel(list[index].id));
    }
  }

  Future<void> _persistLocation() async {
    final teamId = _session.team?.id;
    final channelId = _session.selectedChannelId;
    if (teamId == null || channelId == null) return;
    await ref
        .read(sessionStoreProvider)
        .saveLastLocation(
          teamId: teamId,
          channelId: channelId,
          threadRootId: _threads.threadRootId,
        );
  }

  Future<void> _loadCategories(String userId, String teamId) async {
    final api = _api;
    if (api == null) return;
    try {
      final categories = await api.channelCategories(
        userId: userId,
        teamId: teamId,
      );
      categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      _setSession((s) => s.copyWith(categories: categories));
      unawaited(
        ref.read(sessionStoreProvider).saveCategories(teamId, categories),
      );
    } catch (_) {}
  }

  void _mergeFollowing(Iterable<MmPost> posts) {
    final next = {..._threads.followingThreadIds};
    var changed = false;
    for (final post in posts) {
      if (!post.isRoot) continue;
      if (post.isFollowing) {
        if (next.add(post.id)) changed = true;
      }
    }
    if (changed) _setThreads((s) => s.copyWith(followingThreadIds: next));
  }

  void setFocused(bool focused) {
    _setSession((s) => s.copyWith(focused: focused));
    final channelId = _session.selectedChannelId;
    if (focused && channelId != null) unawaited(_markViewed(channelId));
    if (!focused) unawaited(_persistLocation());
  }

  void typingInComposer({String parentId = ''}) {
    final channel = _session.selectedChannel;
    if (channel == null) return;
    _ws?.userTyping(channelId: channel.id, parentId: parentId);
  }

  Future<void> catchUp() async {
    final api = _api;
    final session = ref.read(authControllerProvider).session;
    if (api == null || _lastSince == 0) return;
    try {
      final ids = {
        if (_session.selectedChannelId != null) _session.selectedChannelId!,
        ..._timeline.posts.keys,
      };
      for (final channelId in ids) {
        try {
          final list = await api.postsSince(channelId, _lastSince);
          if (list.posts.isNotEmpty) {
            _upsertPosts(list.chronological);
          }
        } catch (_) {}
      }
      _lastSince = DateTime.now().millisecondsSinceEpoch;
      if (session != null) await _refreshUnreads();
    } catch (_) {}
  }

  Future<void> _refreshUnreads() async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return;
    try {
      final channels = _withoutViewedUnreads(
        _withUnreads(_session.channels, await api.channelMembersUnreads(me)),
      );
      _setSession((s) => s.copyWith(channels: channels));
    } catch (_) {}
  }

  Future<void> _connectWs(ParleySession session) async {
    await _disposeSockets();
    final api = _api;
    if (api == null) return;
    final socket = MattermostWebsocket(
      url: api.websocketUrl(),
      token: session.token,
    );
    _ws = socket;
    _wsStatus = socket.statuses.listen((status) {
      ref.read(connectionControllerProvider.notifier).setStatus(status);
      if (status == WsStatus.connected) {
        unawaited(catchUp());
      }
    });
    _wsEvents = socket.events.listen(_onWsEvent);
    await socket.connect();
  }

  void _onWsEvent(MmWsEvent event) {
    final parsed = parseWorkspaceEvent(event);
    switch (parsed) {
      case final PostedEvent posted:
        _rememberPostedChannel(posted);
        _upsertPost(posted.post);
        unawaited(_ensureUsers([posted.post.userId]));
      case PostDeletedEvent(:final post):
        _replacePost(
          post.copyWith(deleteAt: DateTime.now().millisecondsSinceEpoch),
        );
      case ReactionChangedEvent(:final reaction, :final added):
        unawaited(_refreshPostFromReaction(reaction, added: added));
      case TypingEvent(:final channelId, :final userId):
        _noteTyping(channelId, userId);
      case final StatusChangeEvent status:
        _setSession(
          (s) => s.copyWith(statuses: applyStatusChange(s.statuses, status)),
        );
      case ThreadChangedEvent():
        if (_chrome.rail == RailSection.threads) unawaited(loadUserThreads());
      case ChannelRosterChangedEvent():
        unawaited(refreshWorkspace());
      case PreferencesChangedEvent():
        final me = ref.read(authControllerProvider).session?.user.id;
        if (me != null) unawaited(_loadPreferences(me));
      case CategoriesChangedEvent():
        final me = ref.read(authControllerProvider).session?.user.id;
        final team = _session.team;
        if (me != null && team != null) {
          unawaited(_loadCategories(me, team.id));
        }
      case ChannelsViewedEvent(:final channelIds):
        for (final id in channelIds) {
          _clearLocalUnreads(id);
        }
      case UnreadsChangedEvent():
        unawaited(_refreshUnreads());
      case UserUpdatedEvent(:final user):
        _setSession((s) => s.copyWith(users: {...s.users, user.id: user}));
      case null:
        break;
    }
  }

  Future<void> _refreshPostFromReaction(
    MmReaction reaction, {
    required bool added,
  }) async {
    final found = _postById(reaction.postId);
    if (found == null) return;
    _replacePost(
      found.copyWith(
        metadata: (found.metadata ?? const MmPostMetadata()).copyWith(
          reactions: applyReactionEvent(
            found.reactions,
            reaction,
            added: added,
          ),
        ),
      ),
    );
  }

  Future<void> _markViewed(String channelId) async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    _clearLocalUnreads(channelId);
    final api = _api;
    if (api == null || session.demo) return;
    try {
      await api.viewChannel(
        userId: session.user.id,
        channelId: channelId,
        prevChannelId: _prevChannelId ?? '',
      );
    } catch (_) {}
  }

  void _clearLocalUnreads(String channelId) {
    final current = [
      for (final channel in _session.channels)
        if (channel.id == channelId) channel,
    ];
    if (current.isEmpty) return;
    final channel = current.first;
    if (!channel.unread && channel.mentionCount == 0 && channel.msgCount == 0) {
      return;
    }
    final channels = [
      for (final item in _session.channels)
        if (item.id == channelId)
          item.copyWith(unread: false, mentionCount: 0, msgCount: 0)
        else
          item,
    ];
    _setSession((s) => s.copyWith(channels: channels));
  }

  Future<void> _ensureUsers(Iterable<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet();
    if (unique.isEmpty) return;
    final api = _api;
    if (api == null) return;
    final missing = unique
        .where((id) => !_session.users.containsKey(id))
        .toSet();
    var users = _session.users;
    if (missing.isNotEmpty) {
      try {
        final fetched = await api.usersByIds(missing.toList());
        users = {...users, for (final user in fetched) user.id: user};
      } catch (_) {}
    }
    var statuses = _session.statuses;
    try {
      statuses = {...statuses, ...await api.statuses(unique.toList())};
    } catch (_) {}
    _setSession((s) => s.copyWith(users: users, statuses: statuses));
  }

  void _upsertPost(MmPost post) => _upsertPosts([post]);

  void _upsertPosts(List<MmPost> incoming) {
    if (incoming.isEmpty) return;
    final next = Map<String, List<MmPost>>.from(_timeline.posts);
    var threadPosts = _threads.threadPosts;
    var threadChanged = false;
    for (final post in incoming) {
      final existing = next[post.channelId] ?? const <MmPost>[];
      // A confirmed send replaces its optimistic copy; that's not a new post.
      final isNew = !existing.any(
        (p) =>
            p.id == post.id ||
            (post.pendingPostId.isNotEmpty &&
                (p.id == post.pendingPostId ||
                    p.pendingPostId == post.pendingPostId)),
      );
      var list = _mergePosts(existing, [post]);
      if (!post.isRoot && !post.isSystem) {
        list = _touchThreadRoot(list, post, isNew: isNew);
      }
      next[post.channelId] = list;
      if (_threads.threadRootId != null &&
          (post.id == _threads.threadRootId ||
              post.rootId == _threads.threadRootId)) {
        threadPosts = _mergePosts(threadPosts, [post]);
        threadChanged = true;
      }
    }
    if (threadChanged) {
      _setThreads((s) => s.copyWith(threadPosts: threadPosts));
    }
    final me = ref.read(authControllerProvider).session?.user;
    var channels = _session.channels;
    for (final post in incoming) {
      channels = [
        for (final channel in channels)
          if (channel.id == post.channelId &&
              !(channel.id == _session.selectedChannelId && _session.focused) &&
              post.isRoot)
            channel.copyWith(
              unread: true,
              lastPostAt: post.createAt,
              lastRootPostAt: post.createAt,
              mentionCount:
                  channel.mentionCount +
                  (me != null &&
                          post.userId != me.id &&
                          (post.mentionsUser(me) || channel.isDirect)
                      ? 1
                      : 0),
            )
          else
            channel,
      ];
    }
    _setTimeline((s) => s.copyWith(posts: next));
    _setSession(
      (s) => s.copyWith(
        channels: channels,
        users: {
          ...s.users,
          for (final post in incoming)
            for (final user in post.participantUsers)
              if (user.id.isNotEmpty) user.id: user,
        },
      ),
    );
    unawaited(
      _ensureUsers([
        ...incoming.map((p) => p.userId),
        ...incoming.expand((p) => p.participants),
      ]),
    );
    unawaited(_rememberPosts(incoming));
  }

  Future<void> _rememberPosts(Iterable<MmPost> posts) async {
    // Optimistic sends carry a temporary id the server never echoes back, so
    // caching them would resurrect a duplicate after relaunch.
    final confirmed = posts.where((post) => !post.isOptimistic).toList();
    if (confirmed.isEmpty) return;
    try {
      await CacheStore(ref.read(databaseProvider)).putPosts(confirmed);
    } catch (_) {}
  }

  void _markDelivery(String pendingId, PostDelivery delivery) {
    MmPost patch(MmPost post) {
      if (post.id != pendingId && post.pendingPostId != pendingId) return post;
      return post.copyWith(delivery: delivery);
    }

    final next = Map<String, List<MmPost>>.from(_timeline.posts);
    for (final entry in next.entries) {
      next[entry.key] = [for (final post in entry.value) patch(post)];
    }
    _setTimeline((s) => s.copyWith(posts: next));
    _setThreads(
      (s) => s.copyWith(
        threadPosts: [for (final post in s.threadPosts) patch(post)],
      ),
    );
  }

  MmPost? _postById(String id) {
    for (final post in _threads.threadPosts) {
      if (post.id == id) return post;
    }
    for (final list in _timeline.posts.values) {
      for (final post in list) {
        if (post.id == id) return post;
      }
    }
    return null;
  }

  /// Drops cached root posts the server no longer returns for the newest page
  /// (deleted elsewhere or while we were offline). Unsent posts are kept.
  List<MmPost> _withoutVanished(List<MmPost> existing, List<MmPost> fresh) {
    final ids = {for (final post in fresh) post.id};
    final roots = fresh.where((post) => post.isRoot);
    final floor = roots.isEmpty ? null : roots.first.createAt;
    return [
      for (final post in existing)
        if (ids.contains(post.id) ||
            post.isOptimistic ||
            post.isFailed ||
            !post.isRoot ||
            (floor != null && post.createAt < floor))
          post,
    ];
  }

  void _replacePost(MmPost post) {
    unawaited(_rememberPosts([post]));
    final next = Map<String, List<MmPost>>.from(_timeline.posts);
    final list = [...(next[post.channelId] ?? const <MmPost>[])];
    final index = list.indexWhere((p) => p.id == post.id);
    if (index >= 0) {
      list[index] = post;
      next[post.channelId] = list;
    }
    _setTimeline((s) => s.copyWith(posts: next));
    _setThreads(
      (s) => s.copyWith(
        threadPosts: [
          for (final item in s.threadPosts)
            if (item.id == post.id) post else item,
        ],
      ),
    );
  }

  List<MmPost> _touchThreadRoot(
    List<MmPost> posts,
    MmPost reply, {
    required bool isNew,
  }) {
    return [
      for (final post in posts)
        if (post.id != reply.rootId)
          post
        else
          post.copyWith(
            replyCount: isNew ? post.replyCount + 1 : post.replyCount,
            lastReplyAt: reply.createAt > post.lastReplyAt
                ? reply.createAt
                : post.lastReplyAt,
            participants: post.participants.contains(reply.userId)
                ? post.participants
                : [...post.participants, reply.userId],
          ),
    ];
  }

  List<MmPost> _mergePosts(List<MmPost> existing, List<MmPost> incoming) {
    final map = {for (final post in existing) post.id: post};
    for (final post in incoming) {
      MmPost? current;
      map.removeWhere((id, item) {
        if (id == post.id) {
          current = item;
          return true;
        }
        if (post.pendingPostId.isNotEmpty &&
            (id == post.pendingPostId ||
                item.pendingPostId == post.pendingPostId)) {
          current = item;
          return true;
        }
        if (item.pendingPostId.isNotEmpty && item.pendingPostId == post.id) {
          current = item;
          return true;
        }
        return false;
      });
      map[post.id] = current == null
          ? post
          : post.copyWith(
              replyCount: post.replyCount > 0
                  ? post.replyCount
                  : current!.replyCount,
              lastReplyAt: post.lastReplyAt > 0
                  ? post.lastReplyAt
                  : current!.lastReplyAt,
              participants: post.participants.isNotEmpty
                  ? post.participants
                  : current!.participants,
              metadata: _mergeMetadata(current!.metadata, post.metadata),
            );
    }
    return _oldestFirst(map.values);
  }

  MmPostMetadata? _mergeMetadata(
    MmPostMetadata? cached,
    MmPostMetadata? incoming,
  ) {
    if (incoming == null) return cached;
    if (cached == null) return incoming;
    return incoming.copyWith(
      files: incoming.files.isNotEmpty ? incoming.files : cached.files,
      attachments: incoming.attachments.isNotEmpty
          ? incoming.attachments
          : cached.attachments,
      embeds: incoming.embeds.isNotEmpty ? incoming.embeds : cached.embeds,
    );
  }

  List<MmPost> _oldestFirst(Iterable<MmPost> posts) {
    return posts.toList()..sort((a, b) => a.createAt.compareTo(b.createAt));
  }

  List<MmPost> _threadRoots() {
    final out = <MmPost>[];
    for (final channel in _session.channels) {
      final list = _timeline.posts[channel.id];
      if (list == null) continue;
      out.addAll(
        list.where((post) => post.hasThread && post.isRoot && !post.isDeleted),
      );
    }
    out.sort((a, b) => b.lastReplyAt.compareTo(a.lastReplyAt));
    return out;
  }

  List<MmChannel> _withUnreads(
    List<MmChannel> channels,
    List<Map<String, dynamic>> members,
  ) {
    final byId = {for (final channel in channels) channel.id: channel};
    for (final member in members) {
      final id = member['channel_id'] as String? ?? '';
      final channel = byId[id];
      if (channel == null) continue;
      final lastViewed = asInt(member['last_viewed_at']);
      final useRoot =
          member.containsKey('msg_count_root') && channel.totalMsgCountRoot > 0;
      final seen = asInt(
        useRoot ? member['msg_count_root'] : member['msg_count'],
      );
      final total = useRoot ? channel.totalMsgCountRoot : channel.totalMsgCount;
      final mention = asInt(
        useRoot
            ? (member['mention_count_root'] ?? member['mention_count'])
            : member['mention_count'],
      );
      final unreadMsgs = (total - seen).clamp(0, 1 << 30);
      final unread = mention > 0 || unreadMsgs > 0;
      final notify = member['notify_props'];
      final muted = notify is Map && notify['mark_unread'] == 'mention';
      final staleLastPost = channel.lastPostAt > lastViewed;
      final watch =
          unread ||
          staleLastPost ||
          channel.title.toLowerCase().contains('mcu') ||
          channel.title.toLowerCase().contains('matty');
      if (watch) {
        logger.d(
          '${unread ? 'unread' : 'read'} ${channel.title} '
          'mention=$mention msgs=$unreadMsgs total=$total seen=$seen '
          'lastPost=${channel.lastPostAt} lastRoot=${channel.lastRootPostAt} '
          'lastViewed=$lastViewed lastPostAhead=$staleLastPost useRoot=$useRoot',
        );
      }
      byId[id] = channel.copyWith(
        msgCount: unreadMsgs,
        mentionCount: mention,
        unread: unread,
        muted: muted,
        lastViewedAt: lastViewed,
      );
    }
    final memberIds = {
      for (final member in members) '${member['channel_id'] ?? ''}',
    };
    for (final channel in channels) {
      final name = channel.title.toLowerCase();
      if (memberIds.contains(channel.id)) continue;
      if (name.contains('mcu') || name.contains('matty')) {
        logger.d(
          'unread no member row for ${channel.title} ${channel.id} '
          'msgCount=${channel.msgCount} lastPost=${channel.lastPostAt}',
        );
      }
    }
    return byId.values.toList();
  }

  void _rememberPostedChannel(PostedEvent event) {
    _unhideDirect(event.post.channelId);
    if (_session.channels.any(
      (channel) => channel.id == event.post.channelId,
    )) {
      return;
    }
    final hint = postedChannelHint(event);
    if (hint == null) return;
    _setSession((s) => s.copyWith(channels: [...s.channels, hint]));
  }

  void _noteTyping(String channelId, String userId) {
    _setTimeline(
      (s) => s.copyWith(
        typing: applyTyping(
          s.typing,
          channelId: channelId,
          userId: userId,
          present: true,
        ),
      ),
    );
    final key = '$channelId:$userId';
    _typingPrune[key]?.cancel();
    _typingPrune[key] = Timer(const Duration(seconds: 4), () {
      _typingPrune.remove(key);
      _setTimeline(
        (s) => s.copyWith(
          typing: applyTyping(
            s.typing,
            channelId: channelId,
            userId: userId,
            present: false,
          ),
        ),
      );
    });
  }

  List<MmChannel> _withoutViewedUnreads(
    List<MmChannel> channels, {
    String? selectedId,
  }) {
    if (!_session.focused) return channels;
    final selected = selectedId ?? _session.selectedChannelId;
    if (selected == null) return channels;
    return [
      for (final channel in channels)
        if (channel.id == selected)
          channel.copyWith(unread: false, mentionCount: 0, msgCount: 0)
        else
          channel,
    ];
  }

  void startReplyLast() {
    final posts = _timeline.postsFor(_session.selectedChannelId);
    for (final post in posts.reversed) {
      if (post.isSystem || post.isDeleted || post.isFailed) continue;
      unawaited(openThread(post.isRoot ? post.id : post.rootId));
      return;
    }
  }

  void focusThreadInChannel() {
    final rootId = _threads.threadRootId;
    if (rootId == null) return;
    MmPost? root;
    for (final post in _timeline.postsFor(_session.selectedChannelId)) {
      if (post.id == rootId) {
        root = post;
        break;
      }
    }
    if (root != null) revealFindHit(root);
  }

  void setPriority(String? priority, {bool requestedAck = false}) {
    _setComposer(
      (s) => s.copyWith(
        priority: priority,
        clearPriority: priority == null,
        requestedAck: requestedAck,
      ),
    );
  }

  void setScheduledAt(int? at) {
    _setComposer(
      (s) => s.copyWith(scheduledAt: at, clearScheduled: at == null),
    );
  }

  void setShortcutsOpen(bool open) {
    _setChrome((s) => s.copyWith(shortcutsOpen: open));
  }

  void setChannelInfo(String? channelId) =>
      _setPanel(ChannelPanel.info, channelId);

  void setChannelFiles(String? channelId) =>
      _setPanel(ChannelPanel.files, channelId);

  void _setPanel(ChannelPanel panel, String? channelId) {
    if (channelId == null) focusComposer();
    _setChrome(
      (s) => s.copyWith(
        panelChannelId: channelId,
        panel: panel,
        clearPanel: channelId == null,
      ),
    );
  }

  void setLightbox(MmFileInfo? file) {
    if (file == null) focusComposer();
    _setChrome((s) => s.copyWith(lightbox: file, clearLightbox: file == null));
  }

  void _replaceChannel(MmChannel channel) {
    _setSession(
      (s) => s.copyWith(
        channels: [
          for (final item in s.channels)
            if (item.id == channel.id) channel else item,
        ],
      ),
    );
  }

  Future<void> createChannel({
    required String displayName,
    required String type,
    String purpose = '',
    String? categoryId,
  }) async {
    final api = _api;
    final team = _session.team;
    final session = ref.read(authControllerProvider).session;
    if (api == null || team == null || session == null) return;
    final name = displayName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    try {
      final channel = await api.createChannel(
        teamId: team.id,
        name: name.isEmpty ? 'channel' : name,
        displayName: displayName,
        type: type,
        purpose: purpose,
      );
      _setSession((s) => s.copyWith(channels: [...s.channels, channel]));
      if (categoryId != null) {
        await moveChannelToCategory(channel.id, categoryId);
      }
      await openChannel(channel.id);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> joinChannel(MmChannel channel) async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return;
    try {
      await api.addChannelMember(channelId: channel.id, userId: me);
      _setSession((s) => s.copyWith(channels: [...s.channels, channel]));
      await openChannel(channel.id);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> leaveChannel(String channelId) async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return;
    try {
      await api.removeChannelMember(channelId: channelId, userId: me);
      final fallback = _fallbackChannel(channelId);
      final next = _session.channels.where((c) => c.id != channelId).toList();
      _setSession((s) => s.copyWith(channels: next));
      if (_session.selectedChannelId == channelId && fallback != null) {
        await openChannel(fallback.id);
      }
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> patchChannel({
    required String channelId,
    String? header,
    String? purpose,
    String? displayName,
    String? name,
  }) async {
    final api = _api;
    if (api == null) return;
    try {
      final updated = await api.patchChannel(
        channelId: channelId,
        header: header,
        purpose: purpose,
        displayName: displayName,
        name: name,
      );
      _replaceChannel(updated);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> archiveChannel(String channelId) async {
    final api = _api;
    if (api == null) return;
    try {
      await api.deleteChannel(channelId);
      final current = _session.channels
          .where((c) => c.id == channelId)
          .firstOrNull;
      if (current != null) {
        _replaceChannel(
          current.copyWith(deleteAt: DateTime.now().millisecondsSinceEpoch),
        );
      }
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> restoreChannel(String channelId) async {
    final api = _api;
    if (api == null) return;
    try {
      _replaceChannel(await api.restoreChannel(channelId));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> createGroup(List<String> userIds) async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return;
    final ids = {me, ...userIds}.toList();
    try {
      final channel = await api.createGroup(ids);
      _setSession((s) => s.copyWith(channels: [...s.channels, channel]));
      await openChannel(channel.id);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> closeDirect(String channelId) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    final channel = _session.channels
        .where((c) => c.id == channelId)
        .firstOrNull;
    final category = channel != null && channel.isGm
        ? 'group_channel_show'
        : 'direct_channel_show';
    try {
      await _api?.savePreference(
        userId: me,
        category: category,
        name: channelId,
        value: 'false',
      );
    } catch (_) {}
    _setSession((s) => s.copyWith(hiddenDmIds: {...s.hiddenDmIds, channelId}));
    if (_session.selectedChannelId == channelId) {
      final fallback = _fallbackChannel(channelId);
      if (fallback != null) await openChannel(fallback.id);
    }
  }

  /// A closed DM reappears once it is opened again or receives a message.
  void _unhideDirect(String channelId) {
    if (!_session.hiddenDmIds.contains(channelId)) return;
    final channel = _session.channels
        .where((c) => c.id == channelId)
        .firstOrNull;
    _setSession(
      (s) => s.copyWith(hiddenDmIds: {...s.hiddenDmIds}..remove(channelId)),
    );
    unawaited(
      savePref(
        channel != null && channel.isGm
            ? 'group_channel_show'
            : 'direct_channel_show',
        channelId,
        'true',
      ),
    );
  }

  /// Where to land after leaving or closing [excluding]: the previous
  /// channel, else Town Square, like Mattermost.
  MmChannel? _fallbackChannel(String excluding) {
    final open = _session.channels.where(
      (c) => c.id != excluding && !c.isDeleted,
    );
    return open.where((c) => c.id == _prevChannelId).firstOrNull ??
        open.where((c) => c.name == 'town-square').firstOrNull ??
        open.where((c) => !c.isDirect).firstOrNull;
  }

  Future<void> convertGroupToPrivate({
    required String channelId,
    required String name,
    required String displayName,
  }) async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) return;
    try {
      final channel = await api.convertGroupToPrivate(
        channelId: channelId,
        teamId: team.id,
        name: name,
        displayName: displayName,
      );
      _replaceChannel(channel);
      await openChannel(channel.id);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> invitePeople(List<String> emails) async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null || emails.isEmpty) return;
    try {
      await api.inviteTeamEmails(teamId: team.id, emails: emails);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> addTeamMember(String userId) async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) return;
    try {
      await api.addTeamMember(teamId: team.id, userId: userId);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> leaveTeam() async {
    final api = _api;
    final team = _session.team;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || team == null || me == null) return;
    try {
      await api.removeTeamMember(teamId: team.id, userId: me);
      final teams = _session.teams.where((t) => t.id != team.id).toList();
      _setSession((s) => s.copyWith(teams: teams));
      if (teams.isNotEmpty) await selectTeam(teams.first);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> joinTeam(MmTeam team) async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return;
    try {
      await api.addTeamMember(teamId: team.id, userId: me);
      _setSession((s) => s.copyWith(teams: [...s.teams, team]));
      await selectTeam(team);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<List<MmTeam>> browseTeams() async {
    return await _api?.allTeams() ?? const [];
  }

  Future<List<MmChannel>> browseJoinable() async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) return const [];
    final known = {for (final c in _session.channels) c.id};
    try {
      final all = await api.teamChannels(team.id);
      return [
        for (final c in all)
          if (!known.contains(c.id) && !c.isDeleted) c,
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<List<MmUser>> loadTeamMembers() async {
    final team = _session.team;
    if (_api == null || team == null) return const [];
    try {
      final users = await _api!.teamMembers(team.id);
      _setSession(
        (s) => s.copyWith(users: {...s.users, for (final u in users) u.id: u}),
      );
      return users;
    } catch (_) {
      return const [];
    }
  }

  Future<bool> removeChannelMember({
    required String channelId,
    required String userId,
  }) async {
    final api = _api;
    if (api == null) return false;
    try {
      await api.removeChannelMember(channelId: channelId, userId: userId);
      final members = [
        ...(_session.channelMembers[channelId] ?? const <String>[]),
      ]..remove(userId);
      _setSession(
        (s) => s.copyWith(
          channelMembers: {...s.channelMembers, channelId: members},
        ),
      );
      return true;
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
      return false;
    }
  }

  /// Channel members (user id → is channel admin), loading any unknown
  /// users so the members panel can show them.
  Future<Map<String, bool>> channelMemberRoles(String channelId) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) {
      return {
        for (final id in _session.channelMembers[channelId] ?? const [])
          id: false,
      };
    }
    try {
      final roles = await api.channelMemberRoles(channelId);
      final missing = [
        for (final id in roles.keys)
          if (!_session.users.containsKey(id)) id,
      ];
      final fetched = missing.isEmpty
          ? const <MmUser>[]
          : await api.usersByIds(missing);
      _setSession(
        (s) => s.copyWith(
          users: {...s.users, for (final user in fetched) user.id: user},
          channelMembers: {...s.channelMembers, channelId: roles.keys.toList()},
        ),
      );
      return roles;
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
      return const {};
    }
  }

  Future<bool> setChannelAdmin({
    required String channelId,
    required String userId,
    required bool admin,
  }) async {
    final api = _api;
    if (api == null) return false;
    try {
      await api.setChannelAdmin(
        channelId: channelId,
        userId: userId,
        admin: admin,
      );
      return true;
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
      return false;
    }
  }

  Future<void> setChannelPrivacy(
    String channelId, {
    required bool private,
  }) async {
    final api = _api;
    if (api == null) return;
    try {
      _replaceChannel(
        await api.updateChannelPrivacy(channelId, private: private),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  /// Adds several people to a channel; reports how many made it.
  Future<int> addUsersToChannel(String channelId, List<String> userIds) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return 0;
    final added = <String>[];
    for (final userId in userIds) {
      try {
        await api.addChannelMember(channelId: channelId, userId: userId);
        added.add(userId);
      } catch (error) {
        _setChrome((s) => s.copyWith(error: '$error'));
      }
    }
    final existing = _session.channelMembers[channelId] ?? const <String>[];
    _setSession(
      (s) => s.copyWith(
        channelMembers: {
          ...s.channelMembers,
          channelId: {...existing, ...added}.toList(),
        },
      ),
    );
    return added.length;
  }

  Future<void> setChannelNotify({
    required String channelId,
    required String desktop,
    bool ignoreMentions = false,
  }) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.updateChannelNotifyProps(
        channelId: channelId,
        userId: me,
        props: {
          'desktop': desktop,
          'push': desktop,
          'mark_unread': desktop == 'none' || desktop == 'mention'
              ? 'mention'
              : 'all',
          'ignore_channel_mentions': ignoreMentions ? 'true' : 'false',
        },
      );
      final muted = desktop == 'none' || desktop == 'mention';
      _setSession(
        (s) => s.copyWith(
          channels: [
            for (final c in s.channels)
              if (c.id == channelId) c.copyWith(muted: muted) else c,
          ],
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> moveChannelToCategory(
    String channelId,
    String categoryId,
  ) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    final team = _session.team;
    if (me == null || team == null || _api == null) return;
    final next = [
      for (final category in _session.categories)
        category.copyWith(
          channelIds: [
            for (final id in category.channelIds)
              if (id != channelId) id,
            if (category.id == categoryId) channelId,
          ],
        ),
    ];
    _setSession((s) => s.copyWith(categories: next));
    try {
      for (final category in next) {
        if (category.id == categoryId ||
            category.channelIds.contains(channelId) ||
            _session.categories.any(
              (c) => c.id == category.id && c.channelIds.contains(channelId),
            )) {
          await _api!.updateCategory(
            userId: me,
            teamId: team.id,
            category: category,
          );
        }
      }
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> createCategory(String name) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    final team = _session.team;
    if (me == null || team == null || _api == null) return;
    try {
      final category = await _api!.createCategory(
        userId: me,
        teamId: team.id,
        displayName: name,
      );
      _setSession((s) => s.copyWith(categories: [...s.categories, category]));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> renameCategory(String categoryId, String name) async {
    await _updateCategory(categoryId, (c) => c.copyWith(displayName: name));
  }

  Future<void> deleteSidebarCategory(String categoryId) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    final team = _session.team;
    if (me == null || team == null) return;
    try {
      await _api?.deleteCategory(
        userId: me,
        teamId: team.id,
        categoryId: categoryId,
      );
      _setSession(
        (s) => s.copyWith(
          categories: s.categories.where((c) => c.id != categoryId).toList(),
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> toggleCategoryCollapsed(String categoryId) async {
    await _updateCategory(
      categoryId,
      (c) => c.copyWith(collapsed: !c.collapsed),
    );
  }

  Future<void> toggleCategoryMuted(String categoryId) async {
    await _updateCategory(categoryId, (c) => c.copyWith(muted: !c.muted));
  }

  /// Drag-and-drop in the sidebar: puts [channelId] into [categoryId] just
  /// above [beforeId] (or first when null). Like Mattermost, reordering
  /// switches the category to manual sorting.
  Future<void> dropChannel(
    String channelId,
    String categoryId, {
    String? beforeId,
  }) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    final team = _session.team;
    final api = _api;
    final target = _session.categories
        .where((c) => c.id == categoryId)
        .firstOrNull;
    final channel = _session.channels
        .where((c) => c.id == channelId)
        .firstOrNull;
    if (me == null || team == null || target == null || channel == null) {
      return;
    }
    if (!categoryAccepts(target, channel)) return;
    final order = categoryOrder(target, _session, me: me)..remove(channelId);
    final at = beforeId == null ? 0 : order.indexOf(beforeId);
    order.insert(at < 0 ? order.length : at, channelId);
    final changed = <MmChannelCategory>[];
    final next = [
      for (final category in _session.categories)
        if (category.id == categoryId)
          category.copyWith(channelIds: order, sorting: 'manual')
        else if (category.channelIds.contains(channelId))
          category.copyWith(
            channelIds: [
              for (final id in category.channelIds)
                if (id != channelId) id,
            ],
          )
        else
          category,
    ];
    for (var i = 0; i < next.length; i++) {
      if (!identical(next[i], _session.categories[i])) changed.add(next[i]);
    }
    final before = _session.categories;
    _setSession((s) => s.copyWith(categories: next));
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      await api.updateCategories(
        userId: me,
        teamId: team.id,
        categories: changed,
      );
    } catch (error) {
      _setSession((s) => s.copyWith(categories: before));
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> sortCategory(String categoryId, String sorting) async {
    await _updateCategory(categoryId, (c) => c.copyWith(sorting: sorting));
  }

  Future<void> markCategoryRead(String categoryId) async {
    MmChannelCategory? category;
    for (final item in _session.categories) {
      if (item.id == categoryId) category = item;
    }
    if (category == null) return;
    for (final id in category.channelIds) {
      await _markViewed(id);
      _clearLocalUnreads(id);
    }
  }

  Future<void> _updateCategory(
    String categoryId,
    MmChannelCategory Function(MmChannelCategory current) fn,
  ) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    final team = _session.team;
    final current = _session.categories
        .where((c) => c.id == categoryId)
        .firstOrNull;
    if (current == null || me == null || team == null) return;
    final next = fn(current);
    _setSession(
      (s) => s.copyWith(
        categories: [
          for (final c in s.categories)
            if (c.id == categoryId) next else c,
        ],
      ),
    );
    try {
      await _api?.updateCategory(userId: me, teamId: team.id, category: next);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> deleteMessage(MmPost post) async {
    try {
      await _api?.deletePost(post.id);
      _replacePost(
        post.copyWith(deleteAt: DateTime.now().millisecondsSinceEpoch),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> togglePin(MmPost post) async {
    try {
      if (post.isPinned) {
        await _api?.unpinPost(post.id);
      } else {
        await _api?.pinPost(post.id);
      }
      _replacePost(post.copyWith(isPinned: !post.isPinned));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> markPostUnread(MmPost post) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.markUnread(userId: me, postId: post.id);
      _setSession(
        (s) => s.copyWith(
          channels: [
            for (final c in s.channels)
              if (c.id == post.channelId) c.copyWith(unread: true) else c,
          ],
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> remindAt(MmPost post, DateTime when) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.remindPost(
        userId: me,
        postId: post.id,
        targetTime: when.millisecondsSinceEpoch,
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> acknowledge(MmPost post) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.acknowledgePost(userId: me, postId: post.id);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> forwardPost(
    MmPost post,
    String channelId,
    String comment,
  ) async {
    final session = ref.read(authControllerProvider).session;
    final team = _session.team;
    if (session == null || team == null) return;
    final link = permalinkFor(post);
    final text = comment.trim().isEmpty ? link : '$comment\n$link';
    try {
      _upsertPost(await _api!.createPost(channelId: channelId, message: text));
      await openChannel(channelId);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  String permalinkFor(MmPost post) {
    final session = ref.read(authControllerProvider).session;
    final team = _session.team;
    if (session == null || team == null) return post.id;
    return '${session.normalizedUrl}/${team.name}/pl/${post.id}';
  }

  Future<void> openPermalink(String url) async {
    final match = RegExp(r'/pl/([a-z0-9]+)').firstMatch(url);
    if (match == null) return;
    final id = match.group(1)!;
    MmPost? found;
    for (final list in _timeline.posts.values) {
      for (final post in list) {
        if (post.id == id) found = post;
      }
    }
    if (found != null) {
      await openChannel(found.channelId, keepThread: !found.isRoot);
      if (!found.isRoot) await openThread(found.rootId);
      revealFindHit(found);
      return;
    }
    try {
      final thread = await _api?.thread(id);
      final post = thread?.posts[id];
      if (post == null) return;
      await openChannel(post.channelId, keepThread: !post.isRoot);
      if (!post.isRoot) {
        await openThread(post.rootId.isEmpty ? post.id : post.rootId);
      }
      revealFindHit(post);
    } catch (_) {}
  }

  /// Server-side "Recent mentions", newest first.
  Future<List<MmPost>> loadRecentMentions() async {
    final api = _api;
    final team = _session.team;
    final me = ref.read(authControllerProvider).session?.user;
    if (api == null || team == null || me == null) return const [];
    try {
      final results = await api.searchPosts(
        teamId: team.id,
        terms: '@${me.username}',
      );
      final posts = [for (final hit in results.messages) hit.post];
      await _ensureUsers(posts.map((p) => p.userId));
      return posts;
    } catch (_) {
      return const [];
    }
  }

  /// Saved messages across all channels, newest first.
  Future<List<MmPost>> loadSavedPosts() async {
    final api = _api;
    final me = ref.read(authControllerProvider).session?.user.id;
    if (api == null || me == null) return const [];
    try {
      final posts = await api.flaggedPosts(me);
      await _ensureUsers(posts.map((p) => p.userId));
      return posts;
    } catch (_) {
      return const [];
    }
  }

  final Map<String, Future<MmEmbed?>> _openGraph = {};

  /// Link preview for [url], fetched once per session. Live `posted` events
  /// usually arrive without OpenGraph data, so cards fill it in lazily.
  Future<MmEmbed?> openGraph(String url) {
    return _openGraph.putIfAbsent(url, () async {
      final api = _api;
      if (api == null) return null;
      try {
        final embed = await api.openGraph(url);
        return embed.hasPreview ? embed : null;
      } catch (error) {
        logger.w('openGraph $url failed: $error');
        return null;
      }
    });
  }

  Future<List<MmPost>> loadPinned(String channelId) async {
    try {
      return await _api?.pinnedPosts(channelId) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// Files shared in a channel, newest first, via the same scoped file
  /// search Mattermost's "Channel files" view uses.
  Future<List<MmFileInfo>> loadChannelFiles(String channelId) async {
    final api = _api;
    final team = _session.team;
    final channel = _session.channels
        .where((c) => c.id == channelId)
        .firstOrNull;
    if (api == null || team == null || channel == null) return const [];
    final me = ref.read(authControllerProvider).session?.user.id;
    final peer = channel.isDm
        ? dmPeer(channel, _session.users, me)?.username
        : null;
    final results = await api.searchFiles(
      teamId: team.id,
      terms: peer != null ? 'in:@$peer' : 'in:${channel.name}',
    );
    return [...results.files]..sort((a, b) => b.createAt.compareTo(a.createAt));
  }

  Future<void> loadBookmarks(String channelId) async {
    try {
      final items = await _api?.channelBookmarks(channelId) ?? const [];
      _setChrome(
        (s) => s.copyWith(bookmarks: {...s.bookmarks, channelId: items}),
      );
    } catch (_) {}
  }

  Future<void> addBookmark({
    required String channelId,
    required String displayName,
    required String url,
  }) async {
    try {
      final item = await _api?.createBookmark(
        channelId: channelId,
        displayName: displayName,
        linkUrl: url,
      );
      if (item == null) return;
      final existing =
          _chrome.bookmarks[channelId] ?? const <MmChannelBookmark>[];
      _setChrome(
        (s) => s.copyWith(
          bookmarks: {
            ...s.bookmarks,
            channelId: [...existing, item],
          },
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> removeBookmark(String channelId, String bookmarkId) async {
    try {
      await _api?.deleteBookmark(channelId: channelId, bookmarkId: bookmarkId);
      _setChrome(
        (s) => s.copyWith(
          bookmarks: {
            ...s.bookmarks,
            channelId: [
              for (final item
                  in s.bookmarks[channelId] ?? const <MmChannelBookmark>[])
                if (item.id != bookmarkId) item,
            ],
          },
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> executeSlash(String command) async {
    final trigger = command.split(RegExp(r'\s+')).first.toLowerCase();
    switch (trigger) {
      case '/settings':
        setSettingsOpen(true);
        return;
      case '/shortcuts':
        setShortcutsOpen(true);
        return;
      case '/search':
        setSearchOpen(true);
        return;
      case '/logout':
        unawaited(ref.read(authControllerProvider.notifier).logout());
        return;
    }
    final channel = _session.selectedChannel;
    final team = _session.team;
    if (channel == null || _api == null) return;
    try {
      await _api!.executeCommand(
        channelId: channel.id,
        command: command,
        teamId: team?.id ?? '',
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> patchCurrentTeam({
    required String displayName,
    required String description,
  }) async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) return;
    try {
      await api.patchTeam(
        teamId: team.id,
        displayName: displayName,
        description: description,
      );
      final updated = MmTeam(
        id: team.id,
        name: team.name,
        displayName: displayName,
        description: description,
        type: team.type,
      );
      _setSession(
        (s) => s.copyWith(
          team: updated,
          teams: [
            for (final item in s.teams)
              if (item.id == updated.id) updated else item,
          ],
        ),
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<List<MmUser>> suggestUsers(String term) async {
    final team = _session.team;
    if (term.isEmpty) {
      final me = ref.read(authControllerProvider).session?.user.id;
      final members =
          _session.channelMembers[_session.selectedChannelId] ??
          const <String>[];
      return members
          .where((id) => id != me)
          .map((id) => _session.users[id])
          .whereType<MmUser>()
          .where((user) => !user.deactivated)
          .take(12)
          .toList();
    }
    try {
      return await _api?.autocompleteUsers(term, teamId: team?.id) ??
          [
            for (final user in _session.users.values)
              if (user.username.contains(term) ||
                  user.displayName.toLowerCase().contains(term.toLowerCase()))
                user,
          ].take(12).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<MmChannel>> suggestChannels(String term) async {
    final team = _session.team;
    if (team == null) {
      return [
        for (final c in _session.channels)
          if (c.name.contains(term.toLowerCase())) c,
      ];
    }
    try {
      return await _api?.autocompleteChannels(teamId: team.id, name: term) ??
          const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> setOwnStatus(String status, {int dndEnd = 0}) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    _setSession(
      (s) =>
          s.copyWith(ownStatus: status, statuses: {...s.statuses, me: status}),
    );
    try {
      await _api?.updateStatus(userId: me, status: status, dndEndTime: dndEnd);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> setCustomStatus({
    required String emoji,
    required String text,
    int expiresAt = 0,
  }) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    final status = MmCustomStatus(
      emoji: emoji,
      text: text,
      expiresAt: expiresAt,
    );
    _setSession(
      (s) => s.copyWith(customStatuses: {...s.customStatuses, me: status}),
    );
    try {
      await _api?.updateCustomStatus(
        userId: me,
        emoji: emoji,
        text: text,
        expiresAt: expiresAt,
      );
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> clearCustomStatus() async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    _setSession(
      (s) => s.copyWith(
        customStatuses: {
          for (final e in s.customStatuses.entries)
            if (e.key != me) e.key: e.value,
        },
      ),
    );
    try {
      await _api?.clearCustomStatus(me);
    } catch (_) {}
  }

  Future<void> patchProfile({
    String? firstName,
    String? lastName,
    String? nickname,
    String? position,
  }) async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    try {
      final user = await _api?.patchUser(
        userId: session.user.id,
        firstName: firstName,
        lastName: lastName,
        nickname: nickname,
        position: position,
      );
      if (user == null) return;
      _setSession((s) => s.copyWith(users: {...s.users, user.id: user}));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> uploadAvatar(String path) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.uploadProfileImage(userId: me, path: path);
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> uploadCustomEmoji(String name, String path) async {
    try {
      final emoji = await _api?.createEmoji(name: name, path: path);
      if (emoji == null) return;
      _setChrome((s) => s.copyWith(customEmoji: [...s.customEmoji, emoji]));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> scheduleCurrent({
    required String message,
    required int scheduledAt,
    String? rootId,
  }) async {
    final channel = _session.selectedChannel;
    if (channel == null || _api == null) return;
    final files = _composer.pendingFor(channel.id, rootId);
    try {
      final post = await _api!.createScheduledPost(
        channelId: channel.id,
        message: message,
        scheduledAt: scheduledAt,
        fileIds: files.map((f) => f.id).toList(),
        rootId: rootId,
      );
      _setChrome((s) => s.copyWith(scheduled: [...s.scheduled, post]));
      _setPending(channel.id, rootId, (_) => const []);
      _setComposer((s) => s.copyWith(clearScheduled: true));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> savePref(String category, String name, String value) async {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    try {
      await _api?.savePreference(
        userId: me,
        category: category,
        name: name,
        value: value,
      );
    } catch (_) {}
  }

  void showNotice(String message) {
    _setChrome((s) => s.copyWith(notice: message));
  }

  void dismissToast() {
    _setChrome((s) => s.copyWith(clearError: true, clearNotice: true));
  }

  Future<void> markChannelRead(String channelId) async {
    await _markViewed(channelId);
  }

  Future<void> markChannelUnread(String channelId) async {
    final api = _api;
    var posts = _timeline.posts[channelId] ?? const <MmPost>[];
    if (posts.isEmpty && api != null) {
      try {
        posts = (await api.channelPosts(channelId, perPage: 1)).chronological;
      } catch (_) {}
    }
    final last = posts.reversed.where((post) => !post.isSystem).firstOrNull;
    if (last != null) await markPostUnread(last);
  }

  void setUnreadOnly(bool value) {
    _setChrome((s) => s.copyWith(unreadOnly: value));
  }

  /// Applies a preferences change locally and saves only what changed.
  void updatePrefs(UserPrefs Function(UserPrefs current) fn) {
    final before = _chrome.prefs;
    final next = fn(before);
    _setChrome((s) => s.copyWith(prefs: next));
    if (next.nameFormat != before.nameFormat) {
      MmUser.nameFormat = next.nameFormat;
      _setSession((s) => s.copyWith(users: {...s.users}));
    }
    final old = before.toPreferences().toSet();
    final me = ref.read(authControllerProvider).session?.user.id;
    final changed = [
      for (final pref in next.toPreferences())
        if (!old.contains(pref)) pref,
      if (me != null && !identical(next.recentEmoji, before.recentEmoji))
        (
          'recent_emojis',
          me,
          next.recentEmoji.isEmpty ? '[]' : next.recentEmojiValue,
        ),
    ];
    final api = _api;
    if (me == null || api == null || changed.isEmpty) return;
    unawaited(
      api.savePreferences(userId: me, preferences: changed).catchError((
        Object error,
      ) {
        _setChrome((s) => s.copyWith(error: '$error'));
      }),
    );
  }

  /// Records an emoji use for quick reactions and the picker's Recent tab,
  /// synced with Mattermost's `recent_emojis` preference.
  void useEmoji(String name) => updatePrefs((p) => p.withEmojiUse(name));

  /// Patches the user's Mattermost notification settings (`notify_props`).
  Future<void> updateNotifyProps(Map<String, String> changes) async {
    final session = ref.read(authControllerProvider).session;
    if (session == null) return;
    final merged = {...session.user.notifyProps, ...changes};
    final auth = ref.read(authControllerProvider.notifier);
    auth.updateUser(_withNotifyProps(session.user, merged));
    final api = _api;
    if (api == null || session.demo) return;
    try {
      final user = await api.patchUser(
        userId: session.user.id,
        notifyProps: merged,
      );
      auth.updateUser(user);
      _setSession((s) => s.copyWith(users: {...s.users, user.id: user}));
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  MmUser _withNotifyProps(MmUser user, Map<String, dynamic> props) {
    return MmUser.fromJson({...user.toJson(), 'notify_props': props});
  }

  Future<void> sendTestNotification() async {
    try {
      await _api?.sendTestNotification();
      showNotice('Test notification sent');
    } catch (error) {
      _setChrome((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> loadParityExtras() async {
    final api = _api;
    final team = _session.team;
    if (api == null || team == null) return;
    try {
      final emoji = await api.listEmoji();
      final commands = await api.listCommands(team.id);
      final scheduled = await api.scheduledPosts(team.id);
      _setChrome(
        (s) => s.copyWith(
          customEmoji: emoji,
          commands: commands,
          scheduled: scheduled,
        ),
      );
    } catch (_) {}
  }

  Future<void> _disposeSockets() async {
    await _wsEvents?.cancel();
    await _wsStatus?.cancel();
    await _ws?.dispose();
    _ws = null;
    for (final timer in _typingPrune.values) {
      timer.cancel();
    }
    _typingPrune.clear();
  }
}

final workspaceCoordinatorProvider = Provider<WorkspaceCoordinator>((ref) {
  return WorkspaceCoordinator(ref);
});
