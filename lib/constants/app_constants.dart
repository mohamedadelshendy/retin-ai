/// Application-wide constants, clinical safety notices, and educational content.
class AppConstants {
  AppConstants._();

  static const String appName = 'RetinAI';
  static const String tagline = 'See Deeper. Know More.';
  static const String subtitle = 'Retinal screening assistant';
  static const String appVersion = '1.0.0';
  static const String buildChannel = 'screening-platform';

  static const String medicalDisclaimer =
      'RetinAI provides AI-assisted retinal image analysis for screening support '
      'and educational purposes. Its results are not a medical diagnosis and '
      'should not replace consultation with a qualified healthcare professional.';

  static const String opticalHardwareNotice =
      'A smartphone camera alone cannot capture clinically usable retinal fundus '
      'images. Use a certified optical retinal attachment or upload a fundus '
      'photograph captured with clinical imaging hardware.';

  static const String privacyNotice =
      'Retinal images remain on your device unless you explicitly enable image '
      'transmission in Settings and provide consent for analysis.';

  static const int maxImageBytes = 15 * 1024 * 1024; // 15 MB
  static const int minImageDimensionPx = 200;
  static const int maxLocalHistoryItems = 50;

  static const List<DrGradeDefinition> drGrades = [
    DrGradeDefinition(
      grade: 0,
      shortLabel: 'No apparent DR',
      fullTitle: 'No Diabetic Retinopathy',
      description:
          'No visible retinal microaneurysms, haemorrhages, or exudates were '
          'flagged in this screening.',
      guidance:
          'Continue routine annual dilated eye examinations as recommended by '
          'your diabetes care team.',
    ),
    DrGradeDefinition(
      grade: 1,
      shortLabel: 'Mild NPDR',
      fullTitle: 'Mild Non-Proliferative Diabetic Retinopathy',
      description:
          'Early microvascular changes such as isolated microaneurysms may be '
          'present in the retina.',
      guidance:
          'Schedule a comprehensive eye exam with an ophthalmologist or '
          'optometrist and maintain glycaemic and blood pressure targets.',
    ),
    DrGradeDefinition(
      grade: 2,
      shortLabel: 'Moderate NPDR',
      fullTitle: 'Moderate Non-Proliferative Diabetic Retinopathy',
      description:
          'More widespread retinal vessel changes, microaneurysms, or small '
          'haemorrhages/exudates may be present.',
      guidance:
          'Prompt evaluation by an eye-care specialist is recommended to '
          'monitor progression and protect vision.',
    ),
    DrGradeDefinition(
      grade: 3,
      shortLabel: 'Severe NPDR',
      fullTitle: 'Severe Non-Proliferative Diabetic Retinopathy',
      description:
          'Significant retinal ischaemia and vascular abnormalities may be '
          'present, carrying higher risk of progression.',
      guidance:
          'Urgent referral to an ophthalmologist is strongly advised for '
          'clinical assessment and management.',
    ),
    DrGradeDefinition(
      grade: 4,
      shortLabel: 'Proliferative DR',
      fullTitle: 'Proliferative Diabetic Retinopathy',
      description:
          'Advanced retinal changes such as neovascularisation or vitreous '
          'haemorrhage risk may be indicated.',
      guidance:
          'Immediate specialist ophthalmologic care is required. Do not delay '
          'in-person clinical evaluation.',
    ),
  ];
}

/// Definition for each ICDR Diabetic Retinopathy grade (0-4).
class DrGradeDefinition {
  const DrGradeDefinition({
    required this.grade,
    required this.shortLabel,
    required this.fullTitle,
    required this.description,
    required this.guidance,
  });

  final int grade;
  final String shortLabel;
  final String fullTitle;
  final String description;
  final String guidance;
}
