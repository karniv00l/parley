import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/channel_label.dart';
import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';
import '../../widgets/emoji_picker.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import 'attach.dart';
import 'suggest.dart';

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
  bool _dragging = false;
  String? _suggestKind;
  String _suggestQuery = '';
  final _suggestKey = GlobalKey<SuggestPanelState>();
  final _suggestLink = LayerLink();
  final _suggestPortal = OverlayPortalController(debugLabel: 'suggest');

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _restoreDraft();
    _controller.addListener(_persistDraft);
    _focus.onKeyEvent = _onKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _suggestPortal.show();
      // A fresh composer means a channel switch or a newly opened thread;
      // either way the cursor belongs in it, like Mattermost.
      if (!_overlayOpen) _focus.requestFocus();
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final composer = ref.read(composerControllerProvider);
    final editing = composer.editingPostId;
    final empty = _controller.text.trim().isEmpty;
    final suggest = _suggestKind == null ? null : _suggestKey.currentState;
    if (suggest != null && suggest.hasItems) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.arrowDown ||
          (key == LogicalKeyboardKey.keyN && keys.isControlPressed)) {
        suggest.move(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp ||
          (key == LogicalKeyboardKey.keyP && keys.isControlPressed)) {
        suggest.move(-1);
        return KeyEventResult.handled;
      }
      if ((key == LogicalKeyboardKey.enter && !keys.isShiftPressed) ||
          key == LogicalKeyboardKey.tab) {
        if (suggest.pickSelected()) return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape) {
        setState(() => _suggestKind = null);
        return KeyEventResult.handled;
      }
    }
    // Text fields swallow Escape on macOS, so the composer forwards it.
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      return ref.read(workspaceCoordinatorProvider).dismissTop()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyU && keys.isMetaPressed) {
      unawaited(_attach());
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyV && keys.isMetaPressed) {
      unawaited(_paste());
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyB && keys.isMetaPressed) {
      _wrap('**');
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyI && keys.isMetaPressed) {
      _wrap('_');
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyK &&
        keys.isMetaPressed &&
        keys.isAltPressed) {
      _insertLink();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
        empty &&
        editing == null &&
        !keys.isMetaPressed &&
        !keys.isAltPressed) {
      final notifier = ref.read(workspaceCoordinatorProvider);
      if (keys.isShiftPressed) {
        notifier.startReplyLast();
      } else if (widget.rootId == null || widget.rootId!.isEmpty) {
        notifier.startEditLast();
      } else {
        final me = ref.read(authControllerProvider).session?.user.id;
        final posts = ref.read(threadsControllerProvider).threadPosts;
        for (final post in posts.reversed) {
          if (me == null || post.userId != me) continue;
          if (post.isSystem || post.isFailed || post.isDeleted) continue;
          notifier.startEdit(post.id);
          break;
        }
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter && !keys.isShiftPressed) {
      final mode = ref.read(chromeControllerProvider).prefs.ctrlEnter;
      final modified = keys.isMetaPressed || keys.isControlPressed;
      final needsModifier =
          mode == CtrlEnterMode.all ||
          (mode == CtrlEnterMode.codeBlocks &&
              _controller.text.trimLeft().startsWith('```'));
      if (needsModifier && !modified) return KeyEventResult.ignored;
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool _ownsEdit(MmPost post) {
    if (widget.rootId == null || widget.rootId!.isEmpty) return post.isRoot;
    return post.rootId == widget.rootId;
  }

  MmPost? _postForEdit(String? id) {
    if (id == null) return null;
    for (final item in [
      ...ref.read(currentTimelineProvider),
      ...ref.read(threadsControllerProvider).threadPosts,
    ]) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _applyEdit(String? id) {
    if (id == null) return;
    final post = _postForEdit(id);
    if (post == null || !_ownsEdit(post)) return;
    _controller.removeListener(_persistDraft);
    _controller
      ..text = post.message
      ..selection = TextSelection.collapsed(offset: post.message.length);
    _focus.requestFocus();
    _controller.addListener(_persistDraft);
  }

  Future<void> _restoreDraft() async {
    final editing = _postForEdit(
      ref.read(composerControllerProvider).editingPostId,
    );
    if (editing != null && _ownsEdit(editing)) return;
    final channel = ref.read(sessionControllerProvider).selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final draft = await ref.read(sessionStoreProvider).readDraft(key);
    if (draft.isNotEmpty && mounted) _controller.text = draft;
  }

  Future<void> _persistDraft() async {
    _updateSuggest();
    final composer = ref.read(composerControllerProvider);
    final editing = _postForEdit(composer.editingPostId);
    if (editing != null && _ownsEdit(editing)) return;
    final channel = ref.read(sessionControllerProvider).selectedChannelId;
    if (channel == null) return;
    final key = widget.rootId == null ? channel : '$channel:${widget.rootId}';
    final had = composer.drafts.containsKey(key);
    await ref.read(sessionStoreProvider).saveDraft(key, _controller.text);
    unawaited(
      ref
          .read(workspaceCoordinatorProvider)
          .persistServerDraft(
            channelId: channel,
            message: _controller.text,
            rootId: widget.rootId ?? '',
          ),
    );
    final empty = _controller.text.trim().isEmpty;
    if (had == empty) {
      await ref.read(workspaceCoordinatorProvider).refreshDrafts();
    }
  }

  void _updateSuggest() {
    final text = _controller.text;
    final sel = _controller.selection.baseOffset;
    if (sel < 0 || sel > text.length) {
      if (_suggestKind != null) setState(() => _suggestKind = null);
      return;
    }
    final before = text.substring(0, sel);
    final match = RegExp(r'(^|\s|\()([@~:/])([^\s@~:]*)$').firstMatch(before);
    final kind = match?.group(2);
    final query = match?.group(3) ?? '';
    final valid = switch (kind) {
      null => false,
      // Slash commands only make sense as the first thing in the message.
      '/' => match!.start == 0 && !query.contains('/'),
      // Like Mattermost, wait for two characters so "10:30" or ":)" stay quiet.
      ':' => query.length >= 2,
      _ => true,
    };
    if (!valid) {
      if (_suggestKind != null) setState(() => _suggestKind = null);
      return;
    }
    if (kind == _suggestKind && query == _suggestQuery) return;
    setState(() {
      _suggestKind = kind;
      _suggestQuery = query;
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final composer = ref.read(composerControllerProvider);
    final editing = _postForEdit(composer.editingPostId);
    if (editing != null && _ownsEdit(editing)) {
      final text = _controller.text;
      if (text.trim().isEmpty) return;
      _controller.clear();
      unawaited(ref.read(workspaceCoordinatorProvider).editMessage(text));
      return;
    }
    final text = _controller.text;
    if (text.trim().isEmpty &&
        composer
            .pendingFor(
              ref.read(sessionControllerProvider).selectedChannelId,
              widget.rootId,
            )
            .isEmpty) {
      return;
    }
    if (text.startsWith('/') && !text.contains('\n')) {
      _controller.clear();
      unawaited(
        ref.read(workspaceCoordinatorProvider).executeSlash(text.trim()),
      );
      return;
    }
    _controller.clear();
    if (composer.scheduledAt != null) {
      unawaited(
        ref
            .read(workspaceCoordinatorProvider)
            .scheduleCurrent(
              message: text,
              scheduledAt: composer.scheduledAt!,
              rootId: widget.rootId,
            ),
      );
      return;
    }
    unawaited(
      ref
          .read(workspaceCoordinatorProvider)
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
        offset: sel.start + left.length + inner.length,
      ),
    );
    _focus.requestFocus();
  }

  /// Prefixes every line touched by the selection (or the caret's line).
  void _prefixLines(String prefix, {bool numbered = false}) {
    final text = _controller.text;
    final sel = _controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final lineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
    var lineEnd = text.indexOf('\n', end);
    if (lineEnd < 0) lineEnd = text.length;
    final lines = text.substring(lineStart, lineEnd).split('\n');
    final prefixed = [
      for (var i = 0; i < lines.length; i++)
        '${numbered ? '${i + 1}. ' : prefix}${lines[i]}',
    ].join('\n');
    _controller.value = TextEditingValue(
      text: text.replaceRange(lineStart, lineEnd, prefixed),
      selection: TextSelection.collapsed(offset: lineStart + prefixed.length),
    );
    _focus.requestFocus();
  }

  void _insertLink() {
    final sel = _controller.selection;
    final inner = sel.isValid
        ? _controller.text.substring(sel.start, sel.end)
        : '';
    if (inner.isEmpty) {
      _wrap('[link', '](url)');
    } else {
      _wrap('[', '](url)');
    }
  }

  void _insertEmoji(EmojiChoice emoji) {
    final sel = _controller.selection;
    final insert = emoji.glyph;
    if (!sel.isValid) {
      _controller.text = '${_controller.text}$insert';
    } else {
      _controller.value = TextEditingValue(
        text: _controller.text.replaceRange(sel.start, sel.end, insert),
        selection: TextSelection.collapsed(offset: sel.start + insert.length),
      );
    }
    _focus.requestFocus();
  }

  void _replaceTrigger(String replacement) {
    final text = _controller.text;
    final sel = _controller.selection.baseOffset;
    final before = text.substring(0, sel);
    final match = RegExp(r'([@~:/])([^\s@~:]*)$').firstMatch(before);
    if (match == null) {
      _wrap(replacement);
      return;
    }
    final start = match.start;
    _controller.value = TextEditingValue(
      text: text.replaceRange(start, sel, replacement),
      selection: TextSelection.collapsed(offset: start + replacement.length),
    );
    setState(() => _suggestKind = null);
    _focus.requestFocus();
  }

  Future<void> _attach() async {
    try {
      final files = await pickComposerFiles();
      if (files.isEmpty) return;
      await ref
          .read(workspaceCoordinatorProvider)
          .attachFiles(files, rootId: widget.rootId);
    } catch (error) {
      ref.read(workspaceCoordinatorProvider);
      ref
          .read(chromeControllerProvider.notifier)
          .update((s) => s.copyWith(error: '$error'));
    }
  }

  Future<void> _drop(List<String> paths) async {
    final files = await filesFromDropPaths(paths);
    if (files.isEmpty) return;
    await ref
        .read(workspaceCoordinatorProvider)
        .attachFiles(files, rootId: widget.rootId);
  }

  Future<void> _paste() async {
    final files = await filesFromClipboard();
    if (files.isNotEmpty) {
      await ref
          .read(workspaceCoordinatorProvider)
          .attachFiles(files, rootId: widget.rootId);
      return;
    }
    if (!mounted) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || !mounted) return;
    final sel = _controller.selection;
    if (!sel.isValid) {
      _controller.text = '${_controller.text}$text';
      return;
    }
    _controller.value = TextEditingValue(
      text: _controller.text.replaceRange(sel.start, sel.end, text),
      selection: TextSelection.collapsed(offset: sel.start + text.length),
    );
  }

  Future<void> _pickEmoji(BuildContext anchor) async {
    final custom = [
      for (final emoji in ref.read(chromeControllerProvider).customEmoji)
        EmojiChoice(name: emoji.name, glyph: ':${emoji.name}:'),
    ];
    final choice = await showEmojiPicker(context: anchor, custom: custom);
    if (choice != null) _insertEmoji(choice);
  }

  Future<void> _schedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      initialDate: now.add(const Duration(hours: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;
    final at = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    ref
        .read(workspaceCoordinatorProvider)
        .setScheduledAt(at.millisecondsSinceEpoch);
  }

  bool get _overlayOpen {
    final chrome = ref.read(chromeControllerProvider);
    return chrome.searchOpen || chrome.findOpen || chrome.settingsOpen;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rootId == null) {
      ref.listen<int>(composerControllerProvider.select((s) => s.focusEpoch), (
        previous,
        next,
      ) {
        if (previous != next && mounted) _focus.requestFocus();
      });
    }
    ref.listen<String?>(
      composerControllerProvider.select((s) => s.editingPostId),
      (previous, next) {
        if (next != null && next != previous) _applyEdit(next);
        if (next == null && previous != null) {
          final post = _postForEdit(previous);
          if (post != null && _ownsEdit(post)) {
            _controller.clear();
            unawaited(_restoreDraft());
          }
        }
      },
    );
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final composer = ref.watch(composerControllerProvider);
    final chrome = ref.watch(chromeControllerProvider);
    final channel = session.selectedChannel;
    final me = ref.watch(authControllerProvider).session?.user.id;
    final peer = widget.rootId == null
        ? dmPeer(
            channel,
            session.users,
            me,
            memberIds: channel == null
                ? const []
                : session.channelMembers[channel.id] ?? const [],
          )
        : null;
    final noteToSelf = peer != null && peer.id == me;
    final placeholder =
        widget.placeholder ??
        (noteToSelf
            ? 'Write to yourself'
            : peer != null
            ? 'Write to ${peer.displayName}'
            : channel == null
            ? 'Write a message…'
            : widget.rootId != null
            ? 'Reply…'
            : 'Write to ${channelLabel(channel, session.users, me, memberIds: session.channelMembers[channel.id] ?? const [])}');
    final theirTime = noteToSelf ? null : nowInTimeZone(peer?.timezone.iana);
    final editing = _postForEdit(composer.editingPostId);
    final editingHere = editing != null && _ownsEdit(editing);
    final afterHours =
        theirTime != null && (theirTime.hour >= 22 || theirTime.hour < 6);
    final dnd = peer != null && session.statuses[peer.id] == 'dnd';

    final body = Column(
      children: [
        if (editingHere)
          _EditingBanner(
            onCancel: () => ref.read(workspaceCoordinatorProvider).cancelEdit(),
          ),
        // Like Mattermost, only mention their clock when it matters.
        if (peer != null && theirTime != null && (afterHours || dnd))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                ParleyIcon(
                  ParleyIconName.clock,
                  size: 12,
                  color: colors.textMuted,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${peer.displayName} is ${dnd ? 'on Do Not Disturb' : 'outside working hours'} · it’s ${clockTime(theirTime, clock24: chrome.prefs.clock24)} for them',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12,
                      height: 1,
                      color: colors.alert,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (composer
            .pendingFor(session.selectedChannelId, widget.rootId)
            .isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 10,
                children: [
                  for (final file in composer.pendingFor(
                    session.selectedChannelId,
                    widget.rootId,
                  ))
                    _PendingTile(
                      file: file,
                      onRemove: () => ref
                          .read(workspaceCoordinatorProvider)
                          .removePendingFile(file.id),
                    ),
                ],
              ),
            ),
          ),
        if (composer.scheduledAt != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  'Scheduled for ${DateFormat('MMM d').format(DateTime.fromMillisecondsSinceEpoch(composer.scheduledAt!))} at ${clockTime(DateTime.fromMillisecondsSinceEpoch(composer.scheduledAt!), clock24: chrome.prefs.clock24)}',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => ref
                      .read(workspaceCoordinatorProvider)
                      .setScheduledAt(null),
                  child: Text(
                    'Clear',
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
        // Suggestions float above the composer in an overlay so they never
        // cover the text being typed and stay clickable outside its bounds.
        CompositedTransformTarget(
          link: _suggestLink,
          child: LayoutBuilder(
            builder: (context, constraints) => OverlayPortal(
              controller: _suggestPortal,
              overlayChildBuilder: (context) => Positioned(
                width: constraints.maxWidth,
                child: CompositedTransformFollower(
                  link: _suggestLink,
                  targetAnchor: Alignment.topLeft,
                  followerAnchor: Alignment.bottomLeft,
                  offset: const Offset(0, -6),
                  child: _suggestKind == null
                      ? const SizedBox.shrink()
                      : SuggestPanel(
                          key: _suggestKey,
                          kind: _suggestKind!,
                          query: _suggestQuery,
                          onPick: _replaceTrigger,
                        ),
                ),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: colors.composer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _dragging
                            ? colors.accent
                            : colors.composerBorder,
                      ),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _controller,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: widget.rootId == null ? 8 : 4,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 14,
                            height: 1.5,
                            color: colors.text,
                          ),
                          onChanged: (_) => ref
                              .read(workspaceCoordinatorProvider)
                              .typingInComposer(parentId: widget.rootId ?? ''),
                          decoration: InputDecoration(
                            hintText: placeholder,
                            hintStyle: TextStyle(color: colors.textMuted),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.fromLTRB(
                              14,
                              12,
                              14,
                              4,
                            ),
                          ),
                        ),
                        if (widget.rootId == null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 4, 10, 9),
                            child: Row(
                              children: [
                                _tool(
                                  colors,
                                  'B',
                                  () => _wrap('**'),
                                  tooltip: 'Bold  ⌘B',
                                  weight: FontWeight.w700,
                                ),
                                _tool(
                                  colors,
                                  'I',
                                  () => _wrap('_'),
                                  tooltip: 'Italic  ⌘I',
                                  italic: true,
                                  size: 15,
                                ),
                                _tool(
                                  colors,
                                  'S',
                                  () => _wrap('~~'),
                                  tooltip: 'Strikethrough',
                                  strike: true,
                                ),
                                _iconTool(
                                  ParleyIconName.heading,
                                  () => _prefixLines('### '),
                                  'Heading',
                                ),
                                _iconTool(
                                  ParleyIconName.link,
                                  _insertLink,
                                  'Link  ⌥⌘K',
                                ),
                                _divider(colors),
                                _iconTool(
                                  ParleyIconName.attach,
                                  () => unawaited(_attach()),
                                  'Attach files  ⌘U',
                                ),
                                _tool(
                                  colors,
                                  '</>',
                                  () => _wrap('```\n', '\n```'),
                                  tooltip: 'Code block',
                                  mono: true,
                                  size: 12,
                                ),
                                _iconTool(
                                  ParleyIconName.quote,
                                  () => _prefixLines('> '),
                                  'Quote',
                                ),
                                _iconTool(
                                  ParleyIconName.list,
                                  () => _prefixLines('- '),
                                  'Bulleted list',
                                ),
                                _iconTool(
                                  ParleyIconName.numbered,
                                  () => _prefixLines('1. ', numbered: true),
                                  'Numbered list',
                                ),
                                _divider(colors),
                                _iconTool(
                                  ParleyIconName.at,
                                  () => _wrap('@', ''),
                                  'Mention someone',
                                ),
                                _iconTool(
                                  ParleyIconName.hash,
                                  () => _wrap('~', ''),
                                  'Link a channel',
                                ),
                                Builder(
                                  builder: (anchor) => _iconTool(
                                    ParleyIconName.smile,
                                    () => unawaited(_pickEmoji(anchor)),
                                    'Emoji',
                                  ),
                                ),
                                _iconTool(
                                  ParleyIconName.clock,
                                  _schedule,
                                  'Schedule message',
                                ),
                                HoverIcon(
                                  icon: ParleyIconName.bell,
                                  tooltip: composer.priority == 'urgent'
                                      ? 'Marked urgent — click to clear'
                                      : 'Mark as urgent',
                                  size: 28,
                                  active: composer.priority != null,
                                  onTap: () => ref
                                      .read(workspaceCoordinatorProvider)
                                      .setPriority(
                                        composer.priority == null
                                            ? 'urgent'
                                            : null,
                                        requestedAck: composer.priority == null,
                                      ),
                                ),
                                const Spacer(),
                                _SendButton(onTap: _send, editing: editingHere),
                              ],
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: Row(
                              children: [
                                _iconTool(
                                  ParleyIconName.attach,
                                  () => unawaited(_attach()),
                                  'Attach files  ⌘U',
                                ),
                                Builder(
                                  builder: (anchor) => _iconTool(
                                    ParleyIconName.smile,
                                    () => unawaited(_pickEmoji(anchor)),
                                    'Emoji',
                                  ),
                                ),
                                const Spacer(),
                                _SendButton(
                                  onTap: _send,
                                  compact: true,
                                  editing: editingHere,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_dragging)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Drop files to attach',
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              color: colors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (widget.rootId != null) ...[
          const SizedBox(height: 9),
          Row(
            children: [
              _MiniSwitch(
                value: composer.alsoSendToChannel,
                onChanged: (v) =>
                    ref.read(workspaceCoordinatorProvider).setAlsoSend(v),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Also send to ${_alsoSendLabel(session, channel, me)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => ref
                    .read(workspaceCoordinatorProvider)
                    .setShortcutsOpen(true),
                child: Text(
                  'Formatting help',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11,
                    color: colors.textFaint,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (details) {
        setState(() => _dragging = false);
        unawaited(_drop([for (final file in details.files) file.path]));
      },
      child: Padding(
        padding: widget.rootId == null
            ? const EdgeInsets.fromLTRB(18, 0, 18, 18)
            : const EdgeInsets.fromLTRB(14, 8, 14, 18),
        child: body,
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

  Widget _iconTool(ParleyIconName icon, VoidCallback onTap, String tooltip) {
    return _ComposerTool(
      onTap: onTap,
      tooltip: tooltip,
      child: ParleyIcon(icon, size: 15, color: context.colors.textMuted),
    );
  }

  Widget _tool(
    ParleyColors colors,
    String label,
    VoidCallback onTap, {
    required String tooltip,
    bool mono = false,
    bool italic = false,
    bool strike = false,
    FontWeight weight = FontWeight.w400,
    double size = 14,
  }) {
    return _ComposerTool(
      onTap: onTap,
      tooltip: tooltip,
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

  String _alsoSendLabel(SessionState session, MmChannel? channel, String? me) {
    if (channel == null) return 'channel';
    if (channel.isDirect) {
      return channelLabel(
        channel,
        session.users,
        me,
        memberIds: session.channelMembers[channel.id] ?? const [],
      );
    }
    final name = channel.displayName.trim().isNotEmpty
        ? channel.displayName
        : channel.name;
    return '#$name';
  }
}

class _ComposerTool extends StatefulWidget {
  const _ComposerTool({
    required this.child,
    required this.onTap,
    required this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  State<_ComposerTool> createState() => _ComposerToolState();
}

class _ComposerToolState extends State<_ComposerTool> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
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
      ),
    );
  }
}

class _PendingTile extends ConsumerWidget {
  const _PendingTile({required this.file, required this.onRemove});

  final MmFileInfo file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: colors.wash,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (file.isImage && session != null && !session.demo)
            AuthImage(url: session.fileUrl(file.id), width: 96, height: 96)
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  '${file.name}\n${file.prettySize}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: colors.typography.mono,
                    fontSize: 10,
                    height: 1.3,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 4,
            right: 4,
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
