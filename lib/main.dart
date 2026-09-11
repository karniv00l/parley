import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app.dart';
import 'core/window/window_bootstrap.dart';
import 'widgets/auth_image.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ParleyImageCache.configureMemory();
  tzdata.initializeTimeZones();
  await bootstrapWindow();
  runApp(const ProviderScope(child: ParleyApp()));
}
