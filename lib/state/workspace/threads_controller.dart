import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

class ThreadsState {
  const ThreadsState({
    this.threadRootId,
    this.threadPosts = const [],
    this.userThreads = const [],
    this.threadsUnreadOnly = false,
    this.threadsLoading = false,
    this.unreadThreadTotal = 0,
    this.followingThreadIds = const {},
  });

  final String? threadRootId;
  final List<MmPost> threadPosts;
  final List<MmUserThread> userThreads;
  final bool threadsUnreadOnly;
  final bool threadsLoading;
  final int unreadThreadTotal;
  final Set<String> followingThreadIds;

  bool isFollowing(String rootId) => followingThreadIds.contains(rootId);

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

  ThreadsState copyWith({
    String? threadRootId,
    List<MmPost>? threadPosts,
    List<MmUserThread>? userThreads,
    bool? threadsUnreadOnly,
    bool? threadsLoading,
    int? unreadThreadTotal,
    Set<String>? followingThreadIds,
    bool clearThread = false,
  }) {
    return ThreadsState(
      threadRootId: clearThread ? null : (threadRootId ?? this.threadRootId),
      threadPosts: clearThread ? const [] : (threadPosts ?? this.threadPosts),
      userThreads: userThreads ?? this.userThreads,
      threadsUnreadOnly: threadsUnreadOnly ?? this.threadsUnreadOnly,
      threadsLoading: threadsLoading ?? this.threadsLoading,
      unreadThreadTotal: unreadThreadTotal ?? this.unreadThreadTotal,
      followingThreadIds: followingThreadIds ?? this.followingThreadIds,
    );
  }
}

class ThreadsController extends Notifier<ThreadsState> {
  @override
  ThreadsState build() => const ThreadsState();

  void set(ThreadsState next) => state = next;

  void update(ThreadsState Function(ThreadsState current) fn) {
    state = fn(state);
  }
}

final threadsControllerProvider =
    NotifierProvider<ThreadsController, ThreadsState>(ThreadsController.new);
