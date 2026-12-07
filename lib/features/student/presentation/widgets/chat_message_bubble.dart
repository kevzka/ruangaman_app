import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Siapa pengirim pesan pada ruang chat.
enum ChatMessageAuthor { guru, siswa }

/// Satu pesan pada ruang chat.
class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.author,
    this.isSystem = false,
  });

  final String text;
  final ChatMessageAuthor author;

  /// Pesan sistem (contoh: perubahan status laporan) ditampilkan di tengah.
  final bool isSystem;
}

/// Gelembung pesan: guru di kiri (putih + border), siswa di kanan (biru muda).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        child: Center(
          child: Text(
            message.text,
            textAlign: TextAlign.center,
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final bool fromTeacher = message.author == ChatMessageAuthor.guru;

    return Align(
      alignment: fromTeacher ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: fromTeacher ? AppColors.white : const Color(0xFFEAF1F9),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: fromTeacher
              ? Border.all(color: const Color(0xFFE3E8EE))
              : null,
        ),
        child: Text(message.text, style: AppTextStyles.body),
      ),
    );
  }
}
