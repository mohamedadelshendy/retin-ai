import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:retin_ai/constants/app_constants.dart';
import 'package:retin_ai/context/app_state.dart';
import 'package:retin_ai/main.dart';
import 'package:retin_ai/navigation/app_routes.dart';
import 'package:retin_ai/services/analysis_history_service.dart';
import 'package:retin_ai/api/api_client.dart';
import 'package:retin_ai/services/secure_storage_service.dart';
import 'package:retin_ai/types/ai_module.dart';
import 'package:retin_ai/types/analysis_models.dart';
import 'package:retin_ai/types/user_model.dart';
import 'package:retin_ai/utils/validators.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen renders RetinAI branding and medical disclaimer',
      (WidgetTester tester) async {
    final state = AppState()..initialized = true;
    await tester.pumpWidget(RetinAiApp(appState: state));
    await tester.pump(const Duration(milliseconds: 750));

    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text(AppConstants.medicalDisclaimer), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  group('Validators', () {
    test('validates email addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('clinician@retinai.org'), isNull);
    });

    test('validates password length', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('StrongPass123'), isNull);
    });

    test('validates optional URLs', () {
      expect(Validators.optionalUrl(''), isNull);
      expect(Validators.optionalUrl('ftp://bad.host'), isNotNull);
      expect(Validators.optionalUrl('https://api.retinai.org'), isNull);
    });
  });

  group('Clinical safety and modules', () {
    test('has 3 independent modules with non-measurement notes', () {
      expect(AiModule.values.length, 3);
      expect(AiModule.hypertension.clinicalLimitationNote, contains('mmHg'));
      expect(AiModule.anaemia.clinicalLimitationNote, contains('g/dL'));
      expect(AppConstants.drGrades.length, 5);
    });

    test('returns Model Not Available when unconfigured and demo mode is off',
        () async {
      final state = AppState();
      const prefs = AppPreferences(
        demonstrationMode: false,
        sendImagesToServer: true,
        backendBaseUrl: '',
        useGeminiFallback: false,
      );
      const payload = RetinalImagePayload(
        originalPath: '/tmp/nonexistent.png',
        fileName: 'fundus.png',
        origin: ImageSourceOrigin.upload,
        originalQuality: ImageQualityReport(
          passed: true,
          scorePercent: 90,
          widthPx: 512,
          heightPx: 512,
          fileSizeBytes: 1024,
          summary: 'OK',
        ),
      );

      final result = await state.drService.analyze(
        payload: payload,
        preferences: prefs,
        userId: 'user_1',
      );

      expect(result.status, AnalysisStatus.modelUnavailable);
      expect(result.category, 'Model Not Available');
      expect(result.confidencePercent, isNull);
      expect(result.grade, isNull);
    });

    test('filters and sorts history records accurately', () {
      final historyService = AnalysisHistoryService(
        apiClient: ApiClient(secureStorage: SecureStorageService()),
      );
      final older = AnalysisResult(
        id: '1',
        userId: 'u1',
        module: AiModule.diabeticRetinopathy,
        status: AnalysisStatus.success,
        category: 'No apparent DR',
        explanation: 'Test',
        analysedAt: DateTime(2026, 11, 1),
        sourceOrigin: ImageSourceOrigin.upload,
      );
      final newer = AnalysisResult(
        id: '2',
        userId: 'u1',
        module: AiModule.hypertension,
        status: AnalysisStatus.success,
        category: 'No apparent hypertensive features',
        explanation: 'Test',
        analysedAt: DateTime(2026, 12, 1),
        sourceOrigin: ImageSourceOrigin.camera,
      );

      final sorted = historyService.filterAndSort([older, newer]);
      expect(sorted.first.id, '2');

      final filtered = historyService.filterAndSort(
        [older, newer],
        moduleFilter: AiModule.diabeticRetinopathy,
      );
      expect(filtered.length, 1);
      expect(filtered.first.id, '1');
    });

    test('has direct on-device preferences and persists last route',
        () async {
      expect(const AppPreferences().sendImagesToServer, isTrue);

      final state = AppState();
      await state.recordVisitedRoute(AppRoutes.splash);
      expect(state.lastRoute, AppRoutes.dashboard);

      await state.recordVisitedRoute(AppRoutes.history);
      expect(state.lastRoute, AppRoutes.history);
    });

    test('parses Gemini generateContent response without dynamic firstOrNull',
        () {
      final state = AppState();
      const payload = RetinalImagePayload(
        originalPath: '/tmp/fundus.png',
        fileName: 'fundus.png',
        origin: ImageSourceOrigin.camera,
        originalQuality: ImageQualityReport(
          passed: true,
          scorePercent: 92,
          widthPx: 512,
          heightPx: 512,
          fileSizeBytes: 2048,
          summary: 'OK',
        ),
      );

      final rawResponse = <String, dynamic>{
        'candidates': <dynamic>[
          <String, dynamic>{
            'content': <String, dynamic>{
              'parts': <dynamic>[
                <String, dynamic>{
                  'text':
                      '{"modelAvailable":false,"explanation":"Not a retinal fundus image."}',
                },
              ],
            },
          },
        ],
      };

      final result = state.geminiService.parseGeminiResponse(
        rawResponse,
        module: AiModule.diabeticRetinopathy,
        payload: payload,
        modelId: 'gemini-3.5-flash-lite',
        userId: 'local_screening_user',
      );

      expect(result.status, AnalysisStatus.modelUnavailable);
      expect(result.explanation, contains('Not a retinal fundus image'));
    });
  });
}
