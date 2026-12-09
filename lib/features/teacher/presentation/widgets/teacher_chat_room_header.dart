import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../widgets/teacher_stat_card.dart';

/// Status tiket pada ruang chat guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G6`).
enum TeacherChatStatus {
  baru('Baru', TeacherPalette.statusBaru),
  diproses('Diproses', TeacherPalette.statusDiproses),
  selesai('Selesai', TeacherPalette.statusSelesai);

  const TeacherChatStatus(this.label, this.color);

  final String label;
  final Color color;
}

/// Header ruang chat guru.
/// Memuat tombol kembali, kode tiket, nama pelapor (sudah dimasking), badge
/// status yang bisa diubah, dan tombol menu.
class TeacherChatRoomHeader extends StatelessWidget {
  const TeacherChatRoomHeader({
    super.key,
    required this.ticketCode,
    required this.status,
    required this.onBack,
    this.studentName,
    this.onStatusTap,
    this.onMenuTap,
  });

  final String ticketCode;
  final TeacherChatStatus status;
  final VoidCallback onBack;

  /// Nama pelapor dari database (sudah dimasking menjadi "Siswa Anonim").
  final String? studentName;

  final VoidCallback? onStatusTap;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s12,
      ),
      child: Row(
        children: <Widget>[
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Icon(
                Icons.keyboard_double_arrow_up_rounded,
                color: AppColors.text,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  ticketCode,
                  style: AppTextStyles.h3.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitle(),
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          InkWell(
            onTap: onStatusTap,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              constraints: const BoxConstraints(minHeight: 30),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s8,
              ),
              decoration: BoxDecoration(
                color: status.color,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                status.label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          InkWell(
            onTap: onMenuTap,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Icon(
                Icons.more_horiz_rounded,
                color: AppColors.text,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Subjudul header: nama pelapor, default "Siswa anonim".
  String _subtitle() {
    final String name = (studentName ?? '').trim();
    if (name.isEmpty) return 'Siswa anonim';
    return name;
  }
}
