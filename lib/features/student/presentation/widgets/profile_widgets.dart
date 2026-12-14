import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Baris menu pada halaman "Profil Saya".
///
/// Sumber desain: Figma `13 Prototype Student App` -> frame `Profil Saya`
/// -> baris "Menu - *".
///
/// Baris ini hanya menampilkan label, nilai opsional, dan trailing widget
/// (chevron atau toggle). Semua aksi ditangani oleh halaman induk.
class ProfileMenuRow extends StatelessWidget {
  const ProfileMenuRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
  });

  /// Label menu, misalnya "Status Akun".
  final String label;

  /// Nilai ringkas di sebelah kanan, misalnya "Aktif".
  final String? value;

  /// Widget di sisi kanan, misalnya chevron atau toggle.
  final Widget? trailing;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Row(
            children: <Widget>[
              Text(
                label,
                style: AppTextStyles.body.copyWith(
                  fontSize: 14,
                  color: AppColors.text,
                ),
              ),
              if (value != null) ...<Widget>[
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ] else
                const Expanded(child: SizedBox.shrink()),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpacing.s8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Toggle ringkas (54 x 28) sesuai prototype.
///
/// Sumber desain: Figma `13 Prototype Student App` -> "Toggle - Anonim"
/// dan "Toggle - Notifikasi".
class ProfileToggle extends StatelessWidget {
  const ProfileToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 54,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? AppColors.primary : const Color(0xFFE4ECF4),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar lingkaran berisi inisial nama.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.size = 72,
  });

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF3E6A99),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: AppTextStyles.body.copyWith(
          fontSize: size * 0.33,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }
}
