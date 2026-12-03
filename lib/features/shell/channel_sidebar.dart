import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/channel_label.dart';
import '../../core/platform_keys.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../state/workspace/sidebar_layout.dart';
import '../profile/user_profile_popover.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/dialog.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';
import '../channels/channel_menu.dart';
import '../channels/channel_sheets.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/hover.dart';
import '../../widgets/typing_dots.dart';
import '../../widgets/unread_badge.dart';

class ChannelSidebar extends ConsumerStatefulWidget {
  const ChannelSidebar({super.key});

  @override
  ConsumerState<ChannelSidebar> createState() => _ChannelSidebarState();
}

class _ChannelSidebarState extends ConsumerState<ChannelSidebar> {
  final _selectedKey = GlobalKey();
  String? _alignedSig;

  void _alignToSelected(SessionState session) {
    final id = session.selectedChannelId;
    if (id == null || session.channels.isEmpty) return;
    final sig =
        '$id:${session.categories.length}:${session.channels.length}:${session.unread.length}';
    if (sig == _alignedSig) return;
    _alignedSig = sig;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _selectedKey.currentContext;
      if (ctx == null) {
        _alignedSig = null;
        return;
      }
      // Only scroll when the row is off-screen, so clicking a visible row
      // never moves the list under the cursor.
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(
          ctx,
          alignmentPolicy: policy,
          duration: Duration.zero,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final chrome = ref.watch(chromeControllerProvider);
    final rail = chrome.rail;
    final unreadOnly = chrome.unreadOnly;
    final dmLimit = chrome.prefs.dmLimit;
    final threadCount = ref.watch(threadCountProvider);
    final drafts = ref.watch(
      composerControllerProvider.select((s) => s.drafts),
    );
    final draftCount = drafts.length;
    final unread = session.unread;
    final dms = session.dms;
    final channels = session.publicChannels;
    _alignToSelected(session);
    var keyed = false;
    Widget channelRow(MmChannel channel) {
      final selected = channel.id == session.selectedChannelId;
      final key = selected && !keyed ? _selectedKey : null;
      if (selected) keyed = true;
      return _ChannelRow(key: key, channel: channel);
    }

    return Container(
      width: ParleySpacing.sidebar,
      decoration: BoxDecoration(
        color: colors.sidebar,
        border: Border(right: BorderSide(color: colors.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 15, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (ctx) => GestureDetector(
                          onTap: () => _pickTeam(ctx, ref),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  session.team?.displayName ?? 'Parley',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: colors.typography.ui,
                                    fontSize: 16,
                                    height: 1.2,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.24,
                                    color: colors.text,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              ParleyIcon(
                                ParleyIconName.chevronDown,
                                size: 14,
                                color: colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    HoverIcon(
                      icon: ParleyIconName.filter,
                      tooltip: unreadOnly ? 'Show all channels' : 'Unread only',
                      size: 26,
                      active: unreadOnly,
                      onTap: () => ref
                          .read(workspaceCoordinatorProvider)
                          .setUnreadOnly(!unreadOnly),
                    ),
                    const SizedBox(width: 4),
                    Builder(
                      builder: (context) => _WashButton(
                        icon: ParleyIconName.plus,
                        onTap: () => showPlusMenu(context, ref),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _JumpField(
                  onTap: () => ref
                      .read(workspaceCoordinatorProvider)
                      .setSearchOpen(true),
                ),
              ],
            ),
          ),
          Expanded(
            child: session.channels.isEmpty
                ? const SidebarListSkeleton()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(7, 2, 7, 8),
                    children: [
                      _ShortcutRow(
                        icon: ParleyIconName.threads,
                        label: 'Threads',
                        count: threadCount,
                        alert: threadCount > 0,
                        selected: rail == RailSection.threads,
                        onTap: () => ref
                            .read(workspaceCoordinatorProvider)
                            .setRail(RailSection.threads),
                      ),
                      if (draftCount > 0 || chrome.scheduled.isNotEmpty)
                        _ShortcutRow(
                          icon: ParleyIconName.drafts,
                          label: 'Drafts',
                          count: draftCount + chrome.scheduled.length,
                          selected: rail == RailSection.drafts,
                          onTap: () => ref
                              .read(workspaceCoordinatorProvider)
                              .setRail(
                                rail == RailSection.drafts
                                    ? RailSection.channels
                                    : RailSection.drafts,
                              ),
                        ),
                      if (rail == RailSection.drafts &&
                          (draftCount > 0 || chrome.scheduled.isNotEmpty)) ...[
                        _label(colors, 'Drafts'),
                        for (final entry in drafts.entries)
                          _DraftRow(draftKey: entry.key, text: entry.value),
                        if (chrome.scheduled.isNotEmpty) ...[
                          _label(colors, 'Scheduled'),
                          for (final post in chrome.scheduled)
                            _DraftRow(draftKey: post.id, text: post.message),
                        ],
                      ] else if (unreadOnly) ...[
                        if (unread.isNotEmpty) ...[
                          _label(colors, 'Unread'),
                          for (final channel in unread) channelRow(channel),
                        ] else
                          _label(colors, 'No unreads'),
                      ] else ...[
                        if (chrome.prefs.groupUnreads && unread.isNotEmpty) ...[
                          _label(colors, 'Unread'),
                          for (final channel in unread) channelRow(channel),
                        ],
                        if (session.categories.isNotEmpty)
                          ..._categoryRows(
                            colors,
                            session,
                            chrome.prefs.groupUnreads ? unread : const [],
                            channelRow,
                          )
                        else ...[
                          _label(
                            colors,
                            'Channels',
                            trailing: '${channels.length}',
                          ),
                          for (final channel in channels.where(
                            (c) =>
                                !chrome.prefs.groupUnreads ||
                                !unread.contains(c),
                          ))
                            channelRow(channel),
                          if (dms.isNotEmpty) ...[
                            _label(colors, 'Direct'),
                            for (final channel in limitedDms(
                              dms,
                              dmLimit,
                              session,
                            ))
                              channelRow(channel),
                          ],
                        ],
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _categoryRows(
    ParleyColors colors,
    SessionState session,
    List<MmChannel> grouped,
    Widget Function(MmChannel channel) channelRow,
  ) {
    final sections = sidebarSections(
      session,
      me: ref.read(authControllerProvider).session?.user.id,
      dmLimit: ref.watch(
        chromeControllerProvider.select((s) => s.prefs.dmLimit),
      ),
      grouped: {for (final channel in grouped) channel.id},
    );
    return [
      for (final section in sections) ...[
        _CategoryDrop(
          category: section.category,
          child: _CategoryHeader(
            category: section.category,
            count: section.count,
            collapsed: section.category.collapsed,
          ),
        ),
        for (final channel in section.channels)
          _DraggableChannel(
            channel: channel,
            category: section.category,
            child: channelRow(channel),
          ),
      ],
    ];
  }

  Widget _label(ParleyColors colors, String text, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 6),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.84,
              height: 1,
              color: colors.textMuted,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            Text(
              trailing,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11,
                height: 1,
                color: colors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A sidebar row that can be dragged to reorder or move between categories;
/// dropping another row on it inserts that one just above.
class _DraggableChannel extends ConsumerWidget {
  const _DraggableChannel({
    required this.channel,
    required this.category,
    required this.child,
  });

  final MmChannel channel;
  final MmChannelCategory category;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return DragTarget<MmChannel>(
      onWillAcceptWithDetails: (details) =>
          details.data.id != channel.id &&
          categoryAccepts(category, details.data),
      onAcceptWithDetails: (details) => ref
          .read(workspaceCoordinatorProvider)
          .dropChannel(details.data.id, category.id, beforeId: channel.id),
      builder: (context, candidates, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          Draggable<MmChannel>(
            data: channel,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: _DragFeedback(channel: channel),
            childWhenDragging: Opacity(opacity: 0.35, child: child),
            child: child,
          ),
          if (candidates.isNotEmpty)
            Positioned(
              left: 8,
              right: 8,
              top: -1,
              height: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dropping on a category header moves the channel to the top of it.
class _CategoryDrop extends ConsumerWidget {
  const _CategoryDrop({required this.category, required this.child});

  final MmChannelCategory category;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return DragTarget<MmChannel>(
      onWillAcceptWithDetails: (details) =>
          categoryAccepts(category, details.data),
      onAcceptWithDetails: (details) => ref
          .read(workspaceCoordinatorProvider)
          .dropChannel(details.data.id, category.id),
      builder: (context, candidates, _) => AnimatedContainer(
        duration: ParleyMotion.wash,
        decoration: BoxDecoration(
          color: candidates.isNotEmpty
              ? colors.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      ),
    );
  }
}

class _DragFeedback extends ConsumerWidget {
  const _DragFeedback({required this.channel});

  final MmChannel channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.read(sessionControllerProvider);
    final me = ref.read(authControllerProvider).session?.user.id;
    final label = channelLabel(
      channel,
      session.users,
      me,
      memberIds: session.channelMembers[channel.id] ?? const [],
    );
    return Transform.translate(
      offset: const Offset(-24, -15),
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: ParleySpacing.sidebar - 30,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: colors.bgRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.hairline),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              ParleyIcon(
                channel.isDirect
                    ? ParleyIconName.members
                    : channel.isPrivate
                    ? ParleyIconName.lock
                    : ParleyIconName.globe,
                size: 14,
                color: colors.textMuted,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13.5,
                    color: colors.text,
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

class _CategoryHeader extends ConsumerStatefulWidget {
  const _CategoryHeader({
    required this.category,
    required this.count,
    required this.collapsed,
  });

  final MmChannelCategory category;
  final int count;
  final bool collapsed;

  @override
  ConsumerState<_CategoryHeader> createState() => _CategoryHeaderState();
}

class _CategoryHeaderState extends ConsumerState<_CategoryHeader> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = widget.category;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref
            .read(workspaceCoordinatorProvider)
            .toggleCategoryCollapsed(category.id),
        onSecondaryTap: () => _categoryMenu(context, ref, category),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 4, 4),
          child: Row(
            children: [
              AnimatedRotation(
                turns: widget.collapsed ? -0.25 : 0,
                duration: ParleyMotion.wash,
                child: ParleyIcon(
                  ParleyIconName.chevronDown,
                  size: 11,
                  color: _hover ? colors.text : colors.textMuted,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  category.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.84,
                    color: _hover ? colors.text : colors.textMuted,
                  ),
                ),
              ),
              if (category.muted)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ParleyIcon(
                    ParleyIconName.mute,
                    size: 11,
                    color: colors.textMuted,
                  ),
                ),
              Text(
                '${widget.count}',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 11,
                  color: colors.textMuted,
                ),
              ),
              HoverIcon(
                icon: ParleyIconName.more,
                tooltip: 'Category options',
                size: 22,
                onTap: () => _categoryMenu(context, ref, category),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _categoryMenu(
  BuildContext context,
  WidgetRef ref,
  MmChannelCategory category,
) {
  return showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.mute,
          label: category.muted ? 'Unmute category' : 'Mute category',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .toggleCategoryMuted(category.id);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.check,
          label: 'Mark category as read',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .markCategoryRead(category.id);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: category.sorting == 'recent'
              ? ParleyIconName.check
              : ParleyIconName.clock,
          label: 'Sort by recent activity',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .sortCategory(category.id, 'recent');
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: category.sorting == 'alpha'
              ? ParleyIconName.check
              : ParleyIconName.hash,
          label: 'Sort alphabetically',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .sortCategory(category.id, 'alpha');
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: category.sorting == 'manual'
              ? ParleyIconName.check
              : ParleyIconName.list,
          label: 'Sort manually',
          onTap: () {
            Navigator.pop(context);
            ref
                .read(workspaceCoordinatorProvider)
                .sortCategory(category.id, 'manual');
          },
        ),
      ),
      if (category.type == 'custom')
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.edit,
            label: 'Rename category',
            onTap: () {
              Navigator.pop(context);
              _renameCategory(context, ref, category);
            },
          ),
        ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.plus,
          label: 'Create new category',
          onTap: () {
            Navigator.pop(context);
            _createCategory(context, ref);
          },
        ),
      ),
      if (category.type == 'custom')
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.trash,
            label: 'Delete category',
            danger: true,
            onTap: () {
              Navigator.pop(context);
              ref
                  .read(workspaceCoordinatorProvider)
                  .deleteSidebarCategory(category.id);
            },
          ),
        ),
    ],
  );
}

Future<void> _renameCategory(
  BuildContext context,
  WidgetRef ref,
  MmChannelCategory category,
) async {
  final name = TextEditingController(text: category.displayName);
  void save() {
    if (name.text.trim().isEmpty) return;
    Navigator.pop(context);
    ref
        .read(workspaceCoordinatorProvider)
        .renameCategory(category.id, name.text.trim());
  }

  await showParleyDialog<void>(
    context: context,
    title: 'Rename category',
    child: ParleyField(
      controller: name,
      label: 'Name',
      autofocus: true,
      onSubmitted: (_) => save(),
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(label: 'Save', onTap: save),
    ],
  );
  name.dispose();
}

Future<void> _createCategory(BuildContext context, WidgetRef ref) async {
  final name = TextEditingController();
  void create() {
    if (name.text.trim().isEmpty) return;
    Navigator.pop(context);
    ref.read(workspaceCoordinatorProvider).createCategory(name.text.trim());
  }

  await showParleyDialog<void>(
    context: context,
    title: 'Create new category',
    subtitle: 'Drag channels into this category to organize your sidebar.',
    child: ParleyField(
      controller: name,
      label: 'Name',
      hint: 'Clients',
      autofocus: true,
      onSubmitted: (_) => create(),
    ),
    actions: [
      ParleyGhostButton(label: 'Cancel', onTap: () => Navigator.pop(context)),
      ParleyAccentButton(label: 'Create', onTap: create),
    ],
  );
  name.dispose();
}

class _WashButton extends StatefulWidget {
  const _WashButton({required this.icon, required this.onTap});

  final ParleyIconName icon;
  final VoidCallback onTap;

  @override
  State<_WashButton> createState() => _WashButtonState();
}

class _WashButtonState extends State<_WashButton> {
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
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover ? colors.washHover : colors.wash,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ParleyIcon(widget.icon, size: 15, color: colors.text),
        ),
      ),
    );
  }
}

class _JumpField extends StatefulWidget {
  const _JumpField({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_JumpField> createState() => _JumpFieldState();
}

class _JumpFieldState extends State<_JumpField> {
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
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: _hover ? colors.washHover : colors.wash,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              ParleyIcon(
                ParleyIconName.search,
                size: 13,
                color: colors.textMuted,
              ),
              const SizedBox(width: 8),
              Text(
                'Jump to…',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 12.5,
                  height: 1,
                  color: colors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                shortcutLabel('⌘K'),
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  height: 1,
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

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count = 0,
    this.selected = false,
    this.alert = false,
  });

  final ParleyIconName icon;
  final String label;
  final VoidCallback onTap;
  final int count;
  final bool selected;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _HoverTile(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          ParleyIcon(icon, size: 15, color: colors.textMuted),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                height: 1,
                fontWeight: FontWeight.w400,
                color: colors.textIdle,
              ),
            ),
          ),
          if (count > 0) UnreadBadge(count: count, alert: alert, muted: !alert),
        ],
      ),
    );
  }
}

class _HoverTile extends StatefulWidget {
  const _HoverTile({
    required this.child,
    required this.onTap,
    this.selected = false,
    this.focused = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool selected;
  final bool focused;

  @override
  State<_HoverTile> createState() => _HoverTileState();
}

class _HoverTileState extends State<_HoverTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0.5),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: widget.selected
                  ? colors.rowActive
                  : widget.focused
                  ? colors.washHover
                  : _hover
                  ? colors.text.withValues(
                      alpha: colors.id.isDark ? 0.06 : 0.05,
                    )
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _DraftRow extends ConsumerWidget {
  const _DraftRow({required this.draftKey, required this.text});

  final String draftKey;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final channels = ref.watch(
      sessionControllerProvider.select((s) => s.channels),
    );
    final parts = draftKey.split(':');
    final channelId = parts.first;
    final rootId = parts.length > 1 ? parts[1] : null;
    MmChannel? channel;
    for (final item in channels) {
      if (item.id == channelId) {
        channel = item;
        break;
      }
    }
    final preview = text.replaceAll('\n', ' ').trim();
    return _HoverTile(
      onTap: () {
        final notifier = ref.read(workspaceCoordinatorProvider);
        if (rootId != null) {
          notifier.openChannelThread(channelId, rootId);
        } else {
          notifier.openChannel(channelId);
        }
      },
      child: Row(
        children: [
          if (channel != null)
            ChannelGlyph(channel: channel)
          else
            ParleyIcon(
              ParleyIconName.drafts,
              size: 15,
              color: colors.textMuted,
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              preview.isEmpty ? 'Draft' : preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 13.5,
                color: colors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelRow extends ConsumerStatefulWidget {
  const _ChannelRow({super.key, required this.channel});

  final MmChannel channel;

  @override
  ConsumerState<_ChannelRow> createState() => _ChannelRowState();
}

class _ChannelRowState extends ConsumerState<_ChannelRow> {
  bool _hover = false;

  void _menu(Offset? at) {
    RelativeRect? position;
    if (at != null) {
      final overlay =
          Overlay.of(context).context.findRenderObject() as RenderBox?;
      if (overlay != null) {
        final local = overlay.globalToLocal(at);
        position = RelativeRect.fromLTRB(
          local.dx,
          local.dy - 4,
          overlay.size.width - local.dx,
          overlay.size.height - local.dy,
        );
      }
    }
    showChannelMenu(
      context,
      ref,
      widget.channel,
      position: position,
      fromSidebar: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final channel = widget.channel;
    final colors = context.colors;
    final sess = ref.watch(sessionControllerProvider);
    final selected = sess.selectedChannelId == channel.id;
    final focused = sess.focusedChannelId == channel.id && !selected;
    final session = ref.watch(authControllerProvider).session;
    final me = session?.user.id;
    final members = sess.channelMembers[channel.id] ?? const <String>[];
    final user = dmPeer(channel, sess.users, me, memberIds: members);
    final mention = channel.mentionCount > 0;
    final unread = (channel.unread || channel.msgCount > 0) && !channel.muted;
    final typing = ref
        .watch(timelineControllerProvider.select((s) => s.typingIn(channel.id)))
        .where((id) => id != me)
        .isNotEmpty;
    final label = channelLabel(channel, sess.users, me, memberIds: members);
    final dimmed = channel.muted && !selected && !mention;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onSecondaryTapUp: (details) => _menu(details.globalPosition),
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: _HoverTile(
            selected: selected,
            focused: focused,
            onTap: () =>
                ref.read(workspaceCoordinatorProvider).openChannel(channel.id),
            child: Row(
              children: [
                if (channel.isDm && user != null)
                  ProfileAvatar(
                    user: user,
                    size: 20,
                    radius: 10,
                    status: user.isBot
                        ? null
                        : sess.statuses[user.id] ?? 'offline',
                    presenceBorder: colors.sidebar,
                    imageUrl: session == null || session.demo
                        ? null
                        : session.avatarUrl(
                            user.id,
                            lastPictureUpdate: user.lastPictureUpdate,
                          ),
                  )
                else
                  ChannelGlyph(
                    channel: channel,
                    groupSize: members.where((id) => id != me).length,
                    color: mention
                        ? colors.alert
                        : (selected ? colors.accent : colors.textMuted),
                  ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 13.5,
                      height: 1,
                      fontWeight: (unread || mention)
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: (unread || mention || selected)
                          ? colors.text
                          : colors.textIdle,
                    ),
                  ),
                ),
                if (typing)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: TypingDots(size: 5),
                  ),
                if (_hover)
                  SizedBox(
                    width: 20,
                    height: 14,
                    child: OverflowBox(
                      maxWidth: 22,
                      maxHeight: 22,
                      child: HoverIcon(
                        icon: ParleyIconName.more,
                        tooltip: 'Channel options',
                        size: 22,
                        onTap: () => _menu(null),
                      ),
                    ),
                  )
                else ...[
                  if (channel.muted)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ParleyIcon(
                        ParleyIconName.mute,
                        size: 13,
                        color: colors.textMuted,
                      ),
                    ),
                  if (mention)
                    UnreadBadge(count: channel.mentionCount, alert: true),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _pickTeam(BuildContext context, WidgetRef ref) async {
  final session = ref.read(sessionControllerProvider);
  await showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      for (final team in session.teams)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.workspace,
            label: team.displayName,
            subtitle: team.id == session.team?.id ? 'Current team' : null,
            onTap: () {
              Navigator.of(context).pop();
              ref.read(workspaceCoordinatorProvider).selectTeam(team);
            },
          ),
        ),
      if (session.teams.length > 1) const ParleyMenuDivider(),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.invite,
          label: 'Invite people',
          subtitle: 'Add or invite people to the team',
          onTap: () {
            Navigator.of(context).pop();
            showInvitePeople(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.settings,
          label: 'Team settings',
          onTap: () {
            Navigator.of(context).pop();
            showTeamSettings(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.members,
          label: 'Manage members',
          onTap: () {
            Navigator.of(context).pop();
            showTeamMembers(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.plus,
          label: 'Join a team',
          onTap: () {
            Navigator.of(context).pop();
            showJoinTeam(context, ref);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.leave,
          label: 'Leave team',
          danger: true,
          onTap: () {
            Navigator.of(context).pop();
            ref.read(workspaceCoordinatorProvider).leaveTeam();
          },
        ),
      ),
    ],
  );
}
