import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../auth.dart';

/// Halaman Register / Daftar Akun.
///
/// Sesuai revisi produk, pendaftaran hanya meminta:
///
/// - Siswa: nama siswa, nomor HP, password.
/// - Guru: nama guru, nomor HP, password.
///
/// Data profil tambahan (email sekolah, NIS, kelas, dan lain-lain)
/// diisi opsional pada halaman Profil setelah akun berhasil dibuat.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.role = UserRole.student});

  final UserRole role;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _serverError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isStudent => widget.role == UserRole.student;

  String get _nameLabel => _isStudent ? 'Nama siswa' : 'Nama guru';

  String get _nameHint => _isStudent ? 'Contoh: Budi Santoso' : 'Contoh: Andi Prasetyo';

  /// Nomor HP Indonesia: diawali `0`, panjang 9-14 digit.
  static final RegExp _phonePattern = RegExp(r'^0\d{8,13}$');

  bool _validate() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty
          ? 'Wajib isi ${_nameLabel.toLowerCase()}.'
          : null;
      final String phone = _phoneController.text.trim();
      _phoneError = !_phonePattern.hasMatch(phone)
          ? 'Masukkan nomor HP yang valid, contoh: 08123456789.'
          : null;
      _passwordError = _passwordController.text.length < 8
          ? 'Kata sandi minimal 8 karakter.'
          : null;
    });
    return _nameError == null && _phoneError == null && _passwordError == null;
  }

  Future<void> _handleSubmit() async {
    if (!_validate()) return;
    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    final AuthController controller = AuthScope.read(context);
    final bool success = await controller.register(
      fullName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text,
      role: widget.role,
    );

    if (!mounted) return;

    if (success) {
      final bool isTeacher = controller.account?.role == UserRole.teacher;
      context.go(isTeacher ? AppRoutes.teacher : AppRoutes.student);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _serverError = controller.errorMessage ?? 'Pendaftaran gagal. Coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.go('${AppRoutes.login}?role=${widget.role.value}'),
          icon: const Icon(Icons.arrow_back_rounded),
          color: AppColors.text,
          tooltip: 'Kembali',
        ),
        title: const Text('Daftar Akun'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.side,
            AppSpacing.s8,
            AppSpacing.side,
            AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SizedBox(height: AppSpacing.s8),
              Center(child: AppLogo(size: 56)),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Daftar sebagai ${widget.role.shortLabel}',
                style: AppTextStyles.h2,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Cukup nama dan nomor HP. Data lain bisa kamu lengkapi '
                'nanti di halaman Profil.',
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              AppTextField(
                label: _nameLabel,
                hintText: _nameHint,
                controller: _nameController,
                textInputAction: TextInputAction.next,
                errorText: _nameError,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: 'Nomor HP',
                hintText: 'Contoh: 08123456789',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                errorText: _phoneError,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: 'Kata sandi',
                hintText: 'Minimal 8 karakter',
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                errorText: _passwordError,
                onChanged: (_) => setState(() {}),
              ),
              if (_serverError != null) ...<Widget>[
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
                    _serverError!,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                label: _isSubmitting ? 'Memproses...' : 'Daftar',
                onPressed: _isSubmitting ? null : _handleSubmit,
              ),
              const SizedBox(height: AppSpacing.s12),
              Center(
                child: GestureDetector(
                  onTap: () =>
                      context.go('${AppRoutes.login}?role=${widget.role.value}'),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    child: Text(
                      'Sudah punya akun? Masuk',
                      style: AppTextStyles.link,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
