import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../reports/domain/entities/report.dart';

/// Kartu satu laporan pada halaman "Laporan Saya".
///
/// Sumber desain: Figma `13 Prototype Student App` -> `Laporan Saya`
/// (frame `30:81`), kartu "Report Card".
class StudentReportCard extends StatelessWidget {
  const StudentReportCard({
    super.key,
    required this.title,
    required this.ticketCode,
    required this.statusLabel,
    required this.statusMessage,
    this.origin = ReportOrigin.form,
    this.onTap,
  });

  /// Judul laporan.
  final String title;

  /// Kode tiket laporan.
  final String ticketCode;

  /// Label status, misalnya "Baru", "Diproses", "Selesai".
  final String statusLabel;

  /// Pesan sistem yang menjelaskan status terakhir laporan.
  final String statusMessage;

  /// Asal tiket: Form Laporan atau Chat Langsung.
  final ReportOrigin origin;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final _StatusBadgeStyle badge = _StatusBadgeStyle.of(statusLabel);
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
            border: Border.all(color: const Color(0xFFE6EAF0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF283431),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: badge.background,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          statusLabel,
                          style: AppTextStyles.small.copyWith(
                            fontWeight: FontWeight.w600,
                            color: badge.foreground,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: badge.foreground.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Kode tiket $ticketCode',
                      style: AppTextStyles.small.copyWith(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                statusMessage,
                style: AppTextStyles.small.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu informasi bantuan pada halaman "Laporan Saya".
///
/// Sumber desain: frame `30:81`, blok `Info - Butuh Bantuan`.
class StudentReportHelpCard extends StatelessWidget {
  const StudentReportHelpCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0F7),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Butuh bantuan?',
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF283431),
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Hubungi guru kapan pun lewat menu Chat.',
            style: AppTextStyles.small.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Warna badge status laporan mengikuti prototype Figma.
class _StatusBadgeStyle {
  const _StatusBadgeStyle(this.background, this.foreground);

  final Color background;
  final Color foreground;

  static _StatusBadgeStyle of(String statusLabel) {
    switch (statusLabel) {
      case 'Selesai':
        return const _StatusBadgeStyle(Color(0xFFD9ECE2), Color(0xFF285F4A));
      case 'Diproses':
        return const _StatusBadgeStyle(Color(0xFFF2C767), Color(0xFF4C2E0E));
      default:
        return const _StatusBadgeStyle(Color(0xFFF2E7D0), Color(0xFF734F28));
    }
  }
}
