import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../state/providers.dart';
import 'skeleton.dart';

class ParleyImageCache {
  ParleyImageCache._();

  static final manager = CacheManager(
    Config(
      'parleyImages',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 800,
    ),
  );

  static void configureMemory() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = 400;
    cache.maximumSizeBytes = 256 << 20;
  }
}

class AuthImage extends ConsumerWidget {
  const AuthImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 12,
    this.maxHeight = 280,
    this.hideOnError = false,
    this.onTap,
  });

  /// Overrides the default full-screen preview (e.g. to open the file
  /// lightbox with name and download for post attachments).
  final VoidCallback? onTap;

  /// Collapse instead of showing a broken-image box (e.g. link previews).
  final bool hideOnError;
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final colors = context.colors;
    if (session == null || session.demo || url.isEmpty) {
      return const SizedBox.shrink();
    }
    final headers = url.startsWith(session.normalizedUrl)
        ? {'Authorization': 'Bearer ${session.token}'}
        : null;
    return Align(
      alignment: Alignment.centerLeft,
      child: SelectionContainer.disabled(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap:
                onTap ??
                () => showAuthImagePreview(context, url: url, headers: headers),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: width ?? 420,
                  maxHeight: height ?? maxHeight,
                ),
                child: Hero(
                  tag: url,
                  child: ParleyCachedImage(
                    url: url,
                    headers: headers,
                    fit: fit,
                    pending: const SizedBox.shrink(),
                    placeholder: ParleyBone(
                      width: width ?? 220,
                      height: height ?? 140,
                      radius: radius,
                    ),
                    error: hideOnError
                        ? const SizedBox.shrink()
                        : Container(
                            width: width ?? 180,
                            height: 72,
                            alignment: Alignment.center,
                            color: colors.input,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: colors.textFaint,
                              size: 20,
                            ),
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

class ParleyCachedImage extends StatefulWidget {
  const ParleyCachedImage({
    super.key,
    required this.url,
    required this.placeholder,
    required this.error,
    this.pending,
    this.headers,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topLeft,
  });

  final String url;
  final BoxFit fit;
  final Alignment alignment;
  final Widget placeholder;
  final Widget? pending;
  final Widget error;
  final Map<String, String>? headers;

  @override
  State<ParleyCachedImage> createState() => _ParleyCachedImageState();
}

class _ParleyCachedImageState extends State<ParleyCachedImage> {
  File? _cached;
  var _checked = false;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  @override
  void didUpdateWidget(ParleyCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _cached = null;
      _checked = false;
      _probe();
    }
  }

  Future<void> _probe() async {
    try {
      final info = await ParleyImageCache.manager.getFileFromCache(widget.url);
      if (!mounted) return;
      setState(() {
        _cached = info?.file;
        _checked = true;
      });
    } catch (_) {
      if (mounted) setState(() => _checked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cached != null) {
      return Image.file(
        _cached!,
        fit: widget.fit,
        alignment: widget.alignment,
        gaplessPlayback: true,
      );
    }
    if (!_checked) return widget.pending ?? widget.placeholder;
    return CachedNetworkImage(
      imageUrl: widget.url,
      cacheKey: widget.url,
      cacheManager: ParleyImageCache.manager,
      httpHeaders: widget.headers,
      alignment: widget.alignment,
      fit: widget.fit,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      placeholder: (_, _) => widget.placeholder,
      errorWidget: (_, _, _) => widget.error,
    );
  }
}

Future<void> showAuthImagePreview(
  BuildContext context, {
  required String url,
  Map<String, String>? headers,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (context) => _ImagePreview(url: url, headers: headers),
  );
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.url, this.headers});

  final String url;
  final Map<String, String>? headers;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).pop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(onTap: () => Navigator.of(context).pop()),
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: Center(
                child: Hero(
                  tag: url,
                  child: CachedNetworkImage(
                    imageUrl: url,
                    cacheKey: url,
                    cacheManager: ParleyImageCache.manager,
                    httpHeaders: headers,
                    fit: BoxFit.contain,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    placeholderFadeInDuration: Duration.zero,
                    placeholder: (_, _) => const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
