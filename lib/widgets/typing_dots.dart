import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/theme/parley_palette.dart';

class TypingDots extends StatelessWidget {
  const TypingDots({super.key, this.size = 5, this.colors = const []});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final palette = context.colors;
    final dots = colors.isEmpty
        ? [palette.textMuted, palette.textMuted, palette.wash]
        : colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
                width: size,
                height: size,
                margin: EdgeInsets.only(right: i == 2 ? 0 : 3),
                decoration: BoxDecoration(
                  color: dots[i.clamp(0, dots.length - 1)],
                  borderRadius: BorderRadius.circular(4),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .fade(begin: 0.45, end: 1, duration: 420.ms, delay: (i * 90).ms)
              .then()
              .fade(begin: 1, end: 0.45, duration: 420.ms),
      ],
    );
  }
}
