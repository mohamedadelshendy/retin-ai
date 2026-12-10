import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../components/medical_disclaimer_banner.dart';
import '../components/retinai_logo.dart';
import '../constants/app_constants.dart';
import '../context/app_state.dart';

/// 16. About RetinAI Screen with version, model status, dataset limitations,
/// and clinical safety disclaimer.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _showResearchDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Research Information & Limitations'),
        content: const SingleChildScrollView(
          child: Text(
            '• Diabetic Retinopathy grading follows the 5-class ICDR scale '
            '(0 = No DR, 1 = Mild NPDR, 2 = Moderate NPDR, 3 = Severe NPDR, '
            '4 = Proliferative DR) subject to backend model validation.\n\n'
            '• Hypertension and Anaemia modules inspect retinal vascular and '
            'pallor indicators only. They never measure blood pressure (mmHg) '
            'or haemoglobin (g/dL).\n\n'
            '• Smartphone cameras require certified optical fundus hardware '
            'to capture clinically usable retinal photographs.\n\n'
            '• Always confirm screening findings with a qualified eye-care '
            'or medical professional.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('About RetinAI')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: RetinAiLogo(size: 64),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _AboutRow(
                      'Version',
                      '${AppConstants.appVersion} · ${AppConstants.buildChannel}',
                    ),
                    const Divider(),
                    _AboutRow('Model', appState.modelStatusSummary),
                    const Divider(),
                    _AboutRow(
                      'Selected module',
                      appState.selectedModule.shortTitle,
                    ),
                    const Divider(),
                    _AboutRow(
                      'Saved sessions',
                      appState.history.length.toString(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => _showResearchDialog(context),
              child: const Text('Research information, datasets and limitations'),
            ),
            const SizedBox(height: 14),
            const MedicalDisclaimerBanner(),
            const SizedBox(height: 16),
            Text(
              '${AppConstants.appName} · ${AppConstants.tagline}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}
