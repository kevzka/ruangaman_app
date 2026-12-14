import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Baris menu pada halaman "Profil" milik guru.
///
/// Sumber desain: Figma `antiBully` -> `14 Prototype Guru BK` -> frame `G7`
/// -> kartu berisi baris "Notifikasi laporan", "Keamanan akun", dan
/// "Bantuan & panduan".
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
          height: 44,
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
                Icons.keyboard_arrow_down_rounded,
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
