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
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.enter &&
          !HardwareKeyboard.instance.isShiftPressed) {
        _send();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    };
  }

  Future<void> _restoreDraft() async {
    final channel = ref.read(workspaceControllerProvider).selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final draft = await ref.read(sessionStoreProvider).readDraft(key);
    if (draft.isNotEmpty && mounted) _controller.text = draft;
  }

  Future<void> _persistDraft() async {
    final channel = ref.read(workspaceControllerProvider).selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final had = ref.read(workspaceControllerProvider).drafts.containsKey(key);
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
    final text = _controller.text;
    if (text.trim().isEmpty &&
        ref
            .read(workspaceControllerProvider)
            .pendingFor(widget.rootId)
            .isEmpty) {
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

    return Padding(
      padding: EdgeInsets.fromLTRB(
        widget.rootId == null ? 20 : 12,
        4,
        widget.rootId == null ? 20 : 12,
        widget.rootId == null ? 12 : 8,
      ),
      child: Column(
        children: [
          if (peer != null && theirTime != null)
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Row(
                children: [
                  Icon(
                    isNightHour(theirTime)
                        ? Icons.nightlight_round
                        : Icons.wb_sunny_outlined,
                    size: 13,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'The time for ${peer.shortName} is ${DateFormat('h:mm a').format(theirTime)}',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12,
                      height: 1.3,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          if (workspace.pendingFor(widget.rootId).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (final file in workspace.pendingFor(widget.rootId))
                      InputChip(
                        label: Text(file.name),
                        onDeleted: () => ref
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
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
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
                    hintStyle: TextStyle(color: colors.textFaint),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 7),
                  child: Row(
                    children: [
                      _tool(colors, 'B', () => _wrap('**')),
                      _tool(colors, '{ }', () => _wrap('`'), mono: true),
                      _tool(colors, '@', () => _wrap('@', ' ')),
                      IconButton(
                        tooltip: 'Attach',
                        onPressed: _attach,
                        icon: Icon(
                          Icons.attach_file,
                          size: 16,
                          color: colors.textMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      const Spacer(),
                      _SendButton(onTap: _send),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.rootId != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Also send to ${_alsoSendLabel(workspace, channel, me)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 11.5,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                  _MiniSwitch(
                    value: workspace.alsoSendToChannel,
                    onChanged: (v) => ref
                        .read(workspaceControllerProvider.notifier)
                        .setAlsoSend(v),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tool(
    ParleyColors colors,
    String label,
    VoidCallback onTap, {
    bool mono = false,
  }) {
    return _ComposerTool(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: mono ? colors.typography.mono : colors.typography.ui,
          fontSize: 14,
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
        width: 28,
        height: 16,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: value ? colors.accent : colors.input,
                borderRadius: BorderRadius.circular(8),
                border: value ? null : Border.all(color: colors.border),
              ),
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(1.5),
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: value ? colors.accentOn : colors.textMuted,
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

class _SendButton extends StatefulWidget {
  const _SendButton({required this.onTap});

  final VoidCallback onTap;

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
          scale: _hover ? 1.06 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset: _hover ? const Offset(0, -1 / 30) : Offset.zero,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.accent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: _hover
                    ? [
                        BoxShadow(
                          color: colors.accent.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : const [],
              ),
              child: ParleyIcon(
                ParleyIconName.send,
                size: 14,
                color: colors.accentOn,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
