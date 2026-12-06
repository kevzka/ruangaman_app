import 'package:flutter/material.dart';

/// Design tokens RuangAman (sumber: Figma `antiBully` → `00 Design System & Flows`
/// → `DS - Palet Warna`).
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF4F7CAC);
  static const Color primaryDark = Color(0xFF2E5077);
  static const Color primaryLight = Color(0xFFE6EEF7);

  static const Color secondary = Color(0xFF6BB39B);
  static const Color warning = Color(0xFFE9A23B);
  static const Color danger = Color(0xFFD9645A);

  static const Color text = Color(0xFF1F2933);
  static const Color textSecondary = Color(0xFF52606D);
  static const Color border = Color(0xFFCBD2D9);
  static const Color background = Color(0xFFF5F7FA);
  static const Color white = Color(0xFFFFFFFF);

  /// Latar khusus layar "Pilih Peran" dan "Login".
  static const Color backgroundSoft = Color(0xFFF4F4F8);
  static const Color backgroundMint = Color(0xFFF7FAFA);

  static const Color fieldFill = Color(0xFFFFFFFF);
  static const Color hint = Color(0xFF9AA5B1);
}

/// Skala spasi (sumber: `DS - Spasi - Radius`).
class AppSpacing {
  const AppSpacing._();

  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;

  /// Side padding horizontal layar (constraint proyek: 16).
  static const double side = 16;
}

/// Skala radius (sumber: `DS - Spasi - Radius`).
class AppRadius {
  const AppRadius._();

  static const double input = 8;
  static const double card = 12;
  static const double bigButton = 24;
  static const double pill = 999;
}
