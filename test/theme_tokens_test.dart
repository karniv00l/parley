import 'package:material_ui/material_ui.dart';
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
      expect(ParleyType.ui, isNotEmpty);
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
    expect(ParleySpacing.header, 56);
  });

  test('graphite warm tokens match the 1d mock', () {
    const colors = ParleyColors.graphiteWarm;
    expect(colors.bg.toARGB32(), const Color(0xFF1A1917).toARGB32());
    expect(colors.sidebar.toARGB32(), const Color(0xFF1C1B19).toARGB32());
    expect(colors.accent.toARGB32(), const Color(0xFFE8A33D).toARGB32());
    expect(colors.textIdle.toARGB32(), const Color(0xFFC5BFB3).toARGB32());
    expect(colors.textMuted.toARGB32(), const Color(0xFF9A9488).toARGB32());
    expect(colors.channelTab.toARGB32(), const Color(0xFF221F1C).toARGB32());
    expect(colors.sendHover.toARGB32(), const Color(0xFFF2B357).toARGB32());
    expect(colors.dnd.toARGB32(), const Color(0xFFA8324A).toARGB32());
    expect(ParleyType.ui, 'Open Sans');
    expect(ParleyType.display, 'Metropolis');
  });
}
