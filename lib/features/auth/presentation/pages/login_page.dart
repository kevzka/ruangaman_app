import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../auth.dart';

/// Halaman Login (Figma `G1 - Login Guru` / `S5 - Masuk Chat`).
///
/// Isi menyesuaikan peran terpilih (Siswa / Guru). Identitas yang diterima:
/// email sekolah (akun lama) atau nomor HP (akun hasil register baru).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.role = UserRole.student});

  final UserRole role;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _identifierController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty &&
      !_isSubmitting;

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final AuthController controller = AuthScope.read(context);
    final bool success = await controller.signIn(
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      final bool isTeacher = controller.account?.role == UserRole.teacher;
      context.go(isTeacher ? AppRoutes.teacher : AppRoutes.student);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorMessage = controller.errorMessage ?? 'Gagal masuk. Coba lagi.';
    });
  }

  void _goToRegister() {
    context.go('${AppRoutes.register}?role=${widget.role.value}');
  }

  @override
  Widget build(BuildContext context) {
    final bool isTeacher = widget.role == UserRole.teacher;

    return Scaffold(
      backgroundColor: isTeacher
          ? AppColors.backgroundMint
          : AppColors.backgroundSoft,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.side,
            vertical: AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: AppSpacing.s16),
              Center(child: AppLogo(size: 56)),
              const SizedBox(height: AppSpacing.s16),
              Center(child: Text('RuangAman', style: AppTextStyles.h1)),
              const SizedBox(height: AppSpacing.s4),
              Center(
                child: Text(
                  isTeacher ? 'Portal Guru' : 'Portal Siswa',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s32),
              AppTextField(
                label: 'Nomor HP',
                hintText: '08123456789',
                controller: _identifierController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: 'Kata sandi',
                hintText: 'Minimal 8 karakter',
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _handleSubmit(),
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: AppSpacing.s12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                label: _isSubmitting ? 'Memproses...' : 'Masuk',
                onPressed: _canSubmit ? _handleSubmit : null,
              ),
              const SizedBox(height: AppSpacing.s16),
              GestureDetector(
                onTap: _goToRegister,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Belum punya akun? Daftar',
                    style: AppTextStyles.link,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => context.go(AppRoutes.role),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kembali ke pilihan peran',
                    style: AppTextStyles.link,
                  ),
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
                    Text('Data terlindungi', style: AppTextStyles.h3),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Identitas siswa yang mengurus laporan anonim '
                      'tidak pernah ditampilkan, bahkan untuk Guru.',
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
