import 'package:material_ui/material_ui.dart';

import '../core/theme/parley_palette.dart';
import 'parley_icon.dart';

Future<T?> showParleyDialog<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required Widget child,
  List<Widget> actions = const [],
  double width = 420,
  double? height,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: title,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    transitionDuration: ParleyMotion.pop,
    pageBuilder: (context, _, _) {
      return ParleyDialog(
        title: title,
        subtitle: subtitle,
        width: width,
        height: height,
        actions: actions,
        child: child,
      );
    },
  );
}

/// Destructive confirmation; resolves `true` only when the action is chosen.
Future<bool> confirmDanger(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showParleyDialog<bool>(
    context: context,
    title: title,
    child: Builder(
      builder: (context) => Text(
        message,
        style: TextStyle(
          fontFamily: context.colors.typography.ui,
          fontSize: 13.5,
          height: 1.45,
          color: context.colors.textSecondary,
        ),
      ),
    ),
    actions: [
      Builder(
        builder: (context) => ParleyGhostButton(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(false),
        ),
      ),
      Builder(
        builder: (context) => ParleyAccentButton(
          label: action,
          danger: true,
          autofocus: true,
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    ],
  );
  return ok ?? false;
}

class ParleyDialog extends StatelessWidget {
  const ParleyDialog({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.width = 420,
    this.height,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;
  final double width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.shadow.withValues(alpha: 0.35),
      child: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: width,
                maxHeight: height ?? 560,
              ),
              // The shadow belongs outside the solid surface; inside a clip it
              // bled through and smudged the dialog's own background.
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colors.bgRaised,
                  borderRadius: BorderRadius.circular(16),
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
                child: Material(
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                    child: Column(
                      mainAxisSize: height == null
                          ? MainAxisSize.min
                          : MainAxisSize.max,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: colors.typography.display,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            color: colors.text,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 13,
                              height: 1.4,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (height == null) child else Expanded(child: child),
                        if (actions.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Row(children: [const Spacer(), ..._spaced(actions)]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _spaced(List<Widget> actions) {
    final out = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      if (i > 0) out.add(const SizedBox(width: 8));
      out.add(actions[i]);
    }
    return out;
  }
}

class ParleyField extends StatelessWidget {
  const ParleyField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLines = 1,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 11.5,
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autofocus: autofocus,
          maxLines: maxLines,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 14,
            color: colors.text,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colors.textFaint),
            filled: true,
            fillColor: colors.input,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.accent),
            ),
          ),
        ),
      ],
    );
  }
}

class ParleyGhostButton extends StatelessWidget {
  const ParleyGhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: danger ? colors.alert : colors.textMuted,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class ParleyAccentButton extends StatelessWidget {
  const ParleyAccentButton({
    super.key,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onTap,
      autofocus: autofocus,
      style: FilledButton.styleFrom(
        backgroundColor: danger ? colors.alert : colors.accent,
        foregroundColor: danger ? Colors.white : colors.accentOn,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class ParleyChoiceRow extends StatefulWidget {
  const ParleyChoiceRow({
    super.key,
    required this.label,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<ParleyChoiceRow> createState() => _ParleyChoiceRowState();
}

class _ParleyChoiceRowState extends State<ParleyChoiceRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: ParleyMotion.wash,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: widget.selected
                ? colors.rowActive
                : _hover
                ? colors.wash
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 13.5,
                        height: 1.25,
                        color: colors.text,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle!,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 11.5,
                          height: 1.3,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null) widget.trailing!,
              if (widget.selected && widget.trailing == null)
                ParleyIcon(
                  ParleyIconName.check,
                  size: 15,
                  color: colors.accent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ParleyCheckRow extends StatelessWidget {
  const ParleyCheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ParleyChoiceRow(
      label: label,
      selected: value,
      onTap: () => onChanged(!value),
      trailing: SizedBox(
        width: 18,
        height: 18,
        child: Checkbox(
          value: value,
          onChanged: (next) => onChanged(next ?? false),
          activeColor: colors.accent,
          side: BorderSide(color: colors.border),
        ),
      ),
    );
  }
}

class ParleySegmented<T> extends StatelessWidget {
  const ParleySegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.input,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option.$1),
                child: AnimatedContainer(
                  duration: ParleyMotion.wash,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: value == option.$1
                        ? colors.bgRaised
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    option.$2,
                    style: TextStyle(
                      fontFamily: colors.typography.ui,
                      fontSize: 12.5,
                      fontWeight: value == option.$1
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: value == option.$1
                          ? colors.text
                          : colors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
