import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../theme/parley_palette.dart';

Future<void> bootstrapWindow() async {
  if (!Platform.isMacOS) return;
  await windowManager.ensureInitialized();
  const options = WindowOptions(
    size: Size(1240, 800),
    minimumSize: Size(
      ParleySpacing.minWindowWidth,
      ParleySpacing.minWindowHeight,
    ),
    title: 'Parley',
    titleBarStyle: TitleBarStyle.hidden,
    backgroundColor: Color(0xFF1A1917),
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.setTitle('Parley');
    await windowManager.show();
    await windowManager.focus();
  });
}
