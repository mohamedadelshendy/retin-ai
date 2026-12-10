/// Generic wrapper for service / API responses.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    this.data,
    this.message,
    this.statusCode,
  });

  final bool success;
  final T? data;
  final String? message;
  final int? statusCode;

  factory ApiResponse.ok(T data, {String? message, int? statusCode}) =>
      ApiResponse(
        success: true,
        data: data,
        message: message,
        statusCode: statusCode,
      );

  factory ApiResponse.fail(String message, {int? statusCode}) => ApiResponse(
        success: false,
        message: message,
        statusCode: statusCode,
      );
}

/// Health / connectivity status for the configured backend or Gemini AI layer.
class BackendHealthStatus {
  const BackendHealthStatus({
    required this.reachable,
    required this.message,
    this.modelVersion,
    this.latencyMs,
  });

  final bool reachable;
  final String message;
  final String? modelVersion;
  final int? latencyMs;
}
