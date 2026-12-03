import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../models/models.dart';
import '../state/providers.dart';
import 'auth_image.dart';
import 'channel_glyph.dart';
import 'hover.dart';
import 'parley_icon.dart';
import 'popover.dart';
import '../features/settings/settings_panel.dart';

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
            headers:
                session != null &&
                    !session.demo &&
                    session.isServerUrl(resolvedUrl)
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
          headers: session != null && !session.demo && session.isServerUrl(url)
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
  final colors = context.colors;
  final session = ref.read(authControllerProvider).session;
  final me = session?.user;
  if (me == null) return Future.value();
  final state = ref.read(sessionControllerProvider);
  final current = state.statuses[me.id] ?? state.ownStatus;
  final custom = state.customStatuses[me.id];
  final position = popoverRect(context);
  final workspace = ref.read(workspaceCoordinatorProvider);

  ParleyMenuRow statusRow(String status, VoidCallback onTap) {
    return ParleyMenuRow(
      item: ParleyMenuItem(
        leading: PresenceDot(status: status, border: colors.bgRaised),
        label: presenceLabel(status),
        trailing: status == current ? ParleyIconName.check : null,
        onTap: onTap,
      ),
    );
  }

  return showParleyMenu(
    context: context,
    position: position,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(13, 8, 13, 10),
        child: Row(
          children: [
            InitialsAvatar(user: me, size: 32, radius: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    me.fullName.isNotEmpty ? me.fullName : me.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${me.username}',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11.5,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.smile,
          label: custom == null || custom.isEmpty
              ? 'Set a custom status'
              : custom.text,
          subtitle: custom == null || custom.isEmpty ? null : 'Custom status',
          onTap: () {
            Navigator.pop(context);
            showCustomStatusEditor(context, ref);
          },
        ),
      ),
      const ParleyMenuDivider(),
      statusRow('online', () {
        Navigator.pop(context);
        workspace.setOwnStatus('online');
      }),
      statusRow('away', () {
        Navigator.pop(context);
        workspace.setOwnStatus('away');
      }),
      statusRow('dnd', () {
        Navigator.pop(context);
        _dndMenu(context, ref, position);
      }),
      statusRow('offline', () {
        Navigator.pop(context);
        workspace.setOwnStatus('offline');
      }),
      const ParleyMenuDivider(),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.settings,
          label: 'Settings',
          onTap: () {
            Navigator.pop(context);
            workspace.setSettingsOpen(true);
          },
        ),
      ),
      ParleyMenuRow(
        item: ParleyMenuItem(
          icon: ParleyIconName.leave,
          label: 'Log out',
          onTap: () {
            Navigator.pop(context);
            ref.read(authControllerProvider.notifier).logout();
          },
        ),
      ),
    ],
  );
}

Future<void> _dndMenu(
  BuildContext context,
  WidgetRef ref,
  RelativeRect position,
) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1, 9);
  final options = <(String, DateTime?)>[
    ("Don't clear", null),
    ('30 minutes', now.add(const Duration(minutes: 30))),
    ('1 hour', now.add(const Duration(hours: 1))),
    ('2 hours', now.add(const Duration(hours: 2))),
    ('Tomorrow', tomorrow),
  ];
  return showParleyMenu(
    context: context,
    position: position,
    children: [
      for (final (label, until) in options)
        ParleyMenuRow(
          item: ParleyMenuItem(
            icon: ParleyIconName.clock,
            label: label,
            onTap: () {
              Navigator.pop(context);
              ref
                  .read(workspaceCoordinatorProvider)
                  .setOwnStatus(
                    'dnd',
                    dndEnd: until == null
                        ? 0
                        : until.millisecondsSinceEpoch ~/ 1000,
                  );
            },
          ),
        ),
    ],
  );
}
