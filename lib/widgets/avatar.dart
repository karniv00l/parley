import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../models/models.dart';
import '../state/providers.dart';
import 'auth_image.dart';
import 'channel_glyph.dart';
import 'hover.dart';

class InitialsAvatar extends ConsumerStatefulWidget {
  const InitialsAvatar({
    super.key,
    required this.user,
    this.size = 36,
    this.radius,
    this.imageUrl,
    this.online,
    this.status,
    this.presenceBorder,
    this.hoverLift = true,
  });

  final MmUser user;
  final double size;
  final double? radius;
  final String? imageUrl;
  final bool? online;
  final String? status;
  final Color? presenceBorder;
  final bool hoverLift;

  @override
  ConsumerState<InitialsAvatar> createState() => _InitialsAvatarState();
}

class _InitialsAvatarState extends ConsumerState<InitialsAvatar> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    final hue = widget.user.colorSeed.hue.toDouble();
    final fill = HSLColor.fromAHSL(
      1,
      hue,
      colors.id.isDark ? 0.28 : 0.32,
      colors.id.isDark ? 0.42 : 0.55,
    ).toColor();
    final r = widget.radius ?? (widget.size > 28 ? 11 : widget.size * 0.32);
    final initialsSize = widget.size >= 32
        ? 13.0
        : widget.size >= 24
        ? 9.0
        : 7.0;
    Widget face = Container(
      width: widget.size,
      height: widget.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(r),
      ),
      child: Text(
        widget.user.initials,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: initialsSize,
          fontWeight: FontWeight.w500,
          height: 1,
          color: Colors.white,
        ),
      ),
    );
    final resolvedUrl =
        widget.imageUrl ??
        (session == null || session.demo
            ? null
            : session.avatarUrl(
                widget.user.id,
                lastPictureUpdate: widget.user.lastPictureUpdate,
              ));
    if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
      face = ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: CachedNetworkImage(
          imageUrl: resolvedUrl,
          cacheKey: resolvedUrl,
          cacheManager: ParleyImageCache.manager,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          httpHeaders: session != null && !session.demo
              ? {'Authorization': 'Bearer ${session.token}'}
              : null,
          errorWidget: (_, _, _) => face,
        ),
      );
    }
    final presence =
        widget.status ??
        (widget.online == null
            ? null
            : (widget.online! ? 'online' : 'offline'));
    final body = presence == null
        ? face
        : SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                face,
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: PresenceDot(
                    status: presence,
                    size: 9,
                    border: widget.presenceBorder ?? colors.sidebar,
                  ),
                ),
              ],
            ),
          );
    if (!widget.hoverLift) return body;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedScale(
          scale: _hover ? 1.09 : 1,
          duration: ParleyMotion.avatar,
          curve: ParleyMotion.avatarCurve,
          child: AnimatedRotation(
            turns: _hover ? -2.5 / 360 : 0,
            duration: ParleyMotion.avatar,
            curve: ParleyMotion.avatarCurve,
            child: AnimatedContainer(
              duration: ParleyMotion.avatar,
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: _hover ? 0.22 : 0),
                    blurRadius: _hover ? 18 : 0.01,
                    offset: Offset(0, _hover ? 8 : 0),
                  ),
                ],
              ),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class IntegrationAvatar extends ConsumerWidget {
  const IntegrationAvatar({
    super.key,
    required this.size,
    this.radius,
    this.iconUrl,
  });

  final double size;
  final double? radius;
  final String? iconUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final r = radius ?? (size > 28 ? 11 : size * 0.32);
    Widget face = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(r),
      ),
      child: Icon(
        Icons.bolt_rounded,
        size: size * 0.58,
        color: const Color(0xFFF4F4F4),
      ),
    );
    final url = iconUrl?.trim() ?? '';
    if (url.isEmpty) return face;
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: CachedNetworkImage(
        imageUrl: url,
        cacheKey: url,
        cacheManager: ParleyImageCache.manager,
        width: size,
        height: size,
        fit: BoxFit.cover,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        httpHeaders:
            session != null &&
                !session.demo &&
                url.startsWith(session.normalizedUrl)
            ? {'Authorization': 'Bearer ${session.token}'}
            : null,
        errorWidget: (_, _, _) => face,
      ),
    );
  }
}

class SelfAvatarButton extends ConsumerWidget {
  const SelfAvatarButton({super.key, this.presenceBorder});

  final Color? presenceBorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    final me = session?.user;
    if (me == null) return const SizedBox.shrink();
    final status = ref.watch(workspaceControllerProvider).statuses[me.id];
    return PressScale(
      onTap: () =>
          ref.read(workspaceControllerProvider.notifier).setSettingsOpen(true),
      child: InitialsAvatar(
        user: me,
        size: 24,
        radius: 12,
        status: status,
        presenceBorder: presenceBorder ?? colors.rail,
        hoverLift: false,
      ),
    );
  }
}
