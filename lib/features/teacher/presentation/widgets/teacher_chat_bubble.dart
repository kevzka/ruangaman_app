import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Gelembung pesan pada ruang chat guru.
/// Guru di kanan (biru muda), siswa di kiri (putih + border).
///
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G6`).
class TeacherChatBubble extends StatelessWidget {
  const TeacherChatBubble({
    super.key,
    required this.text,
    this.isFromTeacher = false,
    this.senderName,
  });

  /// Isi pesan.
  final String text;

  /// True bila pesan berasal dari guru.
  final bool isFromTeacher;

  /// Nama pengirim (sudah dimasking database).
  final String? senderName;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isFromTeacher ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: isFromTeacher ? const Color(0xFFEAF1F9) : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: isFromTeacher
              ? null
              : Border.all(color: const Color(0xFFE3E8EE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (!isFromTeacher && (senderName ?? '').isNotEmpty) ...<Widget>[
              Text(
                senderName!,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.primary,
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
