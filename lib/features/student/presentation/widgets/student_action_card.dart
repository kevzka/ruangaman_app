import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kartu aksi utama di Beranda Siswa.
/// Sumber desain: Figma `13 Prototype Student App` → `S1 - Beranda Siswa`.
class StudentActionCard extends StatelessWidget {
  const StudentActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.iconBackground,
    this.iconColor,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Color? iconBackground;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: const Color(0xFFE3E8EE)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                if (icon != null ||
                    iconBackground != null ||
                    iconColor != null) ...[
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: icon != null
                        ? Icon(icon, size: 24, color: iconColor)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.s16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(title, style: AppTextStyles.h3),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        subtitle,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.s8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
