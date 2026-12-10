import 'package:shared_preferences/shared_preferences.dart';

import '../constants/env_config.dart';
import '../types/user_model.dart';

/// Persists non-sensitive user preferences via [SharedPreferences].
class PreferencesService {
  static const _kOnboarding = 'retinai_onboarding_done';
  static const _kDemoMode = 'retinai_demo_mode';
  static const _kSendImages = 'retinai_send_images';
  static const _kSaveHistory = 'retinai_save_history';
  static const _kNotifications = 'retinai_notifications';
  static const _kLanguage = 'retinai_language';
  static const _kDarkMode = 'retinai_dark_mode';
  static const _kBackendBaseUrl = 'retinai_backend_base_url';
  static const _kGeminiModel = 'retinai_gemini_model';
  static const _kUseGeminiFallback = 'retinai_use_gemini_fallback';

  Future<AppPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppPreferences(
      hasCompletedOnboarding: prefs.getBool(_kOnboarding) ?? false,
      demonstrationMode: prefs.getBool(_kDemoMode) ?? false,
      sendImagesToServer: prefs.getBool(_kSendImages) ?? false,
      saveAnalysisHistory: prefs.getBool(_kSaveHistory) ?? true,
      notificationsEnabled: prefs.getBool(_kNotifications) ?? true,
      languageCode: prefs.getString(_kLanguage) ?? 'en',
      darkMode: prefs.getBool(_kDarkMode) ?? true,
      backendBaseUrl:
          prefs.getString(_kBackendBaseUrl) ?? EnvConfig.backendBaseUrl,
      geminiModel: prefs.getString(_kGeminiModel) ?? EnvConfig.geminiModel,
      useGeminiFallback: prefs.getBool(_kUseGeminiFallback) ?? true,
    );
  }

  Future<void> save(AppPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setBool(_kOnboarding, value.hasCompletedOnboarding),
      prefs.setBool(_kDemoMode, value.demonstrationMode),
      prefs.setBool(_kSendImages, value.sendImagesToServer),
      prefs.setBool(_kSaveHistory, value.saveAnalysisHistory),
      prefs.setBool(_kNotifications, value.notificationsEnabled),
      prefs.setString(_kLanguage, value.languageCode),
      prefs.setBool(_kDarkMode, value.darkMode),
      prefs.setString(_kBackendBaseUrl, value.backendBaseUrl.trim()),
      prefs.setString(_kGeminiModel, value.geminiModel.trim()),
      prefs.setBool(_kUseGeminiFallback, value.useGeminiFallback),
    ]);
  }
}
