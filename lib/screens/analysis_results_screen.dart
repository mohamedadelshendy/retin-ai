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
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';
import '../utils/date_formatter.dart';

/// 11. Analysis Results Screen with clinical white report card, grade bar,
/// confidence bar (only when provided), safety box, and actions.
class AnalysisResultsScreen extends StatelessWidget {
  const AnalysisResultsScreen({super.key});

  Future<void> _shareReport(AnalysisResult result) async {
    final buffer = StringBuffer()
      ..writeln('RetinAI Screening Summary')
      ..writeln('Module: ${result.module.title}')
      ..writeln('Category: ${result.category}')
      ..writeln('Date: ${DateFormatter.formatDateTime(result.analysedAt)}');
    if (result.grade != null) {
      buffer.writeln('ICDR Grade: ${result.grade} of 4');
    }
    if (result.confidencePercent != null) {
      buffer.writeln(
        'Model Confidence: ${result.confidencePercent!.toStringAsFixed(0)}%',
      );
    }
    if (result.isSampleData) {
      buffer.writeln('Note: SAMPLE DATA (Demonstration mode)');
    }
    buffer
      ..writeln()
      ..writeln(result.explanation)
      ..writeln()
      ..writeln(AppConstants.medicalDisclaimer);

    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final result = appState.latestResult;

    if (result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analysis result')),
        body: EmptyStateView(
          icon: Icons.analytics_outlined,
          title: 'No analysis result yet',
          subtitle: 'Select a screening module and upload an image to begin.',
          actionLabel: 'Return to Dashboard',
          onAction: () => context.go(AppRoutes.dashboard),
        ),
      );
    }

    final isUnavailable = result.status != AnalysisStatus.success;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Analysis result'),
            Text(
              'Screening summary',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (isUnavailable)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: AppTheme.amberWarning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              result.category,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        result.explanation,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => context.push(AppRoutes.settings),
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Configure Model in Settings'),
                      ),
                    ],
                  ),
                ),
              )
            else
              // High-contrast white report card matching clinical design
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (result.isSampleData)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amberWarning,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'SAMPLE DATA',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: result.module.accentColor
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              result.module.shortTitle.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: result.module.accentColor,
                              ),
                            ),
                          ),
                        Text(
                          DateFormatter.formatDateTime(result.analysedAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'PREDICTED CATEGORY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.category,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        height: 1.2,
                      ),
                    ),
                    if (result.grade != null) ...[
                      const SizedBox(height: 14),
                      GradeIndicatorBar(grade: result.grade!),
                    ],
                    if (result.confidencePercent != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            result.isSampleData
                                ? 'Model confidence · sample'
                                : 'Model confidence',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          Text(
                            '${result.confidencePercent!.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (result.confidencePercent! / 100).clamp(0, 1),
                          minHeight: 7,
                          color: AppTheme.medicalBlue,
                          backgroundColor: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      result.explanation,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(0xFF334155),
                      ),
                    ),
                    if (result.indicators.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (final ind in result.indicators)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '• ',
                                style: TextStyle(color: Color(0xFF0F172A)),
                              ),
                              Expanded(
                                child: Text(
                                  ind,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 14),
                    const Divider(color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 10),
                    _MetaRow('Model', result.modelName ?? '—'),
                    _MetaRow('Source', result.sourceOrigin.label),
                    _MetaRow('Model version', result.modelVersion ?? '—'),
                    _MetaRow(
                      'Image quality',
                      result.imageQualityLabel ?? 'not recorded',
                    ),
                    _MetaRow(
                      'Analysed',
                      DateFormatter.formatDateTime(result.analysedAt),
                    ),
                  ],
                ),
              ),
            if (result.imagePath != null &&
                File(result.imagePath!).existsSync()) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(result.imagePath!),
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Analysed retinal image (${result.sourceOrigin.label})',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (result.nextStep != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NEXT STEP',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        result.nextStep!,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (result.module == AiModule.diabeticRetinopathy &&
                result.grade != null &&
                result.grade! >= 0 &&
                result.grade! < AppConstants.drGrades.length) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EDUCATIONAL INFORMATION · ${AppConstants.drGrades[result.grade!].fullTitle}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppConstants.drGrades[result.grade!].description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppConstants.drGrades[result.grade!].guidance,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            // Explicit clinical non-measurement card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NOT AVAILABLE FROM THIS IMAGE',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: 10),
                    const _LimitationRow(
                      'Blood glucose',
                      'Not measurable from a retinal photograph.',
                    ),
                    const SizedBox(height: 8),
                    const _LimitationRow(
                      'Blood pressure',
                      'Not measurable in mmHg from a retinal photograph.',
                    ),
                    const SizedBox(height: 8),
                    const _LimitationRow(
                      'Anaemia / haemoglobin',
                      'Not measurable in g/dL from a retinal photograph.',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Each of these requires its own clinically validated test. '
                      'RetinAI does not estimate values in mg/dL, mmHg, or g/dL.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const MedicalDisclaimerBanner(compact: true),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await appState.saveResultToHistory(result);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report saved to Medical History.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Save Report'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _shareReport(result),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share Report'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => context.go(AppRoutes.dashboard),
              child: const Text('Return to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitationRow extends StatelessWidget {
  const _LimitationRow(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
