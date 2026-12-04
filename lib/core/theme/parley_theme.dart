import 'package:material_ui/material_ui.dart';

import 'parley_palette.dart';

ThemeData buildParleyTheme(ParleyPaletteId id) {
  final colors = ParleyColors.of(id);
  final brightness = id.isDark ? Brightness.dark : Brightness.light;
  final base = id.isDark ? ThemeData.dark() : ThemeData.light();

  TextStyle ui({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: ParleyType.ui,
      fontFamilyFallback: const [
        '.AppleSystemUIFont',
        'Helvetica Neue',
        'Arial',
      ],
      fontSize: size,
      fontWeight: weight,
      color: color ?? colors.text,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  return base.copyWith(
    brightness: brightness,
    scaffoldBackgroundColor: colors.bg,
    canvasColor: colors.bg,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.accent,
      onPrimary: colors.accentOn,
      secondary: colors.accent,
      onSecondary: colors.accentOn,
      error: colors.alert,
      onError: colors.accentOn,
      surface: colors.bg,
      onSurface: colors.text,
    ),
    // Mattermost's scale: 14/20 body, 12 secondary, Metropolis 600 titles,
    // uppercase 12/600 section labels.
    textTheme: TextTheme(
      displayLarge: ui(
        size: 20,
        weight: FontWeight.w600,
      ).copyWith(fontFamily: ParleyType.display),
      titleLarge: ui(
        size: 16,
        weight: FontWeight.w600,
      ).copyWith(fontFamily: ParleyType.display),
      titleMedium: ui(size: 14, weight: FontWeight.w700),
      titleSmall: ui(size: 14, weight: FontWeight.w600),
      bodyLarge: ui(size: 14, height: 20 / 14, color: colors.text),
      bodyMedium: ui(size: 14, height: 20 / 14, color: colors.textSecondary),
      bodySmall: ui(size: 12, color: colors.textMuted),
      labelLarge: ui(size: 12, weight: FontWeight.w600),
      labelMedium: ui(
        size: 12,
        weight: FontWeight.w600,
        color: colors.textMuted,
        letterSpacing: 0.6,
      ),
      labelSmall: ui(size: 11, color: colors.textFaint),
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: ui(
        size: 12,
        weight: FontWeight.w600,
        height: 15 / 12,
        color: id.isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      ),
    ),
    iconTheme: IconThemeData(color: colors.textMuted, size: 17),
    dividerColor: colors.hairline,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accent,
      selectionColor: colors.accent.withValues(alpha: 0.28),
      selectionHandleColor: colors.accent,
    ),
    splashFactory: NoSplash.splashFactory,
    hoverColor: colors.rowActive,
    extensions: [colors],
  );
}
