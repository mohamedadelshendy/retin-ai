import 'package:dio/dio.dart';

import '../constants/env_config.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/user_model.dart';
import 'module_analysis_helper.dart';

/// Independent service for Hypertension-Related Retinal Indicators.
class HypertensionAnalysisService {
  HypertensionAnalysisService({required ModuleAnalysisHelper helper})
      : _helper = helper;

  final ModuleAnalysisHelper _helper;

  Future<AnalysisResult> analyze({
    required RetinalImagePayload payload,
    required AppPreferences preferences,
    required String userId,
    void Function(int sent, int total)? onUploadProgress,
    CancelToken? cancelToken,
  }) {
    return _helper.execute(
      module: AiModule.hypertension,
      endpointPath: EnvConfig.hypertensionEndpointPath,
      payload: payload,
      preferences: preferences,
      userId: userId,
      onUploadProgress: onUploadProgress,
      cancelToken: cancelToken,
      buildSampleResult: () => AnalysisResult(
        id: 'sample_htn_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        module: AiModule.hypertension,
        status: AnalysisStatus.success,
        category: 'Mild arteriolar narrowing indicators (Sample)',
        confidencePercent: 68,
        explanation:
            'Sample value, drawn for the interface. RetinAI never measures '
            'blood pressure in mmHg from a retinal photograph.',
        indicators: const [
          'Sample illustration · arteriolar calibre reference',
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
