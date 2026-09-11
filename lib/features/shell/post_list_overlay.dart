import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/popover.dart';

Future<void> showPostListPopover({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required List<MmPost> posts,
  required String empty,
}) {
  final colors = context.colors;
  return showParleyPopover(
    context: context,
    position: popoverRect(context),
    width: ParleySpacing.downloads,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
            ),
          ),
          Container(height: 1, color: colors.hairline),
          if (posts.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
              child: Text(
                empty,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  color: colors.textMuted,
                ),
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final post in posts.take(20))
                    _PostHit(
                      post: post,
                      onOpen: () => Navigator.of(context).pop(),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _PostHit extends ConsumerStatefulWidget {
  const _PostHit({required this.post, required this.onOpen});

  final MmPost post;
  final VoidCallback onOpen;

  @override
  ConsumerState<_PostHit> createState() => _PostHitState();
}

class _PostHitState extends ConsumerState<_PostHit> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final user = workspace.users[widget.post.userId];
    final preview = widget.post.message.replaceAll('\n', ' ').trim();
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () {
          widget.onOpen();
          ref
              .read(workspaceControllerProvider.notifier)
              .openChannel(widget.post.channelId);
          if (!widget.post.isRoot) {
            ref
                .read(workspaceControllerProvider.notifier)
                .openThread(widget.post.rootId);
          }
        },
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          color: _hover ? colors.wash : Colors.transparent,
          child: Row(
            children: [
              if (user != null)
                InitialsAvatar(
                  user: user,
                  size: 26,
                  radius: 9,
                  hoverLift: false,
                )
              else
                const SizedBox(width: 26, height: 26),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.displayName ?? 'someone',
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: colors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview.isEmpty ? 'Attachment' : preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 11,
                        height: 1.3,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('HH:mm').format(widget.post.createdAt),
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: 11,
                  color: colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
