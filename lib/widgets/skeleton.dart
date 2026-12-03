import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/theme/parley_palette.dart';

class ParleyBone extends StatelessWidget {
  const ParleyBone({super.key, this.width, this.height = 10, this.radius = 6});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: colors.input,
            borderRadius: BorderRadius.circular(radius),
          ),
        )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .fade(begin: 0.38, end: 0.88, duration: 900.ms);
  }
}

class MessageListSkeleton extends StatelessWidget {
  const MessageListSkeleton({super.key, this.count = 8, this.padded = true});

  final int count;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final rows = [for (var index = 0; index < count; index++) _row(index)];
    if (!padded) {
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    }
    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      children: rows,
    );
  }

  Widget _row(int index) {
    final wide = index.isEven;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ParleyBone(width: 36, height: 36, radius: 11),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ParleyBone(width: 88 + (index % 3) * 12, height: 11),
                    const SizedBox(width: 8),
                    const ParleyBone(width: 36, height: 9),
                  ],
                ),
                const SizedBox(height: 8),
                ParleyBone(width: wide ? double.infinity : 280, height: 11),
                const SizedBox(height: 6),
                ParleyBone(width: wide ? 220 : 160, height: 11),
                if (index % 4 == 0) ...[
                  const SizedBox(height: 10),
                  const ParleyBone(width: 220, height: 120, radius: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SidebarListSkeleton extends StatelessWidget {
  const SidebarListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(15, 8, 15, 16),
      children: [
        const ParleyBone(width: 54, height: 8),
        const SizedBox(height: 12),
        for (var i = 0; i < 9; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const ParleyBone(width: 16, height: 16, radius: 5),
                const SizedBox(width: 10),
                ParleyBone(width: 90 + (i % 4) * 22, height: 11),
              ],
            ),
          ),
          if (i == 4) ...[
            const SizedBox(height: 8),
            const ParleyBone(width: 48, height: 8),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

class SearchResultsSkeleton extends StatelessWidget {
  const SearchResultsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(top: 8),
      children: [
        for (var i = 0; i < 6; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ParleyBone(width: 28, height: 28, radius: 8),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ParleyBone(width: 140 + (i % 3) * 24, height: 11),
                      const SizedBox(height: 8),
                      ParleyBone(
                        width: i.isEven ? double.infinity : 220,
                        height: 10,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class ThreadSkeleton extends StatelessWidget {
  const ThreadSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        for (var i = 0; i < 5; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ParleyBone(width: 26, height: 26, radius: 8),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ParleyBone(width: 96, height: 10),
                    const SizedBox(height: 8),
                    ParleyBone(
                      width: i.isEven ? double.infinity : 180,
                      height: 10,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
