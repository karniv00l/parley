import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/qa.dart';
import '../core/theme/parley_palette.dart';
import '../data/db/database.dart';
import '../data/secure_session.dart';
import 'auth_controller.dart';
import 'connection_controller.dart';
import 'theme_controller.dart';

export 'workspace/chrome_controller.dart';
export 'workspace/composer_controller.dart';
export 'workspace/session_controller.dart';
export 'workspace/threads_controller.dart';
export 'workspace/timeline_controller.dart';
export 'workspace/workspace_coordinator.dart';
export 'workspace/workspace_selectors.dart';

final sessionStoreProvider = Provider<SecureSessionStore>((ref) {
  return qaDemo
      ? SecureSessionStore(account: 'app.parley.desktop.qa')
      : SecureSessionStore();
});

final databaseProvider = Provider<ParleyDatabase>((ref) {
  final db = ParleyDatabase();
  ref.onDispose(db.close);
  return db;
});

final themeControllerProvider =
    NotifierProvider<ThemeController, ParleyPaletteId>(ThemeController.new);

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final connectionControllerProvider =
    NotifierProvider<ConnectionController, WsViewState>(
      ConnectionController.new,
    );
