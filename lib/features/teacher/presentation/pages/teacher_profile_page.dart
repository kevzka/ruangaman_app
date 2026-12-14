import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../widgets/teacher_profile_row.dart';

/// Halaman "Profil" untuk akun guru.
///
/// Sumber desain: Figma `antiBully` -> `14 Prototype Guru BK` -> frame `G7`
/// (`16:641`, 360 x 800).
///
/// Isi halaman:
/// - Header "Profil".
/// - Avatar inisial (pill), nama lengkap, jabatan, dan nama sekolah.
/// - Kartu menu: "Notifikasi laporan", "Keamanan akun", "Bantuan & panduan".
/// - CTA "Keluar" (outline merah).
class TeacherProfilePage extends StatefulWidget {
  const TeacherProfilePage({super.key});

  @override
  State<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends State<TeacherProfilePage> {
  @override
  Widget build(BuildContext context) {
    final account = AuthScope.read(context).account;

    final String fullName = account?.fullName.trim().isNotEmpty == true
        ? account!.fullName.trim()
        : AppConfig.teacherLabel;

    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.side,
            AppSpacing.s16,
            AppSpacing.side,
            AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Profil', style: AppTextStyles.h1),
              const SizedBox(height: AppSpacing.s16),
              Center(child: _buildAvatar(_initials(fullName))),
              const SizedBox(height: AppSpacing.s12),
              Center(
                child: Text(
                  fullName,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h2,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Center(
                child: Text(
                  AppConfig.teacherJobTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Center(
                child: Text(
                  AppConfig.defaultSchoolName,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              _buildMenuCard(),
              const SizedBox(height: AppSpacing.s16),
              _buildSignOutButton(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 3, // Profil
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildAvatar(String initials) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFE4ECF4),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        initials,
        style: AppTextStyles.h2.copyWith(
          fontSize: 24,
          color: const Color(0xFF3E6A99),
        ),
      ),
    );
  }

  Widget _buildMenuCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          TeacherProfileRow(
            label: 'Notifikasi laporan',
            onTap: () => context.go(AppRoutes.teacherProfileNotifications),
          ),
          const Divider(height: 1, color: Color(0xFFE6EAF0)),
          TeacherProfileRow(
            label: 'Keamanan akun',
            onTap: () => context.go(AppRoutes.teacherProfileSecurity),
          ),
          const Divider(height: 1, color: Color(0xFFE6EAF0)),
          TeacherProfileRow(
            label: 'Bantuan & panduan',
            onTap: () => context.go(AppRoutes.teacherProfileHelp),
          ),
        ],
      ),
    );
  }

  Widget _buildSignOutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: _signOut,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.bigButton),
          ),
        ),
        child: Text(
          'Keluar',
          style: AppTextStyles.h2.copyWith(
            fontSize: 18,
            color: AppColors.danger,
          ),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await AuthScope.read(context).signOut();
    if (!mounted) return;
    context.go(AppRoutes.role);
  }

  /// Inisial nama untuk avatar: dua huruf pertama.
  String _initials(String fullName) {
    final List<String> parts = fullName
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }
}
