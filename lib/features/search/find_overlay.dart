import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/parley_icon.dart';

class FindOverlay extends ConsumerStatefulWidget {
  const FindOverlay({super.key});

  @override
  ConsumerState<FindOverlay> createState() => _FindOverlayState();
}

class _FindOverlayState extends ConsumerState<FindOverlay> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // `autofocus` is ignored while the composer already holds focus, so the
    // overlay has to take it explicitly or keystrokes land in the composer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    _controller.addListener(() {
      ref.read(workspaceCoordinatorProvider).setFindQuery(_controller.text);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<MmPost> _hits(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final posts = ref.read(currentTimelineProvider);
    return [
      for (final post in posts.reversed)
        if (!post.isDeleted &&
            !post.isSystem &&
            post.message.toLowerCase().contains(q))
          post,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final findQuery = ref.watch(
      chromeControllerProvider.select((s) => s.findQuery),
    );
    final users = ref.watch(sessionControllerProvider.select((s) => s.users));
    final hits = _hits(findQuery);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          ref.read(workspaceCoordinatorProvider).setFindOpen(false);
        },
      },
      child: Material(
        color: colors.shadow.withValues(alpha: 0.28),
        child: GestureDetector(
          onTap: () =>
              ref.read(workspaceCoordinatorProvider).setFindOpen(false),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 560,
                  maxHeight: 420,
                ),
                child: Material(
                  color: colors.bgRaised,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _controller,
                          focusNode: _focus,
                          autofocus: true,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 15,
                            color: colors.text,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Find in channel',
                            hintStyle: TextStyle(color: colors.textFaint),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(12),
                              child: ParleyIcon(
                                ParleyIconName.search,
                                size: 16,
                                color: colors.textMuted,
                              ),
                            ),
                            suffixText: 'esc',
                            filled: true,
                            fillColor: colors.input,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            findQuery.trim().isEmpty
                                ? 'Type to filter this channel'
                                : '${hits.length} ${hits.length == 1 ? 'match' : 'matches'}',
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: hits.isEmpty
                              ? Center(
                                  child: Text(
                                    findQuery.trim().isEmpty
                                        ? ''
                                        : 'No matches in this channel.',
                                    style: TextStyle(
                                      fontFamily: colors.typography.ui,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: hits.length,
                                  itemBuilder: (context, index) {
                                    final post = hits[index];
                                    final user = users[post.userId];
                                    return ListTile(
                                      leading: user == null
                                          ? null
                                          : ProfileAvatar(user: user, size: 28),
                                      title: MmMarkdown(
                                        data: post.message,
                                        compact: true,
                                        highlight: findQuery,
                                      ),
                                      onTap: () {
                                        ref
                                            .read(workspaceCoordinatorProvider)
                                            .revealFindHit(post);
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
