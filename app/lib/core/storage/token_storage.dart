import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists refresh token, session metadata, and preferences securely in Keychain/Keystore,
/// with an automatic in-memory fallback when WebCrypto/Storage is restricted (e.g., cross-origin iframe).
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _kAccessToken = 'qt_access_token';
  static const _kRefreshToken = 'qt_refresh_token';
  static const _kDeviceId = 'qt_device_id';
  static const _kUserId = 'qt_user_id';
  static const _kOnboardingSeen = 'qt_onboarding_seen';
  static const _kSplashPlayed = 'qt_splash_played';
  static const _kAuthStatus = 'qt_auth_status';
  static const _kAuthMethod = 'qt_auth_method';
  static const _kMaskedAccount = 'qt_masked_account';
  static const _kNickname = 'qt_nickname';
  static const _kAvatarPreset = 'qt_avatar_preset';
  static const _kProfilePrefsJson = 'qt_profile_prefs_json';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memoryFallback = {};

  Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key);
      return value ?? _memoryFallback[key];
    } on Object {
      return _memoryFallback[key];
    }
  }

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } on Object {
      // Retain in-memory value when secure storage is unavailable (e.g., restricted Web iframe).
    }
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    try {
      await _storage.delete(key: key);
    } on Object {
      // Ignore storage deletion failure when running with in-memory fallback.
    }
  }

  Future<String?> readAccessToken() => _read(_kAccessToken);
  Future<String?> readRefreshToken() => _read(_kRefreshToken);
  Future<String?> readUserId() => _read(_kUserId);
  Future<String?> readAuthStatus() => _read(_kAuthStatus);
  Future<String?> readAuthMethod() => _read(_kAuthMethod);
  Future<String?> readMaskedAccount() => _read(_kMaskedAccount);
  Future<String?> readNickname() => _read(_kNickname);
  Future<String?> readAvatarPreset() => _read(_kAvatarPreset);
  Future<String?> readProfilePrefsJson() => _read(_kProfilePrefsJson);

  Future<void> saveTokenPair({
    required String accessToken,
    required String refreshToken,
    required String userId,
  }) async {
    await Future.wait([
      _write(_kAccessToken, accessToken),
      _write(_kRefreshToken, refreshToken),
      _write(_kUserId, userId),
    ]);
  }

  Future<void> saveAuthProfile({
    required String status,
    required String method,
    String? maskedAccount,
    String? nickname,
    String? avatarPreset,
  }) async {
    await Future.wait([
      _write(_kAuthStatus, status),
      _write(_kAuthMethod, method),
      if (maskedAccount != null) _write(_kMaskedAccount, maskedAccount),
      if (nickname != null) _write(_kNickname, nickname),
      if (avatarPreset != null) _write(_kAvatarPreset, avatarPreset),
    ]);
  }

  Future<void> saveProfilePrefsJson(String json) {
    return _write(_kProfilePrefsJson, json);
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = await _read(_kDeviceId);
    if (existing != null && existing.length >= 8) {
      return existing;
    }
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final created = 'qt-$hex';
    await _write(_kDeviceId, created);
    return created;
  }

  Future<bool> hasSeenOnboarding() async {
    return (await _read(_kOnboardingSeen)) == 'true';
  }

  Future<void> markOnboardingSeen() {
    return _write(_kOnboardingSeen, 'true');
  }

  Future<bool> hasPlayedSplash() async {
    return (await _read(_kSplashPlayed)) == 'true';
  }

  Future<void> markSplashPlayed() {
    return _write(_kSplashPlayed, 'true');
  }

  Future<void> clearAuth() async {
    await Future.wait([
      _delete(_kAccessToken),
      _delete(_kRefreshToken),
      _delete(_kUserId),
      _delete(_kAuthStatus),
      _delete(_kAuthMethod),
      _delete(_kMaskedAccount),
      _delete(_kSplashPlayed),
    ]);
  }

  Future<void> clearAllUserData() async {
    await Future.wait([
      clearAuth(),
      _delete(_kDeviceId),
      _delete(_kNickname),
      _delete(_kAvatarPreset),
      _delete(_kOnboardingSeen),
      _delete(_kProfilePrefsJson),
    ]);
  }
}
