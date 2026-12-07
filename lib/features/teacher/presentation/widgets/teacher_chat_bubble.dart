import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Siapa pengirim pesan pada ruang chat guru.
enum TeacherChatAuthor { guru, siswa }

/// Satu pesan pada ruang chat guru.
class TeacherChatMessage {
  const TeacherChatMessage({
    required this.text,
    required this.author,
    this.isSystem = false,
  });

  final String text;
  final TeacherChatAuthor author;

  /// Pesan sistem (mis. perubahan status laporan) ditampilkan di tengah.
  final bool isSystem;
}

/// Gelembung pesan pada ruang chat guru.
/// Guru di kanan (biru muda), siswa di kiri (putih + border).
class TeacherChatBubble extends StatelessWidget {
  const TeacherChatBubble({super.key, required this.message});

  final TeacherChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        child: Center(
          child: Text(
            message.text,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final bool fromTeacher = message.author == TeacherChatAuthor.guru;

    return Align(
      alignment: fromTeacher ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: fromTeacher ? const Color(0xFFEAF1F9) : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: fromTeacher ? null : Border.all(color: const Color(0xFFE3E8EE)),
        ),
        child: Text(message.text, style: AppTextStyles.body),
      ),
    );
  }
}
