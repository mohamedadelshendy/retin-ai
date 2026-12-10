import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../types/api_models.dart';
import '../types/user_model.dart';

/// Independent service for fetching and updating user profile information.
class UserProfileService {
  UserProfileService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  String _normalizeBase(String baseUrl) =>
      baseUrl.trim().replaceAll(RegExp(r'/$'), '');

  Future<ApiResponse<UserProfile>> fetchProfile({
    required String backendBaseUrl,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail('No backend URL configured.');
    }

    try {
      final response = await _apiClient.get('$base/profile');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        return ApiResponse.ok(UserProfile.fromJson(userMap));
      }
      return ApiResponse.fail('Invalid profile response.');
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<ApiResponse<UserProfile>> updateProfile({
    required String backendBaseUrl,
    required UserProfile updated,
  }) async {
    final base = _normalizeBase(backendBaseUrl);
    if (base.isEmpty) {
      return ApiResponse.fail(
        'Profile updates require a connected backend server.',
      );
    }

    try {
      final response = await _apiClient.putJson(
        '$base/profile',
        body: {
          'fullName': updated.fullName,
          'organization': updated.organization,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final userMap = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        return ApiResponse.ok(
          UserProfile.fromJson(userMap),
          message: 'Profile updated.',
        );
      }
      return ApiResponse.ok(updated, message: 'Profile updated.');
    } on DioException catch (e) {
      return ApiResponse.fail(
        ApiClient.mapDioError(e),
        statusCode: e.response?.statusCode,
      );
    }
  }
}
