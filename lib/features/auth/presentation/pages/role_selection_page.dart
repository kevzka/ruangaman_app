import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../auth.dart';

/// Halaman "Pilih Peran" (Figma `S0 - Pilih Peran`).
///
/// Menampilkan logo, nama aplikasi, tagline, dua pilihan peran
/// (Siswa / Guru), dan catatan privasi.
class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  UserRole _selectedRole = UserRole.student;

  void _goToLogin() {
    context.go('${AppRoutes.login}?role=${_selectedRole.value}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.side,
            vertical: AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const SizedBox(height: AppSpacing.s32),
              const AppLogo(),
              const SizedBox(height: AppSpacing.s16),
              Text('RuangAman', style: AppTextStyles.h1),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Tempat aman untuk bercerita',
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s32),
              _RoleOption(
                role: UserRole.student,
                isSelected: _selectedRole == UserRole.student,
                onTap: () => setState(() => _selectedRole = UserRole.student),
              ),
              const SizedBox(height: AppSpacing.s12),
              _RoleOption(
                role: UserRole.teacher,
                isSelected: _selectedRole == UserRole.teacher,
                onTap: () => setState(() => _selectedRole = UserRole.teacher),
              ),
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                label: 'Lanjut',
                icon: Icons.arrow_forward_rounded,
                onPressed: _goToLogin,
              ),
              const SizedBox(height: AppSpacing.s24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.s16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Data terlindungi', style: AppTextStyles.h3),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Identitasmu bisa dirahasiakan. Laporan dan chat yang '
                      'kamu buat hanya bisa diakses dengan kode tiket pribadi.',
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.role,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final bool isSelected;
  final VoidCallback onTap;

  IconData get _icon =>
      role == UserRole.student ? Icons.school_rounded : Icons.groups_rounded;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryLight : AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Icon(
                  _icon,
                  size: 20,
                  color: isSelected ? AppColors.white : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Saya ${role.shortLabel}',
                      style: AppTextStyles.h3,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      role == UserRole.student
                          ? 'Lapor kejadian dan chat dengan Guru'
                          : 'Tangani laporan dan balas pesan siswa',
                      style: AppTextStyles.small,
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected ? AppColors.primary : AppColors.border,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
