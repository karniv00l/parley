import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../state/workspace_controller.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';

class Composer extends ConsumerStatefulWidget {
  const Composer({super.key, this.rootId, this.placeholder});

  final String? rootId;
  final String? placeholder;

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _restoreDraft();
    _controller.addListener(_persistDraft);
    _focus.onKeyEvent = (node, event) {
      if (event is! KeyDownEvent) return KeyEventResult.ignored;
      final editing = ref.read(workspaceControllerProvider).editingPostId;
      if (event.logicalKey == LogicalKeyboardKey.escape && editing != null) {
        ref.read(workspaceControllerProvider.notifier).cancelEdit();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
          HardwareKeyboard.instance.isMetaPressed &&
          _controller.text.trim().isEmpty &&
          editing == null) {
        final notifier = ref.read(workspaceControllerProvider.notifier);
        if (widget.rootId == null || widget.rootId!.isEmpty) {
          notifier.startEditLast();
        } else {
          final me = ref.read(authControllerProvider).session?.user.id;
          final posts = ref.read(workspaceControllerProvider).threadPosts;
          for (final post in posts.reversed) {
            if (me == null || post.userId != me) continue;
            if (post.isSystem || post.isFailed || post.isDeleted) continue;
            notifier.startEdit(post.id);
            break;
          }
        }
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.enter &&
          !HardwareKeyboard.instance.isShiftPressed) {
        _send();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    };
  }

  bool _ownsEdit(MmPost post) {
    if (widget.rootId == null || widget.rootId!.isEmpty) {
      return post.isRoot;
    }
    return post.rootId == widget.rootId;
  }

  MmPost? _postForEdit(WorkspaceState workspace, String? id) {
    if (id == null) return null;
    for (final item in [...workspace.timeline, ...workspace.threadPosts]) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _applyEdit(String? id) {
    if (id == null) return;
    final workspace = ref.read(workspaceControllerProvider);
    MmPost? post;
    for (final item in [...workspace.timeline, ...workspace.threadPosts]) {
      if (item.id == id) {
        post = item;
        break;
      }
    }
    if (post == null || !_ownsEdit(post)) return;
    _controller.removeListener(_persistDraft);
    _controller
      ..text = post.message
      ..selection = TextSelection.collapsed(offset: post.message.length);
    _focus.requestFocus();
    _controller.addListener(_persistDraft);
  }

  Future<void> _restoreDraft() async {
    final workspace = ref.read(workspaceControllerProvider);
    final editing = _postForEdit(workspace, workspace.editingPostId);
    if (editing != null && _ownsEdit(editing)) return;
    final channel = workspace.selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final draft = await ref.read(sessionStoreProvider).readDraft(key);
    if (draft.isNotEmpty && mounted) _controller.text = draft;
  }

  Future<void> _persistDraft() async {
    final workspace = ref.read(workspaceControllerProvider);
    final editing = _postForEdit(workspace, workspace.editingPostId);
    if (editing != null && _ownsEdit(editing)) return;
    final channel = workspace.selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final had = workspace.drafts.containsKey(key);
    await ref.read(sessionStoreProvider).saveDraft(key, _controller.text);
    final empty = _controller.text.trim().isEmpty;
    if (had == empty) {
      await ref.read(workspaceControllerProvider.notifier).refreshDrafts();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final workspace = ref.read(workspaceControllerProvider);
    final editing = _postForEdit(workspace, workspace.editingPostId);
    if (editing != null && _ownsEdit(editing)) {
      final text = _controller.text;
      if (text.trim().isEmpty) return;
      _controller.clear();
      unawaited(
        ref.read(workspaceControllerProvider.notifier).editMessage(text),
      );
      return;
    }
    final text = _controller.text;
    if (text.trim().isEmpty && workspace.pendingFor(widget.rootId).isEmpty) {
      return;
    }
    _controller.clear();
    unawaited(
      ref
          .read(workspaceControllerProvider.notifier)
          .sendMessage(text, rootId: widget.rootId),
    );
  }

  void _wrap(String left, [String? right]) {
    final sel = _controller.selection;
    final text = _controller.text;
    final end = right ?? left;
    if (!sel.isValid) {
      _controller.text = '$text$left$end';
      return;
    }
    final inner = text.substring(sel.start, sel.end);
    _controller.value = TextEditingValue(
      text: text.replaceRange(sel.start, sel.end, '$left$inner$end'),
      selection: TextSelection.collapsed(
        offset: sel.start + left.length + inner.length + end.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(
      workspaceControllerProvider.select((s) => s.editingPostId),
      (previous, next) {
        if (next != null && next != previous) _applyEdit(next);
        if (next == null && previous != null) {
          MmPost? post;
          final workspace = ref.read(workspaceControllerProvider);
          for (final item in [
            ...workspace.timeline,
            ...workspace.threadPosts,
          ]) {
            if (item.id == previous) {
              post = item;
              break;
            }
          }
          if (post != null && _ownsEdit(post)) {
            _controller.clear();
            unawaited(_restoreDraft());
          }
        }
      },
    );
    final colors = context.colors;
    final workspace = ref.watch(workspaceControllerProvider);
    final channel = workspace.selectedChannel;
    final me = ref.watch(authControllerProvider).session?.user.id;
    final peer = widget.rootId == null
        ? dmPeer(
            channel,
            workspace.users,
            me,
            memberIds: channel == null
                ? const []
                : workspace.channelMembers[channel.id] ?? const [],
          )
        : null;
    final noteToSelf = peer != null && peer.id == me;
    final placeholder =
        widget.placeholder ??
        (noteToSelf
            ? 'Write to yourself'
            : peer != null
            ? 'Write to ${peer.shortName}'
            : channel == null
            ? 'Write a message…'
            : widget.rootId != null
            ? 'Reply in thread…'
            : 'Message #${channel.name}');
    final theirTime = noteToSelf ? null : nowInTimeZone(peer?.timezone.iana);
    final editing = _postForEdit(workspace, workspace.editingPostId);
    final editingHere = editing != null && _ownsEdit(editing);

    if (widget.rootId != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
        child: Column(
          children: [
            if (editingHere)
              _EditingBanner(
                onCancel: () {
                  ref.read(workspaceControllerProvider.notifier).cancelEdit();
                },
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
              decoration: BoxDecoration(
                color: colors.composer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.composerBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      minLines: 1,
                      maxLines: 4,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 14,
                        height: 1,
                        color: colors.text,
                      ),
                      onChanged: (_) => ref
                          .read(workspaceControllerProvider.notifier)
                          .typingInComposer(parentId: widget.rootId ?? ''),
                      decoration: InputDecoration(
                        hintText: placeholder,
                        hintStyle: TextStyle(
                          color: colors.textMuted,
                          fontSize: 14,
                          height: 1,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _SendButton(
                    onTap: _send,
                    compact: true,
                    editing: editingHere,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                _MiniSwitch(
                  value: workspace.alsoSendToChannel,
                  onChanged: (v) => ref
                      .read(workspaceControllerProvider.notifier)
                      .setAlsoSend(v),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Also send to ${_alsoSendLabel(workspace, channel, me)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11,
                      height: 1,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(
        children: [
          if (editingHere)
            _EditingBanner(
              onCancel: () {
                ref.read(workspaceControllerProvider.notifier).cancelEdit();
              },
            ),
          if (peer != null && theirTime != null)
            Padding(
              padding: const EdgeInsets.only(left: 0, bottom: 6),
              child: Row(
                children: [
                  ParleyIcon(
                    ParleyIconName.clock,
                    size: 12,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    'The time for ${peer.shortName} is ${DateFormat('h:mm a').format(theirTime)}',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12,
                      height: 1,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          if (workspace.pendingFor(widget.rootId).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 10,
                  children: [
                    for (final file in workspace.pendingFor(widget.rootId))
                      _PendingTile(
                        name: file.name,
                        size: file.prettySize,
                        onRemove: () => ref
                            .read(workspaceControllerProvider.notifier)
                            .removePendingFile(file.id),
                      ),
                  ],
                ),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: colors.composer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.composerBorder),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 8,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 14,
                    height: 1.5,
                    color: colors.text,
                  ),
                  onChanged: (_) => ref
                      .read(workspaceControllerProvider.notifier)
                      .typingInComposer(parentId: widget.rootId ?? ''),
                  decoration: InputDecoration(
                    hintText: placeholder,
                    hintStyle: TextStyle(color: colors.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 9),
                  child: Row(
                    children: [
                      _tool(
                        colors,
                        'B',
                        () => _wrap('**'),
                        weight: FontWeight.w700,
                      ),
                      _tool(
                        colors,
                        'I',
                        () => _wrap('_'),
                        italic: true,
                        size: 15,
                      ),
                      _tool(colors, 'S', () => _wrap('~~'), strike: true),
                      _divider(colors),
                      _iconTool(ParleyIconName.attach, _attach),
                      _tool(
                        colors,
                        '</>',
                        () => _wrap('```\n', '\n```'),
                        mono: true,
                        size: 12,
                      ),
                      _iconTool(ParleyIconName.quote, () => _wrap('> ')),
                      _iconTool(ParleyIconName.list, () => _wrap('- ')),
                      _divider(colors),
                      _tool(colors, '@', () => _wrap('@', ' ')),
                      _tool(colors, '#', () {
                        final name = channel?.name;
                        if (name == null || name.isEmpty) {
                          _wrap('#', ' ');
                          return;
                        }
                        _wrap('#$name', ' ');
                      }),
                      _iconTool(ParleyIconName.smile, () => _wrap(':', ':')),
                      const Spacer(),
                      _SendButton(onTap: _send, editing: editingHere),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(ParleyColors colors) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: colors.hairline,
    );
  }

  Widget _iconTool(ParleyIconName icon, VoidCallback onTap) {
    return _ComposerTool(
      onTap: onTap,
      child: ParleyIcon(icon, size: 15, color: context.colors.textMuted),
    );
  }

  Widget _tool(
    ParleyColors colors,
    String label,
    VoidCallback onTap, {
    bool mono = false,
    bool italic = false,
    bool strike = false,
    FontWeight weight = FontWeight.w400,
    double size = 14,
  }) {
    return _ComposerTool(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: mono ? colors.typography.mono : colors.typography.ui,
          fontSize: size,
          fontWeight: weight,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          decoration: strike ? TextDecoration.lineThrough : null,
          color: colors.textMuted,
        ),
      ),
    );
  }

  String _alsoSendLabel(
    WorkspaceState workspace,
    MmChannel? channel,
    String? me,
  ) {
    if (channel == null) return 'channel';
    if (channel.isDirect) {
      return channelLabel(
        channel,
        workspace.users,
        me,
        memberIds: workspace.channelMembers[channel.id] ?? const [],
      );
    }
    final name = channel.displayName.trim().isNotEmpty
        ? channel.displayName
        : channel.name;
    return '#$name';
  }

  Future<void> _attach() async {
    final result = await FilePicker.pickFiles();
    if (result.isEmpty) return;
    final files = [
      for (final file in result)
        if (file.path != null) (path: file.path!, name: file.name),
    ];
    if (files.isEmpty) return;
    await ref
        .read(workspaceControllerProvider.notifier)
        .attachFiles(files, rootId: widget.rootId);
  }
}

class _MiniSwitch extends StatelessWidget {
  const _MiniSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: SizedBox(
        width: 26,
        height: 14,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: value ? colors.accentMuted : colors.wash,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: value ? colors.accent : colors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerTool extends StatefulWidget {
  const _ComposerTool({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_ComposerTool> createState() => _ComposerToolState();
}

class _ComposerToolState extends State<_ComposerTool> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover ? colors.input : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.name,
    required this.size,
    required this.onRemove,
  });

  final String name;
  final String size;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.wash,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.hairline),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              '$name\n$size',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: colors.typography.mono,
                fontSize: 10,
                height: 1.3,
                color: colors.textMuted,
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: colors.text,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: ParleyIcon(
                  ParleyIconName.close,
                  size: 10,
                  color: colors.bg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditingBanner extends StatelessWidget {
  const _EditingBanner({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            'Editing message',
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: colors.accent,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onCancel,
            child: Text(
              'Esc to cancel',
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11.5,
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatefulWidget {
  const _SendButton({
    required this.onTap,
    this.compact = false,
    this.editing = false,
  });

  final VoidCallback onTap;
  final bool compact;
  final bool editing;

  @override
  State<_SendButton> createState() => _SendButtonState();
}

class _SendButtonState extends State<_SendButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: PressScale(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: widget.compact ? 1 : (_hover ? 1.06 : 1),
          duration: ParleyMotion.wash,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: ParleyMotion.wash,
            width: widget.compact ? 26 : 30,
            height: widget.compact ? 26 : 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.compact
                  ? colors.wash
                  : (_hover ? colors.sendHover : colors.accent),
              borderRadius: BorderRadius.circular(widget.compact ? 8 : 9),
            ),
            child: ParleyIcon(
              widget.editing ? ParleyIconName.check : ParleyIconName.send,
              size: widget.compact ? 13 : 15,
              color: widget.compact ? colors.text : colors.accentOn,
            ),
          ),
        ),
      ),
    );
  }
}
