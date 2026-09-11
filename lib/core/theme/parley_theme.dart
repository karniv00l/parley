import 'package:flutter/material.dart';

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
      fontFamily: colors.typography.ui,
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
    textTheme: TextTheme(
      displayLarge: ui(
        size: 19,
        weight: FontWeight.w500,
      ).copyWith(fontFamily: colors.typography.display),
      titleLarge: ui(size: 16, weight: FontWeight.w600),
      titleMedium: ui(size: 14.5, weight: FontWeight.w600),
      titleSmall: ui(size: 13.5, weight: FontWeight.w600),
      bodyLarge: ui(size: 14, height: 1.55, color: colors.textSecondary),
      bodyMedium: ui(size: 13.5, height: 1.55, color: colors.textSecondary),
      bodySmall: ui(size: 12, color: colors.textMuted),
      labelLarge: ui(size: 12, weight: FontWeight.w500),
      labelMedium: ui(
        size: 10.5,
        weight: FontWeight.w500,
        color: colors.textMuted,
        letterSpacing: 0.8,
      ),
      labelSmall: ui(
        size: 11,
        color: colors.textFaint,
      ).copyWith(fontFamily: colors.typography.mono),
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
