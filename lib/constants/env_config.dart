/// Build-time environment configuration via `--dart-define`.
///
/// Secrets should be injected at build/run time using `--dart-define` or
/// configured securely at runtime in Settings (stored in `flutter_secure_storage`)
/// rather than committed to source control.
class EnvConfig {
  EnvConfig._();

  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: '',
  );

  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static const String drEndpointPath = String.fromEnvironment(
    'DR_ENDPOINT_PATH',
    defaultValue: '/api/v1/analyze/diabetic-retinopathy',
  );

  static const String hypertensionEndpointPath = String.fromEnvironment(
    'HYPERTENSION_ENDPOINT_PATH',
    defaultValue: '/api/v1/analyze/hypertension',
  );

  static const String anaemiaEndpointPath = String.fromEnvironment(
    'ANAEMIA_ENDPOINT_PATH',
    defaultValue: '/api/v1/analyze/anaemia',
  );
}
