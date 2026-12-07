import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Hero "Kamu tidak sendirian." di Beranda Siswa.
/// Sumber desain: Figma `13 Prototype Student App` → `S1 - Beranda Siswa`.
class StudentHeroCard extends StatelessWidget {
  const StudentHeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F9),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Kamu tidak sendirian.',
            style: AppTextStyles.h1.copyWith(fontSize: 26),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Ceritakan apa yang terjadi. Identitasmu bisa dirahasiakan.',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
