import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/parley_palette.dart';
import '../../state/providers.dart';
import '../../widgets/avatar.dart';

class SettingsPanel extends ConsumerWidget {
  const SettingsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final theme = ref.watch(themeControllerProvider);
    final user = auth.session?.user;
    return Material(
      color: colors.shadow.withValues(alpha: 0.28),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: 360,
          height: double.infinity,
          color: colors.sidebar,
          padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontFamily: colors.typography.display,
                      fontSize: 22,
                      color: colors.text,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => ref
                        .read(workspaceControllerProvider.notifier)
                        .setSettingsOpen(false),
                    icon: Icon(Icons.close, color: colors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (user != null)
                Row(
                  children: [
                    InitialsAvatar(user: user, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontWeight: FontWeight.w600,
                              color: colors.text,
                            ),
                          ),
                          Text(
                            '@${user.username}',
                            style: TextStyle(
                              fontFamily: colors.typography.ui,
                              fontSize: 12.5,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              Text(
                'SERVER',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                auth.session?.demo == true
                    ? 'Preview workspace'
                    : (auth.session?.baseUrl ?? ''),
                style: TextStyle(
                  fontFamily: colors.typography.mono,
                  fontSize: 12,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'NOTIFICATIONS',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              _NotifyToggle(
                enabled: ref.watch(workspaceControllerProvider).desktopNotify,
                onChanged: (value) => ref
                    .read(workspaceControllerProvider.notifier)
                    .setDesktopNotify(value),
              ),
              const SizedBox(height: 22),
              Text(
                'THEME',
                style: TextStyle(
                  fontFamily: colors.typography.ui,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    for (final id in ParleyPaletteId.values)
                      _ThemeTile(
                        id: id,
                        selected: theme == id,
                        onTap: () => ref
                            .read(themeControllerProvider.notifier)
                            .setPalette(id),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  ref
                      .read(workspaceControllerProvider.notifier)
                      .setSettingsOpen(false);
                  await ref.read(authControllerProvider.notifier).logout();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.alert,
                  side: BorderSide(color: colors.alert.withValues(alpha: 0.4)),
                  minimumSize: const Size(double.infinity, 42),
                ),
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifyToggle extends StatelessWidget {
  const _NotifyToggle({required this.enabled, required this.onChanged});

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.input,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desktop notifications',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled ? 'Banners when you are away' : 'Off on this device',
                  style: TextStyle(
                    fontFamily: colors.typography.ui,
                    fontSize: 11.5,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: enabled, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final ParleyPaletteId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sample = ParleyColors.of(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? colors.rowActive : colors.input,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? colors.accent : colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: sample.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      id.label,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
                    Text(
                      id.subtitle,
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 11.5,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
