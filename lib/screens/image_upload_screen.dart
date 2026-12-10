import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import '../types/analysis_models.dart';
import '../utils/image_quality_utils.dart';

/// 8. Image Upload & Preview Screen with quality gate, non-destructive
/// enhanced copy toggle, and analysis launch.
class ImageUploadScreen extends StatefulWidget {
  const ImageUploadScreen({super.key});

  @override
  State<ImageUploadScreen> createState() => _ImageUploadScreenState();
}

class _ImageUploadScreenState extends State<ImageUploadScreen> {
  bool _enhancing = false;
  bool _picking = false;

  Future<void> _pickFromGallery() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final quality = await ImageQualityUtils.inspectImage(picked.path);
      if (!mounted) return;
      context.read<AppState>().setCurrentImage(
            RetinalImagePayload(
              originalPath: picked.path,
              fileName: picked.name,
              origin: ImageSourceOrigin.upload,
              originalQuality: quality,
            ),
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open gallery: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _improveImageQuality() async {
    final appState = context.read<AppState>();
    final current = appState.currentImage;
    if (current == null || _enhancing) return;

    setState(() => _enhancing = true);
    final updated = await ImageQualityUtils.createEnhancedCopy(current);
    if (!mounted) return;
    setState(() => _enhancing = false);

    if (updated != null) {
      appState.setCurrentImage(updated);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to generate enhanced copy.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final payload = appState.currentImage;
    final module = appState.selectedModule;
    final canRun = payload != null &&
        payload.activeQuality.passed &&
        appState.isModelConfigured;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Image preview'),
            if (payload != null)
              Text(
                '${payload.origin.label} · ${payload.activeQuality.dimensionsLabel}'
                '${payload.useEnhancedCopy ? ' · enhanced copy' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (payload == null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 52,
                        color: AppTheme.cyanAccent,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Select a retinal fundus image',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Accepted formats: JPG, PNG, WebP (max 15 MB, min 200 × 200 px).',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _picking ? null : _pickFromGallery,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(
                            _picking ? 'Opening Gallery...' : 'Choose from Gallery',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Stack(
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(payload.activePath),
                            height: 250,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      if (payload.useEnhancedCopy)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.tealAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppTheme.tealAccent.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Text(
                              'ENHANCED',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF5EEAD4),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                payload.fileName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${module.shortTitle} screening · ${payload.activeQuality.dimensionsLabel}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                payload.activeQuality.summary,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: payload.activeQuality.passed
                          ? AppTheme.tealAccent
                          : AppTheme.amberWarning,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enhancement adjusts exposure, contrast, and sharpness on a '
                'copy. The original photograph is unchanged; enhancement '
                'cannot add retinal detail.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              if (payload.enhancedPath == null)
                OutlinedButton.icon(
                  onPressed: _enhancing ? null : _improveImageQuality,
                  icon: _enhancing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_fix_high_outlined),
                  label: Text(
                    _enhancing ? 'Enhancing copy...' : 'Improve image quality',
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => appState.setCurrentImage(
                          payload.copyWith(useEnhancedCopy: false),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: !payload.useEnhancedCopy
                              ? AppTheme.medicalBlue.withValues(alpha: 0.16)
                              : null,
                        ),
                        child: const Text('Original'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => appState.setCurrentImage(
                          payload.copyWith(useEnhancedCopy: true),
                        ),
                        child: const Text('Enhanced'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickFromGallery,
                      child: const Text('Replace'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: canRun
                          ? () => context.push(AppRoutes.loading)
                          : null,
                      child: Text(
                        payload.useEnhancedCopy
                            ? 'Analyse enhanced copy'
                            : 'Run AI analysis',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (!appState.isModelConfigured)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.cyanAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Text(
                    'No model server or Gemini API key is configured, so the '
                    'photograph stays on the device. Configure one in Settings '
                    'to analyse it.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
