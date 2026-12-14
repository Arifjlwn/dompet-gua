import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

class AppTheme {
  static InputDecorationTheme _inputTheme(AppPalette p) {
    return InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceLight,
      labelStyle: TextStyle(color: p.textSecondary, fontSize: 13),
      hintStyle: TextStyle(
        color: p.textSecondary.withValues(alpha: 0.7),
        fontSize: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.primary, width: 1.5),
      ),
    );
  }

  static TextTheme _fintechTextTheme(TextTheme base, AppPalette p) {
    final jakarta = GoogleFonts.plusJakartaSansTextTheme(base).apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );
    const tabular = [FontFeature.tabularFigures()];
    return jakarta.copyWith(
      displayLarge: jakarta.displayLarge?.copyWith(fontFeatures: tabular),
      displayMedium: jakarta.displayMedium?.copyWith(fontFeatures: tabular),
      displaySmall: jakarta.displaySmall?.copyWith(fontFeatures: tabular),
      headlineLarge: jakarta.headlineLarge?.copyWith(fontFeatures: tabular),
      headlineMedium: jakarta.headlineMedium?.copyWith(fontFeatures: tabular),
      headlineSmall: jakarta.headlineSmall?.copyWith(fontFeatures: tabular),
      titleLarge: jakarta.titleLarge?.copyWith(fontFeatures: tabular),
      titleMedium: jakarta.titleMedium?.copyWith(fontFeatures: tabular),
      titleSmall: jakarta.titleSmall?.copyWith(fontFeatures: tabular),
      bodyLarge: jakarta.bodyLarge?.copyWith(fontFeatures: tabular),
      bodyMedium: jakarta.bodyMedium?.copyWith(fontFeatures: tabular),
      bodySmall: jakarta.bodySmall?.copyWith(fontFeatures: tabular),
      labelLarge: jakarta.labelLarge?.copyWith(fontFeatures: tabular),
      labelMedium: jakarta.labelMedium?.copyWith(fontFeatures: tabular),
      labelSmall: jakarta.labelSmall?.copyWith(fontFeatures: tabular),
    );
  }

  static ThemeData get darkTheme {
    const p = AppPalette.dark;
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: p.background,
      extensions: const [p],
      colorScheme: ColorScheme.dark(
        primary: p.primary,
        secondary: p.secondary,
        surface: p.surface,
        error: p.danger,
      ),
      textTheme: _fintechTextTheme(base.textTheme, p),
      inputDecorationTheme: _inputTheme(p),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(color: p.textSecondary, fontSize: 13),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
      ),
    );
  }

  static ThemeData get lightTheme {
    const p = AppPalette.light;
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: p.background,
      extensions: const [p],
      colorScheme: ColorScheme.light(
        primary: p.primary,
        secondary: p.secondary,
        surface: p.surface,
        error: p.danger,
      ),
      textTheme: _fintechTextTheme(base.textTheme, p),
      inputDecorationTheme: _inputTheme(p),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        titleTextStyle: TextStyle(
          color: p.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(color: p.textSecondary, fontSize: 13),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
      ),
    );
  }
}