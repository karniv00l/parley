import 'package:flutter/material.dart';

import '../core/theme/parley_palette.dart';
import '../models/models.dart';
import 'parley_icon.dart';

class ChannelGlyph extends StatelessWidget {
  const ChannelGlyph({
    super.key,
    required this.channel,
    this.size = 16,
    this.color,
  });

  final MmChannel channel;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = color ?? colors.textFaint;
    Widget glyph;
    if (channel.isGm) {
      glyph = ParleyIcon(ParleyIconName.members, size: size, color: tint);
    } else if (channel.isPrivate) {
      glyph = ParleyIcon(ParleyIconName.lock, size: size, color: tint);
    } else {
      glyph = Text(
        '#',
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontSize: size - 2,
          fontWeight: FontWeight.w500,
          color: tint,
          height: 1,
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Center(child: glyph),
    );
  }
}

Color presenceColor(String? status, ParleyColors colors) {
  return switch (status) {
    'online' => colors.presence,
    'away' => colors.accent,
    'dnd' => colors.alert,
    _ => colors.textFaint,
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
    this.size = 7,
    this.border,
  });

  final String? status;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final offline = status == null || status == 'offline';
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: offline ? Colors.transparent : presenceColor(status, colors),
        shape: BoxShape.circle,
        border: offline
            ? Border.all(color: colors.textFaint, width: 1.4)
            : null,
      ),
    );
    if (border == null) return dot;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: border, shape: BoxShape.circle),
      child: dot,
    );
  }
}
