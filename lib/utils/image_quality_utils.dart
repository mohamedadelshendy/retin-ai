import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../types/analysis_models.dart';

/// On-device image validation, quality estimation, and non-destructive
/// contrast/exposure enhancement.
///
/// Runs image decoding and pixel analysis in a background isolate via [compute].
class ImageQualityUtils {
  ImageQualityUtils._();

  static const Set<String> allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'bmp',
  };

  /// Validates format, size, dimensions, exposure, and sharpness.
  static Future<ImageQualityReport> inspectImage(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      return const ImageQualityReport(
        passed: false,
        scorePercent: 0,
        widthPx: 0,
        heightPx: 0,
        fileSizeBytes: 0,
        summary: 'Quality check failed: File not found',
        failureReason: 'The selected image file could not be read.',
      );
    }

    final ext = path.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      return ImageQualityReport(
        passed: false,
        scorePercent: 0,
        widthPx: 0,
        heightPx: 0,
        fileSizeBytes: await file.length(),
        summary: 'Quality check failed: Unsupported format (.$ext)',
        failureReason: 'Please choose a JPG, PNG, or WebP retinal image.',
      );
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > AppConstants.maxImageBytes) {
      return ImageQualityReport(
        passed: false,
        scorePercent: 0,
        widthPx: 0,
        heightPx: 0,
        fileSizeBytes: bytes.length,
        summary: 'Quality check failed: File exceeds 15 MB limit',
        failureReason: 'Reduce the image file size below 15 MB.',
      );
    }

    return compute(_analyzePixels, bytes);
  }

  /// Creates an enhanced copy in the temporary directory without modifying the
  /// original image. Enhancement adjusts contrast/brightness/sharpness only;
  /// it cannot add missing retinal detail.
  static Future<RetinalImagePayload?> createEnhancedCopy(
    RetinalImagePayload payload,
  ) async {
    final file = File(payload.originalPath);
    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();
    final enhancedBytes = await compute(_enhancePixels, bytes);
    if (enhancedBytes == null) return null;

    final tempDir = await getTemporaryDirectory();
    final outPath =
        '${tempDir.path}/retinai_enhanced_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(outPath).writeAsBytes(enhancedBytes, flush: true);

    final enhancedQuality = await inspectImage(outPath);
    return payload.copyWith(
      enhancedPath: outPath,
      enhancedQuality: enhancedQuality,
      useEnhancedCopy: true,
    );
  }

  static ImageQualityReport _analyzePixels(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return ImageQualityReport(
        passed: false,
        scorePercent: 0,
        widthPx: 0,
        heightPx: 0,
        fileSizeBytes: bytes.length,
        summary: 'Quality check failed: Unreadable image',
        failureReason: 'The file could not be decoded as a valid image.',
      );
    }

    final width = decoded.width;
    final height = decoded.height;
    if (width < AppConstants.minImageDimensionPx ||
        height < AppConstants.minImageDimensionPx) {
      return ImageQualityReport(
        passed: false,
        scorePercent: 25,
        widthPx: width,
        heightPx: height,
        fileSizeBytes: bytes.length,
        summary: 'Quality check failed: Resolution too low ($width × $height)',
        failureReason:
            'Minimum ${AppConstants.minImageDimensionPx} px width and height required.',
      );
    }

    // Downsample for fast luminance & edge-gradient sharpness estimation.
    final sample = img.copyResize(decoded, width: 160);
    double sumLum = 0;
    double sumSqDiff = 0;
    int edgeCount = 0;
    final w = sample.width;
    final h = sample.height;

    final lums = List<double>.filled(w * h, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = sample.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        lums[y * w + x] = lum;
        sumLum += lum;
      }
    }

    final meanLum = sumLum / (w * h);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final c = lums[y * w + x];
        final lap = (4 * c) -
            lums[y * w + (x - 1)] -
            lums[y * w + (x + 1)] -
            lums[(y - 1) * w + x] -
            lums[(y + 1) * w + x];
        sumSqDiff += lap * lap;
        edgeCount++;
      }
    }

    final lapVariance = edgeCount > 0 ? sumSqDiff / edgeCount : 0.0;
    final sharpnessScore = math.min(100.0, math.sqrt(lapVariance) * 3.2);

    double exposurePenalty = 0;
    String? exposureIssue;
    if (meanLum < 22) {
      exposurePenalty = 35;
      exposureIssue = 'Underexposed / too dark';
    } else if (meanLum > 230) {
      exposurePenalty = 35;
      exposureIssue = 'Overexposed / washed out';
    }

    final rawScore = (sharpnessScore - exposurePenalty).clamp(0, 100).round();
    final passed = rawScore >= 40 && exposureIssue == null;

    if (!passed) {
      final reason = exposureIssue ?? 'Blurry image';
      return ImageQualityReport(
        passed: false,
        scorePercent: rawScore,
        widthPx: width,
        heightPx: height,
        fileSizeBytes: bytes.length,
        summary: 'Quality check failed: $reason',
        failureReason:
            '$reason. Try improving image quality or capturing a clearer image.',
      );
    }

    return ImageQualityReport(
      passed: true,
      scorePercent: rawScore,
      widthPx: width,
      heightPx: height,
      fileSizeBytes: bytes.length,
      summary:
          'Quality check passed · score $rawScore% · acceptable for analysis',
    );
  }

  static Uint8List? _enhancePixels(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    // Gentle non-destructive contrast & unsharp-mask-style local boost.
    final contrasted = img.adjustColor(
      decoded,
      contrast: 1.15,
      brightness: 1.04,
      saturation: 1.05,
    );
    final sharpened = img.convolution(
      contrasted,
      filter: [
        0, -1, 0,
        -1, 5, -1,
        0, -1, 0,
      ],
      div: 1,
    );

    return Uint8List.fromList(img.encodePng(sharpened));
  }
}
