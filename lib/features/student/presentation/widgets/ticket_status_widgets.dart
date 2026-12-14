import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../state/student_ticket_status_controller.dart';

/// Kartu ringkasan laporan pada state "Ditemukan" (S4 D).
///
/// Menampilkan kode tiket, kategori laporan, waktu dibuat, dan badge status.
class TicketSummaryCard extends StatelessWidget {
  const TicketSummaryCard({
    super.key,
    required this.ticketCode,
    required this.categoryLabel,
    required this.dateLabel,
    required this.statusLabel,
    required this.statusColor,
  });

  final String ticketCode;
  final String categoryLabel;
  final String dateLabel;
  final String statusLabel;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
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
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              _StatusBadge(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  categoryLabel,
                  style: AppTextStyles.small.copyWith(fontSize: 13),
                ),
              ),
              Text(
                dateLabel,
                style: AppTextStyles.small.copyWith(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Badge status laporan, mis. "Diproses" (oranye) atau "Selesai" (hijau).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.small.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }
}

/// Kartu "Riwayat laporan" berisi timeline status.
class ReportTimelineCard extends StatelessWidget {
  const ReportTimelineCard({super.key, required this.entries});

  final List<ReportTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Riwayat laporan', style: AppTextStyles.h3.copyWith(fontSize: 14)),
          const SizedBox(height: AppSpacing.s16),
          for (int i = 0; i < entries.length; i++)
            _TimelineRow(
              entry: entries[i],
              isLast: i == entries.length - 1,
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.isLast});

  final ReportTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color textColor =
        entry.isPending ? AppColors.textSecondary : AppColors.text;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Column(
              children: <Widget>[
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: entry.color,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.title,
                    style: AppTextStyles.label.copyWith(color: textColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.dateLabel,
                    style: AppTextStyles.small.copyWith(fontSize: 12),
                  ),
                  if (entry.subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      entry.subtitle!,
                      style: AppTextStyles.small.copyWith(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
