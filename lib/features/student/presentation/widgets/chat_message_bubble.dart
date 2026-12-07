import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../reports/domain/entities/report.dart';

/// Gelembung pesan pada ruang chat siswa.
///
/// Sumber data: `report_messages_masked` (identitas sudah dimasking DB).
///
/// Untuk pesan siswa, gelembung menampilkan **indikator pengiriman** di
/// sudut bawah kiri:
/// - `sending` → spinner kecil (pesan sedang dikirim),
/// - `sent` → ikon *single check* (pesan sudah tersimpan di server),
/// - `failed` → ikon tanda silang (pesan gagal dikirim).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.text,
    required this.isFromTeacher,
    this.senderName,
    this.isSystem = false,
    this.deliveryStatus,
  });

  final String text;

  /// True bila pesan dikirim oleh guru (bubble di kiri).
  final bool isFromTeacher;

  /// Nama pengirim yang sudah dimasking ("Siswa Anonim" / nama guru).
  final String? senderName;

  /// Pesan sistem (contoh: perubahan status laporan) ditampilkan di tengah.
  final bool isSystem;

  /// Status pengiriman pesan (hanya untuk pesan siswa).
  final MessageDeliveryStatus? deliveryStatus;

  @override
  Widget build(BuildContext context) {
    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Align(
      alignment: isFromTeacher ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: isFromTeacher ? AppColors.white : const Color(0xFFEAF1F9),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: isFromTeacher
              ? Border.all(color: const Color(0xFFE3E8EE))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (senderName != null && senderName!.isNotEmpty) ...<Widget>[
              Text(
                senderName!,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
            ],
            Text(text, style: AppTextStyles.body),
            if (!isFromTeacher && deliveryStatus != null) ...<Widget>[
              const SizedBox(height: AppSpacing.s4),
              Align(
                alignment: Alignment.bottomRight,
                child: _DeliveryIndicator(status: deliveryStatus!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ikon status pengiriman di sudut bawah kiri gelembung pesan.
class _DeliveryIndicator extends StatelessWidget {
  const _DeliveryIndicator({required this.status});

  final MessageDeliveryStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return Semantics(
          label: 'Pesan sedang dikirim',
          child: const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
        );
      case MessageDeliveryStatus.sent:
        return Semantics(
          label: 'Pesan terkirim',
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: AppColors.textSecondary,
          ),
        );
      case MessageDeliveryStatus.failed:
        return Semantics(
          label: 'Pesan gagal dikirim',
          child: const Icon(
            Icons.error_outline_rounded,
            size: 14,
            color: Color(0xFFD9534F),
          ),
        );
    }
  }
}
