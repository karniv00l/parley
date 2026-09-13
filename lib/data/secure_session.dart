import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/parley_palette.dart';
import '../models/session.dart';

class SecureSessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? _createStorage();

  static const _sessionKey = 'parley.session';
  static const _tokenKey = 'parley.token';
  static const _themeKey = 'parley.theme';
  static const _draftPrefix = 'parley.draft.';
  static const _lastUrlKey = 'parley.lastBaseUrl';
  static const _lastLoginKey = 'parley.lastLoginId';
  static const _lastTrustKey = 'parley.lastTrust';
  static const _lastTeamKey = 'parley.lastTeamId';
  static const _lastChannelKey = 'parley.lastChannelId';
  static const _lastThreadKey = 'parley.lastThreadId';
  static const _anchorPrefix = 'parley.anchor.';
  static const _notifyKey = 'parley.desktopNotify';

  final FlutterSecureStorage _storage;

  static FlutterSecureStorage _createStorage() {
    return const FlutterSecureStorage(
      iOptions: IOSOptions(accountName: 'app.parley.desktop'),
      mOptions: MacOsOptions(
        accountName: 'app.parley.desktop',
        usesDataProtectionKeychain: false,
        accessibility: KeychainAccessibility.first_unlock,
      ),
      aOptions: AndroidOptions(
        storageNamespace: 'parley',
        preferencesKeyPrefix: 'parley',
      ),
      webOptions: WebOptions(
        dbName: 'ParleyEncryptedStorage',
        publicKey: 'Parley',
      ),
      wOptions: WindowsOptions(),
      lOptions: LinuxOptions(),
    );
  }

  Future<void> save(ParleySession session) async {
    if (!session.demo) {
      await saveLastServer(
        baseUrl: session.baseUrl,
        loginId: session.user.email.isNotEmpty
            ? session.user.email
            : session.user.username,
        trustBadCertificates: session.trustBadCertificates,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionKey,
      jsonEncode(session.toJson(includeToken: false)),
    );
    try {
      await _storage.write(key: _tokenKey, value: session.token);
    } on PlatformException {
      // Stay signed in for this process; never persist the token in prefs.
    }
  }

  Future<ParleySession?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      json.remove('token');
      final token = await _storage.read(key: _tokenKey);
      if (token == null || token.isEmpty) return null;
      json['token'] = token;
      return ParleySession.fromJson(json);
    } on PlatformException {
      return null;
    } catch (_) {
      await prefs.remove(_sessionKey);
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    try {
      await _storage.delete(key: _tokenKey);
    } on PlatformException {
      // Last server is kept.
    }
  }

  Future<void> saveLastServer({
    required String baseUrl,
    required String loginId,
    required bool trustBadCertificates,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastUrlKey, baseUrl);
    await prefs.setString(_lastLoginKey, loginId);
    await prefs.setBool(_lastTrustKey, trustBadCertificates);
  }

  Future<({String baseUrl, String loginId, bool trust})>
  readLastServer() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      baseUrl: prefs.getString(_lastUrlKey) ?? '',
      loginId: prefs.getString(_lastLoginKey) ?? '',
      trust: prefs.getBool(_lastTrustKey) ?? false,
    );
  }

  Future<void> saveTheme(ParleyPaletteId id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, id.name);
  }

  Future<ParleyPaletteId> readTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_themeKey);
    return ParleyPaletteId.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ParleyPaletteId.graphiteWarm,
    );
  }

  Future<void> saveDraft(String channelId, String text) async {
    final prefs = await SharedPreferences.getInstance();
    if (text.trim().isEmpty) {
      await prefs.remove('$_draftPrefix$channelId');
    } else {
      await prefs.setString('$_draftPrefix$channelId', text);
    }
  }

  Future<String> readDraft(String channelId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_draftPrefix$channelId') ?? '';
  }

  Future<Map<String, String>> readDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final out = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_draftPrefix)) continue;
      final text = prefs.getString(key) ?? '';
      if (text.trim().isEmpty) continue;
      out[key.substring(_draftPrefix.length)] = text;
    }
    return out;
  }

  Future<void> saveLastLocation({
    String? teamId,
    String? channelId,
    String? threadRootId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (teamId == null || teamId.isEmpty) {
      await prefs.remove(_lastTeamKey);
    } else {
      await prefs.setString(_lastTeamKey, teamId);
    }
    if (channelId == null || channelId.isEmpty) {
      await prefs.remove(_lastChannelKey);
    } else {
      await prefs.setString(_lastChannelKey, channelId);
    }
    if (threadRootId == null || threadRootId.isEmpty) {
      await prefs.remove(_lastThreadKey);
    } else {
      await prefs.setString(_lastThreadKey, threadRootId);
    }
  }

  Future<({String? teamId, String? channelId, String? threadRootId})>
  readLastLocation() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      teamId: prefs.getString(_lastTeamKey),
      channelId: prefs.getString(_lastChannelKey),
      threadRootId: prefs.getString(_lastThreadKey),
    );
  }

  Future<void> saveScrollAnchor(
    String channelId, {
    required bool pinned,
    String? postId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_anchorPrefix$channelId';
    if (pinned) {
      await prefs.setString(key, 'pinned');
      return;
    }
    if (postId == null || postId.isEmpty) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(key, postId);
  }

  Future<({bool pinned, String? postId})> readScrollAnchor(
    String channelId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_anchorPrefix$channelId');
    if (raw == null || raw.isEmpty) return (pinned: true, postId: null);
    if (raw == 'pinned') return (pinned: true, postId: null);
    return (pinned: false, postId: raw);
  }

  Future<void> saveDesktopNotify(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifyKey, enabled);
  }

  Future<bool> readDesktopNotify() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notifyKey) ?? true;
  }

  Future<void> clearWorkspaceNav() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastTeamKey);
    await prefs.remove(_lastChannelKey);
    await prefs.remove(_lastThreadKey);
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_anchorPrefix)) await prefs.remove(key);
    }
  }
}
