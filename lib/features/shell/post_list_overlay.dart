import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/popover.dart';

Future<void> showPostListPopover({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required List<MmPost> posts,
  required String empty,
  Future<List<MmPost>>? refresh,
}) {
  final colors = context.colors;
  return showParleyPopover(
    context: context,
    position: popoverRect(context),
    width: ParleySpacing.downloads,
    child: FutureBuilder<List<MmPost>>(
      future: refresh,
      initialData: posts,
      builder: (_, snapshot) => _list(
        context,
        colors,
        title: title,
        empty: empty,
        posts: snapshot.data ?? posts,
        loading: snapshot.connectionState == ConnectionState.waiting,
      ),
    ),
  );
}

Widget _list(
  BuildContext context,
  ParleyColors colors, {
  required String title,
  required String empty,
  required List<MmPost> posts,
  required bool loading,
}) {
  return ConstrainedBox(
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
        if (loading && posts.isEmpty)
          const Padding(
            padding: EdgeInsets.all(18),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (posts.isEmpty)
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
    final user = ref.watch(
      sessionControllerProvider.select((s) => s.users[widget.post.userId]),
    );
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final channel = session.channels
        .where((c) => c.id == widget.post.channelId)
        .firstOrNull;
    final where = channel == null
        ? null
        : channelLabel(
            channel,
            session.users,
            me,
            memberIds: session.channelMembers[channel.id] ?? const [],
          );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () {
          widget.onOpen();
          final workspace = ref.read(workspaceCoordinatorProvider);
          workspace.openPermalink(workspace.permalinkFor(widget.post));
        },
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          color: _hover ? colors.wash : Colors.transparent,
          child: Row(
            children: [
              if (user != null)
                ProfileAvatar(user: user, size: 26, radius: 9)
              else
                const SizedBox(width: 26, height: 26),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: user?.displayName ?? 'someone',
                        children: [
                          if (where != null)
                            TextSpan(
                              text: '  in $where',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                color: colors.textMuted,
                              ),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: colors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (widget.post.message.trim().isEmpty)
                      Text(
                        'Attachment',
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 11.5,
                          color: colors.textMuted,
                        ),
                      )
                    else
                      MmMarkdown(
                        data: widget.post.message,
                        compact: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        selectable: false,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                shortStamp(
                  widget.post.createdAt,
                  clock24: ref.watch(
                    chromeControllerProvider.select((s) => s.prefs.clock24),
                  ),
                ),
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
