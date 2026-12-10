import 'package:dio/dio.dart';

import '../constants/env_config.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/user_model.dart';
import 'module_analysis_helper.dart';

/// Independent service for Diabetic Retinopathy screening (ICDR grades 0–4).
class DrAnalysisService {
  DrAnalysisService({required ModuleAnalysisHelper helper}) : _helper = helper;

  final ModuleAnalysisHelper _helper;

  Future<AnalysisResult> analyze({
    required RetinalImagePayload payload,
    required AppPreferences preferences,
    required String userId,
    void Function(int sent, int total)? onUploadProgress,
    CancelToken? cancelToken,
  }) {
    return _helper.execute(
      module: AiModule.diabeticRetinopathy,
      endpointPath: EnvConfig.drEndpointPath,
      payload: payload,
      preferences: preferences,
      userId: userId,
      onUploadProgress: onUploadProgress,
      cancelToken: cancelToken,
      buildSampleResult: () => AnalysisResult(
        id: 'sample_dr_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        module: AiModule.diabeticRetinopathy,
        status: AnalysisStatus.success,
        category: 'Moderate non-proliferative diabetic retinopathy',
        grade: 2,
        confidencePercent: 72,
        explanation:
            'Sample value, drawn for the interface. It is not a model '
            'probability or clinical evaluation.',
        indicators: const [
          'Sample illustration · no photograph was analysed',
        ],
        nextStep: 'Sample data — no next step applies.',
        analysedAt: DateTime.now(),
        sourceOrigin: payload.origin,
        modelName: 'Sample data (no model run)',
        imageQualityLabel: payload.activeQuality.summary,
        imagePath: payload.activePath,
        isSampleData: true,
      ),
    );
  }
}
