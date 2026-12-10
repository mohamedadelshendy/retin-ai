import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../components/medical_disclaimer_banner.dart';
import '../constants/app_constants.dart';
import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';

/// 2. Interactive Onboarding Screens introducing modules, optical hardware,
/// and clinical screening boundaries.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  static const _pages = [
    _OnboardingPageData(
      icon: Icons.remove_red_eye_outlined,
      accent: AppTheme.medicalBlue,
      title: 'Three Independent AI Screening Modules',
      body:
          'Screen retinal fundus images for Diabetic Retinopathy (ICDR grades '
          '0–4), Hypertension-related vascular indicators, and Anaemia-related '
          'retinal indicators — each cleanly separated.',
    ),
    _OnboardingPageData(
      icon: Icons.camera_alt_outlined,
      accent: AppTheme.cyanAccent,
      title: 'Optical Fundus Hardware & Quality Gate',
      body: AppConstants.opticalHardwareNotice,
    ),
    _OnboardingPageData(
      icon: Icons.shield_outlined,
      accent: AppTheme.tealAccent,
      title: 'Privacy & Screening Support Only',
      body:
          'Images stay on your device unless you enable transmission in '
          'Settings. RetinAI never fabricates measurements like blood pressure '
          '(mmHg) or haemoglobin (g/dL).',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final appState = context.read<AppState>();
    await appState.completeOnboarding();
    if (!mounted) return;
    context.go(appState.session != null ? AppRoutes.dashboard : AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _pageIndex == _pages.length - 1;

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text('Skip'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  itemBuilder: (context, index) {
                    final item = _pages[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: item.accent.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: item.accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Icon(item.icon, size: 42, color: item.accent),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          item.body,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const MedicalDisclaimerBanner(compact: true),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _pageIndex == i ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _pageIndex == i
                            ? AppTheme.medicalBlue
                            : AppTheme.navyBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (isLast) {
                      _finish();
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  child: Text(isLast ? 'Continue to RetinAI' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;
}
