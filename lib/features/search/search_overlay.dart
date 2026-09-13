import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';

class SearchOverlay extends ConsumerStatefulWidget {
  const SearchOverlay({super.key});

  @override
  ConsumerState<SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends ConsumerState<SearchOverlay> {
  final _controller = TextEditingController();
  SearchTab _tab = SearchTab.messages;
  List<MmChannel> _channels = const [];
  List<MmUser> _people = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(String query) async {
    final notifier = ref.read(workspaceCoordinatorProvider);
    await notifier.search(query);
    _channels = await notifier.searchChannels(query);
    _people = await notifier.searchPeople(query);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chrome = ref.watch(chromeControllerProvider);
    return Material(
      color: colors.shadow.withValues(alpha: 0.35),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
          child: Material(
            color: colors.bgRaised,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: _run,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 15,
                      color: colors.text,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search messages, files, channels, people',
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
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final modifier in const [
                        'from:',
                        'in:',
                        'before:',
                        'after:',
                        'on:',
                      ])
                        ActionChip(
                          label: Text(modifier),
                          onPressed: () {
                            final next = '${_controller.text}$modifier';
                            _controller.value = TextEditingValue(
                              text: next,
                              selection: TextSelection.collapsed(
                                offset: next.length,
                              ),
                            );
                            _run(next);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final tab in SearchTab.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(tab.name),
                            selected: _tab == tab,
                            onSelected: (_) => setState(() => _tab = tab),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: chrome.searching
                        ? const SearchResultsSkeleton()
                        : ListView(
                            children: [
                              if (_tab == SearchTab.messages)
                                for (final hit in chrome.searchResults.messages)
                                  _hit(colors, hit),
                              if (_tab == SearchTab.files) ...[
                                for (final file in chrome.searchResults.files)
                                  ListTile(
                                    title: Text(file.name),
                                    subtitle: Text(file.prettySize),
                                    onTap: () {
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .setLightbox(file);
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .setSearchOpen(false);
                                    },
                                  ),
                                for (final hit
                                    in chrome.searchResults.filePosts)
                                  _hit(colors, hit),
                              ],
                              if (_tab == SearchTab.channels)
                                for (final channel in _channels)
                                  ListTile(
                                    leading: Text(
                                      '#',
                                      style: TextStyle(color: colors.accent),
                                    ),
                                    title: Text(channel.title),
                                    onTap: () {
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .openChannel(channel.id);
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .setSearchOpen(false);
                                    },
                                  ),
                              if (_tab == SearchTab.people)
                                for (final user in _people)
                                  ListTile(
                                    leading: ProfileAvatar(
                                      user: user,
                                      size: 28,
                                    ),
                                    title: Text(user.displayName),
                                    subtitle: Text('@${user.username}'),
                                    onTap: () {
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .openDirect(user.id);
                                      ref
                                          .read(workspaceCoordinatorProvider)
                                          .setSearchOpen(false);
                                    },
                                  ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _hit(ParleyColors colors, SearchHit hit) {
    final user = ref.watch(
      sessionControllerProvider.select((s) => s.users[hit.post.userId]),
    );
    return ListTile(
      leading: user == null ? null : ProfileAvatar(user: user, size: 28),
      title: MmMarkdown(
        data: hit.post.message,
        compact: true,
        highlight: _controller.text,
      ),
      subtitle: Text(
        hit.channelDisplay.isEmpty ? '' : '#${hit.channelDisplay}',
        style: TextStyle(color: colors.textMuted, fontSize: 11),
      ),
      onTap: () {
        ref.read(workspaceCoordinatorProvider).openChannel(hit.post.channelId);
        if (!hit.post.isRoot) {
          ref.read(workspaceCoordinatorProvider).openThread(hit.post.rootId);
        }
        ref.read(workspaceCoordinatorProvider).setSearchOpen(false);
      },
    );
  }
}
