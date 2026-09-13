import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

class TimelineState {
  const TimelineState({
    this.posts = const {},
    this.typing = const {},
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.newLineAt = 0,
    this.scrollToPostId,
    this.scrollEpoch = 0,
    this.pinEpoch = 0,
  });

  final Map<String, List<MmPost>> posts;
  final Map<String, Set<String>> typing;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final int newLineAt;
  final String? scrollToPostId;
  final int scrollEpoch;
  final int pinEpoch;

  List<MmPost> postsFor(String? channelId) {
    if (channelId == null) return const [];
    return posts[channelId] ?? const [];
  }

  Set<String> typingIn(String? channelId) {
    if (channelId == null || channelId.isEmpty) return const {};
    return typing[channelId] ?? const {};
  }

  bool someoneTypingIn(String channelId) => typingIn(channelId).isNotEmpty;

  TimelineState copyWith({
    Map<String, List<MmPost>>? posts,
    Map<String, Set<String>>? typing,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    int? newLineAt,
    String? scrollToPostId,
    int? scrollEpoch,
    int? pinEpoch,
    bool clearScrollTo = false,
  }) {
    return TimelineState(
      posts: posts ?? this.posts,
      typing: typing ?? this.typing,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      newLineAt: newLineAt ?? this.newLineAt,
      scrollToPostId: clearScrollTo
          ? null
          : (scrollToPostId ?? this.scrollToPostId),
      scrollEpoch: scrollEpoch ?? this.scrollEpoch,
      pinEpoch: pinEpoch ?? this.pinEpoch,
    );
  }
}

class TimelineController extends Notifier<TimelineState> {
  @override
  TimelineState build() => const TimelineState();

  void set(TimelineState next) => state = next;

  void update(TimelineState Function(TimelineState current) fn) {
    state = fn(state);
  }
}

final timelineControllerProvider =
    NotifierProvider<TimelineController, TimelineState>(TimelineController.new);
