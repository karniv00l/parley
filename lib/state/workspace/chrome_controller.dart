import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

enum RailSection { channels, mentions, dms, threads, drafts, search, profile }

/// Which right-hand channel panel is open.
enum ChannelPanel { info, files }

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

class ChromeState {
  const ChromeState({
    this.rail = RailSection.channels,
    this.searchOpen = false,
    this.settingsOpen = false,
    this.searchQuery = '',
    this.searchResults = const SearchResults(),
    this.searching = false,
    this.findOpen = false,
    this.findQuery = '',
    this.error,
    this.notice,
    this.downloads = const [],
    this.flaggedPostIds = const {},
    this.unreadOnly = false,
    this.prefs = const UserPrefs(),
    this.shortcutsOpen = false,
    this.scheduled = const [],
    this.customEmoji = const [],
    this.commands = const [],
    this.bookmarks = const {},
    this.panelChannelId,
    this.panel = ChannelPanel.info,
    this.lightbox,
  });

  final RailSection rail;
  final bool searchOpen;
  final bool settingsOpen;
  final String searchQuery;
  final SearchResults searchResults;
  final bool searching;
  final bool findOpen;
  final String findQuery;
  final String? error;
  final String? notice;
  final List<DownloadItem> downloads;
  final Set<String> flaggedPostIds;
  final bool unreadOnly;
  final UserPrefs prefs;
  final bool shortcutsOpen;
  final List<MmScheduledPost> scheduled;
  final List<MmCustomEmoji> customEmoji;
  final List<MmSlashCommand> commands;
  final Map<String, List<MmChannelBookmark>> bookmarks;
  final String? panelChannelId;
  final ChannelPanel panel;
  final MmFileInfo? lightbox;

  bool isFlagged(String postId) => flaggedPostIds.contains(postId);

  ChromeState copyWith({
    RailSection? rail,
    bool? searchOpen,
    bool? settingsOpen,
    String? searchQuery,
    SearchResults? searchResults,
    bool? searching,
    bool? findOpen,
    String? findQuery,
    String? error,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
    List<DownloadItem>? downloads,
    Set<String>? flaggedPostIds,
    bool? unreadOnly,
    UserPrefs? prefs,
    bool? shortcutsOpen,
    List<MmScheduledPost>? scheduled,
    List<MmCustomEmoji>? customEmoji,
    List<MmSlashCommand>? commands,
    Map<String, List<MmChannelBookmark>>? bookmarks,
    String? panelChannelId,
    ChannelPanel? panel,
    bool clearPanel = false,
    MmFileInfo? lightbox,
    bool clearLightbox = false,
  }) {
    return ChromeState(
      rail: rail ?? this.rail,
      searchOpen: searchOpen ?? this.searchOpen,
      settingsOpen: settingsOpen ?? this.settingsOpen,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: searchResults ?? this.searchResults,
      searching: searching ?? this.searching,
      findOpen: findOpen ?? this.findOpen,
      findQuery: findQuery ?? this.findQuery,
      error: clearError ? null : (error ?? this.error),
      notice: clearNotice ? null : (notice ?? this.notice),
      downloads: downloads ?? this.downloads,
      flaggedPostIds: flaggedPostIds ?? this.flaggedPostIds,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      prefs: prefs ?? this.prefs,
      shortcutsOpen: shortcutsOpen ?? this.shortcutsOpen,
      scheduled: scheduled ?? this.scheduled,
      customEmoji: customEmoji ?? this.customEmoji,
      commands: commands ?? this.commands,
      bookmarks: bookmarks ?? this.bookmarks,
      panelChannelId: clearPanel
          ? null
          : (panelChannelId ?? this.panelChannelId),
      panel: panel ?? this.panel,
      lightbox: clearLightbox ? null : (lightbox ?? this.lightbox),
    );
  }
}

class ChromeController extends Notifier<ChromeState> {
  @override
  ChromeState build() => const ChromeState();

  void set(ChromeState next) => state = next;

  void update(ChromeState Function(ChromeState current) fn) {
    state = fn(state);
  }
}

final chromeControllerProvider =
    NotifierProvider<ChromeController, ChromeState>(ChromeController.new);
