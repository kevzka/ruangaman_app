import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Chip jawaban cepat pada ruang chat (Figma: `Quick Reply - ...`).
class ChatQuickReplyChip extends StatelessWidget {
  const ChatQuickReplyChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
  constraints: const BoxConstraints(minHeight: 44),
  padding: const EdgeInsets.symmetric(
    horizontal: AppSpacing.s12,
    vertical: AppSpacing.s8,
  ),
  decoration: BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(AppRadius.pill),
    border: Border.all(color: AppColors.primary),
  ),
  child: Center(
    widthFactor: 1.0, // Membuat lebar mengikuti ukuran child (Text), tidak melar ke parent
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: AppTextStyles.small.copyWith(
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
),
    );
  }
}

/// Daftar chip jawaban cepat yang dapat dipilih siswa.
class ChatQuickReplyBar extends StatelessWidget {
  const ChatQuickReplyBar({super.key, required this.onSelected});

  final ValueChanged<String> onSelected;

  static const List<String> _labels = <String>[
    'Bantuan sekarang',
    'Aku mau cerita dulu',
    'Apakah identitasku aman?',
    'Terima kasih, Bu',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s8,
        AppSpacing.s12,
        AppSpacing.s8,
      ),
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: <Widget>[
          for (final String label in _labels)
            ChatQuickReplyChip(label: label, onTap: () => onSelected(label)),
        ],
      ),
    );
  }
}
