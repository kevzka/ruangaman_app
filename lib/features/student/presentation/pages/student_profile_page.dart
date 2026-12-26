import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/student_profile_controller.dart';
import '../widgets/profile_widgets.dart';

/// Halaman "Profil Saya" untuk akun siswa.
///
/// Sumber desain: Figma `antiBully` -> `13 Prototype Student App`
/// -> frame `Profil Saya` (`30:119`, 360 x 800).
///
/// Isi halaman:
/// - Header "Profil" dengan subjudul peran.
/// - Avatar inisial, nama, dan baris kelas/NIS.
/// - Menu: Status Akun, Mode Anonim, Notifikasi, Bahasa, Bantuan,
///   Tentang RuangAman.
/// - CTA "Keluar Akun".
class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  late final StudentProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StudentProfileController();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await AuthScope.read(context).signOut();
    if (!mounted) return;
    context.go(AppRoutes.role);
  }

  /// Nama lengkap akun yang sedang login.
  String get _fullName {
    final String name = AuthScope.read(context).account?.fullName.trim() ?? '';
    return name.isEmpty ? 'Siswa' : name;
  }

  /// Baris kelas/NIS. Data kelas belum tersedia di backend sehingga
  /// ditampilkan dari NIS bila ada, tanpa mengarang nilai.
  String get _classLine {
    final String? nis = AuthScope.read(context).account?.nis?.trim();
    if (nis == null || nis.isEmpty) return 'Siswa';
    return 'Siswa - NIS $nis';
  }

  /// Subjudul header: peran siswa.
  String get _roleSubtitle => AppConfig.studentLabel;

  String get _initials {
    final List<String> parts = _fullName
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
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
          Text('Profil', style: AppTextStyles.h3.copyWith(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            _roleSubtitle,
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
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
            ProfileAvatar(initials: _initials),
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
                    _classLine,
                    style: AppTextStyles.small.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        const ProfileMenuRow(label: 'Status Akun', value: 'Aktif'),
        const SizedBox(height: AppSpacing.s12),
        ProfileMenuRow(
          label: 'Mode Anonim',
          trailing: ProfileToggle(
            value: _controller.anonymousMode,
            onChanged: _controller.setAnonymousMode,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        ProfileMenuRow(
          label: 'Notifikasi',
          trailing: ProfileToggle(
            value: _controller.notificationsEnabled,
            onChanged: _controller.setNotificationsEnabled,
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        const ProfileMenuRow(label: 'Bahasa', value: 'Indonesia'),
        const SizedBox(height: AppSpacing.s12),
        ProfileMenuRow(
          label: 'Bantuan',
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 22,
          ),
          onTap: _showHelp,
        ),
        const SizedBox(height: AppSpacing.s12),
        ProfileMenuRow(
          label: 'Tentang RuangAman',
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 22,
          ),
          onTap: _showAbout,
        ),
        const SizedBox(height: AppSpacing.s16),
        _buildSignOutButton(),
      ],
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

  void _showHelp() {
    _showInfoSheet(
      'Bantuan',
      'Hubungi guru atau wali kelasmu bila kamu membutuhkan bantuan '
          'mengenai cara menggunakan aplikasi RuangAman.',
    );
  }

  void _showAbout() {
    _showInfoSheet(
      'Tentang RuangAman',
      'RuangAman adalah ruang aman untuk melapor dan berbagi setiap '
          'perundungan yang kamu alami atau lihat di sekolah.',
    );
  }

  void _showInfoSheet(String title, String message) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppTextStyles.h2),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
