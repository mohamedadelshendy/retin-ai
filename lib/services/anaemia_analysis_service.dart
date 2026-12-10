import 'package:dio/dio.dart';

import '../constants/env_config.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/user_model.dart';
import 'module_analysis_helper.dart';

/// Independent service for Anaemia-Related Retinal Indicators.
class AnaemiaAnalysisService {
  AnaemiaAnalysisService({required ModuleAnalysisHelper helper})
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
      module: AiModule.anaemia,
      endpointPath: EnvConfig.anaemiaEndpointPath,
      payload: payload,
      preferences: preferences,
      userId: userId,
      onUploadProgress: onUploadProgress,
      cancelToken: cancelToken,
      buildSampleResult: () => AnalysisResult(
        id: 'sample_anaemia_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        module: AiModule.anaemia,
        status: AnalysisStatus.success,
        category: 'Retinal pallor indicator review (Sample)',
        confidencePercent: 65,
        explanation:
            'Sample value, drawn for the interface. RetinAI never estimates '
            'haemoglobin concentration in g/dL from a photograph.',
        indicators: const [
          'Sample illustration · retinal perfusion reference',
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
