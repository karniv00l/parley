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

  static final seen = <String>{};

  static final manager = CacheManager(
    Config(
      'parleyImages',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 800,
    ),
  );

  static CachedNetworkImageProvider provider(
    String url, {
    Map<String, String>? headers,
  }) {
    return CachedNetworkImageProvider(
      url,
      headers: headers,
      cacheKey: url,
      cacheManager: manager,
    );
  }

  static bool ready(String url) {
    if (seen.contains(url)) return true;
    return PaintingBinding.instance.imageCache.containsKey(provider(url));
  }

  static void mark(String url) => seen.add(url);

  static void configureMemory() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = 400;
    cache.maximumSizeBytes = 256 << 20;
  }
}

class AuthImage extends ConsumerStatefulWidget {
  const AuthImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 12,
    this.maxHeight = 280,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final double maxHeight;

  @override
  ConsumerState<AuthImage> createState() => _AuthImageState();
}

class _AuthImageState extends ConsumerState<AuthImage> {
  String? _precached;

  CachedNetworkImageProvider? _provider() {
    final session = ref.read(authControllerProvider).session;
    if (session == null || session.demo || widget.url.isEmpty) return null;
    final headers = widget.url.startsWith(session.normalizedUrl)
        ? {'Authorization': 'Bearer ${session.token}'}
        : null;
    return ParleyImageCache.provider(widget.url, headers: headers);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = _provider();
    if (provider == null || _precached == widget.url) return;
    _precached = widget.url;
    precacheImage(provider, context).then((_) {
      ParleyImageCache.mark(widget.url);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final colors = context.colors;
    if (session == null || session.demo || widget.url.isEmpty) {
      return const SizedBox.shrink();
    }
    final headers = widget.url.startsWith(session.normalizedUrl)
        ? {'Authorization': 'Bearer ${session.token}'}
        : null;
    final provider = ParleyImageCache.provider(widget.url, headers: headers);
    final instant = ParleyImageCache.ready(widget.url);
    return Align(
      alignment: Alignment.centerLeft,
      child: SelectionContainer.disabled(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => showAuthImagePreview(
              context,
              url: widget.url,
              headers: headers,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.width ?? 420,
                  maxHeight: widget.height ?? widget.maxHeight,
                ),
                child: Hero(
                  tag: widget.url,
                  child: Image(
                    image: provider,
                    alignment: Alignment.topLeft,
                    fit: widget.fit,
                    gaplessPlayback: true,
                    frameBuilder: (context, child, frame, sync) {
                      if (sync || frame != null) {
                        ParleyImageCache.mark(widget.url);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: child,
                        );
                      }
                      if (instant) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: child,
                        );
                      }
                      return ParleyBone(
                        width: widget.width ?? 220,
                        height: widget.height ?? 140,
                        radius: widget.radius,
                      );
                    },
                    errorBuilder: (_, _, _) => Container(
                      width: widget.width ?? 180,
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
                  child: Image(
                    image: ParleyImageCache.provider(url, headers: headers),
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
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
