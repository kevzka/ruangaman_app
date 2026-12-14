import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Baris menu pada halaman "Profil" milik guru.
///
/// Mengikuti gaya baris menu pada halaman profil siswa.
///
/// Baris ini hanya menampilkan label dan chevron; aksi ditekan ditangani
/// oleh halaman induk.
class TeacherProfileRow extends StatelessWidget {
  const TeacherProfileRow({
    super.key,
    required this.label,
    this.onTap,
  });

  /// Label menu, misalnya "Notifikasi laporan".
  final String label;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    color: AppColors.text,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
