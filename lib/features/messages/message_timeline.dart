import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
import '../../widgets/markdown/mm_markdown.dart';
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
  final _listController = ListController();
  Timer? _anchorWrite;
  int _arrivalCount = 0;
  bool _arrivalMention = false;
  String? _channelId;
  bool _restoreQueued = false;
  bool _needsRestore = false;
  bool _restoring = false;
  bool _wasPinned = true;
  List<String> _orderedIds = const [];

  bool get _pinned {
    if (!_controller.hasClients) return true;
    return _controller.offset <= 80;
  }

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
    _listController.dispose();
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
      ref.read(workspaceCoordinatorProvider).loadOlder();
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
        final notifier = ref.read(workspaceCoordinatorProvider);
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
          .read(workspaceCoordinatorProvider)
          .persistScrollAnchor(
            channelId: channelId,
            pinned: pinned,
            postId: postId,
          ),
    );
  }

  String? _visiblePostId() {
    if (!_listController.isAttached) return null;
    final range = _listController.unobstructedVisibleRange;
    if (range == null) return null;
    // reverse:true — $1 is the newest row (visual bottom), $2 the oldest
    // (visual top). Persist the topmost message so a later 0.35 jump
    // keeps the same reading position.
    var index = range.$2;
    if (index >= _orderedIds.length) index = _orderedIds.length - 1;
    if (index < 0) return null;
    return _orderedIds[index];
  }

  bool _jumpToPost(
    String postId, {
    bool animate = true,
    double alignment = 0.35,
  }) {
    final index = _orderedIds.indexOf(postId);
    if (index < 0 || !_listController.isAttached) return false;
    if (animate) {
      _listController.animateToItem(
        index: index,
        scrollController: _controller,
        alignment: alignment,
        duration: (_) => const Duration(milliseconds: 180),
        curve: (_) => Curves.easeOutCubic,
      );
    } else {
      _listController.jumpToItem(
        index: index,
        scrollController: _controller,
        alignment: alignment,
      );
    }
    return true;
  }

  String? _postIdAtNewLine(int cutoff) {
    if (cutoff <= 0) return null;
    final newestFirst = ref
        .read(currentTimelineProvider)
        .where((post) => post.isRoot && !post.isDeleted)
        .toList()
        .reversed
        .toList();
    for (var i = 0; i < newestFirst.length; i++) {
      final post = newestFirst[i];
      final older = i + 1 < newestFirst.length ? newestFirst[i + 1] : null;
      if (post.createAt > cutoff &&
          (older == null || older.createAt <= cutoff)) {
        return post.id;
      }
    }
    return null;
  }

  Future<void> _scrollToPost(String postId) async {
    if (!mounted) return;
    _jumpToPost(postId);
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
    final notifier = ref.read(workspaceCoordinatorProvider);
    notifier.clearNewLine();
    notifier.markViewedCurrent();
    _jumpLatest();
  }

  Future<void> _restore() async {
    if (!mounted) return;
    _restoring = true;
    final channelId = ref.read(sessionControllerProvider).selectedChannelId;
    if (channelId == null) {
      _restoring = false;
      return;
    }
    for (var attempt = 0; attempt < 8; attempt++) {
      await Future<void>.delayed(Duration.zero);
      if (!mounted ||
          ref.read(sessionControllerProvider).selectedChannelId != channelId) {
        _restoring = false;
        return;
      }
      if (_listController.isAttached && _orderedIds.isNotEmpty) break;
    }

    final newLineId = _postIdAtNewLine(
      ref.read(timelineControllerProvider).newLineAt,
    );
    if (newLineId != null &&
        _jumpToPost(newLineId, animate: false, alignment: 0.25)) {
      _needsRestore = false;
      _restoreQueued = false;
      _restoring = false;
      return;
    }

    final anchor = await ref
        .read(workspaceCoordinatorProvider)
        .readScrollAnchor(channelId);
    if (!mounted ||
        ref.read(sessionControllerProvider).selectedChannelId != channelId) {
      _restoring = false;
      return;
    }
    if (anchor.pinned || anchor.postId == null) {
      _jumpLatest(animate: false);
    } else {
      _jumpToPost(anchor.postId!, animate: false);
    }
    _needsRestore = false;
    _restoreQueued = false;
    _restoring = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final timeline = ref.watch(timelineControllerProvider);
    final channelId = ref.watch(
      sessionControllerProvider.select((s) => s.selectedChannelId),
    );
    final users = ref.watch(sessionControllerProvider.select((s) => s.users));
    final posts = ref
        .watch(currentTimelineProvider)
        .where((p) => p.isRoot && (!p.isDeleted || p.isTombstone))
        .toList();
    final newestFirst = posts.reversed.toList();
    _orderedIds = [for (final post in newestFirst) post.id];
    final compact = ref.watch(
      chromeControllerProvider.select((s) => s.compact),
    );
    final me = ref.watch(authControllerProvider).session?.user;
    final typing = timeline
        .typingIn(channelId)
        .where((id) => id != me?.id)
        .map((id) => users[id]?.displayName ?? 'Someone')
        .toList();
    if (channelId != _channelId) {
      _flushAnchor(_channelId);
      _channelId = channelId;
      _arrivalCount = 0;
      _arrivalMention = false;
      _needsRestore = true;
      _restoreQueued = false;
      _wasPinned = true;
    }
    if (_needsRestore && posts.isNotEmpty && !_restoreQueued) {
      _restoreQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_restore());
      });
    }

    ref.listen(timelineControllerProvider.select((s) => s.pinEpoch), (
      previous,
      next,
    ) {
      if (previous == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpLatest();
      });
    });

    ref.listen(timelineControllerProvider.select((s) => s.scrollEpoch), (
      previous,
      next,
    ) {
      if (previous == next) return;
      final id = ref.read(timelineControllerProvider).scrollToPostId;
      if (id == null) return;
      final inTimeline = ref
          .read(currentTimelineProvider)
          .any((post) => post.id == id && post.isRoot);
      if (!inTimeline) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_scrollToPost(id));
      });
    });

    ref.listen(currentTimelineProvider, (previous, next) {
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

    if (timeline.loading && posts.isEmpty) {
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
        SuperListView.builder(
          controller: _controller,
          listController: _listController,
          reverse: true,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          itemCount: newestFirst.length + (timeline.loadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (timeline.loadingMore && index == newestFirst.length) {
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
            final cutoff = timeline.newLineAt;
            final showNew =
                cutoff > 0 &&
                post.createAt > cutoff &&
                (older == null || older.createAt <= cutoff);
            return Column(
              children: [
                if (showDate) DateDivider(date: post.createdAt),
                if (showNew) const _NewMessagesDivider(),
                MessageRow(
                  post: post,
                  grouped: !showDate && !showNew && isContinuation(post, older),
                  sameAuthor: !showNew && isSamePoster(post, older),
                  compact: compact,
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

class DateDivider extends StatelessWidget {
  const DateDivider({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = dayLabel(date);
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
  const _NewMessagesDivider();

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

class AttachmentCard extends ConsumerWidget {
  const AttachmentCard({super.key, required this.attachment});

  final MmAttachment attachment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final bar = _parseColor(attachment.color) ?? colors.border;
    final title = attachment.title.isEmpty && attachment.text.isEmpty
        ? attachment.fallback
        : attachment.title;
    final image = attachment.imageUrl.isNotEmpty
        ? attachment.imageUrl
        : attachment.thumbUrl;
    final fields = attachment.fields
        .where((f) => f.title.isNotEmpty || f.value.isNotEmpty)
        .toList();

    Widget markdown(String text, {bool muted = false}) => MmMarkdown(
      data: text,
      onSurface: !muted,
      onLink: (href) =>
          ref.read(workspaceCoordinatorProvider).openPermalink(href),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (attachment.pretext.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: markdown(attachment.pretext),
            ),
          Container(
            constraints: const BoxConstraints(maxWidth: 560),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.hairline),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (attachment.authorName.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            attachment.authorName,
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      if (title.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: _AttachmentTitle(
                            title: title,
                            link: attachment.titleLink,
                          ),
                        ),
                      if (attachment.text.isNotEmpty) markdown(attachment.text),
                      if (fields.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              for (final field in fields)
                                SizedBox(
                                  width: field.short ? 250 : 520,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (field.title.isNotEmpty)
                                        Text(
                                          field.title,
                                          style: TextStyle(
                                            fontFamily: colors.typography.ui,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: colors.text,
                                          ),
                                        ),
                                      if (field.value.isNotEmpty)
                                        markdown(field.value),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      if (image.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: AuthImage(url: image, maxHeight: 260),
                        ),
                      if (attachment.footer.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            attachment.footer,
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 11.5,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: bar),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentTitle extends StatelessWidget {
  const _AttachmentTitle({required this.title, required this.link});

  final String title;
  final String link;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Text(
      title,
      style: TextStyle(
        fontFamily: colors.typography.ui,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: link.isEmpty ? colors.text : colors.accent,
      ),
    );
    if (link.isEmpty) return text;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          final uri = Uri.tryParse(link);
          if (uri != null) launchUrl(uri);
        },
        child: text,
      ),
    );
  }
}

Color? _parseColor(String raw) {
  final value = raw.trim();
  final named = switch (value) {
    'good' => const Color(0xFF3DB887),
    'warning' => const Color(0xFFFFBC1F),
    'danger' => const Color(0xFFD24B4E),
    _ => null,
  };
  if (named != null) return named;
  var hex = value.startsWith('#') ? value.substring(1) : value;
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length != 6) return null;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? null : Color(0xFF000000 | parsed);
}
