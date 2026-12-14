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
/// - Header "Profil" dengan subjudul peran.
/// - Avatar inisial, nama lengkap, jabatan, dan nama sekolah.
/// - Menu: "Notifikasi laporan", "Keamanan akun", dan "Bantuan & panduan".
/// - CTA "Keluar Akun" (outline merah).
class TeacherProfilePage extends StatefulWidget {
  const TeacherProfilePage({super.key});

  @override
  State<TeacherProfilePage> createState() => _TeacherProfilePageState();
}

class _TeacherProfilePageState extends State<TeacherProfilePage> {
  String get _fullName {
    final String name = AuthScope.read(context).account?.fullName.trim() ?? '';
    return name.isEmpty ? AppConfig.teacherLabel : name;
  }

  String get _initials {
    final List<String> parts = _fullName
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 3, // Profil
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s12,
        AppSpacing.side,
        AppSpacing.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Profil', style: AppTextStyles.h1),
          const SizedBox(height: AppSpacing.s4),
          Text(
            AppConfig.teacherLabel,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            _buildAvatar(),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _fullName,
                    style: AppTextStyles.h3.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppConfig.teacherJobTitle,
                    style: AppTextStyles.small.copyWith(fontSize: 13),
                  ),
                  Text(
                    AppConfig.defaultSchoolName,
                    style: AppTextStyles.small.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        TeacherProfileRow(
          label: 'Notifikasi laporan',
          onTap: () => context.go(AppRoutes.teacherProfileNotifications),
        ),
        const SizedBox(height: AppSpacing.s12),
        TeacherProfileRow(
          label: 'Keamanan akun',
          onTap: () => context.go(AppRoutes.teacherProfileSecurity),
        ),
        const SizedBox(height: AppSpacing.s12),
        TeacherProfileRow(
          label: 'Bantuan & panduan',
          onTap: () => context.go(AppRoutes.teacherProfileHelp),
        ),
        const SizedBox(height: AppSpacing.s16),
        _buildSignOutButton(),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF3E6A99),
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        style: AppTextStyles.body.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }

  Widget _buildSignOutButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: _signOut,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
        ),
        child: Text(
          'Keluar Akun',
          style: AppTextStyles.button.copyWith(color: AppColors.danger),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await AuthScope.read(context).signOut();
    if (!mounted) return;
    context.go(AppRoutes.role);
  }
}
