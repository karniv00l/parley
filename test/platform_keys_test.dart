import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parley/core/platform_keys.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('macOS keeps symbols and uses Command', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(shortcutLabel('⌘⇧K'), '⌘⇧K');
    final activator = primaryShortcut(LogicalKeyboardKey.keyK);
    expect(activator.meta, isTrue);
    expect(activator.control, isFalse);
  });

  test('Windows and Linux spell out modifiers and use Ctrl', () {
    for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(shortcutLabel('⌘K'), 'Ctrl+K');
      expect(shortcutLabel('⌘⇧K'), 'Ctrl+Shift+K');
      expect(shortcutLabel('⌥⌘K'), 'Ctrl+Alt+K');
      expect(shortcutLabel('⌥↑ / ⌥↓'), 'Alt+↑ / Alt+↓');
      expect(shortcutLabel('⌘[ / ⌘]'), 'Ctrl+[ / Ctrl+]');
      expect(shortcutLabel('⌘1–9'), 'Ctrl+1–9');
      final activator = primaryShortcut(LogicalKeyboardKey.keyA, shift: true);
      expect(activator.control, isTrue);
      expect(activator.meta, isFalse);
      expect(activator.shift, isTrue);
    }
  });
}
