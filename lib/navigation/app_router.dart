import 'package:go_router/go_router.dart';

import '../screens/about_screen.dart';
import '../screens/analysis_loading_screen.dart';
import '../screens/analysis_results_screen.dart';
import '../screens/detailed_report_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/home_dashboard_screen.dart';
import '../screens/image_upload_screen.dart';
import '../screens/login_screen.dart';
import '../screens/medical_history_screen.dart';
import '../screens/module_selection_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/retinal_capture_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/user_profile_screen.dart';
import '../types/analysis_models.dart';
import 'app_routes.dart';

/// Application [GoRouter] configuration covering all 16 screens.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const HomeDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.capture,
        builder: (context, state) => const RetinalCaptureScreen(),
      ),
      GoRoute(
        path: AppRoutes.upload,
        builder: (context, state) => const ImageUploadScreen(),
      ),
      GoRoute(
        path: AppRoutes.modules,
        builder: (context, state) => const ModuleSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const AnalysisLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.results,
        builder: (context, state) => const AnalysisResultsScreen(),
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const MedicalHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.report,
        builder: (context, state) {
          final record = state.extra is AnalysisResult
              ? state.extra as AnalysisResult
              : null;
          return DetailedReportScreen(record: record);
        },
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const UserProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const AboutScreen(),
      ),
    ],
  );
}
