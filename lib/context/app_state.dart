import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../navigation/app_routes.dart';
import '../services/anaemia_analysis_service.dart';
import '../services/analysis_history_service.dart';
import '../services/auth_service.dart';
import '../services/dr_analysis_service.dart';
import '../services/gemini_ai_service.dart';
import '../services/hypertension_analysis_service.dart';
import '../services/module_analysis_helper.dart';
import '../services/preferences_service.dart';
import '../services/secure_storage_service.dart';
import '../services/user_profile_service.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../types/api_models.dart';
import '../types/user_model.dart';

/// Central application state exposed via [ChangeNotifier].
class AppState extends ChangeNotifier {
  AppState({
    SecureStorageService? secureStorage,
    PreferencesService? preferencesService,
  })  : secureStorage = secureStorage ?? SecureStorageService(),
        _preferencesService = preferencesService ?? PreferencesService() {
    apiClient = ApiClient(secureStorage: this.secureStorage);
    authService = AuthService(
      apiClient: apiClient,
      secureStorage: this.secureStorage,
    );
    profileService = UserProfileService(apiClient: apiClient);
    geminiService = GeminiAiService(
      apiClient: apiClient,
      secureStorage: this.secureStorage,
    );
    final helper = ModuleAnalysisHelper(
      apiClient: apiClient,
      geminiAiService: geminiService,
    );
    drService = DrAnalysisService(helper: helper);
    hypertensionService = HypertensionAnalysisService(helper: helper);
    anaemiaService = AnaemiaAnalysisService(helper: helper);
    historyService = AnalysisHistoryService(apiClient: apiClient);
  }

  final SecureStorageService secureStorage;
  final PreferencesService _preferencesService;

  late final ApiClient apiClient;
  late final AuthService authService;
  late final UserProfileService profileService;
  late final GeminiAiService geminiService;
  late final DrAnalysisService drService;
  late final HypertensionAnalysisService hypertensionService;
  late final AnaemiaAnalysisService anaemiaService;
  late final AnalysisHistoryService historyService;

  bool initialized = false;
  AppPreferences preferences = const AppPreferences();
  AuthSession? session;
  AiModule selectedModule = AiModule.diabeticRetinopathy;
  String lastRoute = AppRoutes.dashboard;
  RetinalImagePayload? currentImage;
  AnalysisResult? latestResult;
  List<AnalysisResult> history = [];

  double uploadProgress = 0;
  bool isAnalyzing = false;
  CancelToken? _activeCancelToken;
  bool hasGeminiKeyConfigured = false;

  String get activeUserId => session?.user.id ?? 'local_screening_user';

  bool get isModelConfigured {
    if (preferences.demonstrationMode) return true;
    if (preferences.backendBaseUrl.trim().isNotEmpty) return true;
    if (preferences.useGeminiFallback && hasGeminiKeyConfigured) return true;
    return false;
  }

  String get modelStatusSummary {
    if (preferences.demonstrationMode) {
      return 'Demonstration mode (sample data)';
    }
    if (preferences.backendBaseUrl.trim().isNotEmpty) {
      return preferences.backendBaseUrl.trim();
    }
    if (preferences.useGeminiFallback && hasGeminiKeyConfigured) {
      return 'Gemini (${preferences.geminiModel})';
    }
    return 'No model server configured';
  }

  Future<void> initialize() async {
    if (initialized) return;
    preferences = await _preferencesService.load();
    hasGeminiKeyConfigured =
        (await secureStorage.getGeminiApiKey()).isNotEmpty;

    final savedModuleId = await _preferencesService.loadSelectedModuleId();
    if (savedModuleId != null) {
      selectedModule = AiModule.fromId(savedModuleId);
    }

    final savedRoute = await _preferencesService.loadLastRoute();
    if (savedRoute != null && savedRoute.isNotEmpty) {
      lastRoute = savedRoute;
    }

    final localProfile = await _preferencesService.loadLocalProfile();
    session = AuthSession(
      user: localProfile ??
          const UserProfile(
            id: 'local_screening_user',
            fullName: 'RetinAI User',
            email: 'device@retinai.local',
            role: 'On-Device Screening',
          ),
      isAuthenticated: true,
      isGuestLocalMode: true,
    );

    await reloadHistory();
    if (latestResult == null && history.isNotEmpty) {
      latestResult = history.first;
    }
    initialized = true;
    notifyListeners();
  }

  Future<void> updatePreferences(AppPreferences next) async {
    preferences = next;
    await _preferencesService.save(next);
    hasGeminiKeyConfigured =
        (await secureStorage.getGeminiApiKey()).isNotEmpty;
    notifyListeners();
  }

  Future<void> refreshSecretStatus() async {
    hasGeminiKeyConfigured =
        (await secureStorage.getGeminiApiKey()).isNotEmpty;
    notifyListeners();
  }

  void setSelectedModule(AiModule module) {
    selectedModule = module;
    _preferencesService.saveSelectedModuleId(module.id);
    notifyListeners();
  }

  Future<void> recordVisitedRoute(String route) async {
    const ignoredRoutes = {
      AppRoutes.splash,
      AppRoutes.onboarding,
      AppRoutes.loading,
      AppRoutes.login,
      AppRoutes.signUp,
      AppRoutes.forgotPassword,
      AppRoutes.report,
    };
    if (ignoredRoutes.contains(route)) return;
    if (lastRoute == route) return;
    lastRoute = route;
    await _preferencesService.saveLastRoute(route);
  }

  void setCurrentImage(RetinalImagePayload? payload) {
    currentImage = payload;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await updatePreferences(
      preferences.copyWith(hasCompletedOnboarding: true),
    );
  }

  void enterLocalScreeningMode() {
    session = const AuthSession(
      user: UserProfile(
        id: 'local_screening_user',
        fullName: 'Local Screening User',
        email: 'local@retinai.device',
        role: 'Local Screening Mode',
      ),
      isAuthenticated: false,
      isGuestLocalMode: true,
    );
    reloadHistory();
    notifyListeners();
  }

  Future<ApiResponse<AuthSession>> login(String email, String password) async {
    final res = await authService.login(
      backendBaseUrl: preferences.backendBaseUrl,
      email: email,
      password: password,
    );
    if (res.success && res.data != null) {
      session = res.data;
      await reloadHistory();
      notifyListeners();
    }
    return res;
  }

  Future<ApiResponse<AuthSession>> signUp({
    required String fullName,
    required String email,
    required String password,
    String? organization,
  }) async {
    final res = await authService.signUp(
      backendBaseUrl: preferences.backendBaseUrl,
      fullName: fullName,
      email: email,
      password: password,
      organization: organization,
    );
    if (res.success && res.data != null) {
      session = res.data;
      await reloadHistory();
      notifyListeners();
    }
    return res;
  }

  Future<void> logout() async {
    await authService.logout(backendBaseUrl: preferences.backendBaseUrl);
    session = null;
    history = [];
    latestResult = null;
    notifyListeners();
  }

  Future<ApiResponse<UserProfile>> updateUserProfile(
    UserProfile updated,
  ) async {
    if (preferences.backendBaseUrl.trim().isEmpty) {
      await _preferencesService.saveLocalProfile(updated);
      session = AuthSession(
        user: updated,
        isAuthenticated: true,
        isGuestLocalMode: true,
      );
      notifyListeners();
      return ApiResponse.ok(updated, message: 'Profile saved on device.');
    }

    final res = await profileService.updateProfile(
      backendBaseUrl: preferences.backendBaseUrl,
      updated: updated,
    );
    if (res.success && res.data != null && session != null) {
      await _preferencesService.saveLocalProfile(res.data!);
      session = AuthSession(
        user: res.data!,
        isAuthenticated: session!.isAuthenticated,
        isGuestLocalMode: session!.isGuestLocalMode,
      );
      notifyListeners();
    }
    return res;
  }

  Future<AnalysisResult> runCurrentAnalysis() async {
    final payload = currentImage;
    if (payload == null) {
      throw StateError('No retinal image selected.');
    }

    isAnalyzing = true;
    uploadProgress = 0;
    _activeCancelToken = CancelToken();
    notifyListeners();

    void onProgress(int sent, int total) {
      if (total > 0) {
        uploadProgress = (sent / total).clamp(0.0, 1.0);
        notifyListeners();
      }
    }

    try {
      final AnalysisResult result;
      switch (selectedModule) {
        case AiModule.diabeticRetinopathy:
          result = await drService.analyze(
            payload: payload,
            preferences: preferences,
            userId: activeUserId,
            onUploadProgress: onProgress,
            cancelToken: _activeCancelToken,
          );
          break;
        case AiModule.hypertension:
          result = await hypertensionService.analyze(
            payload: payload,
            preferences: preferences,
            userId: activeUserId,
            onUploadProgress: onProgress,
            cancelToken: _activeCancelToken,
          );
          break;
        case AiModule.anaemia:
          result = await anaemiaService.analyze(
            payload: payload,
            preferences: preferences,
            userId: activeUserId,
            onUploadProgress: onProgress,
            cancelToken: _activeCancelToken,
          );
          break;
      }

      latestResult = result;
      if (preferences.saveAnalysisHistory &&
          result.status == AnalysisStatus.success) {
        await historyService.saveRecord(
          userId: activeUserId,
          record: result,
          backendBaseUrl: preferences.backendBaseUrl,
        );
        await reloadHistory();
      }
      return result;
    } finally {
      isAnalyzing = false;
      _activeCancelToken = null;
      notifyListeners();
    }
  }

  void cancelActiveAnalysis() {
    _activeCancelToken?.cancel('Cancelled by user.');
  }

  Future<void> saveResultToHistory(AnalysisResult result) async {
    await historyService.saveRecord(
      userId: activeUserId,
      record: result,
      backendBaseUrl: preferences.backendBaseUrl,
    );
    await reloadHistory();
  }

  Future<void> reloadHistory() async {
    history = await historyService.loadHistory(
      userId: activeUserId,
      backendBaseUrl: preferences.backendBaseUrl,
    );
    notifyListeners();
  }

  Future<void> deleteHistoryRecord(String id) async {
    await historyService.deleteRecord(
      userId: activeUserId,
      recordId: id,
      backendBaseUrl: preferences.backendBaseUrl,
    );
    await reloadHistory();
  }

  Future<void> clearAllHistory() async {
    await historyService.clearHistory(userId: activeUserId);
    history = [];
    notifyListeners();
  }
}
