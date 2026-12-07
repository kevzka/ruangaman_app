import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Gelembung pesan pada ruang chat siswa.
///
/// Sumber data: `report_messages_masked` (identitas sudah dimasking DB).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.text,
    required this.isFromTeacher,
    this.senderName,
    this.isSystem = false,
  });

  final String text;

  /// True bila pesan dikirim oleh guru (bubble di kiri).
  final bool isFromTeacher;

  /// Nama pengirim yang sudah dimasking ("Siswa Anonim" / nama guru).
  final String? senderName;

  /// Pesan sistem (contoh: perubahan status laporan) ditampilkan di tengah.
  final bool isSystem;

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
          ],
        ),
      ),
    );
  }
}
