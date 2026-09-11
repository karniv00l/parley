import 'package:flutter/material.dart';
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

class _MessageTimelineState extends ConsumerState<MessageTimeline> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (!_controller.hasClients) return;
      final pos = _controller.position;
      if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent - 80) {
        ref.read(workspaceControllerProvider.notifier).loadOlder();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final posts = workspace.timeline
        .where((p) => p.isRoot && !p.isDeleted)
        .toList();
    final newestFirst = posts.reversed.toList();
    final me = ref.watch(authControllerProvider).session?.user.id;
    final typing = workspace
        .typingIn(workspace.selectedChannelId)
        .where((id) => id != me)
        .map((id) => workspace.users[id]?.displayName ?? 'Someone')
        .toList();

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

    return ListView.builder(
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
            if (showNew) const _NewMessagesDivider(),
            MessageRow(
              post: post,
              grouped: !showDate && !showNew && isContinuation(post, older),
              sameAuthor: !showNew && isSamePoster(post, older),
            ),
            if (index == 0 && typing.isNotEmpty) _TypingLine(names: typing),
          ],
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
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
