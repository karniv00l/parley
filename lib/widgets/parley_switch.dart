import 'package:material_ui/material_ui.dart';

import '../core/theme/parley_palette.dart';

/// Compact toggle sized like a macOS control, shared across the app.
class ParleySwitch extends StatelessWidget {
  const ParleySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.small = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  /// Inline variant for dense rows like the composer's "also send" line.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = small ? 24.0 : 30.0;
    final height = small ? 14.0 : 17.0;
    final knob = height - 4;
    return Semantics(
      toggled: value,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            width: width,
            height: height,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? colors.accent : colors.washHover,
              borderRadius: BorderRadius.circular(height / 2),
              border: value ? null : Border.all(color: colors.hairline),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: knob - (value ? 0 : 1),
                height: knob - (value ? 0 : 1),
                decoration: BoxDecoration(
                  color: value ? colors.accentOn : colors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
