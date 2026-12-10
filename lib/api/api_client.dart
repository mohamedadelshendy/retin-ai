import 'package:dio/dio.dart';

import '../services/secure_storage_service.dart';
import '../types/api_models.dart';

/// Shared HTTP client built on [Dio] with timeouts, auth headers, and
/// structured error handling.
class ApiClient {
  ApiClient({
    required SecureStorageService secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 60),
                sendTimeout: const Duration(seconds: 60),
                headers: {'Accept': 'application/json'},
              ),
            );

  final SecureStorageService _secureStorage;
  final Dio _dio;

  Dio get rawDio => _dio;

  Future<Map<String, String>> _buildAuthHeaders() async {
    final headers = <String, String>{};
    final serverToken = await _secureStorage.getServerAccessToken();
    final authToken = await _secureStorage.getAuthToken();
    final token = (serverToken != null && serverToken.isNotEmpty)
        ? serverToken
        : authToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Response<dynamic>> get(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final headers = await _buildAuthHeaders();
    return _dio.get(
      url,
      queryParameters: queryParameters,
      options: Options(headers: headers),
    );
  }

  Future<Response<dynamic>> postJson(
    String url, {
    Map<String, dynamic>? body,
  }) async {
    final headers = await _buildAuthHeaders();
    return _dio.post(
      url,
      data: body,
      options: Options(headers: headers),
    );
  }

  Future<Response<dynamic>> putJson(
    String url, {
    Map<String, dynamic>? body,
  }) async {
    final headers = await _buildAuthHeaders();
    return _dio.put(
      url,
      data: body,
      options: Options(headers: headers),
    );
  }

  Future<Response<dynamic>> delete(String url) async {
    final headers = await _buildAuthHeaders();
    return _dio.delete(
      url,
      options: Options(headers: headers),
    );
  }

  Future<Response<dynamic>> postMultipartImage(
    String url, {
    required String filePath,
    required String fileName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final headers = await _buildAuthHeaders();
    final formData = FormData.fromMap({
      ...?fields,
      'image': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    return _dio.post(
      url,
      data: formData,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      options: Options(
        headers: headers,
        contentType: 'multipart/form-data',
      ),
    );
  }

  Future<BackendHealthStatus> checkHealth(String baseUrl) async {
    final trimmed = baseUrl.trim().replaceAll(RegExp(r'/$'), '');
    if (trimmed.isEmpty) {
      return const BackendHealthStatus(
        reachable: false,
        message: 'No model server URL configured.',
      );
    }

    final sw = Stopwatch()..start();
    try {
      final response = await get('$trimmed/health');
      sw.stop();
      final data = response.data;
      final version = data is Map ? data['version']?.toString() : null;
      return BackendHealthStatus(
        reachable: response.statusCode != null && response.statusCode! < 400,
        message: 'Connected (${response.statusCode})',
        modelVersion: version,
        latencyMs: sw.elapsedMilliseconds,
      );
    } on DioException catch (e) {
      sw.stop();
      return BackendHealthStatus(
        reachable: false,
        message: mapDioError(e),
        latencyMs: sw.elapsedMilliseconds,
      );
    }
  }

  static String mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'Connection timed out. Check your network and server URL.';
      case DioExceptionType.connectionError:
        return 'Unable to reach the server. Verify the URL and internet connection.';
      case DioExceptionType.cancel:
        return 'Request cancelled.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final data = error.response?.data;
        if (data is Map && data['message'] != null) {
          return data['message'].toString();
        }
        if (data is Map && data['error'] is Map && data['error']['message'] != null) {
          return data['error']['message'].toString();
        }
        if (status == 401 || status == 403) {
          return 'Authentication failed (HTTP $status). Check your credentials or API key.';
        }
        if (status == 404) {
          return 'Endpoint or model not found (HTTP 404).';
        }
        if (status == 429) {
          return 'Rate limit exceeded (HTTP 429). Please wait and try again.';
        }
        return 'Server returned an error (HTTP ${status ?? 'unknown'}).';
      case DioExceptionType.badCertificate:
        return 'SSL/TLS certificate verification failed.';
      case DioExceptionType.unknown:
        return error.message ?? 'An unexpected network error occurred.';
    }
  }
}
