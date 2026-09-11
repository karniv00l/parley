import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import 'providers.dart';

class ThemeController extends Notifier<ParleyPaletteId> {
  @override
  ParleyPaletteId build() => ParleyPaletteId.graphiteWarm;

  void apply(ParleyPaletteId id) {
    state = id;
  }

  Future<void> setPalette(ParleyPaletteId id) async {
    state = id;
    await ref.read(sessionStoreProvider).saveTheme(id);
  }
}
