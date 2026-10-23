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

  testWidgets('renders bulleted and numbered lists', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildParleyTheme(ParleyPaletteId.graphiteWarm),
        home: const Scaffold(
          body: MmMarkdown(data: '- one\n- two\n\n1. first\n2. second'),
        ),
      ),
    );
    expect(find.textContaining('one', findRichText: true), findsWidgets);
    expect(find.textContaining('two', findRichText: true), findsWidgets);
    expect(find.text('1.'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
  });
}
