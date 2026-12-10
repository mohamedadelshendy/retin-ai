import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../components/medical_disclaimer_banner.dart';
import '../components/retinai_logo.dart';
import '../constants/app_constants.dart';
import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';

/// 1. Splash Screen with RetinAI identity, disclaimer, and Start action.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final appState = context.read<AppState>();
      await appState.initialize();
      if (!mounted) return;
      if (appState.preferences.hasCompletedOnboarding) {
        context.go(appState.lastRoute);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleStart() {
    final appState = context.read<AppState>();
    if (!appState.preferences.hasCompletedOnboarding) {
      context.go(AppRoutes.onboarding);
      return;
    }
    context.go(appState.lastRoute);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.9,
            colors: [
              AppTheme.medicalBlue.withValues(alpha: 0.16),
              AppTheme.navyBackground,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: FadeTransition(
              opacity: _fadeIn,
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const RetinAiLogo(size: 76),
                  const SizedBox(height: 8),
                  Text(
                    AppConstants.tagline,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.cyanAccent,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppConstants.subtitle,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const Spacer(flex: 3),
                  const MedicalDisclaimerBanner(compact: true),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: appState.initialized ? _handleStart : null,
                      child: appState.initialized
                          ? const Text('Start')
                          : const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Version ${AppConstants.appVersion} · ${AppConstants.buildChannel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
