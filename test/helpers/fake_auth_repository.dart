import 'package:antibully_app/features/auth/domain/entities/auth_account.dart';
import 'package:antibully_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:antibully_app/features/auth/domain/user_role.dart';

/// Repository palsu untuk keperluan widget test (tanpa jaringan).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.account, this.signInAccount});

  /// Akun sesi yang sudah aktif saat aplikasi dibuka.
  AuthAccount? account;

  /// Akun yang dikembalikan ketika proses sign-in berhasil.
  AuthAccount? signInAccount;

  String? lastIdentifier;
  String? lastPassword;

  @override
  Future<AuthAccount?> currentAccount() async => account;

  @override
  Stream<AuthAccount?> authStateChanges() => const Stream<AuthAccount?>.empty();

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
  }) async {
    lastIdentifier = identifier;
    lastPassword = password;
    if (signInAccount == null) {
      return const AuthResult.failure('Email/nomor HP atau kata sandi salah.');
    }
    account = signInAccount;
    return AuthResult.success(signInAccount);
  }

  @override
  Future<AuthResult> register({
    required String fullName,
    required String phoneNumber,
    required String password,
    required UserRole role,
  }) async {
    final AuthAccount created = AuthAccount(
      id: 'test-id',
      email: '$phoneNumber@sma-1.sch.id',
      fullName: fullName,
      role: role,
      phone: phoneNumber,
    );
    account = created;
    signInAccount = created;
    return AuthResult.success(created);
  }

  @override
  Future<void> signOut() async {
    account = null;
  }
}
