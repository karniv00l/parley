import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/theme/parley_palette.dart';
import 'package:parley/core/theme/parley_theme.dart';

void main() {
  test('all five palettes have unique accents and complete tokens', () {
    final accents = <int>{};
    for (final id in ParleyPaletteId.values) {
      final colors = ParleyColors.of(id);
      expect(colors.id, id);
      expect(colors.accent.toARGB32(), isNonZero);
      expect(colors.bg.toARGB32(), isNonZero);
      expect(colors.typography.ui, isNotEmpty);
      accents.add(colors.accent.toARGB32());
    }
    expect(accents.length, ParleyPaletteId.values.length);
  });

  test('theme builder attaches ParleyColors extension', () {
    final theme = buildParleyTheme(ParleyPaletteId.graphiteWarm);
    final colors = theme.extension<ParleyColors>();
    expect(colors, isNotNull);
    expect(
      colors!.accent.toARGB32(),
      ParleyColors.graphiteWarm.accent.toARGB32(),
    );
    expect(theme.brightness, Brightness.dark);
  });

  test('shell breakpoints match the 1d mock', () {
    expect(ParleySpacing.titleBar, 42);
    expect(ParleySpacing.sidebar, 256);
    expect(ParleySpacing.thread, 334);
  });
}
