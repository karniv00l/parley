import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/theme/parley_theme.dart';
import 'package:parley/core/theme/parley_palette.dart';
import 'package:parley/widgets/markdown/mm_markdown.dart';

void main() {
  testWidgets('renders mentions, channels, code and strike', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildParleyTheme(ParleyPaletteId.graphiteWarm),
        home: const Scaffold(
          body: MmMarkdown(
            data: 'See @jules in #eng-platform. Use `max_attempts` and ~old~.',
          ),
        ),
      ),
    );
    expect(find.byType(MmMarkdown), findsOneWidget);
    expect(find.textContaining('jules', findRichText: true), findsWidgets);
  });
}
