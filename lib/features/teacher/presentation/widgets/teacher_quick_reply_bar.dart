import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Chip jawaban cepat pada ruang chat guru (Figma `G6`: 4 chip).
class TeacherQuickReplyChip extends StatelessWidget {
  const TeacherQuickReplyChip({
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
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.primary),
        ),
        child: Text(
          label,
          style: AppTextStyles.body.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Daftar chip jawaban cepat untuk guru.
class TeacherQuickReplyBar extends StatelessWidget {
  const TeacherQuickReplyBar({super.key, required this.onSelected});

  final ValueChanged<String> onSelected;

  static const List<String> _labels = <String>[
    'Terima kasih',
    'Kamu aman di sini',
    'Ceritakan lebih lanjut',
    'Bisa bertemu langsung',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s12,
        AppSpacing.s12,
        AppSpacing.s8,
      ),
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: <Widget>[
          for (final String label in _labels)
            TeacherQuickReplyChip(label: label, onTap: () => onSelected(label)),
        ],
      ),
    );
  }
}
