import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/parley_palette.dart';
import '../state/providers.dart';
import 'parley_icon.dart';

/// Bottom-centre toast for `ChromeState.error` and `ChromeState.notice`.
class ToastHost extends ConsumerStatefulWidget {
  const ToastHost({super.key});

  @override
  ConsumerState<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends ConsumerState<ToastHost> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) ref.read(workspaceCoordinatorProvider).dismissToast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final error = ref.watch(chromeControllerProvider.select((s) => s.error));
    final notice = ref.watch(chromeControllerProvider.select((s) => s.notice));
    ref.listen(chromeControllerProvider.select((s) => (s.error, s.notice)), (
      previous,
      next,
    ) {
      if (next.$1 != null || next.$2 != null) _arm();
    });
    final message = error ?? notice;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 28,
      child: IgnorePointer(
        ignoring: message == null,
        child: AnimatedSwitcher(
          duration: ParleyMotion.wash,
          child: message == null
              ? const SizedBox.shrink()
              : Center(
                  key: ValueKey(message),
                  child: GestureDetector(
                    onTap: () =>
                        ref.read(workspaceCoordinatorProvider).dismissToast(),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 460),
                      padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
                      decoration: BoxDecoration(
                        color: colors.bgRaised,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: error != null
                              ? colors.alert.withValues(alpha: 0.5)
                              : colors.hairline,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.shadow.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ParleyIcon(
                            error != null
                                ? ParleyIconName.info
                                : ParleyIconName.check,
                            size: 14,
                            color: error != null ? colors.alert : colors.accent,
                          ),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: colors.typography.ui,
                                fontSize: 12.5,
                                height: 1.35,
                                color: colors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
