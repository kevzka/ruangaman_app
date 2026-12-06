import '../entities/auth_account.dart';
import '../user_role.dart';

/// Hasil operasi autentikasi.
class AuthResult {
  const AuthResult.success(this.account) : errorMessage = null;
  const AuthResult.failure(this.errorMessage) : account = null;

  final AuthAccount? account;
  final String? errorMessage;

  bool get isSuccess => account != null;
}

/// Kontrak repository autentikasi (dependency inversion).
abstract class AuthRepository {
  /// Memuat sesi yang sedang aktif, jika ada.
  Future<AuthAccount?> currentAccount();

  /// Masuk memakai email sekolah atau nomor HP.
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
  });

  /// Mendaftarkan akun baru (nama, nomor HP, password, peran).
  Future<AuthResult> register({
    required String fullName,
    required String phoneNumber,
    required String password,
    required UserRole role,
  });

  /// Keluar dari sesi.
  Future<void> signOut();

  /// Meng听听 perubahan status autentikasi.
  Stream<AuthAccount?> authStateChanges();
}
