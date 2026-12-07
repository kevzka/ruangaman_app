import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import 'teacher_stat_card.dart';

/// Status tiket laporan yang dipakai pada Beranda Guru.
enum TeacherReportStatus {
  baru('Baru', TeacherPalette.statusBaru),
  diproses('Diproses', TeacherPalette.statusDiproses),
  selesai('Selesai', TeacherPalette.statusSelesai);

  const TeacherReportStatus(this.label, this.color);

  final String label;
  final Color color;
}

/// Kartu laporan pada daftar "Perlu ditindaklanjuti".
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G2`) -> `G2`.
class TeacherReportCard extends StatelessWidget {
  const TeacherReportCard({
    super.key,
    required this.ticketCode,
    required this.title,
    required this.dateLabel,
    required this.timeLabel,
    required this.source,
    required this.status,
    this.onTap,
  });

  final String ticketCode;
  final String title;
  final String dateLabel;
  final String timeLabel;
  final String source;
  final TeacherReportStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: TeacherPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      ticketCode,
                      style: AppTextStyles.h3.copyWith(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  _StatusBadge(status: status),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s4,
                children: <Widget>[
                  Text(title, style: AppTextStyles.h3),
                  Text(
                    '$dateLabel â€¢ $timeLabel',
                    style: AppTextStyles.small,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Row(
                children: <Widget>[
                  const _AnonymousChip(),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      source,
                      style: AppTextStyles.small,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final TeacherReportStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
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
        style: AppTextStyles.small.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AnonymousChip extends StatelessWidget {
  const _AnonymousChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: TeacherPalette.chipBackground,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: TeacherPalette.cardBorder),
      ),
      child: Text(
        'Anonim',
        style: AppTextStyles.small.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
