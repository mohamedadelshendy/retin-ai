import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../components/retinai_logo.dart';
import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';

/// 10. Analysis Loading Screen showing upload progress and screening steps.
class AnalysisLoadingScreen extends StatefulWidget {
  const AnalysisLoadingScreen({super.key});

  @override
  State<AnalysisLoadingScreen> createState() => _AnalysisLoadingScreenState();
}

class _AnalysisLoadingScreenState extends State<AnalysisLoadingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startAnalysis());
  }

  Future<void> _startAnalysis() async {
    final appState = context.read<AppState>();
    try {
      await appState.runCurrentAnalysis();
      if (!mounted) return;
      context.pushReplacement(AppRoutes.results);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Analysis could not start: $e')),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final progress = appState.uploadProgress;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const RetinAiLogo(size: 72, showWordmark: false),
              const SizedBox(height: 24),
              Text(
                'Analysing Retinal Image',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Running ${appState.selectedModule.title}...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              LinearProgressIndicator(
                value: progress > 0 && progress < 1 ? progress : null,
                minHeight: 8,
                borderRadius: BorderRadius.circular(999),
                color: AppTheme.cyanAccent,
                backgroundColor: AppTheme.navySurfaceHigh,
              ),
              const SizedBox(height: 12),
              Text(
                progress > 0
                    ? 'Upload ${(progress * 100).round()}%'
                    : 'Waiting for screening model response...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 32),
              OutlinedButton(
                onPressed: () {
                  appState.cancelActiveAnalysis();
                  context.pop();
                },
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
