import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Halaman dummy untuk Guru BK (sebelum modul Tiket/Chat/Profil jadi).
class TeacherHomePage extends StatelessWidget {
  const TeacherHomePage({super.key, this.name, this.phone});

  final String? name;
  final String? phone;

  Future<void> _signOut(BuildContext context) async {
    await AuthScope.read(context).signOut();
    if (!context.mounted) return;
    context.go(AppRoutes.role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Beranda Guru BK'),
        actions: <Widget>[
          IconButton(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
            color: AppColors.textSecondary,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Halo, ${name?.isNotEmpty == true ? name : 'Guru BK'}!',
                style: AppTextStyles.h1,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                phone?.isNotEmpty == true
                    ? 'Nomor HP terdaftar: $phone'
                    : 'Selamat datang di RuangAman.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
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
                    Text('Modul guru segera hadir', style: AppTextStyles.h3),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Halaman ini masih dummy. Fitur Tiket, Chat, dan '
                      'Profil akan menyusul.',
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
