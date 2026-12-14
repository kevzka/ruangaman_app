import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Halaman informasi sederhana pada halaman "Profil" guru.
///
/// Sumber desain: Figma `antiBully` -> `14 Prototype Guru BK`
/// -> frame `G7 - Notifikasi Laporan`, `G7 - Keamanan Akun`, dan
/// `G7 - Bantuan dan Panduan` (360 x 260).
///
/// Isi: judul section dan satu paragraf penjelasan.
class TeacherProfileInfoPage extends StatelessWidget {
  const TeacherProfileInfoPage({
    super.key,
    required this.title,
    required this.description,
  });

  /// Judul section, misalnya "Notifikasi laporan".
  final String title;

  /// Paragraf penjelasan section.
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.side,
            AppSpacing.s24,
            AppSpacing.side,
            AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s16),
              Text(
                description,
                style: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
