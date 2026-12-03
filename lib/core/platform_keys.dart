import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// macOS uses ⌘ for app shortcuts and draws traffic lights over the window;
/// Windows and Linux use Ctrl and a native title bar.
bool get isMacDesktop => defaultTargetPlatform == TargetPlatform.macOS;

/// ⌘ on macOS, Ctrl elsewhere.
SingleActivator primaryShortcut(
  LogicalKeyboardKey key, {
  bool shift = false,
  bool alt = false,
}) {
  return SingleActivator(
    key,
    meta: isMacDesktop,
    control: !isMacDesktop,
    shift: shift,
    alt: alt,
  );
}

/// Whether the platform's primary modifier (⌘ or Ctrl) is held.
bool get isPrimaryPressed => isMacDesktop
    ? HardwareKeyboard.instance.isMetaPressed
    : HardwareKeyboard.instance.isControlPressed;

/// Turns a macOS-style label such as `⌘⇧K` or `⌥↑ / ⌥↓` into the local
/// convention: unchanged on macOS, `Ctrl+Shift+K` and `Alt+↑ / Alt+↓`
/// elsewhere.
String shortcutLabel(String mac) {
  if (isMacDesktop) return mac;
  return mac.split(' / ').map(_toPc).join(' / ');
}

String _toPc(String combo) {
  final mods = <String>[];
  var rest = combo;
  for (final (symbol, name) in const [
    ('⌘', 'Ctrl'),
    ('⌥', 'Alt'),
    ('⇧', 'Shift'),
  ]) {
    if (rest.contains(symbol)) {
      mods.add(name);
      rest = rest.replaceAll(symbol, '');
    }
  }
  return [...mods, rest].join('+');
}
