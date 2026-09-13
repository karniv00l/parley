import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

enum RailSection { channels, mentions, dms, threads, drafts, search, profile }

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
    this.downloads = const [],
    this.desktopNotify = true,
    this.flaggedPostIds = const {},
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
  final List<DownloadItem> downloads;
  final bool desktopNotify;
  final Set<String> flaggedPostIds;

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
    List<DownloadItem>? downloads,
    bool? desktopNotify,
    Set<String>? flaggedPostIds,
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
      downloads: downloads ?? this.downloads,
      desktopNotify: desktopNotify ?? this.desktopNotify,
      flaggedPostIds: flaggedPostIds ?? this.flaggedPostIds,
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
