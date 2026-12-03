import 'package:material_ui/material_ui.dart';

import '../core/theme/parley_palette.dart';

class UnreadBadge extends StatelessWidget {
  const UnreadBadge({
    super.key,
    required this.count,
    this.alert = false,
    this.muted = false,
  });

  final int count;
  final bool alert;
  final bool muted;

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
        height: 1,
        color: alert
            ? colors.alert
            : muted
            ? colors.textMuted
            : colors.alert,
      ),
    );
  }
}

class MentionDot extends StatelessWidget {
  const MentionDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: context.colors.alert,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
