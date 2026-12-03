import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import '../core/theme/parley_palette.dart';
import 'parley_icon.dart';

class HoverReveal extends StatefulWidget {
  const HoverReveal({
    super.key,
    required this.child,
    required this.overlay,
    this.alignment = Alignment.topRight,
  });

  final Widget child;
  final Widget overlay;
  final Alignment alignment;

  @override
  State<HoverReveal> createState() => _HoverRevealState();
}

class _HoverRevealState extends State<HoverReveal> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          Positioned(
            top: widget.alignment.y < 0 ? -16 : null,
            bottom: widget.alignment.y > 0 ? -16 : null,
            right: widget.alignment.x > 0 ? 0 : null,
            left: widget.alignment.x < 0 ? 0 : null,
            child: IgnorePointer(
              ignoring: !_hover,
              child: AnimatedOpacity(
                opacity: _hover ? 1 : 0,
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                child: AnimatedSlide(
                  offset: _hover ? Offset.zero : const Offset(0, 0.12),
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  child: widget.overlay,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.94,
  });

  final Widget child;
  final VoidCallback onTap;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class HoverSpreadStack extends StatefulWidget {
  const HoverSpreadStack({
    super.key,
    required this.children,
    required this.childSize,
    this.restStep = 16,
    this.hoverStep = 26,
  });

  final List<Widget> children;
  final double childSize;
  final double restStep;
  final double hoverStep;

  @override
  State<HoverSpreadStack> createState() => _HoverSpreadStackState();
}

class _HoverSpreadStackState extends State<HoverSpreadStack>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 0.7,
    stiffness: 260,
    damping: 16,
  );

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spread(bool hover) {
    _controller.animateWith(
      SpringSimulation(
        _spring,
        _controller.value,
        hover ? 1 : 0,
        _controller.velocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.children;
    if (children.isEmpty) return const SizedBox.shrink();
    return MouseRegion(
      onEnter: (_) => _spread(true),
      onExit: (_) => _spread(false),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final step =
              widget.restStep +
              (widget.hoverStep - widget.restStep) * _controller.value;
          return SizedBox(
            width: widget.childSize + (children.length - 1) * step,
            height: widget.childSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < children.length; i++)
                  Positioned(left: i * step, child: children[i]),
              ],
            ),
          );
        },
      ),
    );
  }
}

class HoverIcon extends StatefulWidget {
  const HoverIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 28,
    this.active = false,
    this.immediate = false,
  });

  final ParleyIconName icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final bool active;
  final bool immediate;

  @override
  State<HoverIcon> createState() => _HoverIconState();
}

class _HoverIconState extends State<HoverIcon> {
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
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.immediate ? (_) => widget.onTap() : null,
          onTap: widget.immediate ? null : widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            width: widget.size,
            height: widget.size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hover || widget.active ? colors.wash : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ParleyIcon(
              widget.icon,
              size: widget.size >= 26 ? 15 : widget.size * 0.52,
              color: widget.active
                  ? colors.accent
                  : _hover
                  ? colors.text
                  : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
