import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Tipografi Plus Jakarta Sans (sumber: `DS - Tipografi`).
/// Font di-bundling sebagai aset proyek; bila font belum tersedia, Flutter
/// akan memakai fallback sans-serif yang sama secara visual.
const List<String> kAppFontFallback = <String>[
  'Plus Jakarta Sans',
  'Roboto',
];

class AppTextStyles {
  const AppTextStyles._();

  static const String fontFamily = 'Plus Jakarta Sans';

  /// Heading 1 / 24 Bold
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 1.33,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  /// Heading 2 / 20 SemiBold
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  /// Heading 3 / 16 SemiBold
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  /// Body / 14 Regular
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.43,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
  );

  /// Small / 12 Regular
  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 1.33,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Label input / 14 SemiBold
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.43,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  /// Button / 14 SemiBold
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.29,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  /// Teks link / 14 SemiBold
  static const TextStyle link = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.29,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );
}

ThemeData buildAppTheme() {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        surface: AppColors.white,
        error: AppColors.danger,
        outline: AppColors.border,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: AppTextStyles.fontFamily,
    textTheme: const TextTheme(
      headlineLarge: AppTextStyles.h1,
      headlineSmall: AppTextStyles.h2,
      titleMedium: AppTextStyles.h3,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.small,
      labelLarge: AppTextStyles.button,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.hint),
      labelStyle: AppTextStyles.label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    ),
  );
}
