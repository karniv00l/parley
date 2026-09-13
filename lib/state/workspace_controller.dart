import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/mattermost_api.dart';
import '../api/websocket/mm_websocket.dart';
import '../core/channel_label.dart';
import '../core/logger.dart';
import '../data/cache_store.dart';
import '../fixtures/demo_workspace.dart';
import '../models/models.dart';
import 'providers.dart';

enum RailSection { channels, mentions, dms, threads, drafts, search, profile }

class WorkspaceState {
  const WorkspaceState({
    this.teams = const [],
    this.team,
    this.channels = const [],
    this.selectedChannelId,
    this.posts = const {},
    this.users = const {},
    this.channelMembers = const {},
    this.statuses = const {},
    this.threadRootId,
    this.threadPosts = const [],
    this.typing = const {},
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.error,
    this.rail = RailSection.channels,
    this.searchOpen = false,
    this.settingsOpen = false,
    this.searchQuery = '',
    this.searchResults = const SearchResults(),
    this.searching = false,
    this.alsoSendToChannel = false,
    this.pendingFiles = const [],
    this.pendingThreadFiles = const [],
    this.focused = true,
    this.mentionTotal = 0,
    this.starredChannelIds = const {},
    this.followingThreadIds = const {},
    this.flaggedPostIds = const {},
    this.channelStats = const {},
    this.drafts = const {},
    this.channelHistory = const [],
    this.historyIndex = -1,
    this.downloads = const [],
    this.newLineAt = 0,
    this.editingPostId,
    this.findOpen = false,
    this.findQuery = '',
    this.focusedChannelId,
    this.categories = const [],
    this.pinEpoch = 0,
    this.desktopNotify = true,
    this.scrollToPostId,
    this.scrollEpoch = 0,
    this.userThreads = const [],
    this.threadsUnreadOnly = false,
    this.threadsLoading = false,
    this.unreadThreadTotal = 0,
  });

  final List<MmTeam> teams;
  final MmTeam? team;
  final List<MmChannel> channels;
  final String? selectedChannelId;
  final Map<String, List<MmPost>> posts;
  final Map<String, MmUser> users;
  final Map<String, List<String>> channelMembers;
  final Map<String, String> statuses;
  final String? threadRootId;
  final List<MmPost> threadPosts;
  final Map<String, Set<String>> typing;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final String? error;
  final RailSection rail;
  final bool searchOpen;
  final bool settingsOpen;
  final String searchQuery;
  final SearchResults searchResults;
  final bool searching;
  final bool alsoSendToChannel;
  final List<MmFileInfo> pendingFiles;
  final List<MmFileInfo> pendingThreadFiles;
  final bool focused;
  final int mentionTotal;
  final Set<String> starredChannelIds;
  final Set<String> followingThreadIds;
  final Set<String> flaggedPostIds;
  final Map<String, ChannelStats> channelStats;
  final Map<String, String> drafts;
  final List<String> channelHistory;
  final int historyIndex;
  final List<DownloadItem> downloads;
  final int newLineAt;
  final String? editingPostId;
  final bool findOpen;
  final String findQuery;
  final String? focusedChannelId;
  final List<MmChannelCategory> categories;
  final int pinEpoch;
  final bool desktopNotify;
  final String? scrollToPostId;
  final int scrollEpoch;
  final List<MmUserThread> userThreads;
  final bool threadsUnreadOnly;
  final bool threadsLoading;
  final int unreadThreadTotal;

  bool get canGoBack => historyIndex > 0;
  bool get canGoForward =>
      historyIndex >= 0 && historyIndex < channelHistory.length - 1;

  MmChannel? get selectedChannel {
    final id = selectedChannelId;
    if (id == null) return null;
    for (final channel in channels) {
      if (channel.id == id) return channel;
    }
    return null;
  }

  List<MmPost> get timeline {
    final id = selectedChannelId;
    if (id == null) return const [];
    return posts[id] ?? const [];
  }

  List<MmChannel> get unread => channels
      .where((c) => c.unread || c.mentionCount > 0 || c.msgCount > 0)
      .toList();

  List<MmChannel> get publicChannels =>
      channels.where((c) => !c.isDirect && !c.isDeleted).toList();

  List<MmChannel> get dms => channels.where((c) => c.isDirect).toList();

  List<MmChannel> get threadedChannels {
    return channels.where((channel) {
      final list = posts[channel.id];
      if (list == null) return false;
      return list.any((post) => post.hasThread && post.isRoot);
    }).toList();
  }

  int get threadCount => unreadThreadTotal > 0
      ? unreadThreadTotal
      : userThreads.where((thread) => thread.unread).length;

  List<MmUserThread> get inboxThreads {
    if (!threadsUnreadOnly) return userThreads;
    return [
      for (final thread in userThreads)
        if (thread.unread) thread,
    ];
  }

  List<MmPost> get threadRoots {
    final out = <MmPost>[];
    for (final channel in channels) {
      final list = posts[channel.id];
      if (list == null) continue;
      out.addAll(
        list.where((post) => post.hasThread && post.isRoot && !post.isDeleted),
      );
    }
    out.sort((a, b) => b.lastReplyAt.compareTo(a.lastReplyAt));
    return out;
  }

  bool isStarred(String channelId) => starredChannelIds.contains(channelId);

  bool isFollowing(String rootId) => followingThreadIds.contains(rootId);

  bool isFlagged(String postId) => flaggedPostIds.contains(postId);

  int get draftCount => drafts.length;

  ChannelStats? statsFor(String channelId) => channelStats[channelId];

  List<MmFileInfo> pendingFor(String? rootId) =>
      rootId == null || rootId.isEmpty ? pendingFiles : pendingThreadFiles;

  Set<String> typingIn(String? channelId) {
    if (channelId == null || channelId.isEmpty) return const {};
    return typing[channelId] ?? const {};
  }

  bool someoneTypingIn(String channelId) => typingIn(channelId).isNotEmpty;

  List<MmChannel> get sidebarChannels {
    final seen = <String>{};
    final out = <MmChannel>[];
    void add(MmChannel channel) {
      if (channel.isDeleted || !seen.add(channel.id)) return;
      out.add(channel);
    }

    for (final channel in unread) {
      add(channel);
    }
    if (categories.isNotEmpty) {
      final byId = {for (final channel in channels) channel.id: channel};
      for (final category in categories) {
        for (final id in category.channelIds) {
          final channel = byId[id];
          if (channel != null) add(channel);
        }
      }
    } else {
      for (final channel in publicChannels) {
        add(channel);
      }
      for (final channel in dms) {
        add(channel);
      }
    }
    return out;
  }

  int get unreadChannelCount =>
      channels.where((c) => c.unread || c.mentionCount > 0).length;

  List<MmPost> mentionsFor(MmUser user) {
    final out = <MmPost>[];
    for (final list in posts.values) {
      for (final post in list) {
        if (!post.isDeleted && post.mentionsUser(user)) out.add(post);
      }
    }
    out.sort((a, b) => b.createAt.compareTo(a.createAt));
    return out;
  }

  List<MmPost> get flaggedPosts {
    final out = <MmPost>[];
    for (final list in posts.values) {
      for (final post in list) {
        if (flaggedPostIds.contains(post.id)) out.add(post);
      }
    }
    out.sort((a, b) => b.createAt.compareTo(a.createAt));
    return out;
  }

  WorkspaceState copyWith({
    List<MmTeam>? teams,
    MmTeam? team,
    List<MmChannel>? channels,
    String? selectedChannelId,
    Map<String, List<MmPost>>? posts,
    Map<String, MmUser>? users,
    Map<String, List<String>>? channelMembers,
    Map<String, String>? statuses,
    String? threadRootId,
    List<MmPost>? threadPosts,
    Map<String, Set<String>>? typing,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
    RailSection? rail,
    bool? searchOpen,
    bool? settingsOpen,
    String? searchQuery,
    SearchResults? searchResults,
    bool? searching,
    bool? alsoSendToChannel,
    List<MmFileInfo>? pendingFiles,
    List<MmFileInfo>? pendingThreadFiles,
    bool? focused,
    int? mentionTotal,
    Set<String>? starredChannelIds,
    Set<String>? followingThreadIds,
    Set<String>? flaggedPostIds,
    Map<String, ChannelStats>? channelStats,
    Map<String, String>? drafts,
    List<String>? channelHistory,
    int? historyIndex,
    List<DownloadItem>? downloads,
    int? newLineAt,
    String? editingPostId,
    bool? findOpen,
    String? findQuery,
    String? focusedChannelId,
    List<MmChannelCategory>? categories,
    int? pinEpoch,
    bool? desktopNotify,
    String? scrollToPostId,
    int? scrollEpoch,
    List<MmUserThread>? userThreads,
    bool? threadsUnreadOnly,
    bool? threadsLoading,
    int? unreadThreadTotal,
    bool clearThread = false,
    bool clearSelected = false,
    bool clearEditing = false,
    bool clearScrollTo = false,
  }) {
    return WorkspaceState(
      teams: teams ?? this.teams,
      team: team ?? this.team,
      channels: channels ?? this.channels,
      selectedChannelId: clearSelected
          ? null
          : (selectedChannelId ?? this.selectedChannelId),
      posts: posts ?? this.posts,
      users: users ?? this.users,
      channelMembers: channelMembers ?? this.channelMembers,
      statuses: statuses ?? this.statuses,
      threadRootId: clearThread ? null : (threadRootId ?? this.threadRootId),
      threadPosts: clearThread ? const [] : (threadPosts ?? this.threadPosts),
      typing: typing ?? this.typing,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
      rail: rail ?? this.rail,
      searchOpen: searchOpen ?? this.searchOpen,
      settingsOpen: settingsOpen ?? this.settingsOpen,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: searchResults ?? this.searchResults,
      searching: searching ?? this.searching,
      alsoSendToChannel: alsoSendToChannel ?? this.alsoSendToChannel,
      pendingFiles: pendingFiles ?? this.pendingFiles,
      pendingThreadFiles: pendingThreadFiles ?? this.pendingThreadFiles,
      focused: focused ?? this.focused,
      mentionTotal: mentionTotal ?? this.mentionTotal,
      starredChannelIds: starredChannelIds ?? this.starredChannelIds,
      followingThreadIds: followingThreadIds ?? this.followingThreadIds,
      flaggedPostIds: flaggedPostIds ?? this.flaggedPostIds,
      channelStats: channelStats ?? this.channelStats,
      drafts: drafts ?? this.drafts,
      channelHistory: channelHistory ?? this.channelHistory,
      historyIndex: historyIndex ?? this.historyIndex,
      downloads: downloads ?? this.downloads,
      newLineAt: newLineAt ?? this.newLineAt,
      editingPostId: clearEditing
          ? null
          : (editingPostId ?? this.editingPostId),
      findOpen: findOpen ?? this.findOpen,
      findQuery: findQuery ?? this.findQuery,
      focusedChannelId: focusedChannelId ?? this.focusedChannelId,
      categories: categories ?? this.categories,
      pinEpoch: pinEpoch ?? this.pinEpoch,
      desktopNotify: desktopNotify ?? this.desktopNotify,
      scrollToPostId: clearScrollTo
          ? null
          : (scrollToPostId ?? this.scrollToPostId),
      scrollEpoch: scrollEpoch ?? this.scrollEpoch,
      userThreads: userThreads ?? this.userThreads,
      threadsUnreadOnly: threadsUnreadOnly ?? this.threadsUnreadOnly,
      threadsLoading: threadsLoading ?? this.threadsLoading,
      unreadThreadTotal: unreadThreadTotal ?? this.unreadThreadTotal,
    );
  }
}

class DownloadItem {
  const DownloadItem({
    required this.id,
    required this.name,
    required this.size,
    this.image = false,
  });

  final String id;
  final String name;
  final int size;
  final bool image;

  String get prettySize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(0)} kB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class WorkspaceController extends Notifier<WorkspaceState> {
  MattermostApi? _api;
  MattermostWebsocket? _ws;
  StreamSubscription<MmWsEvent>? _wsEvents;
  StreamSubscription<WsStatus>? _wsStatus;
  int _lastSince = 0;
  int _loadGen = 0;
  String? _prevChannelId;
  bool _restoredThread = false;
  final Map<String, Timer> _typingPrune = {};

  @override
  WorkspaceState build() {
    ref.onDispose(_disposeSockets);
    return const WorkspaceState();
  }

  Future<void> reset() async {
    await _disposeSockets();
    _api = null;
    _lastSince = 0;
    _loadGen++;
    _prevChannelId = null;
    _restoredThread = false;
    unawaited(ref.read(sessionStoreProvider).clearWorkspaceNav());
    state = const WorkspaceState();
  }

  Future<void> bootstrap() async {
    final auth = ref.read(authControllerProvider);
    final session = auth.session;
    if (session == null) return;
    final store = ref.read(sessionStoreProvider);
    final notify = await store.readDesktopNotify();
    state = state.copyWith(desktopNotify: notify);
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
      state = state.copyWith(
        teams: teams,
        team: team,
        channels: channels,
        users: users,
        selectedChannelId: selected,
        posts: posts,
        loading: false,
      );
    } catch (_) {}
  }

  void _loadDemo() {
    final users = {for (final user in DemoWorkspace.users) user.id: user};
    state = WorkspaceState(
      teams: const [DemoWorkspace.team],
      team: DemoWorkspace.team,
      channels: DemoWorkspace.channels,
      selectedChannelId: DemoWorkspace.eng.id,
      posts: {
        for (final entry in DemoWorkspace.posts.entries)
          entry.key: List<MmPost>.from(entry.value),
      },
      users: users,
      statuses: {
        DemoWorkspace.jules.id: 'online',
        DemoWorkspace.dev.id: 'away',
        DemoWorkspace.me.id: 'online',
      },
      mentionTotal: 1,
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
        DemoWorkspace.dmJules.id: [DemoWorkspace.me.id, DemoWorkspace.jules.id],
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
    );
  }

  Future<void> refreshWorkspace() async {
    final api = _api;
    final session = ref.read(authControllerProvider).session;
    if (api == null || session == null) return;
    state = state.copyWith(
      loading: state.channels.isEmpty && state.timeline.isEmpty,
      clearError: true,
    );
    try {
      final teams = await api.myTeams();
      final location = await ref.read(sessionStoreProvider).readLastLocation();
      MmTeam? team = state.team;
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
      final firstLoad = state.team == null;
      String? selected = state.selectedChannelId;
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
        state.channelMembers,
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
      final users = Map<String, MmUser>.from(state.users);
      users[session.user.id] = session.user;
      try {
        for (final user in await api.usersByIds(userIds.toList())) {
          users[user.id] = user;
        }
      } catch (_) {}

      Map<String, String> statuses = Map.of(state.statuses);
      try {
        statuses = await api.statuses(users.keys.toList());
      } catch (_) {}

      final previousSelected = state.selectedChannelId;
      final keepThread = state.threadRootId != null;
      if (state.focused && selected != null && selected == previousSelected) {
        channels = [
          for (final channel in channels)
            if (channel.id == selected)
              channel.copyWith(unread: false, mentionCount: 0, msgCount: 0)
            else
              channel,
        ];
      }
      state = state.copyWith(
        teams: teams,
        team: team,
        channels: channels,
        selectedChannelId: selected,
        users: users,
        channelMembers: membersByChannel,
        statuses: statuses,
        loading: false,
        mentionTotal: channels.fold<int>(0, (n, c) => n + c.mentionCount),
      );
      if (selected != null && (firstLoad || selected != previousSelected)) {
        await openChannel(selected, keepThread: keepThread || firstLoad);
      } else if (selected != null) {
        unawaited(_loadPosts(selected, gen: ++_loadGen));
        unawaited(_loadChannelMembers(selected));
        unawaited(_loadChannelStats(selected));
        if (state.focused) unawaited(_markViewed(selected));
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
      try {
        final cache = CacheStore(ref.read(databaseProvider));
        await cache.putTeams(teams);
        await cache.putChannels(channels);
        await cache.putUsers(users.values);
      } catch (_) {}
    } catch (error) {
      state = state.copyWith(loading: false, error: '$error');
    }
  }

  Future<void> selectTeam(MmTeam team) async {
    state = state.copyWith(
      team: team,
      clearSelected: true,
      clearThread: true,
      pendingThreadFiles: const [],
    );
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
    _prevChannelId = state.selectedChannelId;
    final gen = ++_loadGen;
    var history = List<String>.from(state.channelHistory);
    var index = state.historyIndex;
    if (!fromHistory) {
      history = history.sublist(0, (index + 1).clamp(0, history.length));
      if (history.isEmpty || history.last != channelId) {
        history = [...history, channelId];
      }
      index = history.length - 1;
    }
    MmChannel? opened;
    for (final channel in state.channels) {
      if (channel.id == channelId) {
        opened = channel;
        break;
      }
    }
    final cutoff = opened != null && opened.unread ? opened.lastViewedAt : 0;
    var existing = state.posts[channelId] ?? const <MmPost>[];
    if (existing.isEmpty && !ref.read(authControllerProvider).isDemo) {
      try {
        existing = await CacheStore(ref.read(databaseProvider))
            .postsFor(channelId);
      } catch (_) {}
      if (gen != _loadGen) return;
    }
    final switching = state.selectedChannelId != channelId;
    state = state.copyWith(
      selectedChannelId: channelId,
      focusedChannelId: channelId,
      rail: keepRail ? state.rail : RailSection.channels,
      posts: existing.isNotEmpty
          ? {...state.posts, channelId: existing}
          : state.posts,
      loading: existing.isEmpty,
      hasMore: true,
      pendingFiles: const [],
      pendingThreadFiles: keepThread ? null : const [],
      clearThread: !keepThread,
      channelHistory: history,
      historyIndex: index,
      newLineAt: cutoff,
      clearEditing: switching,
      findOpen: switching ? false : state.findOpen,
      findQuery: switching ? '' : state.findQuery,
      clearScrollTo: switching,
    );
    if (ref.read(authControllerProvider).isDemo) {
      state = state.copyWith(loading: false);
      return;
    }
    unawaited(_loadPosts(channelId, gen: gen));
    if (markViewed) unawaited(_markViewed(channelId));
    unawaited(_loadChannelMembers(channelId));
    unawaited(_loadChannelStats(channelId));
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
    final existing = findDirectChannel(state.channels, me, userId);
    if (existing != null) {
      await openChannel(existing.id);
      return;
    }
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      final channel = await api.createDirect(me, userId);
      final channels = [
        for (final item in state.channels)
          if (item.id != channel.id) item,
        channel,
      ];
      state = state.copyWith(channels: channels);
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
      final existing = state.channelMembers[channelId] ?? const <String>[];
      final members = [...existing, if (!existing.contains(userId)) userId];
      state = state.copyWith(
        channelMembers: {...state.channelMembers, channelId: members},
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
      if (state.selectedChannelId != channelId) return;
      state = state.copyWith(
        channelStats: {...state.channelStats, channelId: stats},
      );
    } catch (_) {}
  }

  Future<void> _loadPreferences(String userId) async {
    final api = _api;
    if (api == null) return;
    try {
      final prefs = await api.preferences(userId);
      final starred = <String>{};
      final flagged = <String>{};
      for (final pref in prefs) {
        final category = pref['category'] as String? ?? '';
        final name = pref['name'] as String? ?? '';
        final value = pref['value'] as String? ?? '';
        if (name.isEmpty || value != 'true') continue;
        if (category == 'favorite') starred.add(name);
        if (category == 'flagged_post') flagged.add(name);
      }
      state = state.copyWith(
        starredChannelIds: starred,
        flaggedPostIds: flagged,
      );
    } catch (_) {}
  }

  Future<void> refreshDrafts() async {
    try {
      final drafts = await ref.read(sessionStoreProvider).readDrafts();
      state = state.copyWith(
        drafts: drafts,
        rail: drafts.isEmpty && state.rail == RailSection.drafts
            ? RailSection.channels
            : state.rail,
      );
    } catch (_) {}
  }

  Future<void> _loadChannelMembers(String channelId) async {
    final api = _api;
    if (api == null || ref.read(authControllerProvider).isDemo) return;
    try {
      final ids = await api.channelMemberIds(channelId);
      if (state.selectedChannelId != channelId) return;
      final users = Map<String, MmUser>.from(state.users);
      final missing = [
        for (final id in ids)
          if (!users.containsKey(id)) id,
      ];
      if (missing.isNotEmpty) {
        for (final user in await api.usersByIds(missing)) {
          users[user.id] = user;
        }
      }
      var statuses = Map<String, String>.from(state.statuses);
      try {
        statuses = {...statuses, ...await api.statuses(ids)};
      } catch (_) {}
      state = state.copyWith(
        channelMembers: {...state.channelMembers, channelId: ids},
        users: users,
        statuses: statuses,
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
    if (more) state = state.copyWith(loadingMore: true);
    try {
      final existing = state.posts[channelId] ?? const <MmPost>[];
      final oldest = existing.isEmpty ? null : existing.first.id;
      final list = await api.channelPosts(
        channelId,
        perPage: 50,
        before: more ? oldest : null,
      );
      if (gen != null && gen != _loadGen) return;
      var merged = _mergePosts(existing, list.chronological);
      if (merged.isNotEmpty) {
        _lastSince = merged.last.createAt;
      }
      final next = Map<String, List<MmPost>>.from(state.posts);
      next[channelId] = merged;
      state = state.copyWith(
        posts: next,
        users: {
          ...state.users,
          for (final post in merged)
            for (final user in post.participantUsers)
              if (user.id.isNotEmpty) user.id: user,
        },
        loading: false,
        loadingMore: false,
        hasMore: list.order.length >= 50,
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
      state = state.copyWith(
        loading: false,
        loadingMore: false,
        error: '$error',
      );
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
    final current = state.posts[channelId];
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
    state = state.copyWith(posts: {...state.posts, channelId: next});
    unawaited(_rememberPosts(next));
  }

  Future<void> loadOlder() async {
    final id = state.selectedChannelId;
    if (id == null || state.loadingMore || !state.hasMore) return;
    if (ref.read(authControllerProvider).isDemo) return;
    await _loadPosts(id, more: true);
  }

  Future<void> sendMessage(String message, {String? rootId}) async {
    final channel = state.selectedChannel;
    final session = ref.read(authControllerProvider).session;
    if (channel == null || session == null) return;
    final text = message.trim();
    final files = List<MmFileInfo>.from(state.pendingFor(rootId));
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
        state = state.copyWith(threadPosts: [...state.threadPosts, post]);
      }
      state = state.copyWith(
        pendingFiles: rootId == null ? const [] : state.pendingFiles,
        pendingThreadFiles: rootId == null
            ? state.pendingThreadFiles
            : const [],
        pinEpoch: rootId == null || rootId.isEmpty
            ? state.pinEpoch + 1
            : state.pinEpoch,
      );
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
    state = state.copyWith(
      pendingFiles: rootId == null ? const [] : state.pendingFiles,
      pendingThreadFiles: rootId == null ? state.pendingThreadFiles : const [],
      pinEpoch: rootId == null || rootId.isEmpty
          ? state.pinEpoch + 1
          : state.pinEpoch,
    );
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
            rootId != null && rootId.isNotEmpty && state.alsoSendToChannel,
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
    final channel = state.selectedChannel;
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
      state = state.copyWith(
        pendingFiles: rootId == null
            ? [...state.pendingFiles, ...fake]
            : state.pendingFiles,
        pendingThreadFiles: rootId == null
            ? state.pendingThreadFiles
            : [...state.pendingThreadFiles, ...fake],
      );
      return;
    }
    if (api == null) return;
    try {
      final uploaded = await api.uploadFiles(
        channelId: channel.id,
        files: files,
      );
      state = state.copyWith(
        pendingFiles: rootId == null
            ? [...state.pendingFiles, ...uploaded]
            : state.pendingFiles,
        pendingThreadFiles: rootId == null
            ? state.pendingThreadFiles
            : [...state.pendingThreadFiles, ...uploaded],
      );
    } catch (error) {
      state = state.copyWith(error: '$error');
    }
  }

  void removePendingFile(String id) {
    state = state.copyWith(
      pendingFiles: state.pendingFiles.where((f) => f.id != id).toList(),
      pendingThreadFiles: state.pendingThreadFiles
          .where((f) => f.id != id)
          .toList(),
    );
  }

  Future<List<int>?> downloadFile(String fileId) async {
    final api = _api;
    if (api == null) return null;
    return api.downloadFile(fileId);
  }

  void recordDownload(DownloadItem item) {
    state = state.copyWith(
      downloads: [
        item,
        ...state.downloads.where((entry) => entry.id != item.id),
      ],
    );
  }

  void clearDownloads() {
    state = state.copyWith(downloads: const []);
  }

  Future<void> goBack() async {
    if (!state.canGoBack) return;
    final index = state.historyIndex - 1;
    state = state.copyWith(historyIndex: index);
    await openChannel(state.channelHistory[index], fromHistory: true);
  }

  Future<void> goForward() async {
    if (!state.canGoForward) return;
    final index = state.historyIndex + 1;
    state = state.copyWith(historyIndex: index);
    await openChannel(state.channelHistory[index], fromHistory: true);
  }

  Future<void> toggleMute(String channelId) async {
    MmChannel? current;
    for (final channel in state.channels) {
      if (channel.id == channelId) current = channel;
    }
    final muted = !(current?.muted ?? false);
    state = state.copyWith(
      channels: [
        for (final channel in state.channels)
          if (channel.id == channelId)
            channel.copyWith(muted: muted)
          else
            channel,
      ],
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
    final keep = state.threadRootId == rootId
        ? state.threadPosts
        : const <MmPost>[];
    final known = _postById(rootId);
    final following = {...state.followingThreadIds};
    if (known == null || known.isFollowing) following.add(rootId);
    final sameThread = state.threadRootId == rootId;
    state = state.copyWith(
      threadRootId: rootId,
      threadPosts: keep,
      alsoSendToChannel: false,
      followingThreadIds: following,
      pendingThreadFiles: sameThread ? state.pendingThreadFiles : const [],
    );
    if (ref.read(authControllerProvider).isDemo) {
      state = state.copyWith(threadPosts: DemoWorkspace.threadReplies);
      return;
    }
    final api = _api;
    if (api == null) return;
    try {
      final list = await api.thread(rootId);
      var posts = _oldestFirst(list.chronological);
      if (state.threadRootId != rootId) return;
      state = state.copyWith(threadPosts: posts, threadRootId: rootId);
      unawaited(_ensureUsers(posts.map((p) => p.userId)));
      posts = _oldestFirst(await _hydrateFiles(posts));
      if (state.threadRootId != rootId) return;
      state = state.copyWith(threadPosts: posts);
      _mergeFollowing(posts);
    } catch (error) {
      state = state.copyWith(error: '$error');
    }
    unawaited(_persistLocation());
  }

  void closeThread() {
    state = state.copyWith(clearThread: true, pendingThreadFiles: const []);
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
    state = state.copyWith(threadsUnreadOnly: unreadOnly, clearThread: true);
    unawaited(loadUserThreads());
  }

  Future<void> toggleStar(String channelId) async {
    final next = {...state.starredChannelIds};
    final starred = !next.remove(channelId);
    if (starred) next.add(channelId);
    state = state.copyWith(starredChannelIds: next);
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
    final next = {...state.flaggedPostIds};
    final flagged = !next.remove(postId);
    if (flagged) next.add(postId);
    state = state.copyWith(flaggedPostIds: next);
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
    final next = {...state.followingThreadIds};
    final follow = !next.remove(rootId);
    if (follow) next.add(rootId);
    state = state.copyWith(followingThreadIds: next);
    final session = ref.read(authControllerProvider).session;
    final team = state.team;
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
    if (state.rail == RailSection.threads) unawaited(loadUserThreads());
  }

  void setAlsoSend(bool value) {
    state = state.copyWith(alsoSendToChannel: value);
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
    state = state.copyWith(
      searchQuery: query,
      searching: true,
      searchOpen: true,
    );
    if (query.trim().isEmpty) {
      state = state.copyWith(
        searching: false,
        searchResults: const SearchResults(),
      );
      return;
    }
    final session = ref.read(authControllerProvider).session;
    if (session == null) {
      state = state.copyWith(searching: false);
      return;
    }
    if (session.demo) {
      final all = DemoWorkspace.posts.values.expand((e) => e);
      final hits = [
        for (final post in all)
          if (post.message.toLowerCase().contains(query.toLowerCase()))
            SearchHit(post: post, channelDisplay: 'eng-platform'),
      ];
      state = state.copyWith(
        searching: false,
        searchResults: SearchResults(messages: hits, filePosts: const []),
      );
      return;
    }
    final api = _api;
    final team = state.team;
    if (api == null || team == null) {
      state = state.copyWith(searching: false);
      return;
    }
    try {
      final results = await api.searchPosts(teamId: team.id, terms: query);
      await _ensureUsers(results.messages.map((h) => h.post.userId));
      final channels = {for (final c in state.channels) c.id: c};
      final labeled = [
        for (final hit in results.messages)
          SearchHit(
            post: hit.post,
            channelDisplay: channels[hit.post.channelId]?.title ?? '',
          ),
      ];
      state = state.copyWith(
        searching: false,
        searchResults: SearchResults(
          messages: labeled,
          filePosts: labeled.where((h) => h.post.fileIds.isNotEmpty).toList(),
        ),
      );
    } catch (error) {
      state = state.copyWith(searching: false, error: '$error');
    }
  }

  Future<List<MmChannel>> searchChannels(String query) async {
    if (query.trim().isEmpty) return state.channels.take(8).toList();
    final q = query.toLowerCase();
    final local = state.channels
        .where((c) => c.title.toLowerCase().contains(q) || c.name.contains(q))
        .take(12)
        .toList();
    final api = _api;
    final team = state.team;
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
    final local = state.users.values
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
      return await api.searchUsers(query, teamId: state.team?.id);
    } catch (_) {
      return local;
    }
  }

  void setRail(RailSection rail) {
    state = state.copyWith(
      rail: rail,
      searchOpen: rail == RailSection.search,
      settingsOpen: rail == RailSection.profile,
      clearThread: rail == RailSection.threads,
    );
    if (rail == RailSection.search) {
      state = state.copyWith(searchOpen: true);
    }
    if (rail == RailSection.threads) {
      unawaited(loadUserThreads());
    }
  }

  Future<void> loadUserThreads() async {
    final session = ref.read(authControllerProvider).session;
    final team = state.team;
    if (session == null || team == null) return;
    if (session.demo) {
      state = state.copyWith(
        userThreads: [
          for (final post in state.threadRoots)
            MmUserThread.fromPost(post, following: true, unreadReplies: 1),
        ],
        unreadThreadTotal: state.threadRoots.isEmpty ? 0 : 1,
        threadsLoading: false,
      );
      return;
    }
    final api = _api;
    if (api == null) return;
    state = state.copyWith(threadsLoading: true);
    try {
      final list = await api.userThreads(
        userId: session.user.id,
        teamId: team.id,
        unread: state.threadsUnreadOnly,
      );
      final following = {...state.followingThreadIds};
      for (final thread in list.threads) {
        if (thread.isFollowing) following.add(thread.id);
      }
      state = state.copyWith(
        userThreads: list.threads,
        unreadThreadTotal: list.totalUnreadThreads,
        followingThreadIds: following,
        threadsLoading: false,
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
      state = state.copyWith(
        userThreads: [
          for (final post in state.threadRoots)
            MmUserThread.fromPost(post, following: state.isFollowing(post.id)),
        ],
        threadsLoading: false,
      );
    }
  }

  Future<void> _markThreadRead(String threadId) async {
    final wasUnread = state.userThreads.any(
      (thread) => thread.id == threadId && thread.unread,
    );
    final next = [
      for (final thread in state.userThreads)
        if (thread.id == threadId)
          thread.copyWith(unreadReplies: 0, unreadMentions: 0)
        else
          thread,
    ];
    final unreadTotal = wasUnread
        ? (state.unreadThreadTotal - 1).clamp(0, state.unreadThreadTotal)
        : state.unreadThreadTotal;
    state = state.copyWith(userThreads: next, unreadThreadTotal: unreadTotal);
    final session = ref.read(authControllerProvider).session;
    final team = state.team;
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

  void setSearchOpen(bool open) {
    state = state.copyWith(
      searchOpen: open,
      findOpen: open ? false : state.findOpen,
      rail: open ? RailSection.search : RailSection.channels,
    );
  }

  void setFindOpen(bool open, {String query = ''}) {
    state = state.copyWith(
      findOpen: open,
      findQuery: open ? query : '',
      searchOpen: open ? false : state.searchOpen,
    );
  }

  void setFindQuery(String query) {
    state = state.copyWith(findQuery: query);
  }

  void revealFindHit(MmPost post) {
    state = state.copyWith(
      findOpen: false,
      scrollToPostId: post.id,
      scrollEpoch: post.isRoot ? state.scrollEpoch + 1 : state.scrollEpoch,
    );
    if (!post.isRoot) {
      unawaited(_openThreadAndScroll(post));
    }
  }

  Future<void> _openThreadAndScroll(MmPost post) async {
    await openThread(post.rootId);
    if (state.scrollToPostId != post.id) return;
    state = state.copyWith(scrollEpoch: state.scrollEpoch + 1);
  }

  void setSettingsOpen(bool open) {
    state = state.copyWith(
      settingsOpen: open,
      rail: open ? RailSection.profile : RailSection.channels,
    );
  }

  void clearNewLine() {
    if (state.newLineAt == 0) return;
    state = state.copyWith(newLineAt: 0);
  }

  void markViewedCurrent() {
    final id = state.selectedChannelId;
    if (id != null) unawaited(_markViewed(id));
  }

  void startEdit(String postId) {
    state = state.copyWith(editingPostId: postId);
  }

  void cancelEdit() {
    state = state.copyWith(clearEditing: true);
  }

  void startEditLast() {
    final me = ref.read(authControllerProvider).session?.user.id;
    if (me == null) return;
    for (final post in state.timeline.reversed) {
      if (post.userId != me) continue;
      if (post.isSystem || post.isFailed || post.isDeleted) continue;
      if (!post.isRoot) continue;
      startEdit(post.id);
      return;
    }
  }

  Future<void> editMessage(String message) async {
    final id = state.editingPostId;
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
    state = state.copyWith(clearEditing: true);
    if (ref.read(authControllerProvider).isDemo) return;
    final api = _api;
    if (api == null) return;
    try {
      _replacePost(await api.updatePost(id: id, message: text));
    } catch (error) {
      _replacePost(post);
      state = state.copyWith(error: '$error');
    }
  }

  void moveSidebar(int delta) {
    final list = state.sidebarChannels;
    if (list.isEmpty) return;
    final current = state.focusedChannelId ?? state.selectedChannelId;
    var index = list.indexWhere((channel) => channel.id == current);
    if (index < 0) {
      index = 0;
    } else {
      index = (index + delta).clamp(0, list.length - 1);
    }
    final next = list[index];
    state = state.copyWith(focusedChannelId: next.id);
    unawaited(openChannel(next.id));
  }

  void jumpShortcut(int index) {
    if (state.teams.length > 1) {
      if (index < state.teams.length) {
        unawaited(selectTeam(state.teams[index]));
      }
      return;
    }
    final list = state.sidebarChannels;
    if (index < list.length) {
      unawaited(openChannel(list[index].id));
    }
  }

  Future<void> setDesktopNotify(bool enabled) async {
    state = state.copyWith(desktopNotify: enabled);
    await ref.read(sessionStoreProvider).saveDesktopNotify(enabled);
  }

  Future<void> persistScrollAnchor({
    required bool pinned,
    String? postId,
    String? channelId,
  }) async {
    final id = channelId ?? state.selectedChannelId;
    if (id == null) return;
    await ref
        .read(sessionStoreProvider)
        .saveScrollAnchor(id, pinned: pinned, postId: postId);
  }

  Future<({bool pinned, String? postId})> readScrollAnchor(String channelId) {
    return ref.read(sessionStoreProvider).readScrollAnchor(channelId);
  }

  Future<void> _persistLocation() async {
    final teamId = state.team?.id;
    final channelId = state.selectedChannelId;
    if (teamId == null || channelId == null) return;
    await ref
        .read(sessionStoreProvider)
        .saveLastLocation(
          teamId: teamId,
          channelId: channelId,
          threadRootId: state.threadRootId,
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
      state = state.copyWith(categories: categories);
    } catch (_) {}
  }

  void _mergeFollowing(Iterable<MmPost> posts) {
    final next = {...state.followingThreadIds};
    var changed = false;
    for (final post in posts) {
      if (!post.isRoot) continue;
      if (post.isFollowing) {
        if (next.add(post.id)) changed = true;
      }
    }
    if (changed) state = state.copyWith(followingThreadIds: next);
  }

  void setFocused(bool focused) {
    state = state.copyWith(focused: focused);
    final channelId = state.selectedChannelId;
    if (focused && channelId != null) unawaited(_markViewed(channelId));
    if (!focused) unawaited(_persistLocation());
  }

  void typingInComposer({String parentId = ''}) {
    final channel = state.selectedChannel;
    if (channel == null) return;
    _ws?.userTyping(channelId: channel.id, parentId: parentId);
  }

  Future<void> catchUp() async {
    final api = _api;
    final session = ref.read(authControllerProvider).session;
    if (api == null || _lastSince == 0) return;
    try {
      final ids = {
        if (state.selectedChannelId != null) state.selectedChannelId!,
        ...state.posts.keys,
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
      if (session != null) {
        try {
          final channels = _withUnreads(
            state.channels,
            await api.channelMembersUnreads(session.user.id),
          );
          state = state.copyWith(
            channels: channels,
            mentionTotal: channels.fold<int>(0, (n, c) => n + c.mentionCount),
          );
        } catch (_) {}
      }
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
    switch (event.event) {
      case 'posted':
      case 'post_edited':
        final json = event.postJson();
        if (json != null) {
          final post = MmPost.fromJson(json);
          _rememberPostedChannel(event, post);
          _upsertPost(post);
          unawaited(_ensureUsers([post.userId]));
        }
      case 'post_deleted':
        final json = event.postJson();
        if (json != null) {
          final post = MmPost.fromJson(json);
          _replacePost(
            post.copyWith(deleteAt: DateTime.now().millisecondsSinceEpoch),
          );
        }
      case 'reaction_added':
      case 'reaction_removed':
        final raw = event.data['reaction'];
        Map<String, dynamic>? reaction;
        if (raw is String) {
          final decoded = jsonDecode(raw);
          if (decoded is Map) reaction = Map<String, dynamic>.from(decoded);
        } else if (raw is Map) {
          reaction = Map<String, dynamic>.from(raw);
        }
        if (reaction != null) {
          unawaited(
            _refreshPostFromReaction(
              MmReaction.fromJson(reaction),
              added: event.event == 'reaction_added',
            ),
          );
        }
      case 'typing':
        final userId = event.data['user_id'] as String? ?? '';
        final channelId = event.channelId;
        if (userId.isEmpty || channelId.isEmpty) return;
        _noteTyping(channelId, userId);
      case 'status_change':
        final userId = event.data['user_id'] as String? ?? '';
        final status = event.data['status'] as String? ?? 'offline';
        if (userId.isNotEmpty) {
          state = state.copyWith(statuses: {...state.statuses, userId: status});
        }
      case 'thread_updated':
      case 'thread_follow_changed':
      case 'thread_read_changed':
        if (state.rail == RailSection.threads) unawaited(loadUserThreads());
      case 'channel_created':
      case 'channel_updated':
      case 'direct_added':
      case 'user_added':
        unawaited(refreshWorkspace());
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
      for (final channel in state.channels)
        if (channel.id == channelId) channel,
    ];
    if (current.isEmpty) return;
    final channel = current.first;
    if (!channel.unread && channel.mentionCount == 0 && channel.msgCount == 0) {
      return;
    }
    final channels = [
      for (final item in state.channels)
        if (item.id == channelId)
          item.copyWith(unread: false, mentionCount: 0, msgCount: 0)
        else
          item,
    ];
    state = state.copyWith(
      channels: channels,
      mentionTotal: channels.fold<int>(0, (n, c) => n + c.mentionCount),
    );
  }

  Future<void> _ensureUsers(Iterable<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet();
    if (unique.isEmpty) return;
    final api = _api;
    if (api == null) return;
    final missing = unique.where((id) => !state.users.containsKey(id)).toSet();
    var users = state.users;
    if (missing.isNotEmpty) {
      try {
        final fetched = await api.usersByIds(missing.toList());
        users = {...users, for (final user in fetched) user.id: user};
      } catch (_) {}
    }
    var statuses = state.statuses;
    try {
      statuses = {...statuses, ...await api.statuses(unique.toList())};
    } catch (_) {}
    state = state.copyWith(users: users, statuses: statuses);
  }

  void _upsertPost(MmPost post) => _upsertPosts([post]);

  void _upsertPosts(List<MmPost> incoming) {
    if (incoming.isEmpty) return;
    final next = Map<String, List<MmPost>>.from(state.posts);
    for (final post in incoming) {
      final existing = next[post.channelId] ?? const <MmPost>[];
      final isNew = !existing.any((p) => p.id == post.id);
      var list = _mergePosts(existing, [post]);
      if (!post.isRoot && !post.isSystem) {
        list = _touchThreadRoot(list, post, isNew: isNew);
      }
      next[post.channelId] = list;
      if (state.threadRootId != null &&
          (post.id == state.threadRootId ||
              post.rootId == state.threadRootId)) {
        state = state.copyWith(
          threadPosts: _mergePosts(state.threadPosts, [post]),
        );
      }
    }
    final me = ref.read(authControllerProvider).session?.user;
    var channels = state.channels;
    for (final post in incoming) {
      channels = [
        for (final channel in channels)
          if (channel.id == post.channelId &&
              !(channel.id == state.selectedChannelId && state.focused) &&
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
    state = state.copyWith(
      posts: next,
      channels: channels,
      users: {
        ...state.users,
        for (final post in incoming)
          for (final user in post.participantUsers)
            if (user.id.isNotEmpty) user.id: user,
      },
      mentionTotal: channels.fold<int>(0, (n, c) => n + c.mentionCount),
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
    if (posts.isEmpty) return;
    try {
      await CacheStore(ref.read(databaseProvider)).putPosts(posts);
    } catch (_) {}
  }

  void _markDelivery(String pendingId, PostDelivery delivery) {
    MmPost patch(MmPost post) {
      if (post.id != pendingId && post.pendingPostId != pendingId) return post;
      return post.copyWith(delivery: delivery);
    }

    final next = Map<String, List<MmPost>>.from(state.posts);
    for (final entry in next.entries) {
      next[entry.key] = [for (final post in entry.value) patch(post)];
    }
    state = state.copyWith(
      posts: next,
      threadPosts: [for (final post in state.threadPosts) patch(post)],
    );
  }

  MmPost? _postById(String id) {
    for (final post in state.threadPosts) {
      if (post.id == id) return post;
    }
    for (final list in state.posts.values) {
      for (final post in list) {
        if (post.id == id) return post;
      }
    }
    return null;
  }

  void _replacePost(MmPost post) {
    final next = Map<String, List<MmPost>>.from(state.posts);
    final list = [...(next[post.channelId] ?? const <MmPost>[])];
    final index = list.indexWhere((p) => p.id == post.id);
    if (index >= 0) {
      list[index] = post;
      next[post.channelId] = list;
    }
    state = state.copyWith(
      posts: next,
      threadPosts: [
        for (final item in state.threadPosts)
          if (item.id == post.id) post else item,
      ],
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

  List<MmChannel> _withUnreads(
    List<MmChannel> channels,
    List<Map<String, dynamic>> members,
  ) {
    final byId = {for (final channel in channels) channel.id: channel};
    for (final member in members) {
      final id = member['channel_id'] as String? ?? '';
      final channel = byId[id];
      if (channel == null) continue;
      final lastViewed = _asInt(member['last_viewed_at']);
      final useRoot =
          member.containsKey('msg_count_root') && channel.totalMsgCountRoot > 0;
      final seen = _asInt(
        useRoot ? member['msg_count_root'] : member['msg_count'],
      );
      final total = useRoot ? channel.totalMsgCountRoot : channel.totalMsgCount;
      final mention = _asInt(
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

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  void _rememberPostedChannel(MmWsEvent event, MmPost post) {
    if (state.channels.any((channel) => channel.id == post.channelId)) {
      return;
    }
    final type = '${event.data['channel_type'] ?? ''}';
    if (type != 'D' && type != 'G') return;
    state = state.copyWith(
      channels: [
        ...state.channels,
        MmChannel(
          id: post.channelId,
          teamId: '${event.data['team_id'] ?? ''}',
          type: type,
          name: '${event.data['channel_name'] ?? ''}',
          displayName: '${event.data['channel_display_name'] ?? ''}',
        ),
      ],
    );
  }

  void _noteTyping(String channelId, String userId) {
    final next = {
      for (final entry in state.typing.entries) entry.key: {...entry.value},
    };
    next.putIfAbsent(channelId, () => {}).add(userId);
    state = state.copyWith(typing: next);
    final key = '$channelId:$userId';
    _typingPrune[key]?.cancel();
    _typingPrune[key] = Timer(const Duration(seconds: 4), () {
      _typingPrune.remove(key);
      final pruned = {
        for (final entry in state.typing.entries) entry.key: {...entry.value},
      };
      pruned[channelId]?.remove(userId);
      if (pruned[channelId]?.isEmpty ?? false) pruned.remove(channelId);
      state = state.copyWith(typing: pruned);
    });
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
