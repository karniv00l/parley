import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../providers.dart';

final selectedChannelProvider = Provider<MmChannel?>((ref) {
  return ref.watch(sessionControllerProvider).selectedChannel;
});

final sidebarChannelsProvider = Provider<List<MmChannel>>((ref) {
  return ref.watch(sessionControllerProvider).sidebarChannels;
});

final currentTimelineProvider = Provider<List<MmPost>>((ref) {
  final id = ref.watch(
    sessionControllerProvider.select((s) => s.selectedChannelId),
  );
  final posts = ref.watch(timelineControllerProvider.select((s) => s.posts));
  if (id == null) return const [];
  return posts[id] ?? const [];
});

final inboxThreadsProvider = Provider<List<MmUserThread>>((ref) {
  return ref.watch(threadsControllerProvider).inboxThreads;
});

final threadCountProvider = Provider<int>((ref) {
  return ref.watch(threadsControllerProvider.select((s) => s.threadCount));
});

final pendingFilesForProvider = Provider.family<List<MmFileInfo>, String?>((
  ref,
  rootId,
) {
  return ref.watch(composerControllerProvider).pendingFor(rootId);
});

final flaggedPostsProvider = Provider<List<MmPost>>((ref) {
  final flagged = ref.watch(
    chromeControllerProvider.select((s) => s.flaggedPostIds),
  );
  final posts = ref.watch(timelineControllerProvider.select((s) => s.posts));
  final out = <MmPost>[];
  for (final list in posts.values) {
    for (final post in list) {
      if (flagged.contains(post.id)) out.add(post);
    }
  }
  out.sort((a, b) => b.createAt.compareTo(a.createAt));
  return out;
});

final mentionsProvider = Provider<List<MmPost>>((ref) {
  final user = ref.watch(authControllerProvider).session?.user;
  if (user == null) return const [];
  final posts = ref.watch(timelineControllerProvider.select((s) => s.posts));
  final out = <MmPost>[];
  for (final list in posts.values) {
    for (final post in list) {
      if (!post.isDeleted && post.mentionsUser(user)) out.add(post);
    }
  }
  out.sort((a, b) => b.createAt.compareTo(a.createAt));
  return out;
});
