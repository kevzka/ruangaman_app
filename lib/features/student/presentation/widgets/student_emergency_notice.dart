import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Catatan darurat di Beranda Siswa.
/// Sumber desain: Figma `13 Prototype Student App` → `S1 - Beranda Siswa`.
class StudentEmergencyNotice extends StatelessWidget {
  const StudentEmergencyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F9),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                'Dalam keadaan darurat, segera hubungi guru atau orang dewasa '
                'terdekat.',
                style: AppTextStyles.body.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
