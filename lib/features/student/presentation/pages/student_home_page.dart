import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import '../widgets/student_action_card.dart';
import '../widgets/student_emergency_notice.dart';
import '../widgets/student_hero_card.dart';

/// Beranda Siswa.
/// Sumber desain: Figma `13 Prototype Student App` → `S1 - Beranda Siswa` (360 x 800).
class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key, this.name, this.phone});

  final String? name;
  final String? phone;

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  int _tabIndex = 0;

  Future<void> _signOut() async {
    await AuthScope.read(context).signOut();
    if (!mounted) return;
    context.go(AppRoutes.role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: _tabIndex == 0 ? _buildBeranda() : _buildComingSoon(),
      ),
      bottomNavigationBar: StudentBottomNav(
        currentIndex: _tabIndex,
        onSelected: (int index) => setState(() => _tabIndex = index),
      ),
    );
  }

  Widget _buildBeranda() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const StudentHeroCard(),
          const SizedBox(height: AppSpacing.s16),
          StudentActionCard(
            title: 'Lapor Kejadian',
            subtitle: 'Laporkan perundungan yang kamu alami atau lihat',
            icon: Icons.format_align_left_rounded,
            iconBackground: const Color(0xFFEAF1F9),
            iconColor: AppColors.primary,
            onTap: () => _showInfo(
              'Lapor Kejadian',
              'Form pelaporan (S2) sedang disiapkan.',
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          StudentActionCard(
            title: 'Chat dengan Guru BK',
            subtitle: 'Ngobrol secara aman dan rahasia',
            icon: Icons.chat_bubble_rounded,
            iconBackground: const Color(0xFFE6F3EE),
            iconColor: AppColors.secondary,
            onTap: () => context.go(AppRoutes.studentChat),
          ),
          const SizedBox(height: AppSpacing.s16),
          StudentActionCard(
            title: 'Cek Status Tiket',
            subtitle: 'Lihat perkembangan laporanmu',
            icon: Icons.keyboard_arrow_down_rounded,
            iconBackground: AppColors.white,
            iconColor: AppColors.textSecondary,
            trailing: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            onTap: () => _showInfo(
              'Cek Status Tiket',
              'Pengecekan status tiket (S4) sedang disiapkan.',
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          const StudentEmergencyNotice(),
          const SizedBox(height: AppSpacing.s16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                textStyle: AppTextStyles.small.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoon() {
    final List<String> labels = <String>[
      'Laporan Saya',
      'Chat Saya',
      'Profil Saya',
    ];
    final String label = labels[_tabIndex - 1];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label, style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'Halaman ini sedang dikerjakan. Kembali ke Beranda untuk '
              'melihat menu utama.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfo(String title, String message) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(
                message,
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s24),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
