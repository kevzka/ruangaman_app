import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../reports/domain/entities/report.dart';
import 'teacher_stat_card.dart';

/// Mengambil lokasi kejadian dari metadata deskripsi laporan.
///
/// Deskripsi laporan ditulis form S2 dengan format:
/// ```
/// <kronologi>
/// ---
/// Lokasi: <lokasi>
/// Waktu: <waktu>
/// Bukti: <bukti>
/// ```
String reportLocationLabel(Report report) {
  final String description = report.description;
  final int separator = description.indexOf('---');
  if (separator < 0) return '';
  for (final String rawLine
      in description.substring(separator + 3).split('\n')) {
    final String line = rawLine.trim();
    if (line.toLowerCase().startsWith('lokasi:')) {
      return line.substring(line.indexOf(':') + 1).trim();
    }
  }
  return '';
}

/// Warna badge status laporan pada daftar guru (G3).
class TeacherListStatusPalette {
  const TeacherListStatusPalette._();

  static const Color baruBg = Color(0xFF3E6A99);
  static const Color baruFg = Color(0xFFFFFFFF);
  static const Color diprosesBg = Color(0xFFE9A23B);
  static const Color diprosesFg = Color(0xFFFFFFFF);
  static const Color selesaiBg = Color(0xFF6BB39B);
  static const Color selesaiFg = Color(0xFFFFFFFF);
}

/// Kartu laporan pada daftar "Laporan" guru (G3).
///
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G3`).
class TeacherReportListCard extends StatelessWidget {
  const TeacherReportListCard({
    super.key,
    required this.report,
    required this.dateLabel,
    required this.timeLabel,
    this.onTap,
  });

  final Report report;
  final String dateLabel;
  final String timeLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String location = reportLocationLabel(report);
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
                      report.ticketCode,
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  _StatusBadge(report: report),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s4,
                children: <Widget>[
                  Text(
                    report.title.isEmpty ? report.category.label : report.title,
                    style: AppTextStyles.h3,
                  ),
                  Text('$dateLabel • $timeLabel', style: AppTextStyles.small),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Row(
                children: <Widget>[
                  _AnonymousChip(isAnonymous: report.isStudentAnonymous),
                  if (location.isNotEmpty) ...<Widget>[
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        location,
                        style: AppTextStyles.small,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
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
  const _StatusBadge({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color foreground;
    switch (report.status) {
      case ReportStatus.open:
        background = TeacherListStatusPalette.baruBg;
        foreground = TeacherListStatusPalette.baruFg;
      case ReportStatus.claimed:
      case ReportStatus.inProgress:
        background = TeacherListStatusPalette.diprosesBg;
        foreground = TeacherListStatusPalette.diprosesFg;
      case ReportStatus.resolved:
      case ReportStatus.closed:
        background = TeacherListStatusPalette.selesaiBg;
        foreground = TeacherListStatusPalette.selesaiFg;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            report.status.label,
            style: AppTextStyles.small.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnonymousChip extends StatelessWidget {
  const _AnonymousChip({required this.isAnonymous});

  final bool isAnonymous;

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
        isAnonymous ? 'Anonim' : 'Teridentifikasi',
        style: AppTextStyles.small.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Chip filter status pada baris filter G3.
class TeacherFilterChip extends StatelessWidget {
  const TeacherFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFD5DCE4),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: selected ? AppColors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol pembuka bottom sheet filter (ikon slider) di ujung baris filter.
class TeacherFilterButton extends StatelessWidget {
  const TeacherFilterButton({
    super.key,
    required this.onTap,
    this.active = false,
  });

  final VoidCallback onTap;

  /// True bila filter tambahan sedang aktif.
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.primaryLight : AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: 48,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: active ? AppColors.primary : const Color(0xFFD5DCE4),
            ),
          ),
          child: Icon(
            Icons.tune_rounded,
            size: 22,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Empty state G3 (Figma `G3EMPTY`).
class TeacherReportEmptyState extends StatelessWidget {
  const TeacherReportEmptyState({super.key, this.onRefresh});

  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s32,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 88,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppRadius.bigButton),
            ),
            child: const Icon(
              Icons.inbox_outlined,
              color: Color(0xFF3E6A99),
              size: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            'Belum ada laporan',
            textAlign: TextAlign.center,
            style: AppTextStyles.h2,
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'Laporan yang siswa kirim akan otomatis muncul di sini.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          if (onRefresh != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s24),
            TextButton(
              onPressed: onRefresh,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(44, 44),
              ),
              child: const Text('Muat ulang'),
            ),
          ],
        ],
      ),
    );
  }
}
