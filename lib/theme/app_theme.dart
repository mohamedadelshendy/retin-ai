import 'package:material_ui/material_ui.dart';

/// Material 3 theme definitions for RetinAI.
///
/// Uses dark navy (`#080F1E`, `#0D1628`, `#132038`), crisp white, cyan
/// (`#06B6D4`), teal (`#14B8A6`), and medical blue (`#2F7CF6`) accents.
class AppTheme {
  AppTheme._();

  static const Color navyBackground = Color(0xFF080F1E);
  static const Color navySurface = Color(0xFF0E182B);
  static const Color navySurfaceHigh = Color(0xFF152238);
  static const Color navyBorder = Color(0xFF223352);

  static const Color medicalBlue = Color(0xFF2F7CF6);
  static const Color cyanAccent = Color(0xFF06B6D4);
  static const Color tealAccent = Color(0xFF14B8A6);
  static const Color amberWarning = Color(0xFFF59E0B);
  static const Color coralDanger = Color(0xFFEF4444);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  static ThemeData darkTheme() {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: medicalBlue,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF1B3A6B),
      onPrimaryContainer: const Color(0xFFD6E4FF),
      secondary: cyanAccent,
      onSecondary: const Color(0xFF032329),
      secondaryContainer: const Color(0xFF0E3C47),
      onSecondaryContainer: const Color(0xFFCFFAFE),
      tertiary: tealAccent,
      onTertiary: const Color(0xFF032622),
      tertiaryContainer: const Color(0xFF0D3D38),
      onTertiaryContainer: const Color(0xFFCCFBF1),
      error: coralDanger,
      onError: Colors.white,
      errorContainer: const Color(0xFF4C1418),
      onErrorContainer: const Color(0xFFFEE2E2),
      surface: navySurface,
      onSurface: textPrimary,
      surfaceContainerLowest: navyBackground,
      surfaceContainerLow: navySurface,
      surfaceContainer: navySurfaceHigh,
      surfaceContainerHigh: const Color(0xFF1A2A44),
      surfaceContainerHighest: const Color(0xFF213452),
      onSurfaceVariant: textSecondary,
      outline: navyBorder,
      outlineVariant: const Color(0xFF192842),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: navyBackground,
      textTheme: _buildTextTheme(textPrimary, textSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: navyBackground,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: navySurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: navyBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: navyBackground,
        hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: navyBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: navyBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cyanAccent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: coralDanger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: medicalBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: navyBorder),
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navySurface,
        indicatorColor: const Color(0xFF182A4A),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? medicalBlue : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? medicalBlue : textSecondary,
          );
        }),
      ),
      dividerColor: navyBorder,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: navySurfaceHigh,
        contentTextStyle: const TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: navyBorder),
        ),
      ),
    );
  }

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: medicalBlue,
      brightness: Brightness.light,
      primary: const Color(0xFF1D4ED8),
      secondary: const Color(0xFF0891B2),
      tertiary: const Color(0xFF0D9488),
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      textTheme: _buildTextTheme(
        const Color(0xFF0F172A),
        const Color(0xFF475569),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      headlineLarge: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.45,
        color: secondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.4,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: secondary,
      ),
    );
  }
}
