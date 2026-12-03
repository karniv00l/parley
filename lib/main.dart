import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app.dart';
import 'core/qa.dart';
import 'core/window/window_bootstrap.dart';
import 'widgets/auth_image.dart';

Future<void> main() async {
  // Debug builds expose Marionette so agents can drive the app for QA.
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized();
    // macOS stops rendering hidden windows; agents driving a backgrounded
    // QA instance opt in to forced frames with --dart-define=QA_KEEP_RENDERING=true.
    if (const bool.fromEnvironment('QA_KEEP_RENDERING')) {
      Timer.periodic(const Duration(milliseconds: 250), (_) {
        WidgetsBinding.instance.scheduleForcedFrame();
      });
    }
    if (qaDemo) SharedPreferences.setPrefix('flutter.qa.');
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  ParleyImageCache.configureMemory();
  tzdata.initializeTimeZones();
  await bootstrapWindow();
  runApp(const ProviderScope(child: ParleyApp()));
}
