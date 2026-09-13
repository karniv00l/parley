import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/parley_palette.dart';
import '../auth_image.dart';
import '../emoji.dart';
import '../parley_icon.dart';

class MmMarkdown extends StatelessWidget {
  const MmMarkdown({
    super.key,
    required this.data,
    this.onMention,
    this.onChannel,
    this.onLink,
    this.resolveImageUrl,
    this.highlight,
    this.compact = false,
    this.onSurface = false,
    this.maxLines,
    this.overflow,
    this.selectable = true,
  });

  final String data;
  final ValueChanged<String>? onMention;
  final ValueChanged<String>? onChannel;
  final ValueChanged<String>? onLink;
  final String Function(String src)? resolveImageUrl;
  final String? highlight;
  final bool compact;
  final bool onSurface;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prepared = _prepare(data);
    final document = md.Document(
      encodeHtml: false,
      extensionSet: md.ExtensionSet.gitHubFlavored,
    );
    final nodes = document.parse(prepared);
    final rich = Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < nodes.length; i++)
            ..._block(
              context,
              colors,
              nodes[i],
              trailingBreak: maxLines == null && i != nodes.length - 1,
            ),
        ],
      ),
      textAlign: TextAlign.left,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      style: TextStyle(
        fontFamily: colors.typography.ui,
        fontSize: compact ? 12.5 : 14,
        height: compact ? 1.35 : 1.55,
        color: onSurface ? colors.text : colors.textSecondary,
      ),
    );
    if (!selectable) return rich;
    return SelectionArea(child: rich);
  }

  List<InlineSpan> _block(
    BuildContext context,
    ParleyColors colors,
    md.Node node, {
    bool trailingBreak = true,
  }) {
    if (node is md.Element) {
      switch (node.tag) {
        case 'p':
        case 'li':
          return [
            ..._inlines(context, colors, node.children ?? const []),
            if (trailingBreak) const TextSpan(text: '\n'),
          ];
        case 'pre':
        case 'code':
          if (node.tag == 'pre' ||
              (node.attributes['class'] ?? '').contains('language')) {
            md.Element? code;
            for (final child in node.children ?? const <md.Node>[]) {
              if (child is md.Element && child.tag == 'code') {
                code = child;
                break;
              }
            }
            final cls =
                code?.attributes['class'] ?? node.attributes['class'] ?? '';
            final language = cls.startsWith('language-')
                ? cls.substring('language-'.length)
                : cls;
            return [
              WidgetSpan(
                child: _CodeFence(
                  text: node.textContent,
                  language: language,
                  colors: colors,
                ),
              ),
            ];
          }
          return _inlines(context, colors, [node]);
        case 'h1':
        case 'h2':
        case 'h3':
          return [
            TextSpan(
              text: '${node.textContent}\n',
              style: TextStyle(
                fontFamily: colors.typography.display,
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: colors.text,
              ),
            ),
          ];
        case 'blockquote':
          return [
            WidgetSpan(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.only(left: 10),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: colors.accent.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  node.textContent,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13.5,
                    height: 1.55,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ),
          ];
        case 'table':
          return [
            WidgetSpan(
              alignment: PlaceholderAlignment.top,
              child: _MarkdownTable(node: node, colors: colors),
            ),
          ];
        case 'ul':
        case 'ol':
          final children = node.children ?? const [];
          return [
            for (var i = 0; i < children.length; i++)
              ..._block(
                context,
                colors,
                children[i],
                trailingBreak: trailingBreak || i != children.length - 1,
              ),
          ];
        default:
          return _inlines(context, colors, node.children ?? const []);
      }
    }
    if (node is md.Text) {
      return _inlines(context, colors, [node]);
    }
    return const [];
  }

  List<InlineSpan> _inlines(
    BuildContext context,
    ParleyColors colors,
    List<md.Node> nodes,
  ) {
    final out = <InlineSpan>[];
    for (final node in nodes) {
      if (node is md.Text) {
        out.addAll(_tokenize(context, colors, node.text));
      } else if (node is md.Element) {
        final style = switch (node.tag) {
          'strong' || 'b' => const TextStyle(fontWeight: FontWeight.w600),
          'em' || 'i' => const TextStyle(fontStyle: FontStyle.italic),
          'del' ||
          's' => const TextStyle(decoration: TextDecoration.lineThrough),
          _ => null,
        };
        if (node.tag == 'code') {
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.wash,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  node.textContent,
                  style: TextStyle(
                    fontFamily: colors.typography.mono,
                    fontSize: 13,
                    height: 1,
                    color: colors.text,
                  ),
                ),
              ),
            ),
          );
        } else if (node.tag == 'img') {
          final src = node.attributes['src'] ?? '';
          if (src.isNotEmpty) {
            final url = resolveImageUrl?.call(src) ?? src;
            out.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: AuthImage(url: url),
              ),
            );
          }
        } else if (node.tag == 'a') {
          final href = node.attributes['href'] ?? node.textContent;
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _HoverLink(
                text: node.textContent,
                href: href,
                onLink: onLink,
              ),
            ),
          );
        } else {
          out.add(
            TextSpan(
              style: style,
              children: _inlines(context, colors, node.children ?? const []),
            ),
          );
        }
      }
    }
    return out;
  }

  List<InlineSpan> _tokenize(
    BuildContext context,
    ParleyColors colors,
    String text,
  ) {
    final pattern = RegExp(
      r'(@[a-zA-Z0-9._-]+)|(~[a-zA-Z0-9_-]+)|(#[a-zA-Z0-9_-]+)|(:[a-zA-Z0-9_+-]+:)',
    );
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.addAll(_highlight(colors, text.substring(start, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('@')) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _MentionChip(
              text: token,
              onTap: () => onMention?.call(token.substring(1)),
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
              onTap: () => onChannel?.call(token.substring(1)),
            ),
          ),
        );
      } else if (token.startsWith(':')) {
        final name = token.substring(1, token.length - 1);
        spans.add(_emojiSpan(emojiGlyph(name)));
      }
      start = match.end;
    }
    if (start < text.length) {
      spans.addAll(_highlight(colors, text.substring(start)));
    }
    return spans;
  }

  TextSpan _emojiSpan(String glyph) {
    return TextSpan(
      text: glyph,
      style: TextStyle(fontSize: compact ? 17 : 19.5, height: 1.15),
    );
  }

  List<InlineSpan> _highlight(ParleyColors colors, String text) {
    final q = highlight?.trim();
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
    return input.replaceAllMapped(
      RegExp(r'(?<!~)~([^~\n]+)~(?!~)'),
      (m) => '~~${m[1]}~~',
    );
  }
}

class _HoverLink extends StatefulWidget {
  const _HoverLink({required this.text, required this.href, this.onLink});

  final String text;
  final String href;
  final ValueChanged<String>? onLink;

  @override
  State<_HoverLink> createState() => _HoverLinkState();
}

class _HoverLinkState extends State<_HoverLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SelectionContainer.disabled(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () {
            if (widget.href.contains('/pl/')) {
              widget.onLink?.call(widget.href);
              return;
            }
            final uri = Uri.tryParse(widget.href);
            if (uri != null) launchUrl(uri);
          },
          child: Text(
            widget.text,
            style: TextStyle(
              color: _hover
                  ? colors.accent
                  : colors.accent.withValues(alpha: 0.92),
              fontWeight: FontWeight.w400,
              decoration: _hover
                  ? TextDecoration.underline
                  : TextDecoration.none,
              decorationColor: colors.accent,
              decorationThickness: 1.2,
            ),
          ),
        ),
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
      margin: const EdgeInsets.only(top: 9),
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
                      fontFamily: colors.typography.mono,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.63,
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
                      fontFamily: colors.typography.mono,
                      fontSize: 12.5,
                      height: 1.7,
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
                  fontFamily: widget.colors.typography.ui,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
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
      margin: const EdgeInsets.symmetric(vertical: 8),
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
                  fontFamily: colors.typography.ui,
                  fontSize: 13,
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
  const _MentionChip({required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  State<_MentionChip> createState() => _MentionChipState();
}

class _MentionChipState extends State<_MentionChip> {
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
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: _hover ? colors.accent : colors.accentMuted,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 14,
              height: 1.55,
              fontWeight: FontWeight.w500,
              color: _hover ? colors.accentOn : colors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChannelChip extends StatefulWidget {
  const _ChannelChip({required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  State<_ChannelChip> createState() => _ChannelChipState();
}

class _ChannelChipState extends State<_ChannelChip> {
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
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          decoration: BoxDecoration(
            color: _hover ? colors.accentMuted : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.text,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 14,
              height: 1.55,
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
