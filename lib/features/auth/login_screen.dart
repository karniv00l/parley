import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/theme/parley_palette.dart';
import '../../state/auth_controller.dart';
import '../../state/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _url = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _mfa = TextEditingController();
  bool _trust = false;
  bool _probed = false;

  @override
  void initState() {
    super.initState();
    _applyRemembered(ref.read(authControllerProvider), includeTrust: true);
  }

  void _applyRemembered(AuthState auth, {bool includeTrust = false}) {
    if (auth.lastBaseUrl.isNotEmpty && _url.text.isEmpty) {
      _url.text = auth.lastBaseUrl;
    }
    if (auth.lastLoginId.isNotEmpty && _login.text.isEmpty) {
      _login.text = auth.lastLoginId;
    }
    if (includeTrust) _trust = auth.trustBadCertificates;
  }

  @override
  void dispose() {
    _url.dispose();
    _login.dispose();
    _password.dispose();
    _mfa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    ref.listen(authControllerProvider, (prev, next) {
      _applyRemembered(next);
      if (mounted) setState(() {});
    });
    return Scaffold(
      backgroundColor: colors.bg,
      body: Stack(
        children: [
          const DragToMoveArea(
            child: SizedBox(
              height: ParleySpacing.titleBar,
              width: double.infinity,
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'P',
                            style: TextStyle(
                              fontFamily: colors.typography.display,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: colors.accentOn,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Parley',
                          style: TextStyle(
                            fontFamily: colors.typography.display,
                            fontSize: 28,
                            fontWeight: FontWeight.w500,
                            color: colors.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Sign in to your Mattermost server.',
                      style: TextStyle(
                        fontFamily: colors.typography.ui,
                        fontSize: 13.5,
                        height: 1.5,
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _field(
                      _url,
                      'https://chat.example.com',
                      'Server URL',
                      colors,
                    ),
                    const SizedBox(height: 10),
                    _check(
                      colors,
                      'Trust this host (self-signed TLS)',
                      _trust,
                      (v) => setState(() => _trust = v),
                    ),
                    if (_probed || auth.needsMfa) ...[
                      const SizedBox(height: 14),
                      _field(
                        _login,
                        'you@company.com',
                        'Username or email',
                        colors,
                      ),
                      const SizedBox(height: 10),
                      _field(
                        _password,
                        'Password',
                        'Password',
                        colors,
                        obscure: true,
                      ),
                    ],
                    if (auth.needsMfa) ...[
                      const SizedBox(height: 10),
                      _field(_mfa, '123456', 'MFA code', colors),
                    ],
                    if (auth.error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        auth.error!,
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          fontSize: 12.5,
                          color: colors.alert,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _button(
                      colors,
                      auth.busy
                          ? 'Working…'
                          : _probed || auth.needsMfa
                          ? 'Sign in'
                          : 'Continue',
                      auth.busy ? null : _submit,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () =>
                          ref.read(authControllerProvider.notifier).enterDemo(),
                      child: Text(
                        'Preview the client',
                        style: TextStyle(
                          fontFamily: colors.typography.ui,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final auth = ref.read(authControllerProvider.notifier);
    if (!_probed && !ref.read(authControllerProvider).needsMfa) {
      final config = await auth.probe(
        _url.text.trim(),
        trustBadCertificates: _trust,
      );
      if (config != null && mounted) setState(() => _probed = true);
      return;
    }
    await auth.login(
      baseUrl: _url.text.trim(),
      loginId: _login.text.trim(),
      password: _password.text,
      mfaToken: _mfa.text.trim().isEmpty ? null : _mfa.text.trim(),
      trustBadCertificates: _trust,
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint,
    String label,
    ParleyColors colors, {
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 11.5,
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: TextStyle(
            fontFamily: colors.typography.ui,
            fontSize: 14,
            color: colors.text,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colors.textFaint),
            filled: true,
            fillColor: colors.input,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: colors.accent),
            ),
          ),
        ),
      ],
    );
  }

  Widget _check(
    ParleyColors colors,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              activeColor: colors.accent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: colors.typography.ui,
              fontSize: 12.5,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(ParleyColors colors, String label, VoidCallback? onTap) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: colors.accent,
        foregroundColor: colors.accentOn,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: colors.typography.ui,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
