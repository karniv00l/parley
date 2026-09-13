import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

class SessionState {
  const SessionState({
    this.teams = const [],
    this.team,
    this.channels = const [],
    this.selectedChannelId,
    this.users = const {},
    this.channelMembers = const {},
    this.statuses = const {},
    this.categories = const [],
    this.starredChannelIds = const {},
    this.mentionTotal = 0,
    this.channelHistory = const [],
    this.historyIndex = -1,
    this.focusedChannelId,
    this.channelStats = const {},
    this.focused = true,
    this.hiddenDmIds = const {},
    this.customStatuses = const {},
    this.ownStatus = 'online',
  });

  final List<MmTeam> teams;
  final MmTeam? team;
  final List<MmChannel> channels;
  final String? selectedChannelId;
  final Map<String, MmUser> users;
  final Map<String, List<String>> channelMembers;
  final Map<String, String> statuses;
  final List<MmChannelCategory> categories;
  final Set<String> starredChannelIds;
  final int mentionTotal;
  final List<String> channelHistory;
  final int historyIndex;
  final String? focusedChannelId;
  final Map<String, ChannelStats> channelStats;
  final bool focused;
  final Set<String> hiddenDmIds;
  final Map<String, MmCustomStatus> customStatuses;
  final String ownStatus;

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

  List<MmChannel> get unread => channels
      .where((c) => c.unread || c.mentionCount > 0 || c.msgCount > 0)
      .toList();

  List<MmChannel> get publicChannels =>
      channels.where((c) => !c.isDirect && !c.isDeleted).toList();

  List<MmChannel> get dms =>
      channels.where((c) => c.isDirect && !hiddenDmIds.contains(c.id)).toList();

  bool isStarred(String channelId) => starredChannelIds.contains(channelId);

  ChannelStats? statsFor(String channelId) => channelStats[channelId];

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

  SessionState copyWith({
    List<MmTeam>? teams,
    MmTeam? team,
    List<MmChannel>? channels,
    String? selectedChannelId,
    Map<String, MmUser>? users,
    Map<String, List<String>>? channelMembers,
    Map<String, String>? statuses,
    List<MmChannelCategory>? categories,
    Set<String>? starredChannelIds,
    int? mentionTotal,
    List<String>? channelHistory,
    int? historyIndex,
    String? focusedChannelId,
    Map<String, ChannelStats>? channelStats,
    bool? focused,
    Set<String>? hiddenDmIds,
    Map<String, MmCustomStatus>? customStatuses,
    String? ownStatus,
    bool clearSelected = false,
  }) {
    return SessionState(
      teams: teams ?? this.teams,
      team: team ?? this.team,
      channels: channels ?? this.channels,
      selectedChannelId: clearSelected
          ? null
          : (selectedChannelId ?? this.selectedChannelId),
      users: users ?? this.users,
      channelMembers: channelMembers ?? this.channelMembers,
      statuses: statuses ?? this.statuses,
      categories: categories ?? this.categories,
      starredChannelIds: starredChannelIds ?? this.starredChannelIds,
      mentionTotal: mentionTotal ?? this.mentionTotal,
      channelHistory: channelHistory ?? this.channelHistory,
      historyIndex: historyIndex ?? this.historyIndex,
      focusedChannelId: focusedChannelId ?? this.focusedChannelId,
      channelStats: channelStats ?? this.channelStats,
      focused: focused ?? this.focused,
      hiddenDmIds: hiddenDmIds ?? this.hiddenDmIds,
      customStatuses: customStatuses ?? this.customStatuses,
      ownStatus: ownStatus ?? this.ownStatus,
    );
  }
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  void set(SessionState next) => state = next;

  void update(SessionState Function(SessionState current) fn) {
    state = fn(state);
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);
