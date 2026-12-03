import 'package:flutter/foundation.dart';

/// Debug-only `--dart-define=QA_DEMO=true`: boots straight into the demo
/// workspace with Keychain and SharedPreferences namespaced away from the real
/// session, so screenshots and QA runs never touch a signed-in account.
const qaDemo = kDebugMode && bool.fromEnvironment('QA_DEMO');
