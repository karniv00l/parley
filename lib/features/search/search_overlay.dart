import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/dialog.dart';
import '../../widgets/markdown/mm_markdown.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/skeleton.dart';

/// One row of the quick switcher: a conversation to jump to, a person to DM,
/// a channel to join, or "search messages for …".
class _Entry {
  const _Entry.channel(this.channel, this.label, {this.join = false})
    : user = null;
  const _Entry.person(this.user, this.label) : channel = null, join = false;
  const _Entry.search(this.label) : channel = null, user = null, join = false;

  final MmChannel? channel;
  final MmUser? user;
  final String label;
  final bool join;

  bool get isSearch => channel == null && user == null;
}

/// ⌘K: Mattermost-style "Jump to" switcher that falls through to message
/// search on demand.
class SearchOverlay extends ConsumerStatefulWidget {
  const SearchOverlay({super.key});

  @override
  ConsumerState<SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends ConsumerState<SearchOverlay> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  Timer? _debounce;
  int _generation = 0;
  int _selected = 0;
  List<MmUser> _people = const [];
  List<MmChannel> _remote = const [];

  /// Non-null once the user asked for a message search; shows results.
  String? _searched;
  SearchTab _tab = SearchTab.messages;

  @override
  void initState() {
    super.initState();
    // `autofocus` is ignored while the composer already holds focus, so the
    // overlay has to take it explicitly or keystrokes land in the composer.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    _focus.onKeyEvent = _onKey;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _close() => ref.read(workspaceCoordinatorProvider).setSearchOpen(false);

  void _onChanged(String text) {
    setState(() {
      _selected = 0;
      _searched = null;
    });
    _debounce?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      setState(() {
        _people = const [];
        _remote = const [];
      });
      return;
    }
    final generation = ++_generation;
    _debounce = Timer(const Duration(milliseconds: 180), () async {
      final workspace = ref.read(workspaceCoordinatorProvider);
      final people = await workspace.searchPeople(query);
      final channels = await workspace.searchChannels(query);
      if (!mounted || generation != _generation) return;
      final mine = {
        for (final c in ref.read(sessionControllerProvider).channels) c.id,
      };
      setState(() {
        _people = people;
        _remote = [
          for (final channel in channels)
            if (!mine.contains(channel.id) && !channel.isDirect) channel,
        ];
      });
    });
  }

  List<_Entry> _entries() {
    final session = ref.read(sessionControllerProvider);
    final me = ref.read(authControllerProvider).session?.user.id;
    String label(MmChannel channel) => channelLabel(
      channel,
      session.users,
      me,
      memberIds: session.channelMembers[channel.id] ?? const [],
    );
    final query = _controller.text.trim().toLowerCase();
    final visible = session.channels.where(
      (c) => !c.isDeleted && !session.hiddenDmIds.contains(c.id),
    );
    if (query.isEmpty) {
      final recent = [...visible]
        ..sort((a, b) => b.lastPostAt.compareTo(a.lastPostAt));
      return [
        for (final channel in recent.take(12))
          if (channel.id != session.selectedChannelId)
            _Entry.channel(channel, label(channel)),
      ];
    }
    int rank(String text) {
      final lower = text.toLowerCase();
      if (lower.startsWith(query)) return 0;
      if (lower.split(RegExp(r'[\s\-_,]+')).any((w) => w.startsWith(query))) {
        return 1;
      }
      return lower.contains(query) ? 2 : 3;
    }

    final channels =
        [
          for (final channel in visible)
            if (rank(label(channel)) < 3 || rank(channel.name) < 3)
              _Entry.channel(channel, label(channel)),
        ]..sort((a, b) {
          final byRank = rank(a.label).compareTo(rank(b.label));
          if (byRank != 0) return byRank;
          return b.channel!.lastPostAt.compareTo(a.channel!.lastPostAt);
        });
    final dmPeers = {
      for (final entry in channels)
        if (entry.channel!.isDm) ?dmPeer(entry.channel, session.users, me)?.id,
    };
    return [
      ...channels.take(10),
      for (final user in _people.take(6))
        if (!dmPeers.contains(user.id) && user.id != me && !user.deactivated)
          _Entry.person(user, user.displayName),
      for (final channel in _remote.take(4))
        _Entry.channel(channel, channel.title, join: true),
      _Entry.search(_controller.text.trim()),
    ];
  }

  void _activate(_Entry entry) {
    final workspace = ref.read(workspaceCoordinatorProvider);
    if (entry.isSearch) {
      if (entry.label.isEmpty) return;
      setState(() {
        _searched = entry.label;
        _tab = SearchTab.messages;
      });
      unawaited(workspace.search(entry.label));
      return;
    }
    _close();
    if (entry.user != null) {
      unawaited(workspace.openDirect(entry.user!.id));
    } else if (entry.join) {
      unawaited(workspace.joinChannel(entry.channel!));
    } else {
      unawaited(workspace.openChannel(entry.channel!.id));
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    // Text fields swallow Escape on macOS, so the shell never sees it.
    if (key == LogicalKeyboardKey.escape) {
      if (_searched != null) {
        setState(() => _searched = null);
      } else {
        _close();
      }
      return KeyEventResult.handled;
    }
    if (_searched != null) return KeyEventResult.ignored;
    final entries = _entries();
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      if (entries.isEmpty) return KeyEventResult.handled;
      final delta = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      setState(() {
        _selected = (_selected + delta) % entries.length;
        if (_selected < 0) _selected += entries.length;
      });
      _reveal();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter) {
      if (entries.isEmpty) return KeyEventResult.handled;
      final shift = HardwareKeyboard.instance.isShiftPressed;
      // Shift+Enter always searches messages, like Mattermost's search box.
      if (shift && _controller.text.trim().isNotEmpty) {
        _activate(_Entry.search(_controller.text.trim()));
      } else {
        _activate(entries[_selected.clamp(0, entries.length - 1)]);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _reveal() {
    if (!_scroll.hasClients) return;
    const row = 40.0;
    final top = _selected * row;
    final view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + row > _scroll.offset + view) {
      _scroll.jumpTo(top + row - view);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    ref.watch(sessionControllerProvider);
    final entries = _searched == null ? _entries() : const <_Entry>[];
    return Material(
      color: colors.shadow.withValues(alpha: 0.35),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _close,
        child: Align(
          alignment: const Alignment(0, -0.55),
          child: GestureDetector(
            onTap: () {},
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
              child: Material(
                color: colors.bgRaised,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.hairline),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field(colors),
                      Container(height: 1, color: colors.hairline),
                      Flexible(
                        child: _searched == null
                            ? _switcher(colors, entries)
                            : _results(colors),
                      ),
                      _footer(colors),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(ParleyColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
      child: Row(
        children: [
          ParleyIcon(ParleyIconName.search, size: 16, color: colors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: true,
              onChanged: _onChanged,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 15,
                color: colors.text,
              ),
              decoration: InputDecoration(
                hintText: 'Jump to a conversation or search messages',
                hintStyle: TextStyle(color: colors.textFaint),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searched != null)
            TextButton(
              onPressed: () {
                setState(() => _searched = null);
                _focus.requestFocus();
              },
              child: Text(
                'Back',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  color: colors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _switcher(ParleyColors colors, List<_Entry> entries) {
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Text(
          'No conversations yet.',
          style: TextStyle(
            fontFamily: colors.typography.ui,
            color: colors.textMuted,
          ),
        ),
      );
    }
    final selected = _selected.clamp(0, entries.length - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_controller.text.trim().isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
            child: Text(
              'RECENT',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.84,
                color: colors.textMuted,
              ),
            ),
          ),
        Flexible(
          child: ListView.builder(
            controller: _scroll,
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemExtent: 40,
            itemCount: entries.length,
            itemBuilder: (context, index) => _row(
              colors,
              entries[index],
              selected: index == selected,
              onHover: () => setState(() => _selected = index),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(
    ParleyColors colors,
    _Entry entry, {
    required bool selected,
    required VoidCallback onHover,
  }) {
    final session = ref.read(sessionControllerProvider);
    final me = ref.read(authControllerProvider).session?.user.id;
    final peer = entry.channel != null && entry.channel!.isDm
        ? dmPeer(entry.channel, session.users, me)
        : entry.user;
    Widget leading;
    if (entry.isSearch) {
      leading = ParleyIcon(
        ParleyIconName.search,
        size: 15,
        color: colors.textMuted,
      );
    } else if (peer != null) {
      leading = InitialsAvatar(user: peer, size: 22, radius: 11);
    } else {
      leading = ChannelGlyph(channel: entry.channel!, size: 15);
    }
    final unread =
        entry.channel != null &&
        (entry.channel!.unread || entry.channel!.mentionCount > 0);
    final trailing = entry.isSearch
        ? '⇧↵'
        : entry.join
        ? 'Join'
        : entry.user != null
        ? '@${entry.user!.username}'
        : null;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onHover: (_) {
        if (!selected) onHover();
      },
      child: GestureDetector(
        onTap: () => _activate(entry),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? colors.wash : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(width: 22, child: Center(child: leading)),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  entry.isSearch
                      ? TextSpan(
                          children: [
                            const TextSpan(text: 'Search messages for '),
                            TextSpan(
                              text: '“${entry.label}”',
                              style: TextStyle(
                                color: colors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : TextSpan(text: entry.label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13.5,
                    fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                    color: entry.isSearch ? colors.textMuted : colors.text,
                  ),
                ),
              ),
              if (entry.channel != null && entry.channel!.mentionCount > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '${entry.channel!.mentionCount}',
                    style: TextStyle(
                      fontFamily: colors.typography.mono,
                      fontSize: 11,
                      color: colors.alert,
                    ),
                  ),
                ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    trailing,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11.5,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              if (selected && !entry.isSearch)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '↵',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12,
                      color: colors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(ParleyColors colors) {
    final chrome = ref.watch(chromeControllerProvider);
    final clock24 = chrome.prefs.clock24;
    final hits = _tab == SearchTab.messages
        ? chrome.searchResults.messages
        : chrome.searchResults.filePosts;
    final files = _tab == SearchTab.files
        ? chrome.searchResults.files
        : const <MmFileInfo>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: ParleySegmented<SearchTab>(
            value: _tab,
            options: [
              (SearchTab.messages, 'Messages'),
              (SearchTab.files, 'Files'),
            ],
            onChanged: (tab) => setState(() => _tab = tab),
          ),
        ),
        Flexible(
          child: chrome.searching
              ? const SearchResultsSkeleton()
              : hits.isEmpty && files.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'No results for “$_searched”.',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      color: colors.textMuted,
                    ),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    for (final file in files)
                      _ResultTile(
                        leading: ParleyIcon(
                          ParleyIconName.file,
                          size: 16,
                          color: colors.textMuted,
                        ),
                        title: Text(
                          file.name,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 13.5,
                            color: colors.text,
                          ),
                        ),
                        meta: file.prettySize,
                        onTap: () {
                          _close();
                          ref
                              .read(workspaceCoordinatorProvider)
                              .setLightbox(file);
                        },
                      ),
                    for (final hit in hits) _hit(colors, hit, clock24),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _hit(ParleyColors colors, SearchHit hit, bool clock24) {
    final session = ref.watch(sessionControllerProvider);
    final user = session.users[hit.post.userId];
    final channel = session.channels
        .where((c) => c.id == hit.post.channelId)
        .firstOrNull;
    final me = ref.read(authControllerProvider).session?.user.id;
    final where = channel == null
        ? hit.channelDisplay
        : channelLabel(
            channel,
            session.users,
            me,
            memberIds: session.channelMembers[channel.id] ?? const [],
          );
    return _ResultTile(
      leading: user == null
          ? const SizedBox(width: 26)
          : InitialsAvatar(user: user, size: 26, radius: 9),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${user?.displayName ?? 'someone'}  ·  $where',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 3),
          MmMarkdown(
            data: hit.post.message,
            compact: true,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            selectable: false,
            highlight: _searched,
          ),
        ],
      ),
      meta: shortStamp(hit.post.createdAt, clock24: clock24),
      onTap: () {
        _close();
        final workspace = ref.read(workspaceCoordinatorProvider);
        unawaited(workspace.openPermalink(workspace.permalinkFor(hit.post)));
      },
    );
  }

  Widget _footer(ParleyColors colors) {
    final hints = _searched == null
        ? '↑↓ to navigate   ↵ to open   ⇧↵ to search messages   esc to close'
        : 'Click a result to jump to it   esc to close';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.hairline)),
      ),
      child: Text(
        hints,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: 11,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class _ResultTile extends StatefulWidget {
  const _ResultTile({
    required this.leading,
    required this.title,
    required this.onTap,
    this.meta,
  });

  final Widget leading;
  final Widget title;
  final String? meta;
  final VoidCallback onTap;

  @override
  State<_ResultTile> createState() => _ResultTileState();
}

class _ResultTileState extends State<_ResultTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          decoration: BoxDecoration(
            color: _hover ? colors.wash : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              widget.leading,
              const SizedBox(width: 10),
              Expanded(child: widget.title),
              if (widget.meta != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    widget.meta!,
                    style: TextStyle(
                      fontFamily: colors.typography.mono,
                      fontSize: 10.5,
                      color: colors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
