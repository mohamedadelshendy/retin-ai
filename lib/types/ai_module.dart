import 'package:material_ui/material_ui.dart';

/// Independent AI screening modules supported by RetinAI.
enum AiModule {
  diabeticRetinopathy,
  hypertension,
  anaemia;

  String get id {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'diabetic_retinopathy';
      case AiModule.hypertension:
        return 'hypertension';
      case AiModule.anaemia:
        return 'anaemia';
    }
  }

  String get shortTitle {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'Diabetes';
      case AiModule.hypertension:
        return 'Hypertension';
      case AiModule.anaemia:
        return 'Anaemia';
    }
  }

  String get title {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'Diabetic Retinopathy Detection';
      case AiModule.hypertension:
        return 'Hypertension-Related Retinal Indicators';
      case AiModule.anaemia:
        return 'Anaemia-Related Retinal Indicators';
    }
  }

  String get subtitle {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'Diabetic retinopathy severity (ICDR grade 0–4)';
      case AiModule.hypertension:
        return 'Vascular calibre & arteriovenous retinal indicators';
      case AiModule.anaemia:
        return 'Retinal pallor & vascular perfusion indicators';
    }
  }

  String get educationalSummary {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'Evaluates fundus images for microaneurysms, retinal '
            'haemorrhages, hard exudates, and neovascularisation across the '
            '5-grade ICDR scale (0–4).';
      case AiModule.hypertension:
        return 'Evaluates retinal arteriolar narrowing, arteriovenous nicking, '
            'and tortuosity features that may be associated with systemic '
            'hypertension. Does not measure blood pressure in mmHg.';
      case AiModule.anaemia:
        return 'Evaluates optic disc pallor, conjunctival/retinal vessel '
            'appearance, and flame-shaped haemorrhages that may be associated '
            'with anaemia. Does not measure haemoglobin in g/dL.';
    }
  }

  String get clinicalLimitationNote {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return 'Blood glucose / HbA1c cannot be measured from a retinal image.';
      case AiModule.hypertension:
        return 'Blood pressure (mmHg) cannot be directly measured from a '
            'retinal photograph. Use a validated sphygmomanometer.';
      case AiModule.anaemia:
        return 'Haemoglobin concentration (g/dL) cannot be measured from a '
            'retinal photograph without a clinically validated laboratory test.';
    }
  }

  IconData get icon {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return Icons.visibility_outlined;
      case AiModule.hypertension:
        return Icons.monitor_heart_outlined;
      case AiModule.anaemia:
        return Icons.bloodtype_outlined;
    }
  }

  Color get accentColor {
    switch (this) {
      case AiModule.diabeticRetinopathy:
        return const Color(0xFF2F7CF6);
      case AiModule.hypertension:
        return const Color(0xFF06B6D4);
      case AiModule.anaemia:
        return const Color(0xFF14B8A6);
    }
  }

  static AiModule fromId(String? value) {
    return AiModule.values.firstWhere(
      (m) => m.id == value,
      orElse: () => AiModule.diabeticRetinopathy,
    );
  }
}
