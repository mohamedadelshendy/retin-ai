import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../types/api_models.dart';
import '../types/user_model.dart';
import 'secure_storage_service.dart';

/// Independent authentication service communicating with the configured
/// backend API and persisting session tokens via [SecureStorageService].
class AuthService {
  AuthService({
    required ApiClient apiClient,
    required SecureStorageService secureStorage,
  })  : _apiClient = apiClient,
        _secureStorage = secureStorage;

  final ApiClient _apiClient;
  final SecureStorageService _secureStorage;

  static const _cachedUserKey = 'retinai_cached_user_json';

  String _normalizeBase(String baseUrl) =>
      baseUrl.trim().replaceAll(RegExp(r'/$'), '');

  Future<ApiResponse<AuthSession>> restoreSession({
    required String backendBaseUrl,
  }) async {
    final token = await _secureStorage.getAuthToken();
    if (token == null || token.isEmpty) {
      return ApiResponse.fail('No active session.');
    }

    final prefs = await SharedPreferences.getInstance();
    final cachedJson = prefs.getString(_cachedUserKey);
    UserProfile? cachedUser;
    if (cachedJson != null) {
      try {
        cachedUser = UserProfile.fromJson(
          jsonDecode(cachedJson) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      if (cachedUser != null) {
        return ApiResponse.ok(
          AuthSession(user: cachedUser, isAuthenticated: true),
        );
      }
      return ApiResponse.fail('No backend configured.');
    }

    try {
      final response = await _apiClient.get('$base/auth/me');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        final user = UserProfile.fromJson(userMap);
        await prefs.setString(_cachedUserKey, jsonEncode(user.toJson()));
        return ApiResponse.ok(AuthSession(user: user, isAuthenticated: true));
      }
      return ApiResponse.fail('Invalid session response from server.');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _secureStorage.clearSessionSecrets();
        await prefs.remove(_cachedUserKey);
        return ApiResponse.fail('Session expired. Please sign in again.');
      }
      if (cachedUser != null) {
        return ApiResponse.ok(
          AuthSession(user: cachedUser, isAuthenticated: true),
          message: 'Offline: using cached session.',
        );
      }
      return ApiResponse.fail(ApiClient.mapDioError(e));
    }
  }

  Future<ApiResponse<AuthSession>> login({
    required String backendBaseUrl,
    required String email,
    required String password,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail(
        'No authentication backend URL is configured. Set your backend URL in '
        'Settings, or use Local Screening Mode below.',
      );
    }

    try {
      final response = await _apiClient.postJson(
        '$base/auth/login',
        body: {'email': email.trim(), 'password': password},
      );
      return await _handleAuthResponse(response.data, response.statusCode);
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<ApiResponse<AuthSession>> signUp({
    required String backendBaseUrl,
    required String fullName,
    required String email,
    required String password,
    String? organization,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail(
        'No authentication backend URL is configured. Set your backend URL in '
        'Settings before creating an account.',
      );
    }

    try {
      final response = await _apiClient.postJson(
        '$base/auth/register',
        body: {
          'fullName': fullName.trim(),
          'email': email.trim(),
          'password': password,
          if (organization != null && organization.trim().isNotEmpty)
            'organization': organization.trim(),
        },
      );
      return await _handleAuthResponse(response.data, response.statusCode);
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<ApiResponse<void>> forgotPassword({
    required String backendBaseUrl,
    required String email,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail(
        'No authentication backend URL is configured. Configure your backend URL '
        'in Settings to send password reset requests.',
      );
    }

    try {
      final response = await _apiClient.postJson(
        '$base/auth/forgot-password',
        body: {'email': email.trim()},
      );
      final msg = response.data is Map && response.data['message'] != null
          ? response.data['message'].toString()
          : 'If an account exists for that email, reset instructions were sent.';
      return ApiResponse.ok(null, message: msg, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<ApiResponse<void>> changePassword({
    required String backendBaseUrl,
    required String currentPassword,
    required String newPassword,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail(
        'Password changes require a connected authentication backend.',
      );
    }

    try {
      final response = await _apiClient.postJson(
        '$base/auth/change-password',
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return ApiResponse.ok(
        null,
        message: 'Password updated successfully.',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<void> logout({required String backendBaseUrl}) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isNotEmpty) {
      try {
        await _apiClient.postJson('$base/auth/logout');
      } catch (_) {}
    }
    await _secureStorage.clearSessionSecrets();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedUserKey);
  }

  Future<ApiResponse<AuthSession>> _handleAuthResponse(
    dynamic data,
    int? statusCode,
  ) async {
    if (data is! Map<String, dynamic>) {
      return ApiResponse.fail('Unexpected response format from auth server.');
    }
    final token =
        (data['token'] ?? data['accessToken'] ?? data['access_token'])
            ?.toString();
    if (token == null || token.isEmpty) {
      return ApiResponse.fail('Server response did not include an auth token.');
    }

    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    final user = UserProfile.fromJson(userMap);
    await _secureStorage.setAuthToken(token);
    if (data['refreshToken'] != null) {
      await _secureStorage.setRefreshToken(data['refreshToken'].toString());
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedUserKey, jsonEncode(user.toJson()));

    return ApiResponse.ok(
      AuthSession(user: user, isAuthenticated: true),
      statusCode: statusCode,
    );
  }
}
