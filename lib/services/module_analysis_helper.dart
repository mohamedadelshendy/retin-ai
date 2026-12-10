import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/user_model.dart';
import 'gemini_ai_service.dart';

/// Shared execution pipeline for the three independent AI screening modules.
class ModuleAnalysisHelper {
  ModuleAnalysisHelper({
    required ApiClient apiClient,
    required GeminiAiService geminiAiService,
  })  : _apiClient = apiClient,
        _geminiAiService = geminiAiService;

  final ApiClient _apiClient;
  final GeminiAiService _geminiAiService;

  Future<AnalysisResult> execute({
    required AiModule module,
    required String endpointPath,
    required RetinalImagePayload payload,
    required AppPreferences preferences,
    required String userId,
    required AnalysisResult Function() buildSampleResult,
    void Function(int sent, int total)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    if (preferences.demonstrationMode) {
      return buildSampleResult();
    }

    if (!preferences.sendImagesToServer) {
      return AnalysisResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        module: module,
        status: AnalysisStatus.modelUnavailable,
        category: 'Image Transmission Disabled',
        explanation:
            'Sending images to a model server is off by default for privacy. '
            'Enable "Send images to the model server" in Settings after '
            'confirming patient/user consent.',
        analysedAt: DateTime.now(),
        sourceOrigin: payload.origin,
        imagePath: payload.activePath,
        imageQualityLabel: payload.activeQuality.summary,
      );
    }

    final base =
        preferences.backendBaseUrl.trim().replaceAll(RegExp(r'/$'), '');
    if (base.isNotEmpty) {
      return _callBackendEndpoint(
        url: '$base$endpointPath',
        module: module,
        payload: payload,
        userId: userId,
        onUploadProgress: onUploadProgress,
        cancelToken: cancelToken,
      );
    }

    if (preferences.useGeminiFallback) {
      return _geminiAiService.analyzeRetinalImage(
        module: module,
        payload: payload,
        modelId: preferences.geminiModel,
        userId: userId,
        cancelToken: cancelToken,
      );
    }

    return AnalysisResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      module: module,
      status: AnalysisStatus.modelUnavailable,
      category: 'Model Not Available',
      explanation:
          'No model server URL or AI key is configured for ${module.title}. '
          'Configure an endpoint in Settings to run an analysis.',
      analysedAt: DateTime.now(),
      sourceOrigin: payload.origin,
      imagePath: payload.activePath,
      imageQualityLabel: payload.activeQuality.summary,
    );
  }

  Future<AnalysisResult> _callBackendEndpoint({
    required String url,
    required AiModule module,
    required RetinalImagePayload payload,
    required String userId,
    void Function(int sent, int total)? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();

    try {
      final response = await _apiClient.postMultipartImage(
        url,
        filePath: payload.activePath,
        fileName: payload.fileName,
        fields: {'module': module.id},
        onSendProgress: onUploadProgress,
        cancelToken: cancelToken,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        return AnalysisResult(
          id: id,
          userId: userId,
          module: module,
          status: AnalysisStatus.error,
          category: 'Invalid Server Response',
          explanation: 'The backend did not return a valid JSON object.',
          analysedAt: now,
          sourceOrigin: payload.origin,
          imagePath: payload.activePath,
        );
      }

      if (data['modelAvailable'] == false) {
        return AnalysisResult(
          id: id,
          userId: userId,
          module: module,
          status: AnalysisStatus.modelUnavailable,
          category: 'Model Not Available',
          explanation: (data['message'] ??
                  'This screening module does not have a validated model '
                      'deployed on the server yet.')
              .toString(),
          analysedAt: now,
          sourceOrigin: payload.origin,
          imagePath: payload.activePath,
        );
      }

      final category = data['category']?.toString();
      if (category == null || category.isEmpty) {
        return AnalysisResult(
          id: id,
          userId: userId,
          module: module,
          status: AnalysisStatus.error,
          category: 'Incomplete Model Output',
          explanation:
              'Backend response is missing required "category" field.',
          analysedAt: now,
          sourceOrigin: payload.origin,
          imagePath: payload.activePath,
        );
      }

      return AnalysisResult(
        id: (data['id'] ?? id).toString(),
        userId: userId,
        module: module,
        status: AnalysisStatus.success,
        category: category,
        explanation: (data['explanation'] ?? '').toString(),
        analysedAt: now,
        sourceOrigin: payload.origin,
        grade: data['grade'] is num ? (data['grade'] as num).toInt() : null,
        confidencePercent: data['confidence'] is num
            ? (data['confidence'] as num).toDouble()
            : (data['confidencePercent'] is num
                ? (data['confidencePercent'] as num).toDouble()
                : null),
        indicators: (data['indicators'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        nextStep: data['nextStep']?.toString(),
        modelName: data['modelName']?.toString() ?? 'RetinAI Backend Model',
        modelVersion: data['modelVersion']?.toString(),
        imageQualityLabel: payload.activeQuality.summary,
        imagePath: payload.activePath,
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final unavailable = code == 404 || code == 501 || code == 503;
      return AnalysisResult(
        id: id,
        userId: userId,
        module: module,
        status:
            unavailable ? AnalysisStatus.modelUnavailable : AnalysisStatus.error,
        category:
            unavailable ? 'Model Not Available' : 'Analysis Request Failed',
        explanation: ApiClient.mapDioError(e),
        analysedAt: now,
        sourceOrigin: payload.origin,
        imagePath: payload.activePath,
        errorMessage: ApiClient.mapDioError(e),
      );
    }
  }
}
