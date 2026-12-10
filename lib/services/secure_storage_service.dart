import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/env_config.dart';

/// Securely stores authentication tokens, backend access tokens, and API keys.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  final FlutterSecureStorage _storage;

  static const _keyAuthToken = 'retinai_auth_token';
  static const _keyRefreshToken = 'retinai_refresh_token';
  static const _keyServerAccessToken = 'retinai_server_access_token';
  static const _keyGeminiApiKey = 'retinai_gemini_api_key';

  Future<String?> getAuthToken() => _storage.read(key: _keyAuthToken);
  Future<void> setAuthToken(String token) =>
      _storage.write(key: _keyAuthToken, value: token);
  Future<void> clearAuthToken() => _storage.delete(key: _keyAuthToken);

  Future<String?> getRefreshToken() => _storage.read(key: _keyRefreshToken);
  Future<void> setRefreshToken(String token) =>
      _storage.write(key: _keyRefreshToken, value: token);
  Future<void> clearRefreshToken() => _storage.delete(key: _keyRefreshToken);

  Future<String?> getServerAccessToken() =>
      _storage.read(key: _keyServerAccessToken);
  Future<void> setServerAccessToken(String token) =>
      _storage.write(key: _keyServerAccessToken, value: token);
  Future<void> clearServerAccessToken() =>
      _storage.delete(key: _keyServerAccessToken);

  /// Returns runtime-saved Gemini API key if present, otherwise `--dart-define`.
  Future<String> getGeminiApiKey() async {
    final stored = await _storage.read(key: _keyGeminiApiKey);
    if (stored != null && stored.trim().isNotEmpty) {
      return stored.trim();
    }
    return EnvConfig.geminiApiKey.trim();
  }

  Future<void> setGeminiApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _keyGeminiApiKey);
    } else {
      await _storage.write(key: _keyGeminiApiKey, value: trimmed);
    }
  }

  Future<void> clearSessionSecrets() async {
    await clearAuthToken();
    await clearRefreshToken();
  }
}
