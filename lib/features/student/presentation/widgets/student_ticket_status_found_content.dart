import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../state/student_ticket_status_controller.dart';
import 'ticket_status_widgets.dart';

/// Found-state ticket details shared by the ticket status and report list pages.
class StudentTicketStatusFoundContent extends StatelessWidget {
  const StudentTicketStatusFoundContent({
    super.key,
    required this.report,
    required this.onContinueChat,
  });

  final Report report;
  final VoidCallback onContinueChat;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        TicketSummaryCard(
          ticketCode: report.ticketCode,
          categoryLabel: report.category.label,
          dateLabel: _formatDate(report.createdAt),
          statusLabel: report.displayStatusLabel,
          statusColor: _statusColor(report),
        ),
        const SizedBox(height: AppSpacing.s16),
        ReportTimelineCard(entries: _timelineEntries(report)),
        const SizedBox(height: AppSpacing.s24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: onContinueChat,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF47637F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            child: const Text('Lanjutkan Chat', style: AppTextStyles.button),
          ),
        ),
      ],
    );
  }

  List<ReportTimelineEntry> _timelineEntries(Report report) {
    final List<ReportTimelineEntry> entries = <ReportTimelineEntry>[
      ReportTimelineEntry(
        title: 'Laporan dikirim',
        dateLabel: _formatDate(report.createdAt),
        color: const Color(0xFF4E9E7F),
      ),
    ];

    if (report.isHandled) {
      entries.add(
        ReportTimelineEntry(
          title: 'Diproses guru',
          dateLabel: _formatDate(
            report.claimedAt ?? report.updatedAt ?? report.createdAt,
          ),
          color: AppColors.warning,
        ),
      );
    }

    if (report.status.isFinished) {
      entries.add(
        ReportTimelineEntry(
          title: 'Selesai',
          dateLabel: _formatDate(
            report.resolvedAt ?? report.updatedAt ?? report.createdAt,
          ),
          color: AppColors.secondary,
        ),
      );
    } else {
      entries.add(
        const ReportTimelineEntry(
          title: 'Selesai',
          dateLabel: 'Menunggu tindak lanjut',
          color: AppColors.border,
          isPending: true,
        ),
      );
    }

    return entries;
  }

  Color _statusColor(Report report) {
    if (report.status.isFinished) return AppColors.secondary;
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return AppColors.warning;
    }
    return AppColors.primary;
  }

  String _formatDate(DateTime value) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final DateTime date = value.toLocal();
    final String hh = date.hour.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year}, $hh:$mm';
  }
}
