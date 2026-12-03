import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../theme/parley_palette.dart';

Future<void> bootstrapWindow() async {
  if (!(Platform.isMacOS || Platform.isWindows || Platform.isLinux)) return;
  await windowManager.ensureInitialized();
  final options = WindowOptions(
    size: Size(1240, 800),
    minimumSize: Size(
      ParleySpacing.minWindowWidth,
      ParleySpacing.minWindowHeight,
    ),
    title: 'Parley',
    // macOS draws traffic lights over our own title bar; Windows and Linux
    // keep the native one so resize, snap and window controls just work.
    titleBarStyle: Platform.isMacOS
        ? TitleBarStyle.hidden
        : TitleBarStyle.normal,
    backgroundColor: Color(0xFF1A1917),
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.setTitle('Parley');
    await windowManager.show();
    await windowManager.focus();
  });
}
