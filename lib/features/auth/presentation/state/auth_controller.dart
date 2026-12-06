import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/auth_account.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/user_role.dart';

/// State autentikasi global (mirip Cubit sederhana berbasis ChangeNotifier).
///
/// Dipakai oleh router untuk menentukan halaman tujuan:
/// belum login -> pilih peran; sudah login -> halaman sesuai role.
class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _subscription = _repository.authStateChanges().listen(_handleAuthState);
  }

  final AuthRepository _repository;
  StreamSubscription<AuthAccount?>? _subscription;

  AuthAccount? _account;
  bool _isLoading = true;
  String? _errorMessage;

  AuthAccount? get account => _account;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _account != null;
  String? get errorMessage => _errorMessage;

  /// Memulihkan sesi yang tersimpan saat aplikasi dibuka.
  Future<void> bootstrap() async {
    _isLoading = true;
    notifyListeners();
    try {
      _account = await _repository.currentAccount();
    } catch (_) {
      _account = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Masuk dan menyimpan akun aktif.
  Future<bool> signIn({
    required String identifier,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final AuthResult result = await _repository.signIn(
      identifier: identifier,
      password: password,
    );
    _account = result.account;
    _errorMessage = result.errorMessage;
    _isLoading = false;
    notifyListeners();
    return result.isSuccess;
  }

  /// Mendaftarkan akun baru lalu langsung masuk.
  Future<bool> register({
    required String fullName,
    required String phoneNumber,
    required String password,
    required UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final AuthResult result = await _repository.register(
      fullName: fullName,
      phoneNumber: phoneNumber,
      password: password,
      role: role,
    );
    _account = result.account;
    _errorMessage = result.errorMessage;
    _isLoading = false;
    notifyListeners();
    return result.isSuccess;
  }

  /// Keluar dari sesi dan kembali ke halaman awal.
  Future<void> signOut() async {
    await _repository.signOut();
    _account = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Menyinkronkan state dengan perubahan sesi dari Supabase Auth
  /// (mis. token refresh atau signOut dari sesi lain).
  void _handleAuthState(AuthAccount? account) {
    if (account == null && _account == null) return;
    _account = account;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
