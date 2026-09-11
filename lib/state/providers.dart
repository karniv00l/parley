import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../data/db/database.dart';
import '../data/secure_session.dart';
import 'auth_controller.dart';
import 'connection_controller.dart';
import 'theme_controller.dart';
import 'workspace_controller.dart';

final sessionStoreProvider = Provider<SecureSessionStore>((ref) {
  return SecureSessionStore();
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

final workspaceControllerProvider =
    NotifierProvider<WorkspaceController, WorkspaceState>(
      WorkspaceController.new,
    );

final connectionControllerProvider =
    NotifierProvider<ConnectionController, WsViewState>(
      ConnectionController.new,
    );
