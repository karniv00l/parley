import 'package:material_ui/material_ui.dart';

import '../core/theme/parley_palette.dart';
import '../models/models.dart';
import 'parley_icon.dart';

class ChannelGlyph extends StatelessWidget {
  const ChannelGlyph({
    super.key,
    required this.channel,
    this.size = 14,
    this.color,
    this.groupSize = 0,
  });

  final MmChannel channel;
  final double size;
  final Color? color;

  /// Other members of a group DM; shown as a count badge like Mattermost.
  final int groupSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = color ?? colors.textMuted;
    if (channel.isGm && groupSize > 0) {
      return Container(
        width: size + 4,
        height: size + 4,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.wash,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '$groupSize',
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: size * 0.75,
            fontWeight: FontWeight.w600,
            height: 1,
            color: tint,
          ),
        ),
      );
    }
    final icon = channel.isGm
        ? ParleyIconName.members
        : channel.isPrivate
        ? ParleyIconName.lock
        : ParleyIconName.globe;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: ParleyIcon(icon, size: size, color: tint),
      ),
    );
  }
}

Color presenceColor(String? status, ParleyColors colors) {
  return switch (status) {
    'online' => colors.presence,
    'away' => colors.accent,
    'dnd' => colors.dnd,
    _ => colors.textMuted,
  };
}

String presenceLabel(String? status) {
  return switch (status) {
    'online' => 'Online',
    'away' => 'Away',
    'dnd' => 'Do not disturb',
    _ => 'Offline',
  };
}

class PresenceDot extends StatelessWidget {
  const PresenceDot({
    super.key,
    required this.status,
    this.size = 9,
    this.border,
  });

  final String? status;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final offline = status == null || status == 'offline';
    final away = status == 'away';
    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: offline
            ? (border ?? colors.sidebar)
            : presenceColor(status, colors),
        shape: BoxShape.circle,
        border: offline
            ? Border.all(color: colors.textMuted, width: 1.9)
            : null,
        boxShadow: border == null
            ? null
            : [BoxShadow(color: border!, spreadRadius: 1.8)],
      ),
      child: away
          ? ParleyIcon(
              ParleyIconName.clock,
              size: size * 0.7,
              color: Colors.white,
            )
          : null,
    );
    if (border == null) return inner;
    return Container(
      decoration: BoxDecoration(color: border, shape: BoxShape.circle),
      padding: const EdgeInsets.all(1.8),
      child: inner,
    );
  }
}
