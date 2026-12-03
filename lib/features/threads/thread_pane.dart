import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../features/composer/composer.dart';
import '../../features/messages/message_row.dart';
import '../../features/messages/message_timeline.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';

class ThreadPane extends ConsumerStatefulWidget {
  const ThreadPane({super.key, this.expand = false});

  final bool expand;

  @override
  ConsumerState<ThreadPane> createState() => _ThreadPaneState();
}

class _ThreadPaneState extends ConsumerState<ThreadPane> {
  final _controller = ScrollController();
  final _listController = ListController();
  int _arrivalCount = 0;
  bool _arrivalMention = false;
  String? _rootId;
  bool _pinQueued = false;
  List<String> _orderedIds = const [];

  bool get _pinned {
    if (!_controller.hasClients) return true;
    final pos = _controller.position;
    return pos.pixels >= pos.maxScrollExtent - 80;
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    _listController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    if (_pinned && (_arrivalCount > 0 || _arrivalMention)) {
      setState(() {
        _arrivalCount = 0;
        _arrivalMention = false;
      });
    }
  }

  void _pinToEnd({bool animate = true}) {
    if (!_controller.hasClients) return;
    final end = _controller.position.maxScrollExtent;
    if (animate) {
      unawaited(
        _controller.animateTo(
          end,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _controller.jumpTo(end);
    }
  }

  void _queuePin() {
    if (_pinQueued) return;
    _pinQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pinQueued = false;
      if (mounted) _pinToEnd(animate: false);
    });
  }

  void _tapChip() {
    setState(() {
      _arrivalCount = 0;
      _arrivalMention = false;
    });
    _pinToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final threads = ref.watch(threadsControllerProvider);
    final session = ref.watch(sessionControllerProvider);
    final timeline = ref.watch(timelineControllerProvider);
    final posts = [...threads.threadPosts]
      ..sort((a, b) => a.createAt.compareTo(b.createAt));
    final root = posts.cast<MmPost?>().firstWhere(
      (post) => post!.id == threads.threadRootId,
      orElse: () => posts.isEmpty ? null : posts.first,
    );
    final replies = [
      for (final post in posts)
        if (post.id != root?.id) post,
    ];
    final channel = session.selectedChannel;
    final replyCount = [
      root?.replyCount ?? 0,
      replies.where((p) => !p.isDeleted).length,
    ].reduce((a, b) => a > b ? a : b);
    // Mirrors the list children below (root, rule, [date divider], reply…)
    // so scroll-to-post indices line up.
    _orderedIds = [
      if (root != null) root.id,
      '',
      for (var i = 0; i < replies.length; i++) ...[
        if (root != null &&
            !_sameDay(
              replies[i].createdAt,
              (i == 0 ? root : replies[i - 1]).createdAt,
            ))
          '',
        replies[i].id,
      ],
    ];
    final following =
        threads.threadRootId != null &&
        threads.isFollowing(threads.threadRootId!);
    final me = ref.watch(authControllerProvider).session?.user;
    final subtitle = channel == null
        ? '$replyCount ${replyCount == 1 ? 'reply' : 'replies'}'
        : '${channelLabel(channel, session.users, me?.id, memberIds: session.channelMembers[channel.id] ?? const [])} · $replyCount ${replyCount == 1 ? 'reply' : 'replies'}';

    if (threads.threadRootId != _rootId) {
      _rootId = threads.threadRootId;
      _arrivalCount = 0;
      _arrivalMention = false;
      final jumpId = timeline.scrollToPostId;
      final jumpingHere =
          jumpId != null && posts.any((post) => post.id == jumpId);
      if (posts.isNotEmpty && !jumpingHere) _queuePin();
    }

    ref.listen(timelineControllerProvider.select((s) => s.scrollEpoch), (
      previous,
      next,
    ) {
      if (previous == next) return;
      final id = ref.read(timelineControllerProvider).scrollToPostId;
      if (id == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final index = _orderedIds.indexOf(id);
        if (index < 0 || !_listController.isAttached) return;
        _listController.animateToItem(
          index: index,
          scrollController: _controller,
          alignment: 0.35,
          duration: (_) => const Duration(milliseconds: 180),
          curve: (_) => Curves.easeOutCubic,
        );
      });
    });

    ref.listen(threadsControllerProvider.select((s) => s.threadPosts), (
      previous,
      next,
    ) {
      if (previous == null) return;
      if (previous.isEmpty && next.isNotEmpty) {
        final jumpId = ref.read(timelineControllerProvider).scrollToPostId;
        if (jumpId == null || !next.any((post) => post.id == jumpId)) {
          _queuePin();
        }
        return;
      }
      final seen = {for (final post in previous) post.id};
      final mine = [
        for (final post in next)
          if (!seen.contains(post.id) && me != null && post.userId == me.id)
            post,
      ];
      if (mine.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _pinToEnd();
        });
        return;
      }
      if (_pinned) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pinned) _pinToEnd(animate: false);
        });
        return;
      }
      var count = 0;
      var mention = false;
      for (final post in next) {
        if (post.isDeleted || seen.contains(post.id)) continue;
        if (me != null && post.userId == me.id) continue;
        count++;
        if (me != null && post.mentionsUser(me)) mention = true;
      }
      if (count > 0 && mounted) {
        setState(() {
          _arrivalCount += count;
          _arrivalMention = _arrivalMention || mention;
        });
      }
    });

    return Container(
      width: widget.expand ? null : ParleySpacing.thread,
      decoration: BoxDecoration(
        color: widget.expand ? colors.bg : colors.sidebar,
        border: widget.expand
            ? null
            : Border(left: BorderSide(color: colors.hairline)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: ParleySpacing.header,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thread',
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 13.5,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 11,
                            height: 1,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (threads.threadRootId != null)
                    _FollowingChip(
                      following: following,
                      onTap: () => ref
                          .read(workspaceCoordinatorProvider)
                          .toggleFollowing(threads.threadRootId!),
                    ),
                  HoverIcon(
                    icon: ParleyIconName.expand,
                    tooltip: 'Focus in channel',
                    size: 26,
                    onTap: () => ref
                        .read(workspaceCoordinatorProvider)
                        .focusThreadInChannel(),
                  ),
                  HoverIcon(
                    icon: ParleyIconName.close,
                    tooltip: 'Close thread',
                    size: 26,
                    immediate: true,
                    onTap: () =>
                        ref.read(workspaceCoordinatorProvider).closeThread(),
                  ),
                ],
              ),
            ),
          ),
          Container(height: 1, color: colors.hairline),
          Expanded(
            child: posts.isEmpty
                ? const ThreadSkeleton()
                : Stack(
                    children: [
                      SuperListView(
                        controller: _controller,
                        listController: _listController,
                        // Rows run edge to edge so the hover highlight spans
                        // the pane; each row insets its own content.
                        padding: const EdgeInsets.fromLTRB(0, 6, 0, 16),
                        children: [
                          MessageRow(post: root!, compact: true, inset: 16),
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                            height: 1,
                            color: colors.hairline,
                          ),
                          for (var i = 0; i < replies.length; i++) ...[
                            if (!_sameDay(
                              replies[i].createdAt,
                              (i == 0 ? root : replies[i - 1]).createdAt,
                            ))
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: DateDivider(date: replies[i].createdAt),
                              ),
                            MessageRow(
                              post: replies[i],
                              compact: true,
                              inset: 16,
                              // The first reply always shows its author below
                              // the divider, even right after the root.
                              grouped:
                                  i > 0 &&
                                  isContinuation(replies[i], replies[i - 1]),
                            ),
                          ],
                        ],
                      ),
                      if (_arrivalCount > 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 10,
                          child: Center(
                            child: ArrivalChip(
                              count: _arrivalCount,
                              mention: _arrivalMention,
                              onTap: _tapChip,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          Composer(
            key: ValueKey('thread-${threads.threadRootId}'),
            rootId: threads.threadRootId,
            placeholder: 'Reply in thread…',
          ),
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _FollowingChip extends StatefulWidget {
  const _FollowingChip({required this.following, required this.onTap});

  final bool following;
  final VoidCallback onTap;

  @override
  State<_FollowingChip> createState() => _FollowingChipState();
}

class _FollowingChipState extends State<_FollowingChip> {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: PressScale(
        onTap: widget.onTap,
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.following ? colors.accentMuted : colors.wash,
            borderRadius: BorderRadius.circular(8),
            boxShadow: widget.following
                ? [BoxShadow(color: colors.accent.withValues(alpha: 0.3))]
                : null,
          ),
          child: Text(
            widget.following ? 'Following' : 'Follow',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1,
              color: widget.following ? colors.accent : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
