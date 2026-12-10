import 'ai_module.dart';

/// How an image was acquired.
enum ImageSourceOrigin {
  camera,
  upload;

  String get label => this == ImageSourceOrigin.camera ? 'Camera' : 'Upload';
}

/// Result of on-device image quality validation.
class ImageQualityReport {
  const ImageQualityReport({
    required this.passed,
    required this.scorePercent,
    required this.widthPx,
    required this.heightPx,
    required this.fileSizeBytes,
    required this.summary,
    this.failureReason,
  });

  final bool passed;
  final int scorePercent;
  final int widthPx;
  final int heightPx;
  final int fileSizeBytes;
  final String summary;
  final String? failureReason;

  String get dimensionsLabel => '$widthPx × $heightPx px';
}

/// Selected or captured retinal image along with optional enhanced copy.
class RetinalImagePayload {
  const RetinalImagePayload({
    required this.originalPath,
    required this.fileName,
    required this.origin,
    required this.originalQuality,
    this.enhancedPath,
    this.enhancedQuality,
    this.useEnhancedCopy = false,
  });

  final String originalPath;
  final String fileName;
  final ImageSourceOrigin origin;
  final ImageQualityReport originalQuality;
  final String? enhancedPath;
  final ImageQualityReport? enhancedQuality;
  final bool useEnhancedCopy;

  String get activePath =>
      (useEnhancedCopy && enhancedPath != null) ? enhancedPath! : originalPath;

  ImageQualityReport get activeQuality =>
      (useEnhancedCopy && enhancedQuality != null)
          ? enhancedQuality!
          : originalQuality;

  RetinalImagePayload copyWith({
    String? enhancedPath,
    ImageQualityReport? enhancedQuality,
    bool? useEnhancedCopy,
  }) {
    return RetinalImagePayload(
      originalPath: originalPath,
      fileName: fileName,
      origin: origin,
      originalQuality: originalQuality,
      enhancedPath: enhancedPath ?? this.enhancedPath,
      enhancedQuality: enhancedQuality ?? this.enhancedQuality,
      useEnhancedCopy: useEnhancedCopy ?? this.useEnhancedCopy,
    );
  }
}

/// Status of an AI screening request.
enum AnalysisStatus {
  success,
  modelUnavailable,
  error,
}

/// Complete retinal screening result returned by a module or stored in history.
class AnalysisResult {
  const AnalysisResult({
    required this.id,
    required this.userId,
    required this.module,
    required this.status,
    required this.category,
    required this.explanation,
    required this.analysedAt,
    required this.sourceOrigin,
    this.grade,
    this.confidencePercent,
    this.indicators = const [],
    this.nextStep,
    this.modelName,
    this.modelVersion,
    this.imageQualityLabel,
    this.imagePath,
    this.isSampleData = false,
    this.errorMessage,
  });

  final String id;
  final String userId;
  final AiModule module;
  final AnalysisStatus status;
  final String category;
  final String explanation;
  final DateTime analysedAt;
  final ImageSourceOrigin sourceOrigin;
  final int? grade; // 0-4 for DR when returned by model
  final double? confidencePercent; // Only when provided by backend/model
  final List<String> indicators;
  final String? nextStep;
  final String? modelName;
  final String? modelVersion;
  final String? imageQualityLabel;
  final String? imagePath;
  final bool isSampleData;
  final String? errorMessage;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'module': module.id,
        'status': status.name,
        'category': category,
        'explanation': explanation,
        'analysedAt': analysedAt.toIso8601String(),
        'sourceOrigin': sourceOrigin.name,
        'grade': grade,
        'confidencePercent': confidencePercent,
        'indicators': indicators,
        'nextStep': nextStep,
        'modelName': modelName,
        'modelVersion': modelVersion,
        'imageQualityLabel': imageQualityLabel,
        'imagePath': imagePath,
        'isSampleData': isSampleData,
        'errorMessage': errorMessage,
      };

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'error';
    final parsedStatus = AnalysisStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => AnalysisStatus.error,
    );
    final originName = json['sourceOrigin']?.toString() ?? 'upload';
    final parsedOrigin = ImageSourceOrigin.values.firstWhere(
      (e) => e.name == originName,
      orElse: () => ImageSourceOrigin.upload,
    );

    return AnalysisResult(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? 'local').toString(),
      module: AiModule.fromId(json['module']?.toString()),
      status: parsedStatus,
      category: (json['category'] ?? 'Unknown').toString(),
      explanation: (json['explanation'] ?? '').toString(),
      analysedAt: DateTime.tryParse(json['analysedAt']?.toString() ?? '') ??
          DateTime.now(),
      sourceOrigin: parsedOrigin,
      grade: json['grade'] is num ? (json['grade'] as num).toInt() : null,
      confidencePercent: json['confidencePercent'] is num
          ? (json['confidencePercent'] as num).toDouble()
          : null,
      indicators: (json['indicators'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      nextStep: json['nextStep']?.toString(),
      modelName: json['modelName']?.toString(),
      modelVersion: json['modelVersion']?.toString(),
      imageQualityLabel: json['imageQualityLabel']?.toString(),
      imagePath: json['imagePath']?.toString(),
      isSampleData: json['isSampleData'] == true,
      errorMessage: json['errorMessage']?.toString(),
    );
  }
}
