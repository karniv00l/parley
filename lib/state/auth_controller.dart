import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/mattermost_api.dart';
import '../api/mm_exception.dart';
import '../fixtures/demo_workspace.dart';
import '../models/models.dart';
import 'providers.dart';

enum AuthPhase { loading, signedOut, signedIn }

class AuthState {
  const AuthState({
    this.phase = AuthPhase.loading,
    this.session,
    this.config,
    this.error,
    this.busy = false,
    this.needsMfa = false,
    this.lastLoginId = '',
    this.lastPassword = '',
    this.lastBaseUrl = '',
    this.trustBadCertificates = false,
  });

  final AuthPhase phase;
  final ParleySession? session;
  final ClientConfig? config;
  final String? error;
  final bool busy;
  final bool needsMfa;
  final String lastLoginId;
  final String lastPassword;
  final String lastBaseUrl;
  final bool trustBadCertificates;

  bool get isDemo => session?.demo == true;
  bool get signedIn => phase == AuthPhase.signedIn && session != null;

  AuthState copyWith({
    AuthPhase? phase,
    ParleySession? session,
    ClientConfig? config,
    String? error,
    bool clearError = false,
    bool? busy,
    bool? needsMfa,
    String? lastLoginId,
    String? lastPassword,
    String? lastBaseUrl,
    bool? trustBadCertificates,
    bool clearSession = false,
  }) {
    return AuthState(
      phase: phase ?? this.phase,
      session: clearSession ? null : (session ?? this.session),
      config: config ?? this.config,
      error: clearError ? null : (error ?? this.error),
      busy: busy ?? this.busy,
      needsMfa: needsMfa ?? this.needsMfa,
      lastLoginId: lastLoginId ?? this.lastLoginId,
      lastPassword: lastPassword ?? this.lastPassword,
      lastBaseUrl: lastBaseUrl ?? this.lastBaseUrl,
      trustBadCertificates: trustBadCertificates ?? this.trustBadCertificates,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> restore() async {
    ParleySession? stored;
    try {
      stored = await ref.read(sessionStoreProvider).read();
    } catch (_) {
      stored = null;
    }
    if (stored == null) {
      final last = await ref.read(sessionStoreProvider).readLastServer();
      state = AuthState(
        phase: AuthPhase.signedOut,
        lastBaseUrl: last.baseUrl,
        lastLoginId: last.loginId,
        trustBadCertificates: last.trust,
      );
      return;
    }
    state = AuthState(phase: AuthPhase.signedIn, session: stored);
  }

  Future<void> validateRestoredSession() async {
    final stored = state.session;
    if (stored == null || stored.demo) return;
    try {
      final api = MattermostApi(
        baseUrl: stored.baseUrl,
        token: stored.token,
        trustBadCertificates: stored.trustBadCertificates,
      );
      final user = await api.me();
      final session = ParleySession(
        baseUrl: stored.baseUrl,
        token: stored.token,
        user: user,
        trustBadCertificates: stored.trustBadCertificates,
      );
      await ref.read(sessionStoreProvider).save(session);
      if (state.session?.token != stored.token) return;
      state = AuthState(
        phase: AuthPhase.signedIn,
        session: session,
        config: state.config,
      );
    } on MmException catch (error) {
      if (error.isUnauthorized) await logout();
    } catch (_) {}
  }

  Future<ClientConfig?> probe(
    String baseUrl, {
    bool trustBadCertificates = false,
  }) async {
    state = state.copyWith(
      busy: true,
      clearError: true,
      lastBaseUrl: baseUrl,
      trustBadCertificates: trustBadCertificates,
    );
    try {
      final api = MattermostApi(
        baseUrl: baseUrl,
        trustBadCertificates: trustBadCertificates,
      );
      await api.ping();
      final config = await api.clientConfig();
      await ref
          .read(sessionStoreProvider)
          .saveLastServer(
            baseUrl: baseUrl,
            loginId: state.lastLoginId,
            trustBadCertificates: trustBadCertificates,
          );
      state = state.copyWith(busy: false, config: config);
      return config;
    } catch (error) {
      state = state.copyWith(busy: false, error: '$error');
      return null;
    }
  }

  Future<bool> login({
    required String baseUrl,
    required String loginId,
    required String password,
    String? mfaToken,
    bool trustBadCertificates = false,
  }) async {
    state = state.copyWith(
      busy: true,
      clearError: true,
      lastLoginId: loginId,
      lastPassword: password,
      lastBaseUrl: baseUrl,
      trustBadCertificates: trustBadCertificates,
    );
    try {
      final api = MattermostApi(
        baseUrl: baseUrl,
        trustBadCertificates: trustBadCertificates,
      );
      final (user, token) = await api.login(
        loginId: loginId,
        password: password,
        mfaToken: mfaToken,
      );
      final session = ParleySession(
        baseUrl: baseUrl,
        token: token,
        user: user,
        trustBadCertificates: trustBadCertificates,
      );
      await ref.read(sessionStoreProvider).save(session);
      state = AuthState(
        phase: AuthPhase.signedIn,
        session: session,
        config: state.config,
      );
      return true;
    } on MmException catch (error) {
      state = state.copyWith(
        busy: false,
        error: error.message,
        needsMfa: error.needsMfa || (mfaToken == null && error.needsMfa),
      );
      if (error.needsMfa) {
        state = state.copyWith(needsMfa: true, busy: false);
      }
      return false;
    } catch (error) {
      state = state.copyWith(busy: false, error: '$error');
      return false;
    }
  }

  Future<void> enterDemo() async {
    final session = ParleySession.demoSession(DemoWorkspace.me);
    await ref.read(sessionStoreProvider).save(session);
    state = AuthState(phase: AuthPhase.signedIn, session: session);
  }

  /// Swaps in a fresher copy of the signed-in user (e.g. after a profile or
  /// notification-settings patch) without touching the stored token.
  void updateUser(MmUser user) {
    final session = state.session;
    if (session == null || session.user.id != user.id) return;
    state = state.copyWith(
      session: ParleySession(
        baseUrl: session.baseUrl,
        token: session.token,
        user: user,
        trustBadCertificates: session.trustBadCertificates,
        demo: session.demo,
      ),
    );
  }

  Future<void> logout() async {
    // Revoke the token server-side so a copied token stops working, like the
    // official client; local sign-out proceeds even if the server is away.
    final session = state.session;
    if (session != null && !session.demo) {
      try {
        await MattermostApi(
          baseUrl: session.baseUrl,
          token: session.token,
          trustBadCertificates: session.trustBadCertificates,
        ).logout().timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    await ref.read(sessionStoreProvider).clear();
    try {
      await ref.read(databaseProvider).clearAll();
    } catch (_) {}
    final last = await ref.read(sessionStoreProvider).readLastServer();
    state = AuthState(
      phase: AuthPhase.signedOut,
      lastBaseUrl: last.baseUrl,
      lastLoginId: last.loginId,
      trustBadCertificates: last.trust,
    );
  }
}
