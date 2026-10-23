import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/auth_image.dart';

/// OpenGraph card under a message, like Mattermost's link preview.
class LinkPreviewCard extends ConsumerStatefulWidget {
  const LinkPreviewCard({super.key, required this.embed});

  final MmEmbed embed;

  @override
  ConsumerState<LinkPreviewCard> createState() => _LinkPreviewCardState();
}

class _LinkPreviewCardState extends ConsumerState<LinkPreviewCard> {
  Future<MmEmbed?>? _fetch;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LinkPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Live posts arrive without OpenGraph data and get it on the next fetch;
    // switch to the embedded data as soon as it shows up.
    if (oldWidget.embed.hasPreview != widget.embed.hasPreview ||
        oldWidget.embed.url != widget.embed.url) {
      _sync();
    }
  }

  void _sync() {
    _fetch = !widget.embed.hasPreview && widget.embed.url.isNotEmpty
        ? ref.read(workspaceCoordinatorProvider).openGraph(widget.embed.url)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final fetch = _fetch;
    if (fetch == null) return _card(context, widget.embed);
    return FutureBuilder<MmEmbed?>(
      future: fetch,
      builder: (context, snapshot) {
        final embed = snapshot.data;
        if (embed == null) return const SizedBox.shrink();
        return _card(context, embed);
      },
    );
  }

  Widget _card(BuildContext context, MmEmbed embed) {
    final colors = context.colors;
    void open() {
      final uri = Uri.tryParse(embed.url);
      if (uri != null) launchUrl(uri);
    }

    final host = Uri.tryParse(embed.url)?.host ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              embed.siteName.isNotEmpty ? embed.siteName : host,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: colors.typography.ui,
                fontSize: 11.5,
                color: colors.textMuted,
              ),
            ),
            if (embed.title.isNotEmpty) ...[
              const SizedBox(height: 4),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: open,
                  child: Text(
                    embed.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                ),
              ),
            ],
            if (embed.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                embed.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 13,
                  height: 1.45,
                  color: colors.textSecondary,
                ),
              ),
            ],
            if (embed.imageUrl.isNotEmpty) ...[
              const SizedBox(height: 10),
              AuthImage(
                url: embed.imageUrl,
                maxHeight: 240,
                radius: 8,
                hideOnError: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
