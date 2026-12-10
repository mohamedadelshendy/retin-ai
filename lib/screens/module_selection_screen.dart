import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../components/medical_disclaimer_banner.dart';
import '../components/module_card.dart';
import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../types/ai_module.dart';

/// 9. Module Selection Screen for independently choosing DR, Hypertension,
/// or Anaemia screening before acquiring an image.
class ModuleSelectionScreen extends StatelessWidget {
  const ModuleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final selected = appState.selectedModule;

    return Scaffold(
      appBar: AppBar(title: const Text('Select AI Module')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Independent Screening Modules',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Each module evaluates a distinct clinical screening domain and '
              'connects to its own validation endpoint.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            for (final module in AiModule.values) ...[
              ModuleCard(
                module: module,
                selected: selected == module,
                isAvailable: appState.isModelConfigured,
                onTap: () => appState.setSelectedModule(module),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SCOPE & LIMITATIONS',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selected.educationalSummary,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selected.clinicalLimitationNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const MedicalDisclaimerBanner(compact: true),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.capture),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Capture'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.upload),
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('Upload Image'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
