import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kartu statistik ringkas di Beranda Guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G2`) -> `G2` (blok statistik atas).
class TeacherStatCard extends StatelessWidget {
  const TeacherStatCard({
    super.key,
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: TeacherPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value,
            style: AppTextStyles.h1.copyWith(
              color: AppColors.primary,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            label,
            style: AppTextStyles.small.copyWith(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// Palet lokal Beranda Guru.
class TeacherPalette {
  const TeacherPalette._();

  /// Latar kartu laporan/pesan.
  static const Color cardBorder = Color(0xFFE6EAF0);

  /// Latar kartu sapaan.
  static const Color heroBackground = Color(0xFFE8F0F9);

  /// Warna badge status (Figma `Status Badge`).
  static const Color statusBaru = Color(0xFF3E6A99);
  static const Color statusDiproses = Color(0xFF9A5A0C);
  static const Color statusSelesai = Color(0xFF2E7D5E);

  /// Latar chip "Anonim".
  static const Color chipBackground = Color(0xFFF7F9FB);
}
