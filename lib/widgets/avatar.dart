import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../models/models.dart';
import '../state/providers.dart';
import 'auth_image.dart';
import 'channel_glyph.dart';
import 'hover.dart';
import 'parley_icon.dart';
import 'popover.dart';

class InitialsAvatar extends ConsumerWidget {
  const InitialsAvatar({
    super.key,
    required this.user,
    this.size = 36,
    this.radius,
    this.imageUrl,
    this.online,
    this.status,
    this.presenceBorder,
    this.onTap,
  });

  final MmUser user;
  final double size;
  final double? radius;
  final String? imageUrl;
  final bool? online;
  final String? status;
  final Color? presenceBorder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final session = ref.watch(authControllerProvider).session;
    final hue = user.colorSeed.hue.toDouble();
    final fill = HSLColor.fromAHSL(
      1,
      hue,
      colors.id.isDark ? 0.28 : 0.32,
      colors.id.isDark ? 0.42 : 0.55,
    ).toColor();
    final r = radius ?? (size > 28 ? 11 : size * 0.32);
    final initialsSize = size >= 80
        ? size * 0.36
        : size >= 32
        ? 13.0
        : size >= 24
        ? 9.0
        : 7.0;
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(r),
      ),
      child: Text(
        user.initials,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: initialsSize,
          fontWeight: FontWeight.w500,
          height: 1,
          color: Colors.white,
        ),
      ),
    );
    Widget face = initials;
    final resolvedUrl =
        imageUrl ??
        (session == null || session.demo
            ? null
            : session.avatarUrl(
                user.id,
                lastPictureUpdate: user.lastPictureUpdate,
              ));
    if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
      face = ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: SizedBox(
          width: size,
          height: size,
          child: ParleyCachedImage(
            url: resolvedUrl,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            headers: session != null && !session.demo
                ? {'Authorization': 'Bearer ${session.token}'}
                : null,
            pending: initials,
            placeholder: initials,
            error: initials,
          ),
        ),
      );
    }
    final presence =
        status ?? (online == null ? null : (online! ? 'online' : 'offline'));
    final body = presence == null
        ? face
        : SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                face,
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: PresenceDot(
                    status: presence,
                    size: size >= 64 ? 16 : 9,
                    border: presenceBorder ?? colors.sidebar,
                  ),
                ),
              ],
            ),
          );
    if (onTap == null) return body;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: body,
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
      child: SizedBox(
        width: size,
        height: size,
        child: ParleyCachedImage(
          url: url,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          headers:
              session != null &&
                  !session.demo &&
                  url.startsWith(session.normalizedUrl)
              ? {'Authorization': 'Bearer ${session.token}'}
              : null,
          pending: face,
          placeholder: face,
          error: face,
        ),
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
    final status = ref.watch(
      sessionControllerProvider.select((s) => s.statuses[me.id]),
    );
    return PressScale(
      onTap: () => _selfMenu(context, ref),
      child: InitialsAvatar(
        user: me,
        size: 24,
        radius: 12,
        status: status,
        presenceBorder: presenceBorder ?? colors.rail,
      ),
    );
  }
}

Future<void> _selfMenu(BuildContext context, WidgetRef ref) {
  return showParleyMenu(
    context: context,
    position: popoverRect(context),
    children: [
      for (final status in const ['online', 'away', 'dnd', 'offline'])
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.check,
            label: status,
            onTap: () {
              Navigator.pop(context);
              ref.read(workspaceCoordinatorProvider).setOwnStatus(status);
            },
          ),
        ),
      const ParleyMenuDivider(),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.smile,
          label: 'Custom status',
          onTap: () {
            Navigator.pop(context);
            ref.read(workspaceCoordinatorProvider).setSettingsOpen(true);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.settings,
          label: 'Settings',
          onTap: () {
            Navigator.pop(context);
            ref.read(workspaceCoordinatorProvider).setSettingsOpen(true);
          },
        ),
      ),
    ],
  );
}
