import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/theme/parley_palette.dart';
import 'parley_icon.dart';

class ParleyMenuItem {
  const ParleyMenuItem({
    required this.label,
    this.icon,
    this.leading,
    this.trailing,
    this.subtitle,
    this.danger = false,
    this.onTap,
    this.shortcut,
  });

  final String label;
  final ParleyIconName? icon;

  /// Custom leading widget (e.g. a presence dot); wins over [icon].
  final Widget? leading;
  final ParleyIconName? trailing;
  final String? subtitle;
  final bool danger;
  final VoidCallback? onTap;

  /// Key that triggers this row while its menu is open (shown as a hint).
  final SingleActivator? shortcut;

  String? get shortcutLabel {
    final key = shortcut;
    if (key == null) return null;
    final name = switch (key.trigger) {
      LogicalKeyboardKey.delete || LogicalKeyboardKey.backspace => '⌫',
      final other => other.keyLabel.toUpperCase(),
    };
    return '${key.shift ? '⇧' : ''}$name';
  }
}

class ParleyPopover extends StatelessWidget {
  const ParleyPopover({
    super.key,
    required this.child,
    this.width = ParleySpacing.popover,
  });

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: colors.bgRaised,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.hairline),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(
                alpha: colors.id.isDark ? 0.5 : 0.18,
              ),
              blurRadius: 40,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class ParleyMenuRow extends StatefulWidget {
  const ParleyMenuRow({super.key, required this.item});

  final ParleyMenuItem item;

  @override
  State<ParleyMenuRow> createState() => _ParleyMenuRowState();
}

class _ParleyMenuRowState extends State<ParleyMenuRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = widget.item.danger ? colors.alert : colors.text;
    final iconTint = widget.item.danger ? colors.alert : colors.textMuted;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.item.onTap,
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
          color: _hover ? colors.wash : Colors.transparent,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.item.leading != null || widget.item.icon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: SizedBox(
                    width: 17,
                    height: 17,
                    child: Center(
                      child:
                          widget.item.leading ??
                          ParleyIcon(
                            widget.item.icon!,
                            size: 16,
                            color: iconTint,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.label,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 13,
                        height: 1.25,
                        color: tint,
                      ),
                    ),
                    if (widget.item.subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.item.subtitle!,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 11,
                          height: 1.35,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.item.shortcutLabel case final hint?)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 1),
                  child: Text(
                    hint,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 11.5,
                      height: 1.25,
                      color: colors.textFaint,
                    ),
                  ),
                ),
              if (widget.item.trailing != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 1),
                  child: ParleyIcon(
                    widget.item.trailing!,
                    size: 15,
                    color: colors.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ParleyMenuDivider extends StatelessWidget {
  const ParleyMenuDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 5),
      color: context.colors.hairline,
    );
  }
}

Future<T?> showParleyPopover<T>({
  required BuildContext context,
  required RelativeRect position,
  required Widget child,
  double width = ParleySpacing.popover,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: 'parley-popover',
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    transitionDuration: ParleyMotion.wash,
    pageBuilder: (context, _, _) {
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              behavior: HitTestBehavior.opaque,
            ),
          ),
          CustomSingleChildLayout(
            delegate: _PopoverLayout(position),
            child: ParleyPopover(width: width, child: child),
          ),
        ],
      );
    },
  );
}

Future<void> showParleyMenu({
  required BuildContext context,
  required RelativeRect position,
  required List<Widget> children,
  double width = ParleySpacing.popover,
}) {
  final keyed = [
    for (final child in children)
      if (child is ParleyMenuRow && child.item.shortcut != null) child.item,
  ];
  return showParleyPopover(
    context: context,
    position: position,
    width: width,
    child: Focus(
      autofocus: true,
      // Single-key shortcuts like Mattermost's message menu (R, S, P, …).
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        for (final item in keyed) {
          if (item.shortcut!.accepts(event, HardwareKeyboard.instance)) {
            item.onTap?.call();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );
}

RelativeRect popoverRect(BuildContext context, {Offset offset = Offset.zero}) {
  final box = context.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  if (box == null || overlay == null) {
    return const RelativeRect.fromLTRB(80, 80, 0, 0);
  }
  final origin = box.localToGlobal(offset, ancestor: overlay);
  // top = anchor's bottom edge; bottom = distance from the anchor's top edge
  // to the overlay bottom, so the layout can flip the popover above it.
  return RelativeRect.fromLTRB(
    origin.dx,
    origin.dy + box.size.height,
    overlay.size.width - origin.dx - box.size.width,
    overlay.size.height - origin.dy,
  );
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  const _PopoverLayout(this.position);

  final RelativeRect position;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints.loose(constraints.biggest);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = position.left;
    var y = position.top + 4;
    if (x + childSize.width > size.width - 8) {
      x = size.width - childSize.width - 8;
    }
    if (y + childSize.height > size.height - 8) {
      // Not enough room below: open above the anchor, like native menus.
      final above = size.height - position.bottom - childSize.height - 4;
      y = above >= 8 ? above : size.height - childSize.height - 8;
    }
    return Offset(x.clamp(8, size.width), y.clamp(8, size.height));
  }

  @override
  bool shouldRelayout(_PopoverLayout oldDelegate) =>
      oldDelegate.position != position;
}
