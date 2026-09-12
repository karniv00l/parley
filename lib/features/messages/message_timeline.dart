import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/channel_label.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/typing_dots.dart';
import 'message_row.dart';

class MessageTimeline extends ConsumerStatefulWidget {
  const MessageTimeline({super.key});

  @override
  ConsumerState<MessageTimeline> createState() => _MessageTimelineState();
}

class _MessageTimelineState extends ConsumerState<MessageTimeline>
    with WidgetsBindingObserver {
  final _controller = ScrollController();
  final _newLineKey = GlobalKey();
  final _postKeys = <String, GlobalKey>{};
  Timer? _anchorWrite;
  int _arrivalCount = 0;
  bool _arrivalMention = false;
  String? _channelId;
  bool _restoreQueued = false;
  bool _needsRestore = false;
  bool _restoring = false;
  int _restoreTries = 0;
  bool _wasPinned = true;
  String? _jumpPostId;
  int _jumpTries = 0;

  bool get _pinned {
    if (!_controller.hasClients) return true;
    return _controller.offset <= 80;
  }

  GlobalKey _keyFor(String id) => _postKeys.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _anchorWrite?.cancel();
    _flushAnchor(_channelId);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _flushAnchor(_channelId);
    }
  }

  void _onScroll() {
    if (!_controller.hasClients || _restoring) return;
    final pos = _controller.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent - 80) {
      ref.read(workspaceControllerProvider.notifier).loadOlder();
    }
    final pinned = _pinned;
    if (pinned) {
      if (_arrivalCount > 0 || _arrivalMention) {
        setState(() {
          _arrivalCount = 0;
          _arrivalMention = false;
        });
      }
      if (!_wasPinned) {
        final notifier = ref.read(workspaceControllerProvider.notifier);
        notifier.clearNewLine();
        notifier.markViewedCurrent();
      }
    }
    _wasPinned = pinned;
    _scheduleAnchor();
  }

  void _scheduleAnchor() {
    if (_restoring) return;
    _anchorWrite?.cancel();
    _anchorWrite = Timer(const Duration(milliseconds: 280), () {
      _flushAnchor(_channelId);
    });
  }

  void _flushAnchor(String? channelId) {
    if (channelId == null || _restoring) return;
    if (!mounted || !_controller.hasClients) return;
    _anchorWrite?.cancel();
    final pinned = _controller.offset <= 80;
    final postId = pinned ? null : _visiblePostId();
    if (!pinned && (postId == null || postId.isEmpty)) return;
    unawaited(
      ref
          .read(workspaceControllerProvider.notifier)
          .persistScrollAnchor(
            channelId: channelId,
            pinned: pinned,
            postId: postId,
          ),
    );
  }

  bool _isVisible(String id) {
    final ctx = _postKeys[id]?.currentContext;
    if (ctx == null) return false;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return false;
    final offset = box.localToGlobal(Offset.zero);
    final view = context.findRenderObject() as RenderBox?;
    if (view == null || !view.hasSize) return false;
    final top = view.localToGlobal(Offset.zero).dy;
    final bottom = top + view.size.height;
    final postTop = offset.dy;
    final postBottom = postTop + box.size.height;
    return postBottom > top && postTop < bottom;
  }

  String? _visiblePostId() {
    String? best;
    double? bestTop;
    for (final id in _postKeys.keys) {
      if (!_isVisible(id)) continue;
      final box =
          _postKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero).dy;
      if (bestTop == null || top < bestTop) {
        bestTop = top;
        best = id;
      }
    }
    return best;
  }

  Future<void> _scrollToPost(String postId) async {
    if (!mounted) return;
    _jumpPostId = postId;
    _jumpTries = 0;
    await _tryJumpToPost();
  }

  Future<void> _tryJumpToPost() async {
    if (!mounted) return;
    final id = _jumpPostId;
    if (id == null) return;
    final ctx = _keyFor(id).currentContext;
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.35,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
      _jumpPostId = null;
      if (mounted) setState(() {});
      return;
    }
    if (_jumpTries < 8) {
      _jumpTries++;
      if (mounted) setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_tryJumpToPost());
      });
      return;
    }
    _jumpPostId = null;
    if (mounted) setState(() {});
  }

  void _jumpLatest({bool animate = true}) {
    if (!_controller.hasClients) return;
    if (animate) {
      unawaited(
        _controller.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _controller.jumpTo(0);
    }
  }

  void _tapChip() {
    setState(() {
      _arrivalCount = 0;
      _arrivalMention = false;
    });
    final notifier = ref.read(workspaceControllerProvider.notifier);
    notifier.clearNewLine();
    notifier.markViewedCurrent();
    _jumpLatest();
  }

  Future<void> _restore() async {
    if (!mounted) return;
    _restoring = true;
    final workspace = ref.read(workspaceControllerProvider);
    final channelId = workspace.selectedChannelId;
    if (channelId == null) {
      _restoring = false;
      return;
    }
    await Future<void>.delayed(Duration.zero);
    if (!mounted ||
        ref.read(workspaceControllerProvider).selectedChannelId != channelId) {
      _restoring = false;
      return;
    }

    if (ref.read(workspaceControllerProvider).newLineAt > 0) {
      final ctx = _newLineKey.currentContext;
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.25,
          duration: Duration.zero,
        );
        _needsRestore = false;
        _restoreQueued = false;
        _restoring = false;
        return;
      }
    }

    final anchor = await ref
        .read(workspaceControllerProvider.notifier)
        .readScrollAnchor(channelId);
    if (!mounted ||
        ref.read(workspaceControllerProvider).selectedChannelId != channelId) {
      _restoring = false;
      return;
    }
    if (anchor.pinned || anchor.postId == null) {
      _jumpLatest(animate: false);
    } else {
      final ctx = _keyFor(anchor.postId!).currentContext;
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.35,
          duration: Duration.zero,
        );
      } else {
        final exists = ref
            .read(workspaceControllerProvider)
            .timeline
            .any((post) => post.id == anchor.postId);
        if (exists && _restoreTries < 8) {
          _restoreTries++;
          _restoreQueued = true;
          _needsRestore = true;
          _restoring = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(_restore());
          });
          return;
        }
        _jumpLatest(animate: false);
      }
    }
    _needsRestore = false;
    _restoreQueued = false;
    _restoring = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final posts = workspace.timeline
        .where((p) => p.isRoot && !p.isDeleted)
        .toList();
    final newestFirst = posts.reversed.toList();
    final me = ref.watch(authControllerProvider).session?.user;
    final typing = workspace
        .typingIn(workspace.selectedChannelId)
        .where((id) => id != me?.id)
        .map((id) => workspace.users[id]?.displayName ?? 'Someone')
        .toList();

    final channelId = workspace.selectedChannelId;
    if (channelId != _channelId) {
      _flushAnchor(_channelId);
      _channelId = channelId;
      _arrivalCount = 0;
      _arrivalMention = false;
      _postKeys.clear();
      _needsRestore = true;
      _restoreQueued = false;
      _restoreTries = 0;
      _wasPinned = true;
      _jumpPostId = null;
      _jumpTries = 0;
    }
    if (_needsRestore && posts.isNotEmpty && !_restoreQueued) {
      _restoreQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_restore());
      });
    }

    ref.listen(workspaceControllerProvider.select((s) => s.pinEpoch), (
      previous,
      next,
    ) {
      if (previous == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpLatest();
      });
    });

    ref.listen(workspaceControllerProvider.select((s) => s.scrollEpoch), (
      previous,
      next,
    ) {
      if (previous == next) return;
      final workspace = ref.read(workspaceControllerProvider);
      final id = workspace.scrollToPostId;
      if (id == null) return;
      final inTimeline = workspace.timeline.any(
        (post) => post.id == id && post.isRoot,
      );
      if (!inTimeline) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_scrollToPost(id));
      });
    });

    ref.listen(workspaceControllerProvider.select((s) => s.timeline), (
      previous,
      next,
    ) {
      if (previous == null || _pinned) return;
      final seen = {for (final post in previous) post.id};
      var count = 0;
      var mention = false;
      for (final post in next) {
        if (!post.isRoot || post.isDeleted || seen.contains(post.id)) {
          continue;
        }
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

    if (workspace.loading && posts.isEmpty) {
      return const MessageListSkeleton();
    }
    if (posts.isEmpty) {
      return Center(
        child: Text(
          'Nothing here yet. Say hello.',
          style: TextStyle(
            fontFamily: colors.typography.ui,
            color: colors.textMuted,
          ),
        ),
      );
    }

    return Stack(
      children: [
        ListView.builder(
          scrollCacheExtent: ScrollCacheExtent.pixels(
            _needsRestore || _restoring || _jumpPostId != null ? 20000 : 1200,
          ),
          controller: _controller,
          reverse: true,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          itemCount: newestFirst.length + (workspace.loadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (workspace.loadingMore && index == newestFirst.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: MessageListSkeleton(count: 2, padded: false),
              );
            }
            final post = newestFirst[index];
            final older = index + 1 < newestFirst.length
                ? newestFirst[index + 1]
                : null;
            final showDate =
                older == null || !_sameDay(older.createdAt, post.createdAt);
            final cutoff = workspace.newLineAt;
            final showNew =
                cutoff > 0 &&
                post.createAt > cutoff &&
                (older == null || older.createAt <= cutoff);
            return Column(
              children: [
                if (showDate) _DateDivider(date: post.createdAt),
                if (showNew) _NewMessagesDivider(key: _newLineKey),
                KeyedSubtree(
                  key: _keyFor(post.id),
                  child: MessageRow(
                    post: post,
                    grouped:
                        !showDate && !showNew && isContinuation(post, older),
                    sameAuthor: !showNew && isSamePoster(post, older),
                  ),
                ),
                if (index == 0 && typing.isNotEmpty) _TypingLine(names: typing),
              ],
            );
          },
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
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class ArrivalChip extends StatelessWidget {
  const ArrivalChip({
    super.key,
    required this.count,
    required this.mention,
    required this.onTap,
  });

  final int count;
  final bool mention;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = mention
        ? 'Someone mentioned you'
        : count == 1
        ? '1 new'
        : '$count new';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: mention ? colors.accent : colors.bgRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: mention ? colors.accent : colors.hairline),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: mention ? colors.accentOn : colors.text,
          ),
        ),
      ),
    );
  }
}

class _TypingLine extends StatelessWidget {
  const _TypingLine({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TypingDots(colors: [colors.accent, colors.textMuted, colors.wash]),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                '${names.join(', ')} ${names.length == 1 ? 'is' : 'are'} typing…',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12,
                  height: 1,
                  color: colors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = DateTime.now();
    final label =
        date.year == now.year && date.month == now.month && date.day == now.day
        ? 'Today'
        : DateFormat('d MMM').format(date).toUpperCase();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: colors.hairline)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1,
                color: colors.textMuted,
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: colors.hairline)),
        ],
      ),
    );
  }
}

class _NewMessagesDivider extends StatelessWidget {
  const _NewMessagesDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: colors.alert)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'NEW MESSAGES',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
                height: 1,
                color: colors.alert,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AttachmentCard extends StatelessWidget {
  const AttachmentCard({super.key, required this.attachment});

  final MmAttachment attachment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      constraints: const BoxConstraints(maxWidth: 440),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    attachment.title.isEmpty
                        ? attachment.fallback
                        : attachment.title,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: colors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (attachment.imageUrl.isNotEmpty || attachment.thumbUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 0, 13, 11),
              child: AuthImage(
                url: attachment.imageUrl.isNotEmpty
                    ? attachment.imageUrl
                    : attachment.thumbUrl,
                maxHeight: 200,
              ),
            ),
          if (attachment.text.isNotEmpty || attachment.footer.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(13, 0, 13, 11),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.hairline)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Text(
                  [
                    attachment.text,
                    attachment.footer,
                  ].where((e) => e.isNotEmpty).join('  ·  '),
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11.5,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
