import 'package:flutter/material.dart';

import '../core/theme/parley_palette.dart';

class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count, this.alert = false});

  final int count;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final colors = context.colors;
    return Text(
      count > 99 ? '99+' : '$count',
      style: TextStyle(
        fontFamily: colors.typography.mono,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        color: alert ? colors.alert : colors.accent,
      ),
    );
  }
}

class MentionDot extends StatelessWidget {
  const MentionDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: context.colors.alert,
        shape: BoxShape.circle,
      ),
    );
  }
}
