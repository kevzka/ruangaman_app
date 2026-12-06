import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_theme.dart';

/// Tombol utama RadiusAman.
/// Default: fill primary, teks putih, radius 24 (Big Button).
/// Secondary: transparan, stroke 1px primary, teks primary.
enum AppButtonVariant { primary, secondary, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isFullWidth = true,
    this.height = 48,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isFullWidth;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;

    late final Color bg;
    late final Color fg;
    late final Color? borderColor;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = enabled ? AppColors.primary : const Color(0xFFE4EAE7);
        fg = enabled ? AppColors.white : const Color(0xFF8A9A95);
        borderColor = null;
      case AppButtonVariant.secondary:
        bg = Colors.transparent;
        fg = enabled ? AppColors.primary : const Color(0xFF8A9A95);
        borderColor = enabled ? AppColors.primary : const Color(0xFFCBD2D9);
      case AppButtonVariant.danger:
        bg = enabled ? AppColors.danger : const Color(0xFFE4EAE7);
        fg = AppColors.white;
        borderColor = null;
    }

    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.s8),
        ],
        Text(label, style: AppTextStyles.button.copyWith(color: fg)),
      ],
    );

    return SizedBox(
      width: isFullWidth ? double.infinity : null,
      height: height,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.bigButton),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.bigButton),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.bigButton),
              border: borderColor == null
                  ? null
                  : Border.all(color: borderColor, width: 1),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
