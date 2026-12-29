import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tokens + cached user JSON in encrypted storage (Keystore / Keychain).
/// Tokens are cached in memory so every API call stays fast.
class TokenStorage {
  TokenStorage._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kUser = 'user';

  static String? _access;
  static String? _refresh;
  static bool _loaded = false;

  static Future<void> _load() async {
    if (_loaded) return;
    _access = await _storage.read(key: _kAccess);
    _refresh = await _storage.read(key: _kRefresh);
    _loaded = true;
  }

  // ── Tokens ──
  static Future<String?> getAccessToken() async {
    await _load();
    return _access;
  }

  static Future<String?> getRefreshToken() async {
    await _load();
    return _refresh;
  }

  /// Works for both refresh-token and single-access-token backends.
  static Future<bool> hasSession() async {
    final refresh = await getRefreshToken();
    if (refresh != null && refresh.isNotEmpty) return true;
    final access = await getAccessToken();
    return access != null && access.isNotEmpty;
  }

  static Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
    _loaded = true;
    await _storage.write(key: _kAccess, value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _kRefresh, value: refreshToken);
    } else {
      await _storage.delete(key: _kRefresh);
    }
  }

  // ── User JSON (AuthRepository will map to/from UserModel) ──
  static Future<void> saveUserJson(Map<String, dynamic> userJson) =>
      _storage.write(key: _kUser, value: jsonEncode(userJson));

  static Future getUserJson() async {
    final s = await _storage.read(key: _kUser);
    if (s == null || s.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s) as Map);
    } catch (e) {
      debugPrint('[TokenStorage] bad user cache, removed: $e');
      await _storage.delete(key: _kUser);
      return null;
    }
  }

  /// Logout / session expired.
  static Future<void> clear() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kUser);
  }
}