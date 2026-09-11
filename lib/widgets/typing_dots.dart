import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/theme/parley_palette.dart';

class TypingDots extends StatelessWidget {
  const TypingDots({super.key, this.size = 5});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
                width: size,
                height: size,
                margin: EdgeInsets.symmetric(horizontal: size * 0.3),
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .fadeIn(delay: (i * 110).ms, duration: 280.ms)
              .then()
              .fadeOut(duration: 280.ms)
              .moveY(
                begin: 0,
                end: -size * 0.4,
                duration: 280.ms,
                delay: (i * 110).ms,
              ),
      ],
    );
  }
}
