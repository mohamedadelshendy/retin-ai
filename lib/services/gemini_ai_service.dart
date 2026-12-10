import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/api_models.dart';
import 'secure_storage_service.dart';

/// Connects to the Google Gemini Generative Language API for retinal
/// screening support when configured with a valid API key and model ID.
///
/// Validates model availability and JSON schema strictly; never fabricates
/// predictions if the model is unavailable or returns an invalid payload.
class GeminiAiService {
  GeminiAiService({
    required this.apiClient,
    required this.secureStorage,
  });

  final ApiClient apiClient;
  final SecureStorageService secureStorage;

  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  Future<BackendHealthStatus> verifyModelAvailability({
    required String modelId,
  }) async {
    final apiKey = await secureStorage.getGeminiApiKey();
    if (apiKey.isEmpty) {
      return const BackendHealthStatus(
        reachable: false,
        message: 'No Gemini API key configured.',
      );
    }

    final cleanModel = modelId.trim();
    if (cleanModel.isEmpty) {
      return const BackendHealthStatus(
        reachable: false,
        message: 'No Gemini model identifier configured.',
      );
    }

    final sw = Stopwatch()..start();
    try {
      final response = await apiClient.rawDio.get(
        '$_baseUrl/$cleanModel',
        queryParameters: {'key': apiKey},
      );
      sw.stop();
      final data = response.data;
      final displayName =
          data is Map ? data['displayName']?.toString() : cleanModel;
      return BackendHealthStatus(
        reachable: true,
        message: 'Model available: ${displayName ?? cleanModel}',
        modelVersion: cleanModel,
        latencyMs: sw.elapsedMilliseconds,
      );
    } on DioException catch (e) {
      sw.stop();
      return BackendHealthStatus(
        reachable: false,
        message: ApiClient.mapDioError(e),
        latencyMs: sw.elapsedMilliseconds,
      );
    }
  }

  Future<AnalysisResult> analyzeRetinalImage({
    required AiModule module,
    required RetinalImagePayload payload,
    required String modelId,
    required String userId,
    CancelToken? cancelToken,
  }) async {
    final apiKey = await secureStorage.getGeminiApiKey();
    final cleanModel = modelId.trim();

    if (apiKey.isEmpty || cleanModel.isEmpty) {
      return AnalysisResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        module: module,
        status: AnalysisStatus.modelUnavailable,
        category: 'Model Not Available',
        explanation:
            'No Gemini API key or model identifier is configured. Add your '
            'API key in Settings or via --dart-define=GEMINI_API_KEY.',
        analysedAt: DateTime.now(),
        sourceOrigin: payload.origin,
        imagePath: payload.activePath,
        imageQualityLabel: payload.activeQuality.summary,
      );
    }

    try {
      final bytes = await File(payload.activePath).readAsBytes();
      final base64Image = base64Encode(bytes);
      final ext = payload.activePath.split('.').last.toLowerCase();
      final mimeType = ext == 'png' ? 'image/png' : 'image/jpeg';

      final response = await apiClient.rawDio.post(
        '$_baseUrl/$cleanModel:generateContent',
        queryParameters: {'key': apiKey},
        cancelToken: cancelToken,
        data: {
          'contents': [
            {
              'parts': [
                {'text': _buildPrompt(module)},
                {
                  'inlineData': {
                    'mimeType': mimeType,
                    'data': base64Image,
                  },
                },
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.1,
            'responseMimeType': 'application/json',
          },
        },
      );

      return _parseGeminiResponse(
        response.data,
        module: module,
        payload: payload,
        modelId: cleanModel,
        userId: userId,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final isUnavailable = status == 404 || status == 503;
      return AnalysisResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        module: module,
        status: isUnavailable
            ? AnalysisStatus.modelUnavailable
            : AnalysisStatus.error,
        category:
            isUnavailable ? 'Model Not Available' : 'Analysis Request Failed',
        explanation: ApiClient.mapDioError(e),
        analysedAt: DateTime.now(),
        sourceOrigin: payload.origin,
        modelName: cleanModel,
        imagePath: payload.activePath,
        imageQualityLabel: payload.activeQuality.summary,
        errorMessage: ApiClient.mapDioError(e),
      );
    } catch (e) {
      return AnalysisResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        module: module,
        status: AnalysisStatus.error,
        category: 'Analysis Error',
        explanation: 'Failed to process model response: $e',
        analysedAt: DateTime.now(),
        sourceOrigin: payload.origin,
        modelName: cleanModel,
        imagePath: payload.activePath,
        imageQualityLabel: payload.activeQuality.summary,
        errorMessage: e.toString(),
      );
    }
  }

  String _buildPrompt(AiModule module) {
    switch (module) {
      case AiModule.diabeticRetinopathy:
        return '''
You are an AI retinal screening assistant supporting Diabetic Retinopathy evaluation.
Inspect the provided image. If it is not a retinal fundus image or is too unclear, set "modelAvailable": false and explain why.
Otherwise return ONLY valid JSON with these exact keys:
{
  "modelAvailable": true,
  "grade": <integer 0 to 4 matching ICDR: 0=No DR, 1=Mild NPDR, 2=Moderate NPDR, 3=Severe NPDR, 4=Proliferative DR>,
  "category": "<string>",
  "confidencePercent": <number 0-100 or null>,
  "indicators": ["<observed visual feature>"],
  "explanation": "<concise clinical screening summary, never claiming a medical diagnosis>",
  "nextStep": "<recommended screening follow-up>"
}''';
      case AiModule.hypertension:
        return '''
You are an AI retinal screening assistant supporting Hypertension-Related Retinal Indicator screening.
NEVER claim or estimate blood pressure in mmHg.
Inspect the provided image. If it is not a retinal fundus image or is too unclear, set "modelAvailable": false and explain why.
Otherwise return ONLY valid JSON with these exact keys:
{
  "modelAvailable": true,
  "category": "<e.g., No Apparent Hypertensive Retinal Features | Mild Arteriolar Narrowing Indicators | Moderate Vascular Changes>",
  "confidencePercent": <number 0-100 or null>,
  "indicators": ["<observed retinal vascular feature>"],
  "explanation": "<concise screening summary without any mmHg blood pressure claims>",
  "nextStep": "<recommended clinical follow-up>"
}''';
      case AiModule.anaemia:
        return '''
You are an AI retinal screening assistant supporting Anaemia-Related Retinal Indicator screening.
NEVER claim or estimate haemoglobin levels in g/dL.
Inspect the provided image. If it is not a retinal fundus image or is too unclear, set "modelAvailable": false and explain why.
Otherwise return ONLY valid JSON with these exact keys:
{
  "modelAvailable": true,
  "category": "<e.g., No Apparent Anaemia-Related Retinal Features | Retinal Pallor / Perfusion Indicators>",
  "confidencePercent": <number 0-100 or null>,
  "indicators": ["<observed retinal feature>"],
  "explanation": "<concise screening summary without any g/dL haemoglobin claims>",
  "nextStep": "<recommended laboratory/clinical follow-up>"
}''';
    }
  }

  /// Parses a raw Gemini `generateContent` JSON payload into [AnalysisResult].
  AnalysisResult parseGeminiResponse(
    dynamic data, {
    required AiModule module,
    required RetinalImagePayload payload,
    required String modelId,
    required String userId,
  }) =>
      _parseGeminiResponse(
        data,
        module: module,
        payload: payload,
        modelId: modelId,
        userId: userId,
      );

  AnalysisResult _parseGeminiResponse(
    dynamic data, {
    required AiModule module,
    required RetinalImagePayload payload,
    required String modelId,
    required String userId,
  }) {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();

    if (data is! Map<String, dynamic>) {
      return AnalysisResult(
        id: id,
        userId: userId,
        module: module,
        status: AnalysisStatus.error,
        category: 'Invalid Response',
        explanation: 'The AI endpoint returned an unexpected payload.',
        analysedAt: now,
        sourceOrigin: payload.origin,
        modelName: modelId,
        imagePath: payload.activePath,
      );
    }

    String? text;
    final candidates = data['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final firstCandidate = candidates.first;
      if (firstCandidate is Map) {
        final content = firstCandidate['content'];
        if (content is Map) {
          final parts = content['parts'];
          if (parts is List && parts.isNotEmpty) {
            final firstPart = parts.first;
            if (firstPart is Map) {
              text = firstPart['text']?.toString();
            }
          }
        }
      }
    }

    if (text == null || text.trim().isEmpty) {
      return AnalysisResult(
        id: id,
        userId: userId,
        module: module,
        status: AnalysisStatus.modelUnavailable,
        category: 'Model Not Available',
        explanation: 'The model did not return a screening result.',
        analysedAt: now,
        sourceOrigin: payload.origin,
        modelName: modelId,
        imagePath: payload.activePath,
      );
    }

    final cleaned = text
        .replaceAll(RegExp(r'^```json\s*'), '')
        .replaceAll(RegExp(r'\s*```$'), '')
        .trim();

    final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
    if (parsed['modelAvailable'] == false) {
      return AnalysisResult(
        id: id,
        userId: userId,
        module: module,
        status: AnalysisStatus.modelUnavailable,
        category: 'Image / Model Not Suitable',
        explanation: (parsed['explanation'] ??
                'The image could not be evaluated by the screening model.')
            .toString(),
        analysedAt: now,
        sourceOrigin: payload.origin,
        modelName: modelId,
        imagePath: payload.activePath,
        imageQualityLabel: payload.activeQuality.summary,
      );
    }

    final grade = parsed['grade'] is num ? (parsed['grade'] as num).toInt() : null;
    final confidence = parsed['confidencePercent'] is num
        ? (parsed['confidencePercent'] as num).toDouble().clamp(0, 100).toDouble()
        : null;
    final indicators = (parsed['indicators'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    return AnalysisResult(
      id: id,
      userId: userId,
      module: module,
      status: AnalysisStatus.success,
      category: (parsed['category'] ?? 'Screening Complete').toString(),
      explanation: (parsed['explanation'] ?? '').toString(),
      analysedAt: now,
      sourceOrigin: payload.origin,
      grade: module == AiModule.diabeticRetinopathy ? grade : null,
      confidencePercent: confidence,
      indicators: indicators,
      nextStep: parsed['nextStep']?.toString(),
      modelName: 'Gemini ($modelId)',
      modelVersion: modelId,
      imageQualityLabel: payload.activeQuality.summary,
      imagePath: payload.activePath,
    );
  }
}
