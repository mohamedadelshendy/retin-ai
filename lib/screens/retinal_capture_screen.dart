import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../components/medical_disclaimer_banner.dart';
import '../constants/app_constants.dart';
import '../context/app_state.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import '../types/analysis_models.dart';
import '../utils/image_quality_utils.dart';

/// 7. Retinal Image Capture Screen with guided circular frame, optical
/// hardware instructions, permission handling, and fallback to system camera.
class RetinalCaptureScreen extends StatefulWidget {
  const RetinalCaptureScreen({super.key});

  @override
  State<RetinalCaptureScreen> createState() => _RetinalCaptureScreenState();
}

class _RetinalCaptureScreenState extends State<RetinalCaptureScreen> {
  CameraController? _controller;
  bool _initializing = true;
  bool _capturing = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _initializing = false;
            _cameraError = 'No camera hardware detected on this device.';
          });
        }
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _cameraError =
              'Camera permission denied or unavailable. You can still use '
              'the system camera button or upload a fundus image.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _captureFromPreview() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }

    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      await _processCapturedFile(file.path, file.name);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Capture failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _captureViaSystemCamera() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 95,
      );
      if (picked == null) return;
      await _processCapturedFile(picked.path, picked.name);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open camera: $e')),
        );
      }
    }
  }

  Future<void> _processCapturedFile(String path, String name) async {
    final quality = await ImageQualityUtils.inspectImage(path);
    if (!mounted) return;
    context.read<AppState>().setCurrentImage(
          RetinalImagePayload(
            originalPath: path,
            fileName: name,
            origin: ImageSourceOrigin.camera,
            originalQuality: quality,
          ),
        );
    context.push(AppRoutes.upload);
  }

  @override
  Widget build(BuildContext context) {
    final module = context.watch<AppState>().selectedModule;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Capture retinal image'),
            Text(
              module.shortTitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const MedicalDisclaimerBanner(
                text: AppConstants.opticalHardwareNotice,
                compact: true,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: Colors.black),
                      if (_initializing)
                        const Center(child: CircularProgressIndicator())
                      else if (_controller != null &&
                          _controller!.value.isInitialized)
                        CameraPreview(_controller!)
                      else
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.videocam_off_outlined,
                                  size: 48,
                                  color: AppTheme.textSecondary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _cameraError ?? 'Camera preview unavailable.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Guided circular retinal fundus frame overlay
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.cyanAccent.withValues(alpha: 0.85),
                                width: 2.5,
                              ),
                            ),
                            child: const Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'Align fundus optics inside circle',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    backgroundColor: Colors.black54,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _captureViaSystemCamera,
                      icon: const Icon(Icons.camera_outlined),
                      label: const Text('System Camera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: (_controller != null &&
                              _controller!.value.isInitialized &&
                              !_capturing)
                          ? _captureFromPreview
                          : null,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: Text(_capturing ? 'Capturing...' : 'Capture'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
