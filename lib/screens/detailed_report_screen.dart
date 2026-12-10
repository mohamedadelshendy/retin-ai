import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../components/empty_state_view.dart';
import '../components/grade_indicator_bar.dart';
import '../components/medical_disclaimer_banner.dart';
import '../constants/app_constants.dart';
import '../context/app_state.dart';
import '../types/analysis_models.dart';
import '../utils/date_formatter.dart';

/// 13. Detailed Report Screen for inspecting a saved screening session.
class DetailedReportScreen extends StatelessWidget {
  const DetailedReportScreen({
    super.key,
    required this.record,
  });

  final AnalysisResult? record;

  @override
  Widget build(BuildContext context) {
    final item = record;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detailed Report')),
        body: EmptyStateView(
          icon: Icons.description_outlined,
          title: 'Report not found',
          subtitle: 'The selected screening report could not be loaded.',
          actionLabel: 'Back',
          onAction: () => context.pop(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detailed Report'),
        actions: [
          IconButton(
            tooltip: 'Share report',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  text:
                      'RetinAI Report\nModule: ${item.module.title}\n'
                      'Result: ${item.category}\n'
                      'Date: ${DateFormatter.formatDateTime(item.analysedAt)}\n\n'
                      '${item.explanation}\n\n${AppConstants.medicalDisclaimer}',
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Delete report',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete report?'),
                  content: const Text('Remove this report from history?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                await context.read<AppState>().deleteHistoryRecord(item.id);
                if (context.mounted) context.pop();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.module.title,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.category,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${DateFormatter.formatDateTime(item.analysedAt)} · '
                      '${item.sourceOrigin.label}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (item.grade != null) ...[
                      const SizedBox(height: 16),
                      GradeIndicatorBar(grade: item.grade!),
                    ],
                    if (item.confidencePercent != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Model confidence: ${item.confidencePercent!.toStringAsFixed(0)}%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      item.explanation,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            if (item.imagePath != null &&
                File(item.imagePath!).existsSync()) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(item.imagePath!),
                      height: 220,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CLINICAL LIMITATIONS',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.module.clinicalLimitationNote,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const MedicalDisclaimerBanner(compact: true),
          ],
        ),
      ),
    );
  }
}
