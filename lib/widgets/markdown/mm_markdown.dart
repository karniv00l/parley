import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:markdown/markdown.dart' as md;

import '../../core/theme/parley_palette.dart';
import '../auth_image.dart';
import '../emoji.dart';
import '../parley_icon.dart';
import '../../core/links.dart';

const _blockTags = {
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'pre',
  'blockquote',
  'ul',
  'ol',
  'table',
  'hr',
};

class MmMarkdown extends StatefulWidget {
  const MmMarkdown({
    super.key,
    required this.data,
    this.onMention,
    this.onChannel,
    this.onLink,
    this.resolveImageUrl,
    this.highlight,
    this.myUsername,
    this.compact = false,
    this.onSurface = false,
    this.maxLines,
    this.overflow,
    this.selectable = true,
    this.formatting = true,
    this.emoticons = false,
    this.fill = false,
    this.onTap,
  });

  final String data;
  final ValueChanged<String>? onMention;
  final ValueChanged<String>? onChannel;
  final ValueChanged<String>? onLink;
  final String Function(String src)? resolveImageUrl;
  final String? highlight;

  /// Mentions of this username (and @here/@channel/@all) are highlighted.
  final String? myUsername;
  final bool compact;
  final bool onSurface;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;

  /// False renders the raw message text, keeping only links and mentions.
  final bool formatting;

  /// Converts text emoticons like `:)` and `<3` into emoji.
  final bool emoticons;

  /// Stretches the selectable area to the full width, so a drag can start
  /// in the blank space beside short (e.g. link-only) messages.
  final bool fill;

  /// A plain click that isn't on a link and doesn't end a selection. The
  /// selection area otherwise swallows clicks before ancestors see them.
  final VoidCallback? onTap;

  /// The markdown block currently holding a non-empty text selection.
  static State<MmMarkdown>? _selectionOwner;

  static bool get hasSelection => _selectionOwner != null;

  static DateTime? _menuClaimedAt;

  /// Called when a surrounding widget shows its own right-click menu, so the
  /// word-select + Copy toolbar macOS triggers on the same click stays hidden.
  static void claimContextMenu() => _menuClaimedAt = DateTime.now();

  static bool _takeClaim() {
    final at = _menuClaimedAt;
    _menuClaimedAt = null;
    return at != null &&
        DateTime.now().difference(at) < const Duration(milliseconds: 600);
  }

  /// Whether [data] renders as jumbo emoji (an emoji-only message).
  static bool isJumbo(String data, {bool emoticons = false}) =>
      _MmMarkdownState._jumbo(data, emoticons: emoticons) != null;

  @override
  State<MmMarkdown> createState() => _MmMarkdownState();
}

class _MmMarkdownState extends State<MmMarkdown> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    if (MmMarkdown._selectionOwner == this) MmMarkdown._selectionOwner = null;
    super.dispose();
  }

  void _onSelection(SelectedContent? content) {
    final has = content != null && content.plainText.isNotEmpty;
    if (has) {
      MmMarkdown._selectionOwner = this;
    } else if (MmMarkdown._selectionOwner == this) {
      MmMarkdown._selectionOwner = null;
    }
  }

  Widget _selectable(Widget child) {
    if (!widget.selectable) return child;
    return SelectionArea(
      onSelectionChanged: _onSelection,
      // With text selected, offer Copy; otherwise leave right-click to the
      // surrounding message menu.
      contextMenuBuilder: (context, state) {
        if (MmMarkdown._takeClaim()) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (state.mounted) state.clearSelection();
          });
          return const SizedBox.shrink();
        }
        if (MmMarkdown._selectionOwner != this) return const SizedBox.shrink();
        return AdaptiveTextSelectionToolbar.selectableRegion(
          selectableRegionState: state,
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.onTap == null
            ? null
            : () {
                if (!MmMarkdown.hasSelection) widget.onTap!();
              },
        child: widget.fill
            ? SizedBox(width: double.infinity, child: child)
            : child,
      ),
    );
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final colors = context.colors;
    final document = md.Document(
      encodeHtml: false,
      extensionSet: md.ExtensionSet.gitHubFlavored,
    );
    final base = TextStyle(
      fontFamily: ParleyType.ui,
      fontSize: 14,
      height: widget.compact ? 1.5 : 20 / 14,
      color: widget.onSurface ? colors.text : colors.textSecondary,
    );
    if (!widget.formatting) {
      return _selectable(_text(_tokenize(colors, widget.data), base));
    }
    // Emoji-only messages render "jumbo", like Mattermost.
    final jumbo = widget.maxLines == null
        ? _jumbo(widget.data, emoticons: widget.emoticons)
        : null;
    if (jumbo != null) {
      return _selectable(
        Text(
          jumbo,
          // Pin the line to the glyph size; the emoji font's own metrics
          // leave a tall empty band under the row otherwise.
          strutStyle: StrutStyle(
            fontSize: widget.compact ? 24 : 32,
            height: 1,
            leadingDistribution: TextLeadingDistribution.even,
            forceStrutHeight: true,
          ),
          style: TextStyle(fontSize: widget.compact ? 24 : 32),
        ),
      );
    }
    final nodes = document.parse(_prepare(widget.data));
    if (widget.maxLines != null) {
      final spans = <InlineSpan>[];
      for (final node in nodes) {
        if (spans.isNotEmpty) spans.add(const TextSpan(text: ' '));
        spans.addAll(_flat(colors, node));
      }
      return _selectable(_text(spans, base));
    }
    final blocks = _blocks(colors, nodes, base);
    final body = blocks.length == 1
        ? blocks.single
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _gapped(blocks),
          );
    return _selectable(body);
  }

  Text _text(List<InlineSpan> spans, TextStyle style) {
    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.left,
      maxLines: widget.maxLines,
      overflow: widget.overflow ?? TextOverflow.clip,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      // Emoji typed as Unicode fall back to the emoji font, whose tall
      // metrics would stretch their line; hold every line to the text's own
      // line height instead.
      strutStyle: StrutStyle(
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        height: style.height,
        forceStrutHeight: true,
      ),
      style: style,
    );
  }

  List<Widget> _gapped(List<Widget> blocks) {
    return [
      for (var i = 0; i < blocks.length; i++) ...[
        if (i > 0) SizedBox(height: widget.compact ? 4 : 6),
        blocks[i],
      ],
    ];
  }

  List<Widget> _blocks(
    ParleyColors colors,
    List<md.Node> nodes,
    TextStyle base, {
    int depth = 0,
  }) {
    final out = <Widget>[];
    final run = <md.Node>[];
    void flush() {
      if (run.isEmpty) return;
      final spans = _inlines(colors, List.of(run));
      run.clear();
      if (spans.isNotEmpty) out.add(_text(spans, base));
    }

    for (final node in nodes) {
      if (node is md.Element && _blockTags.contains(node.tag)) {
        flush();
        out.add(_block(colors, node, base, depth: depth));
      } else if (!(node is md.Element && node.tag == 'input')) {
        run.add(node);
      }
    }
    flush();
    return out;
  }

  Widget _block(
    ParleyColors colors,
    md.Element node,
    TextStyle base, {
    int depth = 0,
  }) {
    final children = node.children ?? const <md.Node>[];
    switch (node.tag) {
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        // Mattermost's markdown headings: Metropolis for h1–h4, Open Sans
        // for h5–h6, all at 1em in compact mode.
        final (size, metropolis) = switch (node.tag) {
          'h1' => (28.0, true),
          'h2' => (25.0, true),
          'h3' => (22.0, true),
          'h4' => (19.0, true),
          'h5' => (15.0, false),
          _ => (14.0, false),
        };
        return _text(
          _inlines(colors, children),
          base.copyWith(
            fontFamily: metropolis ? ParleyType.display : ParleyType.ui,
            fontSize: widget.compact ? 14 : size,
            height: 1.5,
            fontWeight: metropolis ? FontWeight.w600 : FontWeight.w700,
            color: colors.text,
          ),
        );
      case 'pre':
        md.Element? code;
        for (final child in children) {
          if (child is md.Element && child.tag == 'code') code = child;
        }
        final cls = code?.attributes['class'] ?? '';
        return _CodeFence(
          text: node.textContent,
          language: cls.startsWith('language-')
              ? cls.substring('language-'.length)
              : cls,
          colors: colors,
        );
      case 'blockquote':
        return Container(
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: colors.accent.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _gapped(
              _blocks(
                colors,
                children,
                base.copyWith(color: colors.textMuted),
                depth: depth,
              ),
            ),
          ),
        );
      case 'ul' || 'ol':
        return _list(colors, node, base, depth: depth);
      case 'table':
        return _MarkdownTable(node: node, colors: colors);
      case 'hr':
        return Container(
          height: 1,
          margin: const EdgeInsets.symmetric(vertical: 6),
          color: colors.hairline,
        );
      default:
        return _text(_inlines(colors, children), base);
    }
  }

  Widget _list(
    ParleyColors colors,
    md.Element node,
    TextStyle base, {
    int depth = 0,
  }) {
    final ordered = node.tag == 'ol';
    final start = int.tryParse(node.attributes['start'] ?? '') ?? 1;
    final items = [
      for (final child in node.children ?? const <md.Node>[])
        if (child is md.Element && child.tag == 'li') child,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: ordered ? 24 : 16,
                  child: !ordered && _marker(items[i]) == null
                      ? SizedBox(
                          height: base.fontSize! * base.height!,
                          child: Center(child: _Bullet(depth: depth)),
                        )
                      : Text(
                          _marker(items[i]) ?? '${start + i}.',
                          textAlign: TextAlign.right,
                          style: base.copyWith(color: colors.textMuted),
                        ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _blocks(
                      colors,
                      items[i].children ?? const [],
                      base,
                      depth: depth + 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Task-list checkbox glyph for GFM `- [ ]` / `- [x]` items.
  String? _marker(md.Element item) {
    for (final child in item.children ?? const <md.Node>[]) {
      if (child is md.Element && child.tag == 'input') {
        return child.attributes['checked'] != null ? '☑' : '☐';
      }
    }
    return null;
  }

  List<InlineSpan> _flat(ParleyColors colors, md.Node node) {
    if (node is md.Element && _blockTags.contains(node.tag)) {
      if (node.tag == 'pre') {
        return [
          TextSpan(
            text: node.textContent.trim(),
            style: TextStyle(
              fontFamily: ParleyType.mono,
              fontFamilyFallback: ParleyType.monoFallback,
            ),
          ),
        ];
      }
      final out = <InlineSpan>[];
      for (final child in node.children ?? const <md.Node>[]) {
        final separate =
            child is md.Element &&
            (child.tag == 'li' || _blockTags.contains(child.tag));
        if (out.isNotEmpty && separate) {
          out.add(const TextSpan(text: ' · '));
        }
        out.addAll(_flat(colors, child));
      }
      return out;
    }
    if (node is md.Element && node.tag == 'li') {
      final out = <InlineSpan>[];
      for (final child in node.children ?? const <md.Node>[]) {
        if (out.isNotEmpty &&
            child is md.Element &&
            _blockTags.contains(child.tag)) {
          out.add(const TextSpan(text: ' · '));
        }
        out.addAll(_flat(colors, child));
      }
      return out;
    }
    return _inlines(colors, [node]);
  }

  List<InlineSpan> _inlines(ParleyColors colors, List<md.Node> nodes) {
    final out = <InlineSpan>[];
    for (final node in nodes) {
      if (node is md.Text) {
        out.addAll(_tokenize(colors, node.text));
        continue;
      }
      if (node is! md.Element) continue;
      switch (node.tag) {
        case 'br':
          out.add(const TextSpan(text: '\n'));
        case 'input':
          break;
        case 'code':
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.wash,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  node.textContent,
                  style: TextStyle(
                    fontFamily: ParleyType.mono,
                    fontFamilyFallback: ParleyType.monoFallback,
                    fontSize: 12.6,
                    height: 1,
                    color: colors.text,
                  ),
                ),
              ),
            ),
          );
        case 'img':
          final src = node.attributes['src'] ?? '';
          if (src.isNotEmpty) {
            out.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: AuthImage(url: widget.resolveImageUrl?.call(src) ?? src),
              ),
            );
          }
        case 'a':
          out.add(_link(colors, node));
        default:
          final style = switch (node.tag) {
            'strong' || 'b' => const TextStyle(fontWeight: FontWeight.w700),
            'em' || 'i' => const TextStyle(fontStyle: FontStyle.italic),
            'del' ||
            's' => const TextStyle(decoration: TextDecoration.lineThrough),
            _ => null,
          };
          out.add(
            TextSpan(
              style: style,
              children: _inlines(colors, node.children ?? const []),
            ),
          );
      }
    }
    return out;
  }

  InlineSpan _link(ParleyColors colors, md.Element node) {
    final href = node.attributes['href'] ?? node.textContent;
    final recognizer = TapGestureRecognizer()
      ..onTap = () {
        if (href.contains('/pl/') && widget.onLink != null) {
          widget.onLink!(href);
          return;
        }
        openExternalLink(href);
      };
    _recognizers.add(recognizer);
    return TextSpan(
      text: node.textContent,
      recognizer: recognizer,
      mouseCursor: SystemMouseCursors.click,
      style: TextStyle(color: colors.accent),
    );
  }

  static final _tokens = RegExp(
    r'(https?://[^\s<]+[^\s<.,:;!?)\]])|(?<![\w@/])(@[a-zA-Z0-9._-]+)|(?<![\w~])(~[a-zA-Z0-9_-]+)|(?<![\w#&])(#[a-zA-Z][a-zA-Z0-9_-]{2,})|(:[a-zA-Z0-9_+-]+:)',
  );

  List<InlineSpan> _tokenize(ParleyColors colors, String text) {
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in _tokens.allMatches(text)) {
      if (match.start > start) {
        spans.addAll(_highlight(colors, text.substring(start, match.start)));
      }
      var token = match.group(0)!;
      var end = match.end;
      if (token.startsWith('http')) {
        spans.add(_link(colors, md.Element.text('a', token)));
      } else if (token.startsWith('@')) {
        // "@kon." — trailing punctuation is prose, not part of the username.
        while (token.length > 1 && '._-'.contains(token[token.length - 1])) {
          token = token.substring(0, token.length - 1);
          end--;
        }
        final name = token.substring(1);
        final mine = widget.myUsername;
        final self =
            (mine != null && name.toLowerCase() == mine.toLowerCase()) ||
            name == 'here' ||
            name == 'channel' ||
            name == 'all';
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _MentionChip(
              text: token,
              self: self,
              compact: widget.compact,
              onTap: () => widget.onMention?.call(name),
            ),
          ),
        );
      } else if (token.startsWith('#') || token.startsWith('~')) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _ChannelChip(
              text: token,
              compact: widget.compact,
              onTap: () => widget.onChannel?.call(token.substring(1)),
            ),
          ),
        );
      } else if (token.startsWith(':')) {
        final name = token.substring(1, token.length - 1);
        final glyph = emojiGlyph(name);
        spans.add(glyph == token ? TextSpan(text: token) : _emojiSpan(glyph));
      }
      start = end;
    }
    if (start < text.length) {
      spans.addAll(_highlight(colors, text.substring(start)));
    }
    return spans;
  }

  static final _shortcode = RegExp(r':([a-zA-Z0-9_+-]+):');
  static final _emojiOnly = RegExp(
    r'^(?:\p{Extended_Pictographic}|\p{Emoji_Modifier}|\p{Regional_Indicator}|\u200d|\ufe0f)+$',
    unicode: true,
  );

  /// The message as emoji glyphs when it holds nothing but emoji (shortcodes,
  /// Unicode, or emoticons when enabled); null otherwise.
  static String? _jumbo(String text, {required bool emoticons}) {
    var unknown = false;
    final source = emoticons ? _emojify(text.trim()) : text.trim();
    final expanded = source.replaceAllMapped(_shortcode, (m) {
      final glyph = emojiGlyph(m[1]!);
      if (glyph.startsWith(':')) unknown = true;
      return glyph;
    });
    if (unknown) return null;
    final bare = expanded.replaceAll(RegExp(r'\s+'), '');
    if (bare.isEmpty || !_emojiOnly.hasMatch(bare)) return null;
    return expanded;
  }

  TextSpan _emojiSpan(String glyph) {
    return TextSpan(
      text: glyph,
      // height 1 keeps the emoji font's tall metrics from stretching the
      // line, so lines with emoji sit like plain text.
      style: TextStyle(fontSize: widget.compact ? 17 : 19.5, height: 1),
    );
  }

  List<InlineSpan> _highlight(ParleyColors colors, String text) {
    final q = widget.highlight?.trim();
    if (q == null || q.isEmpty) return _splitEmoji(text);
    final lower = text.toLowerCase();
    final needle = q.toLowerCase();
    final spans = <InlineSpan>[];
    var start = 0;
    while (true) {
      final index = lower.indexOf(needle, start);
      if (index < 0) {
        spans.addAll(_splitEmoji(text.substring(start)));
        break;
      }
      if (index > start) {
        spans.addAll(_splitEmoji(text.substring(start, index)));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + needle.length),
          style: TextStyle(
            backgroundColor: colors.highlight,
            color: colors.text,
          ),
        ),
      );
      start = index + needle.length;
    }
    return spans;
  }

  List<InlineSpan> _splitEmoji(String text) {
    if (text.isEmpty) return const [];
    final spans = <InlineSpan>[];
    final buffer = StringBuffer();
    final runes = text.runes.toList();
    var i = 0;
    void flush() {
      if (buffer.isEmpty) return;
      spans.add(TextSpan(text: buffer.toString()));
      buffer.clear();
    }

    while (i < runes.length) {
      if (_isEmojiRune(runes[i])) {
        flush();
        final start = i;
        i++;
        while (i < runes.length && _isEmojiContinue(runes[i])) {
          i++;
        }
        spans.add(_emojiSpan(String.fromCharCodes(runes.sublist(start, i))));
      } else {
        buffer.writeCharCode(runes[i]);
        i++;
      }
    }
    flush();
    return spans;
  }

  String _prepare(String input) {
    final struck = input.replaceAllMapped(
      RegExp(r'(?<!~)~([^~\n]+)~(?!~)'),
      (m) => '~~${m[1]}~~',
    );
    return widget.emoticons ? _emojify(struck) : struck;
  }

  /// Mattermost's emoticon set, matched only as whole words and never inside
  /// code spans or fences.
  static const _emoticonMap = {
    ':)': '🙂',
    ':-)': '🙂',
    ';)': '😉',
    ';-)': '😉',
    ':o': '😮',
    ':-o': '😮',
    ':O': '😮',
    ':D': '😄',
    ':-D': '😄',
    ':p': '😛',
    ':-p': '😛',
    ':P': '😛',
    ':-P': '😛',
    ':(': '🙁',
    ':-(': '🙁',
    ":'(": '😢',
    ':/': '😕',
    ':-/': '😕',
    ':|': '😐',
    ':-|': '😐',
    ':*': '😗',
    ':-*': '😗',
    'B-)': '😎',
    '>:(': '😠',
    ':s': '😖',
    ':S': '😖',
    '<3': '❤️',
    '</3': '💔',
  };

  static final _emoticonPattern = RegExp(
    '(?<=^|\\s)(${(_emoticonMap.keys.toList()..sort((a, b) => b.length - a.length)).map(RegExp.escape).join('|')})(?=\$|\\s|[.,!?])',
  );

  static String _emojify(String input) {
    final out = StringBuffer();
    var fenced = false;
    for (final line in input.split('\n')) {
      if (out.isNotEmpty) out.write('\n');
      if (line.trimLeft().startsWith('```')) {
        fenced = !fenced;
        out.write(line);
        continue;
      }
      if (fenced) {
        out.write(line);
        continue;
      }
      // Odd segments are inside `code` spans.
      final parts = line.split('`');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) out.write('`');
        out.write(
          i.isOdd
              ? parts[i]
              : parts[i].replaceAllMapped(
                  _emoticonPattern,
                  (m) => _emoticonMap[m[1]]!,
                ),
        );
      }
    }
    return out.toString();
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.depth});

  final int depth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hollow = depth == 1;
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: hollow ? null : colors.textMuted,
        shape: depth >= 2 ? BoxShape.rectangle : BoxShape.circle,
        border: hollow ? Border.all(color: colors.textMuted, width: 1.2) : null,
      ),
    );
  }
}

class _CodeFence extends StatelessWidget {
  const _CodeFence({
    required this.text,
    required this.language,
    required this.colors,
  });

  final String text;
  final String language;
  final ParleyColors colors;

  @override
  Widget build(BuildContext context) {
    final lines = text.replaceAll(RegExp(r'\n$'), '').split('\n');
    final isDiff = language.toLowerCase() == 'diff';
    final label = language.trim().isEmpty ? 'CODE' : language.toUpperCase();
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 560),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: colors.diffBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            color: colors.sidebar,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: ParleyType.ui,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.55,
                      color: colors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _CopyButton(text: text, colors: colors),
              ],
            ),
          ),
          Container(height: 1, color: colors.hairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in lines)
                  Text(
                    line.isEmpty ? ' ' : line,
                    softWrap: true,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      fontFamily: ParleyType.mono,
                      fontFamilyFallback: ParleyType.monoFallback,
                      fontSize: 13,
                      height: 20 / 14,
                      color: isDiff
                          ? _diffTextColor(line, colors)
                          : colors.textIdle,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _diffTextColor(String line, ParleyColors colors) {
    if (line.startsWith('+')) return colors.diffAdd;
    if (line.startsWith('-')) return colors.diffDel;
    return colors.diffContext;
  }
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.text, required this.colors});

  final String text;
  final ParleyColors colors;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _hover = false;
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: widget.text));
          if (mounted) {
            setState(() => _copied = true);
            Future<void>.delayed(const Duration(seconds: 1), () {
              if (mounted) setState(() => _copied = false);
            });
          }
        },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 130),
          opacity: _hover || _copied ? 1 : 0.7,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ParleyIcon(
                ParleyIconName.copy,
                size: 12,
                color: _hover || _copied
                    ? widget.colors.accent
                    : widget.colors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                _copied ? 'Copied' : 'Copy',
                style: TextStyle(
                  fontFamily: ParleyType.ui,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _hover || _copied
                      ? widget.colors.accent
                      : widget.colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkdownTable extends StatelessWidget {
  const _MarkdownTable({required this.node, required this.colors});

  final md.Element node;
  final ParleyColors colors;

  @override
  Widget build(BuildContext context) {
    final rows = <List<String>>[];
    void walk(md.Node item) {
      if (item is! md.Element) return;
      if (item.tag == 'tr') {
        rows.add([
          for (final cell in item.children ?? const [])
            if (cell is md.Element && (cell.tag == 'th' || cell.tag == 'td'))
              cell.textContent.trim(),
        ]);
        return;
      }
      for (final child in item.children ?? const []) {
        walk(child);
      }
    }

    walk(node);
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: Text(
                rows[i].where((cell) => cell.isNotEmpty).join('   ·   '),
                style: TextStyle(
                  fontFamily: ParleyType.ui,
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                  color: i == 0 ? colors.text : colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MentionChip extends StatefulWidget {
  const _MentionChip({
    required this.text,
    this.onTap,
    this.self = false,
    this.compact = false,
  });

  final String text;
  final VoidCallback? onTap;
  final bool self;
  final bool compact;

  @override
  State<_MentionChip> createState() => _MentionChipState();
}

class _MentionChipState extends State<_MentionChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = widget.self ? colors.alert : colors.accent;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: _hover
                ? tint
                : (widget.self
                      ? colors.alert.withValues(alpha: 0.16)
                      : colors.accentMuted),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              fontFamily: ParleyType.ui,
              fontSize: 14,
              height: widget.compact ? 1.5 : 20 / 14,
              fontWeight: FontWeight.w600,
              color: _hover ? colors.accentOn : tint,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChannelChip extends StatefulWidget {
  const _ChannelChip({required this.text, this.onTap, this.compact = false});

  final String text;
  final VoidCallback? onTap;
  final bool compact;

  @override
  State<_ChannelChip> createState() => _ChannelChipState();
}

class _ChannelChipState extends State<_ChannelChip> {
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
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          decoration: BoxDecoration(
            color: _hover ? colors.accentMuted : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              fontFamily: ParleyType.ui,
              fontSize: 14,
              height: widget.compact ? 1.5 : 20 / 14,
              color: colors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

bool _isEmojiRune(int rune) {
  return (rune >= 0x1F300 && rune <= 0x1FAFF) ||
      (rune >= 0x2600 && rune <= 0x27BF) ||
      (rune >= 0x1F1E6 && rune <= 0x1F1FF);
}

bool _isEmojiContinue(int rune) {
  return rune == 0xFE0F ||
      rune == 0x200D ||
      (rune >= 0x1F3FB && rune <= 0x1F3FF) ||
      _isEmojiRune(rune);
}
