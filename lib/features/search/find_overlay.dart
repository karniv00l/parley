import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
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
    _controller.addListener(() {
      ref
          .read(workspaceControllerProvider.notifier)
          .setFindQuery(_controller.text);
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
    final posts = ref.read(workspaceControllerProvider).timeline;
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
    final workspace = ref.watch(workspaceControllerProvider);
    final hits = _hits(workspace.findQuery);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          ref.read(workspaceControllerProvider.notifier).setFindOpen(false);
        },
      },
      child: Material(
        color: colors.shadow.withValues(alpha: 0.28),
        child: GestureDetector(
          onTap: () =>
              ref.read(workspaceControllerProvider.notifier).setFindOpen(false),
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
                            workspace.findQuery.trim().isEmpty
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
                                    workspace.findQuery.trim().isEmpty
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
                                    final user = workspace.users[post.userId];
                                    return ListTile(
                                      leading: user == null
                                          ? null
                                          : InitialsAvatar(
                                              user: user,
                                              size: 28,
                                            ),
                                      title: MmMarkdown(
                                        data: post.message,
                                        compact: true,
                                        highlight: workspace.findQuery,
                                      ),
                                      onTap: () {
                                        ref
                                            .read(
                                              workspaceControllerProvider
                                                  .notifier,
                                            )
                                            .setFindOpen(false);
                                        if (!post.isRoot) {
                                          ref
                                              .read(
                                                workspaceControllerProvider
                                                    .notifier,
                                              )
                                              .openThread(post.rootId);
                                        }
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
