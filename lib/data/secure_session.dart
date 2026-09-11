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
  static const _themeKey = 'parley.theme';
  static const _draftPrefix = 'parley.draft.';

  final FlutterSecureStorage _storage;
  bool _secureStorageUsable = true;

  static FlutterSecureStorage _createStorage() {
    return const FlutterSecureStorage(
      iOptions: IOSOptions(accountName: 'Parley'),
      mOptions: MacOsOptions(accountName: 'Parley'),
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
    final encoded = jsonEncode(session.toJson());
    if (_secureStorageUsable) {
      try {
        await _storage.write(key: _sessionKey, value: encoded);
        return;
      } on PlatformException {
        _secureStorageUsable = false;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, encoded);
  }

  Future<ParleySession?> read() async {
    String? raw;
    if (_secureStorageUsable) {
      try {
        raw = await _storage.read(key: _sessionKey);
      } on PlatformException {
        _secureStorageUsable = false;
      }
    }
    raw ??= (await SharedPreferences.getInstance()).getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ParleySession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    if (_secureStorageUsable) {
      try {
        await _storage.delete(key: _sessionKey);
      } on PlatformException {
        _secureStorageUsable = false;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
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
}
