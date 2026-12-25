import 'package:flutter/material.dart';

class AppColors {
  static const Color canvas = Color(0xFFF4F3EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFEBEAE3);
  static const Color primary = Color(0xFF315B43);
  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF202A24);
  static const Color textSecondary = Color(0xFF687168);
  static const Color textMuted = Color(0xFF8C968D);

  static const Color border = Color(0xFFD8D7CE);
  static const Color borderSubtle = Color(0xFFE5E4DC);

  static const Color success = Color(0xFF2E6B47);
  static const Color successBg = Color(0xFFEEF6F1);
  static const Color warning = Color(0xFF9B641E);
  static const Color warningBg = Color(0xFFF9F3EA);
  static const Color error = Color(0xFFB44036);
  static const Color errorBg = Color(0xFFFDF1F0);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        thickness: 1,
      ),
      dividerColor: AppColors.borderSubtle,
    );
  }
}