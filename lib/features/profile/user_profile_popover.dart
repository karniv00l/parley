import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/local_time.dart';
import '../../core/theme/parley_palette.dart';
import '../../models/models.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';
import '../../widgets/channel_glyph.dart';
import '../../widgets/hover.dart';
import '../../widgets/parley_icon.dart';
import '../../widgets/popover.dart';

Future<void> showUserProfile({
  required BuildContext context,
  required WidgetRef ref,
  required MmUser user,
}) {
  return showParleyPopover(
    context: context,
    position: popoverRect(context),
    width: 296,
    child: UserProfileCard(user: user),
  );
}

class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({
    super.key,
    required this.user,
    this.size = 36,
    this.radius,
    this.imageUrl,
    this.online,
    this.status,
    this.presenceBorder,
  });

  final MmUser user;
  final double size;
  final double? radius;
  final String? imageUrl;
  final bool? online;
  final String? status;
  final Color? presenceBorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InitialsAvatar(
      user: user,
      size: size,
      radius: radius,
      imageUrl: imageUrl,
      online: online,
      status: status,
      presenceBorder: presenceBorder,
      onTap: () => showUserProfile(context: context, ref: ref, user: user),
    );
  }
}

class UserProfileCard extends ConsumerStatefulWidget {
  const UserProfileCard({super.key, required this.user});

  final MmUser user;

  @override
  ConsumerState<UserProfileCard> createState() => _UserProfileCardState();
}

class _UserProfileCardState extends ConsumerState<UserProfileCard> {
  int _lastActivityAt = 0;
  bool _pickingChannel = false;

  @override
  void initState() {
    super.initState();
    _loadLastActivity();
  }

  Future<void> _loadLastActivity() async {
    final api = ref.read(workspaceCoordinatorProvider);
    final at = await api.userLastActivity(widget.user.id);
    if (!mounted || at <= 0) return;
    setState(() => _lastActivityAt = at);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final me = ref.watch(authControllerProvider).session?.user.id;
    final user = session.users[widget.user.id] ?? widget.user;
    final status = session.statuses[user.id];
    final lastOnline = _lastOnline(status);
    final local = localTimeCard(
      user.timezone.iana,
      clock24: ref.watch(
        chromeControllerProvider.select((s) => s.prefs.clock24),
      ),
    );
    final badge = user.roleBadge;
    final email = user.email.trim();
    final channels = session.publicChannels;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 0),
          child: Row(
            children: [
              Expanded(
                child: badge == null
                    ? const SizedBox.shrink()
                    : Text(
                        badge,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: colors.textMuted,
                        ),
                      ),
              ),
              HoverIcon(
                icon: ParleyIconName.close,
                tooltip: 'Close',
                size: 28,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            children: [
              InitialsAvatar(
                user: user,
                size: 112,
                radius: 56,
                status: status,
                presenceBorder: colors.bgRaised,
              ),
              if (lastOnline != null) ...[
                const SizedBox(height: 14),
                Text(
                  lastOnline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13,
                    height: 1.2,
                    color: colors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '@${user.username}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: colors.text,
                ),
              ),
              if (user.position.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  user.position.trim(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 12.5,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (email.isNotEmpty || local != null)
          Container(height: 1, color: colors.hairline),
        if (email.isNotEmpty || local != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (email.isNotEmpty)
                  Row(
                    children: [
                      ParleyIcon(
                        ParleyIconName.mail,
                        size: 15,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: colors.typography.ui,
                            fontSize: 13,
                            height: 1.3,
                            color: colors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (local != null) ...[
                  if (email.isNotEmpty) const SizedBox(height: 12),
                  Text(
                    local.abbreviation.isEmpty
                        ? 'Local Time'
                        : 'Local Time (${local.abbreviation})',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 13,
                      height: 1.3,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    local.offset == null
                        ? local.clock
                        : '${local.clock} (${local.offset})',
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 13,
                      height: 1.3,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        Container(height: 1, color: colors.hairline),
        if (_pickingChannel)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                for (final channel in channels)
                  _ChannelPickRow(
                    channel: channel,
                    onTap: () async {
                      await ref
                          .read(workspaceCoordinatorProvider)
                          .addUserToChannel(
                            channelId: channel.id,
                            userId: user.id,
                          );
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                if (channels.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Text(
                      'No channels to add them to.',
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 12.5,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: _MessageButton(
                    onTap: () async {
                      Navigator.of(context).pop();
                      await ref
                          .read(workspaceCoordinatorProvider)
                          .openDirect(user.id);
                    },
                  ),
                ),
                if (me != user.id) ...[
                  const SizedBox(width: 10),
                  _CircleAction(
                    icon: ParleyIconName.invite,
                    tooltip: 'Add to a channel',
                    onTap: () => setState(() => _pickingChannel = true),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  String? _lastOnline(String? status) {
    if (widget.user.deactivated) return 'Deactivated';
    if (status == 'online') return null;
    if (_lastActivityAt > 0) {
      return lastOnlinePhrase(
        DateTime.fromMillisecondsSinceEpoch(_lastActivityAt),
      );
    }
    return switch (status) {
      'away' => 'Away',
      'dnd' => 'Do not disturb',
      'offline' => 'Offline',
      _ => null,
    };
  }
}

class _MessageButton extends StatefulWidget {
  const _MessageButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_MessageButton> createState() => _MessageButtonState();
}

class _MessageButtonState extends State<_MessageButton> {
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
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover ? colors.sendHover : colors.accent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ParleyIcon(ParleyIconName.send, size: 15, color: colors.accentOn),
              const SizedBox(width: 8),
              Text(
                'Message',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: colors.accentOn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleAction extends StatefulWidget {
  const _CircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final ParleyIconName icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CircleAction> createState() => _CircleActionState();
}

class _CircleActionState extends State<_CircleAction> {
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
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hover ? colors.washHover : colors.wash,
              shape: BoxShape.circle,
            ),
            child: ParleyIcon(widget.icon, size: 16, color: colors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _ChannelPickRow extends StatefulWidget {
  const _ChannelPickRow({required this.channel, required this.onTap});

  final MmChannel channel;
  final VoidCallback onTap;

  @override
  State<_ChannelPickRow> createState() => _ChannelPickRowState();
}

class _ChannelPickRowState extends State<_ChannelPickRow> {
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
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
          color: _hover ? colors.wash : Colors.transparent,
          child: Row(
            children: [
              ChannelGlyph(channel: widget.channel, size: 14),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.channel.title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 13,
                    color: colors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
